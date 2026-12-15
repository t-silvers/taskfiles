#!/usr/bin/env bash
# Install a downloaded Jenkins WAR archive and POSIX launcher wrapper into new PREFIX.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "Usage: install-prebuilt.sh SOURCE PREFIX" >&2
  exit 2
fi

war_file=$1
prefix=$2

if [ ! -f "$war_file" ]; then
  echo "Jenkins WAR file not found at $war_file" >&2
  exit 1
fi

mkdir -p -- "$prefix/bin" "$prefix/libexec"
install -m 0644 -- "$war_file" "$prefix/libexec/jenkins.war"

cat >"$prefix/bin/jenkins" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
self=$(realpath -- "$0" 2>/dev/null || printf '%s' "$0")
root=$(CDPATH='' cd -- "$(dirname -- "$self")/.." && pwd)
java_bin=java
if [ -n "${JAVA_HOME:-}" ]; then
  java_bin="$JAVA_HOME/bin/java"
fi
opts=()
if [ -n "${JENKINS_JAVA_OPTS:-}" ]; then
  IFS=' ' read -r -a opts <<<"$JENKINS_JAVA_OPTS"
fi
exec "$java_bin" "${opts[@]+"${opts[@]}"}" -jar "$root/libexec/jenkins.war" "$@"
EOF
chmod 0755 "$prefix/bin/jenkins"
