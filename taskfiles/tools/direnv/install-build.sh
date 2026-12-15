#!/usr/bin/env bash
# Build direnv from extracted source and install binary (plus pre-built man pages) into PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

parent_dir=$(dirname -- "$prefix")
base_name=$(basename -- "$prefix")
abs_prefix="$(CDPATH='' cd -- "$parent_dir" && pwd)/$base_name"

mkdir -p -- "$abs_prefix/bin"

build_args=(-trimpath -o "$abs_prefix/bin/direnv")
if [ -n "${GO_BUILD_FLAGS:-}" ]; then
  extra_flags=()
  IFS=' ' read -r -a extra_flags <<<"$GO_BUILD_FLAGS"
  build_args=(${extra_flags[@]+"${extra_flags[@]}"} "${build_args[@]}")
fi

(
  cd -- "$source_dir"
  go build "${build_args[@]}" .
)

for manpage in "$source_dir"/man/*.1; do
  if [ -f "$manpage" ]; then
    mkdir -p -- "$abs_prefix/share/man/man1"
    install -m 0644 -- "$manpage" "$abs_prefix/share/man/man1/$(basename -- "$manpage")"
  fi
done
