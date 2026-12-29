"""Turns an exported web build into page files under 24 MB each: pack.py BUILD_DIR OUT_DIR VERSION"""
import concurrent.futures
import gzip
import hashlib
import json
import pathlib
import shutil
import struct
import sys

src, out, version = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), sys.argv[3]
(out / "data-blocks").mkdir(parents=True, exist_ok=True)


def chunks(path):
    data = path.read_bytes()
    if path.suffix != ".pck":
        yield data
        return
    # Godot 4.7 PCK v4. Keep the variable header and directory apart from assets.
    magic, fmt = struct.unpack_from("<4sI", data)
    flags, base, directory = struct.unpack_from("<IQQ", data, 20)
    if (magic, fmt, flags) != (b"GDPC", 4, 2):
        raise ValueError(f"Unsupported pack format in {path}")
    count, = struct.unpack_from("<I", data, directory)
    cursor = directory + 4
    boundaries = set()
    for _ in range(count):
        length, = struct.unpack_from("<I", data, cursor)
        cursor += 4 + length
        offset, = struct.unpack_from("<Q", data, cursor)
        cursor += 36
        if not base <= base + offset <= directory:
            raise ValueError("Invalid file offset")
        boundaries.add(base + offset)
    yield data[:base]
    start = base
    for end in sorted(boundaries | {directory}):
        while end - start > 16_000_000:
            yield data[start:start + 8_000_000]
            start += 8_000_000
        if end - start >= 6_000_000 or end == directory:
            yield data[start:end]
            start = end
    yield data[directory:]


def squash(block):
    return gzip.compress(block, compresslevel=6, mtime=0)


files = {}
for name in ("index.wasm", "desktop.pck", "phone.pck"):
    parts = []
    size = 0
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        for block in pool.map(squash, chunks(src / name)):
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
