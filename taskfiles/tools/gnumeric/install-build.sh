#!/usr/bin/env bash
# Build and install GNOME Gnumeric (including ssconvert) from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=${JOBS:-1}

parent_dir=$(CDPATH='' cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="$parent_dir/$(basename -- "$prefix")"

configure_args=(
  --prefix="$abs_prefix"
  --disable-schemas-compile
)
if [ -n "${CC:-}" ]; then
  configure_args+=("CC=$CC")
fi
if [ -n "${CFLAGS:-}" ]; then
  configure_args+=("CFLAGS=$CFLAGS")
fi
if [ -n "${LDFLAGS:-}" ]; then
  configure_args+=("LDFLAGS=$LDFLAGS")
fi
if [ -n "${PERL:-}" ]; then
  configure_args+=("PERL=$PERL")
fi
if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_conf <<<"$CONFIGURE_FLAGS"
  configure_args+=("${extra_conf[@]+"${extra_conf[@]}"}")
fi

if [ -n "${PKG_CONFIG_PATH:-}" ]; then
  export PKG_CONFIG_PATH
fi
if [ -n "${LD_LIBRARY_PATH:-}" ]; then
  export LD_LIBRARY_PATH
fi

(
  cd -- "$source_dir"
  sh ./configure "${configure_args[@]}"
  make -j "$jobs"
  make install GOFFICE_PLUGINS_DIR="$abs_prefix/lib/goffice/plugins"
)
