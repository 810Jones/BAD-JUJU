"""Turns an exported web build into page files under 24 MB each: pack.py BUILD_DIR OUT_DIR VERSION"""
import concurrent.futures, json, pathlib, shutil, subprocess, sys

src, out, version = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), sys.argv[3]
shutil.rmtree(out / "data", ignore_errors=True)
(out / "data").mkdir(parents=True)
CUT = 24_000_000
files = {}
names = ("index.wasm", "desktop.pck", "phone.pck")
squash = lambda name: subprocess.run(["gzip", "-6nc", src / name], check=True, capture_output=True).stdout
for name, packed in zip(names, concurrent.futures.ThreadPoolExecutor().map(squash, names)):
    parts = []
    for i in range(0, len(packed), CUT):
        part = f"data/{name.replace('.', '-')}-{i // CUT}.bin"
        (out / part).write_bytes(packed[i:i + CUT])
        parts.append(part)
    kind = "application/wasm" if name.endswith("wasm") else "application/octet-stream"
    files[name] = {"parts": parts, "type": kind, "bytes": len(packed), "size": (src / name).stat().st_size}
for name in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"):
    shutil.copy(src / name, out / name)
size = (files["index.wasm"]["bytes"] + max(files[p]["bytes"] for p in ("desktop.pck", "phone.pck"))) // 1_000_000
page = pathlib.Path(__file__).with_name("page.html").read_text()
(out / "index.html").write_text(page.replace("MANIFEST", json.dumps(files)).replace("VERSION", version).replace("SIZE", str(size)))
print("download is about", size, "MB")
