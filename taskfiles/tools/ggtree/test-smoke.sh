#!/usr/bin/env bash
# Run functional ggtree Newick parsing and PDF rendering smoke test via Rscript on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

GGTREE_SMOKE_OUT="$tmp/tree.pdf" Rscript - <<'EOF'
suppressPackageStartupMessages({
  library(ape)
  library(ggplot2)
  library(ggtree)
})

tr <- ape::read.tree(text = "((A:1,B:1):1,C:2);")
p <- ggtree::ggtree(tr) + ggtree::geom_tiplab()
ggplot2::ggsave(Sys.getenv("GGTREE_SMOKE_OUT"), plot = p, width = 4, height = 3)
EOF

test -s "$tmp/tree.pdf"
