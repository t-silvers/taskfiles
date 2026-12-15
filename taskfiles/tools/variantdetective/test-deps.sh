#!/usr/bin/env bash
# Check VariantDetective external bioinformatics runtime dependencies on PATH.
set -euo pipefail

mode="${1:-all}"
missing=""

check_bins() {
  local bin
  for bin in "$@"; do
    if ! command -v "$bin" >/dev/null 2>&1; then
      missing="${missing:+$missing }$bin"
    fi
  done
}

case "$mode" in
  all)
    check_bins \
      samtools bcftools bgzip tabix \
      bwa minimap2 picard freebayes-parallel fasta_generate_regions.py \
      gatk run_clair3.sh vcffilter vcf-isec \
      nanovar NanoSV svim cuteSV SURVIVOR
    ;;
  snp)
    check_bins \
      samtools bcftools bgzip tabix \
      bwa minimap2 picard freebayes-parallel fasta_generate_regions.py \
      gatk run_clair3.sh vcffilter vcf-isec
    ;;
  sv)
    check_bins \
      samtools bcftools \
      nanovar NanoSV svim cuteSV SURVIVOR
    ;;
  combine)
    check_bins bcftools bgzip tabix vcf-isec SURVIVOR
    ;;
  *)
    echo "Unknown mode: $mode (expected all|snp|sv|combine)" >&2
    exit 2
    ;;
esac

if [ -n "$missing" ]; then
  printf 'Missing VariantDetective dependencies (%s): %s\n' "$mode" "$missing" >&2
  exit 1
fi
