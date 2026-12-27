#!/usr/bin/env python3
"""Makes the generated files the Manager Night pages use, from the game's own.

    python3 tools/events/export_managers_page.py

Run it after a Voyager is added, renamed or gets a new portrait or class. It
needs Pillow and Node. It writes into deploy/events/static/managers/:

  voyagers.json      [{"id", "name", "class"}] for every Voyager in data/
  portraits/<id>.webp  a small copy of art/portraits/<id>.png
  fonts/*.woff2      art/fonts cut down to Latin letters, so a phone loads
                     about 180 KB instead of 1 MB

deploy/events/test_managers_page.py fails when voyagers.json is out of date.
"""

from __future__ import annotations

import json
import re
import struct
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "deploy/events/static/managers"
PORTRAIT_SIZE = 104  # twice the 52 px it is shown at, for sharp screens
FONTS = {"Inter-Variable.ttf": "inter.woff2", "ChakraPetch-Bold.ttf": "chakra-petch-bold.woff2"}
# Latin letters with accents, punctuation, and the signs Inter swaps in by
# itself (a real "×" in "3x4"). Anything else falls back to the system font.
LETTERS = [*range(0x20, 0x7F), *range(0xA0, 0x180), 0x2D9, 0x2DA, 0x2DC, 0x2C6, 0x2C7,
           *range(0x2010, 0x2027), 0x2030, 0x2039, 0x203A, 0x20AC, 0x2122, *range(0x2190, 0x2194), 0x2212]


def voyagers(root: Path = ROOT) -> list[dict]:
    """Every Voyager in data/, sorted by name."""
    found = []
    for path in (root / "data").glob("*.tres"):
        text = path.read_text(encoding="utf-8")
        if 'script_class="ChampionData"' not in text[:200]:
            continue
        own = text.split("\n[resource]\n", 1)[1]
        fields = dict(re.findall(r'^(display_name|champion_class) = "(.*)"$', own, re.M))
        found.append({"id": path.stem, "name": fields["display_name"], "class": fields["champion_class"]})
    return sorted(found, key=lambda v: v["name"].lower())


def write_portraits(roster: list[dict]) -> None:
    from PIL import Image

    folder = OUT / "portraits"
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("*.webp"):
        old.unlink()
    for v in roster:
        with Image.open(ROOT / "art/portraits" / (v["id"] + ".png")) as image:
            small = image.convert("RGB").resize((PORTRAIT_SIZE, PORTRAIT_SIZE), Image.LANCZOS)
            small.save(folder / (v["id"] + ".webp"), quality=80, method=6)


# ------------------------------------------------------------------ fonts

def read_tables(font: bytes) -> dict[str, bytes]:
    count = struct.unpack(">H", font[4:6])[0]
    tables = {}
    for i in range(count):
        tag, _, offset, length = struct.unpack(">4sIII", font[12 + 16 * i:28 + 16 * i])
        tables[tag.decode()] = font[offset:offset + length]
    return tables


def read_cmap(cmap: bytes) -> dict[int, int]:
    """Letter code to glyph number, from the font's widest Unicode table."""
    letters = {}
    for i in range(struct.unpack(">H", cmap[2:4])[0]):
        start = struct.unpack(">I", cmap[8 + 8 * i:12 + 8 * i])[0]
        sub = cmap[start:]
        kind = struct.unpack(">H", sub[:2])[0]
        if kind == 12:
            for g in range(struct.unpack(">I", sub[12:16])[0]):
                first, last, glyph = struct.unpack(">III", sub[16 + 12 * g:28 + 12 * g])
                letters.update({code: glyph + code - first for code in range(first, last + 1)})
        elif kind == 4:
            half = struct.unpack(">H", sub[6:8])[0] // 2
            ends = struct.unpack(f">{half}H", sub[14:14 + 2 * half])
            at = 16 + 2 * half
            starts = struct.unpack(f">{half}H", sub[at:at + 2 * half])
            deltas = struct.unpack(f">{half}H", sub[at + 2 * half:at + 4 * half])
            ranges = at + 4 * half
            for s in range(half):
                skip = struct.unpack(">H", sub[ranges + 2 * s:ranges + 2 * s + 2])[0]
                for code in range(starts[s], min(ends[s], 0xFFFE) + 1):
                    glyph = code
                    if skip:
                        pos = ranges + 2 * s + skip + 2 * (code - starts[s])
                        glyph = struct.unpack(">H", sub[pos:pos + 2])[0]
                        if not glyph:
                            continue
                    letters.setdefault(code, (glyph + deltas[s]) & 0xFFFF)
    return letters


