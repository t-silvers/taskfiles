#!/usr/bin/env bash
# Run functional Plass protein and PenguiN nucleotide assembly smoke tests on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# Two 210 nt coding reads sharing a 150 nt (50 aa) overlap across a 270 nt ORF.
r1='ATGCGTTTCTCTGACAACCTGGCTAAAATCCTGGATAAGTACGAAAACCTTGGTAATAAACTGTCCTCTGGCATCATGGGTGACGAATTCGTTAAAGCTTCTAAAGAGTATGCAGAACTCGAAGATGTAGTTGCTAAGATTAAGGAGTACAACAAAGCAAAATCCGAACTGGAGGAAGCTAACAATTTCAAGCTCGAAGTTGGTCTGGAT'
r2='CTGTCCTCTGGCATCATGGGTGACGAATTCGTTAAAGCTTCTAAAGAGTATGCAGAACTCGAAGATGTAGTTGCTAAGATTAAGGAGTACAACAAAGCAAAATCCGAACTGGAGGAAGCTAACAATTTCAAGCTCGAAGTTGGTCTGGATAACGCTACCCTGGAAATGATCGAAGATGAAATCCACACCCTGGAGAACAGCCTGCCGTAA'

printf '>r1\n%s\n>r2\n%s\n' "$r1" "$r2" >"$tmp/reads.fa"

plass assemble "$tmp/reads.fa" "$tmp/proteins.fa" "$tmp/tmp_plass" \
  --filter-proteins 0 --num-iterations 2 --threads 1 -v 0
test -s "$tmp/proteins.fa"
grep -q '^>' "$tmp/proteins.fa"

penguin nuclassemble "$tmp/reads.fa" "$tmp/nucl.fa" "$tmp/tmp_nucl" \
  --min-contig-len 150 --num-iterations 2 --threads 1 -v 0
test -s "$tmp/nucl.fa"
grep -q '^>' "$tmp/nucl.fa"

penguin guided_nuclassemble "$tmp/reads.fa" "$tmp/guided.fa" "$tmp/tmp_guided" \
  --min-contig-len 150 --num-iterations 2 --threads 1 -v 0
test -s "$tmp/guided.fa"
grep -q '^>' "$tmp/guided.fa"
