# `taskfiles`

A personal collection of reusable [Go Task](https://taskfile.dev) tasks exposed through a single root [`Taskfile.yml`](Taskfile.yml).

## What's inside

- **`tools:*` (`taskfiles/tools/`):** Wrappers, `doctor` checks, install/build recipes, and occasional smoke tests for ~200 CLI, developer, HPC, and bioinformatics tools.
- **`recipes:*` (`taskfiles/recipes/`):** Multi-tool workflows (`disk`, `format-lint`, `maintenance`, `repo`, `work`, `workflows`, `workstation`).
- **`shell:*` (`taskfiles/shell/`):** Portable file helpers (`checksum`, `checksum:md5`, `checksum:md5:file`, `compare`, `download-batch`, `symlink`) and process checks (`status`, `list`, `pids`, `port`).
- **`langs:*` (`taskfiles/langs/`):** Language-specific workflows (`python`).
- **`formats:*` (`taskfiles/formats/`):** File-format helpers (`bibtex`).
- **`links:*` (`taskfiles/links/`):** Quick lookup and browser open for tool homepages, docs, and repos ([`taskfiles/links/links.json`](taskfiles/links/links.json)).

Most `tools:*` tasks expect the tool to already be on your `PATH` (run `tools:<name>:doctor` to verify). Source-build and HPC install tasks are kept as reference recipes rather than CI-tested builds.

## Using it

### From the command line

Avoid placing a global `Taskfile.yml` in `$HOME`—Go Task walks upward and will hijack `task` in folders without a local Taskfile. A shell function works better:

```sh
tf() { task -t /path/to/taskfiles/Taskfile.yml -d "$PWD" "$@"; }
```

Because the full catalog has ~2,500 tasks, filter `--list-all` rather than dumping everything at once:

```sh
tf --list-all | grep '^recipes:'
tf --summary recipes:disk:clean
tf recipes:disk:report
tf recipes:work:start
tf links:open:jq
tf shell:files:checksum FILE=archive.tar.gz SHA256=<hex>
```

Destructive tasks (such as `recipes:disk:*` or `tools:git:squash:*`) ask for confirmation by default; pass `--yes` for non-interactive runs.

### From another project's Taskfile

Include the repo root with `internal: true` so the catalog stays out of your project's `task --list`:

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
      - task: tf:recipes:format-lint:format

  lint:
    desc: Lint tracked files, schemas, and workflows
    cmds:
      - task: tf:recipes:format-lint:lint
      - task: tf:recipes:workflows:lint
```

## How it's organized

- [`Taskfile.yml`](Taskfile.yml) is the public entrypoint. Development and CI tasks for this repo live in [`Taskfile.dev.yml`](Taskfile.dev.yml) so they never leak into projects that include it.
- Cross-module calls go through `internal: true` `ref:*` tasks in [`Taskfile.yml`](Taskfile.yml) (for recipes/shell/langs/links) or [`taskfiles/tools/Taskfile.yml`](taskfiles/tools/Taskfile.yml) (for shared install and checksum steps). Leaf tool targets stay acyclic and never climb with `::`, so downstream includes don't collide with a consumer's own tasks.
- Helper scripts live beside the Taskfile that uses them (shared install helpers live in `taskfiles/tools/_helpers/`), marked executable (`chmod +x`) and invoked directly via `"{{.TASKFILE_DIR}}/<script>"`.

## Development

Install the repo's pinned tools with [`mise`](https://mise.jdx.dev) and use [`Taskfile.dev.yml`](Taskfile.dev.yml):

```sh
mise install
task -t Taskfile.dev.yml          # list repo dev tasks
task -t Taskfile.dev.yml doctor   # check tool versions
task -t Taskfile.dev.yml format   # biome, mise fmt, shfmt
task -t Taskfile.dev.yml check    # lint (schemas, shellcheck, shfmt, biome) + Bats tests
task -t Taskfile.dev.yml find Q=conda
task -t Taskfile.dev.yml stats
```

Optional tasks `lint:workflows` (`jactionlint` + `zizmor`) and `links:check` (`lychee`) run external or networked checks outside the offline `check` suite. Personal chores can go in a gitignored `Taskfile.local.yml`, which `Taskfile.dev.yml` includes automatically when present.

When adding a new module:

1. Put it in `taskfiles/tools/<name>/Taskfile.yml` (or under `recipes/`, `shell/`, `langs/`, `formats/`) and mount it in `taskfiles/tools/Taskfile.yml` or `Taskfile.yml`.
2. Route any cross-module calls through an `internal: true` `ref:*` task in the parent entrypoint rather than calling siblings directly.
3. Keep helper scripts next to their Taskfile, executable (`chmod +x`), and clean under `shellcheck` and `shfmt`.
4. Run `task -t Taskfile.dev.yml check` before committing (the Bats suite in [`tests/catalog.bats`](tests/catalog.bats) checks `:ref:*` parity, mounts, helper permissions, global var isolation, and `links.json` consistency).
