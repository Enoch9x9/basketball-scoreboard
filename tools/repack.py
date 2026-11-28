# -*- coding: utf-8 -*-
"""Merge classes.dex into the aapt2-built base APK.

Android 11+ (targetSdk 30+) requires resources.arsc to be stored
uncompressed, so every entry is rewritten with an explicit method.
"""
import sys
import zipfile

src, dex_path, out_path = sys.argv[1], sys.argv[2], sys.argv[3]

with zipfile.ZipFile(src) as zin:
    entries = []
    for info in zin.infolist():
        if info.is_dir():
            continue
        data = zin.read(info.filename)
        method = zipfile.ZIP_STORED if info.filename == "resources.arsc" else zipfile.ZIP_DEFLATED
        entries.append((info.filename, data, method))

names = [e[0] for e in entries]
if "classes.dex" in names:
    entries = [e for e in entries if e[0] != "classes.dex"]

with open(dex_path, "rb") as fh:
    dex = fh.read()

entries.insert(0, ("classes.dex", dex, zipfile.ZIP_DEFLATED))

with zipfile.ZipFile(out_path, "w") as zout:
    for name, data, method in entries:
        zi = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
        zi.compress_type = method
        zi.external_attr = 0o644 << 16
        zout.writestr(zi, data)

print("packed %d entries -> %s (%d bytes)" % (len(entries), out_path, len(dex)))
