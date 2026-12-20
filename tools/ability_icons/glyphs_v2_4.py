# Hand-drawn v2 (Lit Hull) ability glyphs, batch 4: Klaxon, Lagrange, Lodestar, Lumen, Magnetar,
# Meridian, Mirage, Monolith, Null, Oort, Orrery, Parsec, Payload.
# Exec'd by gen_v2.py after glyphs_v2.py, so every helper of gen_v2 and the item motif kit is in scope.
# Helpers here are prefixed _b4_ so batches never clash.
import math as _b4_m


def _b4_ground(cx, cy, rx, ry, mat="url(#Md)", w=3, lit=True):
    """A painted ground disc seen at an angle, inked rim, lit back edge."""
    out = ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/>', mat, w)
    if lit:
        out += spec(f"M{cx - rx * 0.85},{cy - ry * 0.4} A{rx},{ry} 0 0 1 {cx - rx * 0.1},{cy - ry * 0.98}", 1.4, 0.45)
    return out


def _b4_sphere(cx, cy, r, mat="url(#P)", w=3, shade=0.55, sp=True):
    """A lit ball: material, a dark crescent on the lower right, a highlight on the upper left."""
    c = uid("b4")
    out = ink(f'<circle cx="{cx}" cy="{cy}" r="{r}"/>', mat, w)
    out += (f'<clipPath id="{c}"><circle cx="{cx}" cy="{cy}" r="{r}"/></clipPath>'
            f'<path clip-path="url(#{c})" fill-rule="evenodd" fill="#0B0F1A" opacity="{shade}" '
            f'd="M{cx - r - 2},{cy - r - 2} h{2 * r + 4} v{2 * r + 4} h-{2 * r + 4} Z '
            f'M{cx - r * 0.22 - r * 1.02},{cy - r * 0.22} a{r * 1.02},{r * 1.02} 0 1 0 {r * 2.04},0 a{r * 1.02},{r * 1.02} 0 1 0 -{r * 2.04},0 Z"/>')
    out += f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{INK}" stroke-width="{w}"/>'
    if sp:
        out += spec(f"M{cx - r * 0.72},{cy - r * 0.08} A{r * 0.74},{r * 0.74} 0 0 1 {cx - r * 0.08},{cy - r * 0.72}", max(1.4, r * 0.09), 0.75)
    return out


def _b4_shard(cx, cy, s=1.0, rot=0, mat="url(#Gl)", w=2.6):
    """An ice shard: long glass crystal with a lit facet and a shaded side."""
    d = "M0,-16 L7,-5 L5,14 L-5,14 L-7,-5 Z"
    c = uid("b4")
    el = (f'<clipPath id="{c}"><path d="{d}"/></clipPath>'
          + ink(f'<path d="{d}"/>', mat, w / s)
          + f'<g clip-path="url(#{c})"><rect x="0" y="-20" width="20" height="40" fill="#0A0E18" opacity="0.4"/></g>'
          + f'<path d="M0,-16 L0,14 M-7,-5 L0,-1 L7,-5" fill="none" stroke="#FFFFFF" stroke-width="{1.1 / s:.2f}" opacity="0.55"/>'
          + f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w / s:.2f}" stroke-linejoin="round"/>'
          + f'<path d="M-4.5,-4 L-3,11" fill="none" stroke="#FFFFFF" stroke-width="{1.6 / s:.2f}" stroke-linecap="round" opacity="0.85"/>')
    return f'<g transform="translate({cx},{cy}) rotate({rot}) scale({s})">{el}</g>'


def _b4_bust(cx, cy, s=1.0, mat="url(#P)", w=3):
    """A Voyager bust (head and shoulders), base of the shoulders at cy + 26*s."""
    el = (two_tone("M-24,26 Q-24,2 -8,0 L8,0 Q24,2 24,26 Z", mat, w / s, 4)
          + _b4_sphere(0, -12, 11, mat, w / s, 0.5)
          + spec("M-19,22 Q-19,8 -9,5", 1.6 / s, 0.6))
    return f'<g transform="translate({cx},{cy}) scale({s})">{el}</g>'


def _b4_helmet(cx, cy, s=1.0, mat="url(#P)"):
    """A round space helmet with a dark visor (an ally)."""
    el = (_b4_sphere(0, 0, 16, mat, 3 / s, 0.45, False)
          + ink('<path d="M-12,-2 Q-12,-9 0,-9 Q12,-9 12,-2 Q12,6 0,7 Q-12,6 -12,-2 Z"/>', "#0A0E18", 2.4 / s)
          + spec("M-8,-4 Q-7,-7 -2,-7", 1.8 / s, 0.8)
          + ink('<rect x="-12" y="13" width="24" height="7" rx="3"/>', "url(#M)", 2.4 / s))
    return f'<g transform="translate({cx},{cy}) scale({s})">{el}</g>'


def _b4_streaks(segs, w=4.5, o=0.85):
    """Painted speed streaks (no glow): ink under, accent paint over."""
    d = " ".join(f"M{a},{b} L{c},{e}" for a, b, c, e in segs)
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 2.6}" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="ACC" stroke-width="{w}" stroke-linecap="round" opacity="{o}"/>'
            f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w * 0.3:.2f}" stroke-linecap="round" opacity="0.45"/>')


def _b4_bullet(x, y, rot=0, s=1.0):
    """A small round: copper case, steel tip, pointing up before rotation."""
    el = (ink('<path d="M-6,4 L-6,-6 Q-6,-14 0,-18 Q6,-14 6,-6 L6,4 Z"/>', "url(#M)", 2.4 / s)
          + ink('<rect x="-7" y="2" width="14" height="14" rx="2"/>', "url(#C)", 2.4 / s)
          + spec("M-3,-8 L-3,0", 1.2 / s, 0.8))
    return f'<g transform="translate({x},{y}) rotate({rot}) scale({s})">{el}</g>'


def _b4_chev(x, y, rot=0, s=1.0, mat="url(#P)"):
    """A painted chevron arrowhead, pointing right before rotation."""
    el = two_tone("M-10,-12 L4,0 L-10,12 L-4,0 Z", mat, 2.6 / s, 0, True) + spec("M-8,-9 L1,-1", 1.2 / s, 0.6)
    return f'<g transform="translate({x},{y}) rotate({rot}) scale({s})">{el}</g>'


def _b4_rays(cx, cy, r0, r1, angs, w=1.6, halo=4):
    return zap(" ".join(f"M{cx + r0 * _b4_m.cos(_b4_m.radians(a)):.1f},{cy + r0 * _b4_m.sin(_b4_m.radians(a)):.1f} "
                        f"L{cx + r1 * _b4_m.cos(_b4_m.radians(a)):.1f},{cy + r1 * _b4_m.sin(_b4_m.radians(a)):.1f}" for a in angs), w, halo)


def _b4_zap(d, w=1.8, halo=4.5):
    """zap() for straight axis-aligned lines: a full-canvas box keeps the glow filter from collapsing."""
    return glow('<rect x="0" y="0" width="128" height="128" fill="none"/>'
                f'<path d="{d}" fill="none" stroke="ACC" stroke-width="{halo}" opacity="0.5" stroke-linecap="round"/>'
                f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w}" stroke-linecap="round"/>')


def _b4_star4(cx, cy, r1, r2):
    pts = []
    for i in range(8):
        r = r1 if i % 2 == 0 else r2
        a = _b4_m.pi * i / 4 - _b4_m.pi / 2
        pts.append(f"{cx + r * _b4_m.cos(a):.1f},{cy + r * _b4_m.sin(a):.1f}")
    return "M" + " L".join(pts) + " Z"


# ---------------------------------------------------------------- Klaxon (Kestrel alarm robot)
V2["klaxon_passive"] = (
    # Drawn Fire: a bullseye target plate locked in steel reticle brackets, allied rounds striking it.
    ink('<path d="M60,92 L68,92 L74,110 L54,110 Z"/>', "url(#Md)", 2.8)
    + ink('<circle cx="64" cy="60" r="32"/>', "url(#W)", 3.4)
    + ink('<circle cx="64" cy="60" r="22"/>', "url(#P)", 3)
    + ink('<circle cx="64" cy="60" r="12"/>', "url(#W)", 2.6)
    + spec("M37,50 A28,28 0 0 1 54,31", 2, 0.75) + rim("M92,64 A28,28 0 0 1 74,88", 2, 0.55)
    + lamp(64, 60, 5)
    + ink('<path d="M22,30 L22,20 L32,20 M96,20 L106,20 L106,30 M22,90 L22,100 L32,100 M106,90 L106,100 L96,100" fill="none"/>', "none", 7)
    + '<path d="M22,30 L22,20 L32,20 M96,20 L106,20 L106,30 M22,90 L22,100 L32,100 M106,90 L106,100 L96,100" fill="none" stroke="url(#M)" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>'
    + _b4_bullet(30, 46, 120, 0.8) + _b4_bullet(100, 78, -60, 0.8)
    + zap("M48,26 Q64,18 80,26", 1.6, 4))

V2["klaxon_q"] = (
    # Siren Pulse: a heavy siren horn blasting sound waves down a line.
    ink('<path d="M24,82 L32,82 L36,100 L20,100 Z"/>', "url(#Md)", 2.6)
    + two_tone("M14,52 L40,52 L40,80 L14,80 Z", "url(#P)", 3.2, 68, True)
    + two_tone("M40,56 L72,32 L72,98 L40,76 Z", "url(#M)", 3.2, 66, True)
    + ink('<ellipse cx="73" cy="65" rx="8" ry="34"/>', "url(#Md)", 3)
    + ink('<ellipse cx="74" cy="65" rx="4" ry="26"/>', "#0A0E18", 2)
    + spec("M17,55 L37,55", 1.6, 0.7) + spec("M43,57 L69,37", 1.8, 0.75)
    + rivets([(20, 66), (34, 66)])
    + zap("M86,48 Q92,65 86,82", 2.2, 5.5)
    + zap("M98,38 Q107,65 98,90", 2, 5)
    + zap("M110,30 Q120,60 112,84", 1.6, 4))

