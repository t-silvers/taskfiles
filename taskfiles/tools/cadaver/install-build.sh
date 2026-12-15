#!/usr/bin/env bash
# Configure, compile, and install cadaver from extracted SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$(CDPATH='' cd -- "$1" && pwd)
prefix_parent=$(CDPATH='' cd -- "$(dirname -- "$2")" && pwd)
prefix="$prefix_parent/$(basename -- "$2")"
jobs=${JOBS:-1}

configure_args=(
  "--prefix=$prefix"
)

if [ -n "${NEON:-}" ]; then
  neon_dir=$(CDPATH='' cd -- "$NEON" && pwd)
  configure_args+=("--with-neon=$neon_dir")
fi

case "${SSL:-}" in
  "") ;;
  no | 0 | false)
    configure_args+=("--without-ssl")
    ;;
  1 | true | yes)
    configure_args+=("--with-ssl")
    ;;
  *)
    configure_args+=("--with-ssl=$SSL")
    ;;
esac

if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  read -r -a extra_flags <<<"$CONFIGURE_FLAGS"
  configure_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

(
  cd -- "$source_dir"
  ./configure "${configure_args[@]}"
  make -j "$jobs"
  make install
)
