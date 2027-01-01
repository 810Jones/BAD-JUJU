"""Turns an exported web build into page files under 24 MB each: pack.py BUILD_DIR OUT_DIR VERSION"""
import concurrent.futures
import gzip
import hashlib
import json
from itertools import islice
import os
import pathlib
import shutil
import struct
import sys
import tempfile
import zlib

# Build tools also run under python -I, which excludes the script directory.
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from block_groups import group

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
    boundaries = {}
    for _ in range(count):
        length, = struct.unpack_from("<I", data, cursor)
        name = data[cursor + 4:cursor + 4 + length]
        cursor += 4 + length
        offset, = struct.unpack_from("<Q", data, cursor)
        cursor += 36
        if not base <= base + offset <= directory:
            raise ValueError("Invalid file offset")
        boundaries.setdefault(base + offset, group(name))
    src.seek(0)
    yield src.read(base)
    start = base
    current = boundaries.get(base)
    for end in sorted(boundaries.keys() | {directory}):
        # End a block when the next resource belongs to a different group.
        # No padding is introduced, so the original PCK is reconstructed exactly.
        next_group = boundaries.get(end)
        while end - start > 16_000_000:
            yield src.read(8_000_000)
            start += 8_000_000
        if end > start and (end - start >= 6_000_000 or end == directory or next_group != current):
            yield src.read(end - start)
            start = end
        current = next_group
    yield data


cache = pathlib.Path(os.environ["SCRATCH"]) / "gzip-v1" if os.environ.get("SCRATCH") else None
if cache:
    cache.mkdir(parents=True, exist_ok=True)


def squash(block):
    if not cache:
        return gzip.compress(block, compresslevel=6, mtime=0)
    path = cache / hashlib.sha256(block).hexdigest()
    # Check the exact bytes before reusing any result. Bound the output of a
    # corrupt cache entry, and reject trailing or incomplete gzip members.
    try:
        with path.open("rb") as saved:
            packed = saved.read(24_000_001)
        decoder = zlib.decompressobj(31)
        if (len(packed) <= 24_000_000 and decoder.decompress(packed, len(block) + 1) == block
                and decoder.eof and not decoder.unused_data):
            return packed
    except (FileNotFoundError, zlib.error):
        pass
    packed = gzip.compress(block, compresslevel=6, mtime=0)
    with tempfile.NamedTemporaryFile(dir=cache, delete=False) as temp:
        temp.write(packed)
    os.replace(temp.name, path)
    return packed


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
