#!/usr/bin/env bash
# Initialize Environment Modules (Tcl) or Lmod (Lua) in a non-interactive Bash subshell and run a module command.
set -euo pipefail

run_module() {
  local rc=0
  set +eu
  module "$@" || rc=$?
  set -eu
  return "$rc"
}

source_init() {
  local init_file=$1
  set +eu
  # shellcheck disable=SC1090
  . "$init_file"
  set -eu
}

init_module() {
  if type module >/dev/null 2>&1; then
    return 0
  fi

  if [ -n "${LMOD_CMD:-}" ] && [ -x "${LMOD_CMD}" ]; then
    module() {
      local out
      out=$("$LMOD_CMD" bash "$@") || return $?
      eval "$out"
    }
    return 0
  fi

  if [ -n "${MODULESHOME:-}" ] && [ -r "${MODULESHOME}/init/bash" ]; then
    source_init "${MODULESHOME}/init/bash"
    if type module >/dev/null 2>&1; then
      return 0
    fi
  fi

  if command -v modulecmd >/dev/null 2>&1; then
    module() {
      local out
      out=$(modulecmd bash "$@") || return $?
      eval "$out"
    }
    return 0
  fi

  local profile
  for profile in /etc/profile.d/modules.sh /etc/profile.d/lmod.sh; do
    if [ -r "$profile" ]; then
      source_init "$profile"
      if type module >/dev/null 2>&1; then
        return 0
      fi
    fi
  done

  printf 'Environment Modules / Lmod not initialized (no module function, LMOD_CMD, MODULESHOME, or modulecmd found)\n' >&2
  return 1
}

if [ "$#" -lt 1 ]; then
  printf 'usage: %s <doctor|run [args...]|inside <cmd>>\n' "$0" >&2
  exit 2
fi

mode=$1
shift

init_module

case "$mode" in
  doctor)
    run_module --version
    ;;
  run)
    run_module "$@"
    ;;
  inside)
    if [ "$#" -ne 1 ]; then
      printf 'usage: %s inside <cmd>\n' "$0" >&2
      exit 2
    fi
    cmd=$1
    if [ "${ENVMODULES_PURGE:-false}" = "true" ]; then
      run_module purge
    fi
    if [ -n "${ENVMODULES_USE:-}" ]; then
      use_dirs=()
      IFS=' ' read -r -a use_dirs <<<"$ENVMODULES_USE"
      if [ "${#use_dirs[@]}" -gt 0 ]; then
        run_module use "${use_dirs[@]}"
      fi
    fi
    if [ -n "${ENVMODULES_MODULES:-}" ]; then
      mods=()
      IFS=' ' read -r -a mods <<<"$ENVMODULES_MODULES"
      if [ "${#mods[@]}" -gt 0 ]; then
        run_module load "${mods[@]}"
      fi
    fi
    exec bash -c "$cmd"
    ;;
  *)
    printf 'unknown mode: %s\n' "$mode" >&2
    exit 2
    ;;
esac
