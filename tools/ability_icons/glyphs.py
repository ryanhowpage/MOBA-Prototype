# The four ability glyphs that kept their Dec 18 drawing, and the slots and accents that data/ doesn't
# give. Every other icon is in glyphs_v3*.py. Exec'd by gen_v2.py, so its helpers and the item motif
# kit (tools/item_icons/motifs_v2.py) are in scope.
import math

GLYPHS = {}


# Kept for the icons of the five post-Cup Voyagers (branch voyager/batch11-five), with S, L, F, DOT,
# HALO, RING and G in gen_v2.py: these three shapes, arrow() and star().
FLAME = "M64,22 Q84,44 82,66 Q80,90 64,98 Q48,90 46,66 Q46,52 56,40 Q58,54 64,58 Q70,44 64,22 Z"
PUFF = "M34,78 A12,12 0 0 1 38,56 A20,20 0 0 1 72,40 A17,17 0 0 1 96,60 A10,10 0 0 1 94,78 Z"
SHIELD = "M64,20 L98,32 L98,62 Q96,90 64,106 Q32,90 30,62 L30,32 Z"


def arrow(x1, y1, x2, y2, w=3, col="ACC", head=8):
    """A line with an open arrowhead at (x2, y2)."""
    ang = math.atan2(y2 - y1, x2 - x1)
    a1, a2 = ang + 2.6, ang - 2.6
    hx1, hy1 = x2 + head * math.cos(a1), y2 + head * math.sin(a1)
    hx2, hy2 = x2 + head * math.cos(a2), y2 + head * math.sin(a2)
    return L(f'<path d="M{x1},{y1} L{x2},{y2} M{hx1:.1f},{hy1:.1f} L{x2},{y2} L{hx2:.1f},{hy2:.1f}"/>', w, col)


def star(cx, cy, r1, r2, n):
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = math.pi * i / n - math.pi / 2
        pts.append(f"{cx + r * math.cos(a):.1f},{cy + r * math.sin(a):.1f}")
    return '<path d="M' + " L".join(pts) + ' Z"/>'


def poly(cx, cy, r, rot=0, k=(1, 0.84, 1.04, 0.9, 1.0, 0.8, 0.96)):
    pts = []
    n = len(k)
    for i, f in enumerate(k):
        a = math.radians(rot + i * 360 / n - 90)
        pts.append((round(cx + r * f * math.cos(a), 1), round(cy + r * f * math.sin(a), 1)))
    return pts


def rock(cx, cy, r, rot=0, mat="url(#Md)", w=3, k=(1, 0.84, 1.04, 0.9, 1.0, 0.8, 0.96)):
    """A faceted rock chunk, its lower right in shade, a lit top-left facet."""
    p = poly(cx, cy, r, rot, k)
    d = "M" + " L".join(f"{x},{y}" for x, y in p) + " Z"
    out = two_tone(d, mat, w, cx + r * 0.15)
    fx, fy = cx - r * 0.18, cy - r * 0.12
    out += lines(f"M{p[0][0]},{p[0][1]} L{fx},{fy} L{p[len(p) - 2][0]},{p[len(p) - 2][1]} M{fx},{fy} L{p[3][0]},{p[3][1]}", 1.4, 0.5)
    lit = [q for q in p if q[0] <= cx + 1 and q[1] <= cy + 1]
    if len(lit) >= 2:
        lit.sort(key=lambda q: q[1], reverse=True)
        out += spec("M" + " L".join(f"{x + (cx - x) * 0.18},{y + (cy - y) * 0.18}" for x, y in lit), max(1.2, r * 0.08), 0.7)
    return out


def ground(cx, cy, rx, ry, mat="url(#Md)", w=3, lit=True):
    """A painted ground disc seen at an angle, inked rim, lit back edge."""
    out = ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/>', mat, w)
    if lit:
        out += spec(f"M{cx - rx * 0.85},{cy - ry * 0.4} A{rx},{ry} 0 0 1 {cx - rx * 0.1},{cy - ry * 0.98}", 1.4, 0.45)
    return out


GLYPHS["accretor_w"] = (
    # Dense: the stone body packed hard and clamped in steel bands, rivets driven in.
    rock(62, 62, 42, 0, "url(#Pd)", 3.5, (1, 0.92, 1, 0.94, 1, 0.9, 1, 0.95))
    + ink('<path d="M24,52 Q62,40 100,52 L100,62 Q62,50 24,62 Z"/>', "url(#M)", 2.8)
    + ink('<path d="M26,76 Q62,88 98,76 L96,86 Q62,98 28,86 Z"/>', "url(#M)", 2.8)
    + spec("M28,54 Q62,43 96,53", 1.4, 0.7)
    + rivets([(34, 54), (62, 48), (90, 53), (36, 80), (62, 87), (86, 82)], 2.2)
    + lamp(62, 68, 3.6))

