"""Exercise a changed script and a damaged cache in tiny, isolated web exports."""
import hashlib
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

tools = Path(__file__).resolve().parent


def export(raw, dest, env, script):
    # A PCK v4 header, two aligned payloads and the resource directory.
    for kind in ["phone", "desktop"]:
        data = bytearray(112)
        entries = bytearray(struct.pack("<I", 2))
        for name, payload in [(b"scene.scn", b"model" * 40), (b"player.gdc", script)]:
            entries.extend(struct.pack("<I", len(name)) + name)
            entries.extend(struct.pack("<QQ16sI", len(data)-112, len(payload), bytes(16), 0))
            data.extend(payload)
            data.extend(bytes(-len(data) % 16))
        struct.pack_into("<4sIII4xIQQ", data, 0, b"GDPC", 4, 4, 7, 2, 112, len(data))
        (raw / (kind + ".pck")).write_bytes(data + entries)
    for task in ["pack", "verify"]:
        args = [sys.executable, "-IB", str(tools / (task + ".py")), str(raw), str(dest)]
        if task == "pack":
            args.append("test")
        subprocess.run(args, env=env, check=True, stdout=subprocess.DEVNULL)
    page = (dest / "index.html").read_text()
    return json.loads(page.split("const FILES = ")[1].split(";", 1)[0])["desktop.pck"]["parts"]


with tempfile.TemporaryDirectory() as work:
    base = Path(work)
    env = dict(os.environ, SCRATCH=work)
    for name in ["index.wasm", "index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"]:
        (base / name).write_bytes(name.encode())
    first = export(base, base / "a", env, b"first")
    scene = base / "gzip-v1" / hashlib.sha256(b"model"*40 + bytes(8)).hexdigest()
    original = scene.read_bytes()
    for i, faulty in enumerate([b"broken", original[:-1], original + b"junk"]):
        scene.write_bytes(faulty)
        second = export(base, base / str(i), env, b"a longer second script")
        assert scene.read_bytes() == original
        assert len(first) == len(second) == 4
        assert first[1] == second[1] and first[2] != second[2]
    print("PASS changed code reuses scene block and repairs damaged gzip entries")
