#!/usr/bin/env bash
# Run offline BAM windowed-depth smoke test with mosdepth on PATH (requires samtools).
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

seq50='ACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTAC'
qual50='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'

cat >"$tmp/reads.sam" <<EOF
@HD	VN:1.6	SO:coordinate
@SQ	SN:chr1	LN:200
r1	0	chr1	1	60	50M	*	0	0	${seq50}	${qual50}
r2	0	chr1	1	60	50M	*	0	0	${seq50}	${qual50}
r3	0	chr1	51	60	50M	*	0	0	${seq50}	${qual50}
EOF

samtools sort -o "$tmp/reads.bam" "$tmp/reads.sam"
samtools index "$tmp/reads.bam"

mosdepth --no-per-base --by 50 "$tmp/cov" "$tmp/reads.bam"

test -s "$tmp/cov.mosdepth.summary.txt"
test -s "$tmp/cov.mosdepth.global.dist.txt"
test -s "$tmp/cov.regions.bed.gz"
grep -q '^chr1[[:space:]]' "$tmp/cov.mosdepth.summary.txt"
