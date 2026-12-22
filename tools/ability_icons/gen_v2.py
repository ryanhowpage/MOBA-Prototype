"""Ability icons v2: Lit Hull style, to match the v2 item icons (tools/item_icons/gen_v2.py).

    python3 tools/ability_icons/gen_v2.py <repo_root> <svg_out_dir> [name ...]

Same 128 px canvas, slot frames (passive octagon, Q/W/E rim, R brackets, spell
double rim) and damage badge as gen.py: the HUD draws cooldown and rank state
around them, so those stay. What changes is the glyph:
  - bodies are matte paint in the Voyager's spell hue (or steel) lit from the
    top left, with a dark ink outline, a bevel and a drop shadow,
  - white line detail becomes inked steel, not glowing neon,
  - only the energy parts glow: accent lines, sparks, lamps and cores.
Glyphs are composed in glyphs_v2.py (per ability, drawn for this style) and
fall back to glyphs.py drawn through the v2 helpers below.
"""
import os, re, sys

_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "gen.py")).read()
# gen.py minus its glyph exec and its main block: frame(), badge(), neon(), read_data().
exec(_src.split("exec(open(")[0])
_rd = _src.split("def read_data")[1].split('if __name__')[0]
exec("def read_data" + _rd)
dmg_badge = badge  # the item kit has its own badge(); keep the damage one

INK = "#05070D"
STEEL_LIT, STEEL, STEEL_DK = "#F2F5FA", "#B7C1D3", "#4A5470"


def _rgb(h):
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)]


def mix(a, b, t):
    x, y = _rgb(a), _rgb(b)
    return "#%02X%02X%02X" % tuple(round(p + (q - p) * t) for p, q in zip(x, y))


def defs(a):
    """Materials (same ids as the item kit) plus a bevel and the glyph shadow."""
    lit, base, shade = mix(a, "#FFFFFF", 0.22), mix(a, VOID, 0.36), mix(a, VOID, 0.72)
    return f'''
<linearGradient id="P" x1="0" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="{lit}"/><stop offset="0.45" stop-color="{base}"/><stop offset="1" stop-color="{shade}"/></linearGradient>
<linearGradient id="Pd" x1="0" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="{base}"/><stop offset="1" stop-color="{mix(a, VOID, 0.86)}"/></linearGradient>
<linearGradient id="Pe" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{mix(a, '#FFFFFF', 0.5)}"/><stop offset="0.5" stop-color="{mix(a, '#FFFFFF', 0.1)}"/><stop offset="1" stop-color="{mix(a, VOID, 0.45)}"/></linearGradient>
<linearGradient id="M" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#EEF2F8"/><stop offset="0.38" stop-color="#A3AEC2"/><stop offset="0.72" stop-color="#5A647C"/><stop offset="1" stop-color="#2B3245"/></linearGradient>
<linearGradient id="Md" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5C6780"/><stop offset="1" stop-color="#171C2A"/></linearGradient>
<linearGradient id="C" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD9A8"/><stop offset="0.45" stop-color="#C97A3C"/><stop offset="1" stop-color="#5A2C14"/></linearGradient>
<linearGradient id="Gl" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{mix(a, "#FFFFFF", 0.25)}" stop-opacity="0.85"/><stop offset="0.5" stop-color="{mix(a, VOID, 0.45)}" stop-opacity="0.9"/><stop offset="1" stop-color="{mix(a, VOID, 0.8)}"/></linearGradient>
<linearGradient id="W" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F4F1EA"/><stop offset="0.6" stop-color="#B9B5AC"/><stop offset="1" stop-color="#5E5B57"/></linearGradient>
<radialGradient id="E" cx="0.5" cy="0.45" r="0.6"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.3" stop-color="{mix(a, '#FFFFFF', 0.35)}"/><stop offset="1" stop-color="{a}"/></radialGradient>
<linearGradient id="L" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{mix(a, '#FFFFFF', 0.45)}"/><stop offset="0.35" stop-color="{a}"/><stop offset="1" stop-color="{mix(a, VOID, 0.55)}"/></linearGradient>
<linearGradient id="G" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.32"/><stop offset="0.5" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="#000000" stop-opacity="0.35"/></linearGradient>
<linearGradient id="Mh" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#F4F7FC"/><stop offset="0.5" stop-color="#B8C2D4"/><stop offset="0.5" stop-color="#5E6880"/><stop offset="1" stop-color="#3A4258"/></linearGradient>
<radialGradient id="Eh"><stop offset="0" stop-color="{a}" stop-opacity="0.55"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
<radialGradient id="core"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.35" stop-color="{a}" stop-opacity="0.9"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
<filter id="sh" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feDropShadow dx="0" dy="3" stdDeviation="2.4" flood-color="#000" flood-opacity="0.75"/></filter>
<filter id="gl" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feGaussianBlur stdDeviation="2.2" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="bv" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feGaussianBlur in="SourceAlpha" stdDeviation="1.6" result="b"/><feSpecularLighting in="b" surfaceScale="2.4" specularConstant="0.75" specularExponent="16" lighting-color="#FFFFFF" result="s"><feDistantLight azimuth="225" elevation="42"/></feSpecularLighting><feComposite in="s" in2="SourceAlpha" operator="in" result="sp"/><feComposite in="SourceGraphic" in2="sp" operator="arithmetic" k1="0" k2="1" k3="0.55" k4="0"/></filter>'''


