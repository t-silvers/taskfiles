#!/usr/bin/env bash
# Install self-contained KronaTools scripts and assets from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Usage: install-files.sh SOURCE PREFIX [TAXONOMY_DIR]" >&2
  exit 2
fi

source_dir=$1
prefix=$2
taxonomy_dir=${3:-}
kt_src="$source_dir/KronaTools"
libexec_dir="$prefix/libexec/kronatools"

if [ ! -d "$kt_src/scripts" ] || [ ! -d "$kt_src/lib" ]; then
  echo "KronaTools scripts/ and lib/ directories not found in $kt_src" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin" "$libexec_dir"
cp -R -- "$kt_src"/. "$libexec_dir/"
find "$libexec_dir" -type f -name '._*' -delete

for script in "$libexec_dir/scripts"/*.pl "$libexec_dir/updateTaxonomy.sh" "$libexec_dir/updateAccessions.sh" "$libexec_dir/deployResources.sh"; do
  if [ -f "$script" ]; then
    chmod 0755 -- "$script"
  fi
done

for tool in \
  ClassifyHits \
  ClassifyBLAST \
  GetContigMagnitudes \
  GetLCA \
  GetLibPath \
  GetTaxIDFromAcc \
  GetTaxInfo \
  ImportBLAST \
  ImportDiskUsage \
  ImportEC \
  ImportFCP \
  ImportGalaxy \
  ImportHits \
  ImportKrona \
  ImportMETAREP-BLAST \
  ImportMETAREP-EC \
  ImportMGRAST \
  ImportPhymmBL \
  ImportRDP \
  ImportRDPComparison \
  ImportTaxonomy \
  ImportText \
  ImportXML; do
  if [ -f "$libexec_dir/scripts/${tool}.pl" ]; then
    ln -s -- "../libexec/kronatools/scripts/${tool}.pl" "$prefix/bin/kt${tool}"
  fi
done

if [ -f "$libexec_dir/updateTaxonomy.sh" ]; then
  ln -s -- "../libexec/kronatools/updateTaxonomy.sh" "$prefix/bin/ktUpdateTaxonomy.sh"
fi
if [ -f "$libexec_dir/updateAccessions.sh" ]; then
  ln -s -- "../libexec/kronatools/updateAccessions.sh" "$prefix/bin/ktUpdateAccessions.sh"
fi

if [ -n "$taxonomy_dir" ]; then
  tax_abs=$(CDPATH='' cd -- "$taxonomy_dir" && pwd)
  rm -rf -- "$libexec_dir/taxonomy"
  ln -s -- "$tax_abs" "$libexec_dir/taxonomy"
else
  mkdir -p -- "$libexec_dir/taxonomy"
fi
