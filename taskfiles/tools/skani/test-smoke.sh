#!/usr/bin/env bash
# Run offline skani dist, sketch, search, and triangle smoke tests on deterministic synthetic FASTA genomes.
set -euo pipefail

command -v skani >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# Generate two ~24 kbp deterministic pseudo-random genomes differing at ~1% of positions (~99% ANI).
awk -v g1="$tmp/g1.fa" -v g2="$tmp/g2.fa" 'BEGIN {
  bases = "ACGT"
  s = 123456789
  print ">genome1" > g1
  print ">genome2" > g2
  for (line = 0; line < 300; line++) {
    r1 = ""
    r2 = ""
    for (i = 0; i < 80; i++) {
      s = (1103515245 * s + 12345) % 2147483648
      b = int(s / 65536) % 4
      c1 = substr(bases, b + 1, 1)
      if ((line * 80 + i) % 100 == 50) {
        c2 = substr(bases, ((b + 1) % 4) + 1, 1)
      } else {
        c2 = c1
      }
      r1 = r1 c1
      r2 = r2 c2
    }
    print r1 > g1
    print r2 > g2
  }
  close(g1)
  close(g2)
}'

dist_out=$(skani dist --small-genomes -t 1 "$tmp/g1.fa" "$tmp/g2.fa")
grep -Fq 'Ref_file' <<<"$dist_out"
grep -Fq 'g2.fa' <<<"$dist_out"

skani sketch -c 30 -m 200 -t 1 "$tmp/g1.fa" "$tmp/g2.fa" -o "$tmp/db"
search_out=$(skani search -d "$tmp/db" -t 1 "$tmp/g1.fa")
grep -Fq 'Ref_file' <<<"$search_out"
grep -Fq 'g2.fa' <<<"$search_out"

tri_out=$(skani triangle --small-genomes -t 1 "$tmp/g1.fa" "$tmp/g2.fa")
grep -Fq 'g1.fa' <<<"$tri_out"
grep -Fq 'g2.fa' <<<"$tri_out"
