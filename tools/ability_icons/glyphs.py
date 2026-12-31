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

# Hand-picked overrides and extra icons: name -> (slot, accent, damage badge).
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


# Hoo-Ahn's No Retreat deals no damage of its own, unlike Groundbreaker in the same slot.
EXTRA_INFO["hoo_ahn_cr"] = ("R", neon(0.78, 0.53, 0.13), "")

# ---------------------------------------------------------------- Batch of five (12/15)
# Sapper (burnt orange), Gemini (gold Near / blue Far), Airlock (frost white, red
# warning lights), Launchpad (safety yellow), Flyby (violet). Not read from data
# until their kits land, so EXTRA_INFO gives slot, accent and badge.
SAP, GEM, GEM_B, AIR, AIR_R, PAD, FLY = "#FF7A2F", "#FFD25A", "#5FA8FF", "#BFE9FF", "#FF4A3A", "#FFD04D", "#A9A4FF"
def HAMMER(cx, cy, s=1.0, rot=-35):  # long-handled breaching hammer, plunger grip at the end
    return G(S('<rect x="-4" y="-6" width="8" height="64" rx="3"/>', 3)
             + S('<rect x="-22" y="-26" width="44" height="22" rx="4"/>', 3.4)
             + L('<path d="M-14,-15 L14,-15"/>', 2, "WHT") + L('<path d="M-9,58 L9,58"/>', 4, "WHT"),
             f"translate({cx},{cy}) rotate({rot}) scale({s})")
def CHARGE(cx, cy, s=1.0):  # a strapped demolition charge with a blinking light
    return G(S('<rect x="-14" y="-10" width="28" height="20" rx="3"/>', 2.6)
             + L('<path d="M-6,-10 L-6,10 M6,-10 L6,10"/>', 1.8, "WHT") + DOT(0, -14, 3.2, AIR_R),
             f"translate({cx},{cy}) scale({s})")
def HELMET(cx, cy, col):  # round capsule helmet with a visor
    return (S(f'<circle cx="{cx}" cy="{cy}" r="17"/>', 3)
            + F(f'<path d="M{cx - 11},{cy - 2} Q{cx},{cy - 12} {cx + 11},{cy - 2} L{cx + 9},{cy + 7} Q{cx},{cy + 11} {cx - 9},{cy + 7} Z"/>', col))
def HATCH(cx, cy, r):  # round pressure hatch with door panels and red lights
    import math
    d = "".join(f"M{cx + r * 0.35 * math.cos(math.pi / 4 * i):.1f},{cy + r * 0.35 * math.sin(math.pi / 4 * i):.1f} L{cx + r * 0.92 * math.cos(math.pi / 4 * i):.1f},{cy + r * 0.92 * math.sin(math.pi / 4 * i):.1f} " for i in range(8))
    lights = "".join(DOT(round(cx + (r + 6) * math.cos(math.pi / 2 * i + math.pi / 4), 1), round(cy + (r + 6) * math.sin(math.pi / 2 * i + math.pi / 4), 1), 3, AIR_R) for i in range(4))
    return S(f'<circle cx="{cx}" cy="{cy}" r="{r}"/>', 3.4) + L(f'<path d="{d}"/>', 2, "WHT") + RING(cx, cy, r * 0.35, 2.4, "ACC") + lights
