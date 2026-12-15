#!/usr/bin/env bash
# Run an offline renv bare project init, snapshot, and status smoke test inside a temporary directory.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

proj="$tmp/project"
mkdir -p -- "$proj" "$tmp/root" "$tmp/cache"

RENV_PATHS_ROOT="$tmp/root" \
  RENV_PATHS_CACHE="$tmp/cache" \
  RENV_CONFIG_AUTOLOADER_ENABLED=FALSE \
  RENV_CONSENT=true \
  TASK_RENV_TEST_PROJECT="$proj" \
  Rscript --no-init-file --no-save --no-restore - <<'EOF'
stopifnot(requireNamespace("renv", quietly = TRUE))
options(renv.consent = TRUE)

proj <- Sys.getenv("TASK_RENV_TEST_PROJECT")
renv::init(project = proj, bare = TRUE, load = FALSE, restart = FALSE)
stopifnot(file.exists(file.path(proj, "renv.lock")))

renv::snapshot(project = proj, prompt = FALSE)
st <- renv::status(project = proj)
stopifnot(isTRUE(st$synchronized))
EOF
