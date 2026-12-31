#!/usr/bin/env python
"""Query curated online resource links from taskfiles/links/links.json."""

from __future__ import annotations

import json
import pathlib
import sys

LINKS_PATH = pathlib.Path(__file__).resolve().parent / "links.json"
DEFAULT_ORDER = (
    "docs",
    "homepage",
    "repo",
    "releases",
    "changelog",
    "package",
    "paper",
)


def load_links() -> dict[str, dict[str, str]]:
    return json.loads(LINKS_PATH.read_text(encoding="utf-8"))


def die(msg: str) -> None:
    print(msg, file=sys.stderr)
    sys.exit(1)


def main(argv: list[str]) -> None:
    if not argv:
        die("Usage: links.py <list [--json] | show TOOL [KIND] | resolve TOOL [KIND]>")

    cmd = argv[0]
    data = load_links()

    if cmd == "list":
        as_json = len(argv) == 2 and argv[1] == "--json"
        if len(argv) > 2 or (len(argv) == 2 and not as_json):
            die("Usage: links.py list [--json]")
        if as_json:
            print(json.dumps(data, indent=2, sort_keys=True))
        else:
            for tool in sorted(data):
                print(tool)
        return

    if cmd in ("show", "resolve"):
        if len(argv) not in (2, 3):
            die(f"Usage: links.py {cmd} TOOL [KIND]")
        tool = argv[1]
        kind = argv[2] if len(argv) == 3 and argv[2] else ""
        entry = data.get(tool)
        if not isinstance(entry, dict):
            die(
                f"No curated links found for tool '{tool}' (run links:list to see available tools)"
            )
        if kind:
            url = entry.get(kind)
            if not url:
                avail = ", ".join(sorted(entry))
                die(f"No '{kind}' link for tool '{tool}' (available: {avail})")
            print(url)
            return
        if cmd == "show":
            for k, url in entry.items():
                print(f"{k}\t{url}")
            return
        for candidate in DEFAULT_ORDER:
            if candidate in entry:
                print(entry[candidate])
                return
        for url in entry.values():
            print(url)
            return
        die(f"Tool '{tool}' has no URLs configured")

    die(f"Unknown command: {cmd}")


if __name__ == "__main__":
    main(sys.argv[1:])
