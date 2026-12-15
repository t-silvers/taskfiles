#!/usr/bin/env bash
# Install compiled KrakenUniq binaries and scripts from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-files.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
libexec_dir="$prefix/libexec/krakenuniq"

if [ ! -x "$source_dir/src/classify" ] || [ ! -x "$source_dir/src/build_taxdb" ]; then
  echo "Compiled KrakenUniq binaries (classify, build_taxdb) not found in $source_dir/src" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin" "$libexec_dir"
libexec_abs=$(CDPATH='' cd -- "$libexec_dir" && pwd)
version=$(tr -d '\r\n' <"$source_dir/VERSION")

KRAKEN_DIR="$libexec_abs" make -C "$source_dir/src" install

for file in "$source_dir/scripts"/*; do
  if [ ! -f "$file" ]; then
    continue
  fi
  base=$(basename -- "$file")
  dest="$libexec_dir/$base"
  perl -pl \
    -e 'BEGIN { while (@ARGV) { $_ = shift; ($k, $v) = split /=/, $_, 2; $H{$k} = $v } }' \
    -e 's/#####=(\w+)=#####/$H{$1}/g' \
    "KRAKEN_DIR=$libexec_abs" "VERSION=$version" \
    <"$file" >"$dest"
  if [ -x "$file" ]; then
    chmod 0755 -- "$dest"
  else
    chmod 0644 -- "$dest"
  fi
done

if [ -d "$source_dir/scripts/File" ]; then
  mkdir -p -- "$libexec_dir/File"
  cp -R -- "$source_dir/scripts/File"/. "$libexec_dir/File/"
fi

for tool in \
  krakenuniq \
  krakenuniq-build \
  krakenuniq-download \
  krakenuniq-extract-reads \
  krakenuniq-filter \
  krakenuniq-mpa-report \
  krakenuniq-report \
  krakenuniq-translate \
  read_merger.pl \
  build_taxdb; do
  if [ -x "$libexec_dir/$tool" ]; then
    ln -s -- "../libexec/krakenuniq/$tool" "$prefix/bin/$tool"
  fi
done
