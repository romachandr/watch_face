"""Compares two font directories: .fnt and .xml as text, .png by pixels.
Usage: python3 tools/check_fonts.py resources/fonts /tmp/fonts
"""
import os
import sys
from PIL import Image

a, b = sys.argv[1], sys.argv[2]
bad = []
for name in sorted(set(os.listdir(a)) | set(os.listdir(b))):
    pa, pb = os.path.join(a, name), os.path.join(b, name)
    if not (os.path.exists(pa) and os.path.exists(pb)):
        bad.append(name + ": present in only one directory")
    elif name.endswith(".png"):
        ia, ib = Image.open(pa).convert("RGBA"), Image.open(pb).convert("RGBA")
        if ia.size != ib.size or ia.tobytes() != ib.tobytes():
            bad.append(name + ": pixels differ")
    elif open(pa, "rb").read() != open(pb, "rb").read():
        bad.append(name + ": text differs")
if bad:
    print("::error::resources/fonts is out of date: run python3 tools/export_fonts.py and commit")
    print("\n".join(bad))
    sys.exit(1)
print("fonts are up to date")