# ------------------------------------------------------------------ v2 helpers
# Same names and arguments as gen.py, so every glyph in glyphs.py can be drawn
# in the new style; glyphs_v2.py adds new compositions with the item motif kit.

def _col(col):
    return {"WHT": "#FFFFFF", "ACC": "ACC"}.get(col, col)


def S(el, w=4):
    """A solid part: class paint, ink outline, a lit-edge rim inside it, bevel."""
    return (f'<g filter="url(#bv)"><g fill="url(#P)" stroke="{INK}" stroke-width="{w * 0.55 + 2.2:.2f}" stroke-linejoin="round">{el}</g>'
            f'<g fill="none" stroke="url(#Pe)" stroke-width="{max(1.0, w * 0.35):.2f}" stroke-linejoin="round" opacity="0.9">{el}</g></g>')


def L(el, w=2.5, col="WHT"):
    """Line detail. White = inked steel (no glow); a color = an energy line (glows)."""
    if col == "WHT":
        w = w * 1.15
        return (f'<g fill="none" stroke-linejoin="round" stroke-linecap="round">'
                f'<g stroke="{INK}" stroke-width="{w + 2.6:.2f}">{el}</g>'
                f'<g stroke="{STEEL}" stroke-width="{w:.2f}">{el}</g>'
                f'<g stroke="{STEEL_LIT}" stroke-width="{max(0.8, w * 0.45):.2f}">{el}</g></g>')
    c = _col(col)
    return (f'<g fill="none" stroke-linejoin="round" stroke-linecap="round" filter="url(#gl)">'
            f'<g stroke="{INK}" stroke-width="{w + 2.2:.2f}" opacity="0.8">{el}</g>'
            f'<g stroke="{c}" stroke-width="{w + 0.6:.2f}">{el}</g>'
            f'<g stroke="#FFFFFF" stroke-width="{max(0.8, w * 0.35):.2f}" opacity="0.85">{el}</g></g>')


def F(el, col="WHT"):
    """A solid glowing mark (spark, star, shard of light)."""
    c = _col(col)
    return (f'<g filter="url(#gl)"><g fill="{c}" stroke="{INK}" stroke-width="1.6" stroke-linejoin="round">{el}</g></g>')


def DOT(cx, cy, r, col="WHT"):
    c = _col(col)
    core = "url(#E)" if col == "ACC" else c
    return (f'<g filter="url(#gl)"><circle cx="{cx}" cy="{cy}" r="{r + 1.2}" fill="{INK}"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{core}"/></g>')


def HALO(cx, cy, r):
    return f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#core)" opacity="0.32"/>'


def RING(cx, cy, r, w=2.5, col="ACC", dash=""):
    d = f' stroke-dasharray="{dash}"' if dash else ""
    el = f'<circle cx="{cx}" cy="{cy}" r="{r}"{d}/>'
    return L(el, w, col)


def G(el, t):
    return f'<g transform="{t}">{el}</g>'


# Item-kit helpers, for the hand-drawn v2 glyphs.
def ink(el, fill, w=3):
    return f'<g fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round">{el}</g>'


