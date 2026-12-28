#!/usr/bin/env python3
"""Optional, verified compaction of a Godot 4.7 standalone unencrypted web PCK.

The exporter stores byte-identical textures under multiple legitimate resource
paths. Keep every path, size, flags, original MD5 and payload; point identical
payloads at one aligned physical span. No re-encoding, source-art modification,
or encrypted/sparse/delta pack support. Refuse unknown/malformed formats.

Usage: python3 compact_web_export.py /path/to/raw /path/to/compact
Then package the compact directory using package_godot_web.py.
"""
from __future__ import annotations

import argparse
from dataclasses import dataclass
import hashlib
import json
import mmap
import os
from pathlib import Path
import re
import shutil
import struct
import tempfile

HEADER = struct.Struct("<4sIIIIIQQ")
ENTRY = struct.Struct("<QQ16sI")
FORMAT = 4
FLAGS = 2  # plain, relative data offsets; no encrypted directory or sparse pack
ALIGNMENT = 16


@dataclass(frozen=True)
class Entry:
    path: bytes  # exact padded name as exported, including UTF-8 encoding
    offset: int  # relative to data base
    size: int
    md5: bytes
    flags: int

    @property
    def name(self) -> str:
        return self.path.rstrip(b"\0").decode("utf-8")


def directory(data: mmap.mmap | bytes) -> tuple[int, int, list[Entry]]:
    if len(data) < 104:
        raise ValueError("PCK header truncated")
    magic, fmt, major, minor, patch, flags, base, end = HEADER.unpack_from(data)
    if magic != b"GDPC" or fmt != FORMAT or (major, minor) != (4, 7) or flags != FLAGS:
        raise ValueError("Only plain standalone Godot 4.7 format-4 PCK is supported")
    if not 104 <= base <= 4096 or not base <= end <= len(data) - 4:
        raise ValueError("Bad PCK data/directory boundaries")
    count, = struct.unpack_from("<I", data, end)
    if count == 0 or count > (len(data) - end) // (ENTRY.size + 4):
        raise ValueError("Bad PCK entry count")
    pos = end + 4
    entries: list[Entry] = []
    names: set[str] = set()
    for _ in range(count):
        if pos + 4 > len(data):
            raise ValueError("Truncated PCK path length")
        length, = struct.unpack_from("<I", data, pos)
        pos += 4
        if not 0 < length <= 4096 or length % 4 or pos + length + ENTRY.size > len(data):
            raise ValueError("Bad PCK path length")
        path = bytes(data[pos:pos + length])
        pos += length
        e = Entry(path, *ENTRY.unpack_from(data, pos))
        pos += ENTRY.size
        name = e.name
        if not name or "\0" in name or name in names:
            raise ValueError("Duplicate or malformed PCK path")
        names.add(name)
        if e.flags != 0 or base + e.offset + e.size > end:
            raise ValueError(f"Unsupported or truncated PCK data for {name}")
        entries.append(e)
    if pos != len(data):
        raise ValueError("Unexpected trailing bytes; refuse to rewrite pack")
    # Refuse partial overlaps. Exact shared spans are okay (already compacted);
    # empty files have no physical range.
    previous_end = base
    for start, span in sorted({(base + e.offset, e.size) for e in entries if e.size}):
        if start < previous_end:
            raise ValueError("Partially overlapping PCK data")
        previous_end = start + span
    return base, end, entries


def digest(data: mmap.mmap | bytes, base: int, e: Entry) -> bytes:
    payload = data[base + e.offset:base + e.offset + e.size]
    if hashlib.md5(payload, usedforsecurity=False).digest() != e.md5:
        raise ValueError(f"Original PCK entry integrity mismatch: {e.name}")
    return hashlib.sha256(payload).digest()


def pad(file) -> None:
    file.write(b"\0" * ((-file.tell()) % ALIGNMENT))


