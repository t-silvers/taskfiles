#!/usr/bin/env bash
# Compile single-file FastTree.c with double/single precision and optional OpenMP into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_arg=$1
prefix=$2

if [ -d "$source_arg" ]; then
  src_file="$source_arg/FastTree.c"
else
  src_file=$source_arg
fi

if [ ! -f "$src_file" ]; then
  echo "FastTree C source not found: $src_file" >&2
  exit 1
fi

cc=${CC:-cc}
if ! command -v "$cc" >/dev/null; then
  echo "C compiler not found: $cc" >&2
  exit 1
fi

precision=${PRECISION:-double}
openmp=${OPENMP:-false}
binary_name=${BINARY_NAME:-FastTree}

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cc_args=(-O3 -Wall)

# v2.2.0+ defaults to double precision unless USE_SINGLE is defined;
# v2.1.x defaults to single precision unless USE_DOUBLE is defined.
if [ "$precision" = "single" ]; then
  if grep -q 'USE_SINGLE' "$src_file"; then
    cc_args+=(-DUSE_SINGLE)
  fi
else
  if ! grep -q 'USE_SINGLE' "$src_file"; then
    cc_args+=(-DUSE_DOUBLE)
  fi
fi

if [ "$openmp" = "true" ]; then
  cc_args+=(-DOPENMP)
  case " ${CFLAGS:-} ${LDFLAGS:-} " in
    *"-fopenmp"* | *"-lomp"*) ;;
    *) cc_args+=(-fopenmp) ;;
  esac
fi

if [ -n "${CFLAGS:-}" ]; then
  IFS=' ' read -r -a extra_cflags <<<"$CFLAGS"
  cc_args+=("${extra_cflags[@]+"${extra_cflags[@]}"}")
fi

cc_args+=(-o "$tmp/$binary_name" "$src_file")

if [ -n "${LDFLAGS:-}" ]; then
  IFS=' ' read -r -a extra_ldflags <<<"$LDFLAGS"
  cc_args+=("${extra_ldflags[@]+"${extra_ldflags[@]}"}")
fi

cc_args+=(-lm)

"$cc" "${cc_args[@]}"

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$tmp/$binary_name" "$prefix/bin/$binary_name"
