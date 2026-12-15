#!/usr/bin/env bash
# Install a prebuilt CLI binary plus optional man page and shell completions into PREFIX.
set -euo pipefail

if [ "$#" -ne 3 ]; then
  echo "Usage: install-cli.sh BIN_PATH PREFIX BIN_NAME" >&2
  exit 2
fi

bin_path=$1
prefix=${2%/}
bin_name=$3

if [ -z "$prefix" ] || [ -z "$bin_name" ]; then
  echo "PREFIX and BIN_NAME must be non-empty" >&2
  exit 2
fi

if [ ! -f "$bin_path" ]; then
  echo "Binary not found: $bin_path" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin"
install -m 0755 -- "$bin_path" "$prefix/bin/$bin_name"

man1=${MAN1:-}
if [ -n "$man1" ] && [ ! -f "$man1" ] && [ -n "${MAN1_ALT:-}" ]; then
  man1=$MAN1_ALT
elif [ -z "$man1" ] && [ -n "${MAN1_ALT:-}" ]; then
  man1=$MAN1_ALT
fi

if [ -n "$man1" ] && [ -f "$man1" ]; then
  mkdir -p -- "$prefix/share/man/man1"
  install -m 0644 -- "$man1" "$prefix/share/man/man1/${bin_name}.1"
fi

if [ -n "${BASH_COMP:-}" ] && [ -f "$BASH_COMP" ]; then
  mkdir -p -- "$prefix/share/bash-completion/completions"
  install -m 0644 -- "$BASH_COMP" "$prefix/share/bash-completion/completions/$bin_name"
fi

if [ -n "${ZSH_COMP:-}" ] && [ -f "$ZSH_COMP" ]; then
  mkdir -p -- "$prefix/share/zsh/site-functions"
  install -m 0644 -- "$ZSH_COMP" "$prefix/share/zsh/site-functions/_${bin_name}"
fi

if [ -n "${FISH_COMP:-}" ] && [ -f "$FISH_COMP" ]; then
  mkdir -p -- "$prefix/share/fish/vendor_completions.d"
  install -m 0644 -- "$FISH_COMP" "$prefix/share/fish/vendor_completions.d/${bin_name}.fish"
fi

if [ -n "${NU_COMP:-}" ] && [ -f "$NU_COMP" ]; then
  mkdir -p -- "$prefix/share/nushell/vendor/autoload"
  install -m 0644 -- "$NU_COMP" "$prefix/share/nushell/vendor/autoload/$(basename -- "$NU_COMP")"
fi