V2["klaxon_w"] = (
    # Red Light: a braced riot plate with a red stop-lamp in its face, rounds denting it.
    two_tone("M30,20 L98,20 L98,86 Q64,112 30,86 Z", "url(#P)", 3.6)
    + ink('<path d="M30,20 L98,20 L98,30 L30,30 Z"/>', "url(#M)", 2.6)
    + spec("M34,34 L34,84", 2, 0.65) + spec("M33,23 L95,23", 1.4, 0.8)
    + rim("M95,36 L95,84", 2, 0.55)
    + ink('<circle cx="64" cy="62" r="20"/>', "url(#M)", 3.2)
    + ink('<circle cx="64" cy="62" r="13"/>', "#0A0E18", 2.4)
    + glow('<circle cx="64" cy="62" r="11" fill="url(#E)"/>')
    + spec("M50,56 A15,15 0 0 1 58,47", 1.8, 0.8)
    + ''.join(ink(f'<circle cx="{x}" cy="{y}" r="4"/>', "#1A1F2E", 2) + spec(f"M{x - 2},{y - 2} L{x},{y - 3}", 1, 0.6) for x, y in ((40, 40), (86, 46), (46, 88)))
    + rivets([(38, 25), (64, 25), (90, 25)], 1.8)
    + zap("M16,46 L24,50 M16,62 L25,62 M112,46 L104,50 M112,62 L103,62", 1.6, 4))


