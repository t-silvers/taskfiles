#!/usr/bin/env bash
# Run offline functional Kraken 2 DB build, classification, and inspect smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

db="$tmp/db"
mkdir -p -- "$db/taxonomy"

cat >"$db/taxonomy/nodes.dmp" <<'EOF'
1	|	1	|	no rank	|
2	|	1	|	superkingdom	|
1224	|	2	|	phylum	|
561	|	1224	|	genus	|
562	|	561	|	species	|
EOF

cat >"$db/taxonomy/names.dmp" <<'EOF'
1	|	root	|		|	scientific name	|
2	|	Bacteria	|		|	scientific name	|
1224	|	Proteobacteria	|		|	scientific name	|
561	|	Escherichia	|		|	scientific name	|
562	|	Escherichia coli	|		|	scientific name	|
EOF

ref_seq="AGCTTTTCATTCTGACTGCAACGGGCAATATGTCTCTGTGTGGATTAAAAAAAGAGTGTCTGATAGCAGCTTCTGAACTGGTTACCTGCCGTGAGTAAATTAAAATTTTATTGACTTAGGTCACTAAATACTTTAACCAATATAGGCATAGCGCACAGACAGATAAAAATTACAGAGTACACAACATCCATGAAACGCATTAGCACCACCATTACCACCACCATCACCATTACCACAGGTAACGGTGCGGGCTGA"

cat >"$tmp/ref.fa" <<EOF
>ecoli_ref|kraken:taxid|562
${ref_seq}
EOF

cat >"$tmp/reads.fa" <<EOF
>read1
${ref_seq:0:120}
>read2
CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
EOF

kraken2-build --add-to-library "$tmp/ref.fa" --db "$db" --no-masking >/dev/null 2>&1
kraken2-build --build --db "$db" --threads 1 >/dev/null 2>&1

test -s "$db/hash.k2d"
test -s "$db/opts.k2d"
test -s "$db/taxo.k2d"

kraken2 --db "$db" --threads 1 --output "$tmp/out.kraken" --report "$tmp/out.kreport" "$tmp/reads.fa" >/dev/null 2>&1

test -s "$tmp/out.kraken"
test -s "$tmp/out.kreport"
grep -qE '^C[[:space:]]+read1[[:space:]]+562[[:space:]]' "$tmp/out.kraken"
grep -qE '^U[[:space:]]+read2[[:space:]]+0[[:space:]]' "$tmp/out.kraken"
grep -q 'Escherichia coli' "$tmp/out.kreport"

kraken2-inspect --db "$db" --threads 1 --skip-counts >"$tmp/inspect.txt" 2>/dev/null
test -s "$tmp/inspect.txt"
