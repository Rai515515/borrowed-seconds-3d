#!/usr/bin/env python3
"""16 KB page check for an APK (what `zipalign -c -P 16` does; Ubuntu's zipalign has no -P).
Every native library must have ELF load segments aligned to 16 KB; if it is stored uncompressed,
its data must also start on a 16 KB boundary inside the APK. Exit 1 on any failure."""
import struct
import sys
import zipfile

PAGE = 16384


def load_aligns(elf: bytes):
    if elf[:4] != b"\x7fELF" or elf[4] != 2:
        raise ValueError("not a 64-bit ELF")
    phoff = struct.unpack_from("<Q", elf, 32)[0]
    size, count = struct.unpack_from("<HH", elf, 54)
    for i in range(count):
        at = phoff + i * size
        if struct.unpack_from("<I", elf, at)[0] == 1:  # PT_LOAD
            yield struct.unpack_from("<Q", elf, at + 48)[0]


def main(path: str) -> int:
    bad = 0
    libs = 0
    with zipfile.ZipFile(path) as z, open(path, "rb") as raw:
        for info in z.infolist():
            if not (info.filename.startswith("lib/") and info.filename.endswith(".so")):
                continue
            libs += 1
            raw.seek(info.header_offset + 26)
            name_len, extra_len = struct.unpack("<HH", raw.read(4))
            start = info.header_offset + 30 + name_len + extra_len
            aligns = list(load_aligns(z.read(info)))
            elf_ok = bool(aligns) and min(aligns) >= PAGE
            stored = info.compress_type == zipfile.ZIP_STORED
            zip_ok = not stored or start % PAGE == 0
            bad += not (elf_ok and zip_ok)
            print("%s %s: ELF align %s, %s" % (
                "ok  " if elf_ok and zip_ok else "FAIL", info.filename, min(aligns, default=0),
                "stored at offset %% 16384 = %d" % (start % PAGE) if stored else "compressed (unpacked on install)"))
    if not libs:
        print("FAIL no native libraries found")
        return 1
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
