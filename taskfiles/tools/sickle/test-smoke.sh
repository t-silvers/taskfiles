#!/usr/bin/env bash
# Run offline single-end and paired-end FASTQ trimming smoke test with sickle on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

seq40='ACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT'
qual_hi='IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII'
qual_trim='IIIIIIIIIIIIIIIIIIIIIIIIIIIIII##########'
qual_lo='########################################'

cat >"$tmp/se.fq" <<EOF
@r1
${seq40}
+
${qual_trim}
@r2
${seq40}
+
${qual_lo}
EOF

sickle se -f "$tmp/se.fq" -t sanger -o "$tmp/se_out.fq" -q 20 -l 20 --quiet
grep -q '^@r1$' "$tmp/se_out.fq"
if grep -q '^@r2$' "$tmp/se_out.fq"; then
  echo "expected low-quality read @r2 to be filtered out" >&2
  exit 1
fi

cat >"$tmp/r1.fq" <<EOF
@p1/1
${seq40}
+
${qual_hi}
@p2/1
${seq40}
+
${qual_hi}
EOF

cat >"$tmp/r2.fq" <<EOF
@p1/2
${seq40}
+
${qual_hi}
@p2/2
${seq40}
+
${qual_lo}
EOF

sickle pe \
  -f "$tmp/r1.fq" \
  -r "$tmp/r2.fq" \
  -t sanger \
  -o "$tmp/out1.fq" \
  -p "$tmp/out2.fq" \
  -s "$tmp/singles.fq" \
  -q 20 \
  -l 20 \
  --quiet

grep -q '^@p1/1$' "$tmp/out1.fq"
grep -q '^@p1/2$' "$tmp/out2.fq"
grep -q '^@p2/1$' "$tmp/singles.fq"
