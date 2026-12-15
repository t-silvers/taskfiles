#!/usr/bin/env bash
# Offline Kraken2 taxonomic profile standardise and merge smoke test for taxpasta.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/sample_a.txt" <<'EOF'
 60.00	60	60	U	0	unclassified
 40.00	40	0	R	1	root
 40.00	40	40	S	562	  Escherichia coli
EOF

cat >"$tmp/sample_b.txt" <<'EOF'
 25.00	25	25	U	0	unclassified
 75.00	75	0	R	1	root
 75.00	75	75	S	562	  Escherichia coli
EOF

taxpasta standardise -p kraken2 -o "$tmp/std.tsv" "$tmp/sample_a.txt"
test -s "$tmp/std.tsv"
grep -Eq '^taxonomy_id[[:space:]]+count$' "$tmp/std.tsv"
grep -Eq '^562[[:space:]]+40$' "$tmp/std.tsv"

taxpasta merge -p kraken2 -o "$tmp/merged.tsv" "$tmp/sample_a.txt" "$tmp/sample_b.txt"
test -s "$tmp/merged.tsv"
grep -Eq '^taxonomy_id[[:space:]]+sample_a[[:space:]]+sample_b$' "$tmp/merged.tsv"
grep -Eq '^562[[:space:]]+40[[:space:]]+75$' "$tmp/merged.tsv"
