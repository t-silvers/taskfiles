#!/usr/bin/env bash
# Run offline Snakemake dry-run, DAG generation, and single-core execution smoke tests.
set -euo pipefail

command -v snakemake >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/Snakefile" <<'EOF'
rule all:
    input:
        "out.txt"


rule hello:
    output:
        "out.txt"
    shell:
        "printf 'snakemake-smoke-ok\n' > {output}"
EOF

dry_out=$(snakemake -s "$tmp/Snakefile" -d "$tmp" --cores 1 --dry-run)
grep -Fq 'hello' <<<"$dry_out"

dag_out=$(snakemake -s "$tmp/Snakefile" -d "$tmp" --cores 1 --dag)
grep -Fq 'digraph snakemake_dag' <<<"$dag_out"

snakemake -s "$tmp/Snakefile" -d "$tmp" --cores 1
grep -Fq 'snakemake-smoke-ok' "$tmp/out.txt"
