#!/usr/bin/env bash
# Run end-to-end Institut Pasteur fqtools smoke test on PATH.
set -euo pipefail

for bin in fqconvert fqduplicate fqextract fqstats; do
  command -v "$bin" >/dev/null
done

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/reads.fq" <<'EOF'
@read1
ACGTACGTACGTACGT
+
IIIIIIIIIIIIIIII
@read2
ACGTACGTACGTACGT
+
IIIIIIIIIIIIIIII
@read3
TGCATGCATGCATGCA
+
IIIIIIIIIIIIIIII
EOF

stats_out=$(fqstats "$tmp/reads.fq")
test -n "$stats_out"

fqconvert -o "$tmp/conv.fq" "$tmp/reads.fq"
test -s "$tmp/conv.fq"

fqduplicate -o "$tmp/dups.txt" "$tmp/conv.fq"
test -s "$tmp/dups.txt"

fqextract -o "$tmp/dedup.fq" -px -l "$tmp/dups.txt" "$tmp/conv.fq"
test -s "$tmp/dedup.fq"
grep -q '^@read3' "$tmp/dedup.fq"
