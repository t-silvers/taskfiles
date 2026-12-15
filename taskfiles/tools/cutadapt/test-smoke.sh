#!/usr/bin/env bash
# Offline single-end and paired-end FASTQ adapter-trimming smoke tests for Cutadapt.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# Single-end smoke test: trim 3' TruSeq adapter prefix from synthetic read.
cat >"$tmp/se.fastq" <<'EOF'
@read1
ACGTACGTACGTACGTAGATCGGAAGAGC
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIII
EOF

cutadapt --quiet -a AGATCGGAAGAGC -o "$tmp/se.trimmed.fastq" "$tmp/se.fastq"
se_seq=$(sed -n '2p' "$tmp/se.trimmed.fastq")
if [ "$se_seq" != "ACGTACGTACGTACGT" ]; then
  echo "Unexpected single-end trimmed sequence: $se_seq" >&2
  exit 1
fi

# Paired-end smoke test: trim 3' adapters from R1 and R2 synchronously.
cat >"$tmp/r1.fastq" <<'EOF'
@pair1/1
GCTAGCTAGCTAGCTAAGATCGGAAGAGC
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIII
EOF
cat >"$tmp/r2.fastq" <<'EOF'
@pair1/2
TTAACCGGTTAACCGGTGGAATTCTCGGG
+
IIIIIIIIIIIIIIIIIIIIIIIIIIIII
EOF

cutadapt --quiet \
  -a AGATCGGAAGAGC \
  -A TGGAATTCTCGGG \
  -o "$tmp/r1.trimmed.fastq" \
  -p "$tmp/r2.trimmed.fastq" \
  "$tmp/r1.fastq" "$tmp/r2.fastq"

r1_seq=$(sed -n '2p' "$tmp/r1.trimmed.fastq")
r2_seq=$(sed -n '2p' "$tmp/r2.trimmed.fastq")
if [ "$r1_seq" != "GCTAGCTAGCTAGCTA" ] || [ "$r2_seq" != "TTAACCGGTTAACCGG" ]; then
  echo "Unexpected paired-end trimmed sequences: R1=$r1_seq R2=$r2_seq" >&2
  exit 1
fi
