#!/usr/bin/env bash
# Install a downloaded Treemmer Python script and executable wrapper into a venv prefix.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: install-wrapper.sh SCRIPT PREFIX" >&2
  exit 2
fi

script=$1
prefix=$2

if [ ! -f "$script" ]; then
  echo "Treemmer script not found: $script" >&2
  exit 1
fi

if [ ! -x "$prefix/bin/python" ]; then
  echo "Python interpreter not found in venv: $prefix/bin/python" >&2
  exit 1
fi

install -m 0755 -- "$script" "$prefix/bin/Treemmer.py"

cat >"$prefix/bin/treemmer" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
dir=$(cd "$(dirname "$0")" && pwd)
exec "$dir/python" -W ignore "$dir/Treemmer.py" "$@"
EOF

chmod 0755 -- "$prefix/bin/treemmer"
