#!/usr/bin/env bash
# Verify a file against a single-line .md5 file or multi-entry md5sum.txt manifest (macOS + Linux portable).
set -euo pipefail

if [ "$#" -lt 2 ] || [ "$#" -gt 3 ]; then
  echo "Usage: verify-md5.sh FILE MD5_FILE [ENTRY_NAME]" >&2
  exit 2
fi

file=$1
md5_file=$2
entry_name=${3:-}

if [ ! -f "$file" ]; then
  echo "File not found: $file" >&2
  exit 1
fi
if [ ! -f "$md5_file" ]; then
  echo "MD5 file not found: $md5_file" >&2
  exit 1
fi

# Count non-empty, non-comment lines (stripping optional CR).
non_empty_lines=$(
  LC_ALL=C awk '
    { sub(/\r$/, "") }
    /^[[:space:]]*$/ || /^[[:space:]]*#/ { next }
    { n++ }
    END { print n + 0 }
  ' <"$md5_file"
)

if [ -n "$entry_name" ] || [ "$non_empty_lines" -gt 1 ]; then
  lookup=${entry_name:-$(basename -- "$file")}
  while [[ "$lookup" == ./* ]]; do
    lookup=${lookup#./}
  done
  # Match GNU/coreutils ("<hex>  <path>" or "<hex> *<path>") and BSD ("MD5 (<path>) = <hex>").
  # Avoid regex interval quantifiers ({32}) for mawk 1.3.4 (Debian 12 / Ubuntu 22.04) portability.
  matches=$(
    LC_ALL=C MD5_LOOKUP="$lookup" awk '
      function is_md5(s) {
        return length(s) == 32 && s ~ /^[0-9A-Fa-f]+$/
      }
      function norm_path(p) {
        sub(/^\*/, "", p)
        while (substr(p, 1, 2) == "./") p = substr(p, 3)
        return p
      }
      BEGIN {
        name = ENVIRON["MD5_LOOKUP"]
        want_base = (index(name, "/") == 0)
      }
      {
        sub(/\r$/, "")
        if ($0 ~ /^[[:space:]]*$/ || $0 ~ /^[[:space:]]*#/) next
        digest = ""
        path = ""
        if ($0 ~ /^[0-9A-Fa-f]+[[:space:]]+/ && is_md5($1)) {
          digest = tolower($1)
          rest = substr($0, 33)
          sub(/^[[:space:]]+/, "", rest)
          path = norm_path(rest)
        } else if ($0 ~ /^MD5 \(.+\) = [0-9A-Fa-f]+[[:space:]]*$/) {
          rest = $0
          sub(/^MD5 \(/, "", rest)
          idx = match(rest, /\) = [0-9A-Fa-f]+[[:space:]]*$/)
          if (idx > 0) {
            tail = substr(rest, idx + 4)
            sub(/[[:space:]]*$/, "", tail)
            if (is_md5(tail)) {
              path = norm_path(substr(rest, 1, idx - 1))
              digest = tolower(tail)
            }
          }
        }
        if (digest == "" || path == "") next
        base = path
        sub(/^.*\//, "", base)
        if (path == name || (want_base && base == name)) {
          print digest
        }
      }
    ' <"$md5_file"
  )
  match_count=$(printf '%s\n' "$matches" | awk 'NF { n++ } END { print n + 0 }')
  if [ "$match_count" -gt 1 ]; then
    echo "Ambiguous MD5 manifest entry in $md5_file for '$lookup' ($match_count matches; pass full ENTRY path)" >&2
    exit 1
  fi
  expected=$matches
else
  expected=$(
    LC_ALL=C awk '
      function is_md5(s) {
        return length(s) == 32 && s ~ /^[0-9A-Fa-f]+$/
      }
      {
        sub(/\r$/, "")
        if ($0 ~ /^[[:space:]]*$/ || $0 ~ /^[[:space:]]*#/) next
        if ($0 ~ /^[0-9A-Fa-f]+([[:space:]]|$)/ && is_md5($1)) {
          print tolower($1)
          exit
        }
        if ($0 ~ /^MD5 \(.+\) = [0-9A-Fa-f]+[[:space:]]*$/) {
          sub(/^.* = /, "")
          sub(/[[:space:]]*$/, "")
          if (is_md5($0)) print tolower($0)
          exit
        }
        exit
      }
    ' <"$md5_file"
  )
fi

if [ -z "$expected" ] || ! (
  LC_ALL=C
  [[ "$expected" =~ ^[0-9a-f]{32}$ ]]
); then
  echo "Valid MD5 checksum not found in $md5_file${entry_name:+ for entry $entry_name}: ${expected:-<empty>}" >&2
  exit 1
fi

if command -v md5sum >/dev/null 2>&1; then
  raw=$(md5sum <"$file")
  actual=$(printf '%s\n' "$raw" | LC_ALL=C awk '{ print tolower($1) }')
elif command -v md5 >/dev/null 2>&1; then
  raw=$(md5 -q <"$file")
  actual=$(printf '%s\n' "$raw" | LC_ALL=C tr '[:upper:]' '[:lower:]')
else
  echo "Neither md5sum nor md5 is installed" >&2
  exit 127
fi

if [ "$actual" != "$expected" ]; then
  printf 'MD5 mismatch for %s\n  expected: %s\n  actual:   %s\n' "$file" "$expected" "$actual" >&2
  exit 1
fi

printf 'MD5 ok: %s\n' "$file"
