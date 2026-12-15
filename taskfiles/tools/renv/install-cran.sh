#!/usr/bin/env bash
# Install renv from CRAN (optionally pinning VERSION via CRAN Archive) into an isolated R_libs directory under PREFIX.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: install-cran.sh PREFIX" >&2
  exit 2
fi

prefix=${1%/}
if [ -z "$prefix" ]; then
  echo "PREFIX must not be empty or '/'" >&2
  exit 2
fi

parent_dir=$(dirname -- "$prefix")
prefix_base=$(basename -- "$prefix")
abs_prefix="$(CDPATH='' cd -- "$parent_dir" && pwd)/$prefix_base"
lib_dir="$abs_prefix/R_libs"

mkdir -p -- "$lib_dir"

TASK_RENV_LIB_DIR="$lib_dir" \
  TASK_RENV_CRAN_MIRROR="${CRAN_MIRROR:-https://cloud.r-project.org}" \
  TASK_RENV_VERSION="${VERSION:-}" \
  Rscript --vanilla - <<'EOF'
lib_dir <- Sys.getenv("TASK_RENV_LIB_DIR")
cran_mirror <- sub("/$", "", Sys.getenv("TASK_RENV_CRAN_MIRROR"))
renv_version <- Sys.getenv("TASK_RENV_VERSION")

.libPaths(c(lib_dir, .libPaths()))
options(repos = c(CRAN = cran_mirror))

if (!nzchar(renv_version)) {
  install.packages("renv", lib = lib_dir, repos = c(CRAN = cran_mirror))
} else {
  avail <- available.packages(repos = c(CRAN = cran_mirror))
  current_ver <- if ("renv" %in% rownames(avail)) avail[["renv", "Version"]] else ""
  if (identical(current_ver, renv_version)) {
    install.packages("renv", lib = lib_dir, repos = c(CRAN = cran_mirror))
  } else {
    archive_url <- sprintf("%s/src/contrib/Archive/renv/renv_%s.tar.gz", cran_mirror, renv_version)
    install.packages(archive_url, repos = NULL, type = "source", lib = lib_dir)
  }
}

stopifnot(requireNamespace("renv", lib.loc = lib_dir, quietly = TRUE))
installed_ver <- as.character(packageVersion("renv", lib.loc = lib_dir))
if (nzchar(renv_version) && !identical(installed_ver, renv_version)) {
  stop("Expected renv ", renv_version, ", but installed ", installed_ver, call. = FALSE)
}
cat("Installed renv", installed_ver, "to", lib_dir, "\n")
EOF
