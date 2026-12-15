#!/usr/bin/env bash
# Offline igv-reports smoke test exercising create_report and create_datauri on PATH.
set -euo pipefail

command -v create_report >/dev/null
command -v create_datauri >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/ref.fa" <<'EOF'
>chr1
ACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT
EOF

# Standard FASTA index (.fai): NAME LENGTH OFFSET LINEBASES LINEWIDTH.
printf 'chr1\t60\t6\t60\t61\n' >"$tmp/ref.fa.fai"

cat >"$tmp/sites.vcf" <<'EOF'
##fileformat=VCFv4.2
##contig=<ID=chr1,length=60>
#CHROM	POS	ID	REF	ALT	QUAL	FILTER	INFO
chr1	10	rs1	C	T	50	PASS	.
EOF

create_report "$tmp/sites.vcf" \
  --fasta "$tmp/ref.fa" \
  --flanking 20 \
  --output "$tmp/report.html"

if [ ! -s "$tmp/report.html" ]; then
  echo "Expected non-empty HTML report at $tmp/report.html" >&2
  exit 1
fi

if ! grep -qi "<html" "$tmp/report.html" || ! grep -q "chr1" "$tmp/report.html"; then
  echo "Generated igv-reports HTML missing expected structure or locus" >&2
  exit 1
fi

uri=$(create_datauri "$tmp/sites.vcf")
case "$uri" in
  data:*) ;;
  *)
    echo "Unexpected create_datauri output: $uri" >&2
    exit 1
    ;;
esac
