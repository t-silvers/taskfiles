#!/usr/bin/env bash
# Atomically download one HTTP(S) URL per line without overwriting existing files.
set -euo pipefail
export LC_ALL=C

if [ "$#" -ne 2 ]; then
  echo "Usage: download-batch.sh URLS_FILE DEST_DIR" >&2
  exit 2
fi

urls_file=$1
dest_dir=$2

if [ ! -f "$urls_file" ]; then
  echo "Batch download failed: URL list not found: $urls_file" >&2
  exit 1
fi
if [ ! -d "$dest_dir" ]; then
  echo "Batch download failed: Destination directory does not exist: $dest_dir" >&2
  exit 1
fi

urldecode() {
  local s=$1 out="" hex ch
  while [ -n "$s" ]; do
    case "$s" in
      %[0-9A-Fa-f][0-9A-Fa-f]*)
        hex=${s:1:2}
        [ "$hex" != "00" ] || return 1
        printf -v ch '%b' "\\x$hex"
        out+=$ch
        s=${s:3}
        ;;
      *)
        out+=${s:0:1}
        s=${s:1}
        ;;
    esac
  done
  REPLY=$out
}

validate_authority() {
  local authority=$1 host="" port="" has_port=0
  [ -n "$authority" ] || return 1
  [[ "$authority" != *@* ]] || return 1

  if [[ "$authority" == \[* ]]; then
    [[ "$authority" == *\]* ]] || return 1
    host=${authority#\[}
    host=${host%%\]*}
    local rest=${authority#*\]}
    [ -n "$host" ] || return 1
    if [ -n "$rest" ]; then
      [[ "$rest" == :* ]] || return 1
      port=${rest#:}
      has_port=1
    fi
  elif [[ "$authority" == *:* ]]; then
    host=${authority%:*}
    port=${authority##*:}
    [ -n "$host" ] || return 1
    [[ "$host" != *:* ]] || return 1
    has_port=1
  else
    host=$authority
  fi

  if [ "$has_port" -eq 1 ]; then
    [[ "$port" =~ ^[0-9]+$ ]] || return 1
    [ "${#port}" -le 5 ] || return 1
    ((10#$port >= 1 && 10#$port <= 65535)) || return 1
  fi
}

urls=()
targets=()
seen=$'\n'
line_no=0
first_line=1

while IFS= read -r raw || [ -n "$raw" ]; do
  line_no=$((line_no + 1))
  if [ "$first_line" -eq 1 ]; then
    raw=${raw#$'\xef\xbb\xbf'}
    first_line=0
  fi
  raw=${raw%$'\r'}

  url=$raw
  url=${url#"${url%%[! $'\t']*}"}
  url=${url%"${url##*[! $'\t']}"}
  [ -z "$url" ] && continue
  [[ "$url" == \#* ]] && continue

  if [[ "$url" =~ [[:cntrl:][:space:]] ]] || [[ ! "$url" =~ ^https?:// ]]; then
    echo "Batch download failed: Line $line_no: expected an HTTP(S) URL without embedded credentials" >&2
    exit 1
  fi

  no_scheme=${url#*://}
  authority=${no_scheme%%[/?#]*}
  if ! validate_authority "$authority"; then
    echo "Batch download failed: Line $line_no: expected an HTTP(S) URL without embedded credentials" >&2
    exit 1
  fi

  path_part=${no_scheme#"$authority"}
  path_part=${path_part%%[?#]*}
  raw_name=${path_part##*/}
  if ! urldecode "$raw_name"; then
    echo "Batch download failed: Line $line_no: URL has no safe filename; use tools:curl:download instead" >&2
    exit 1
  fi
  name=$REPLY

  if [ -z "$name" ] || [ "$name" = "." ] || [ "$name" = ".." ] ||
    [[ "$name" == */* ]] || [[ "$name" == *\\* ]] || [[ "$name" =~ [[:cntrl:]] ]]; then
    echo "Batch download failed: Line $line_no: URL has no safe filename; use tools:curl:download instead" >&2
    exit 1
  fi

  target="${dest_dir%/}/$name"
  if [[ "$seen" == *$'\n'"$name"$'\n'* ]] || [ -e "$target" ] || [ -L "$target" ]; then
    echo "Batch download failed: Refusing duplicate or existing destination: $target" >&2
    exit 1
  fi
  seen+="$name"$'\n'
  urls+=("$url")
  targets+=("$target")
done <"$urls_file"

if [ "${#urls[@]}" -eq 0 ]; then
  echo "Batch download failed: URL list contains no downloads" >&2
  exit 1
fi

current_tmp=""
cleanup() {
  if [ -n "$current_tmp" ]; then
    rm -rf -- "$current_tmp"
  fi
}
trap cleanup EXIT INT TERM

for i in "${!urls[@]}"; do
  current_tmp=$(mktemp -d -- "${dest_dir%/}/.download-XXXXXX")
  payload="$current_tmp/payload"
  curl --fail --globoff --location --show-error \
    --proto =http,https --proto-redir =http,https \
    --output "$payload" -- "${urls[$i]}"
  # Publish only a complete transfer; ln refuses concurrent clobbering.
  ln -- "$payload" "${targets[$i]}"
  rm -rf -- "$current_tmp"
  current_tmp=""
  printf '%s\n' "${targets[$i]}"
done
