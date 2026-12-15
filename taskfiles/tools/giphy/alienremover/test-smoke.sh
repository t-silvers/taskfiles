#!/usr/bin/env bash
# Run functional FASTQ decontamination smoke test against an AlienRemover binary.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: test-smoke.sh ALIENREMOVER_BIN" >&2
  exit 2
fi

bin=$1
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

printf '>alien\nACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT\n' >"$tmp/alien.fa"
printf '@r_alien\nACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGTACGT\n+\nIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII\n@r_keep\nGGGGTTTTCCCCAAAAGGGGTTTTCCCCAAAAGGGGTTTTCCCCAAAA\n+\nIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII\n' >"$tmp/reads.fq"

JAVA_OPTS="${JAVA_OPTS:--Xmx512m}" "$bin" -a "$tmp/alien.fa" -i "$tmp/reads.fq" -o "$tmp/out" -k 15
test -s "$tmp/out.fastq"
out=$(cat "$tmp/out.fastq")
case "$out" in *@r_keep*) ;; *) exit 1 ;; esac
case "$out" in *@r_alien*) exit 1 ;; *) ;; esac
