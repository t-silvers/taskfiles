#!/usr/bin/env bash
# Run functional miniprot genome indexing and protein-to-genome PAF/GFF3 smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

genome='CGTACGATCGTAGCTGATCGATGTGCAAAGACCGTAAAGAATGCCAGTGGTGGAACAACTGCGGTTTCAACTGGAACATCGGTGCTCGTGACCAGGACGCTAACTCTGAATGCGACTTCTTCGCTCTGCGTTACACCAAAACCTGCCTGAACGTTACCCACGTTTACAACGCTCAGGTTCGTTGGACCGTTCGTCCGGTTTAATAGCTAGCGATCGTACGTAG'
protein='MCKDRKECQWWNNCGFNWNIGARDQDANSECDFFALRYTKTCLNVTHVYNAQVRWTVRPV'

printf '>ref1\n%s\n' "$genome" >"$tmp/ref.fa"
printf '>prot1\n%s\n' "$protein" >"$tmp/prot.faa"

miniprot -t 1 -d "$tmp/ref.mpi" "$tmp/ref.fa" 2>/dev/null
test -s "$tmp/ref.mpi"

miniprot -t 1 "$tmp/ref.mpi" "$tmp/prot.faa" >"$tmp/aln.paf" 2>/dev/null
test -s "$tmp/aln.paf"
grep -qE '^prot1[[:space:]]+60[[:space:]]+0[[:space:]]+60[[:space:]]+\+[[:space:]]+ref1[[:space:]]+223[[:space:]]+20[[:space:]]+200[[:space:]]' "$tmp/aln.paf"

miniprot -t 1 --gff "$tmp/ref.mpi" "$tmp/prot.faa" >"$tmp/aln.gff" 2>/dev/null
test -s "$tmp/aln.gff"
grep -q '^##gff-version 3' "$tmp/aln.gff"
grep -qE '^ref1[[:space:]]+miniprot[[:space:]]+CDS[[:space:]]+21[[:space:]]+203[[:space:]]' "$tmp/aln.gff"
