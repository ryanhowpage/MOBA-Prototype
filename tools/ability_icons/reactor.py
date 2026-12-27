"""Reactor page icons (data/reactor_page.tres): one per tree node, Module and Strain.

    python3 tools/ability_icons/reactor.py <repo_root> <svg_out_dir> [id ...]
    node tools/ability_icons/render.js <svg_out_dir> art/reactor

Their own look, apart from the solid Lit Hull item and ability icons: a
hologram schematic. Glyphs are drawn with the v2 ability icon kit (gen_v2.py and
the item motif kit), but holo_defs() swaps every material for translucent light
in the option's color, ink outlines become bright light lines, and the glyph is
scaled into a glass port with scanlines and clipped to it, so nothing crosses
the border. The port's shape says what kind of option it is:
  - tree node: round port with a tick ring in its tree's color
    (Weapons amber, Hull blue, Systems violet) and a tree pip at the top,
  - Module (the keystone): hex port with a double rim and bright corner caps,
    in its class group's color (the same colors as that class's relic),
  - Strain (a drawback): octagon port with red hazard stripes.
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


def holo_defs(a):
    """Hologram materials under the same ids the glyph kit paints with, so every glyph
    drawn for the Lit Hull kit renders as translucent light in the frame's color."""
    lit, mid, deep = mix(a, "#FFFFFF", 0.55), a, mix(a, VOID, 0.55)
    def lg(i, stops, x2="0.8", y2="1"):
        return (f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}">'
                + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{op}"/>' for o, c, op in stops) + '</linearGradient>')
    return "\n".join([
        lg("P", ((0, lit, 0.75), (0.5, mid, 0.42), (1, deep, 0.35))),
        lg("Pd", ((0, mid, 0.35), (1, deep, 0.25))),
        lg("Pe", ((0, "#FFFFFF", 0.9), (1, lit, 0.4)), "1"),
        lg("M", ((0, "#FFFFFF", 0.55), (0.5, lit, 0.3), (1, mid, 0.18)), "1"),
        lg("Md", ((0, lit, 0.28), (1, deep, 0.2)), "1"),
        lg("C", ((0, "#FFFFFF", 0.6), (0.5, lit, 0.4), (1, mid, 0.25)), "0", "1"),
        lg("Gl", ((0, "#FFFFFF", 0.4), (1, mid, 0.15)), "1"),
        lg("W", ((0, "#FFFFFF", 0.7), (1, lit, 0.3)), "0", "1"),
        lg("L", ((0, "#FFFFFF", 0.95), (0.4, lit, 0.9), (1, mid, 0.8)), "0", "1"),
        lg("G", ((0, "#FFFFFF", 0.25), (1, mid, 0.05)), "1"),
        lg("Mh", ((0, "#FFFFFF", 0.5), (1, mid, 0.2)), "1", "0"),
        f'<radialGradient id="E" cx="0.5" cy="0.45" r="0.6"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.4" stop-color="{lit}"/><stop offset="1" stop-color="{a}"/></radialGradient>',
        f'<radialGradient id="Eh"><stop offset="0" stop-color="{a}" stop-opacity="0.55"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>',
        f'<radialGradient id="core"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="{a}" stop-opacity="0.9"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>',
        f'<radialGradient id="glass" cx="0.4" cy="0.35" r="0.75"><stop offset="0" stop-color="{mix(a, VOID, 0.7)}"/><stop offset="1" stop-color="#03050A"/></radialGradient>',
        '<filter id="sh" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feGaussianBlur in="SourceGraphic" stdDeviation="1.6" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>',
        '<filter id="gl" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feGaussianBlur stdDeviation="2.2" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>',
        '<filter id="bv" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feOffset dx="0" dy="0"/></filter>',
        '<pattern id="scan" width="4" height="4" patternUnits="userSpaceOnUse"><rect width="4" height="1.3" fill="#FFFFFF" opacity="0.07"/></pattern>',
    ])


# The window the glyph shows through: a round port (nodes), a hex port (Modules),
# an octagon (Strains). Glyphs are scaled into it and clipped to it.
PORT = {
    "node": '<circle cx="64" cy="64" r="47"/>',
    "module": '<path d="M64,14 L107,39 L107,89 L64,114 L21,89 L21,39 Z"/>',
    "strain": '<path d="M44,18 L84,18 L110,44 L110,84 L84,110 L44,110 L18,84 L18,44 Z"/>',
}
GLYPH_SCALE = {"node": 0.74, "module": 0.72, "strain": 0.72}


def _ticks(a, r0, r1, n, w=2, op=0.8, skip=()):
    import math
    out = []
    for i in range(n):
        if i in skip:
            continue
        t = math.radians(i * 360 / n - 90)
        out.append(f'<path d="M{64 + r0 * math.cos(t):.1f},{64 + r0 * math.sin(t):.1f} L{64 + r1 * math.cos(t):.1f},{64 + r1 * math.sin(t):.1f}"/>')
    return f'<g stroke="{a}" stroke-width="{w}" stroke-linecap="round" opacity="{op}">{"".join(out)}</g>'


