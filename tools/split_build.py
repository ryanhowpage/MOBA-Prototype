#!/usr/bin/env python3
"""Splits an exported Windows build into files that change at different speeds,
so the launcher downloads only what an update touched.

The launcher compares whole files. A build that is one big exe is downloaded
again for every changed line of code, so publish-launcher.yml exports with
RELAY_SPLIT_PACKS=1 (addons/build_info then leaves the game data out of the
exe) and runs this on the result:

  MOBA-BETA.exe     the engine; changes with a new Godot version or icon
  MOBA-BETA.pck     code, scenes, data, shaders; changes with every update
  packs/models.pck, pictures.pck, sounds.pck, music.pck
                    art/ and audio/ by kind; each changes only with its files

A file's pack depends only on its path, and a pack's bytes only on the files in
it (sorted, no dates), so a pack nobody touched stays byte for byte the same.
The .pck lists the packs it was made with in res://packs.cfg, and
core/packs.gd loads them before anything else in the game starts.

Usage:
  python tools/split_build.py split --exe build/windows-beta/MOBA-BETA.exe
  python tools/split_build.py check --exe build/windows-beta/MOBA-BETA.exe --project .

`check` reads the finished files again and fails if a file is in no pack or in
two, or if a pack is missing, damaged or from another build. Standard library
only.
"""

import argparse
import hashlib
import os
import re
import struct
import sys

MAGIC = 0x43504447  # "GDPC"
VERSIONS = (3, 4)  # Godot 4.5 and later: the directory is at the end
REL_FILEBASE = 2
HEADER = struct.Struct("<6IQQ64x")
ALIGN = 16

FOLDER = "packs"
LIST = "packs.cfg"
# Only these kinds of file in art/ and audio/ leave the .pck. Scripts, scenes
# and everything outside those folders (icon.png too, which the engine shows
# before core/packs.gd runs) stay in it. Replaying the 224 DEV updates before
# December 27 showed these four save more than spreading files over many packs.
FOLDERS = ("art/", "audio/")
KINDS = {
    "models": (".res", ".mesh", ".glb", ".gltf", ".obj"),
    "pictures": (".png", ".jpg", ".jpeg", ".webp", ".svg", ".exr", ".hdr"),
    "sounds": (".wav",),
    "music": (".ogg", ".mp3", ".ogv"),
}
IMPORTED = re.compile(rb'"res://(\.godot/imported/[^"]+)"')


class PackError(Exception):
    pass


class Entry:
    def __init__(self, path, offset, size, md5):
        self.path, self.offset, self.size, self.md5 = path, offset, size, md5


class Pack:
    """A .pck file's directory. Offsets are from the start of the file."""

    def __init__(self, path):
        self.path = path
        self.size = os.path.getsize(path)
        with open(path, "rb") as f:
            head = f.read(HEADER.size)
            if len(head) < HEADER.size:
                raise PackError("%s is not a Godot pack" % path)
            magic, version, major, minor, patch, flags, base, start = HEADER.unpack(head)
            if magic != MAGIC:
                raise PackError("%s is not a Godot pack" % path)
            if version not in VERSIONS or flags != REL_FILEBASE:
                raise PackError("%s has pack format %d with flags %d, which this script can't split" % (path, version, flags))
            self.version = (version, major, minor, patch)
            f.seek(start)
            directory = f.read()
        self.directory_sha = hashlib.sha256(directory).hexdigest()
        self.entries = []
        try:
            count, = struct.unpack_from("<I", directory)
            at = 4
            for _ in range(count):
                length, = struct.unpack_from("<I", directory, at)
                name = directory[at + 4:at + 4 + length].rstrip(b"\0").decode("utf-8")
                offset, size, md5, file_flags = struct.unpack_from("<QQ16sI", directory, at + 4 + length)
                at += 4 + length + 36
                if file_flags:
                    raise PackError("%s: %s is encrypted or a patch" % (path, name))
                if base + offset + size > start:
                    raise PackError("%s: %s runs past the end" % (path, name))
                self.entries.append(Entry(name, base + offset, size, md5))
        except (struct.error, UnicodeDecodeError) as e:
            raise PackError("%s has a damaged directory (%s)" % (path, e)) from e
        if at != len(directory):
            raise PackError("%s has %d stray bytes after its directory" % (path, len(directory) - at))

    def read(self, f, entry):
        f.seek(entry.offset)
        data = f.read(entry.size)
        if len(data) != entry.size or hashlib.md5(data).digest() != entry.md5:
            raise PackError("%s: %s is damaged" % (self.path, entry.path))
        return data