GLYPHS.update({
# Breaching Hammer: the hammer mid-swing, hot head, sparks off the blow.
"sapper_passive":
  HALO(80, 44, 24) + HAMMER(56, 62, 1.0, -35)
  + L('<path d="M92,26 L102,16 M98,40 L112,38 M86,18 L88,6"/>', 2.6, "ACC") + DOT(104, 52, 3, "WHT"),
# Shaped Charge: a blinking charge throwing a forward cone of blast.
"sapper_q":
  CHARGE(30, 70, 1.1)
  + L('<path d="M46,64 L110,30 M46,76 L110,104"/>', 2.8, "ACC")
  + L('<path d="M60,70 L76,62 M64,74 L84,76 M70,58 L88,48 M72,84 L90,92"/>', 2.2, "WHT")
  + HALO(78, 68, 22) + F(star(78, 68, 12, 5, 8), "ACC"),
# Blast Jump: a boot lifting off a ground blast, motion arc above.
"sapper_w":
  HALO(64, 96, 26) + F(star(64, 98, 20, 8, 10), "ACC")
  + S('<path d="M50,40 L68,40 L70,64 L90,70 Q94,72 92,78 L50,78 Z"/>', 3.2)
  + L('<path d="M54,52 L66,52"/>', 2, "WHT")
  + L('<path d="M24,48 Q34,18 62,14 M98,44 Q102,30 96,20"/>', 2.4, "WHT").replace('stroke-width="2.4"', 'stroke-width="2.4" stroke-dasharray="4 5"'),
# Blast Mat: a heavy woven mat braced upright, debris blowing out the front.
"sapper_e":
  S('<path d="M20,24 L56,30 L56,104 L20,98 Z"/>', 3.4)
  + L('<path d="M20,42 L56,48 M20,60 L56,66 M20,78 L56,84 M32,26 L32,100 M44,28 L44,102"/>', 1.8, "WHT")
  + arrow(64, 50, 96, 34, 3, "ACC", 8) + arrow(64, 66, 104, 66, 3, "ACC", 8) + arrow(64, 82, 96, 96, 3, "ACC", 8),
})
GLYPHS.update({
# Co-Pilot: two helmets side by side, gold and blue visors.
"gemini_passive":
  HALO(64, 60, 34) + S('<path d="M22,96 Q24,66 64,66 Q104,66 106,96 Z"/>', 3)
  + HELMET(46, 54, GEM) + HELMET(82, 54, GEM_B)
  + L('<path d="M64,70 L64,94"/>', 2, "WHT"),
# Rendezvous: two arrows meeting at a bright point.
"gemini_w":
  arrow(14, 90, 58, 58, 4, "ACC", 11) + arrow(114, 90, 70, 58, 4, GEM_B, 11)
  + HALO(64, 52, 20) + DOT(64, 52, 6) + RING(64, 52, 14, 2, "WHT", "3 4"),
})
GLYPHS.update({
# Vent Drag: a streak through an open hatch, dragging a figure behind.
"airlock_e":
  S('<ellipse cx="70" cy="62" rx="14" ry="30"/>', 3) + F('<ellipse cx="70" cy="62" rx="7" ry="22"/>', "VOID")
  + L('<path d="M10,62 L104,62"/>', 3, "WHT").replace('stroke-width="3"', 'stroke-width="3" stroke-dasharray="10 4"')
  + arrow(84, 62, 116, 62, 4, "ACC", 10)
  + F('<circle cx="26" cy="52" r="6"/><path d="M18,78 Q18,62 26,62 Q34,62 34,78 Z"/>', "ACC"),
})
GLYPHS.update({
# Clear The Pad: a launch pad seen from above with a check mark.
"launchpad_passive":
  S('<ellipse cx="64" cy="78" rx="44" ry="20"/>', 3)
  + L('<path d="M30,78 L98,78 M64,62 L64,94"/>', 2, "WHT").replace('stroke-width="2"', 'stroke-width="2" stroke-dasharray="4 4"')
  + HALO(64, 46, 22) + L('<path d="M48,44 L60,56 L84,28"/>', 6, "WHT"),
})
GLYPHS.update({
# Gravity Assist: a path swinging around a planet and leaving faster.
"flyby_passive":
  HALO(64, 64, 22) + S('<circle cx="64" cy="64" r="16"/>', 3)
  + L('<path d="M14,100 Q20,34 64,30 Q102,30 100,66"/>', 3.2, "ACC") + arrow(100, 66, 112, 104, 3.6, "WHT", 10),
# Close Pass: an arrow streaking past a target dot.
"flyby_q":
  RING(60, 52, 12, 2.6, "WHT") + DOT(60, 52, 4)
  + arrow(14, 82, 112, 66, 4, "ACC", 11)
  + L('<path d="M24,96 L52,92 M30,106 L60,100"/>', 2.2, "WHT"),
# Delta-V: a delta flying off its ring around somebody.
"flyby_w":
  HALO(56, 72, 26) + F('<circle cx="54" cy="62" r="8"/>', "WHT") + F('<path d="M38,90 Q38,74 54,74 Q70,74 70,90 Z"/>', "WHT")
  + L('<path d="M84,54 A34,34 0 1 1 62,43"/>', 4, "ACC")
  + S('<path d="M116,12 L104,56 L92,40 L74,30 Z"/>', 3.4)
  + L('<path d="M92,40 L104,25"/>', 3, "WHT"),
# Retroburn: a back-flip arc with a thruster puff and a silver shield.
"flyby_e":
  L('<path d="M98,92 Q100,30 52,28 Q24,30 22,60"/>', 3.4, "ACC") + L('<path d="M14,52 L22,62 L32,52"/>', 3.4, "ACC")
  + S(f'<path d="{SHIELD}" transform="translate(68,74) scale(0.42) translate(-64,-64)"/>', 3)
  + F(f'<path d="{PUFF}" transform="translate(98,100) scale(0.4) translate(-64,-64)"/>', "WHT"),
})
# Review redraws (12/15): clearer silhouettes at 48 px, no look-alikes with older kits.
def FIGURE(cx, cy, s=1.0, col="WHT", outline=False):  # a small standing person: head and shoulders
    body = f'<circle cx="{cx}" cy="{cy - 12 * s}" r="{7 * s}"/><path d="M{cx - 11 * s},{cy + 16 * s} Q{cx - 11 * s},{cy} {cx},{cy} Q{cx + 11 * s},{cy} {cx + 11 * s},{cy + 16 * s} Z"/>'
    if outline:
        return L(body, 2, col).replace('stroke-width="2"', 'stroke-width="2" stroke-dasharray="3 3"')
    return F(body, col)