def compact_pack(source: Path, destination: Path) -> tuple[int, int, int]:
    source, destination = source.resolve(), destination.resolve()
    if source == destination or destination.exists():
        raise ValueError("Output must be a new file")
    destination.parent.mkdir(parents=True, exist_ok=True)
    pending = None
    try:
        with source.open("rb") as src, mmap.mmap(src.fileno(), 0, access=mmap.ACCESS_READ) as original:
            base, _, entries = directory(original)
            signatures = {entry.path: digest(original, base, entry) for entry in entries}
            canonical: dict[tuple[int, bytes], tuple[int, Entry]] = {}
            offsets: dict[bytes, int] = {}
            with tempfile.NamedTemporaryFile("w+b", prefix=".bs-pck-compact-", dir=destination.parent,
                                             delete=False) as output:
                pending = Path(output.name)
                output.write(original[:base])
                # Retain original physical ordering for sequential file access.
                for e in sorted(entries, key=lambda item: item.offset):
                    key = (e.size, signatures[e.path])
                    if key in canonical:
                        offset, other = canonical[key]
                        # Exact comparison in addition to matching SHA256.
                        if original[base + e.offset:base + e.offset + e.size] != original[base + other.offset:base + other.offset + other.size]:
                            raise ValueError("Unexpected payload digest collision")
                        offsets[e.path] = offset
                        continue
                    pad(output)
                    offset = output.tell() - base
                    canonical[key] = (offset, e)
                    offsets[e.path] = offset
                    output.write(original[base + e.offset:base + e.offset + e.size])
                pad(output)
                directory_offset = output.tell()
                output.write(struct.pack("<I", len(entries)))
                for e in entries:
                    output.write(struct.pack("<I", len(e.path)))
                    output.write(e.path)
                    output.write(ENTRY.pack(offsets[e.path], e.size, e.md5, e.flags))
                output.seek(32)
                output.write(struct.pack("<Q", directory_offset))

            # Independently parse the resulting pack and verify ALL logical files
            # against original bytes, including paths/MD5/flags and exact order.
            with pending.open("rb") as f, mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ) as compact:
                new_base, _, new_entries = directory(compact)
                if new_base != base or len(new_entries) != len(entries):
                    raise ValueError("Compacted PCK directory changed")
                for old, new in zip(entries, new_entries):
                    if (old.path, old.size, old.md5, old.flags) != (new.path, new.size, new.md5, new.flags):
                        raise ValueError(f"Compacted PCK metadata changed: {old.name}")
                    if digest(compact, new_base, new) != signatures[old.path]:
                        raise ValueError(f"Compacted PCK content changed: {old.name}")
                    if compact[new_base + new.offset:new_base + new.offset + new.size] != original[base + old.offset:base + old.offset + old.size]:
                        raise ValueError(f"Compacted PCK bytes differ: {old.name}")
                before, after = len(original), len(compact)
            if after > before:
                raise ValueError("No smaller representation produced")
            if destination.exists():
                raise ValueError("Destination appeared during verification")
            os.replace(pending, destination)
            pending = None
            return before, after, len(entries)
    finally:
        if pending is not None:
            pending.unlink(missing_ok=True)


def patch_file_size(html: str, original_size: int, compact_size: int) -> str:
    # Godot's single embedded config controls progress, including PCK size.
    match = re.search(r"\bconst\s+GODOT_CONFIG\s*=\s*", html)
    if match is None:
        raise ValueError("Godot export config not found")
    config, length = json.JSONDecoder().raw_decode(html[match.end():])
    if not isinstance(config, dict) or not isinstance(config.get("fileSizes"), dict):
        raise ValueError("Unexpected Godot config layout")
    if config["fileSizes"].get("index.pck") != original_size:
        raise ValueError("HTML PCK size does not match original pack")
    config["fileSizes"]["index.pck"] = compact_size
    return html[:match.end()] + json.dumps(config, separators=(",", ":")) + html[match.end() + length:]


def compact_web(source: Path, destination: Path) -> tuple[int, int, int]:
    source, destination = source.resolve(), destination.resolve()
    if destination.exists() or source == destination or source in destination.parents or destination in source.parents:
        raise ValueError("Output must be a new, non-nested directory")
    if not (source / "index.html").is_file() or not (source / "index.pck").is_file():
        raise ValueError("Expected original raw Godot export (index.pck/index.html)")
    if (source / "chunk-manifest.json").exists():
        raise ValueError("Compact the raw export BEFORE chunk packaging")
    destination.parent.mkdir(parents=True, exist_ok=True)
    pending = Path(tempfile.mkdtemp(prefix=".bs-web-compact-", dir=destination.parent))
    try:
        for entry in source.iterdir():
            if entry.is_symlink() or not entry.is_file():
                raise ValueError("Unexpected non-regular file in raw export")
            if entry.name not in ("index.pck", "index.html"):
                shutil.copy2(entry, pending / entry.name)
        before, after, files = compact_pack(source / "index.pck", pending / "index.pck")
        html = patch_file_size((source / "index.html").read_text(encoding="utf-8"), before, after)
        (pending / "index.html").write_text(html, encoding="utf-8")
        if destination.exists():
            raise ValueError("Destination appeared during verification")
        os.replace(pending, destination)
        return before, after, files
    finally:
        if pending.exists():
            shutil.rmtree(pending)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    parser.add_argument("--pack-only", action="store_true", help="compact standalone PCK only; for verification")
    args = parser.parse_args()
    try:
        before, after, files = (compact_pack if args.pack_only else compact_web)(args.source, args.destination)
        print(f"VERIFIED {files} PCK paths byte-for-byte. {before} → {after} bytes "
              f"({(before-after)/2**20:.2f} MiB saved).")
    except (OSError, ValueError, UnicodeError, struct.error) as error:
        parser.exit(1, f"ERROR: {error}\n")


if __name__ == "__main__":
    main()