def spec(d, w=2, o=0.75):
    return f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'


def rim(d, w=2, o=0.8):
    return f'<path d="{d}" fill="none" stroke="ACC" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'


def glow(el):
    return f'<g filter="url(#gl)">{el}</g>'


def shadow(el):
    return f'<g filter="url(#sh)">{el}</g>'


def bevel(el):
    return f'<g filter="url(#bv)">{el}</g>'


exec(open(os.path.join(_here, "..", "item_icons", "motifs_v2.py")).read())
exec(open(os.path.join(_here, "glyphs.py")).read())
OLD = dict(GLYPHS)
V2 = {}
_v2 = os.path.join(_here, "glyphs_v2.py")
if os.path.exists(_v2):
    exec(open(_v2).read())
for _f in sorted(os.listdir(_here)):
    if _f.startswith("glyphs_v2_") and _f.endswith(".py"):
        try:
            exec(open(os.path.join(_here, _f)).read())
        except Exception as _e:  # one broken batch file must not stop the others
            print(f"WARNING: {_f} failed: {_e!r}", file=sys.stderr)


# Redrawn icons: one glyphs_v3*.py per batch, each with its own V3 dict. Batches never share names.
V3 = {}
_drawn_in = {}
_lit = open(os.path.join(_here, "..", "item_icons", "lit_hull.py")).read()
for _f in sorted(os.listdir(_here)):
    if _f.startswith("glyphs_v3") and _f.endswith(".py"):
        _batch = {}
        exec(_lit + "\n" + open(os.path.join(_here, _f)).read(), _batch)
        for _key in _batch["V3"]:
            if _key in _drawn_in:
                sys.exit(f"{_key} is drawn in both {_drawn_in[_key]} and {_f}")
            _drawn_in[_key] = _f
        V3.update(_batch["V3"])


def svg(slot, a, glyph, dtype=""):
    body = glyph.replace("FILL", "url(#P)").replace("ACC", a).replace("WHT", "#FFFFFF").replace("VOID", VOID).replace("HULL", HULL)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
<filter id="g1" filterUnits="userSpaceOnUse" x="-20" y="-20" width="168" height="168"><feGaussianBlur stdDeviation="2.0" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<radialGradient id="neb"><stop offset="0" stop-color="#7A5CC2" stop-opacity="0.45"/><stop offset="1" stop-color="#7A5CC2" stop-opacity="0"/></radialGradient>
<radialGradient id="tint"><stop offset="0" stop-color="{a}" stop-opacity="0.30"/><stop offset="0.7" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
{defs(a)}
</defs>
{frame(slot, a)}
<g stroke-linejoin="round" stroke-linecap="round" filter="url(#sh)">
{body}
</g>
{dmg_badge(dtype)}
</svg>'''


def all_glyphs():
    g = dict(OLD)
    g.update(V2)
    g.update(V3)
    return g


if __name__ == "__main__":
    root, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    info = read_data(root)
    for n, v in EXTRA_INFO.items():
        info.setdefault(n, v)
    for n, (slot, a, dtype) in list(info.items()):
        if n.rsplit("_", 1)[0] in ACCENT_OVERRIDE:
            info[n] = (slot, ACCENT_OVERRIDE[n.rsplit("_", 1)[0]], dtype)
    glyphs = all_glyphs()
    # Alternate-form spells ("<id>_c<slot>", e.g. Zerus's crystal Wick/Seep/Crystallize)
    # take slot, accent and badge from the base slot.
    for n in glyphs:
        m = re.match(r"(.+)_c([qwer])$", n)
        if m and n not in info and f"{m.group(1)}_{m.group(2)}" in info:
            info[n] = info[f"{m.group(1)}_{m.group(2)}"]
    names = sys.argv[3:] or [n for n in info if n in glyphs]
    for n in names:
        slot, a, dtype = info[n]
        open(os.path.join(out, n + ".svg"), "w").write(svg(slot, a, glyphs[n], dtype))
    missing = [n for n in info if n not in glyphs]
    print(f"wrote {len(names)} svgs ({sum(1 for n in names if n in V2)} hand-drawn v2); {len(missing)} without a glyph: {' '.join(missing)}")
