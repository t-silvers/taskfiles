#!/usr/bin/env bash
# Install downloaded MultiVCFAnalyzer JAR and POSIX multivcfanalyzer wrapper into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE_JAR PREFIX" >&2
  exit 2
fi

source_jar=$1
prefix=$2

if [ ! -f "$source_jar" ]; then
  echo "MultiVCFAnalyzer JAR not found at $source_jar" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin" "$prefix/lib"
install -m 0644 -- "$source_jar" "$prefix/lib/MultiVCFAnalyzer.jar"

cat >"$prefix/bin/multivcfanalyzer" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
self=$(realpath -- "$0" 2>/dev/null || printf '%s' "$0")
root=$(CDPATH='' cd -- "$(dirname -- "$self")/.." && pwd)

mem_opts=()
prop_opts=()
pass_args=()

for arg in "$@"; do
  case "$arg" in
    -Xm*) mem_opts+=("$arg") ;;
    -D* | -XX*) prop_opts+=("$arg") ;;
    *) pass_args+=("$arg") ;;
  esac
done

if [ "${#mem_opts[@]}" -eq 0 ] && [ -z "${_JAVA_OPTIONS:-}" ]; then
  if [ -n "${MULTIVCFANALYZER_JAVA_OPTS:-}" ]; then
    IFS=' ' read -r -a mem_opts <<<"$MULTIVCFANALYZER_JAVA_OPTS"
  else
    mem_opts=(-Xmx4g)
  fi
fi

exec java "${mem_opts[@]+"${mem_opts[@]}"}" "${prop_opts[@]+"${prop_opts[@]}"}" -jar "$root/lib/MultiVCFAnalyzer.jar" "${pass_args[@]+"${pass_args[@]}"}"
EOF
chmod 0755 "$prefix/bin/multivcfanalyzer"
