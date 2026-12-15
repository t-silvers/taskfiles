#!/usr/bin/env bash
# Install self-contained ablab/quast scripts and libraries into PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
libexec="$prefix/libexec/quast"

mkdir -p -- "$prefix/bin" "$libexec"
cp -R -- "$source_dir/quast_libs" "$libexec/quast_libs"

for script in quast.py metaquast.py; do
  install -m 0755 -- "$source_dir/$script" "$libexec/$script"
  ln -s "../libexec/quast/$script" "$prefix/bin/$script"
done

if [ -f "$source_dir/icarus.py" ]; then
  install -m 0755 -- "$source_dir/icarus.py" "$libexec/icarus.py"
  ln -s ../libexec/quast/icarus.py "$prefix/bin/icarus.py"
fi

ln -s quast.py "$libexec/quast-lg.py"
ln -s ../libexec/quast/quast-lg.py "$prefix/bin/quast-lg.py"
ln -s quast.py "$prefix/bin/quast"
ln -s metaquast.py "$prefix/bin/metaquast"

for doc in VERSION.txt LICENSE.txt README.md CHANGES.txt manual.html; do
  if [ -f "$source_dir/$doc" ]; then
    install -m 0644 -- "$source_dir/$doc" "$libexec/$doc"
  fi
done

if [ -d "$source_dir/test_data" ]; then
  cp -R -- "$source_dir/test_data" "$libexec/test_data"
fi
