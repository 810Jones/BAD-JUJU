"""Verify the browser download against the export and emit sha256sum -c input."""
import hashlib
import json
import pathlib
import sys
import zlib


def verify(raw, site):
    page = (site / "index.html").read_text()
    manifest = json.loads(page.split("const FILES = ", 1)[1].split(";", 1)[0])
    if set(manifest) != {"phone.pck", "desktop.pck", "index.wasm"}:
        raise ValueError("Missing browser export")
    files = {}
    for name, entry in manifest.items():
        packed_size = 0
        with (raw / name).open("rb") as original:
            for part in entry["parts"]:
                path = site / part
                if not path.resolve().is_relative_to(site.resolve()):
                    raise ValueError(f"Unexpected part {part}")
                packed = path.read_bytes()
                if not 0 < len(packed) <= 24_000_000:
                    raise ValueError(f"Invalid part length {part}")
                files[part] = hashlib.sha256(packed).hexdigest()
                if part != "data-blocks/" + files[part] + ".bin":
                    raise ValueError(f"Wrong block digest {part}")
                stream = zlib.decompressobj(16 + zlib.MAX_WBITS)
                packed_size += len(packed)
                data = stream.decompress(packed)
                if not stream.eof or stream.unused_data or data != original.read(len(data)):
                    raise ValueError(f"Export mismatch in {part}")
            if not entry["parts"] or packed_size != entry["bytes"]:
                raise ValueError(f"Incomplete or extra compressed data in {name}")
            if original.tell() != entry["size"] or original.read(1):
                raise ValueError(f"Wrong unpacked length for {name}")
    for name in ("index.js", "index.audio.worklet.js", "index.audio.position.worklet.js"):
        data = (site / name).read_bytes()
        if data != (raw / name).read_bytes():
            raise ValueError(f"Wrong runtime file {name}")
        files[name] = hashlib.sha256(data).hexdigest()
    files["index.html"] = hashlib.sha256((site / "index.html").read_bytes()).hexdigest()
    return files


if __name__ == "__main__":
    for path, digest in verify(*map(pathlib.Path, sys.argv[1:])).items():
        print(f"{digest}  {path}")
