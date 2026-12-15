#!/usr/bin/env bash
# Run offline VeryFastTree protein and nucleotide tree inference smoke tests on PATH.
set -euo pipefail

bin=${1:-VeryFastTree}
command -v "$bin" >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/prot.faa" <<'EOF'
>seq1
LCLYTHIGRNIYYGSYLYSETWNTTTMLLLITMATAFMGYVLPWGQMSFWGATVITNLFSAIPYIGTNLV
>seq2
LCLYTHIGRNIYYGSYLYSETWNTGIMLLLITMATAFMGYVLPWGQMSFWGATVITNLFSAIPYIGTNLV
>seq3
LCLYTHIGRNIYYGSYLYSETWNTGIMLLLITMATAFMGYVLPWGQMSFWGATVITNLFSAIPYIGTNLK
>seq4
LCLYTHIGRNIYYGSYLYSETWNTGIMLLLITMATAFMGYVLPWGQMSFWGATVITNLFSAIPYIGTDLK
EOF

cat >"$tmp/nuc.fna" <<'EOF'
>s1
ACGTACGTACGTACGTACGTACGTACGTACGT
>s2
ACGTACGTACGTACGTACGTACGTACGTTCGT
>s3
TCGTACGTACGTACGTACGTACGTACGTACGA
>s4
TCGTACGTACGTACGTACGTACGTACGTTCGA
EOF

"$bin" -quiet -threads 1 -out "$tmp/prot.nwk" "$tmp/prot.faa" >/dev/null 2>&1
"$bin" -quiet -threads 1 -double-precision -nt -gtr -out "$tmp/nuc.nwk" "$tmp/nuc.fna" >/dev/null 2>&1

for tree in "$tmp/prot.nwk" "$tmp/nuc.nwk"; do
  if [ ! -s "$tree" ]; then
    echo "Expected non-empty Newick tree missing: $tree" >&2
    exit 1
  fi
  content=$(cat "$tree")
  case "$content" in
    *"("*"seq1"*");"* | *"("*"s1"*");"*) ;;
    *)
      echo "Unexpected Newick tree output in $tree: $content" >&2
      exit 1
      ;;
  esac
done
