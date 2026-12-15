#!/usr/bin/env bash
# Run an offline Nextflow DSL2 workflow smoke test in an isolated temp workspace.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/main.nf" <<'EOF'
process SAY_HELLO {
  output:
    stdout

  script:
  """
  printf 'nextflow-smoke-ok\n'
  """
}

workflow {
  SAY_HELLO().view { it.trim() }
}
EOF

out=$(cd "$tmp" && NXF_OFFLINE=true nextflow -log "$tmp/nextflow.log" run "$tmp/main.nf" -work-dir "$tmp/work")
grep -Fq 'nextflow-smoke-ok' <<<"$out"
