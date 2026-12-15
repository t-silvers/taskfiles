#!/usr/bin/env bash
# Compile a GraalVM native Pasteur GIPhy binary from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -lt 4 ]; then
  echo "Usage: install-native.sh MAIN_CLASS SOURCE PREFIX JAVA_FILE..." >&2
  exit 2
fi

main_class=$1
source_dir=$2
prefix=$3
shift 3

javac_bin=${JAVAC:-javac}
native_image_bin=${NATIVE_IMAGE:-native-image}

javac_flags=()
if [ -n "${JAVAC_FLAGS:-}" ]; then
  read -r -a javac_flags <<<"$JAVAC_FLAGS"
fi
native_flags=()
if [ -n "${FLAGS:-}" ]; then
  read -r -a native_flags <<<"$FLAGS"
fi

java_files=()
for rel in "$@"; do
  java_files+=("$source_dir/$rel")
done

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

"$javac_bin" -d "$tmp" ${javac_flags[@]+"${javac_flags[@]}"} "${java_files[@]}"
"$native_image_bin" -cp "$tmp" ${native_flags[@]+"${native_flags[@]}"} -o "$tmp/$main_class" "$main_class"

mkdir -p -- "$prefix/bin"
cp -- "$tmp/$main_class" "$prefix/bin/$main_class"
chmod 0755 -- "$prefix/bin/$main_class"
