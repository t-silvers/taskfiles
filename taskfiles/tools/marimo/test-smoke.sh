#!/usr/bin/env bash
# Run offline marimo check and flat Python script export smoke test on PATH.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

cat >"$tmp/notebook.py" <<'EOF'
import marimo

__generated_with = "0.26.1"
app = marimo.App()


@app.cell
def _():
    value = 40 + 2
    return (value,)


if __name__ == "__main__":
    app.run()
EOF

marimo check "$tmp/notebook.py" >/dev/null
marimo export script "$tmp/notebook.py" -o "$tmp/exported.py" >/dev/null

test -s "$tmp/exported.py"
grep -q 'value = 40 + 2' "$tmp/exported.py"
