#!/usr/bin/env python3
"""Set the import compression of every 3D texture (.import files only; source art is never touched).

    python3 tools/art/mobile_textures.py            apply
    python3 tools/art/mobile_textures.py --check    exit 1 if any texture breaks the rules

Rules, first match wins (assets/models and assets/third_party only; assets/ui is 2D and stays lossless):
  1. tiny (<=128 px), or a flat dial/palette (<=256 px and <=64 colours): lossless
  2. everything else: Basis Universal (small in the APK; unpacked on the phone to a GPU format), mipmaps on,
     *_normal files marked as normal maps

Size: a texture above 256 px is imported smaller (256, else 512) when shrinking it and scaling it back changes no
channel by more than LOSS (RMS, out of 255). Dexter and the sign/print atlases are never shrunk. The source file keeps
its full size; only process/size_limit changes. Needs Pillow.
"""
import re
import sys
from pathlib import Path
from PIL import Image, ImageChops, ImageStat

ROOT = Path(__file__).resolve().parents[2]
FULL_SIZE = re.compile(r"(signs|print)_atlas|hero_debtor|dexter|chrono_blade")
LOSS = 4.0
LIMITS = (256, 512)


def size_limit(p: Path) -> int:
    """Smallest import size that keeps the picture (0 = full size)."""
    if FULL_SIZE.search(p.name) and not p.stem.endswith("_orm"):
        return 0
    with Image.open(p) as src:
        im = src.convert("RGBA" if src.mode in ("RGBA", "LA", "PA") else "RGB")
    for limit in LIMITS:
        if max(im.size) <= limit:
            return 0
        k = limit / max(im.size)
        small = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
        back = small.resize(im.size, Image.BILINEAR)
        if max(ImageStat.Stat(ImageChops.difference(im, back)).rms) <= LOSS:
            return limit
    return 0


def ignored(p: Path) -> bool:
    return any((d / ".gdignore").exists() for d in p.parents if ROOT in d.parents)


def wanted(p: Path) -> dict:
    with Image.open(p) as im:
        size = max(im.size)
        flat = size <= 256 and im.convert("RGBA").getcolors(64) is not None
    if size <= 128 or flat:
        return {"compress/mode": "0"}
    normal = re.search(r"_normal(_v\d+)?$", p.stem) is not None
    return {
        "compress/mode": "4",
        "compress/normal_map": "1" if normal else "2",
        "compress/high_quality": "false",
        "mipmaps/generate": "true",
        "detect_3d/compress_to": "0",
        "process/size_limit": str(size_limit(p)),
    }


def main() -> int:
    check = "--check" in sys.argv
    changed = []
    for folder in ("assets/models", "assets/third_party"):
        for imp in sorted((ROOT / folder).rglob("*.import")):
            src = imp.with_suffix("")
            text = imp.read_text()
            if 'importer="texture"' not in text or not src.exists() or ignored(src):
                continue
            new = text
            for key, value in wanted(src).items():
                new = re.sub(rf"^{re.escape(key)}=.*$", f"{key}={value}", new, flags=re.M)
            if new != text:
                changed.append(src.relative_to(ROOT))
                if not check:
                    imp.write_text(new)
    print(f"{len(changed)} texture(s) {'break the rules' if check else 'updated'}")
    if check:
        for p in changed[:20]:
            print(" ", p)
    return 1 if check and changed else 0


if __name__ == "__main__":
    sys.exit(main())
