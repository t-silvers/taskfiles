#!/usr/bin/env bash
# Run offline mikefarah/yq creation, array-append, conversion, merge, and exit-status smoke tests on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

# 1. Create YAML from scratch with null-input
yq eval -n -- '.pets[0].person = "jane" | .pets[0].animals = ["cat", "dog"]' >"$tmp/pets.yml"

# 2. Append an item to an existing array and convert to compact JSON
json_out=$(yq eval -o json -I 0 -- '.pets[0].animals += ["bird"] | .pets[0].animals' "$tmp/pets.yml")
test "$json_out" = '["cat","dog","bird"]'

# 3. Deep-merge two YAML files via eval-all
printf 'a: 1\nnested:\n  x: 10\n' >"$tmp/a.yml"
printf 'b: 2\nnested:\n  y: 20\n' >"$tmp/b.yml"
# shellcheck disable=SC2016 # $item is a yq expression variable, not a shell variable.
merged_json=$(yq eval-all -o json -I 0 -- '. as $item ireduce ({}; . * $item )' "$tmp/a.yml" "$tmp/b.yml")
case "$merged_json" in
  *'"a":1'*'"x":10'*'"y":20'*'"b":2'*) ;;
  *)
    echo "unexpected merged JSON output: $merged_json" >&2
    exit 1
    ;;
esac

# 4. Verify -e/--exit-status exits non-zero on missing/null query
set +e
yq eval -e -- '.nonexistent' "$tmp/a.yml" >/dev/null 2>&1
rc=$?
set -e
test "$rc" -ne 0
