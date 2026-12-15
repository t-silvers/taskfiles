#!/usr/bin/env bash
# Install compiled Bracken binaries and scripts from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-files.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2
libexec_dir="$prefix/libexec/bracken"

if [ ! -x "$source_dir/src/kmer2read_distr" ]; then
  echo "Compiled kmer2read_distr binary not found in $source_dir/src" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin" "$libexec_dir/src"
install -m 0755 -- "$source_dir/bracken" "$libexec_dir/bracken"
install -m 0755 -- "$source_dir/bracken-build" "$libexec_dir/bracken-build"
install -m 0755 -- "$source_dir/src/kmer2read_distr" "$libexec_dir/src/kmer2read_distr"
install -m 0755 -- "$source_dir/src/est_abundance.py" "$libexec_dir/src/est_abundance.py"
install -m 0755 -- "$source_dir/src/generate_kmer_distribution.py" "$libexec_dir/src/generate_kmer_distribution.py"

for tool in bracken bracken-build; do
  cat >"$prefix/bin/$tool" <<EOF
#!/usr/bin/env bash
set -euo pipefail
self=\$(realpath -- "\$0" 2>/dev/null || printf '%s' "\$0")
root=\$(CDPATH='' cd -- "\$(dirname -- "\$self")/.." && pwd)
exec "\$root/libexec/bracken/$tool" "\$@"
EOF
  chmod 0755 -- "$prefix/bin/$tool"
done

ln -s -- "../libexec/bracken/src/kmer2read_distr" "$prefix/bin/kmer2read_distr"

if [ -d "$source_dir/analysis_scripts" ]; then
  mkdir -p -- "$libexec_dir/analysis_scripts"
  for script in "$source_dir/analysis_scripts"/*.py; do
    if [ -f "$script" ]; then
      base=$(basename -- "$script")
      install -m 0755 -- "$script" "$libexec_dir/analysis_scripts/$base"
      ln -s -- "../libexec/bracken/analysis_scripts/$base" "$prefix/bin/$base"
    fi
  done
fi
