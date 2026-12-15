#!/usr/bin/env bash
# Dispatch non-interactive renv project lifecycle operations via Rscript.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: run-renv.sh <init|restore|snapshot|status|update>" >&2
  exit 2
fi

action=$1
project_dir=${TASK_RENV_PROJECT:-.}
abs_project=$(CDPATH='' cd -- "$project_dir" && pwd)

abs_lockfile=""
if [ -n "${TASK_RENV_LOCKFILE:-}" ]; then
  lock_parent=$(dirname -- "$TASK_RENV_LOCKFILE")
  lock_base=$(basename -- "$TASK_RENV_LOCKFILE")
  abs_lockfile="$(CDPATH='' cd -- "$lock_parent" && pwd)/$lock_base"
fi

cd -- "$abs_project"

TASK_RENV_ACTION="$action" \
  TASK_RENV_ABS_PROJECT="$abs_project" \
  TASK_RENV_ABS_LOCKFILE="$abs_lockfile" \
  Rscript - <<'EOF'
stopifnot(requireNamespace("renv", quietly = TRUE))

action <- Sys.getenv("TASK_RENV_ACTION")
project <- Sys.getenv("TASK_RENV_ABS_PROJECT")
lockfile <- Sys.getenv("TASK_RENV_ABS_LOCKFILE")

parse_pkgs <- function(raw) {
  if (!nzchar(raw)) {
    return(NULL)
  }
  pkgs <- unlist(strsplit(raw, "[,[:space:]]+"))
  pkgs <- pkgs[nzchar(pkgs)]
  if (length(pkgs) == 0L) NULL else pkgs
}

if (identical(action, "init")) {
  args <- list(
    project = project,
    bare = identical(Sys.getenv("TASK_RENV_BARE"), "true"),
    force = identical(Sys.getenv("TASK_RENV_FORCE"), "true"),
    restart = FALSE
  )
  bioc <- Sys.getenv("TASK_RENV_BIOCONDUCTOR")
  if (nzchar(bioc)) {
    args$bioconductor <- switch(bioc, "true" = TRUE, "false" = FALSE, bioc)
  }
  do.call(renv::init, args)
} else if (identical(action, "restore")) {
  args <- list(
    project = project,
    clean = identical(Sys.getenv("TASK_RENV_CLEAN"), "true"),
    strict = identical(Sys.getenv("TASK_RENV_STRICT"), "true"),
    prompt = FALSE
  )
  if (nzchar(lockfile)) args$lockfile <- lockfile
  pkgs <- parse_pkgs(Sys.getenv("TASK_RENV_PACKAGES"))
  if (!is.null(pkgs)) args$packages <- pkgs
  do.call(renv::restore, args)
} else if (identical(action, "snapshot")) {
  args <- list(
    project = project,
    force = identical(Sys.getenv("TASK_RENV_FORCE"), "true"),
    update = identical(Sys.getenv("TASK_RENV_UPDATE"), "true"),
    prompt = FALSE
  )
  if (nzchar(lockfile)) args$lockfile <- lockfile
  snap_type <- Sys.getenv("TASK_RENV_TYPE")
  if (nzchar(snap_type)) {
    if (!(snap_type %in% c("implicit", "explicit", "all", "custom"))) {
      stop("TYPE must be one of: implicit, explicit, all, custom", call. = FALSE)
    }
    args$type <- snap_type
  }
  do.call(renv::snapshot, args)
} else if (identical(action, "status")) {
  args <- list(
    project = project,
    cache = identical(Sys.getenv("TASK_RENV_CACHE"), "true")
  )
  if (nzchar(lockfile)) args$lockfile <- lockfile
  do.call(renv::status, args)
} else if (identical(action, "update")) {
  args <- list(
    project = project,
    check = identical(Sys.getenv("TASK_RENV_CHECK"), "true"),
    lock = identical(Sys.getenv("TASK_RENV_LOCK"), "true"),
    prompt = FALSE
  )
  pkgs <- parse_pkgs(Sys.getenv("TASK_RENV_PACKAGES"))
  if (!is.null(pkgs)) args$packages <- pkgs
  do.call(renv::update, args)
} else {
  stop("Unsupported renv action: ", action, call. = FALSE)
}
EOF
