#!/usr/bin/env bash
# Run offline functional ktImportText interactive HTML chart smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/sample.krona.txt" <<'EOF'
50	k__Bacteria	p__Proteobacteria	g__Escherichia	s__Escherichia_coli
50	Unclassified
EOF

ktImportText -o "$tmp/chart.html" -n Smoke "$tmp/sample.krona.txt" >/dev/null
test -s "$tmp/chart.html"
grep -q '<krona ' "$tmp/chart.html"
grep -q '<node name="Smoke">' "$tmp/chart.html"
grep -q '<node name="s__Escherichia_coli">' "$tmp/chart.html"
grep -q '</html>' "$tmp/chart.html"
