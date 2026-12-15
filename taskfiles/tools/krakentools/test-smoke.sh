#!/usr/bin/env bash
# Run functional KrakenTools (kreport2krona, kreport2mpa, combine_kreports) smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/s1.kreport" <<'EOF'
50.00	100	100	U	0	unclassified
50.00	100	0	R	1	root
50.00	100	0	D	2	  Bacteria
50.00	100	0	P	1224	    Proteobacteria
50.00	100	50	G	561	      Escherichia
25.00	50	50	S	562	        Escherichia coli
EOF

cp -- "$tmp/s1.kreport" "$tmp/s2.kreport"

kreport2krona.py -r "$tmp/s1.kreport" -o "$tmp/s1.krona.txt"
test -s "$tmp/s1.krona.txt"
grep -qE '^50[[:space:]]+.*s__Escherichia_coli$' "$tmp/s1.krona.txt"

kreport2mpa.py -r "$tmp/s1.kreport" -o "$tmp/s1.mpa.txt"
test -s "$tmp/s1.mpa.txt"
grep -qE 'd__Bacteria\|p__Proteobacteria\|g__Escherichia\|s__Escherichia[ _]coli[[:space:]]+50$' "$tmp/s1.mpa.txt"

combine_kreports.py -r "$tmp/s1.kreport" "$tmp/s2.kreport" -o "$tmp/combined.kreport" --no-headers >/dev/null
test -s "$tmp/combined.kreport"
grep -q 'Escherichia coli' "$tmp/combined.kreport"
