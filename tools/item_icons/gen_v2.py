"""Item icons v2: Lit Hull style (painted, lit volumes; glow only on the energy part).

    python3 tools/item_icons/gen_v2.py <svg out dir> [ids...]

Same 128 px canvas and the same baked tier frame as gen.py (frame() is reused
untouched). What changes is the glyph: shapes are matte paint or metal with a
top-left key light, a dark ink outline and a drop shadow; the class color is
paint plus one small emissive accent (about a tenth of the glyph), instead of
every stroke glowing.
"""
import os, sys

_here = os.path.dirname(os.path.abspath(__file__))
_ns = {"__file__": os.path.join(_here, "gen.py")}
exec(open(os.path.join(_here, "gen.py")).read().split('if __name__')[0], _ns)
frame, ACC, VOID = _ns["frame"], _ns["ACC"], _ns["VOID"]
OLD = _ns["GLYPHS"]

INK = "#05070D"


def _rgb(h):
    return [int(h[i:i + 2], 16) for i in (1, 3, 5)]


def mix(a, b, t):
    x, y = _rgb(a), _rgb(b)
    return "#%02X%02X%02X" % tuple(round(p + (q - p) * t) for p, q in zip(x, y))


def defs(a):
    """Materials. P* = class paint, M* = steel, C* = copper, glass, energy."""
    lit, base, shade = mix(a, "#FFFFFF", 0.18), mix(a, VOID, 0.42), mix(a, VOID, 0.74)
    return f'''
<linearGradient id="P" x1="0" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="{lit}"/><stop offset="0.45" stop-color="{base}"/><stop offset="1" stop-color="{shade}"/></linearGradient>
<linearGradient id="Pd" x1="0" y1="0" x2="0.8" y2="1"><stop offset="0" stop-color="{base}"/><stop offset="1" stop-color="{mix(a, VOID, 0.86)}"/></linearGradient>
<linearGradient id="M" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#EEF2F8"/><stop offset="0.38" stop-color="#A3AEC2"/><stop offset="0.72" stop-color="#5A647C"/><stop offset="1" stop-color="#2B3245"/></linearGradient>
<linearGradient id="Mh" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#F4F7FC"/><stop offset="0.5" stop-color="#B8C2D4"/><stop offset="0.5" stop-color="#5E6880"/><stop offset="1" stop-color="#3A4258"/></linearGradient>
<linearGradient id="Md" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#5C6780"/><stop offset="1" stop-color="#171C2A"/></linearGradient>
<linearGradient id="C" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFD9A8"/><stop offset="0.45" stop-color="#C97A3C"/><stop offset="1" stop-color="#5A2C14"/></linearGradient>
<linearGradient id="Gl" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{mix(a, "#FFFFFF", 0.25)}" stop-opacity="0.85"/><stop offset="0.5" stop-color="{mix(a, VOID, 0.45)}" stop-opacity="0.9"/><stop offset="1" stop-color="{mix(a, VOID, 0.8)}"/></linearGradient>
<linearGradient id="W" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#F4F1EA"/><stop offset="0.6" stop-color="#B9B5AC"/><stop offset="1" stop-color="#5E5B57"/></linearGradient>
<linearGradient id="G" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF" stop-opacity="0.32"/><stop offset="0.5" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="#000000" stop-opacity="0.35"/></linearGradient>
<radialGradient id="E" cx="0.5" cy="0.45" r="0.6"><stop offset="0" stop-color="#FFFFFF"/><stop offset="0.3" stop-color="{mix(a, '#FFFFFF', 0.35)}"/><stop offset="1" stop-color="{a}"/></radialGradient>
<linearGradient id="L" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{mix(a, '#FFFFFF', 0.45)}"/><stop offset="0.35" stop-color="{a}"/><stop offset="1" stop-color="{mix(a, VOID, 0.55)}"/></linearGradient>
<radialGradient id="Eh"><stop offset="0" stop-color="{a}" stop-opacity="0.55"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
<filter id="sh" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dx="0" dy="3" stdDeviation="2.4" flood-color="#000" flood-opacity="0.75"/></filter>
<filter id="gl" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="2.2" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'''


def ink(el, fill, w=3):
    return f'<g fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round">{el}</g>'


def spec(d, w=2, o=0.75):
    """Specular highlight line along a lit (top/left) edge."""
    return f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'


def rim(d, w=2, o=0.8):
    """Class-color rim light along a shadow-side edge (bounce from the frame tint)."""
    return f'<path d="{d}" fill="none" stroke="ACC" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'


def glow(el):
    return f'<g filter="url(#gl)">{el}</g>'


def shadow(el):
    return f'<g filter="url(#sh)">{el}</g>'


GLYPHS = {}

