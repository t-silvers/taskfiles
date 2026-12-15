#!/usr/bin/env bash
# Verify that an extracted Platon database directory contains all required files.
set -euo pipefail

db_dir=${1:-${PLATON_DB:-}}
if [ -z "$db_dir" ]; then
  printf 'ERROR: set DB or PLATON_DB to the extracted Platon database directory\n' >&2
  exit 1
fi

if [ ! -d "$db_dir" ] || [ ! -r "$db_dir" ] || [ ! -x "$db_dir" ]; then
  printf 'ERROR: Platon database directory not accessible: %s\n' "$db_dir" >&2
  exit 1
fi

required_files=(
  conjugation.h3f
  conjugation.h3i
  conjugation.h3m
  conjugation.h3p
  mobilization.h3f
  mobilization.h3i
  mobilization.h3m
  mobilization.h3p
  orit.nhr
  orit.nin
  orit.nsq
  replication.h3f
  replication.h3i
  replication.h3m
  replication.h3p
  ncbifam-amr.h3f
  ncbifam-amr.h3i
  ncbifam-amr.h3m
  ncbifam-amr.h3p
  ncbifam-amr.tsv
  rRNA.i1f
  rRNA.i1i
  rRNA.i1m
  rRNA.i1p
  mps.tsv
  mps.dmnd
  refseq-plasmids.tsv
  inc-types.fasta
  refseq-plasmids.nhr
  refseq-plasmids.nin
  refseq-plasmids.nsq
)

missing=0
for f in "${required_files[@]}"; do
  if [ ! -f "$db_dir/$f" ] || [ ! -r "$db_dir/$f" ]; then
    printf 'MISSING: %s/%s\n' "$db_dir" "$f" >&2
    missing=$((missing + 1))
  fi
done

if [ "$missing" -gt 0 ]; then
  printf 'ERROR: %d required Platon database file(s) missing in %s\n' "$missing" "$db_dir" >&2
  exit 1
fi
