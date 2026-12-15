#!/usr/bin/env bash
# Configure, build, and install aria2 from extracted SOURCE into new PREFIX via Autotools.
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
  "--with-bashcompletiondir=$prefix/share/doc/aria2/bash_completion"
)

case "${OPENSSL:-}" in
  1 | true | yes)
    configure_args+=("--without-gnutls" "--with-openssl")
    ;;
esac

if [ -n "${CA_BUNDLE:-}" ]; then
  configure_args+=("--with-ca-bundle=$CA_BUNDLE")
fi

case "${MINIMAL:-}" in
  1 | true | yes)
    configure_args+=("--disable-bittorrent" "--disable-metalink")
    ;;
esac

if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  read -r -a extra_flags <<<"$CONFIGURE_FLAGS"
  configure_args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi

(
  cd -- "$source_dir"
  if [ ! -x ./configure ]; then
    autoreconf -i
  fi
  ./configure "${configure_args[@]}"
  make -j "$jobs"
  case "${CHECK:-}" in
    1 | true | yes)
      make check
      ;;
  esac
  make install
)
