#!/usr/bin/env python
"""Generate deterministic URL-only BibTeX using only the Python standard library."""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit

URL_CHARS = re.compile(r"[A-Za-z0-9._~:/?#\[\]@!$&'()*+,;=%-]+\Z")


def _has_valid_port(netloc: str) -> bool:
    hostport = netloc.rsplit("@", 1)[-1]
    if hostport.startswith("["):
        end = hostport.find("]")
        if end == -1:
            return False
        rest = hostport[end + 1 :]
        if not rest:
            return True
        if not rest.startswith(":"):
            return False
        port_str = rest[1:]
    elif ":" in hostport:
        _, port_str = hostport.rsplit(":", 1)
    else:
        return True
    return bool(re.fullmatch(r"[0-9]+", port_str)) and 1 <= int(port_str) <= 65535


def render(source: str) -> str:
    urls: set[str] = set()
    for number, raw in enumerate(source.split("\n"), 1):
        url = raw.rstrip("\r").strip(" \t")
        if not url or url.startswith("#"):
            continue
        has_control = any(ord(ch) < 32 or ord(ch) == 127 for ch in url)
        try:
            parts = urlsplit(url)
            valid = (
                not has_control
                and URL_CHARS.fullmatch(url) is not None
                and parts.scheme in ("http", "https")
                and bool(parts.hostname)
                and parts.username is None
                and parts.password is None
                and "@" not in parts.netloc
                and _has_valid_port(parts.netloc)
                and not re.search(r"%(?![0-9A-Fa-f]{2})", url)
            )
            _ = parts.port
        except ValueError:
            valid = False
        if not valid:
            raise ValueError(
                f"line {number}: expected an absolute HTTP(S) URL without credentials; "
                "percent-encode spaces, Unicode, braces and backslashes"
            )
        urls.add(url)

    if not urls:
        raise ValueError("input contains no URLs")

    entries: list[str] = []
    for url in sorted(urls):
        key = "url-" + hashlib.sha256(url.encode("utf-8")).hexdigest()
        entries.append(
            f"@misc{{{key},\n"
            f"  howpublished = {{\\url{{{url}}}}},\n"
            f"  url = {{{url}}}\n"
            f"}}\n"
        )
    return "\n".join(entries)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--input",
        required=True,
        type=Path,
        help="UTF-8 file with one HTTP(S) URL per line",
    )
    parser.add_argument(
        "--output",
        required=True,
        type=Path,
        help="new .bib file (existing files are refused)",
    )
    args = parser.parse_args()

    result = render(args.input.read_text(encoding="utf-8-sig"))
    with args.output.open("x", encoding="utf-8", newline="\n") as output:
        output.write(result)


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError) as error:
        print(f"Bibliography generation failed: {error}", file=sys.stderr)
        sys.exit(1)
