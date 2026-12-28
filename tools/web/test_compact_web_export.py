"""Regression for the optional plain PCK v4 compactor."""
import hashlib
import json
from pathlib import Path
import struct
import tempfile
import unittest

from compact_web_export import compact_pack, compact_web, directory, HEADER, ENTRY


def fixture_pack(path: Path, entries: list[tuple[str, bytes]], flags: int = 2) -> None:
    # Standalone format 4 PCK matching the documented Godot field layout.
    base = 112
    data = bytearray(HEADER.pack(b"GDPC", 4, 4, 7, 2, flags, base, 0))
    data.extend(bytes(base - len(data)))
    directory_rows = []
    for name, payload in entries:
        offset = len(data) - base
        data += payload
        data += bytes((-len(data)) % 16)
        utf8 = name.encode()
        utf8 += bytes((-len(utf8)) % 4)
        directory_rows.append(struct.pack("<I", len(utf8)) + utf8 +
                              ENTRY.pack(offset, len(payload), hashlib.md5(payload, usedforsecurity=False).digest(), 0))
    struct.pack_into("<Q", data, 32, len(data))
    data += struct.pack("<I", len(directory_rows)) + b"".join(directory_rows)
    path.write_bytes(data)


class CompactWebTests(unittest.TestCase):
    def test_duplicate_fixtures_and_html_progress(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            raw, optimized = root / "raw", root / "optimized"
            raw.mkdir()
            files = [("assets/a", b"abcd" * 256), ("assets/b", b"abcd" * 256),
                     ("assets/c", b"efgh" * 256), ("empty/file", b"")]
            source = raw / "index.pck"
            fixture_pack(source, files)
            old_bytes = source.read_bytes()
            config = {"fileSizes": {"index.pck": len(old_bytes), "index.wasm": 4}, "args": []}
            (raw / "index.html").write_text("<script>const GODOT_CONFIG = " + json.dumps(config) + ";</script>")
            (raw / "index.wasm").write_bytes(b"wasm")
            before, after, count = compact_web(raw, optimized)
            self.assertEqual(count, len(files))
            self.assertEqual(before, len(old_bytes))
            self.assertEqual(before - after, len(files[0][1]))
            self.assertEqual(source.read_bytes(), old_bytes, "source unchanged")
            compact = (optimized / "index.pck").read_bytes()
            base, _, entries = directory(compact)
            self.assertEqual(entries[0].offset, entries[1].offset, "duplicates share data offset")
            self.assertNotEqual(entries[1].offset, entries[2].offset, "equal-sized different payload retained")
            for e, (name, payload) in zip(entries, files):
                self.assertEqual(e.name, name)
                self.assertEqual(compact[base + e.offset:base + e.offset + e.size], payload)
            html = (optimized / "index.html").read_text()
            self.assertIn(f'"index.pck":{after}', html)
            self.assertIn('"index.wasm":4', html)
            self.assertEqual((optimized / "index.wasm").read_bytes(), b"wasm")
            with self.assertRaises(ValueError):
                compact_web(raw, optimized)  # never overwrite

    def test_fail_closed_on_corruption_and_flags(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            source, output = root / "input.pck", root / "output.pck"
            fixture_pack(source, [("a", b"same"), ("b", b"same")], flags=3)
            with self.assertRaises(ValueError):
                compact_pack(source, output)
            self.assertFalse(output.exists())
            fixture_pack(source, [("a", b"same"), ("b", b"same")])
            data = bytearray(source.read_bytes())
            data[112] ^= 1
            source.write_bytes(data)
            with self.assertRaisesRegex(ValueError, "integrity mismatch"):
                compact_pack(source, output)
            self.assertFalse(output.exists())

    def test_incorrect_html_size_refused(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            raw, optimized = root / "raw", root / "optimized"
            raw.mkdir()
            fixture_pack(raw / "index.pck", [("a", b"same"), ("b", b"same")])
            (raw / "index.html").write_text('const GODOT_CONFIG = {"fileSizes":{"index.pck":1}};')
            with self.assertRaisesRegex(ValueError, "does not match"):
                compact_web(raw, optimized)
            self.assertFalse(optimized.exists())


if __name__ == "__main__":
    unittest.main()
