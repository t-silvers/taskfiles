#!/usr/bin/env bash
# Run isolated offline ZenML CLI version and subcommand smoke tests on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

export ZENML_CONFIG_PATH="$tmp/config"
export ZENML_ANALYTICS_OPT_IN=false

ver=$(zenml version)
case "$ver" in
  *[0-9]*.[0-9]*) ;;
  *)
    echo "unexpected zenml version output: $ver" >&2
    exit 1
    ;;
esac

stack_help=$(zenml stack --help)
case "$stack_help" in
  *list* | *describe*) ;;
  *)
    echo "unexpected zenml stack --help output: $stack_help" >&2
    exit 1
    ;;
esac

pipe_help=$(zenml pipeline --help)
case "$pipe_help" in
  *list* | *runs*) ;;
  *)
    echo "unexpected zenml pipeline --help output: $pipe_help" >&2
    exit 1
    ;;
esac
