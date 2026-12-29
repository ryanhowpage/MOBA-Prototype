"""Frames, damage badges and the data reader for the ability icons (exec'd by gen_v2.py).

  - accent color: the champion's color_tint pushed to a neon (a spell's own color),
  - frame: passive = chamfered octagon with a dotted rim, Q/W/E = solid rim,
    R = bright rim with white corner brackets, spell = double rim,
  - damage badge (bottom right): a kinetic impact star (warm) or an energy bolt
    (violet); utility abilities have none.
"""
import os, re, colorsys
from pathlib import Path

VOID, HULL, LINE, WHITE = "#0B0F1A", "#141D30", "#2A3550", "#F2F6FF"
KINETIC, ENERGY = "#FFB070", "#B48CFF"


def neon(r, g, b):
    """Push a champion tint to a bright, saturated accent that glows on the void."""
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    s = min(1.0, max(0.45, s * 1.35))
    v = 1.0
    r, g, b = colorsys.hsv_to_rgb(h, s, v)
    return "#%02X%02X%02X" % (round(r * 255), round(g * 255), round(b * 255))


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


def champion_id(cid, slot, sub):
    """Match AbilityIcons.champion_id while keeping the original key for frames."""
    if slot == "P":
        return f"{cid}_passive"
    suffix = slot.lower()
    brood = re.search(r"^brood_slot = (\d+)", sub, re.M)
    if brood and int(brood[1]) > 0:
        suffix += str(int(brood[1]))
    kind = re.search(r'^kind = "([^"]+)"', sub, re.M)
    if kind and kind[1] in ("wick", "seep", "crystallize", "chomp", "thrash", "deep_dive", "last_bite"):
        suffix = "c" + suffix
    return f"{cid}_{suffix}"


def read_data(root):
    """{name: (slot, accent, damage_type)} for every champion ability and spell in the repo."""
    info = {}
    for f in sorted(os.listdir(f"{root}/data")):
        if not f.endswith(".tres"):
            continue
        s = Path(root, "data", f).read_text(encoding="utf8")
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
            info[champion_id(cid, slot, sub)] = (slot, a, dtype)
    for f in sorted(os.listdir(f"{root}/data/spells")):
        if not f.endswith(".tres"):
            continue
        s = Path(root, "data", "spells", f).read_text(encoding="utf8")
        sid = re.search(r'^id = "(.*)"', s, re.M).group(1)
        m = re.search(r"^color = Color\(([^)]*)\)", s, re.M)
        a = neon(*[float(x) for x in m.group(1).split(",")[:3]])
        info[f"spell_{sid}"] = ("S", a, "")
    return info
