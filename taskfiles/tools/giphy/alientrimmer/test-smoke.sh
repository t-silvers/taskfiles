#!/usr/bin/env bash
# Run functional adapter-trimming smoke test against an AlienTrimmer binary.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: test-smoke.sh ALIENTRIMMER_BIN" >&2
  exit 2
fi

exe=$1
out=$("$exe")
case "$out" in *AlienTrimmer*) ;; *) exit 1 ;; esac

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

printf '>adapter\nAGATCGGAAGAGCACACGTCTGAACTCCAGTCAC\n' >"$tmp/aliens.fa"
printf '@r1\nTTCGTAATTGAGTTCCATCAAGAGCAAACTTATCGAGATCGAGTCAATTATTAACGTGTTCAATCAAGATCGGAAGAGCACACGTCTGAACTCCAGTCAC\n+\nIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII\n' >"$tmp/reads.fq"

"$exe" -i "$tmp/reads.fq" -a "$tmp/aliens.fa" -o "$tmp/trim"
test -s "$tmp/trim.fastq"
trimmed=$(cat "$tmp/trim.fastq")
case "$trimmed" in *TTCGTAATTGAGTTCCATCAAGAGCAAACTTATCGAGATCGAGTCAATTATTAACGTGTTCAATCA*) ;; *) exit 1 ;; esac
case "$trimmed" in *AGATCGGAAGAGCACACGTCTGAACTCCAGTCAC*) exit 1 ;; *) ;; esac
