#!/usr/bin/env bats

bats_require_minimum_version 1.11.0

setup_file() {
  export ROOT
  ROOT="$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  export ENTRYPOINT="$ROOT/Taskfile.yml"
}

@test "guardrail: forbid multi-colon climbing and leading-colon calls inside tools/" {
  run ! grep -rnE '(task:[[:space:]]*|-[[:space:]]+)::' "$ROOT/taskfiles"
  run ! grep -rnE '(task:[[:space:]]*|-[[:space:]]+):[A-Za-z0-9_-]+' "$ROOT/taskfiles/tools"
}

@test "guardrail: every leading-colon call targets a declared internal ref:* contract in root Taskfile.yml" {
  local refs_used="$BATS_TEST_TMPDIR/refs_used.txt"
  local refs_defined="$BATS_TEST_TMPDIR/refs_defined.txt"

  # Every leading-colon task reference in taskfiles/ must start with :ref:
  local bad
  bad=$(grep -rnE '(task:[[:space:]]*|-[[:space:]]+):[A-Za-z0-9_:-]+' "$ROOT/taskfiles" | grep -Ev '(task:[[:space:]]*|-[[:space:]]+):ref:' || true)
  [ -z "$bad" ]

  grep -rohE ':ref:[A-Za-z0-9_:-]+' "$ROOT/taskfiles" | sed 's/^://' | LC_ALL=C sort -u >"$refs_used"
  grep -oE '^  ref:[A-Za-z0-9_:-]+:' "$ENTRYPOINT" | sed 's/^  //; s/:$//' | LC_ALL=C sort -u >"$refs_defined"

  run -0 diff -u "$refs_defined" "$refs_used"

  # Every declared ref:* contract must be internal: true (never exposed in --list)
  run -0 task -t "$ENTRYPOINT" --list
  [[ "$output" != *"ref:"* ]]
}

@test "root entrypoint lists all top catalog namespaces" {
  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" --list-all
  for name in \
    langs:python:lint \
    presets:format-lint:lint \
    presets:hpc:job:check \
    presets:maintenance:caches:prune \
    presets:workflows:lint \
    shell:files:checksum \
    shell:files:compare \
    shell:files:download-batch \
    shell:files:symlink \
    shell:processes:status \
    tools:bats:test \
    tools:brew:cleanup \
    tools:shellcheck:lint \
    tools:shfmt:lint \
    tools:slurm:validate \
    tools:uv:cache:prune; do
    [[ "$output" == *"$name"* ]]
  done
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

  tools:jactionlint:lint:
    cmds:
      - echo SHOULD_NOT_COLLIDE_TOOLS

  check-wf:
    desc: Lint workflows via internal catalog include
    cmds:
      - task: tf:presets:workflows:lint
EOF

  run -0 env PATH="$fake_bin:$PATH" task -d "$BATS_TEST_TMPDIR" check-wf
  [[ "$output" == *"STUB_JACTIONLINT"* ]]
  [[ "$output" == *"STUB_ZIZMOR --offline"* ]]
  [[ "$output" != *"SHOULD_NOT_COLLIDE"* ]]

  run -0 task -d "$BATS_TEST_TMPDIR" --list
  [[ "$output" == *"check-wf"* ]]
  [[ "$output" != *"tf:tools:"* ]]
  [[ "$output" != *"ref:"* ]]
}

@test "presets:hpc:job:check runs bash -n before delegating to :ref:slurm:validate" {
  local fake_bin="$BATS_TEST_TMPDIR/bin"
  mkdir -p "$fake_bin"
  cat >"$fake_bin/sbatch" <<'EOF'
#!/usr/bin/env bash
echo "SBATCH_CALLED $*"
EOF
  chmod +x "$fake_bin/sbatch"

  printf '#!/usr/bin/env bash\necho ok\n' >"$BATS_TEST_TMPDIR/job.sh"
  run -0 env PATH="$fake_bin:$PATH" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" presets:hpc:job:check FILE=job.sh
  [[ "$output" == *"SBATCH_CALLED --test-only -- job.sh"* ]]

  printf '#!/usr/bin/env bash\nif true; then\n' >"$BATS_TEST_TMPDIR/broken.sh"
  run ! env PATH="$fake_bin:$PATH" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" presets:hpc:job:check FILE=broken.sh
  [[ "$output" != *"SBATCH_CALLED"* ]]
}

@test "shell:files:checksum handles spaces, leading dash, uppercase hex, and rejects mismatches" {
  local target="$BATS_TEST_TMPDIR/-weird name.txt"
  printf 'gold-standard\n' >"$target"
  local digest upper_digest
  digest=$(python3 -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$target")
  upper_digest=$(printf '%s' "$digest" | tr '[:lower:]' '[:upper:]')

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum FILE="-weird name.txt" SHA256="$upper_digest"
  [[ "$output" == *"SHA-256 ok:"* ]]

  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum FILE="-weird name.txt" SHA256="$(printf '0%.0s' {1..64})"
  run ! task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:checksum FILE="-weird name.txt" SHA256="not-hex"
}

@test "shell:files:compare handles all set ops, leading tabs, and empty first file" {
  printf 'beta\n\talpha\nshared\n' >"$BATS_TEST_TMPDIR/a.txt"
  printf 'shared\ngamma\n' >"$BATS_TEST_TMPDIR/b.txt"
  : >"$BATS_TEST_TMPDIR/empty.txt"

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:compare FIRST=a.txt SECOND=b.txt OP=intersection
  [ "$output" = "shared" ]

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:compare FIRST=a.txt SECOND=b.txt OP=only-first
  [ "$output" = $'\talpha\nbeta' ]

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:compare FIRST=a.txt SECOND=b.txt OP=only-second
  [ "$output" = "gamma" ]

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:compare FIRST=a.txt SECOND=b.txt OP=difference
  [ "$output" = $'\talpha\nbeta\ngamma' ]

  run -0 task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:compare FIRST=empty.txt SECOND=b.txt OP=only-second
  [ "$output" = $'gamma\nshared' ]
}

@test "shell:files:download-batch validates URLs and publishes atomically without clobbering" {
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
printf 'fetched:%s\n' "$1" > "$out"
EOF
  chmod +x "$fake_bin/curl"

  printf '# comment\n\nhttps://example.org/data/sample.csv\n' >"$BATS_TEST_TMPDIR/urls.txt"
  run -0 env PATH="$fake_bin:$PATH" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:download-batch FILE=urls.txt DIR=out
  [ "$(cat "$dest/sample.csv")" = "fetched:https://example.org/data/sample.csv" ]
  [ "$(ls -A "$dest")" = "sample.csv" ]

  # Existing destination refused.
  run ! env PATH="$fake_bin:$PATH" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:download-batch FILE=urls.txt DIR=out

  for bad_url in \
    "file:///etc/passwd" \
    "https://user:pass@example.org/secret.txt" \
    "https://example.org/..%2Fescape.txt"; do
    printf '%s\n' "$bad_url" >"$BATS_TEST_TMPDIR/bad.txt"
    run ! env PATH="$fake_bin:$PATH" task -t "$ENTRYPOINT" -d "$BATS_TEST_TMPDIR" shell:files:download-batch FILE=bad.txt DIR=out
  done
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
