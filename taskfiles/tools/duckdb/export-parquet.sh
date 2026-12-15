#!/usr/bin/env bash
# Export a DuckDB SQL query result to a Parquet file safely.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: export-parquet.sh SQL OUTPUT" >&2
  exit 2
fi

sql=$1
output=$2

# Strip trailing whitespace and semicolons so SQL embeds cleanly inside COPY (...).
while :; do
  case "$sql" in
    *[[:space:]] | *';')
      sql=${sql%?}
      ;;
    *)
      break
      ;;
  esac
done

if [ -z "$sql" ]; then
  echo "SQL query must not be empty" >&2
  exit 2
fi

esc_output=${output//\'/\'\'}
copy_opts="FORMAT parquet"
if [ -n "${COMPRESSION:-}" ]; then
  case "$COMPRESSION" in
    uncompressed | snappy | gzip | zstd | brotli | lz4 | lz4_raw)
      copy_opts="$copy_opts, COMPRESSION '$COMPRESSION'"
      ;;
    *)
      echo "Unsupported Parquet compression codec: $COMPRESSION" >&2
      exit 2
      ;;
  esac
fi

args=()
if [ "${READONLY:-}" = "true" ] || [ "${READONLY:-}" = "1" ]; then
  args+=(-readonly)
fi
if [ -n "${FLAGS:-}" ]; then
  IFS=' ' read -r -a extra_flags <<<"$FLAGS"
  args+=(${extra_flags[@]+"${extra_flags[@]}"})
fi
if [ -n "${DB:-}" ]; then
  args+=("$DB")
fi
args+=(-c "COPY ($sql) TO '$esc_output' ($copy_opts);")

duckdb "${args[@]}"
