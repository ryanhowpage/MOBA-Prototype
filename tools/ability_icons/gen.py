"""Generate the OLD (neon line-art) ability icons as SVG. Superseded by gen_v2.py (Lit Hull style), which reuses this file's frames, badges and data reader.

Same look as tools/item_icons: a void tile, nebula haze, a dark body with a
glowing accent edge and white line detail. What changes per icon:
  - accent color: the champion's color_tint pushed to a neon (a spell's own color),
  - frame: passive = chamfered octagon with a dotted rim, Q/W/E = solid rim,
    R = bright rim with white corner brackets, spell = double rim,
  - damage badge (bottom right): a kinetic impact star (warm) or an energy bolt
    (violet); utility abilities have none.

usage: python3 gen.py <repo_root> <svg_out_dir> [name ...]
"""
import sys, os, re, colorsys

VOID, HULL, LINE, WHITE = "#0B0F1A", "#141D30", "#2A3550", "#F2F6FF"
KINETIC, ENERGY = "#FFB070", "#B48CFF"


def neon(r, g, b):
    """Push a champion tint to a bright, saturated accent that glows on the void."""
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    s = min(1.0, max(0.45, s * 1.35))
    v = 1.0
    r, g, b = colorsys.hsv_to_rgb(h, s, v)
    return "#%02X%02X%02X" % (round(r * 255), round(g * 255), round(b * 255))


def fill_of(a):
    """Body color: the accent mixed 38% into the void, so shapes read as solid."""
    r, g, b = (int(a[i:i + 2], 16) for i in (1, 3, 5))
    v = (0x0B, 0x0F, 0x1A)
    mix = [round(v[j] + (c - v[j]) * 0.38) for j, c in enumerate((r, g, b))]
    return "#%02X%02X%02X" % tuple(mix)


OCT = "M30,6 L98,6 L122,30 L122,98 L98,122 L30,122 L6,98 L6,30 Z"
OCT_IN = "M32,11 L96,11 L117,32 L117,96 L96,117 L32,117 L11,96 L11,32 Z"


def frame(slot, a):
    if slot == "P":
        out = [f'<path d="{OCT}" fill="{VOID}" stroke="{LINE}" stroke-width="2"/>']
    else:
        out = [f'<rect x="4" y="4" width="120" height="120" rx="18" fill="{VOID}" stroke="{LINE}" stroke-width="2"/>']
    out += [f'<circle cx="64" cy="64" r="62" fill="url(#tint)"/>',
            '<ellipse cx="30" cy="26" rx="44" ry="26" fill="url(#neb)" opacity="0.7"/>',
            '<g fill="#E8ECF4" opacity="0.7"><circle cx="22" cy="96" r="0.9"/><circle cx="104" cy="20" r="1.1"/><circle cx="92" cy="40" r="0.7"/><circle cx="18" cy="24" r="0.8"/><circle cx="60" cy="112" r="0.7"/></g>']
    if slot == "P":
        out.append(f'<path d="{OCT_IN}" fill="none" stroke="{a}" stroke-width="2" stroke-dasharray="2 5" opacity="0.8"/>')
    elif slot == "R":
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="2.5" opacity="0.9" filter="url(#g1)"/>')
        for x, y, r in ((8, 8, 0), (120, 8, 90), (120, 120, 180), (8, 120, 270)):
            out.append(f'<path d="M0,16 L0,0 L16,0" transform="translate({x},{y}) rotate({r})" fill="none" stroke="{WHITE}" stroke-width="3" opacity="0.95"/>')
    elif slot == "S":
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="1.5" opacity="0.6"/>')
        out.append(f'<rect x="13" y="13" width="102" height="102" rx="10" fill="none" stroke="{a}" stroke-width="1" opacity="0.35"/>')
    else:
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="1.8" opacity="0.6"/>')
    return "\n".join(out)


def badge(dtype):
    """Damage type mark in the bottom-right corner: shape first, color second."""
    if dtype == "kinetic":
        return (f'<g transform="translate(104,104)"><circle r="13" fill="{VOID}" stroke="{KINETIC}" stroke-width="2"/>'
                f'<path d="M0,-9 L2.6,-2.6 L9,0 L2.6,2.6 L0,9 L-2.6,2.6 L-9,0 L-2.6,-2.6 Z" fill="{KINETIC}" filter="url(#g1)"/></g>')
    if dtype == "energy":
        return (f'<g transform="translate(104,104)"><circle r="13" fill="{VOID}" stroke="{ENERGY}" stroke-width="2"/>'
                f'<path d="M2,-9 L-5,1 L0,1 L-2,9 L5,-1 L0,-1 Z" fill="{ENERGY}" filter="url(#g1)"/></g>')
    return ""


def svg(slot, a, glyph, dtype=""):
    body = glyph.replace("FILL", fill_of(a)).replace("ACC", a).replace("WHT", WHITE).replace("VOID", VOID).replace("HULL", HULL)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
