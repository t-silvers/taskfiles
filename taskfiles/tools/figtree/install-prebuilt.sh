#!/usr/bin/env bash
# Install extracted FigTree JAR, documentation/examples, and POSIX wrapper into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

source_dir=$1
prefix=$2

if [ ! -f "$source_dir/lib/figtree.jar" ]; then
  echo "FigTree JAR not found at $source_dir/lib/figtree.jar" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin" "$prefix/lib"
install -m 0644 -- "$source_dir/lib/figtree.jar" "$prefix/lib/figtree.jar"

if [ -d "$source_dir/images" ]; then
  mkdir -p -- "$prefix/share/figtree/images"
  for img in "$source_dir/images"/*; do
    if [ -f "$img" ]; then
      install -m 0644 -- "$img" "$prefix/share/figtree/images/$(basename -- "$img")"
    fi
  done
fi

for extra in "$source_dir/README.txt" "$source_dir"/*.tree; do
  if [ -f "$extra" ]; then
    mkdir -p -- "$prefix/share/figtree"
    install -m 0644 -- "$extra" "$prefix/share/figtree/$(basename -- "$extra")"
  fi
done

cat >"$prefix/bin/figtree" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
self=$(realpath -- "$0" 2>/dev/null || printf '%s' "$0")
root=$(CDPATH='' cd -- "$(dirname -- "$self")/.." && pwd)
opts=(-Xms64m -Xmx512m)
if [ -n "${FIGTREE_JAVA_OPTS:-}" ]; then
  IFS=' ' read -r -a opts <<<"$FIGTREE_JAVA_OPTS"
fi
exec java "${opts[@]+"${opts[@]}"}" -jar "$root/lib/figtree.jar" "$@"
EOF
chmod 0755 "$prefix/bin/figtree"
