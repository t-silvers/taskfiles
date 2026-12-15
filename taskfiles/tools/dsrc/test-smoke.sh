#!/usr/bin/env bash
# Run lossless FASTQ compress and decompress roundtrip smoke test with dsrc on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/reads.fastq" <<'EOF'
@read1/1
ACGTACGTACGTACGTACGTACGTACGTACGT
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII
@read2/1
TGCATGCATGCATGCATGCATGCATGCATGCA
+
HHHHHHHHHHHHHHHHHHHHHHHHHHHHHHHH
EOF

dsrc c -t1 "$tmp/reads.fastq" "$tmp/reads.dsrc"
test -s "$tmp/reads.dsrc"

dsrc d -t1 "$tmp/reads.dsrc" "$tmp/roundtrip.fastq"
cmp -s "$tmp/reads.fastq" "$tmp/roundtrip.fastq"