# Polish pass helpers: klaxon_e
def _b4_limb(d, w=12):
    """A chunky painted limb along a bent path: ink edge, paint, a lit stripe."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 6}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="url(#P)" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w * 0.18:.1f}" stroke-linecap="round" stroke-linejoin="round" opacity="0.45" transform="translate(-{w * 0.22:.1f},-{w * 0.22:.1f})"/>')


V2["klaxon_e"] = (
    # All Hands: Klaxon as the alarm-sign runner, bowling shoulder-first into a charge, a taunt blaring ahead.
    _b4_streaks([(14, 40, 30, 40), (14, 56, 24, 56), (18, 72, 30, 72)])
    + _b4_limb("M52,68 L36,82 L20,82", 13)
    + _b4_limb("M70,44 L56,62 L36,56", 11)
    + _b4_limb("M52,68 L70,46", 20)
    + _b4_limb("M54,70 L70,84 L66,104", 13)
    + _b4_limb("M74,46 L88,60 L98,50", 11)
    + _b4_sphere(84, 28, 11, "url(#P)", 3)
    + two_tone("M62,36 Q74,26 88,40 L84,52 Q72,46 64,52 Z", "url(#M)", 3, 76)
    + spec("M66,36 Q74,30 84,38", 1.6, 0.8)
    + zap("M100,30 L106,36 M104,50 L114,50 M100,66 L108,72", 2.2, 5.5)
    + glow('<path d="M105,8 L115,8 L112,26 L108,26 Z" fill="#FFFFFF" stroke="ACC" stroke-width="2" stroke-linejoin="round"/>'
           '<circle cx="110" cy="33" r="3" fill="#FFFFFF" stroke="ACC" stroke-width="2"/>'))

V2["klaxon_r"] = (
    # Red Alert: a spinning alarm beacon on the deck, red sweeps throwing a ring across the ground.
    _b4_ground(64, 94, 50, 13, "url(#Pd)")
    + zap("M20,100 A46,11 0 0 0 108,100", 1.6, 4)
    + glow('<path d="M64,48 L16,34 L16,50 Z" fill="ACC" opacity="0.28"/><path d="M64,48 L112,36 L112,52 Z" fill="ACC" opacity="0.28"/>')
    + ink('<path d="M38,96 L44,80 L84,80 L90,96 Q64,102 38,96 Z"/>', "url(#M)", 3)
    + spec("M42,92 L47,83", 1.6, 0.7)
    + ink('<rect x="40" y="70" width="48" height="12" rx="4"/>', "url(#Md)", 3)
    + ink('<path d="M46,70 Q46,30 64,30 Q82,30 82,70 Z"/>', "url(#Gl)", 3.2)
    + glow('<path d="M52,68 Q52,40 64,40 Q76,40 76,68 Z" fill="url(#E)" opacity="0.95"/>')
    + ink('<path d="M58,68 L58,46 L70,46 L70,68 Z"/>', "url(#M)", 2.2)
    + spec("M50,62 Q50,38 62,34", 2, 0.85)
    + ink('<rect x="59" y="22" width="10" height="9" rx="2"/>', "url(#M)", 2.4)
    + lines("M30,104 L36,96 M98,104 L92,96", 2.4, 0.5))


# ---------------------------------------------------------------- Lagrange (Halcyon station-keeper tank)
def _b4_torus(cx, cy, rx, ry, half="all", w=9, mat="url(#M)"):
    """A thick ring seen at an angle; half = back (top arc), front (bottom arc) or all."""
    if half == "back":
        d = f"M{cx - rx},{cy} A{rx},{ry} 0 0 1 {cx + rx},{cy}"
    elif half == "front":
        d = f"M{cx - rx},{cy} A{rx},{ry} 0 0 0 {cx + rx},{cy}"
    else:
        d = f"M{cx - rx},{cy} A{rx},{ry} 0 1 1 {cx + rx},{cy} A{rx},{ry} 0 1 1 {cx - rx},{cy}"
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 5}" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="{mat}" stroke-width="{w}" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="1.4" stroke-linecap="round" opacity="0.4" transform="translate(0,-{w * 0.28:.1f})"/>')


def _b4_capsule(x, y, rot=0, s=1.0):
    """A station module in flight, nose to the right before rotation."""
    el = (ink('<path d="M-22,-8 L-30,-12 L-30,12 L-22,8 Z"/>', "url(#Md)", 2.6 / s)
          + two_tone("M-22,-12 L12,-12 Q24,-12 26,0 Q24,12 12,12 L-22,12 Z", "url(#P)", 3 / s, 2, True)
          + ink('<rect x="-12" y="-15" width="8" height="30" rx="2"/>', "url(#M)", 2.2 / s)
          + spec("M-20,-9 L12,-9", 1.6 / s, 0.75)
          + lamp(14, 0, 3.2))
    return f'<g transform="translate({x},{y}) rotate({rot}) scale({s})">{el}</g>'


_B4_JAW = "M-14,-13 L6,-13 L15,0 L6,13 L-14,13 L-7,0 Z"

V2["lagrange_passive"] = (
    # Station Keeping: Lagrange's station holding its point, a heavy ring around a lit hub.
    _b4_torus(64, 66, 44, 15, "back", 9)
    + ink('<rect x="59" y="22" width="10" height="24" rx="2"/>', "url(#M)", 2.6)
    + ink('<rect x="52" y="74" width="24" height="26" rx="3"/>', "url(#Md)", 2.8)
    + spec("M55,78 L55,96", 1.4, 0.5)
    + _b4_sphere(64, 62, 20, "url(#P)", 3.4)
    + ink('<rect x="50" y="58" width="28" height="8" rx="3"/>', "url(#M)", 2.4)
    + _b4_torus(64, 66, 44, 15, "front", 9)
    + rivets([(30, 75), (98, 75), (64, 81)], 2.2)
    + lamp(64, 21, 4) + lamp(64, 62, 3.2)
    + zap("M14,58 L20,62 M114,58 L108,62", 1.8, 4.5))

V2["lagrange_q"] = (
    # Lock Point: three clamp jaws slam in from every side onto one locked point.
    _b4_ground(64, 88, 44, 13, "url(#Pd)")
    + zap("M26,92 A40,10 0 0 0 102,92", 1.4, 3.5)
    + _b4_sphere(64, 64, 13, "url(#Md)", 3)
    + lamp(64, 64, 5)
    + f'<g transform="translate(30,64)">{two_tone(_B4_JAW, "url(#P)", 3, 0, True)}{spec("M-11,-10 L5,-10", 1.4, 0.7)}</g>'
    + f'<g transform="translate(98,64) rotate(180)">{two_tone(_B4_JAW, "url(#P)", 3, 0, True)}</g>'
    + f'<g transform="translate(64,28) rotate(90)">{two_tone(_B4_JAW, "url(#P)", 3, 0, True)}{spec("M-11,10 L5,10", 1.4, 0.6)}</g>'
    + zap("M46,64 L50,64 M78,64 L82,64 M64,44 L64,48", 2, 5))

V2["lagrange_w"] = (
    # Co-Orbit: Lagrange's station and a shielded ally share one orbit, bound across any distance.
    glow('<ellipse cx="64" cy="64" rx="50" ry="22" transform="rotate(-28 64 64)" fill="none" stroke="ACC" stroke-width="5" opacity="0.4"/>'
         '<ellipse cx="64" cy="64" rx="50" ry="22" transform="rotate(-28 64 64)" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-dasharray="7 5"/>')
    + _b4_sphere(32, 34, 13, "url(#M)", 3)
    + ink('<rect x="14" y="30" width="10" height="8" rx="2"/><rect x="40" y="30" width="10" height="8" rx="2"/>', "url(#Md)", 2)
    + lamp(32, 34, 3)
    + T(two_tone("M64,24 L94,34 L92,64 Q88,88 64,102 Q40,88 36,64 L34,34 Z", "url(#P)", 3.4)
        + spec("M38,37 L62,28", 1.8, 0.75) + rim("M90,40 L89,64", 2, 0.55)
        + ink('<circle cx="64" cy="60" r="10"/>', "url(#M)", 2.6) + lamp(64, 60, 4), 10, 6, 0, 0.72))

V2["lagrange_e"] = (
    # Mooring Line: a buoy left behind, its taut line reeling Lagrange into a clamped enemy.
    T(buoy(light=True, mast=True), -28, 8, 0, 0.74)
    + ink('<path d="M48,48 L88,40" fill="none"/>', "none", 7)
    + '<path d="M48,48 L88,40" fill="none" stroke="url(#M)" stroke-width="3.2"/>'
    + zap("M50,47 L86,41", 1.2, 4)
    + _b4_chev(68, 44, -11, 0.7)
    + ink('<circle cx="96" cy="38" r="14"/>', "url(#M)", 3.2)
    + ink('<circle cx="96" cy="38" r="8"/>', "url(#P)", 2.6)
    + ink('<path d="M84,26 L80,20 M108,26 L112,20 M84,50 L80,56 M108,50 L112,56"/>', "none", 4)
    + '<path d="M84,26 L80,20 M108,26 L112,20 M84,50 L80,56 M108,50 L112,56" stroke="url(#M)" stroke-width="2.4"/>'
    + spec("M86,32 A12,12 0 0 1 92,26", 1.6, 0.8)
    + lamp(96, 38, 3))

V2["lagrange_r"] = (
    # Transfer Orbit: the station flung on a long transfer arc, landing in a knock-up ring.
    _b4_ground(70, 84, 30, 9, "url(#Pd)")
    + zap("M42,86 A28,8 0 0 0 98,86", 1.6, 4)
    + glow('<path d="M16,98 Q40,-14 80,72" fill="none" stroke="ACC" stroke-width="5" opacity="0.35"/>'
           '<path d="M16,98 Q40,-14 80,72" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="6 5"/>')
    + _b4_capsule(58, 38, 22, 0.8)
    + zap("M54,76 L50,66 M86,76 L90,66 M70,72 L70,62", 1.8, 4.5)
    + ink('<circle cx="16" cy="98" r="6"/>', "url(#M)", 2.6))


# ---------------------------------------------------------------- Lodestar (Halcyon enchanter, the fixed star)
def _b4_bigstar(cx, cy, r1, r2, s_w=3.2):
    """A solid four-point star in class paint, lit on the upper left facets."""
    d = _b4_star4(cx, cy, r1, r2)
    c = uid("b4")
    return (ink(f'<path d="{d}"/>', "url(#P)", s_w)
            + f'<clipPath id="{c}"><path d="{d}"/></clipPath>'
            + f'<g clip-path="url(#{c})" fill="#151A28" opacity="0.5"><path d="M{cx},{cy} L{cx + 40},{cy - 40} L{cx + 40},{cy + 40} L{cx - 40},{cy + 40} Z"/></g>'
            + f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{s_w}" stroke-linejoin="round"/>'
            + spec(f"M{cx - r2 * 0.9},{cy - r2 * 0.9} L{cx},{cy - r1 + 3}", 1.6, 0.8)
            + spec(f"M{cx - r2 * 0.9},{cy - r2 * 0.9} L{cx - r1 + 3},{cy}", 1.6, 0.6))


V2["lodestar_passive"] = (
    # True North: a steel compass, its needle swung hard to a lit north point.
    ink('<circle cx="64" cy="66" r="40"/>', "url(#M)", 3.4)
    + ink('<circle cx="64" cy="66" r="31"/>', "#0E1322", 2.6)
    + ''.join(f'<rect x="62" y="37" width="4" height="7" fill="url(#M)" transform="rotate({a} 64 66)"/>' for a in range(0, 360, 45))
    + two_tone("M64,32 L73,66 L64,100 L55,66 Z", "url(#M)", 3, 64)
    + ink('<path d="M64,32 L73,66 L55,66 Z"/>', "url(#Pe)", 2.8)
    + ink('<circle cx="64" cy="66" r="5"/>', "url(#M)", 2.2)
    + spec("M30,58 A34,34 0 0 1 50,32", 2, 0.75) + rim("M100,74 A36,36 0 0 1 86,98", 2, 0.55)
    + ink('<rect x="58" y="16" width="12" height="10" rx="3"/>', "url(#M)", 2.6)
    + glow(f'<path d="{_b4_star4(64, 30, 9, 3)}" fill="#FFFFFF" stroke="ACC" stroke-width="1.5"/>')
    + zap("M22,92 L30,86 M106,92 L98,86", 1.8, 4.5))

V2["lodestar_q"] = (
    # Starline: a hard four-point star thrown down a line, streaking light behind it.
    zap("M16,100 L62,56", 2, 6)
    + _b4_streaks([(22, 78, 42, 60), (40, 104, 58, 86)], 4)
    + _b4_bigstar(76, 46, 32, 10)
    + lamp(76, 46, 4.5))

V2["lodestar_w"] = (
    # Guiding Link: a star-capped reel paying a glowing line out to an ally, ready to wind them in.
    ink('<rect x="22" y="78" width="40" height="10" rx="3"/>', "url(#Md)", 2.8)
    + ink('<rect x="22" y="40" width="10" height="44" rx="3"/><rect x="52" y="40" width="10" height="44" rx="3"/>', "url(#M)", 2.8)
    + two_tone("M30,48 L54,48 L54,74 L30,74 Z", "url(#C)", 3, 42)
    + lines("M30,54 L54,54 M30,60 L54,60 M30,66 L54,66", 1.4, 0.55)
    + spec("M24,44 L24,80", 1.4, 0.7)
    + _b4_bigstar(42, 30, 12, 4, 2.6)
    + zap("M54,56 Q76,60 88,52", 2, 5)
    + _b4_helmet(96, 46, 0.95)
    + zap("M84,72 Q96,80 108,72", 1.4, 3.5))

V2["lodestar_e"] = (
    # Polaris Ward: a star-crested shield; the chains on the ally burst off it.
    two_tone("M64,18 L96,30 L94,64 Q90,90 64,106 Q38,90 34,64 L32,30 Z", "url(#M)", 3.6)
    + ink('<path d="M64,26 L88,35 L87,63 Q83,84 64,97 Q45,84 41,63 L40,35 Z"/>', "url(#P)", 2.6)
    + spec("M36,34 L62,23", 2, 0.8) + rim("M92,36 L91,64", 2, 0.55)
    + glow(f'<path d="{_b4_star4(64, 60, 20, 6)}" fill="#FFFFFF" stroke="ACC" stroke-width="2.5"/>')
    + ''.join(f'<g transform="translate({x},{y}) rotate({r})">' + ink('<rect x="-7" y="-4.5" width="14" height="9" rx="4.5" fill="none"/>', "none", 6)
              + '<rect x="-7" y="-4.5" width="14" height="9" rx="4.5" fill="none" stroke="url(#M)" stroke-width="3"/></g>'
              for x, y, r in ((22, 44, -30), (16, 58, 20), (106, 44, 30), (112, 58, -20)))
    + zap("M26,32 L30,36 M102,32 L98,36", 1.6, 4))

V2["lodestar_r"] = (
    # North Star: a star beacon staked into the ground; the team rushes in along the ground to it.
    _b4_ground(64, 92, 48, 14, "url(#Pd)")
    + zap("M20,96 A44,11 0 0 0 108,96", 1.6, 4)
    + ''.join(f'<g transform="translate({x},{y}) scale(1,0.5) rotate({r})">{_b4_chev(0, 0, 0, 0.75)}</g>' for x, y, r in ((30, 92, 0), (98, 88, 180), (64, 104, 270)))
    + ink('<path d="M60,94 L68,94 L66,52 L62,52 Z"/>', "url(#M)", 2.6)
    + ink('<rect x="54" y="50" width="20" height="8" rx="3"/>', "url(#Md)", 2.4)
    + _b4_bigstar(64, 32, 24, 7)
    + lamp(64, 32, 5)
    + _b4_rays(64, 32, 28, 36, (-135, -45, 180, 0)))


# ---------------------------------------------------------------- Lumen (Halcyon medical drone AI)
def _b4_hex(cx, cy, r, mat="url(#P)", w=2.4):
    """A hex nanite: painted hex cell with a lit top edge."""
    return (ink(hexa(cx, cy, r), mat, w)
            + spec(f"M{cx - r * 0.85},{cy - r * 0.25} L{cx - r * 0.5},{cy - r * 0.75}", 1.2, 0.7))


_B4_PLUS = "M-9,-28 L9,-28 L9,-9 L28,-9 L28,9 L9,9 L9,28 L-9,28 L-9,9 L-28,9 L-28,-9 L-9,-9 Z"

V2["lumen_passive"] = (
    # Triage Protocol: Lumen's medical drone shedding healing nanites on every cast.
    T(drone(), 0, 4, 0, 0.82)
    + sym("plus", 64, 30, 0.7)
    + _b4_hex(24, 94, 6) + _b4_hex(104, 94, 6) + _b4_hex(36, 108, 4.5, "url(#W)") + _b4_hex(92, 108, 4.5, "url(#W)")
    + zap("M32,90 L40,84 M96,90 L88,84", 1.4, 3.5))

V2["lumen_q"] = (
    # Glint: a prism shard flung down a line, a hard glint flashing off its tip.
    _b4_streaks([(16, 88, 28, 80), (24, 104, 38, 94), (36, 112, 46, 106)], 4)
    + T(crystal("url(#Gl)", core=False, shape="shard"), -8, 4, 52, 0.74)
    + glow(f'<path d="{_b4_star4(88, 38, 22, 4)}" fill="#FFFFFF" stroke="ACC" stroke-width="2"/>')
    + glow('<circle cx="88" cy="38" r="5" fill="url(#E)"/>'))

V2["lumen_w"] = (
    # Nanite Mend: a swarm of hex nanites pouring into a solid medical cross.
    f'<g transform="translate(70,70)">{two_tone(_B4_PLUS, "url(#W)", 3.4, 0)}'
    + spec("M-25,-6 L-11,-6 M-6,-25 L-6,-11", 1.8, 0.8) + rim("M25,6 L25,8 M6,25 L8,25", 2, 0.5) + '</g>'
    + glow('<path d="M64,64 L76,64 M70,58 L70,70" stroke="ACC" stroke-width="5" stroke-linecap="round" fill="none"/>'
           '<path d="M64,64 L76,64 M70,58 L70,70" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" fill="none"/>')
    + zap("M20,22 Q30,36 42,40", 1.4, 4)
    + _b4_hex(22, 20, 7) + _b4_hex(38, 32, 6) + _b4_hex(20, 44, 5.5) + _b4_hex(46, 18, 5))

V2["lumen_e"] = (
    # Halo Field: a lit halo ring settling over a guarded ally's shield.
    T(plate("heater", "url(#P)") + ink('<circle cx="64" cy="62" r="12"/>', "url(#M)", 3) + lamp(64, 62, 4.5), 0, 14, 0, 0.7)
    + glow('<ellipse cx="64" cy="28" rx="36" ry="10" fill="none" stroke="ACC" stroke-width="9" opacity="0.35"/>')
    + halo(34, 10, 28, "url(#M)")
    + zap("M30,28 A34,9 0 0 0 98,28", 1.6, 3.5)
    + zap("M30,46 L26,56 M98,46 L102,56", 1.6, 4))

V2["lumen_r"] = (
    # Mass Reboot: a heavy reboot button punched in, its power mark lit, healing sparks thrown out.
    _b4_ground(64, 84, 40, 13, "url(#Md)")
    + ink('<path d="M28,70 L28,82 Q64,98 100,82 L100,70 Z"/>', "url(#M)", 3)
    + ink('<ellipse cx="64" cy="70" rx="36" ry="12"/>', "url(#M)", 3)
    + two_tone("M34,62 Q34,40 64,40 Q94,40 94,62 Q94,74 64,76 Q34,74 34,62 Z", "url(#P)", 3.2, 64)
    + spec("M38,58 Q40,44 60,43", 2, 0.75)
    + glow('<path d="M54,50 A12,8 0 1 0 74,50" fill="none" stroke="ACC" stroke-width="7" opacity="0.5" stroke-linecap="round"/>'
           '<path d="M54,50 A12,8 0 1 0 74,50 M64,42 L64,56" fill="none" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round"/>')
    + sym("plus", 22, 34, 0.6) + sym("plus", 106, 34, 0.6) + sym("plus", 64, 20, 0.5))


# ---------------------------------------------------------------- Magnetar (Kestrel control mage, the collapsed star)
_B4_HORSE = "M84,30 L52,30 A30,30 0 0 0 52,90 L84,90 L84,74 L52,74 A14,14 0 0 1 52,46 L84,46 Z"


def _b4_horseshoe():
    """A horseshoe magnet, opening to the right: class paint body, steel pole caps."""
    return (two_tone(_B4_HORSE, "url(#P)", 3.4, 60, True)
            + ink('<rect x="72" y="30" width="16" height="16" rx="2"/><rect x="72" y="74" width="16" height="16" rx="2"/>', "url(#M)", 3)
            + spec("M50,33.5 L70,33.5 M26,58 A27,27 0 0 1 42,35", 1.8, 0.75)
            + spec("M75,33 L85,33 M75,77 L85,77", 1.4, 0.8))


def _b4_nut(x, y, r=7, rot=0):
    return (f'<g transform="rotate({rot} {x} {y})">' + ink(hexa(x, y, r), "url(#M)", 2.4)
            + ink(f'<circle cx="{x}" cy="{y}" r="{r * 0.4:.1f}"/>', "#0A0E18", 1.6)
            + spec(f"M{x - r * 0.85},{y - r * 0.2} L{x - r * 0.45},{y - r * 0.8}", 1.2, 0.8) + '</g>')


V2["magnetar_passive"] = (
    # Flux: a copper field coil charging four stack lamps; at four it snaps the target in.
    T(coil(64, 64, 36, 56, 6), 0, 10, 90)
    + ink('<rect x="22" y="66" width="10" height="16" rx="2"/><rect x="96" y="66" width="10" height="16" rx="2"/>', "url(#M)", 2.4)
    + ''.join(ink(f'<circle cx="{x}" cy="{y}" r="7"/>', "url(#Md)", 2.4) for x, y in ((34, 42), (54, 32), (74, 32), (94, 42)))
    + lamp(34, 42, 3.4) + lamp(54, 32, 3.4) + lamp(74, 32, 3.4) + lamp(94, 42, 4.5)
    + zap("M44,102 Q64,110 84,102", 1.8, 4.5))

V2["magnetar_q"] = (
    # Field Line: a bar-magnet bolt shot down a lane, leaving a charged slowing line on the ground.
    f'<g transform="rotate(-24 64 64)">'
    + ink('<rect x="6" y="66" width="74" height="18" rx="9"/>', "url(#Pd)", 3)
    + _b4_zap("M16,75 L74,75", 2, 6)
    + zap("M20,66 Q28,50 36,66 M42,66 Q50,50 58,66", 1.6, 4)
    + two_tone("M74,50 L96,50 L96,82 L74,82 Z", "url(#M)", 3.2, 66, True)
    + two_tone("M96,50 L112,50 Q124,66 112,82 L96,82 Z", "url(#P)", 3.2, 66, True)
    + spec("M77,54 L110,54", 1.8, 0.8)
    + lines("M96,52 L96,80", 2, 0.8)
    + '</g>')

V2["magnetar_w"] = (
    # Repulse: a pole emitter slammed down, heavy push plates and a shock ring hurling divers away.
    _b4_ground(64, 88, 46, 13, "url(#Pd)")
    + zap("M22,92 A42,10 0 0 0 106,92", 1.6, 4)
    + glow('<path d="M40,30 A30,30 0 0 0 40,82 M88,30 A30,30 0 0 1 88,82" fill="none" stroke="ACC" stroke-width="6" opacity="0.4"/>'
           '<path d="M40,30 A30,30 0 0 0 40,82 M88,30 A30,30 0 0 1 88,82" fill="none" stroke="#FFFFFF" stroke-width="2"/>')
    + ink('<path d="M44,90 L48,74 L80,74 L84,90 Q64,96 44,90 Z"/>', "url(#M)", 3)
    + _b4_sphere(64, 58, 17, "url(#P)", 3.2)
    + lamp(64, 58, 4.5)
    + f'<g transform="translate(22,56) rotate(180) scale(1.25)">{two_tone("M-10,-12 L4,0 L-10,12 L-4,0 Z", "url(#Pe)", 2.4, 0, True)}</g>'
    + f'<g transform="translate(106,56) scale(1.25)">{two_tone("M-10,-12 L4,0 L-10,12 L-4,0 Z", "url(#Pe)", 2.4, 0, True)}</g>')

V2["magnetar_e"] = (
    # Attract: a big horseshoe magnet dragging loose hardware in along its field lines.
    T(_b4_horseshoe(), -12, -6, 0, 1.0)
    + zap("M78,48 Q90,34 104,36 M78,72 Q92,86 104,80 M80,60 L100,60", 1.4, 3.5)
    + _b4_nut(106, 34, 7, 10) + _b4_nut(104, 60, 8, 30) + _b4_nut(104, 82, 6.5, 0)
    + _b4_streaks([(112, 22, 116, 18)], 3))

V2["magnetar_r"] = (
    # Neutron Core: a crushed star with burning seams, polar jets and a ring of matter being pulled in.
    _b4_zap("M64,20 L64,38 M64,86 L64,106", 2.4, 6)
    + _b4_torus(64, 64, 46, 13, "back", 7, "url(#P)")
    + _b4_sphere(64, 62, 22, "url(#Md)", 3.4)
    + zap("M50,52 L58,58 L54,66 L62,72 M70,48 L66,58 L74,62 M76,72 L70,76", 1.4, 3.5)
    + lamp(64, 62, 3.5)
    + _b4_torus(64, 64, 46, 13, "front", 7, "url(#P)")
    + _b4_nut(20, 36, 5, 0) + _b4_nut(108, 40, 5, 20))


# ---------------------------------------------------------------- Meridian (Halcyon chief cartographer)
def _b4_post(x, top, bot, mat="url(#M)"):
    """A fence post: a steel post with a painted cap and a lamp."""
    return (ink(f'<path d="M{x - 6},{bot} L{x - 5},{top} L{x + 5},{top} L{x + 6},{bot} Z"/>', mat, 3)
            + ink(f'<rect x="{x - 8}" y="{top - 8}" width="16" height="10" rx="3"/>', "url(#P)", 2.6)
            + ink(f'<rect x="{x - 9}" y="{bot - 4}" width="18" height="7" rx="2"/>', "url(#Md)", 2.4)
            + spec(f"M{x - 3},{top + 4} L{x - 3},{bot - 6}", 1.4, 0.7))


V2["meridian_passive"] = (
    # Mapped: Meridian's folded chart, a glowing route drawn across its panels to a pin.
    ink('<path d="M22,30 L48,22 L48,98 L22,106 Z"/>', "url(#W)", 3)
    + ink('<path d="M48,22 L80,30 L80,106 L48,98 Z"/>', "url(#W)", 3)
    + '<path d="M48,22 L80,30 L80,106 L48,98 Z" fill="#151A28" opacity="0.4"/>'
    + ink('<path d="M80,30 L106,22 L106,98 L80,106 Z"/>', "url(#W)", 3)
    + lines("M26,50 L44,45 M26,70 L44,65 M84,46 L102,40 M84,80 L102,74", 1.4, 0.35)
    + spec("M25,34 L45,28", 1.4, 0.8) + spec("M83,34 L103,28", 1.4, 0.8)
    + glow('<path d="M28,92 Q40,60 58,72 Q76,84 92,50" fill="none" stroke="ACC" stroke-width="6" opacity="0.5" stroke-linecap="round"/>'
           '<path d="M28,92 Q40,60 58,72 Q76,84 92,50" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-dasharray="6 5" stroke-linecap="round"/>')
    + ink('<path d="M92,48 Q82,38 82,30 Q82,20 92,20 Q102,20 102,30 Q102,38 92,48 Z"/>', "url(#P)", 2.8)
    + spec("M86,28 Q87,24 91,23", 1.4, 0.8)
    + lamp(92, 30, 3))

V2["meridian_q"] = (
    # Draw Route: a heavy drafting stylus inking a glowing route along the ground.
    _b4_ground(44, 90, 32, 9, "url(#Pd)")
    + glow('<path d="M14,96 Q30,80 46,80" fill="none" stroke="ACC" stroke-width="7" opacity="0.5" stroke-linecap="round"/>'
           '<path d="M14,96 Q30,80 46,80" fill="none" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round"/>')
    + f'<g transform="rotate(45 74 52)">'
    + ink('<path d="M68,82 L74,98 L80,82 Z"/>', "url(#M)", 2.6)
    + ink('<rect x="66" y="70" width="16" height="13" rx="2"/>', "url(#Md)", 2.6)
    + two_tone("M64,16 Q64,10 70,10 L78,10 Q84,10 84,16 L84,70 L64,70 Z", "url(#P)", 3.2, 75)
    + ink('<rect x="62" y="34" width="24" height="10" rx="3"/>', "url(#M)", 2.4)
    + spec("M68,14 L68,66", 1.8, 0.75)
    + '</g>'
    + lamp(46, 80, 3.2))

V2["meridian_w"] = (
    # Waypoint: a survey stake flagged into the ground, the blink-out shockwave ringing from it.
    _b4_ground(58, 86, 40, 12, "url(#Pd)")
    + zap("M22,88 A36,10 0 0 0 94,88", 1.6, 4)
    + glow('<path d="M14,64 Q24,56 34,62" fill="none" stroke="ACC" stroke-width="5" opacity="0.5" stroke-linecap="round"/>'
           '<path d="M14,64 Q24,56 34,62" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="5 4" stroke-linecap="round"/>')
    + ink('<path d="M55,88 L61,88 L60,22 L56,22 Z"/>', "url(#M)", 2.6)
    + two_tone("M60,24 L96,32 L86,44 L96,56 L60,52 Z", "url(#P)", 3, 40, True)
    + spec("M63,28 L90,34", 1.6, 0.75)
    + ink('<circle cx="58" cy="20" r="5"/>', "url(#M)", 2.2)
    + lamp(58, 86, 4)
    + zap("M36,74 L30,66 M80,74 L86,66", 1.6, 4))

V2["meridian_e"] = (
    # Fence: three survey posts strung with charged lines; a dash breaks against it.
    ink('<path d="M14,86 L102,86 L96,94 L20,94 Z"/>', "url(#Md)", 2.6)
    + _b4_zap("M26,44 L96,44 M26,64 L96,64", 2.2, 6)
    + _b4_post(26, 34, 88) + _b4_post(61, 34, 88) + _b4_post(96, 34, 88)
    + lamp(26, 30, 2.8) + lamp(61, 30, 2.8) + lamp(96, 30, 2.8)
    + _b4_streaks([(106, 54, 114, 54)], 4)
    + zap("M100,46 L108,40 M100,62 L108,68 M102,54 L104,54.5", 1.6, 4))

V2["meridian_r"] = (
    # Prime Meridian: a world globe with one great line burned pole to pole across it.
    ink('<path d="M50,108 L78,108 L72,98 L56,98 Z"/>', "url(#Md)", 3)
    + ink('<rect x="60" y="88" width="8" height="12"/>', "url(#M)", 2.4)
    + _b4_sphere(64, 56, 32, "url(#P)", 3.4)
    + lines("M34,46 Q64,40 94,46 M33,62 Q64,68 95,62 M40,78 Q64,84 88,78", 1.6, 0.45)
    + _b4_zap("M64,24 L64,88", 2.6, 7)
    + '<path d="M64,14 A42,42 0 0 0 64,98" fill="none" stroke="#05070D" stroke-width="10"/>'
    + '<path d="M64,14 A42,42 0 0 0 64,98" fill="none" stroke="url(#M)" stroke-width="5.5"/>'
    + ink('<circle cx="64" cy="18" r="4"/>', "url(#M)", 2))


# ---------------------------------------------------------------- Mirage (Drifter decoy enchanter, heat shimmer)
def _b4_sliced(el, y0, y1, n, offs):
    """Cut a drawing into n horizontal bands, each shifted sideways (a heat-shimmer fade)."""
    out = ""
    h = (y1 - y0) / n
    for i in range(n):
        c = uid("b4")
        out += (f'<clipPath id="{c}"><rect x="-20" y="{y0 + i * h + 1:.1f}" width="170" height="{h - 2:.1f}"/></clipPath>'
                f'<g clip-path="url(#{c})"><g transform="translate({offs[i % len(offs)]},0)">{el}</g></g>')
    return out


def _b4_ghost(cx, cy, s=1.0):
    """A glass decoy bust: see-through body with a glowing outline."""
    d = "M-24,26 Q-24,2 -8,0 L8,0 Q24,2 24,26 Z M-11,-12 a11,11 0 1 0 22,0 a11,11 0 1 0 -22,0"
    return (f'<g opacity="0.55">{_b4_bust(cx, cy, s, "url(#Gl)")}</g>'
            + f'<g transform="translate({cx},{cy}) scale({s})">{zap(d, 1.6 / s, 4 / s)}</g>')


def _b4_waves(x0, x1, ys, amp=4, w=2):
    d = " ".join(f"M{x0},{y} " + " ".join(f"Q{x0 + (k + 0.5) * (x1 - x0) / 4:.1f},{y - amp if k % 2 == 0 else y + amp} {x0 + (k + 1) * (x1 - x0) / 4:.1f},{y}" for k in range(4)) for y in ys)
    return zap(d, w, 4.5)


V2["mirage_passive"] = (
    # Shimmer: a dying ally slips away as a heat ghost, leaving a glass decoy standing in their place.
    _b4_ground(54, 98, 34, 9, "url(#Pd)")
    + _b4_ghost(52, 64, 1.25)
    + glow('<g opacity="0.75"><circle cx="96" cy="30" r="3" fill="#FFFFFF"/><circle cx="104" cy="44" r="2.2" fill="#FFFFFF"/><circle cx="88" cy="20" r="2" fill="#FFFFFF"/></g>')
    + _b4_waves(80, 110, (60, 72), 3, 1.6))

V2["mirage_q"] = (
    # Heat Haze: an ally's shield wrapped in rippling heat under a hard desert sun.
    T(plate("heater", "url(#P)"), 4, 10, 0, 0.78)
    + _b4_waves(38, 94, (60, 76, 92), 4, 2)
    + _b4_sphere(28, 28, 11, "url(#Pe)", 2.6, 0.3)
    + _b4_rays(28, 28, 15, 21, (-160, -110, -60, 160, 200)))

V2["mirage_w"] = (
    # Double: an ally and a moving glass copy stepping out of them, the copy blaring a taunt.
    _b4_bust(44, 60, 1.05, "url(#P)")
    + _b4_ghost(80, 62, 1.15)
    + _b4_streaks([(14, 96, 22, 96), (16, 84, 22, 84)], 3.5, 0.7)
    + glow('<path d="M76,14 L86,14 L83,32 L79,32 Z" fill="ACC" stroke="#FFFFFF" stroke-width="1.6" stroke-linejoin="round"/><circle cx="81" cy="38" r="3.2" fill="#FFFFFF"/>'))

V2["mirage_e"] = (
    # Heat Fade: Mirage dissolving into shimmering bands, a round passing harmlessly through.
    _b4_sliced(_b4_bust(60, 62, 1.35, "url(#P)"), 18, 100, 6, (0, -6, 4, -3, 7, -5))
    + zap("M14,64 L104,58", 1.4, 4)
    + _b4_bullet(106, 58, 86, 0.75)
    + _b4_streaks([(14, 40, 26, 40), (16, 84, 28, 84)], 3.5, 0.7))

V2["mirage_r"] = (
    # Oasis: a glass heat dome over a pool, allies inside hidden and mended.
    _b4_ground(64, 92, 48, 14, "url(#Pd)")
    + glow('<ellipse cx="64" cy="92" rx="30" ry="7" fill="url(#L)"/>')
    + '<path d="M18,92 Q18,30 64,28 Q110,30 110,92" fill="ACC" opacity="0.14"/>'
    + '<path d="M18,92 Q18,30 64,28 Q110,30 110,92" fill="none" stroke="#05070D" stroke-width="8"/>'
    + '<path d="M18,92 Q18,30 64,28 Q110,30 110,92" fill="none" stroke="url(#Pe)" stroke-width="4"/>'
    + '<path d="M28,90 Q28,48 64,40 Q100,48 100,90" fill="none" stroke="#FFFFFF" stroke-width="1.4" opacity="0.4"/>'
    + spec("M26,70 Q28,42 50,34", 2.6, 0.7)
    + sym("plus", 64, 64, 0.9)
    + _b4_waves(40, 88, (46,), 3, 1.4))


# ---------------------------------------------------------------- Monolith (Kestrel gravity tank, walking station core)
def _b4_rock(x, y, s=1.0, rot=0, mat="url(#W)"):
    el = (ink('<path d="M-10,-1 L-5,-9 L1,-7 L4,-10 L10,-3 L8,5 L1,10 L-4,6 L-9,7 Z"/>', mat, 2.4 / s)
          + '<path d="M1,-7 L0,2 L8,5 M0,2 L-4,6" fill="none" stroke="#05070D" stroke-width="1.2" opacity="0.5"/>'
          + spec("M-8,-2 L-4,-7", 1.4 / s, 0.7))
    return f'<g transform="translate({x},{y}) rotate({rot}) scale({s})">{el}</g>'


def _b4_arm(cx, cy, a0, r0=15, r1=50, turn=120, w0=8, sy=1.0):
    """One painted spiral arm of a vortex, thick at the core end."""
    n = 10
    outer, inner = [], []
    for i in range(n + 1):
        t = i / n
        r = r0 + (r1 - r0) * t
        a = _b4_m.radians(a0 + turn * t)
        w = w0 * (1 - t) + 0.8
        outer.append((cx + (r + w) * _b4_m.cos(a), cy + (r + w) * _b4_m.sin(a) * sy))
        inner.append((cx + (r - w) * _b4_m.cos(a), cy + (r - w) * _b4_m.sin(a) * sy))
    pts = outer + inner[::-1]
    return "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + " Z"


V2["monolith_passive"] = (
    # Dense Core: Monolith's heavy core block, so dense the deck sags around it.
    _b4_ground(64, 98, 46, 12, "url(#Pd)")
    + lines("M22,96 Q64,112 106,96 M30,90 Q64,104 98,90", 1.6, 0.5, "ACC")
    + ink('<path d="M38,30 L64,42 L64,106 L38,94 Z"/>', "url(#P)", 3.2)
    + ink('<path d="M64,42 L90,30 L90,94 L64,106 Z"/>', "url(#Pd)", 3.2)
    + ink('<path d="M64,18 L90,30 L64,42 L38,30 Z"/>', "url(#Pe)", 3.2)
    + spec("M41,34 L41,90", 1.8, 0.6) + spec("M44,30 L63,21", 1.4, 0.8)
    + rim("M87,36 L87,90", 2, 0.5)
    + ink('<rect x="44" y="58" width="14" height="22" rx="2" transform="skewY(25) translate(0,-24)"/>', "#0A0E18", 2.4)
    + lamp(51, 68, 4.5)
    + rivets([(42, 44), (60, 52), (68, 52), (86, 44)], 1.8))

V2["monolith_q"] = (
    # Grav Well: a sunken gravity well in the deck, loose rock sliding down into it.
    ink('<ellipse cx="62" cy="76" rx="48" ry="18"/>', "url(#P)", 3.2)
    + ink('<ellipse cx="62" cy="79" rx="34" ry="12"/>', "url(#Pd)", 2.8)
    + ink('<ellipse cx="62" cy="81" rx="19" ry="6.5"/>', "#0A0E18", 2.6)
    + spec("M18,72 A46,16 0 0 1 48,59", 1.6, 0.6)
    + zap("M44,82 A19,6 0 0 0 80,82", 1.8, 5)
    + _b4_rock(24, 42, 1.0, 10) + _b4_rock(98, 38, 1.1, -20) + _b4_rock(62, 30, 0.85, 40)
    + _b4_streaks([(30, 50, 38, 60), (90, 48, 82, 58), (62, 40, 62.5, 50)], 3.2, 0.75))

V2["monolith_w"] = (
    # Mass Shell: a hard shell of hex plates locked around the core, ready to burst.
    _b4_sphere(62, 62, 36, "url(#P)", 3.4, 0.5, False)
    + lines("M62,26 L62,42 L48,50 L48,66 L62,74 L76,66 L76,50 L62,42 M48,50 L32,44 M76,50 L92,44 M48,66 L34,78 M76,66 L90,78 M62,74 L62,98", 2.4, 0.75)
    + glow('<path d="M62,46 L72,52 L72,64 L62,70 L52,64 L52,52 Z" fill="url(#E)"/>')
    + spec("M32,50 A32,32 0 0 1 50,30", 2.2, 0.8)
    + ink(hexa(104, 30, 8), "url(#P)", 2.4) + ink(hexa(20, 30, 6), "url(#P)", 2.2)
    + zap("M94,36 L98,34 M28,34 L24,32", 1.6, 4))

V2["monolith_e"] = (
    # Gravity Hook: a heavy grapple hook flung out on its chain, to drag the catch back.
    ''.join(f'<g transform="translate({x},{y}) rotate(-48)">' + f'<ellipse rx="7" ry="4" fill="none" stroke="{INK}" stroke-width="6"/><ellipse rx="7" ry="4" fill="none" stroke="url(#M)" stroke-width="3"/></g>'
            for x, y in ((18, 84), (27, 74), (36, 64), (45, 54), (54, 44)))
    + f'<circle cx="62" cy="34" r="8" fill="none" stroke="{INK}" stroke-width="9"/><circle cx="62" cy="34" r="8" fill="none" stroke="url(#M)" stroke-width="4.5"/>'
    + f'<path d="M66,42 L74,66 Q80,84 94,78 Q106,72 100,58" fill="none" stroke="{INK}" stroke-width="15" stroke-linecap="round" stroke-linejoin="round"/>'
    + f'<path d="M66,42 L74,66 Q80,84 94,78 Q106,72 100,58" fill="none" stroke="url(#M)" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/>'
    + spec("M67,46 L73,64", 2, 0.8)
    + ink('<path d="M92,60 L102,42 L110,62 Z"/>', "url(#P)", 2.8)
    + zap("M78,58 Q84,72 94,70", 1.4, 4)
    + _b4_chev(30, 104, 180, 0.8) + _b4_streaks([(44, 104, 60, 104)], 3.6))

V2["monolith_r"] = (
    # Singularity: a collapsing vortex, painted arms spiralling into a black core, rubble crushed in.
    ''.join(ink(f'<path d="{_b4_arm(62, 60, a, 16, 50, 130, 8)}"/>', "url(#P)", 2.8) for a in (0, 120, 240))
    + ''.join(spec(f'{_b4_arm(62, 60, a, 18, 46, 90, 1).split(" L")[0]} L' + " L".join(_b4_arm(62, 60, a, 18, 46, 90, 1).split(" L")[1:6]), 1.2, 0.55) for a in (0, 120, 240))
    + ink('<circle cx="62" cy="60" r="15"/>', "#05070D", 3)
    + zap("M47,60 A15,15 0 1 1 62,75", 2, 5)
    + _b4_rock(22, 24, 0.8, 0) + _b4_rock(106, 48, 0.75, 30) + _b4_rock(28, 98, 0.7, 60))


# ---------------------------------------------------------------- Null (Drifter void stalker)
def _b4_portal(cx, cy, rx, ry, dash=False):
    """A void portal seen edge-on: black hole of an ellipse with a steel collar and a lit rim."""
    out = ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/>', "url(#Md)", 3)
    out += ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx * 0.72:.1f}" ry="{ry * 0.72:.1f}"/>', "#05070D", 2)
    if dash:
        out += glow(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx * 0.72:.1f}" ry="{ry * 0.72:.1f}" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="4 4"/>')
    else:
        out += zap(f"M{cx - rx * 0.72:.1f},{cy} A{rx * 0.72:.1f},{ry * 0.72:.1f} 0 1 1 {cx + rx * 0.72:.1f},{cy} A{rx * 0.72:.1f},{ry * 0.72:.1f} 0 1 1 {cx - rx * 0.72:.1f},{cy}", 1.6, 4)
    out += spec(f"M{cx - rx * 0.9:.1f},{cy - ry * 0.3:.1f} A{rx},{ry} 0 0 1 {cx - rx * 0.2:.1f},{cy - ry * 0.95:.1f}", 1.4, 0.6)
    return out


V2["null_passive"] = (
    # Reset: a takedown snaps Null's cooldown ring back around, the void gem relit.
    f'<path d="M64,26 A36,36 0 1 1 28,62" fill="none" stroke="{INK}" stroke-width="17" stroke-linecap="butt"/>'
    + '<path d="M64,26 A36,36 0 1 1 28,62" fill="none" stroke="url(#P)" stroke-width="11"/>'
    + '<path d="M60,22 A40,40 0 0 1 64,21.8" fill="none"/>'
    + spec("M92,40 A32,32 0 0 1 98,70", 1.6, 0.0) + rim("M90,86 A32,32 0 0 1 50,96", 2, 0.55)
    + spec("M66,24 A38,38 0 0 1 98,44", 2, 0.7)
    + ink('<path d="M14,62 L28,44 L42,62 Z"/>', "url(#P)", 3)
    + T(crystal("url(#Gl)", core=True, shape="diamond"), 0, 0, 0, 0.36)
    + ink('<rect x="58" y="16" width="12" height="20" rx="2"/>', "url(#M)", 2.4))

V2["null_q"] = (
    # Blink: Null gone from one void hole and already stepping out of the next, by the target.
    _b4_portal(30, 90, 18, 7, True)
    + zap("M38,80 Q52,52 66,44", 1.4, 4)
    + _b4_portal(80, 82, 28, 9)
    + T(cloak(), 16, -12, 0, 0.5)
    + zap("M58.8,82 A20,6.5 0 0 0 101.2,82", 1.8, 4.5)
    + glow('<path d="M74,40 L78,42 M86,42 L90,40" stroke="ACC" stroke-width="4" stroke-linecap="round" fill="none"/><path d="M74,40 L78,42 M86,42 L90,40" stroke="#FFFFFF" stroke-width="1.8" stroke-linecap="round" fill="none"/>'))

V2["null_w"] = (
    # Void Edge: Null's curved knife, its edge charged with void for the finishing stroke.
    T(blade("curved", edge="M84,14 Q76,30 73,52 L72,80", wide=1.2), -4, 4, 38, 0.92)
    + glow('<circle cx="98" cy="22" r="3" fill="#FFFFFF"/><circle cx="108" cy="38" r="2" fill="#FFFFFF"/><circle cx="84" cy="14" r="2" fill="#FFFFFF"/>')
    + sym("cross", 28, 30, 0.6))


# Polish pass helpers: null_e
def _b4_slash(x0, y0, x1, y1, bulge, th):
    """A tapered crescent slash from (x0,y0) to (x1,y1), bowed by bulge, th thick at its middle."""
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    dx, dy = x1 - x0, y1 - y0
    ln = (dx * dx + dy * dy) ** 0.5
    nx, ny = -dy / ln, dx / ln
    o = (mx + nx * bulge, my + ny * bulge)
    i = (mx + nx * (bulge - th * 2), my + ny * (bulge - th * 2))
    return f"M{x0},{y0} Q{o[0]:.1f},{o[1]:.1f} {x1},{y1} Q{i[0]:.1f},{i[1]:.1f} {x0},{y0} Z"


V2["null_e"] = (
    # Void Cut: three void blades raked out in a cone in front of Null, cutting down whoever follows.
    ink('<path d="M20,66 L104,22 Q124,60 90,102 Z"/>', "url(#Pd)", 3).replace('<g ', '<g opacity="0.75" ', 1)
    + ''.join(two_tone(_b4_slash(*s), "url(#P)", 3, 64, True) for s in ((30, 60, 102, 26, -12, 7.5), (32, 66, 110, 64, -11, 8), (30, 72, 88, 102, -10, 7.5)))
    + zap("M42,54 Q70,34 98,28 M44,65 Q78,58 104,64 M42,77 Q66,86 84,98", 1.8, 4.5)
    + T(crystal("url(#Gl)", core=True, shape="diamond"), -44, 2, 90, 0.28))

V2["null_r"] = (
    # Event Void: a rip torn in space, three void shards circling it, Null diving through.
    ink('<path d="M60,18 L70,34 L64,46 L76,62 L66,78 L72,98 L56,80 L62,64 L50,48 L58,34 Z"/>', "#05070D", 3.2)
    + zap("M60,18 L70,34 L64,46 L76,62 L66,78 L72,98", 1.6, 5)
    + zap("M60,18 L58,34 L50,48 L62,64 L56,80 L72,98", 1.2, 3.5)
    + _b4_shard(30, 40, 0.75, -30, "url(#P)") + _b4_shard(100, 46, 0.75, 30, "url(#P)") + _b4_shard(32, 92, 0.75, 210, "url(#P)")
    + lamp(30, 40, 2.6)
    + T(blade("dagger", guard="bar", wide=1.1), 22, -30, 135, 0.42))


# ---------------------------------------------------------------- Oort (Drifter ice hauler)
V2["oort_passive"] = (
    # Belt: three ice shards riding a tilted orbit around Oort's hauler pod.
    glow('<ellipse cx="64" cy="64" rx="46" ry="16" transform="rotate(-18 64 64)" fill="none" stroke="ACC" stroke-width="4" opacity="0.4"/>'
         '<path d="M18.5,78.5 A46,16 -18 0 1 108,50" fill="none" stroke="#FFFFFF" stroke-width="1.6" stroke-dasharray="6 5"/>')
    + _b4_shard(60, 36, 1.0, 0)
    + _b4_sphere(64, 64, 20, "url(#P)", 3.4)
    + ink('<rect x="46" y="60" width="36" height="9" rx="3"/>', "url(#M)", 2.4)
    + lamp(64, 64, 3.2)
    + glow('<path d="M108,50 A46,16 -18 0 1 18.5,78.5" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-dasharray="6 5"/>')
    + _b4_shard(26, 80, 1.0, -100) + _b4_shard(102, 68, 1.0, 110))

V2["oort_q"] = (
    # Fling Shard: a big ice shard hurled down a line, frost peeling off its tail.
    _b4_streaks([(16, 96, 30, 82), (30, 108, 42, 96)], 4)
    + _b4_shard(68, 58, 2.5, 45)
    + zap("M84,30 L100,22 M96,44 L110,40", 1.6, 4)
    + sym("snow", 28, 58, 0.6))

V2["oort_w"] = (
    # Lend Belt: Oort's shards thrown over to orbit an ally instead.
    _b4_bust(64, 58, 1.1, "url(#P)")
    + glow('<ellipse cx="64" cy="60" rx="44" ry="14" fill="none" stroke="ACC" stroke-width="4" opacity="0.4"/>'
           '<path d="M20,60 A44,14 0 0 0 108,60" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-dasharray="6 5"/>')
    + _b4_shard(22, 60, 0.85, -90) + _b4_shard(64, 76, 0.85, 180) + _b4_shard(104, 58, 0.85, 90)
    + zap("M18,30 Q30,20 44,26", 1.6, 4))

V2["oort_e"] = (
    # Glide: Oort's ice sled skimming forward, a slowing frost trail left on the ground behind.
    ink('<path d="M14,86 Q40,78 80,82 L80,90 Q40,92 14,96 Z"/>', "url(#Gl)", 2.6)
    + lines("M20,90 L26,86 M34,90 L40,86 M48,89 L54,85 M62,88 L68,84", 1.6, 0.7, "#FFFFFF")
    + ink('<path d="M26,76 L92,76 Q108,76 112,64" fill="none"/>', "none", 7)
    + '<path d="M26,76 L92,76 Q108,76 112,64" fill="none" stroke="url(#M)" stroke-width="3.6" stroke-linecap="round"/>'
    + two_tone("M24,52 L88,52 Q104,52 108,64 L104,70 L28,70 Z", "url(#P)", 3.2, 62, True)
    + ink('<rect x="34" y="34" width="38" height="20" rx="3"/>', "url(#M)", 2.8)
    + ink('<path d="M76,52 L80,40 L94,40 L98,52 Z"/>', "url(#Gl)", 2.6)
    + spec("M27,55 L100,55", 1.6, 0.75) + spec("M37,38 L69,38", 1.4, 0.7)
    + lamp(104, 60, 3)
    + _b4_streaks([(14, 48, 22, 48), (14, 62, 18, 62)], 3.5, 0.75)
    + sym("snow", 44, 100, 0.45))

V2["oort_r"] = (
    # Heliopause: the belt flung wide, eight ice shards bristling outward on a ring round Oort.
    glow('<circle cx="62" cy="62" r="33" fill="none" stroke="ACC" stroke-width="5" opacity="0.4"/>'
         '<circle cx="62" cy="62" r="33" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="6 5"/>')
    + ''.join(_b4_shard(62 + 37 * _b4_m.cos(_b4_m.radians(a)), 62 + 37 * _b4_m.sin(_b4_m.radians(a)), 1.0, a + 90)
              for a in (-67.5, -22.5, 22.5, 67.5, 112.5, 157.5, 202.5, 247.5))
    + _b4_sphere(62, 62, 14, "url(#P)", 3.2)
    + ink('<rect x="50" y="58.5" width="24" height="7" rx="3"/>', "url(#M)", 2.2)
    + lamp(62, 62, 3))


# ---------------------------------------------------------------- Orrery (Halcyon enchanter, the wound model)
def _b4_gear(cx, cy, r, n=10, mat="url(#C)", w=3):
    pts = []
    for i in range(n * 4):
        a = 2 * _b4_m.pi * i / (n * 4)
        rr = r if (i % 4) in (0, 1) else r * 0.8
        pts.append(f"{cx + rr * _b4_m.cos(a):.1f},{cy + rr * _b4_m.sin(a):.1f}")
    d = "M" + " L".join(pts) + " Z"
    return (two_tone(d, mat, w, cx + r * 0.15)
            + ink(f'<circle cx="{cx}" cy="{cy}" r="{r * 0.45:.1f}"/>', "url(#Md)", 2.4)
            + spec(f"M{cx - r * 0.7:.1f},{cy - r * 0.2:.1f} A{r * 0.7:.1f},{r * 0.7:.1f} 0 0 1 {cx - r * 0.2:.1f},{cy - r * 0.7:.1f}", 1.4, 0.7))


def _b4_brass(d, w=5):
    """A brass rod or arm along a path."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 4.5}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="#C97A3C" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="#FFD9A8" stroke-width="{w * 0.32:.1f}" stroke-linecap="round" opacity="0.8" transform="translate(-0.6,-0.8)"/>')