GLYPHS["gyre_passive"] = (
    # Pressure Front: a weather-front wall of pressure teeth, a dashing enemy chevron slowed against it.
    ink('<path d="M24,22 Q60,52 52,106 L66,106 Q74,50 38,14 Z"/>', "url(#P)", 3.2)
    + ''.join(T(ink('<path d="M54,54 L80,64 L54,74 Z"/>', "url(#P)", 2.8), x, y, r, 1.0)
              for x, y, r in ((-22, -38, -40), (-6, -16, -20), (2, 10, 0), (0, 34, 10)))
    + spec("M30,22 Q58,46 56,90", 1.6, 0.65)
    + ink('<path d="M84,44 L104,64 L84,84 L92,64 Z"/>', "url(#Md)", 3) + ink('<path d="M100,44 L118,64 L100,84" fill="none"/>', "none", 0)
    + zap("M96,46 L112,64 L96,82", 2, 5)
    + sym("snow", 96, 28, 0.55))

GLYPHS["monolith_passive"] = (
    # Dense Core: Monolith's heavy core block, so dense the deck sags around it.
    ground(64, 98, 46, 12, "url(#Pd)")
    + lines("M22,96 Q64,112 106,96 M30,90 Q64,104 98,90", 1.6, 0.5, "ACC")
    + ink('<path d="M38,30 L64,42 L64,106 L38,94 Z"/>', "url(#P)", 3.2)
    + ink('<path d="M64,42 L90,30 L90,94 L64,106 Z"/>', "url(#Pd)", 3.2)
    + ink('<path d="M64,18 L90,30 L64,42 L38,30 Z"/>', "url(#Pe)", 3.2)
    + spec("M41,34 L41,90", 1.8, 0.6) + spec("M44,30 L63,21", 1.4, 0.8)
    + rim("M87,36 L87,90", 2, 0.5)
    + ink('<rect x="44" y="58" width="14" height="22" rx="2" transform="skewY(25) translate(0,-24)"/>', "#0A0E18", 2.4)
    + lamp(51, 68, 4.5)
    + rivets([(42, 44), (60, 52), (68, 52), (86, 44)], 1.8))

GLYPHS["truss_passive"] = (
    # Dug In: Truss's hard hat behind a sandbag-and-plate bunker, two construct lamps feeding it.
    ink('<path d="M20,100 Q20,84 34,84 L94,84 Q108,84 108,100 Z"/>', "url(#Md)", 3)
    + ''.join(ink(f'<rect x="{x}" y="{y}" width="22" height="12" rx="5"/>', "url(#W)", 2.4) for x, y in ((22, 88), (44, 88), (66, 88), (88, 88), (33, 77), (55, 77), (77, 77)))
    + ink('<path d="M36,70 Q36,40 64,38 Q92,40 92,70 Z"/>', "url(#P)", 3.5)
    + ink('<rect x="30" y="66" width="68" height="9" rx="4"/>', "url(#P)", 3)
    + ink('<rect x="58" y="30" width="12" height="12" rx="3"/>', "url(#M)", 2.4)
    + spec("M42,62 Q44,46 60,42", 2.2, 0.7) + rim("M88,48 Q92,56 92,66", 2, 0.6)
    + zap("M18,40 L30,52 L26,56 L40,64") + zap("M110,40 L98,52 L102,56 L88,64")
    + lamp(18, 38, 4) + lamp(110, 38, 4))

# Icons with no slot of their own in data/: name -> (slot, accent, damage badge).
EXTRA_INFO = {}
# The Drone Druid's brood spells: green Bramble melee, amber Hornet ranged, copper Carapace cannon.
for _b, _acc in ((1, "#8CFF5A"), (2, "#FFC23A"), (3, "#FF8A4A")):
    for _k in "RWE":
        EXTRA_INFO[f"drone_druid_{_k.lower()}{_b}"] = (_k, _acc, "")
# Jarvis's own spells, and the second press of Sharkbite's Q.
for _k in "QWER":
    EXTRA_INFO[f"sharkbite_c{_k.lower()}"] = (_k, "#8FB2FF", "energy")
EXTRA_INFO["sharkbite_q_recast"] = ("Q", "#4FE6FF", "energy")

# Voyager id -> icon accent that wins over its data tint. Geyser: pale ice-cyan, not the deeper blue
# his tint gives, so his icons stay apart from Hawser's.
ACCENT_OVERRIDE = {"geyser": "#9FF0FF"}
