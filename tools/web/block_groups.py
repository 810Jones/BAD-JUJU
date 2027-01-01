"""Keep frequent code changes separate from expensive scene and texture downloads."""


def group(name):
    path = name.rstrip(b"\0")
    if path.endswith((b".gdc", b".gd", b".gdshader", b".bin", b".remap", b".cfg")):
        return 3
    if path.endswith(b".scn"):
        return 2
    if path.endswith(b".ctex"):
        return 1
    return 0
