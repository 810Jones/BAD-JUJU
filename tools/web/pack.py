"""Turns an exported web build into page files under 24 MB each: pack.py BUILD_DIR OUT_DIR VERSION"""
import concurrent.futures
import gzip
import hashlib
import json
from itertools import islice
import pathlib
import shutil
import struct
import sys

src, out, version = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), sys.argv[3]
(out / "data-blocks").mkdir(parents=True, exist_ok=True)


def chunks(path):
    if path.suffix != ".pck":
        yield path.read_bytes()
        return
    # Godot 4.7 PCK v4. Keep the variable header and directory apart from assets.
    with path.open("rb") as src:
        yield from pack_chunks(src, path)


def pack_chunks(src, path):
    data = src.read(112)
    magic, fmt = struct.unpack_from("<4sI", data)
    flags, base, directory = struct.unpack_from("<IQQ", data, 20)
    if (magic, fmt, flags) != (b"GDPC", 4, 2):
        raise ValueError(f"Unsupported pack format in {path}")
    src.seek(directory)
    data = src.read()
    count, = struct.unpack_from("<I", data)
    cursor = 4
    boundaries = set()
    for _ in range(count):
        length, = struct.unpack_from("<I", data, cursor)
        cursor += 4 + length
        offset, = struct.unpack_from("<Q", data, cursor)
        cursor += 36
        if not base <= base + offset <= directory:
            raise ValueError("Invalid file offset")
        boundaries.add(base + offset)
    src.seek(0)
    yield src.read(base)
    start = base
    for end in sorted(boundaries | {directory}):
        while end - start > 16_000_000:
            yield src.read(8_000_000)
            start += 8_000_000
        if end - start >= 6_000_000 or end == directory:
            yield src.read(end - start)
            start = end
    yield data


def squash(block):
    return gzip.compress(block, compresslevel=6, mtime=0)


def compressed(pool, path):
    source = chunks(path)
    # Bound outstanding work even on Python versions where map queues all inputs.
    while batch := list(islice(source, 2)):
        yield from pool.map(squash, batch)


files = {}
for name in ("index.wasm", "desktop.pck", "phone.pck"):
    parts = []
    size = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        for block in compressed(pool, src / name):
            if len(block) > 24_000_000:
                raise ValueError(f"Oversize block in {name}")
            part = "data-blocks/" + hashlib.sha256(block).hexdigest() + ".bin"
            (out / part).write_bytes(block)
            parts.append(part)
            size += len(block)
    kind = "application/wasm" if name.endswith("wasm") else "application/octet-stream"
    files[name] = {"parts": parts, "type": kind, "bytes": size, "size": (src / name).stat().st_size}
for name in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copy(src / name, out / name)
size = (files["index.wasm"]["bytes"] + max(files[p]["bytes"] for p in ("desktop.pck", "phone.pck"))) // 1_000_000
page = pathlib.Path(__file__).with_name("page.html").read_text()
(out / "index.html").write_text(page.replace("MANIFEST", json.dumps(files)).replace("VERSION", version).replace("SIZE", str(size)))
print("download is about", size, "MB")
