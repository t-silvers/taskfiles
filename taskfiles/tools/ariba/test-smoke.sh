#!/usr/bin/env bash
# Run ARIBA's built-in end-to-end test suite in an isolated temporary directory.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

ariba test "$tmp/ariba-test"