V2["orrery_passive"] = (
    # Model: Orrery's brass model, a lit sun on its pillar and a painted world swung out on an arm.
    ink('<path d="M40,108 L88,108 L80,96 L48,96 Z"/>', "url(#Md)", 3)
    + ink('<rect x="59" y="64" width="10" height="34" rx="2"/>', "url(#C)", 2.6)
    + _b4_brass("M64,56 Q90,56 96,40", 4.5)
    + _b4_brass("M64,60 Q36,74 28,62", 4)
    + _b4_sphere(64, 50, 15, "url(#C)", 3)
    + glow('<circle cx="64" cy="50" r="8" fill="url(#E)"/>')
    + _b4_sphere(98, 34, 11, "url(#P)", 3)
    + _b4_sphere(26, 58, 8, "url(#Pe)", 2.6)
    + zap("M44,26 A30,30 0 0 1 82,22", 1.4, 3.5))

V2["orrery_q"] = (
    # Set Orbit: a brass-rimmed shield with a planet swung onto it, circling on its arm.
    two_tone("M64,26 L94,36 L92,64 Q88,88 64,102 Q40,88 36,64 L34,36 Z", "url(#C)", 3.6)
    + ink('<path d="M64,34 L86,41 L85,63 Q82,82 64,93 Q46,82 43,63 L42,41 Z"/>', "url(#P)", 2.6)
    + spec("M38,40 L62,31", 1.8, 0.8) + rim("M90,42 L89,64", 2, 0.5)
    + ink('<circle cx="64" cy="62" r="6"/>', "url(#M)", 2.4)
    + _b4_brass("M64,62 L30,30", 4)
    + _b4_sphere(26, 26, 11, "url(#Pe)", 3)
    + zap("M14,48 A40,40 0 0 0 44,96", 1.6, 4))

