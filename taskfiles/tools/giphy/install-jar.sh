#!/usr/bin/env bash
# Compile a Pasteur GIPhy Java tool JAR and POSIX launcher from SOURCE into new PREFIX.
set -euo pipefail

if [ "$#" -lt 4 ]; then
  echo "Usage: install-jar.sh MAIN_CLASS SOURCE PREFIX JAVA_FILE..." >&2
  exit 2
fi

main_class=$1
source_dir=$2
prefix=$3
shift 3

javac_bin=${JAVAC:-javac}
jar_bin=${JAR:-jar}

javac_flags=()
if [ -n "${JAVAC_FLAGS:-}" ]; then
  read -r -a javac_flags <<<"$JAVAC_FLAGS"
fi

java_files=()
for rel in "$@"; do
  java_files+=("$source_dir/$rel")
done

tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

mkdir "$tmp/classes"
"$javac_bin" -d "$tmp/classes" ${javac_flags[@]+"${javac_flags[@]}"} "${java_files[@]}"
"$jar_bin" cfe "$tmp/$main_class.jar" "$main_class" -C "$tmp/classes" .

mkdir -p -- "$prefix/bin" "$prefix/libexec"
cp -- "$tmp/$main_class.jar" "$prefix/libexec/$main_class.jar"
cat <<EOF >"$prefix/bin/$main_class"
#!/usr/bin/env sh
set -eu
dir=\$(CDPATH='' cd -- "\$(dirname -- "\$0")/.." && pwd)
exec "\${JAVA:-java}" \${JAVA_OPTS:-} -jar "\$dir/libexec/$main_class.jar" "\$@"
EOF
chmod 0755 -- "$prefix/bin/$main_class"
