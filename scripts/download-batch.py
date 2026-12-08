#!/usr/bin/env python3
"""Atomically download one HTTP(S) URL per line without overwriting existing files."""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path
from urllib.parse import unquote, urlsplit


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("urls", type=Path)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()

    if not args.directory.is_dir():
        raise ValueError(f"Destination directory does not exist: {args.directory}")

    jobs: list[tuple[str, Path]] = []
    seen: set[str] = set()
    for line_no, raw in enumerate(
        args.urls.read_text(encoding="utf-8").splitlines(), 1
    ):
        url = raw.strip()
        if not url or url.startswith("#"):
            continue
        parsed = urlsplit(url)
        name = unquote(parsed.path.rsplit("/", 1)[-1])
        if (
            parsed.scheme not in ("http", "https")
            or not parsed.hostname
            or parsed.username
            or parsed.password
            or any(ch.isspace() for ch in url)
        ):
            raise ValueError(
                f"Line {line_no}: expected an HTTP(S) URL without embedded credentials"
            )
        if (
            name in ("", ".", "..")
            or "/" in name
            or "\\" in name
            or any(ord(ch) < 32 or ord(ch) == 127 for ch in name)
        ):
            raise ValueError(
                f"Line {line_no}: URL has no safe filename; use tools:curl:download instead"
            )
        target = args.directory / name
        if name in seen or os.path.lexists(target):
            raise ValueError(f"Refusing duplicate or existing destination: {target}")
        seen.add(name)
        jobs.append((url, target))

    if not jobs:
        raise ValueError("URL list contains no downloads")

    for url, target in jobs:
        with tempfile.TemporaryDirectory(
            prefix=".download-", dir=args.directory
        ) as tmp_dir:
            payload = Path(tmp_dir) / "payload"
            subprocess.run(
                [
                    "curl",
                    "--fail",
                    "--location",
                    "--show-error",
                    "--proto",
                    "=http,https",
                    "--proto-redir",
                    "=http,https",
                    "--output",
                    str(payload),
                    "--",
                    url,
                ],
                check=True,
            )
            # Publish only a complete transfer; os.link refuses concurrent clobbering.
            os.link(payload, target)
        print(target)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        print(f"Batch download failed: {error}", file=sys.stderr)
        sys.exit(1)