def glyph_names(post: bytes) -> list[str]:
    """Glyph names; the 258 standard ones are left as "" (none has a variant)."""
    count = struct.unpack(">H", post[32:34])[0]
    numbers = struct.unpack(f">{count}H", post[34:34 + 2 * count])
    names, at = [], 34 + 2 * count
    while at < len(post):
        names.append(post[at + 1:at + 1 + post[at]].decode("ascii"))
        at += 1 + post[at]
    return [names[n - 258] if n >= 258 else f"standard{n}" for n in numbers]


def subset(font: bytes) -> bytes:
    """The font with only LETTERS (and their variants, such as even-width
    digits) as a WOFF2 file. Glyph numbers stay the same, so kerning and
    substitution tables work unchanged; dropped glyphs become empty."""
    tables = read_tables(font)
    letters = {code: g for code, g in read_cmap(tables["cmap"]).items() if code in set(LETTERS) and g}
    count = struct.unpack(">H", tables["maxp"][4:6])[0]
    long_loca = struct.unpack(">h", tables["head"][50:52])[0]
    loca = struct.unpack(f">{count + 1}I", tables["loca"]) if long_loca else [
        2 * n for n in struct.unpack(f">{count + 1}H", tables["loca"])]

    keep = {0, *letters.values()}
    names = glyph_names(tables["post"])
    standard = STANDARD_NAMES
    names = [standard.get(n[8:], n) if n.startswith("standard") else n for n in names]
    bases = {names[g] for g in keep if g}
    # A variant whose plain form has no known name (a sign) is kept, to be safe.
    dropped = set(names) - bases
    keep |= {g for g, name in enumerate(names) if "." in name[1:] and name.split(".")[0] not in dropped}
    waiting = list(keep)
    while waiting:  # accented letters are built from other glyphs
        g = waiting.pop()
        data = tables["glyf"][loca[g]:loca[g + 1]]
        if not data or struct.unpack(">h", data[:2])[0] >= 0:
            continue
        at, more = 10, True
        while more:
            flags, part = struct.unpack(">HH", data[at:at + 4])
            if part not in keep:
                keep.add(part)
                waiting.append(part)
            at += 4 + (4 if flags & 1 else 2) + (2 if flags & 8 else 4 if flags & 0x40 else 8 if flags & 0x80 else 0)
            more = bool(flags & 0x20)

    glyf, offsets = b"", [0]
    for g in range(count):
        if g in keep:
            glyf += tables["glyf"][loca[g]:loca[g + 1]]
            glyf += b"\0" * (-len(glyf) % 4)
        offsets.append(len(glyf))
    tables["glyf"] = glyf
    tables["loca"] = struct.pack(f">{count + 1}I", *offsets)
    tables["head"] = tables["head"][:50] + struct.pack(">h", 1) + tables["head"][52:]

    if "gvar" in tables:
        gvar = tables["gvar"]
        flags, start = struct.unpack(">HI", gvar[14:20])
        size = 4 if flags & 1 else 2
        old = struct.unpack(f">{count + 1}{'I' if flags & 1 else 'H'}", gvar[20:20 + size * (count + 1)])
        old = old if flags & 1 else [2 * n for n in old]
        axes, shared_count, shared_at = struct.unpack(">HHI", gvar[4:12])
        shared = gvar[shared_at:shared_at + 2 * axes * shared_count]
        data, places = b"", [0]
        for g in range(count):
            if g in keep:
                data += gvar[start + old[g]:start + old[g + 1]]
                data += b"\0" * (-len(data) % 4)
            places.append(len(data))
        head = 20 + 4 * (count + 1)
        tables["gvar"] = (gvar[:8] + struct.pack(">IHHI", head, count, 1, head + len(shared))
                          + struct.pack(f">{count + 1}I", *places) + shared + data)

    groups = b"".join(struct.pack(">III", code, code, g) for code, g in sorted(letters.items()))
    tables["cmap"] = (struct.pack(">HHHHI", 0, 1, 3, 10, 12)
                      + struct.pack(">HHIII", 12, 0, 16 + len(groups), 0, len(letters)) + groups)
    tables["post"] = struct.pack(">I", 0x30000) + tables["post"][4:32]
    tables.pop("DSIG", None)
    return woff2(tables)