V2["orrery_w"] = (
    # Align: every planet snapped into one line and loosed at the nearest enemy.
    _b4_streaks([(14, 98, 22, 92), (30, 108, 40, 100)], 3.5)
    + _b4_brass("M22,104 L66,60", 4)
    + _b4_sphere(32, 92, 9, "url(#Pe)", 2.6)
    + _b4_sphere(50, 74, 11, "url(#P)", 2.8)
    + _b4_sphere(72, 52, 13, "url(#C)", 3)
    + zap("M84,40 L100,26", 2, 5)
    + ink('<circle cx="104" cy="22" r="10" fill="none"/>', "none", 6)
    + zap("M94,22 A10,10 0 1 1 104,32", 1.8, 4.5))

V2["orrery_e"] = (
    # Spin: the brass drive gear wound up, planets whipping round it fast enough to strike.
    _b4_gear(64, 64, 26, 10)
    + lamp(64, 64, 4)
    + zap("M24,44 A42,42 0 0 1 58,22 M104,84 A42,42 0 0 1 70,106", 2, 5)
    + _b4_sphere(64, 22, 10, "url(#P)", 2.8) + _b4_sphere(22, 64, 9, "url(#Pe)", 2.6)
    + _b4_sphere(106, 56, 9, "url(#P)", 2.6)
    + _b4_streaks([(76, 14, 86, 16), (112, 66, 112.5, 76)], 3, 0.7))

