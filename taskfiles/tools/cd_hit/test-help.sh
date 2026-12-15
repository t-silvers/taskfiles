#!/usr/bin/env bash
# Verify core CD-HIT binaries on PATH print version banners (upstream -h exits 1).
set -euo pipefail

progs=(
  cd-hit
  cd-hit-est
  cd-hit-2d
  cd-hit-est-2d
  cd-hit-div
  cd-hit-454
)

for prog in "${progs[@]}"; do
  command -v "$prog" >/dev/null
  out=$("$prog" -h 2>&1 || true)
  case "$out" in
    *"CD-HIT version"*) ;;
    *)
      echo "Unexpected $prog -h output: $out" >&2
      exit 1
      ;;
  esac
done