# ---- Plasma Ampoule: shielded glass ampoule, plasma inside is the only glow.
FLASK = "M56,30 L72,30 L72,46 Q94,56 94,80 Q94,108 64,108 Q34,108 34,80 Q34,56 56,46 Z"
GLYPHS["plasma_ampoule"] = ("consumable", "mage", shadow(
    ink(f'<path d="{FLASK}"/>', "#1A1530", 3.5)
    + '<clipPath id="fl"><path d="' + FLASK + '"/></clipPath>'
    + '<g clip-path="url(#fl)">'
    + '<path d="M30,74 Q47,66 64,74 T98,72 L98,112 L30,112 Z" fill="url(#L)"/>'
    + '<path d="M30,74 Q47,66 64,74 T98,72" fill="none" stroke="#FFFFFF" stroke-width="2" opacity="0.8"/>'
    + glow('<path d="M68,76 L59,90 L66,90 L61,102 L73,86 L66,86 Z" fill="#FFFFFF"/>')
    + '<circle cx="46" cy="94" r="2.4" fill="#FFF" opacity="0.8"/><circle cx="80" cy="88" r="1.8" fill="#FFF" opacity="0.7"/>'
    + '</g>'
    + f'<path d="{FLASK}" fill="url(#G)"/>'
    + spec("M44,64 Q40,74 41,84", 3, 0.7) + spec("M60,34 L60,46", 2, 0.5)
    # shield cage: two steel bands and three ribs
    + ink('<rect x="34" y="66" width="60" height="7" rx="3"/>', "url(#M)", 2.5)
    + ink('<rect x="40" y="96" width="48" height="6" rx="3"/>', "url(#M)", 2.5)
    + ink('<rect x="52" y="20" width="24" height="13" rx="3"/>', "url(#M)", 3)
    + ink('<rect x="58" y="14" width="12" height="7" rx="2"/>', "url(#Md)", 2.5)
    + spec("M55,24 L73,24", 1.6, 0.8)
    + rim(f"M92,78 Q92,104 66,106", 2, 0.55)))

# ---- Arc Cutter: short courier's blade; the arc along the edge is the glow.
GLYPHS["duelists_blade"] = ("starter", "marksman", shadow(
    # blade: lit half + shadow half split along the ridge
    ink('<path d="M40,80 L88,24 L106,18 L100,36 L52,92 Z"/>', "url(#M)", 3)
    + '<path d="M46,86 L95,30 L106,18 L100,36 L52,92 Z" fill="#2E3548" opacity="0.65"/>'
    + spec("M44,78 L89,26", 1.8, 0.85)
    # guard, grip with class-color wrap, pommel
    + ink('<path d="M32,76 L40,68 L62,90 L54,98 Z"/>', "url(#Md)", 3)
    + ink('<path d="M41,90 L49,98 L33,114 L25,106 Z"/>', "url(#P)", 3)
    + '<path d="M38,95 L44,101 M34,99 L40,105 M30,103 L36,109" stroke="#05070D" stroke-width="1.6" opacity="0.7"/>'
    + ink('<circle cx="26" cy="113" r="5"/>', "url(#M)", 2.5)
    + spec("M34,74 L40,68", 1.4, 0.8)
    + glow('<path d="M102,28 L90,40 L95,43 L82,55 L88,57 L72,72" fill="none" stroke="#F6FFD8" stroke-width="2.2" stroke-linejoin="round"/>'
           '<path d="M102,28 L90,40 L95,43 L82,55 L88,57 L72,72" fill="none" stroke="ACC" stroke-width="5" opacity="0.45" stroke-linejoin="round"/>')))

# ---- Flak Vest: layered painted plates; one small status light.
GLYPHS["cloth_vest"] = ("component", "tank", shadow(
    ink('<path d="M44,22 L56,22 Q64,32 72,22 L84,22 L100,34 L94,56 L90,54 L90,106 L38,106 L38,54 L34,56 L28,34 Z"/>', "url(#Pd)", 3.5)
    + ''.join(ink(f'<path d="M40,{y} L88,{y} L88,{y + 12} Q64,{y + 17} 40,{y + 12} Z"/>', "url(#P)", 2.5)
              + spec(f"M43,{y + 2.5} L85,{y + 2.5}", 1.4, 0.55) for y in (48, 64, 80))
    + ink('<path d="M44,22 L56,22 Q64,32 72,22 L84,22 L78,40 Q64,48 50,40 Z"/>', "url(#Md)", 3)
    + ink('<rect x="31" y="38" width="10" height="8" rx="2"/><rect x="87" y="38" width="10" height="8" rx="2"/>', "url(#M)", 2)
    + ink('<rect x="58" y="96" width="12" height="7" rx="2"/>', "url(#M)", 2)
    + spec("M46,26 L55,26", 1.6, 0.6) + rim("M90,58 L90,104", 2, 0.6)
    + glow('<circle cx="80" cy="42" r="2.6" fill="#FFFFFF"/><circle cx="80" cy="42" r="5" fill="ACC" opacity="0.5"/>')))

