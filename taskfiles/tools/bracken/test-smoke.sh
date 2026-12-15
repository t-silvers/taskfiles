#!/usr/bin/env bash
# Run functional Bracken species abundance re-estimation smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir -p -- "$tmp/db"

cat >"$tmp/sample.kreport" <<'EOF'
50.00	100	100	U	0	unclassified
50.00	100	0	R	1	root
50.00	100	0	D	2	  Bacteria
50.00	100	0	P	1224	    Proteobacteria
50.00	100	50	G	561	      Escherichia
25.00	50	50	S	562	        Escherichia coli
EOF

cat >"$tmp/db/database100mers.kmer_distrib" <<'EOF'
mapped_taxid	genome_taxids:kmers_mapped:total_genome_kmers
561	562:200:1000
562	562:800:1000
EOF

bracken -d "$tmp/db" -i "$tmp/sample.kreport" -o "$tmp/abundance.tsv" -r 100 -l S -t 10 >/dev/null
test -s "$tmp/abundance.tsv"
grep -qE '^Escherichia coli[[:space:]]+562[[:space:]]+S[[:space:]]+50[[:space:]]+50[[:space:]]+100[[:space:]]' "$tmp/abundance.tsv"
