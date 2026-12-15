#!/usr/bin/env bash
# Install tvandervalk/AMBER (v2 package or v1 script) and launcher into an existing venv PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-package.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

if [ -f "$source_dir/amber/__main__.py" ]; then
  site_dir=$("$prefix/bin/python" -c 'import sysconfig; print(sysconfig.get_path("purelib"))')
  cp -R -- "$source_dir/amber" "$site_dir/amber"
  rm -rf -- "$site_dir/amber/__pycache__"
  cat <<'EOF' >"$prefix/bin/AMBER"
#!/bin/sh
exec "$(dirname -- "$0")/python" -m amber "$@"
EOF
else
  mkdir -p -- "$prefix/share/amber"
  cp -- "$source_dir/AMBER" "$prefix/share/amber/AMBER"
  chmod 0755 -- "$prefix/share/amber/AMBER"
  cat <<'EOF' >"$prefix/bin/AMBER"
#!/bin/sh
exec "$(dirname -- "$0")/python" "$(dirname -- "$0")/../share/amber/AMBER" "$@"
EOF
fi
chmod 0755 -- "$prefix/bin/AMBER"
