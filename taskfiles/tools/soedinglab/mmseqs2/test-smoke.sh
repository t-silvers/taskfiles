#!/usr/bin/env bash
# Run functional MMseqs2 createdb, easy-search, and easy-cluster smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

seq1='MRFSDNLAKILDKYENLGNKLSSGIMGDEFVKASKEYAELEDVVAKIKEYNKAKSELEEA'
seq2='MRFSDNLAKILDKYENLGNKLSSGIMGDEFVKASKEYAELEDVVAKIKEYNKAKSELEEK'
seq3='MEYKNTLLMPKTEFPMRGNLPKREPAMQEKWAEMNIYEKVQEHTKGRPLFVLHDGPPYAN'

printf '>s1\n%s\n>s2\n%s\n>s3\n%s\n' "$seq1" "$seq2" "$seq3" >"$tmp/db.fa"
printf '>q1\n%s\n' "$seq1" >"$tmp/query.fa"

mmseqs createdb "$tmp/db.fa" "$tmp/seqdb" --threads 1 -v 0
test -s "$tmp/seqdb"
test -s "$tmp/seqdb.dbtype"

mmseqs easy-search "$tmp/query.fa" "$tmp/db.fa" "$tmp/aln.m8" "$tmp/tmp_search" --threads 1 -v 0
test -s "$tmp/aln.m8"
grep -qE '^q1[[:space:]]+s1[[:space:]]' "$tmp/aln.m8"

mmseqs easy-cluster "$tmp/db.fa" "$tmp/clu" "$tmp/tmp_cluster" --min-seq-id 0.5 -c 0.8 --threads 1 -v 0
test -s "$tmp/clu_cluster.tsv"
test -s "$tmp/clu_rep_seq.fasta"
grep -q '^>' "$tmp/clu_rep_seq.fasta"
