# `taskfiles`

Curated Go [Task](https://taskfile.dev) catalog (`t-silvers/taskfiles`) organized around a **single root entrypoint** ([`Taskfile.yml`](Taskfile.yml)), atomic tool primitives, an explicit entrypoint reference contract, and minimal gold-standard helper scripts.

## Architecture & Guardrails

- **Single root entrypoint ([`Taskfile.yml`](Taskfile.yml)):** Mounts the full catalog (`tools`, `langs:*`, `presets:*`, `shell:*`) so consumers include the repository root directly without sub-path stutter. Repo development and CI tasks live separately in [`Taskfile.dev.yml`](Taskfile.dev.yml) so they never leak into consumers.
- **Entrypoint-only `:ref:*` contract:** Non-tool modules (`langs:*`, `presets:*`, `shell:*`) sit one include level below `Taskfile.yml` and call **only** validated `internal: true` `:ref:*` tasks defined in `Taskfile.yml`—never reaching across into `:tools:*` or sibling file paths directly. Automated Bats guardrails enforce:
  1. Zero multi-colon (`::`) namespace climbing under `taskfiles/`.
  2. `taskfiles/tools/**` remains strictly leaf-only (zero leading-`:` calls).
  3. Every `:ref:*` reference in `taskfiles/**` resolves to an `internal: true` contract in root `Taskfile.yml` with zero dead `ref:*` entries.
- **Helper scripts (`scripts/`):** Minimal, zero-dependency, executable scripts extracted only where inline shell is brittle across macOS and Linux (`sha256-verify.sh`, `compare-lines.py`, `download-batch.py`).

## Usage

### Include from a project `Taskfile.yml`

Include the root entrypoint with `internal: true` to keep your repository's `task --list` clean while composing shared tasks:

```yaml
version: '3'

includes:
  tf:
    taskfile: /path/to/taskfiles
    internal: true

tasks:
  format:
    desc: Format tracked files and mise.toml
    cmds:
      - task: tf:presets:format-lint:format

  lint:
    desc: Lint tracked files, schemas, and workflows
    cmds:
      - task: tf:presets:format-lint:lint
      - task: tf:presets:workflows:lint
```

### Run directly against the current directory

```sh
task -t /path/to/taskfiles/Taskfile.yml -d "$PWD" --list
task -t /path/to/taskfiles/Taskfile.yml -d "$PWD" presets:workflows:lint
task -t /path/to/taskfiles/Taskfile.yml -d "$PWD" shell:files:checksum FILE=archive.tar.gz SHA256=<hex>
```

## Verification

```sh
task -t Taskfile.dev.yml check
```
