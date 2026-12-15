#!/usr/bin/env bash
# Run offline MultiVCFAnalyzer SNP filtering smoke test on synthetic gzipped GATK-style VCFs.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p -- "$tmp/sample1" "$tmp/sample2"

cat >"$tmp/ref.fa" <<'EOF'
>chr1
ACGTACGTAC
EOF

cat <<'EOF' | gzip -c >"$tmp/sample1/sample1.vcf.gz"
##fileformat=VCFv4.1
#CHROM	POS	ID	REF	ALT	QUAL	FILTER	INFO	FORMAT	sample1
chr1	1	.	A	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	2	.	C	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	3	.	G	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	4	.	T	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	5	.	A	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	6	.	C	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	7	.	G	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	8	.	T	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	9	.	A	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	10	.	C	.	60.0	.	DP=10	GT:DP	0/0:10
EOF

cat <<'EOF' | gzip -c >"$tmp/sample2/sample2.vcf.gz"
##fileformat=VCFv4.1
#CHROM	POS	ID	REF	ALT	QUAL	FILTER	INFO	FORMAT	sample2
chr1	1	.	A	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	2	.	C	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	3	.	G	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	4	.	T	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	5	.	A	G	60.0	.	DP=10	GT:AD:DP	1/1:0,10:10
chr1	6	.	C	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	7	.	G	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	8	.	T	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	9	.	A	.	60.0	.	DP=10	GT:DP	0/0:10
chr1	10	.	C	.	60.0	.	DP=10	GT:DP	0/0:10
EOF

multivcfanalyzer -Xmx512m NA "$tmp/ref.fa" NA "$tmp/out" T 30 3 0.9 0.1 NA \
  "$tmp/sample1/sample1.vcf.gz" "$tmp/sample2/sample2.vcf.gz" >/dev/null

test -s "$tmp/out/info.txt"
test -s "$tmp/out/snpTable.tsv"
test -s "$tmp/out/snpStatistics.tsv"
test -s "$tmp/out/snpAlignment.fasta"
grep -q 'sample2' "$tmp/out/snpStatistics.tsv"
grep -q 'G' "$tmp/out/snpAlignment.fasta"
