#!/usr/bin/env bash
# Install extracted GATK distribution (launcher, JARs, and supporting files) into a new prefix.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 <source_dir> <prefix>" >&2
  exit 2
fi

source_dir=$1
prefix=$2

local_jars=()
for jar in "$source_dir"/gatk-package-*-local.jar; do
  if [ -f "$jar" ]; then
    local_jars+=("$jar")
  fi
done

if [ "${#local_jars[@]}" -eq 0 ]; then
  echo "No gatk-package-*-local.jar found in $source_dir" >&2
  exit 1
fi

share_dir="$prefix/share/gatk"
mkdir -p -- "$prefix/bin" "$share_dir"

install -m 0755 -- "$source_dir/gatk" "$share_dir/gatk"
for jar in "${local_jars[@]}"; do
  install -m 0644 -- "$jar" "$share_dir/$(basename "$jar")"
done

for jar in "$source_dir"/gatk-package-*-spark.jar; do
  if [ -f "$jar" ]; then
    install -m 0644 -- "$jar" "$share_dir/$(basename "$jar")"
  fi
done

for extra in gatk-completion.sh gatkcondaenv.yml gatkPythonPackageArchive.zip; do
  if [ -f "$source_dir/$extra" ]; then
    install -m 0644 -- "$source_dir/$extra" "$share_dir/$extra"
  fi
done

if [ -d "$source_dir/scripts" ]; then
  cp -R -- "$source_dir/scripts" "$share_dir/scripts"
fi

ln -s -- ../share/gatk/gatk "$prefix/bin/gatk"
