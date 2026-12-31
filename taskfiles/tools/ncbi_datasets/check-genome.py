#!/usr/bin/env python
"""Verify one versioned NCBI DNA assembly ZIP without extraction."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import stat
import sys
import zipfile
from pathlib import Path, PurePosixPath
from typing import IO

REPORT_PATH = "ncbi_dataset/data/assembly_data_report.jsonl"
CATALOG_PATH = "ncbi_dataset/data/dataset_catalog.json"
MAX_META_BYTES = 16 * 1024 * 1024


def _member_path(name: str) -> str:
    if any(ord(ch) < 32 or ord(ch) == 127 for ch in name):
        raise ValueError(f"Control character in archive path: {name!r}")
    path = PurePosixPath(name)
    if path.is_absolute() or ".." in path.parts or "\\" in name or not path.parts:
        raise ValueError(f"Unexpected archive path: {name!r}")
    return str(path)


def _read_member(
    archive: zipfile.ZipFile,
    members: dict[str, zipfile.ZipInfo],
    key: str,
) -> bytes:
    info = members[key]
    if info.is_dir():
        raise ValueError(f"Expected file, got directory: {key}")
    with archive.open(info) as stream:
        data = stream.read(MAX_META_BYTES + 1)
    if len(data) > MAX_META_BYTES:
        raise ValueError(f"Metadata member exceeds size limit: {key}")
    return data


def _count_fasta(stream: IO[bytes]) -> tuple[int, int]:
    sequences = 0
    bases = 0
    current = 0
    identifiers: set[bytes] = set()
    for raw in stream:
        line = raw.strip()
        if not line:
            continue
        if line.startswith(b">"):
            identifier = line[1:].split()
            if (
                not identifier
                or identifier[0] in identifiers
                or (sequences and not current)
            ):
                raise ValueError(
                    "FASTA has an empty/duplicate identifier or empty sequence."
                )
            identifiers.add(identifier[0])
            sequences += 1
            current = 0
        else:
            if (
                not sequences
                or re.fullmatch(b"[ACGTRYSWKMBDHVNacgtryswkmbdhvn]+", line) is None
            ):
                raise ValueError("Expected DNA FASTA sequence after a header.")
            bases += len(line)
            current += len(line)
    if not sequences or not current:
        raise ValueError("Genomic FASTA contains no sequence.")
    return sequences, bases


def _check_package(file: Path, accession: str) -> None:
    with zipfile.ZipFile(file) as archive:
        members: dict[str, zipfile.ZipInfo] = {}
        for info in archive.infolist():
            name = _member_path(info.filename)
            mode = stat.S_IFMT(info.external_attr >> 16)
            if mode and not (
                (info.is_dir() and stat.S_ISDIR(mode))
                or (not info.is_dir() and stat.S_ISREG(mode))
            ):
                raise ValueError(f"Unsafe member file mode: {name}")
            if name in members:
                raise ValueError(f"Duplicate member: {name}")
            members[name] = info

        checksums: dict[str, str] = {}
        for line in (
            _read_member(archive, members, "md5sum.txt").decode("utf-8").splitlines()
        ):
            match = re.fullmatch(r"([0-9a-fA-F]{32}) [ *](.+)", line)
            if match is None:
                raise ValueError("Malformed MD5 manifest line.")
            digest, raw_name = match.groups()
            name = _member_path(raw_name)
            if name in checksums:
                raise ValueError(f"Duplicate checksum: {name}")
            checksums[name] = digest.lower()
        if not checksums:
            raise ValueError("Empty MD5 manifest.")

        dataset_files = {
            name
            for name, info in members.items()
            if not info.is_dir() and name.startswith("ncbi_dataset/")
        }
        missing_md5 = ({REPORT_PATH, CATALOG_PATH} | dataset_files) - checksums.keys()
        if missing_md5:
            raise ValueError(
                f"Archive files missing from md5sum.txt: {sorted(missing_md5)}"
            )

        for name, expected in checksums.items():
            info = members[name]
            if info.is_dir():
                raise ValueError(f"Checksum targets a directory: {name}")
            hasher = hashlib.md5(usedforsecurity=False)
            with archive.open(info) as stream:
                for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                    hasher.update(chunk)
            if hasher.hexdigest() != expected:
                raise ValueError(f"MD5 mismatch: {name}")

        report = [
            json.loads(line)
            for line in _read_member(archive, members, REPORT_PATH).splitlines()
            if line.strip()
        ]
        if len(report) != 1 or report[0].get("accession") != accession:
            raise ValueError(
                "Assembly report must contain exactly the requested accession/version."
            )

        catalog = json.loads(_read_member(archive, members, CATALOG_PATH))
        if not isinstance(catalog, dict):
            raise ValueError("Expected a dataset catalog object.")

        fasta = [
            name
            for name, info in members.items()
            if not info.is_dir()
            and name.startswith(f"ncbi_dataset/data/{accession}/")
            and name.endswith("_genomic.fna")
        ]
        if not fasta:
            raise ValueError(
                "Missing genomic FASTA; dehydrated packages are not complete."
            )

        catalog_fasta: list[str] = []
        for assembly in catalog.get("assemblies", []):
            for item in assembly.get("files", []):
                rel = _member_path(item["filePath"])
                name = _member_path(f"ncbi_dataset/data/{rel}")
                if (
                    name not in members
                    or members[name].is_dir()
                    or name not in checksums
                ):
                    raise ValueError(
                        f"Catalog file is missing or lacks a checksum: {name}"
                    )
                if item.get("fileType") == "GENOMIC_NUCLEOTIDE_FASTA":
                    if assembly.get("accession") != accession:
                        raise ValueError(
                            "Catalog FASTA accession differs from the requested assembly."
                        )
                    catalog_fasta.append(name)
        if len(catalog_fasta) != len(set(catalog_fasta)) or set(catalog_fasta) != set(
            fasta
        ):
            raise ValueError(
                "Catalog genomic FASTA files differ from archive contents."
            )

        sequences = 0
        bases = 0
        for name in fasta:
            with archive.open(members[name]) as stream:
                count, length = _count_fasta(stream)
            sequences += count
            bases += length

        expected_length = report[0].get("assemblyStats", {}).get("totalSequenceLength")
        if (
            expected_length is None
            or isinstance(expected_length, bool)
            or int(expected_length) != bases
        ):
            raise ValueError(
                "FASTA length missing or differs from assemblyStats.totalSequenceLength."
            )

        print(
            json.dumps(
                {
                    "accession": accession,
                    "md5_files_checked": len(checksums),
                    "fasta_files": len(fasta),
                    "sequences": sequences,
                    "bases": bases,
                }
            )
        )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--accession", required=True)
    parser.add_argument("--file", type=Path, required=True)
    args = parser.parse_args()

    if re.fullmatch(r"GC[AF]_[0-9]{9}\.[1-9][0-9]*", args.accession) is None:
        raise ValueError("Use one versioned assembly accession, e.g. GCA_000005845.2.")

    _check_package(args.file, args.accession)


if __name__ == "__main__":
    try:
        main()
    except (
        OSError,
        ValueError,
        KeyError,
        TypeError,
        AttributeError,
        zipfile.BadZipFile,
    ) as error:
        print(f"NCBI genome check failed: {error}", file=sys.stderr)
        sys.exit(1)
