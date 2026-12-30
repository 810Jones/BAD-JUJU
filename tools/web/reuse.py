"""Repack a release with unchanged compressed blocks from the previous one.

Usage: reuse.py RAW_DIR NEW_SITE PREVIOUS_SITE OUTPUT_SITE VERSION
The verifier must run on OUTPUT_SITE before publishing it.
"""
import gzip
import hashlib
import json
from pathlib import Path
import re
import shutil
import sys

raw, current, previous, output = map(Path, sys.argv[1:5])
version = sys.argv[5]
output.mkdir(parents=True, exist_ok=True)
(output / "data-blocks").mkdir(exist_ok=True)

def manifest(site):
    match = re.search(r"const FILES = (.*?);", (site / "index.html").read_text())
    if not match:
        raise ValueError("Missing browser manifest")
    return json.loads(match.group(1))

old, built = manifest(previous), manifest(current)
files = dict(built)
for name in ("desktop.pck", "phone.pck"):
    whole = (raw / name).read_bytes()
    matches = []
    for part in old[name]["parts"]:
        compressed = (previous / part).read_bytes()
        chunk = gzip.decompress(compressed)
        at = whole.find(chunk)
        if at >= 0:
            matches.append((at, at + len(chunk), part))
    matches.sort(key=lambda row: (row[0], -(row[1] - row[0])))
    chosen = []
    end = 0
    for row in matches:
        if row[0] >= end:
            chosen.append(row)
            end = row[1]
    parts = []
    bytes_total = [0]

    def add(data, old_part=None):
        if old_part:
            part = old_part
            source = previous / part
            target = output / part
            if not target.exists():
                target.hardlink_to(source)
            bytes_total[0] += source.stat().st_size
        else:
            compressed = gzip.compress(data, compresslevel=6, mtime=0)
            part = "data-blocks/" + hashlib.sha256(compressed).hexdigest() + ".bin"
            target = output / part
            target.write_bytes(compressed)
            bytes_total[0] += len(compressed)
        parts.append(part)

    cursor = 0
    for start, stop, old_part in chosen + [(len(whole), len(whole), "")]:
        while cursor < start:
            limit = min(start, cursor + 8_000_000)
            add(whole[cursor:limit])
            cursor = limit
        if old_part:
            add(b"", old_part)
            cursor = stop
    files[name] = dict(built[name], parts=parts, bytes=bytes_total[0])

for name, record in built.items():
    if name.endswith(".pck"):
        continue
    for part in record["parts"]:
        source = current / part
        target = output / part
        if not target.exists():
            target.hardlink_to(source)
for name in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copy2(current / name, output / name)
size = (files["index.wasm"]["bytes"] + max(files[p]["bytes"] for p in ("desktop.pck", "phone.pck"))) // 1_000_000
page = Path(__file__).with_name("page.html").read_text()
(output / "index.html").write_text(page.replace("MANIFEST", json.dumps(files)).replace("VERSION", version).replace("SIZE", str(size)))
print("download is about", size, "MB")
