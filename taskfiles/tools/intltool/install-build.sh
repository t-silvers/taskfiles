#!/usr/bin/env bash
# Configure, patch for Perl >= 5.26, and install intltool from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 3 ]; then
  echo "Usage: install-build.sh SOURCE PREFIX JOBS" >&2
  exit 2
fi

source_dir=$1
prefix=$2
jobs=$3
perl_bin=${PERL:-perl}

if ! command -v "$perl_bin" >/dev/null 2>&1; then
  echo "Perl interpreter not found: $perl_bin" >&2
  exit 1
fi

if ! "$perl_bin" -MXML::Parser -e '' >/dev/null 2>&1; then
  echo "Perl module XML::Parser is required by intltool (install perl-xml-parser or XML::Parser)" >&2
  exit 1
fi

parent_dir=$(CDPATH='' cd -- "$(dirname -- "$prefix")" && pwd)
abs_prefix="$parent_dir/$(basename -- "$prefix")"

# Build in a clean temporary copy so SOURCE remains pristine when patching intltool-update.in.
build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT
cp -R "$source_dir/." "$build_dir/"

if [ "${PATCH_PERL526:-true}" = "true" ] && [ -f "$build_dir/intltool-update.in" ]; then
  # Fix Launchpad bug #1490906: escape literal '{' in regexes for Perl >= 5.26.
  "$perl_bin" -pe 's/\\\$\{\?/\\\$\\\{?/g' "$build_dir/intltool-update.in" >"$build_dir/intltool-update.in.patched"
  mv -- "$build_dir/intltool-update.in.patched" "$build_dir/intltool-update.in"
fi

configure_args=(--prefix="$abs_prefix")
if [ -n "${PERL:-}" ]; then
  configure_args+=("PERL=$PERL")
fi
if [ -n "${CONFIGURE_FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_conf <<<"$CONFIGURE_FLAGS"
  configure_args+=("${extra_conf[@]+"${extra_conf[@]}"}")
fi

(
  cd -- "$build_dir"
  ./configure "${configure_args[@]}"
  make -j "$jobs"
  make install
)
