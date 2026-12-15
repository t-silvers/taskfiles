#!/usr/bin/env bash
# Run offline cheatsheet matching and shell widget smoke tests with navi on PATH.
set -euo pipefail

finder=""
if command -v fzf >/dev/null 2>&1; then
  finder=fzf
elif command -v sk >/dev/null 2>&1; then
  finder=skim
else
  echo "fzf or sk (skim) is required on PATH for navi smoke test" >&2
  exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/smoke.cheat" <<'EOF'
% smoke, test

# print smoke greeting
echo hello-navi
EOF

out=$(navi --path "$tmp" --finder "$finder" --query "print smoke greeting" --best-match --print --prevent-interpolation)
test "$out" = "echo hello-navi"

widget_out=$(navi widget zsh)
case "$widget_out" in
  *_navi_call*) ;;
  *)
    echo "Unexpected navi widget zsh output" >&2
    exit 1
    ;;
esac

example_out=$(navi info cheats-example)
case "$example_out" in
  *%*) ;;
  *)
    echo "Unexpected navi info cheats-example output" >&2
    exit 1
    ;;
esac