V2["orrery_r"] = (
    # Grand Orrery: the full armillary sky, heavy brass rings round a sun, a world on every ring.
    _b4_brass("M18,62 A44,15 -12 0 1 104,44", 7)
    + _b4_brass("M62,18 A44,44 0 1 1 61.9,18", 7.5)
    + _b4_sphere(62, 62, 15, "url(#C)", 3)
    + glow('<circle cx="62" cy="62" r="8.5" fill="url(#E)"/>')
    + _b4_brass("M104,44 A44,15 -12 0 1 18,62", 7)
    + _b4_sphere(104, 44, 10, "url(#P)", 2.8) + _b4_sphere(30, 28, 9, "url(#Pe)", 2.8)
    + _b4_sphere(22, 84, 8, "url(#P)", 2.6) + _b4_sphere(38, 68, 7, "url(#Pe)", 2.4))


# ---------------------------------------------------------------- Parsec (Drifter long-haul jumper)
V2["parsec_passive"] = (
    # Distance: Parsec's plating hardening at the end of a long jump; the farther the arc, the harder the shell.
    _b4_ground(24, 100, 10, 3.5, "url(#Pd)")
    + glow('<path d="M24,98 Q30,24 66,26" fill="none" stroke="ACC" stroke-width="5" opacity="0.4" stroke-linecap="round"/>'
           '<path d="M24,98 Q30,24 66,26" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="6 5" stroke-linecap="round"/>')
    + T(plate("heater", "url(#P)"), 14, 8, 0, 0.74)
    + T(plate_rows(46, 82, (44, 62), 9, "url(#M)"), 14, 8, 0, 0.74)
    + glow('<path d="M71,82 L85,82 L78,92 Z" fill="url(#E)"/>'))

