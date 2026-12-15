#!/usr/bin/env bash
# Run functional contig_info.sh assembly statistics smoke test using binary on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat <<'EOF' >"$tmp/contigs.fna"
>c1
ACGTACGTACGTACGTACGT
>c2
GGGGCCCCAA
EOF

out=$(contig_info.sh -t "$tmp/contigs.fna")
printf '%s\n' "$out" | awk -F'\t' '
  NR == 1 && $1 == "#File" && $2 == "Nseq" && $23 == "N50" { hdr = 1 }
  NR == 2 && $1 == "contigs.fna" && $2 == 2 && $3 == 30 && $23 == 20 && $26 == 1 { row = 1 }
  END { exit !(hdr && row) }
'
