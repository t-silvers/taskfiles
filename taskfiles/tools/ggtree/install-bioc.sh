#!/usr/bin/env bash
# Install Bioconductor ggtree (and optional companion packages) into an isolated R_libs directory under PREFIX.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <prefix>" >&2
  exit 2
fi

prefix=$1
parent_dir=$(dirname "$prefix")
prefix_base=$(basename "$prefix")
abs_prefix="$(CDPATH='' cd -- "$parent_dir" && pwd)/$prefix_base"
lib_dir="$abs_prefix/R_libs"

mkdir -p -- "$lib_dir"

GGTREE_LIB_DIR="$lib_dir" \
  GGTREE_CRAN_MIRROR="${CRAN_MIRROR:-https://cloud.r-project.org}" \
  GGTREE_BIOC_VERSION="${BIOC_VERSION:-}" \
  GGTREE_EXTRAS="${EXTRAS:-false}" \
  Rscript - <<'EOF'
lib_dir <- Sys.getenv("GGTREE_LIB_DIR")
cran_mirror <- Sys.getenv("GGTREE_CRAN_MIRROR")
bioc_version <- Sys.getenv("GGTREE_BIOC_VERSION")
install_extras <- identical(Sys.getenv("GGTREE_EXTRAS"), "true")

.libPaths(c(lib_dir, .libPaths()))
options(repos = c(CRAN = cran_mirror))

if (!requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager", lib = lib_dir)
}

bioc_pkgs <- if (install_extras) c("ggtree", "ggtreeExtra") else "ggtree"
if (nzchar(bioc_version)) {
  BiocManager::install(bioc_pkgs, version = bioc_version, lib = lib_dir, ask = FALSE, update = FALSE)
} else {
  BiocManager::install(bioc_pkgs, lib = lib_dir, ask = FALSE, update = FALSE)
}

if (install_extras) {
  cran_pkgs <- c(
    "ape", "ggplot2", "cowplot", "patchwork",
    "ggpubr", "RColorBrewer", "viridis", "scales"
  )
  install.packages(cran_pkgs, lib = lib_dir)
}

stopifnot(requireNamespace("ggtree", lib.loc = lib_dir, quietly = TRUE))
cat("Installed ggtree", as.character(packageVersion("ggtree", lib.loc = lib_dir)), "to", lib_dir, "\n")
EOF
