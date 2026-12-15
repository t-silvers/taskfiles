#!/usr/bin/env bash
# Install one or more CRAN R packages via Rscript and verify each loads cleanly.
set -euo pipefail

if [ -z "${PACKAGES:-}" ]; then
  echo "PACKAGES must not be empty" >&2
  exit 2
fi

TASK_R_PACKAGES="$PACKAGES" \
  TASK_R_LIB="${LIB:-}" \
  TASK_R_REPOS="${REPOS:-https://cloud.r-project.org}" \
  TASK_R_N_CPUS="${N_CPUS:-}" \
  TASK_R_DEPENDENCIES="${DEPENDENCIES:-NA}" \
  Rscript --vanilla - <<'EOF'
raw_pkgs <- Sys.getenv("TASK_R_PACKAGES")
pkgs <- unlist(strsplit(raw_pkgs, "[,[:space:]]+"))
pkgs <- pkgs[nzchar(pkgs)]
if (length(pkgs) == 0L) {
  stop("No package names parsed from PACKAGES", call. = FALSE)
}

lib_dir <- Sys.getenv("TASK_R_LIB")
repos <- Sys.getenv("TASK_R_REPOS")
n_cpus_raw <- Sys.getenv("TASK_R_N_CPUS")
deps_raw <- Sys.getenv("TASK_R_DEPENDENCIES")

deps <- switch(
  deps_raw,
  "TRUE" = TRUE,
  "FALSE" = FALSE,
  "NA" = NA,
  stop("DEPENDENCIES must be NA, TRUE, or FALSE", call. = FALSE)
)

args <- list(
  pkgs = pkgs,
  repos = c(CRAN = repos),
  dependencies = deps
)

if (nzchar(lib_dir)) {
  .libPaths(c(lib_dir, .libPaths()))
  args$lib <- lib_dir
}

if (nzchar(n_cpus_raw)) {
  n_cpus <- suppressWarnings(as.integer(n_cpus_raw))
  if (is.na(n_cpus) || n_cpus < 1L) {
    stop("N_CPUS must be a positive integer", call. = FALSE)
  }
  args$Ncpus <- n_cpus
}

do.call(install.packages, args)

lib_loc <- if (nzchar(lib_dir)) lib_dir else NULL
missing_pkgs <- pkgs[!vapply(pkgs, requireNamespace, logical(1L), lib.loc = lib_loc, quietly = TRUE)]
if (length(missing_pkgs) > 0L) {
  stop("Failed to install R package(s): ", paste(missing_pkgs, collapse = ", "), call. = FALSE)
}
EOF