def checksum(data: bytes) -> int:
    data += b"\0" * (-len(data) % 4)
    return sum(struct.unpack(f">{len(data) // 4}I", data)) & 0xFFFFFFFF


def base128(value: int) -> bytes:
    out = [value & 0x7F]
    while value := value >> 7:
        out.insert(0, value & 0x7F | 0x80)
    return bytes(out)


def woff2(tables: dict[str, bytes]) -> bytes:
    """Packs the tables as WOFF2, without its optional glyph transform."""
    tables["head"] = tables["head"][:8] + b"\0" * 4 + tables["head"][12:]
    count = len(tables)
    power = 1 << (count.bit_length() - 1)
    directory = struct.pack(">IHHHH", 0x10000, count, power * 16, count.bit_length() - 1, count * 16 - power * 16)
    at, sums = 12 + 16 * count, 0
    for tag in sorted(tables):
        own = checksum(tables[tag])
        sums += own
        directory += struct.pack(">4sIII", tag.encode(), own, at, len(tables[tag]))
        at += len(tables[tag]) + -len(tables[tag]) % 4
    total = (0xB1B0AFBA - checksum(directory) - sums) & 0xFFFFFFFF
    tables["head"] = tables["head"][:8] + struct.pack(">I", total) + tables["head"][12:]
    # 63 means the tag is spelled out; glyf and loca say "not transformed" (3).
    entries = b"".join(bytes([63 | (0xC0 if tag in ("glyf", "loca") else 0)]) + tag.encode() + base128(len(tables[tag]))
                       for tag in sorted(tables))
    packed = brotli(b"".join(tables[tag] for tag in sorted(tables)))
    size = 48 + len(entries) + len(packed)
    end = b"\0" * (-size % 4)
    return (struct.pack(">IIIHHIIHHIIIII", 0x774F4632, 0x10000, size + len(end), count, 0, at, len(packed),
                        1, 0, 0, 0, 0, 0, 0) + entries + packed + end)


def brotli(data: bytes) -> bytes:
    """Python has no brotli of its own, Node does."""
    script = "process.stdout.write(require('zlib').brotliCompressSync(require('fs').readFileSync(0)))"
    return subprocess.run(["node", "-e", script], input=data, capture_output=True, check=True).stdout


# The standard glyph names that have variants worth keeping: digits, signs
# and letters, by their number in the "post" table's fixed list.
_SIGNS = ("space exclam quotedbl numbersign dollar percent ampersand quotesingle parenleft parenright asterisk plus "
          "comma hyphen period slash zero one two three four five six seven eight nine colon semicolon less equal "
          "greater question at").split()
STANDARD_NAMES = {
    **{str(3 + i): name for i, name in enumerate(_SIGNS)},
    **{str(36 + i): chr(65 + i) for i in range(26)},
    **{str(68 + i): chr(97 + i) for i in range(26)},
}


def main() -> None:
    roster = voyagers()
    OUT.mkdir(parents=True, exist_ok=True)
    rows = ",\n".join("  " + json.dumps(v, ensure_ascii=False) for v in roster)
    (OUT / "voyagers.json").write_text(f"[\n{rows}\n]\n", encoding="utf-8", newline="\n")
    write_portraits(roster)
    (OUT / "fonts").mkdir(exist_ok=True)
    for source, name in FONTS.items():
        (OUT / "fonts" / name).write_bytes(subset((ROOT / "art/fonts" / source).read_bytes()))
    size = sum(f.stat().st_size for f in OUT.rglob("*") if f.suffix in (".webp", ".woff2", ".json"))
    print(f"{len(roster)} Voyagers, {size / 1024:.0f} KB of generated files in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