V2["parsec_q"] = (
    # Ram: a plated ram prow charging into the target, the hit throwing it up.
    _b4_streaks([(14, 48, 30, 48), (14, 64, 26, 64), (14, 80, 30, 80)])
    + two_tone("M34,40 L72,40 L100,64 L72,88 L34,88 Q30,64 34,40 Z", "url(#P)", 3.4, 64, True)
    + ink('<path d="M72,40 L100,64 L72,88 L80,64 Z"/>', "url(#M)", 3)
    + ink('<rect x="40" y="50" width="22" height="28" rx="3"/>', "url(#Md)", 2.6)
    + spec("M37,43 L71,43", 1.8, 0.8) + spec("M75,44 L96,62", 1.4, 0.7)
    + rivets([(46, 46), (46, 82), (66, 46), (66, 82)], 1.8)
    + lamp(51, 64, 3.5)
    + zap("M104,52 L110,40 M106,64 L116,60 M102,76 L108,84", 1.8, 4.5)
    + _b4_chev(104, 26, -90, 0.6))

V2["parsec_w"] = (
    # Provoke: Parsec's heavy helm squaring up, visor blazing, a taunt ringing out around him.
    zap("M20,42 Q12,60 20,78 M108,42 Q116,60 108,78", 2, 5)
    + zap("M30,48 Q26,60 30,72 M98,48 Q102,60 98,72", 1.6, 4)
    + ink('<path d="M38,96 L44,82 L84,82 L90,96 Z"/>', "url(#Md)", 3)
    + _b4_sphere(64, 58, 28, "url(#P)", 3.4, 0.5, False)
    + ink('<path d="M64,30 L70,34 L70,56 L58,56 L58,34 Z"/>', "url(#M)", 2.4)
    + ink('<path d="M42,58 Q42,52 50,52 L78,52 Q86,52 86,58 L84,70 Q64,76 44,70 Z"/>', "#0A0E18", 2.6)
    + glow('<path d="M48,62 L80,62" stroke="ACC" stroke-width="7" opacity="0.5" stroke-linecap="round"/><path d="M48,62 L80,62.4" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round"/>'
           '<rect x="0" y="0" width="128" height="128" fill="none"/>')
    + spec("M40,50 A26,26 0 0 1 54,33", 2.2, 0.75) + rim("M90,62 A26,26 0 0 1 80,80", 2, 0.5))