<filter id="g1" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feGaussianBlur stdDeviation="2.4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<radialGradient id="neb"><stop offset="0" stop-color="#7A5CC2" stop-opacity="0.45"/><stop offset="1" stop-color="#7A5CC2" stop-opacity="0"/></radialGradient>
<radialGradient id="tint"><stop offset="0" stop-color="{a}" stop-opacity="0.30"/><stop offset="0.7" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
<radialGradient id="core"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="{a}" stop-opacity="0.9"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
</defs>
{frame(slot, a)}
<g stroke-linejoin="round" stroke-linecap="round">
{body}
</g>
{badge(dtype)}
</svg>'''


# Shape helpers: S = dark body with glowing accent edge, L = bright line detail.
def S(el, w=4):
    return f'<g fill="FILL" stroke="ACC" stroke-width="{w}" filter="url(#g1)">{el}</g>'
def L(el, w=2.5, col="WHT"):
    return f'<g fill="none" stroke="{col}" stroke-width="{w}" filter="url(#g1)">{el}</g>'
def F(el, col="WHT"):  # solid glowing fill, no stroke
    return f'<g fill="{col}" filter="url(#g1)">{el}</g>'
def DOT(cx, cy, r, col="WHT"):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{col}" filter="url(#g1)"/>'
def HALO(cx, cy, r):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#core)" opacity="0.55"/>'
def RING(cx, cy, r, w=2.5, col="ACC", dash=""):
    d = f' stroke-dasharray="{dash}"' if dash else ""
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{col}" stroke-width="{w}"{d} filter="url(#g1)"/>'
def G(el, t):  # transform group
    return f'<g transform="{t}">{el}</g>'


exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "glyphs.py")).read())


def read_data(root):
    """{name: (slot, accent, damage_type)} for every champion ability and spell in the repo."""
    info = {}
    for f in sorted(os.listdir(f"{root}/data")):
        if not f.endswith(".tres"):
            continue
        s = open(f"{root}/data/{f}").read()
        if 'script_class="ChampionData"' not in s:
            continue
        cid = f[:-5]
        res = s.split("[resource]")[1]
        m = re.search(r"color_tint = Color\(([^)]*)\)", res)
        a = neon(*[float(x) for x in m.group(1).split(",")[:3]]) if m else "#DCE3F2"
        for sub in s.split("[sub_resource")[1:]:
            k = re.search(r'^key = "([A-Z]{1,2})"', sub, re.M)
            if not k and not re.search(r'^trigger = ', sub, re.M):
                continue
            slot = k.group(1) if k else "P"
            dt = re.search(r'^damage_type = "(.*)"', sub, re.M)
            dmg = re.search(r'^damage = ', sub, re.M) or re.search(r'^amount = ', sub, re.M)
            kind = re.search(r'^(kind|effect) = "(.*)"', sub, re.M)
            dtype = dt.group(1) if dt else ""
            # Shields and heals carry a damage number but deal none.
            if kind and kind.group(2) in ("shield", "ally_shield", "ally_heal", "pet_heel", "heal_self", "shield_self", "shield_allies", "heal_allies"):
                dtype = ""
            if kind and kind.group(2) == "empower":
                dtype = "kinetic"
            if dtype == "" and kind and kind.group(2) == "bonus_damage":
                dtype = "kinetic"
            info[f"{cid}_{slot.lower() if slot != 'P' else 'passive'}"] = ("P" if slot == "P" else slot, a, dtype)
    for f in sorted(os.listdir(f"{root}/data/spells")):
        if not f.endswith(".tres"):
            continue
        s = open(f"{root}/data/spells/{f}").read()
        sid = re.search(r'^id = "(.*)"', s, re.M).group(1)
        m = re.search(r"^color = Color\(([^)]*)\)", s, re.M)
        a = neon(*[float(x) for x in m.group(1).split(",")[:3]])
        info[f"spell_{sid}"] = ("S", a, "")
    return info


if __name__ == "__main__":
    root, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    info = read_data(root)
    # Icons that aren't a data slot (brood spells such as The Drone Druid's
    # q1..e3) take their slot, accent and badge from EXTRA_INFO in glyphs.py.
    for n, v in EXTRA_INFO.items():
        info.setdefault(n, v)
    # A Voyager whose icon accent is fixed in glyphs.py (ACCENT_OVERRIDE) keeps
    # it even once its data color_tint would push it elsewhere.
    for n, (slot, a, dtype) in list(info.items()):
        if n.rsplit("_", 1)[0] in ACCENT_OVERRIDE:
            info[n] = (slot, ACCENT_OVERRIDE[n.rsplit("_", 1)[0]], dtype)
    names = sys.argv[3:] or [n for n in info if n in GLYPHS]
    missing = [n for n in info if n not in GLYPHS]
    for n in names:
        slot, a, dtype = info[n]
        open(os.path.join(out, n + ".svg"), "w").write(svg(slot, a, GLYPHS[n], dtype))
    print(f"wrote {len(names)} svgs; {len(missing)} abilities still without a glyph")
