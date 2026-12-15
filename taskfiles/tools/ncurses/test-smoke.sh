#!/usr/bin/env bash
# Run offline terminfo query and tic/tput/infocmp roundtrip smoke tests with ncurses on PATH.
set -euo pipefail

colors=$(tput -T xterm-256color colors)
test "$colors" = "256"

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/smoke.ti" <<'EOF'
smoke-term|synthetic ncurses smoke terminal,
	am,
	cols#80,
	lines#24,
	colors#8,
EOF

tic -o "$tmp/terminfo" "$tmp/smoke.ti"

smoke_colors=$(TERMINFO="$tmp/terminfo" tput -T smoke-term colors)
test "$smoke_colors" = "8"

smoke_cols=$(TERMINFO="$tmp/terminfo" tput -T smoke-term cols)
test "$smoke_cols" = "80"

reconstructed=$(TERMINFO="$tmp/terminfo" infocmp -1 smoke-term)
case "$reconstructed" in
  *smoke-term*colors#8*cols#80* | *smoke-term*cols#80*colors#8*) ;;
  *)
    echo "Unexpected infocmp output for compiled smoke-term" >&2
    exit 1
    ;;
esac
