#!/usr/bin/env bats

bats_require_minimum_version 1.11.0

setup_file() {
  export ROOT
  ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  export ENTRYPOINT="$ROOT/Taskfile.yml"
}

@test "catalog contracts: :ref:* parity, zero :: climbing, mounts, acyclic tools/, and no nested includes" {
  local files=()
  local f
  while IFS= read -r f; do
    files+=("$f")
  done < <(cd "$ROOT" && find taskfiles -name 'Taskfile*.yml' -not -path '*/.*' | LC_ALL=C sort)

  # Every Taskfile under taskfiles/ must be mounted from Taskfile.yml or taskfiles/tools/Taskfile.yml.
  local mounted="$BATS_TEST_TMPDIR/mounted.txt"
  local on_disk="$BATS_TEST_TMPDIR/on_disk.txt"
  {
    yq eval -r '(.includes // {}) | .[] | (select(tag == "!!str"), (select(tag == "!!map") | .taskfile)) | sub("^\./", "") | select(test("\.ya?ml$") | not) |= . + "/Taskfile.yml"' "$ROOT/Taskfile.yml"
    yq eval -r '(.includes // {}) | .[] | (select(tag == "!!str"), (select(tag == "!!map") | .taskfile)) | sub("^\./", "") | select(test("\.ya?ml$") | not) |= . + "/Taskfile.yml" | "taskfiles/tools/" + .' "$ROOT/taskfiles/tools/Taskfile.yml"
  } | LC_ALL=C sort -u >"$mounted"
  printf '%s\n' "${files[@]}" >"$on_disk"
  run -0 diff -u "$mounted" "$on_disk"

  # Only taskfiles/tools/Taskfile.yml may declare includes: under taskfiles/.
  local nested
  nested=$(cd "$ROOT" && yq eval -r -N 'select(has("includes") and filename != "taskfiles/tools/Taskfile.yml") | filename' -- "${files[@]}")
  [ -z "$nested" ]

  # Every declared ref:* contract must set internal: true and stay hidden from --list-all.
  local bad_ref
  # shellcheck disable=SC2016
  bad_ref=$(cd "$ROOT" && yq eval -r -N 'filename as $f | (.tasks // {}) | to_entries | .[] | select(.key | test("^ref:")) | select((.value | tag != "!!map") or (.value.internal != true)) | $f + ":" + .key' -- Taskfile.yml taskfiles/tools/Taskfile.yml)
  [ -z "$bad_ref" ]

  local leaked
  leaked=$(task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" --list-all --json | yq eval -r '.tasks[].name | select(test("(^|:)ref:"))' -)
  [ -z "$leaked" ]

  # Extract every task call (file \t target) across Taskfile.yml and taskfiles/.
  local calls="$BATS_TEST_TMPDIR/calls.tsv"
  (
    cd "$ROOT"
    # shellcheck disable=SC2016
    yq eval -r -N '
      filename as $f |
      [
        ((.tasks // {}) | to_entries | .[] | .value | select(tag == "!!map") | [.deps] | flatten | .[] | (select(tag == "!!str"), (select(tag == "!!map") | .task))),
        ((.tasks // {}) | to_entries | .[] | .value | select(tag == "!!map") | [.cmds] | flatten | .[] | ((select(tag == "!!map") | .task), (select(tag == "!!map") | .defer | select(tag == "!!map") | .task)))
      ] | .[] | select(tag == "!!str") | $f + "\t" + .
    ' -- Taskfile.yml "${files[@]}"
  ) >"$calls"

  # Forbid :: climbing anywhere and non-:ref:* leading-colon calls under taskfiles/.
  local climbs bad_colon
  climbs=$(awk -F '\t' '$2 ~ /::/ { print $0 }' "$calls")
  [ -z "$climbs" ]
  bad_colon=$(awk -F '\t' '$1 ~ /^taskfiles\// && $2 ~ /^:/ && $2 !~ /^:ref:/ { print $0 }' "$calls")
  [ -z "$bad_colon" ]

  # Exact parity between declared ref:* contracts and :ref:* callers (root & tools/).
  local root_def="$BATS_TEST_TMPDIR/root_def.txt"
  local root_used="$BATS_TEST_TMPDIR/root_used.txt"
  local tools_def="$BATS_TEST_TMPDIR/tools_def.txt"
  local tools_used="$BATS_TEST_TMPDIR/tools_used.txt"
  yq eval -r '(.tasks // {}) | keys | .[] | select(test("^ref:"))' "$ROOT/Taskfile.yml" | LC_ALL=C sort -u >"$root_def"
  awk -F '\t' '$1 ~ /^taskfiles\// && $1 !~ /^taskfiles\/tools\// && $2 ~ /^:ref:/ { sub(/^:/, "", $2); print $2 }' "$calls" | LC_ALL=C sort -u >"$root_used"
  run -0 diff -u "$root_def" "$root_used"

  yq eval -r '(.tasks // {}) | keys | .[] | select(test("^ref:"))' "$ROOT/taskfiles/tools/Taskfile.yml" | LC_ALL=C sort -u >"$tools_def"
  awk -F '\t' '$1 ~ /^taskfiles\/tools\// && $1 != "taskfiles/tools/Taskfile.yml" && $2 ~ /^:ref:/ { sub(/^:/, "", $2); print $2 }' "$calls" | LC_ALL=C sort -u >"$tools_used"
  run -0 diff -u "$tools_def" "$tools_used"

  # Tools targeted by taskfiles/tools/Taskfile.yml's ref:* contracts must stay leaf-only (acyclic).
  local leaf_files="$BATS_TEST_TMPDIR/leaf_files.txt"
  # shellcheck disable=SC2016
  yq eval -r '
    (.includes // {}) as $inc |
    (.tasks // {}) | to_entries | .[] | select(.key | test("^ref:")) | .value |
    [.cmds, .deps] | flatten | .[] |
    (select(tag == "!!str"), (select(tag == "!!map") | .task), (select(tag == "!!map") | .defer | select(tag == "!!map") | .task)) |
    select(tag == "!!str" and test("^[^:]+:")) |
    sub(":.*", "") as $alias |
    $inc | select(has($alias)) | .[$alias] |
    (select(tag == "!!str"), (select(tag == "!!map") | .taskfile)) |
    sub("^\./", "") |
    select(test("\.ya?ml$") | not) |= . + "/Taskfile.yml" |
    "taskfiles/tools/" + .
  ' "$ROOT/taskfiles/tools/Taskfile.yml" | LC_ALL=C sort -u >"$leaf_files"
  local cycles
  cycles=$(awk -F '\t' 'NR==FNR { leaf[$1]=1; next } leaf[$1] && $2 ~ /^:ref:/ { print $0 }' "$leaf_files" "$calls")
  [ -z "$cycles" ]
}

@test "catalog hygiene: co-located helpers are executable and included modules isolate global vars/env" {
  local non_exec
  non_exec=$(find "$ROOT/taskfiles" -type f \( -name '*.sh' -o -name '*.py' \) -not -path '*/.*' ! -perm -111)
  [ -z "$non_exec" ]

  local files=()
  local f
  while IFS= read -r f; do
    files+=("$f")
  done < <(cd "$ROOT" && find taskfiles -name 'Taskfile*.yml' -not -path '*/.*' | LC_ALL=C sort)

  local top_env
  top_env=$(cd "$ROOT" && yq eval -r -N 'select(has("env")) | filename' -- "${files[@]}")
  [ -z "$top_env" ]

  local top_vars="$BATS_TEST_TMPDIR/top_vars.tsv"
  # shellcheck disable=SC2016
  (cd "$ROOT" && yq eval -r -N 'select(has("vars")) | filename as $f | .vars | keys | .[] | $f + "\t" + .' -- "${files[@]}") >"$top_vars"
  local bad_vars
  bad_vars=$(awk -F '\t' '
    {
      n = split($1, parts, "/")
      mod = toupper(parts[n - 1])
      gsub(/[^A-Z0-9]+/, "_", mod)
      if (index($2, mod "_") != 1) print "unprefixed: " $1 " -> " $2
      if (seen[$2]++) print "duplicate: " $2 " (" $1 ")"
    }
  ' "$top_vars")
  [ -z "$bad_vars" ]
}

@test "links registry: links.json aliases match mounted tools and hold valid https URLs" {
  local links="$ROOT/taskfiles/links/links.json"
  [ -f "$links" ]

  local unknown
  unknown=$(comm -23 \
    <(yq eval -r 'keys | .[]' "$links" | LC_ALL=C sort -u) \
    <(yq eval -r '(.includes // {}) | keys | .[]' "$ROOT/taskfiles/tools/Taskfile.yml" | LC_ALL=C sort -u))
  [ -z "$unknown" ]

  run -0 yq eval -e '
    tag == "!!map" and
    ([.[] | select(tag != "!!map" or length == 0)] | length == 0) and
    ([.[] | to_entries | .[] | select(
      (.key | test("^(homepage|docs|repo|releases|changelog|package|paper)$") | not) or
      (.value | tag != "!!str") or
      (.value | test("^https://[^\\s/]+(/\\S*)?$") | not)
    )] | length == 0)
  ' "$links"
}

@test "root entrypoint exposes all top-level catalog namespaces" {
  local namespaces="$BATS_TEST_TMPDIR/namespaces.txt"
  task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" --list-all --json |
    yq eval -r '.tasks[].name | sub(":.*", "")' - |
    LC_ALL=C sort -u >"$namespaces"

  local expected="$BATS_TEST_TMPDIR/expected.txt"
  printf '%s\n' formats langs links recipes shell tools >"$expected"
  run -0 diff -u "$expected" "$namespaces"
}

@test "consumer internal directory include isolates :ref:* cross-deps without root collision" {
  local fake_bin="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$fake_bin" "$BATS_TEST_TMPDIR/.github/workflows"

  for tool in jactionlint zizmor; do
    local upper
    upper=$(printf '%s' "$tool" | tr '[:lower:]' '[:upper:]')
    cat >"$fake_bin/$tool" <<EOF
#!/usr/bin/env bash
echo "STUB_${upper} \$*"
EOF
    chmod +x "$fake_bin/$tool"
  done

  cat >"$fake_bin/curl" <<'EOF'
#!/usr/bin/env bash
out=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    -o) out=$2; shift 2 ;;
    --) shift; break ;;
    *) shift ;;
  esac
done
printf 'STUB_CURL %s\n' "$1" >"$out"
echo "STUB_CURL_RAN"
EOF
  chmod +x "$fake_bin/curl"

  cat >"$BATS_TEST_TMPDIR/Taskfile.yml" <<EOF
version: '3'

includes:
  tf:
    taskfile: $ROOT
    internal: true

tasks:
  ref:jactionlint:lint:
    cmds:
      - echo SHOULD_NOT_COLLIDE_REF

  ref:curl:download:
    cmds:
      - echo SHOULD_NOT_COLLIDE_CURL_REF

  tools:jactionlint:lint:
    cmds:
      - echo SHOULD_NOT_COLLIDE_TOOLS

  check-wf:
    desc: Lint workflows via internal catalog include
    cmds:
      - task: tf:recipes:workflows:lint

  dl-amber:
    desc: Download AMBER via internal catalog include
    cmds:
      - task: tf:tools:amber:download
        vars:
          OUTPUT: amber.tar.gz
EOF

  run -0 env PATH="$fake_bin:$PATH" task -d "$BATS_TEST_TMPDIR" check-wf
  [[ "$output" == *"STUB_JACTIONLINT"* ]]
  [[ "$output" == *"STUB_ZIZMOR --offline"* ]]
  [[ "$output" != *"SHOULD_NOT_COLLIDE"* ]]

  # First call downloads via tools/Taskfile.yml's internal ref:curl:download; second skips via status:.
  run -0 env PATH="$fake_bin:$PATH" task -d "$BATS_TEST_TMPDIR" dl-amber
  [[ "$output" == *"STUB_CURL_RAN"* ]]
  [[ "$output" != *"SHOULD_NOT_COLLIDE"* ]]
  [ -f "$BATS_TEST_TMPDIR/amber.tar.gz" ]

  run -0 env PATH="$fake_bin:$PATH" task -d "$BATS_TEST_TMPDIR" dl-amber
  [[ "$output" != *"STUB_CURL_RAN"* ]]

  run -0 task -d "$BATS_TEST_TMPDIR" --list
  [[ "$output" == *"check-wf"* ]]
  [[ "$output" != *"tf:tools:"* ]]
  [[ "$output" != *"ref:"* ]]
}

@test "recipes:disk reports safely, skips empty targets, clears scoped files, and refuses symlinks or unset HOME" {
  local fake_home="$BATS_TEST_TMPDIR/home"
  mkdir -p "$fake_home/.cache/mathlib/keep-dir" "$fake_home/.vscode/extensions/logs"
  printf 'archive\n' >"$fake_home/.cache/mathlib/a.ltar"
  printf 'keep\n' >"$fake_home/.cache/mathlib/keep.txt"
  printf 'keep-nested\n' >"$fake_home/.cache/mathlib/keep-dir/b.ltar"

  run -0 env HOME="$fake_home" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" recipes:disk:report
  [[ "$output" == *"mathlib-cache"* ]]
  [ -f "$fake_home/.cache/mathlib/a.ltar" ]

  run -0 env HOME="$fake_home" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" recipes:disk:marimo-log </dev/null
  [[ "$output" == *"up to date"* ]]

  run -0 env HOME="$fake_home" task --yes -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" recipes:disk:mathlib-cache
  [ ! -e "$fake_home/.cache/mathlib/a.ltar" ]
  [ -f "$fake_home/.cache/mathlib/keep.txt" ]
  [ -f "$fake_home/.cache/mathlib/keep-dir/b.ltar" ]

  run -0 env HOME="$fake_home" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" recipes:disk:mathlib-cache </dev/null
  [[ "$output" == *"up to date"* ]]

  # Refuse symlinked target and unset HOME even under --force --yes.
  printf 'real\n' >"$BATS_TEST_TMPDIR/outside.log"
  ln -s "$BATS_TEST_TMPDIR/outside.log" "$fake_home/.vscode/extensions/logs/marimo.log"
  run ! env HOME="$fake_home" task --yes --force -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" recipes:disk:marimo-log
  [ -f "$BATS_TEST_TMPDIR/outside.log" ]
  run ! env -u HOME task --yes --force -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" recipes:disk:marimo-log
}

@test "shell:files:checksum verifies SHA-256 and rejects mismatches or invalid digests" {
  local target="$BATS_TEST_TMPDIR/-weird name.txt"
  printf 'gold-standard\n' >"$target"
  local digest upper_digest
  digest=$(python3 -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$target")
  upper_digest=$(printf '%s' "$digest" | LC_ALL=C tr '[:lower:]' '[:upper:]')

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum FILE="-weird name.txt" SHA256="$upper_digest"
  [[ "$output" == *"SHA-256 ok:"* ]]

  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum FILE="-weird name.txt" SHA256="$(printf '0%.0s' {1..64})"
  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum FILE="-weird name.txt" SHA256="not-hex"
}

@test "shell:files:checksum:md5 and checksum:md5:file verify digests and reject ambiguity or mismatches" {
  local target="$BATS_TEST_TMPDIR/my sample.bin"
  printf 'md5-payload\n' >"$target"
  local digest upper_digest
  digest=$(python3 -c 'import hashlib, sys; print(hashlib.md5(open(sys.argv[1], "rb").read()).hexdigest())' "$target")
  upper_digest=$(printf '%s' "$digest" | LC_ALL=C tr '[:lower:]' '[:upper:]')

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum:md5 FILE="my sample.bin" MD5="$upper_digest"
  [[ "$output" == *"MD5 ok:"* ]]
  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum:md5 FILE="my sample.bin" MD5="$(printf '0%.0s' {1..32})"

  printf '%s  dir1/my sample.bin\r\n%s  dir2/my sample.bin\r\n' "$upper_digest" "$(printf '0%.0s' {1..32})" >"$BATS_TEST_TMPDIR/dup.md5"
  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum:md5:file FILE="my sample.bin" MD5_FILE=dup.md5
  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum:md5:file FILE="my sample.bin" MD5_FILE=dup.md5 ENTRY="dir1/my sample.bin"
  [[ "$output" == *"MD5 ok:"* ]]
}

@test "shell:files:compare handles set operations and leading-dash paths" {
  printf 'beta\n\talpha\nshared\n' >"$BATS_TEST_TMPDIR/-a.txt"
  printf 'shared\ngamma\n' >"$BATS_TEST_TMPDIR/b.txt"

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:compare FIRST=-a.txt SECOND=b.txt OP=intersection
  [ "$output" = "shared" ]

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:compare FIRST=-a.txt SECOND=b.txt OP=only-first
  [ "$output" = $'\talpha\nbeta' ]

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:compare FIRST=-a.txt SECOND=b.txt OP=difference
  [ "$output" = $'\talpha\nbeta\ngamma' ]
}

@test "shell:files:download-batch publishes atomically without clobbering and rejects unsafe URLs" {
  local fake_bin="$BATS_TEST_TMPDIR/bin"
  local dest="$BATS_TEST_TMPDIR/out"
  mkdir -p "$fake_bin" "$dest"

  cat >"$fake_bin/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
out=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --output) out=$2; shift 2 ;;
    --) shift; break ;;
    *) shift ;;
  esac
done
printf 'fetched:%s\n' "$1" >"$out"
EOF
  chmod +x "$fake_bin/curl"

  printf '# comment\n\nhttps://example.org/data/sample[1].csv\n' >"$BATS_TEST_TMPDIR/urls.txt"
  run -0 env PATH="$fake_bin:$PATH" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:download-batch FILE=urls.txt DIR=out
  [ "$(cat "$dest/sample[1].csv")" = "fetched:https://example.org/data/sample[1].csv" ]

  # Existing destination and non-HTTP(S)/credentialed URLs refused.
  run ! env PATH="$fake_bin:$PATH" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:download-batch FILE=urls.txt DIR=out
  printf 'file:///etc/passwd\n' >"$BATS_TEST_TMPDIR/bad.txt"
  run ! env PATH="$fake_bin:$PATH" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:download-batch FILE=bad.txt DIR=out
}

@test "shell:files:symlink creates link and refuses existing file, dir, or broken symlink" {
  printf 'hi\n' >"$BATS_TEST_TMPDIR/real.txt"

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:symlink SRC=real.txt LINK=alias.txt
  [ "$(readlink "$BATS_TEST_TMPDIR/alias.txt")" = "real.txt" ]

  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:symlink SRC=real.txt LINK=alias.txt

  mkdir -p "$BATS_TEST_TMPDIR/existing_dir"
  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:symlink SRC=real.txt LINK=existing_dir
  [ ! -e "$BATS_TEST_TMPDIR/existing_dir/real.txt" ]

  ln -s does-not-exist "$BATS_TEST_TMPDIR/dangling"
  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:symlink SRC=real.txt LINK=dangling
}
