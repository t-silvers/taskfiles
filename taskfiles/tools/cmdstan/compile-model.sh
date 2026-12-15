#!/usr/bin/env bash
# Compile a Stan model into a native executable using CmdStan's makefile.
set -euo pipefail

if [ "$#" -ne 1 ]; then
  echo "Usage: compile-model.sh MODEL" >&2
  exit 2
fi

raw_cmdstan=${CMDSTAN_DIR:-${CMDSTAN:-}}
if [ -z "$raw_cmdstan" ]; then
  echo "Set CMDSTAN_DIR or CMDSTAN to your CmdStan installation directory" >&2
  exit 2
fi

cmdstan_dir=$(CDPATH='' cd -- "$raw_cmdstan" && pwd)
case "$cmdstan_dir" in
  *[[:space:]]*)
    echo "CMDSTAN_DIR must not contain whitespace (GNU Make limitation): $cmdstan_dir" >&2
    exit 2
    ;;
esac

model_base=${1%.stan}
model_dir=$(CDPATH='' cd -- "$(dirname -- "$model_base")" && pwd)
model_target="$model_dir/$(basename -- "$model_base")"

case "$model_target" in
  *[[:space:]]*)
    echo "Stan MODEL path must not contain whitespace (GNU Make limitation): $model_target" >&2
    exit 2
    ;;
esac

if [ ! -f "${model_target}.stan" ]; then
  echo "Stan model source not found: ${model_target}.stan" >&2
  exit 2
fi

jobs=${JOBS:-1}

make_flags=()
if [ -n "${MAKE_FLAGS:-}" ]; then
  read -r -a make_flags <<<"$MAKE_FLAGS"
fi

make -C "$cmdstan_dir" -j "$jobs" ${make_flags[@]+"${make_flags[@]}"} "$model_target"
