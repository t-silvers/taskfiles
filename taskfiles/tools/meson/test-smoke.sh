#!/usr/bin/env bash
# Run offline Meson setup, compile, test, and install smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p -- "$tmp/src"
printf 'hello from meson smoke test\n' >"$tmp/src/hello.txt"

cat >"$tmp/src/meson.build" <<'EOF'
project('smoke', version: '0.1.0')

install_data('hello.txt', install_dir: get_option('datadir') / 'smoke')

sh = find_program('sh')
test('ok', sh, args: ['-c', 'true'])
EOF

meson setup --prefix "$tmp/prefix" --buildtype release "$tmp/build" "$tmp/src" >/dev/null
meson compile -C "$tmp/build" >/dev/null
meson test -C "$tmp/build" --print-errorlogs >/dev/null
meson install -C "$tmp/build" >/dev/null

test -s "$tmp/prefix/share/smoke/hello.txt"
grep -q 'hello from meson smoke test' "$tmp/prefix/share/smoke/hello.txt"