V2["parsec_e"] = (
    # Hop: a short thruster hop, the boot lifting off on a low arc.
    glow('<path d="M14,102 Q22,60 44,50" fill="none" stroke="ACC" stroke-width="4.5" opacity="0.4" stroke-linecap="round"/>'
         '<path d="M14,102 Q22,60 44,50" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-dasharray="5 5" stroke-linecap="round"/>')
    + _b4_ground(20, 106, 10, 3.5, "url(#Pd)")
    + T(boot("side", 1), 16, -10, -14, 0.8))

V2["parsec_r"] = (
    # Parsec Jump: an armoured fist coming down from across the map into a cratering landing.
    _b4_ground(58, 92, 38, 12, "url(#Pd)")
    + ink('<ellipse cx="58" cy="92" rx="24" ry="6.5"/>', "#0A0E18", 2.4)
    + zap("M34,92 A24,6.5 0 0 0 82,92", 1.6, 4)
    + _b4_rock(18, 76, 0.7, 20, "url(#Md)") + _b4_rock(98, 74, 0.6, -30, "url(#Md)")
    + _b4_streaks([(100, 14, 86, 28), (112, 22, 98, 36), (88, 12, 78, 22)], 4.5)
    + T(gauntlet(), -4, -6, 200, 0.62)
    + zap("M30,84 L22,74 M86,84 L94,74 M58,80 L58.5,70", 1.8, 4.5))


# ---------------------------------------------------------------- Payload (Kestrel orbital spotter)
def _b4_mark(cx, cy, rx, ry):
    """A painted ground target with a lit crosshair."""
    return (_b4_ground(cx, cy, rx, ry, "url(#P)")
            + ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx * 0.55:.1f}" ry="{ry * 0.55:.1f}"/>', "#0A0E18", 2.2)
            + lines(f"M{cx},{cy - ry} L{cx},{cy - ry * 0.55:.1f} M{cx},{cy + ry * 0.55:.1f} L{cx},{cy + ry} M{cx - rx},{cy} L{cx - rx * 0.55:.1f},{cy} M{cx + rx * 0.55:.1f},{cy} L{cx + rx},{cy}", 2, 0.8)
            + lamp(cx, cy, 2.4))


def _b4_sat(x, y, s=1.0, rot=0):
    """A strike satellite: painted bus, steel solar wings, an emitter underneath."""
    el = (ink('<rect x="-44" y="-7" width="26" height="14" rx="2"/><rect x="18" y="-7" width="26" height="14" rx="2"/>', "url(#Md)", 2.6 / s)
          + lines("M-35,-7 L-35,7 M-27,-7 L-27,7 M27,-7 L27,7 M35,-7 L35,7", 1.4, 0.7, "#8A96B0")
          + ink('<rect x="-18" y="-2" width="36" height="4"/>', "url(#M)", 2 / s)
          + two_tone("M-14,-14 L14,-14 L14,10 L-14,10 Z", "url(#P)", 3 / s, 0)
          + ink('<path d="M-8,10 L8,10 L5,18 L-5,18 Z"/>', "url(#M)", 2.4 / s)
          + spec("M-11,-11 L11,-11", 1.4 / s, 0.8) + spec("M-41,-4 L-21,-4", 1.2 / s, 0.6))
    return f'<g transform="translate({x},{y}) rotate({rot}) scale({s})">{el}</g>'


V2["payload_passive"] = (
    # Laser Designator: Payload's designator rifle putting a dot on the target; every third shot calls the strike.
    T(gun("carbine", scope=True, stock=True), -6, 0, 0, 0.95)
    + _b4_zap("M94,57 L112,57", 1.6, 4)
    + ink('<circle cx="30" cy="96" r="6"/><circle cx="46" cy="96" r="6"/><circle cx="62" cy="96" r="6"/>', "url(#Md)", 2.2)
    + lamp(30, 96, 2.2) + lamp(46, 96, 2.2) + lamp(62, 96, 3.6)
    + _b4_zap("M110,16 L110,46", 2, 5.5))

V2["payload_q"] = (
    # Paint: three big strike targets painted on the ground, a strike arrow dropping onto each.
    _b4_mark(58, 44, 22, 9) + _b4_mark(96, 74, 18, 8) + _b4_mark(34, 90, 24, 10)
    + ''.join(f'<path d="M{x},{y0} L{x},{y1}" fill="none" stroke="#05070D" stroke-width="7" stroke-linecap="round"/>'
              f'<path d="M{x},{y0} L{x},{y1}" fill="none" stroke="ACC" stroke-width="3.6" stroke-linecap="round"/>' for x, y0, y1 in ((58, 14, 24), (96, 42, 54), (34, 56, 68)))
    + _b4_chev(58, 28, 90, 0.8, "url(#P)") + _b4_chev(96, 58, 90, 0.7, "url(#P)") + _b4_chev(34, 72, 90, 0.85, "url(#P)"))

V2["payload_w"] = (
    # Overwatch: an uplink dish locked on the sky, fire-rate signal pulsing up to orbit.
    T(dish(), -6, 8, 0, 0.82)
    + zap("M82,40 A12,12 0 0 1 92,30 M88,46 A22,22 0 0 1 106,28 M94,52 A32,32 0 0 1 114,24", 2, 5)
    + lamp(73, 39, 3))

V2["payload_e"] = (
    # Evac: Payload jumps clear out of a smoke canister's cloud, the cloud left to slow the chase.
    _b4_ground(42, 92, 30, 9, "url(#Pd)")
    + ''.join(ink(f'<circle cx="{x}" cy="{y}" r="{r}"/>', "url(#W)", 2.6) for x, y, r in ((26, 82, 13), (56, 82, 13), (42, 72, 15), (30, 64, 10)))
    + ''.join(spec(f"M{x - r * 0.7},{y - r * 0.1} A{r * 0.7},{r * 0.7} 0 0 1 {x - r * 0.1},{y - r * 0.7}", 1.4, 0.7) for x, y, r in ((26, 82, 13), (42, 72, 15)))
    + ink('<rect x="36" y="86" width="12" height="12" rx="2"/>', "url(#P)", 2.4)
    + two_tone("M54,58 L86,34 L80,28 L106,20 L100,46 L94,40 L62,66 Z", "url(#P)", 3.2, 80)
    + spec("M57,58 L86,37", 1.6, 0.7)
    + _b4_streaks([(60, 76, 70, 68), (72, 82, 82, 74)], 3.5))

V2["payload_r"] = (
    # Danger Close: a strike satellite overhead, its beam dropping on a hazard-striped warning ring.
    _b4_ground(62, 88, 46, 13, "url(#Md)")
    + ''.join(f'<path d="M{62 + 46 * _b4_m.cos(_b4_m.radians(a)):.1f},{88 + 13 * _b4_m.sin(_b4_m.radians(a)):.1f} L{62 + 34 * _b4_m.cos(_b4_m.radians(a + 8)):.1f},{88 + 9 * _b4_m.sin(_b4_m.radians(a + 8)):.1f}" stroke="ACC" stroke-width="5" opacity="0.85"/>' for a in range(0, 360, 30))
    + ink('<ellipse cx="62" cy="88" rx="32" ry="8.5"/>', "#0A0E18", 2.4)
    + glow('<path d="M54,40 L70,40 L76,88 L48,88 Z" fill="ACC" opacity="0.35"/>')
    + _b4_zap("M62,40 L62,88", 3.2, 9)
    + glow('<ellipse cx="62" cy="88" rx="14" ry="4" fill="url(#E)"/>')
    + _b4_sat(62, 26, 0.95))
