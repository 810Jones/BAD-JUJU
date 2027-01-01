"""Caps texture sizes for the browser build. Run on a scratch copy only: shrink.py PROJECT_DIR"""
import pathlib, re, sys

root = pathlib.Path(sys.argv[1])
FULL = ("assets/ui/", "assets/fonts/", "assets/items/")
KEEP_1K = ("assets/chars/", "assets/env/pine_forest/", "loader_zombie", "sky_")
DETAIL = re.compile(r"(normal|nrm|_nor|_orm|_arm|rough|metal|_ao)", re.I)
changed = 0
for f in root.rglob("*.import"):
    rel = f.relative_to(root).as_posix()
    text = f.read_text()
    if 'type="CompressedTexture2D"' not in text or "compress/mode=2" not in text or rel.startswith(FULL):
        continue
    limit = 1024 if any(k in rel for k in KEEP_1K) and "/wardrobe/" not in rel else 512
    if DETAIL.search(rel.rsplit("/", 1)[-1]):
        limit //= 2
    new = re.sub(r"process/size_limit=\d+", f"process/size_limit={limit}", text)
    if new != text:
        f.write_text(new)
        changed += 1
print("capped", changed, "textures")
