#!/usr/bin/env bash
# Offline pyGenomeTracks smoke test exercising make_tracks_file and pyGenomeTracks on PATH.
set -euo pipefail

command -v make_tracks_file >/dev/null
command -v pyGenomeTracks >/dev/null

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/genes.bed" <<'EOF'
chr1	100	450	geneA	0	+
chr1	600	900	geneB	0	-
EOF

make_tracks_file --trackFiles "$tmp/genes.bed" --out "$tmp/tracks.ini"

if [ ! -s "$tmp/tracks.ini" ] || ! grep -q "genes.bed" "$tmp/tracks.ini"; then
  echo "Expected make_tracks_file to write a tracks.ini referencing genes.bed" >&2
  exit 1
fi

MPLBACKEND=Agg pyGenomeTracks \
  --tracks "$tmp/tracks.ini" \
  --region chr1:1-1000 \
  --outFileName "$tmp/region.png"

if [ ! -s "$tmp/region.png" ]; then
  echo "Expected non-empty plot image at $tmp/region.png" >&2
  exit 1
fi
