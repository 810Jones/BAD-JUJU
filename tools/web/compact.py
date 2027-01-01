"""Share identical Godot 4.7 PCK payloads. Only run on disposable web exports."""
import hashlib
import json
import subprocess
import os
import struct
import sys
import tempfile
from pathlib import Path

# Build tools also run under python -I, which excludes the script directory.
sys.path.insert(0, str(Path(__file__).resolve().parent))
from block_groups import group


def read_at(file, offset, size):
    file.seek(offset)
    data = file.read(size)
    if len(data) != size:
        raise ValueError("Truncated pack")
    return data


class Pack:
    def __init__(self, path):
        self.path = path
        self.entries = {}
        with path.open("rb") as f:
            header = read_at(f, 0, 112)
            if struct.unpack_from("<4sIII", header) != (b"GDPC", 4, 4, 7):
                raise ValueError("Expected Godot 4.7 PCK v4")
            flags, self.base, directory = struct.unpack_from("<IQQ", header, 20)
            if flags != 2 or self.base != 112 or directory < self.base:
                raise ValueError("Unsupported PCK layout")
            self.header = bytearray(header)
            f.seek(directory)
            self.table = bytearray(f.read())
            count, = struct.unpack_from("<I", self.table)
            i = 4
            for _ in range(count):
                length, = struct.unpack_from("<I", self.table, i)
                i += 4
                name = bytes(self.table[i:i+length])
                i += length
                offset, size, _, flags = struct.unpack_from("<QQ16sI", self.table, i)
                if flags or offset % 16 or self.base + offset + size > directory or name in self.entries:
                    raise ValueError(f"Invalid resource {name}")
                payload = read_at(f, self.base + offset, size)
                self.entries[name] = (self.base + offset, size, hashlib.sha256(payload).digest(), i)
                i += 36
            if i != len(self.table):
                raise ValueError("Unexpected trailing bytes")

    def compact(self, common, godot=None):
        # Put identical resources in the same order on both platforms. The web
        # packager can then publish the resulting shared blocks just once.
        table = self.table.copy()
        header = self.header.copy()
        locations = {}
        with tempfile.TemporaryDirectory(dir=self.path.parent) as work:
            result = Path(work) / self.path.name
            with self.path.open("rb") as src, result.open("wb") as out:
                out.write(header)
                for name in sorted(self.entries, key=lambda n: (n not in common, group(n), n)):
                    start, size, key, index = self.entries[name]
                    if key not in locations:
                        locations[key] = out.tell() - self.base
                        out.write(read_at(src, start, size))
                        out.write(bytes(-size % 16))
                    struct.pack_into("<Q", table, index, locations[key])
                struct.pack_into("<Q", header, 32, out.tell())
                out.write(table)
                out.seek(0)
                out.write(header)
            recovered = Pack(result)
            if recovered.entries.keys() != self.entries.keys():
                raise ValueError("Resource list changed")
            with self.path.open("rb") as src, result.open("rb") as dst:
                for name, (start, size, _, _) in self.entries.items():
                    dest, length, _, _ = recovered.entries[name]
                    if size != length or read_at(src, start, size) != read_at(dst, dest, length):
                        raise ValueError(f"Changed resource {name}")
            if godot:
                manifest = Path(work) / "resources.json"
                manifest.write_text(json.dumps({
                    name.rstrip(b"\0").decode(): entry[2].hex()
                    for name, entry in self.entries.items()
                }))
                check = Path(__file__).resolve().with_name("check_packs.gd")
                subprocess.run([godot, "--headless", "--script", str(check), "--",
                                str(result.resolve()), str(manifest.resolve())],
                               cwd=work, check=True, timeout=120)
            print(self.path.name, len(self.entries), "resources checked,", len(locations),
                  "unique,", self.path.stat().st_size - result.stat().st_size, "bytes saved")
            os.replace(result, self.path)


if __name__ == "__main__":
    root = Path(sys.argv[1])
    desktop, phone = [Pack(root / name) for name in ("desktop.pck", "phone.pck")]
    common = {name for name in desktop.entries.keys() & phone.entries.keys()
              if desktop.entries[name][2] == phone.entries[name][2]}
    for pack in (desktop, phone):
        pack.compact(common, os.environ.get("GODOT", "godot"))