def reactor_frame(kind, tree, a):
    """The bezel behind the glyph (the port's glass is drawn by reactor_svg)."""
    lit = mix(a, "#FFFFFF", 0.5)
    if kind == "node":
        # A round reactor port: steel bezel, a tick ring in the tree's color, a tree pip on top.
        return "\n".join([
            f'<circle cx="64" cy="64" r="61" fill="#0A0D16" stroke="#2A3550" stroke-width="2"/>',
            f'<circle cx="64" cy="64" r="56" fill="none" stroke="{a}" stroke-width="3" opacity="0.85" filter="url(#g1)"/>',
            _ticks(a, 50.5, 53.5, 36, 1.6, 0.7),
            f'<path d="{PIP.get(tree, PIP["systems"])}" fill="{lit}" stroke="#05070D" stroke-width="1.2" filter="url(#g1)" transform="translate(0,2)"/>',
        ])
    if kind == "module":
        # A hex core port: a double hex rim with bright corner caps (the keystone).
        hexo = "M64,4 L116,34 L116,94 L64,124 L12,94 L12,34 Z"
        hexi = "M64,10 L111,37 L111,91 L64,118 L17,91 L17,37 Z"
        caps = "".join(f'<circle cx="{x}" cy="{y}" r="3.4" fill="#FFFFFF" filter="url(#g1)"/>' for x, y in ((64, 4), (116, 34), (116, 94), (64, 124), (12, 94), (12, 34)))
        return "\n".join([
            f'<path d="{hexo}" fill="#0A0D16" stroke="{lit}" stroke-width="2.6" stroke-linejoin="round" filter="url(#g1)"/>',
            f'<path d="{hexi}" fill="none" stroke="{a}" stroke-width="2" stroke-linejoin="round" opacity="0.8"/>',
            caps,
        ])
    # Strain: a hazard octagon with red-and-dark warning stripes on the rim.
    octo = "M38,4 L90,4 L124,38 L124,90 L90,124 L38,124 L4,90 L4,38 Z"
    return "\n".join([
        f'<path d="{octo}" fill="#0A0D16" stroke="#2A3550" stroke-width="2"/>',
        f'<path d="M40,10 L88,10 L118,40 L118,88 L88,118 L40,118 L10,88 L10,40 Z" fill="none" stroke="{a}" stroke-width="7" stroke-dasharray="8 7" opacity="0.9"/>',
    ])


# Each glyph's fit in its port: [scale, dx, dy] from fit_reactor.py (measured on the
# rendered glyph, glow included), so every glyph is centered and stays inside the port.
_fit_path = os.path.join(_here, "fit_reactor.json")
FIT = __import__("json").load(open(_fit_path)) if os.path.exists(_fit_path) else {}
# Room inside each port (its inner radius less a margin).
PORT_ROOM = {"node": 44.0, "module": 40.0, "strain": 43.0}


def raw_svg(a, glyph, kind="node"):
    """The glyph alone on a 192 px canvas (64 px margin), for fit_reactor.py."""
    body = glyph.replace("FILL", "url(#P)").replace("ACC", a).replace("WHT", "#FFFFFF").replace("VOID", VOID).replace("HULL", HULL)
    body = body.replace(INK, mix(a, "#FFFFFF", 0.6))
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="192" height="192" viewBox="-32 -32 192 192">
<defs>{holo_defs(a)}</defs>
<g stroke-linejoin="round" stroke-linecap="round" filter="url(#sh)">{body}</g>
</svg>'''


def reactor_svg(kind, tree, a, glyph, gid=""):
    lit = mix(a, "#FFFFFF", 0.6)
    body = glyph.replace("FILL", "url(#P)").replace("ACC", a).replace("WHT", "#FFFFFF").replace("VOID", VOID).replace("HULL", HULL)
    # Ink outlines become bright light lines; the kit's dark fills become deep tinted glass.
    body = body.replace(INK, lit)
    for dark in ("#0A0E18", "#0E1322", "#151A28", "#14161E"):
        body = body.replace(dark, mix(a, VOID, 0.8))
    port = PORT[kind]
    s, dx, dy = FIT.get(gid, [GLYPH_SCALE[kind], 0.0, 0.0])
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
<filter id="g1" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feGaussianBlur stdDeviation="2.0" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<clipPath id="port">{port}</clipPath>
{holo_defs(a)}
</defs>
{reactor_frame(kind, tree, a)}
<g clip-path="url(#port)">
<g fill="url(#glass)">{port}</g>
<circle cx="64" cy="64" r="40" fill="url(#core)" opacity="0.18"/>
<g transform="translate(64,64) scale({s}) translate({-64 + dx},{-64 + dy})" stroke-linejoin="round" stroke-linecap="round" filter="url(#sh)" opacity="0.97">
{body}
</g>
<rect x="0" y="0" width="128" height="128" fill="url(#scan)"/>
<path d="M20,40 Q40,18 70,16" fill="none" stroke="#FFFFFF" stroke-width="3" opacity="0.12" stroke-linecap="round"/>
</g>
<g fill="none" stroke="{a}" stroke-width="1.6" opacity="0.9">{port}</g>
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
# Redrawn glyphs (Dec 21) replace the first set. Same scope as the other glyphs_v3 files.
_v3 = {}
exec(_lit + "\n" + open(os.path.join(_here, "reactor_glyphs_v3.py")).read(), _v3)
RG.update(_v3["V3"])


if __name__ == "__main__":
    root, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    opts = read_options(root)
    raw = "--raw" in sys.argv
    names = [n for n in sys.argv[3:] if n != "--raw"] or list(opts)
    for n in names:
        kind, tree, group = opts[n]
        a = STRAIN_COLOR if kind == "strain" else GROUP_COLOR.get(group, "#FFFFFF") if kind == "module" else TREE_COLOR[tree]
        svg_text = raw_svg(a, RG[n], kind) if raw else reactor_svg(kind, tree, a, RG[n], n)
        open(os.path.join(out, n + ".svg"), "w").write(svg_text)
    missing = [n for n in opts if n not in RG]
    print(f"wrote {len(names)} svgs; {len(missing)} without a glyph: {' '.join(missing)}")