# ---- Hullplate Armor: station hull plate worn as a coat; hazard band, rivets, one core light.
GLYPHS["bulwark_plate"] = ("completed", "engage", shadow(
    # pauldrons
    ink('<path d="M24,46 Q26,28 46,26 L52,44 L34,60 Z"/><path d="M104,46 Q102,28 82,26 L76,44 L94,60 Z"/>', "url(#M)", 3)
    # chest plate
    + ink('<path d="M44,30 L84,30 L92,48 L90,90 Q78,106 64,110 Q50,106 38,90 L36,48 Z"/>', "url(#P)", 3.5)
    + '<clipPath id="hp"><path d="M44,30 L84,30 L92,48 L90,90 Q78,106 64,110 Q50,106 38,90 L36,48 Z"/></clipPath>'
    + '<g clip-path="url(#hp)">'
    + '<g fill="#14161E">' + ''.join(f'<path d="M{x},78 L{x + 8},78 L{x - 2},90 L{x - 10},90 Z"/>' for x in range(34, 100, 14)) + '</g>'
    + '<path d="M30,77 L98,77 M30,91 L98,91" stroke="#05070D" stroke-width="2"/>'
    + '<path d="M64,30 L64,76" stroke="#05070D" stroke-width="2" opacity="0.6"/>'
    + '<path d="M64,30 L64,76 L92,76 L92,30 Z" fill="#000" opacity="0.18"/>'
    + '<path d="M40,98 Q52,104 60,98 L70,108 L40,112 Z" fill="#000" opacity="0.35"/>'
    + '</g>'
    + ''.join(f'<circle cx="{x}" cy="{y}" r="2.1" fill="url(#M)" stroke="#05070D" stroke-width="1"/>' for x, y in ((44, 40), (84, 40), (42, 68), (86, 68), (52, 100), (76, 100)))
    + spec("M46,33 L82,33", 1.6, 0.6) + spec("M30,42 Q32,32 44,30", 1.8, 0.75) + spec("M39,50 L41,86", 1.4, 0.45)
    + ink('<circle cx="64" cy="56" r="9"/>', "url(#Md)", 2.5)
    + glow('<circle cx="64" cy="56" r="5" fill="url(#E)"/>')
    + rim("M98,46 Q98,32 84,28", 2, 0.5)))

# ---- Slipguard Blade: broad tanto knife; a painted deflector fin sweeps up the spine (kinetic side).
# Drawn pointing up, then turned 45 degrees.
GLYPHS["slipguard_blade"] = ("completed", "assassin", shadow('<g transform="rotate(42 64 64)">'
    + '<path d="M40,46 L40,78 M46,40 L46,70" stroke="ACC" stroke-width="3" stroke-linecap="round" opacity="0.4"/>'
    + ink('<path d="M54,84 L54,32 L64,12 L76,26 L76,84 Z"/>', "url(#M)", 3.5)
    + '<path d="M66,84 L66,19 L76,26 L76,84 Z" fill="#2A3144" opacity="0.7"/>'
    + '<path d="M54,32 L76,26" stroke="#05070D" stroke-width="1.6" opacity="0.8"/>'
    + ink('<rect x="58" y="40" width="5" height="38" rx="2"/>', "url(#P)", 1.4)
    + spec("M57,80 L57,33 L63,20", 1.8, 0.85)
    + ink('<path d="M76,86 L90,82 Q96,58 84,30 L76,38 Z"/>', "url(#P)", 3)
    + spec("M78,44 L82,38", 1.4, 0.6)
    + glow('<path d="M90,82 Q96,58 84,30" fill="none" stroke="#FFFFFF" stroke-width="2"/><path d="M90,82 Q96,58 84,30" fill="none" stroke="ACC" stroke-width="5" opacity="0.5"/>')
    + ink('<rect x="46" y="84" width="38" height="9" rx="3"/>', "url(#Md)", 3)
    + spec("M49,86.5 L81,86.5", 1.2, 0.6)
    + ink('<rect x="58" y="93" width="14" height="17" rx="2"/>', "url(#P)", 3)
    + '<path d="M59,98 L71,98 M59,104 L71,104" stroke="#05070D" stroke-width="1.8" opacity="0.7"/>'
    + ink('<circle cx="65" cy="114" r="5"/>', "url(#M)", 2.5)
    + '</g>'))

