#!/usr/bin/env bash
# Install an extracted rstudio/tinytex-releases archive into a self-contained PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

find_tinytex_root() {
  local base=$1
  local candidate
  local tlmgr_path
  for candidate in "$base" "$base/.TinyTeX" "$base/TinyTeX"; do
    for tlmgr_path in "$candidate"/bin/*/tlmgr; do
      if [ -f "$tlmgr_path" ]; then
        printf '%s\n' "$candidate"
        return 0
      fi
    done
  done
  return 1
}

src_root=$(find_tinytex_root "$source_dir") || {
  echo "TinyTeX bin/*/tlmgr not found under $source_dir (checked ., .TinyTeX, TinyTeX)" >&2
  exit 1
}

prefix_parent=$(cd "$(dirname -- "$prefix")" && pwd -P)
prefix_abs="$prefix_parent/$(basename -- "$prefix")"

mkdir -p -- "$prefix_abs/bin" "$prefix_abs/libexec" "$prefix_abs/share/man" "$prefix_abs/share/info"
cp -Rp -- "$src_root" "$prefix_abs/libexec/tinytex"

tlmgr_bin=""
for candidate in "$prefix_abs"/libexec/tinytex/bin/*/tlmgr; do
  if [ -f "$candidate" ]; then
    tlmgr_bin=$candidate
    break
  fi
done

if [ -z "$tlmgr_bin" ]; then
  echo "Copied TinyTeX tree missing bin/*/tlmgr under $prefix_abs/libexec/tinytex" >&2
  exit 1
fi

arch_bin=$(dirname -- "$tlmgr_bin")

"$tlmgr_bin" option sys_bin "$prefix_abs/bin"
"$tlmgr_bin" option sys_man "$prefix_abs/share/man"
"$tlmgr_bin" option sys_info "$prefix_abs/share/info"

if [ -x "$arch_bin/xetex" ]; then
  "$tlmgr_bin" postaction install script xetex
fi

"$tlmgr_bin" path add