def SHARD(cx, cy, ang, s=1.0, col="WHT"):  # a frost shard flying outward along ang (degrees)
    return G(F('<path d="M0,-11 L4,0 L0,11 L-4,0 Z"/>', col), f"translate({cx},{cy}) rotate({ang + 90}) scale({s})")
GLYPHS.update({
# Controlled Demolition: one big strapped charge inside its fuse ring, sparks off the light.
"sapper_r":
  HALO(62, 64, 40) + RING(62, 64, 42, 3, "ACC", "12 5")
  + CHARGE(62, 70, 2.3)
  + L('<path d="M62,26 L62,14 M44,30 L38,20 M80,30 L86,20"/>', 2.6, "WHT"),
# Splitter: one lance split lengthwise, gold blade half and blue launcher half pulling apart.
"gemini_q":
  G(S('<path d="M0,-54 L0,44 L-12,44 L-12,-20 Z"/>', 3) + L('<path d="M-4,-36 L-4,34"/>', 1.6, "WHT"), "translate(62,62) rotate(35) translate(-10,0)")
  + G(S('<path d="M0,-54 L0,44 L12,44 L12,-20 Z"/>', 3).replace('stroke="ACC"', f'stroke="{GEM_B}"')
      + DOT(6, 28, 3.2, GEM_B) + DOT(6, 12, 3.2, GEM_B) + DOT(6, -4, 3.2, GEM_B), "translate(62,62) rotate(35) translate(10,0)")
  + arrow(38, 56, 22, 45, 3, "ACC", 8) + arrow(84, 72, 100, 83, 3, GEM_B, 8),
# Crossover: a gold and a blue figure trading places along two crossing paths.
"gemini_e":
  FIGURE(26, 62, 1.0, "ACC") + FIGURE(102, 62, 1.0, GEM_B)
  + L('<path d="M34,82 C52,110 78,104 90,84"/>', 3, "ACC").replace('stroke-width="3"', 'stroke-width="3" stroke-dasharray="5 4"')
  + L('<path d="M94,36 C76,10 50,16 38,36"/>', 3, GEM_B).replace('stroke-width="3"', 'stroke-width="3" stroke-dasharray="5 4"')
  + L('<path d="M82,84 L91,83 L92,92"/>', 3.4, "ACC") + L('<path d="M46,36 L37,37 L36,28"/>', 3.4, GEM_B),
# Undock: the capsule's outline with a pod pulling away on a tether, thruster puff behind it.
"gemini_r":
  S('<path d="M18,74 Q18,52 40,50 L66,50 Q76,50 76,62 L76,86 Q76,98 66,98 L40,98 Q18,96 18,74 Z"/>', 3.4)
  + F('<circle cx="40" cy="74" r="7"/>', "ACC")
  + G(S('<path d="M-14,-12 Q-14,-20 -6,-20 L8,-20 Q18,-20 18,-8 L18,8 Q18,20 8,20 L-6,20 Q-14,20 -14,12 Z"/>', 3).replace('stroke="ACC"', f'stroke="{GEM_B}"')
      + DOT(4, 0, 4.5, GEM_B), "translate(94,34) rotate(-35)")
  + L('<path d="M76,58 Q86,58 84,46"/>', 2.4, "WHT").replace('stroke-width="2.4"', 'stroke-width="2.4" stroke-dasharray="3 3"')
  + F(f'<path d="{PUFF}" transform="translate(82,52) scale(0.26) translate(-64,-64)"/>', "WHT")
  + L('<path d="M102,20 L112,10 M108,28 L120,22"/>', 2.2, GEM_B),
})
GLYPHS.update({
# Cut Off: one figure caught behind the edge of a closing door.
"airlock_passive":
  HALO(48, 64, 30) + FIGURE(50, 62, 1.6, "WHT")
  + S('<path d="M66,10 L112,10 L112,118 L66,118 Z"/>', 3.4)
  + L('<path d="M66,30 L80,16 M66,50 L84,32 M66,70 L84,52 M66,90 L84,72 M66,110 L84,92"/>', 3, "ACC")
  + DOT(98, 24, 6, AIR_R),
# Pressure Cut: a forearm blade and the frosted arc it sweeps.
"airlock_q":
  F('<path d="M24,26 Q100,14 108,92 Q88,40 24,26 Z"/>', "ACC").replace('fill="ACC"', 'fill="ACC" opacity="0.6"')
  + L('<path d="M24,26 Q100,14 108,92"/>', 2.4, "WHT")
  + G(S('<rect x="-10" y="-8" width="40" height="16" rx="5"/>', 3) + S('<path d="M30,-6 L56,-2 L30,6 Z"/>', 2.6)
      + L('<path d="M2,-8 L2,8 M12,-8 L12,8"/>', 1.8, "WHT"), "translate(22,92) rotate(-30)")
  + SHARD(58, 34, -60, 0.9) + SHARD(84, 40, -20, 0.8, "ACC") + SHARD(98, 66, 10, 0.9),
# Overpressure: a burst ring with frost shards blowing outward.
"airlock_w":
  HALO(64, 62, 36) + RING(64, 62, 22, 5, "WHT") + RING(64, 62, 32, 2.2, "ACC", "6 5")
  + "".join(SHARD(round(64 + 46 * __import__("math").cos(__import__("math").radians(a)), 1), round(62 + 46 * __import__("math").sin(__import__("math").radians(a)), 1), a, 1.1, "WHT" if i % 2 else "ACC")
            for i, a in enumerate((-90, -45, 0, 180, 135, -135, 90))),
# Outer Door: a two-leaf door in its seal ring, four big red warning lights.
"airlock_r":
  HALO(64, 62, 40) + S('<circle cx="64" cy="62" r="40"/>', 3.4) + RING(64, 62, 30, 3, "ACC")
  + S('<path d="M60,39 A23,23 0 0,0 60,85 Z M68,39 A23,23 0 0,1 68,85 Z"/>', 2.4)
  + L('<path d="M46,52 L54,62 L46,72 M82,52 L74,62 L82,72"/>', 3.4, "WHT")
  + DOT(26, 24, 7, AIR_R) + DOT(102, 24, 7, AIR_R) + DOT(26, 100, 7, AIR_R),  # the ability badge covers the fourth corner
})
GLYPHS.update({
# Flame Trench: a trench in the ground firing a ragged sheet of flame along it.
"launchpad_q":
  L('<path d="M6,94 L122,94"/>', 2.4, "WHT")
  + S('<path d="M8,88 L40,88 L44,104 L4,104 Z"/>', 3)
  + F('<path d="M30,88 L44,58 L52,74 L62,46 L70,66 L82,40 L88,62 L102,44 L104,64 L120,56 L112,78 L120,88 Z"/>', "ACC")
  + F('<path d="M38,88 L50,70 L58,80 L68,60 L76,76 L88,58 L92,76 L106,70 L100,88 Z"/>', "WHT")
  + L('<path d="M8,88 L40,88"/>', 3, "VOID"),
# Pad Down: the pad from above, hazard-striped rim, four landing feet planted on it.
"launchpad_w":
  S('<circle cx="64" cy="62" r="46"/>', 3)
  + RING(64, 62, 40, 7, "ACC", "9 7")
  + L('<path d="M64,62 L38,36 M64,62 L90,36 M64,62 L38,88 M64,62 L90,88"/>', 3.4, "WHT")
  + F('<rect x="30" y="28" width="14" height="14" rx="3"/><rect x="84" y="28" width="14" height="14" rx="3"/><rect x="30" y="82" width="14" height="14" rx="3"/><rect x="84" y="82" width="14" height="14" rx="3"/>', "WHT")
  + S('<rect x="54" y="52" width="20" height="20" rx="4"/>', 3),
# Ignition: a thick exhaust column driving the platform upward.
"launchpad_e":
  S('<path d="M30,16 L98,16 L92,32 L36,32 Z"/>', 3) + arrow(18, 40, 18, 12, 3, "WHT", 7) + arrow(110, 40, 110, 12, 3, "WHT", 7)
  + F('<path d="M44,32 L84,32 L92,108 L36,108 Z"/>', "ACC").replace('fill="ACC"', 'fill="ACC" opacity="0.85"')
  + F('<path d="M54,32 L74,32 L78,104 L50,104 Z"/>', "WHT")
  + F(f'<path d="{PUFF}" transform="translate(32,104) scale(0.38) translate(-64,-64)"/>', "ACC")
  + F(f'<path d="{PUFF}" transform="translate(96,104) scale(0.38) translate(-64,-64)"/>', "ACC"),
# Go For Launch: a rocket rising out of the countdown ring, flame trailing into it.
"launchpad_r":
  '<ellipse cx="64" cy="100" rx="46" ry="14" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="12 5" filter="url(#g1)"/>'
  + DOT(28, 102, 4.5, "WHT") + DOT(64, 112, 4.5, "ACC") + DOT(100, 102, 4.5, AIR_R)
  + F(f'<path d="{FLAME}" transform="translate(64,88) rotate(180) scale(0.36) translate(-64,-64)"/>', "ACC")
  + S('<path d="M64,8 Q80,22 78,48 L78,70 L50,70 L50,48 Q48,22 64,8 Z"/>', 3.2)
  + S('<path d="M50,52 L38,74 L50,70 Z M78,52 L90,74 L78,70 Z"/>', 2.6)
  + F('<circle cx="64" cy="36" r="6"/>', "WHT"),
})
GLYPHS.update({
# Escape Velocity: one tight loop, then the kick out of it.
"flyby_r":
  L('<path d="M10,104 C40,104 74,92 74,62 C74,40 46,38 44,58 C42,76 66,80 78,66"/>', 4, "ACC")
  + arrow(78, 66, 114, 22, 4.6, "WHT", 13)
  + L('<path d="M86,78 L98,72 M84,90 L100,84"/>', 2.2, "WHT"),
})
for _id, _acc, _badges in (("sapper", SAP, ("kinetic",) * 5), ("gemini", GEM, ("kinetic", "kinetic", "", "kinetic", "kinetic")),
                           ("airlock", AIR, ("kinetic",) * 5), ("launchpad", PAD, ("", "kinetic", "", "kinetic", "kinetic")),
                           ("flyby", FLY, ("kinetic", "kinetic", "", "", "kinetic"))):
    for (_k, _s), _d in zip((("passive", "P"), ("q", "Q"), ("w", "W"), ("e", "E"), ("r", "R")), _badges):
        EXTRA_INFO[f"{_id}_{_k}"] = (_s, _acc, _d)
