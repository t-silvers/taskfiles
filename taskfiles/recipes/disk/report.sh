#!/usr/bin/env bash
# Report allocated disk footprints for selected workstation caches using metadata-only du -shx.
set -euo pipefail

home=${HOME:?HOME must be set}
os_name=${1:-$(uname -s | tr '[:upper:]' '[:lower:]')}

report_path() {
  local label=$1
  local path=$2
  local entries size

  if [ -L "$path" ]; then
    printf '%-20s symlink (skipped): %s\n' "$label" "$path"
    return 0
  fi
  if [ ! -e "$path" ]; then
    printf '%-20s absent\n' "$label"
    return 0
  fi
  if [ -d "$path" ]; then
    if ! entries=$(ls -A -- "$path" 2>/dev/null); then
      printf '%-20s unreadable: %s\n' "$label" "$path"
      return 0
    fi
    if [ -z "$entries" ]; then
      printf '%-20s empty\n' "$label"
      return 0
    fi
  fi
  size=$(du -shx -- "$path" 2>/dev/null | awk '{print $1}' || true)
  if [ -z "$size" ]; then
    printf '%-20s unreadable: %s\n' "$label" "$path"
    return 0
  fi
  printf '%-20s %s (%s)\n' "$label" "$size" "$path"
}

if [ "$os_name" = darwin ]; then
  report_path vscode-vsix "$home/Library/Application Support/Code/CachedExtensionVSIXs"
  report_path vscode-cached-data "$home/Library/Application Support/Code/CachedData"
  report_path creativecloud-logs "$home/Library/Logs/CreativeCloud"
  report_path notion-cache "$home/Library/Application Support/Notion/Partitions/notion/Cache"
  report_path notion-code-cache "$home/Library/Application Support/Notion/Partitions/notion/Code Cache"
  report_path codex-updater "$home/Library/Caches/com.openai.codex/org.sparkle-project.Sparkle/Installation"
  report_path pip-http-cache "$home/Library/Caches/pip/http"
  report_path pip-http-v2 "$home/Library/Caches/pip/http-v2"
  report_path brew-downloads "$home/Library/Caches/Homebrew/downloads"
fi

report_path marimo-log "$home/.vscode/extensions/logs/marimo.log"
report_path selenium-cache "$home/.cache/selenium"
report_path mathlib-cache "$home/.cache/mathlib"
report_path npm-cache "$home/.npm/_cacache"

printf 'Note: sizes are single-filesystem du estimates (APFS clones/hardlinks may reduce actual reclaim).\n'
