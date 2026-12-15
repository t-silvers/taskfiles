#!/usr/bin/env bash
# Run offline Rscript expression, script execution, and base stats smoke tests on PATH.
set -euo pipefail

out=$(Rscript --vanilla -e 'cat(6 * 7, "\n", sep = "")')
test "$out" = 42

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/smoke.R" <<'EOF'
args <- commandArgs(trailingOnly = TRUE)
label <- if (length(args) >= 1L) args[[1L]] else "none"
med <- stats::median(c(1, 3, 5, 7, 9))
cat(sprintf("%s:%g\n", label, med))
EOF

result=$(Rscript --vanilla -- "$tmp/smoke.R" alpha)
test "$result" = "alpha:5"
