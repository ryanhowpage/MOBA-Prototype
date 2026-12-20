"""Reactor page icons (data/reactor_page.tres): one per tree node, Module and Strain.

    python3 tools/ability_icons/reactor.py <repo_root> <svg_out_dir> [id ...]
    node tools/ability_icons/render.js <svg_out_dir> art/reactor

Lit Hull style, drawn with the v2 ability icon kit (gen_v2.py: S/L/F/DOT/RING,
and the item motif kit: ink/spec/rim/glow/zap/lamp/sym/...). The frame says
what kind of option it is, so a page reads at a glance:
  - tree node: rounded tile with a solid rim in its tree's color
    (Weapons amber, Hull blue, Systems violet) and a small tree pip at the top,
  - Module (the keystone): R-style bright rim with white corner brackets, in
    its class group's color (the same colors as that class's relic),
  - Strain (a drawback): chamfered octagon with red hazard dashes.
The glyph's own paint (url(#P)) and glow follow the same accent.
"""
import os
import re
import sys

_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "gen_v2.py")).read()
exec(_src.split('if __name__ == "__main__":')[0])

TREE_COLOR = {"weapons": "#FFA552", "hull": "#5CC8FF", "systems": "#B58CFF"}
# Same hues as each class's Relay gate relic (data/relics/), pushed to neon.
GROUP_COLOR = {
    "Assassin": neon(0.6, 0.6, 1), "Fighter": neon(1, 0.5, 0.35), "Mage": neon(0.85, 0.5, 1),
    "Marksman": neon(1, 0.8, 0.35), "Tank": "#C9D6EA", "Engage": neon(0.55, 0.45, 1),
    "Warden": neon(0.4, 0.8, 1), "Enchanter": neon(0.5, 1, 0.75),
}
STRAIN_COLOR = "#FF5A48"
# The tree pip on a node's frame: a small mark that names its tree by shape too.
PIP = {"weapons": "M58,4 L70,4 L64,13 Z", "hull": "M57,4 L71,4 L71,10 L64,13 L57,10 Z",
       "systems": "M64,3 L70,8 L64,13 L58,8 Z"}


def reactor_frame(kind, tree, a):
    if kind == "strain":
        out = [f'<path d="{OCT}" fill="{VOID}" stroke="{LINE}" stroke-width="2"/>',
               f'<circle cx="64" cy="64" r="62" fill="url(#tint)"/>',
               '<ellipse cx="30" cy="26" rx="44" ry="26" fill="url(#neb)" opacity="0.5"/>',
               f'<path d="{OCT_IN}" fill="none" stroke="{a}" stroke-width="3" stroke-dasharray="7 6" opacity="0.85"/>']
        return "\n".join(out)
    out = [f'<rect x="4" y="4" width="120" height="120" rx="18" fill="{VOID}" stroke="{LINE}" stroke-width="2"/>',
           f'<circle cx="64" cy="64" r="62" fill="url(#tint)"/>',
           '<ellipse cx="30" cy="26" rx="44" ry="26" fill="url(#neb)" opacity="0.7"/>',
           '<g fill="#E8ECF4" opacity="0.7"><circle cx="22" cy="96" r="0.9"/><circle cx="104" cy="20" r="1.1"/><circle cx="18" cy="24" r="0.8"/><circle cx="60" cy="112" r="0.7"/></g>']
    if kind == "module":
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="2.5" opacity="0.9" filter="url(#g1)"/>')
        for x, y, r in ((8, 8, 0), (120, 8, 90), (120, 120, 180), (8, 120, 270)):
            out.append(f'<path d="M0,16 L0,0 L16,0" transform="translate({x},{y}) rotate({r})" fill="none" stroke="{WHITE}" stroke-width="3" opacity="0.95"/>')
    else:
        out.append(f'<rect x="8" y="8" width="112" height="112" rx="14" fill="none" stroke="{a}" stroke-width="1.8" opacity="0.65"/>')
        out.append(f'<path d="{PIP.get(tree, PIP["systems"])}" fill="{a}" stroke="{INK}" stroke-width="1.2" filter="url(#g1)"/>')
    return "\n".join(out)


def reactor_svg(kind, tree, a, glyph):
    body = glyph.replace("FILL", "url(#P)").replace("ACC", a).replace("WHT", "#FFFFFF").replace("VOID", VOID).replace("HULL", HULL)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
<filter id="g1" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feGaussianBlur stdDeviation="2.0" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<radialGradient id="neb"><stop offset="0" stop-color="#7A5CC2" stop-opacity="0.45"/><stop offset="1" stop-color="#7A5CC2" stop-opacity="0"/></radialGradient>
<radialGradient id="tint"><stop offset="0" stop-color="{a}" stop-opacity="0.30"/><stop offset="0.7" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
{defs(a)}
</defs>
{reactor_frame(kind, tree, a)}
<g stroke-linejoin="round" stroke-linecap="round" filter="url(#sh)">
{body}
</g>
</svg>'''


def read_options(root):
    """id -> (kind, tree, group) from data/reactor_page.tres."""
    txt = open(os.path.join(root, "data", "reactor_page.tres")).read()
    out = {}
    for block in txt.split("[sub_resource")[1:]:
        def g(k):
            m = re.search(r'^' + k + r' = "?([^"\n]*)"?', block, re.M)
            return m.group(1) if m else ""
        if g("id"):
            out[g("id")] = (g("kind") or "node", g("tree") or "weapons", g("group"))
    return out


exec(open(os.path.join(_here, "reactor_glyphs.py")).read())


if __name__ == "__main__":
    root, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    opts = read_options(root)
    names = sys.argv[3:] or list(opts)
    for n in names:
        kind, tree, group = opts[n]
        a = STRAIN_COLOR if kind == "strain" else GROUP_COLOR.get(group, "#FFFFFF") if kind == "module" else TREE_COLOR[tree]
        open(os.path.join(out, n + ".svg"), "w").write(reactor_svg(kind, tree, a, RG[n]))
    missing = [n for n in opts if n not in RG]
    print(f"wrote {len(names)} svgs; {len(missing)} without a glyph: {' '.join(missing)}")
