#!/usr/bin/env bash
# Build and install Gubbins C backend (Autotools) and Python frontend from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=${JOBS:-1}
python_bin=${PYTHON:-python}

parent_dir=$(CDPATH='' cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="$parent_dir/$(basename -- "$prefix")"

configure_args=(--prefix="$abs_prefix")
if [ -n "${CC:-}" ]; then
  configure_args+=("CC=$CC")
fi
if [ -n "${CXX:-}" ]; then
  configure_args+=("CXX=$CXX")
fi
if [ -n "${CFLAGS:-}" ]; then
  configure_args+=("CFLAGS=$CFLAGS")
fi
if [ -n "${CXXFLAGS:-}" ]; then
  configure_args+=("CXXFLAGS=$CXXFLAGS")
fi
if [ -n "${CPPFLAGS:-}" ]; then
  configure_args+=("CPPFLAGS=$CPPFLAGS")
fi
if [ -n "${LDFLAGS:-}" ]; then
  configure_args+=("LDFLAGS=$LDFLAGS")
fi
if [ -n "${PYTHON:-}" ]; then
  configure_args+=("PYTHON=$PYTHON")
fi
if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_conf <<<"$CONFIGURE_FLAGS"
  configure_args+=("${extra_conf[@]+"${extra_conf[@]}"}")
fi

(
  cd -- "$source_dir"
  autoreconf -fi
  chmod +x configure
  ./configure "${configure_args[@]}"
  make -j "$jobs"
  make install
)

pip_args=(--prefix="$abs_prefix")
if [ -n "${PIP_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_pip <<<"$PIP_FLAGS"
  pip_args+=("${extra_pip[@]+"${extra_pip[@]}"}")
fi

(
  cd -- "$source_dir/python"
  "$python_bin" -m pip install "${pip_args[@]}" .
)