def write_pack(path, version, files):
    """files: (path in the pack, function that returns its bytes). Sorted by
    path, so the same files always make the same bytes."""
    names = sorted(files, key=lambda item: item[0].encode("utf-8"))
    base = -(-HEADER.size // ALIGN) * ALIGN
    directory = [struct.pack("<I", len(names))]
    with open(path, "wb") as f:
        f.write(b"\0" * base)
        for name, load in names:
            data = load()
            raw = name.encode("utf-8")
            raw += b"\0" * (-len(raw) % 4)
            directory.append(struct.pack("<I", len(raw)) + raw)
            directory.append(struct.pack("<QQ16sI", f.tell() - base, len(data), hashlib.md5(data).digest(), 0))
            f.write(data)
            f.write(b"\0" * (-f.tell() % ALIGN))
        start = f.tell()
        for part in directory:
            f.write(part)
        f.seek(0)
        f.write(HEADER.pack(MAGIC, *version, REL_FILEBASE, base, start))


def group_of(source):
    """The pack for a project file ("models"), or "" for the .pck."""
    if source.startswith(FOLDERS):
        for name, endings in KINDS.items():
            if source.lower().endswith(endings):
                return name
    return ""


def sources(pack, f):
    """Which project file each file in the pack was made from. Imported files
    sit in .godot/imported; the .import file beside the source names them."""
    made_from = {}
    for e in pack.entries:
        if e.path.endswith(".import"):
            for match in IMPORTED.finditer(pack.read(f, e)):
                made_from[match.group(1).decode("utf-8")] = e.path[:-len(".import")]
    return {e.path: made_from.get(e.path, e.path[:-len(".import")] if e.path.endswith(".import") else e.path)
            for e in pack.entries}


def main_pack(exe):
    return os.path.splitext(exe)[0] + ".pck"


def list_text(packs):
    """res://packs.cfg, in Godot's ConfigFile format. `directory` is the
    SHA-256 of the pack's directory, which holds every file's checksum."""
    out = []
    for name in sorted(packs):
        p = packs[name]
        out.append('[%s]\n\nsize=%d\ndirectory="%s"\n' % (name, p.size, p.directory_sha))
    return "\n".join(out).encode("ascii")


def read_list(data):
    found, name = {}, ""
    for line in data.decode("utf-8").splitlines():
        if line.startswith("["):
            name = line.strip("[]")
            found[name] = {}
        elif "=" in line:
            key, value = line.split("=", 1)
            found[name][key] = value.strip('"')
    return found


def split(exe):
    """Moves art and sound out of the build's .pck into packs/. Files are
    written beside the old ones and swapped in at the end."""
    path = main_pack(exe)
    pack = Pack(path)
    if any(e.path == LIST for e in pack.entries):
        raise PackError("%s is already split" % path)
    folder = os.path.join(os.path.dirname(path), FOLDER)
    os.makedirs(folder, exist_ok=True)
    for old in os.listdir(folder):
        if old.endswith((".pck", ".tmp")):
            os.remove(os.path.join(folder, old))  # from an earlier export
    with open(path, "rb") as f:
        made_from = sources(pack, f)
        groups = {}
        for e in pack.entries:
            groups.setdefault(group_of(made_from[e.path]), []).append((e.path, lambda e=e: pack.read(f, e)))
        keep = groups.pop("", [])
        packs = {}
        for name, files in sorted(groups.items()):
            target = os.path.join(folder, name + ".pck")
            write_pack(target, pack.version, files)
            packs[name] = Pack(target)
        text = list_text(packs)
        write_pack(path + ".tmp", pack.version, keep + [(LIST, lambda: text)])
    os.replace(path + ".tmp", path)


def project_files(root):
    """Files in art/ and audio/ that a build must hold: everything Godot
    imports there, and the plain .res and .ogv files."""
    found = []
    for top in FOLDERS:
        for dirpath, dirnames, filenames in os.walk(os.path.join(root, top)):
            if ".gdignore" in filenames:
                dirnames[:] = []
                continue
            for name in filenames:
                full = os.path.join(dirpath, name)
                rel = os.path.relpath(full, root).replace(os.sep, "/")
                if name.endswith(".import"):
                    with open(full, "rb") as f:
                        if b'importer="keep"' in f.read():
                            continue  # not exported
                    found.append(rel)
                elif name.lower().endswith((".res", ".ogv")):
                    found.append(rel)
    return found


def check(exe, project=None):
    """Every problem with a split build, as lines of text."""
    path = main_pack(exe)
    pack = Pack(path)
    listed = [e for e in pack.entries if e.path == LIST]
    if not listed:
        return ["%s lists no packs: it was not split" % path]
    with open(path, "rb") as f:
        expected = read_list(pack.read(f, listed[0]))
    problems = []
    folder = os.path.join(os.path.dirname(path), FOLDER)
    on_disk = {n[:-4] for n in os.listdir(folder) if n.endswith(".pck")} if os.path.isdir(folder) else set()
    for name in sorted(on_disk - set(expected)):
        problems.append("packs/%s.pck belongs to another build" % name)
    packs = {"": pack}
    for name, want in sorted(expected.items()):
        if name not in on_disk:
            problems.append("packs/%s.pck is missing" % name)
            continue
        try:
            packs[name] = Pack(os.path.join(folder, name + ".pck"))
        except PackError as e:
            problems.append(str(e))
            continue
        if str(packs[name].size) != want.get("size") or packs[name].directory_sha != want.get("directory"):
            problems.append("packs/%s.pck is not the one %s was made with" % (name, os.path.basename(path)))
    where = {}
    referenced = {}
    for name, p in packs.items():
        with open(p.path, "rb") as f:
            for e in p.entries:
                if e.path in where:
                    problems.append("%s is in two packs (%s and %s)" % (e.path, where[e.path] or "main", name or "main"))
                where[e.path] = name
                try:
                    data = p.read(f, e)
                except PackError as err:
                    problems.append(str(err))
                    continue
                if e.path.endswith(".import"):
                    for match in IMPORTED.finditer(data):
                        referenced[match.group(1).decode("utf-8")] = e.path
    for made, source in sorted(referenced.items()):
        if made not in where:
            problems.append("%s is in no pack, but %s needs it" % (made, source))
        elif where[made] != where[source]:
            problems.append("%s and %s are in different packs" % (made, source))
    for made in sorted(where):
        if made.startswith(".godot/imported/") and made not in referenced:
            problems.append("%s is in a pack, but nothing uses it" % made)
    if project:
        for rel in sorted(project_files(project)):
            if rel not in where:
                problems.append("%s is in no pack" % rel)
    return problems


def report(exe):
    path = main_pack(exe)
    files = [exe, path]
    folder = os.path.join(os.path.dirname(path), FOLDER)
    if os.path.isdir(folder):
        files += [os.path.join(folder, n) for n in sorted(os.listdir(folder))]
    for p in files:
        if os.path.isfile(p):
            print("  %-24s %7.1f MB" % (os.path.basename(p), os.path.getsize(p) / 1048576.0))


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    p.add_argument("command", choices=("split", "check"))
    p.add_argument("--exe", required=True, help="the exported exe; its .pck is beside it")
    p.add_argument("--project", help="check: the project folder the build was made from")
    args = p.parse_args(argv)
    try:
        if args.command == "split":
            split(args.exe)
            report(args.exe)
            return 0
        problems = check(args.exe, args.project)
    except (PackError, OSError) as e:
        problems = [str(e)]
    for line in problems[:50]:
        print("ERROR: " + line)
    if len(problems) > 50:
        print("ERROR: and %d more" % (len(problems) - 50))
    if not problems:
        print("The build's packs hold every file exactly once.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
