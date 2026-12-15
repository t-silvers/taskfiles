#!/usr/bin/env bash
# Run offline functional krakenuniq-report and krakenuniq-mpa-report smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

db="$tmp/db"
mkdir -p -- "$db"

cat >"$db/taxDB" <<'EOF'
1	1	root	no rank
2	1	Bacteria	superkingdom
1224	2	Proteobacteria	phylum
561	1224	Escherichia	genus
562	561	Escherichia coli	species
EOF

cat >"$tmp/sample.kraken" <<'EOF'
C	read1	562	100	562:70
U	read2	0	100	0:70
EOF

krakenuniq-report --db "$db" "$tmp/sample.kraken" >"$tmp/report.txt" 2>/dev/null
test -s "$tmp/report.txt"
grep -qE '50\.00[[:space:]]+1[[:space:]]+1[[:space:]]+U[[:space:]]+0[[:space:]]+unclassified' "$tmp/report.txt"
grep -qE '50\.00[[:space:]]+1[[:space:]]+1[[:space:]]+S[[:space:]]+562[[:space:]]+Escherichia coli' "$tmp/report.txt"

krakenuniq-mpa-report --db "$db" "$tmp/sample.kraken" >"$tmp/mpa.txt" 2>/dev/null
test -s "$tmp/mpa.txt"
grep -qE 'd__Bacteria\|p__Proteobacteria\|g__Escherichia\|s__Escherichia_coli[[:space:]]+1$' "$tmp/mpa.txt"
