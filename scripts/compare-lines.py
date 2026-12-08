#!/usr/bin/env python3
"""Print a deterministic sorted line-set comparison without modifying either input."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path


def _read_lines(path: Path) -> set[bytes]:
    # Split strictly on LF so arbitrary bytes and CRLF payloads survive intact.
    data = path.read_bytes()
    if not data:
        return set()
    return set(data.removesuffix(b"\n").split(b"\n"))


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "operation", choices=("intersection", "difference", "only-first", "only-second")
    )
    parser.add_argument("first", type=Path)
    parser.add_argument("second", type=Path)
    args = parser.parse_args()

    first, second = _read_lines(args.first), _read_lines(args.second)
    result = {
        "intersection": first & second,
        "difference": first ^ second,
        "only-first": first - second,
        "only-second": second - first,
    }[args.operation]
    for line in sorted(result):
        sys.stdout.buffer.write(line + b"\n")


if __name__ == "__main__":
    try:
        main()
    except OSError as error:
        print(f"Comparison failed: {error}", file=sys.stderr)
        sys.exit(1)