# ---- Arcguard Blade: straight broad blade standing up, a ceramic insulator stack for a guard and
# copper coil on the root (energy side); arcs jump between the insulator rims.
GLYPHS["arcguard_blade"] = ("completed", "assassin", shadow(
    ink('<path d="M54,76 L54,30 L64,12 L74,30 L74,76 Z"/>', "url(#M)", 3.5)
    + '<path d="M64,76 L64,12 L74,30 L74,76 Z" fill="#2A3144" opacity="0.7"/>'
    + spec("M57,72 L57,31 L63,18", 1.8, 0.85)
    + ''.join(ink(f'<rect x="52" y="{y}" width="24" height="5" rx="2.5"/>', "url(#C)", 1.6) for y in (54, 61, 68))
    + ink('<rect x="58" y="76" width="12" height="22" rx="2"/>', "url(#C)", 2.5)
    + ''.join(ink(f'<ellipse cx="64" cy="{y}" rx="{rx}" ry="4.5"/>', "url(#W)", 2.2) for y, rx in ((79, 20), (87, 17), (95, 14)))
    + ''.join(spec(f"M{64 - rx + 4},{y - 1.5} Q64,{y - 4} {64 + rx - 8},{y - 2}", 1.2, 0.8) for y, rx in ((79, 20), (87, 17), (95, 14)))
    + ink('<rect x="58" y="99" width="12" height="11" rx="2"/>', "url(#P)", 3)
    + '<path d="M59,104 L69,104" stroke="#05070D" stroke-width="1.6" opacity="0.7"/>'
    + ink('<circle cx="64" cy="113" r="4.5"/>', "url(#M)", 2.5)
    + glow(''.join(f'<path d="{d}" fill="none" stroke="ACC" stroke-width="5" opacity="0.5" stroke-linejoin="round"/>'
                   f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-linejoin="round"/>'
                   for d in ("M44,79 L36,74 L40,84 L30,82", "M84,79 L94,72 L90,82 L100,80", "M74,58 L84,52 L80,62 L90,58")))
    + rim("M73,32 L73,52", 2, 0.6)))


_d = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_d, "motifs_v2.py")).read())
exec(open(os.path.join(_d, "glyphs_v2.py")).read())

# Per-glyph shift and scale (dx, dy, scale) so every glyph clears the frame line (8..120) by 4 px.
NUDGE = {"plasma_ampoule": (0, 2, 1.0), "duelists_blade": (2, -2, 0.95), "slipguard_blade": (0, 0, 1.0), "arcguard_blade": (0, 1, 0.92)}

# Auto-fit from fit_v2.py (bbox of the glyph drawn without its frame), for glyphs not in NUDGE.
try:
    import json
    FIT = {k: tuple(v) for k, v in json.load(open(os.path.join(_d, "fit_v2.json"))).items()}
except FileNotFoundError:
    FIT = {}


# Redrawn items: one glyphs_v3*.py per batch, each with its own V3 dict. Batches never share names.
_lit = open(os.path.join(_d, "lit_hull.py")).read()
_new = {}
for _f in sorted(os.listdir(_d)):
    if _f.startswith("glyphs_v3") and _f.endswith(".py"):
        _batch = {}
        exec(_lit + "\n" + open(os.path.join(_d, _f)).read(), _batch)
        for _key, _body in _batch["V3"].items():
            if _key in _new:
                sys.exit(f"{_key} is drawn in both {_new[_key]} and {_f}")
            _new[_key] = _f
            # Retain the existing tier and category, with coordinates in frame space.
            GLYPHS[_key] = (*GLYPHS[_key][:2], _body)
            NUDGE[_key] = (0, 0, 1.0)


def svg(k):
    tier, cat, body = GLYPHS[k]
    a = ACC[cat]
    dx, dy, sc = NUDGE.get(k) or FIT.get(k, (0, 0, 1.0))
    body = body.replace("ACC", a)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<defs>
<filter id="g1" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="2.4" result="b"/><feMerge><feMergeNode in="b"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<radialGradient id="neb"><stop offset="0" stop-color="#7A5CC2" stop-opacity="0.45"/><stop offset="1" stop-color="#7A5CC2" stop-opacity="0"/></radialGradient>
<radialGradient id="tint"><stop offset="0" stop-color="{a}" stop-opacity="0.30"/><stop offset="0.7" stop-color="{a}" stop-opacity="0.10"/><stop offset="1" stop-color="{a}" stop-opacity="0"/></radialGradient>
{defs(a)}
</defs>
{frame(tier, a)}
<g transform="translate({64 + dx},{64 + dy}) scale({sc}) translate(-64,-64)">{body}</g>
</svg>'''


if __name__ == "__main__":
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for k in sys.argv[2:] or list(GLYPHS):
        open(os.path.join(out, k + ".svg"), "w").write(svg(k))
