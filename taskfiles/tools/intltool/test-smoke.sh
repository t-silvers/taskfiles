#!/usr/bin/env bash
# Offline intltool smoke test exercising intltool-update, intltool-extract, and intltool-merge on PATH.
set -euo pipefail

command -v intltool-update >/dev/null
command -v intltool-extract >/dev/null
command -v intltool-merge >/dev/null

# Confirm intltool-update compiles cleanly under its shebang Perl interpreter (catches Perl >= 5.26 bug).
intltool-update --version >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/sample.desktop.in" <<'EOF'
[Desktop Entry]
_Name=Hello World
_Comment=Sample application
EOF

(
  cd -- "$tmp"
  intltool-extract --quiet --type=gettext/ini --local sample.desktop.in
)

extracted="$tmp/tmp/sample.desktop.in.h"
if [ ! -s "$extracted" ] || ! grep -q "Hello World" "$extracted"; then
  echo "Expected extracted translatable string missing in $extracted" >&2
  exit 1
fi

mkdir -p -- "$tmp/po"
cat >"$tmp/po/de.po" <<'EOF'
msgid ""
msgstr ""
"Content-Type: text/plain; charset=UTF-8\n"

msgid "Hello World"
msgstr "Hallo Welt"
EOF

intltool-merge --quiet --desktop-style --utf8 "$tmp/po" "$tmp/sample.desktop.in" "$tmp/sample.desktop"

if [ ! -s "$tmp/sample.desktop" ] || ! grep -q '^Name=Hello World$' "$tmp/sample.desktop" || ! grep -q '^Name\[de\]=Hallo Welt$' "$tmp/sample.desktop"; then
  echo "Expected merged desktop translations missing in $tmp/sample.desktop" >&2
  exit 1
fi
