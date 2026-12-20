# Batch 1 of the hand-drawn v2 (Lit Hull) ability glyphs. Exec'd by gen_v2.py after glyphs_v2.py,
# so every helper of gen_v2.py, the item motif kit and glyphs.py is in scope.
# Helpers here are prefixed _b1_ so the parallel batch files never clash.
import math as _b1_math


def _b1_disc(cx, cy, rx, ry, mat="url(#Pd)", w=3):
    """A painted ground disc seen at an angle, inked rim, lit back edge."""
    return (ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/>', mat, w)
            + f'<ellipse cx="{cx}" cy="{cy + ry * 0.18}" rx="{rx * 0.72}" ry="{ry * 0.62}" fill="none" stroke="{INK}" stroke-width="1.6" opacity="0.45"/>'
            + spec(f"M{cx - rx * 0.86},{cy - ry * 0.4} Q{cx - rx * 0.5},{cy - ry * 0.98} {cx},{cy - ry + 1}", 1.6, 0.55)
            + rim(f"M{cx + rx * 0.2},{cy + ry - 1} Q{cx + rx * 0.7},{cy + ry * 0.8} {cx + rx * 0.96},{cy + ry * 0.2}", 1.8, 0.55))


def _b1_streak(x1, y, x2, h=5, mat="url(#Pe)"):
    """A painted speed streak: thin at x1, thick and round at x2."""
    return _b1_trail(x1, y, x2, y, h, mat)


def _b1_trail(x1, y1, x2, y2, h=5, mat="url(#Pe)"):
    """A painted speed streak along any direction: thin at (x1, y1), thick and round at (x2, y2)."""
    L = _b1_math.hypot(x2 - x1, y2 - y1) or 1
    nx, ny = -(y2 - y1) / L * h / 2, (x2 - x1) / L * h / 2
    tx, ty = (x2 - x1) / L * h / 2, (y2 - y1) / L * h / 2
    return ink(f'<path d="M{x1},{y1} L{x2 + nx:.1f},{y2 + ny:.1f} Q{x2 + tx * 1.4:.1f},{y2 + ty * 1.4:.1f} {x2 - nx:.1f},{y2 - ny:.1f} Z"/>', mat, 2)


def _b1_poly(cx, cy, r, rot=0, k=(1, 0.84, 1.04, 0.9, 1.0, 0.8, 0.96)):
    pts = []
    n = len(k)
    for i, f in enumerate(k):
        a = _b1_math.radians(rot + i * 360 / n - 90)
        pts.append((round(cx + r * f * _b1_math.cos(a), 1), round(cy + r * f * _b1_math.sin(a), 1)))
    return pts


def _b1_rock(cx, cy, r, rot=0, mat="url(#Md)", w=3, k=(1, 0.84, 1.04, 0.9, 1.0, 0.8, 0.96)):
    """A faceted rock chunk, its lower right in shade, a lit top-left facet."""
    p = _b1_poly(cx, cy, r, rot, k)
    d = "M" + " L".join(f"{x},{y}" for x, y in p) + " Z"
    out = two_tone(d, mat, w, cx + r * 0.15)
    fx, fy = cx - r * 0.18, cy - r * 0.12
    out += lines(f"M{p[0][0]},{p[0][1]} L{fx},{fy} L{p[len(p) - 2][0]},{p[len(p) - 2][1]} M{fx},{fy} L{p[3][0]},{p[3][1]}", 1.4, 0.5)
    lit = [q for q in p if q[0] <= cx + 1 and q[1] <= cy + 1]
    if len(lit) >= 2:
        lit.sort(key=lambda q: q[1], reverse=True)
        out += spec("M" + " L".join(f"{x + (cx - x) * 0.18},{y + (cy - y) * 0.18}" for x, y in lit), max(1.2, r * 0.08), 0.7)
    return out


def _b1_shield(cx, cy, s=1.0, mat="url(#P)", w=3.4):
    """The heater shield, centered on (cx, cy), scaled."""
    return T(plate("heater", mat, w / max(s, 0.3)), cx - 64, cy - 64, 0, s)


def _b1_rot(el, a, x, y):
    return f'<g transform="rotate({a} {x} {y})">{el}</g>'


def _b1_arrow(d, mat="url(#P)", w=2.6):
    """A solid painted arrow shape (path given)."""
    return ink(f'<path d="{d}"/>', mat, w)


def _b1_star(cx, cy, r1, r2, n=8, rot=0):
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = _b1_math.radians(rot + i * 180 / n - 90)
        pts.append(f"{cx + r * _b1_math.cos(a):.1f},{cy + r * _b1_math.sin(a):.1f}")
    return "M" + " L".join(pts) + " Z"


def _b1_burst(cx, cy, r1, r2, n=8, rot=0):
    """An impact flash: emissive star (counts toward the glow budget)."""
    d = _b1_star(cx, cy, r1, r2, n, rot)
    return glow(f'<path d="{d}" fill="ACC" opacity="0.55" transform="translate({cx},{cy}) scale(1.18) translate({-cx},{-cy})"/>'
                f'<path d="{d}" fill="#FFFFFF" stroke="{INK}" stroke-width="1.2"/>')


# ---------------------------------------------------------------- Accretor (debris tank)
def _b1_core(cx, cy, r):
    """Accretor's core: a dark stone ball with glowing seams."""
    return (_b1_rock(cx, cy, r, 8, "url(#Md)", 3.2, (1, 0.95, 1, 0.96, 1, 0.94, 1, 0.97))
            + zap(f"M{cx - r * 0.5},{cy - r * 0.2} L{cx - r * 0.1},{cy + r * 0.05} L{cx + r * 0.15},{cy - r * 0.35} M{cx - r * 0.1},{cy + r * 0.05} L{cx + r * 0.05},{cy + r * 0.5}", 1.4, 3.6))


V2["accretor_passive"] = (
    # Accrete: a shield plate built up out of stone chunks, one more chunk drifting in to stick.
    _b1_shield(60, 66, 0.82, "url(#M)")
    + _b1_rock(48, 58, 12, 10, "url(#W)", 2.6)
    + _b1_rock(72, 56, 10, 40, "url(#Pd)", 2.6)
    + _b1_rock(58, 80, 11, 70, "url(#Pd)", 2.6)
    + _b1_rock(100, 34, 9, 20, "url(#W)", 2.6)
    + _b1_streak(112, 22, 104, 4) + zap("M86,44 L80,50", 1.6, 4)
    + lamp(73, 76, 3.2))

V2["accretor_q"] = (
    # Gather: debris chunks yanked in from the field to Accretor's stone core.
    _b1_trail(112, 14, 102, 22, 4.5) + _b1_trail(114, 26, 104, 32, 4.5) + _b1_trail(14, 20, 22, 28, 4.5)
    + _b1_trail(16, 32, 22, 36, 4) + _b1_trail(108, 62, 94, 64, 4.5) + _b1_trail(106, 74, 96, 72, 4)
    + _b1_core(52, 72, 22)
    + _b1_rock(88, 36, 12, 15, "url(#W)", 2.8)
    + _b1_rock(76, 66, 9, 50, "url(#Pd)", 2.6)
    + _b1_rock(34, 38, 10, 30, "url(#W)", 2.6)
    + zap("M78,46 L70,54 M40,48 L44,52", 1.8, 4.5))

V2["accretor_w"] = (
    # Dense: the stone body packed hard and clamped in steel bands, rivets driven in.
    _b1_rock(62, 62, 42, 0, "url(#Pd)", 3.5, (1, 0.92, 1, 0.94, 1, 0.9, 1, 0.95))
    + ink('<path d="M24,52 Q62,40 100,52 L100,62 Q62,50 24,62 Z"/>', "url(#M)", 2.8)
    + ink('<path d="M26,76 Q62,88 98,76 L96,86 Q62,98 28,86 Z"/>', "url(#M)", 2.8)
    + spec("M28,54 Q62,43 96,53", 1.4, 0.7)
    + rivets([(34, 54), (62, 48), (90, 53), (36, 80), (62, 87), (86, 82)], 2.2)
    + lamp(62, 68, 3.6))

V2["accretor_e"] = (
    # Roll: a big faceted boulder rolling forward with dust kicked up behind it.
    ink('<path d="M14,94 L88,94 L84,102 L18,102 Z"/>', "url(#Md)", 2.6)
    + _b1_rock(70, 58, 30, 18, "url(#P)", 3.4, (1, 0.9, 1, 0.92, 1, 0.88, 1, 0.94))
    + _b1_streak(14, 44, 34, 5) + _b1_streak(18, 60, 36, 6) + _b1_streak(20, 76, 38, 5)
    + ink('<circle cx="34" cy="90" r="6"/><circle cx="24" cy="92" r="4.5"/>', "url(#W)", 2)
    + zap("M76,24 Q96,28 102,48", 1.8, 4.5))

V2["accretor_r"] = (
    # Core Collapse: a gravity well on the ground; the core implodes and drags the stones in.
    _b1_disc(60, 82, 44, 14)
    + glow(f'<ellipse cx="60" cy="82" rx="28" ry="8" fill="none" stroke="ACC" stroke-width="3" opacity="0.6"/>')
    + _b1_rock(22, 66, 8, 10, "url(#W)", 2.4)
    + _b1_rock(102, 64, 8, 30, "url(#W)", 2.4)
    + _b1_rock(30, 30, 7, 50, "url(#Pd)", 2.4)
    + _b1_rock(96, 28, 7, 0, "url(#Pd)", 2.4)
    + zap("M32,68 L42,70 M92,66 L82,68 M36,36 L44,44 M90,34 L82,42", 1.6, 4)
    + _b1_core(62, 60, 17)
    + glow('<circle cx="62" cy="60" r="5" fill="#FFFFFF"/>'))


def _b1_hexd(cx, cy, r, rot=0, sy=1.0):
    pts = []
    for i in range(6):
        a = _b1_math.radians(rot + 60 * i)
        pts.append(f"{cx + r * _b1_math.cos(a):.1f},{cy + r * sy * _b1_math.sin(a):.1f}")
    return "M" + " L".join(pts) + " Z"


def _b1_zarrow(x1, y1, x2, y2, head=7, w=1.8, halo=4.5):
    """An emissive line with an arrowhead at (x2, y2)."""
    a = _b1_math.atan2(y2 - y1, x2 - x1)
    h1 = (x2 + head * _b1_math.cos(a + 2.55), y2 + head * _b1_math.sin(a + 2.55))
    h2 = (x2 + head * _b1_math.cos(a - 2.55), y2 + head * _b1_math.sin(a - 2.55))
    return zap(f"M{x1},{y1} L{x2},{y2} M{h1[0]:.1f},{h1[1]:.1f} L{x2},{y2} L{h2[0]:.1f},{h2[1]:.1f}", w, halo)


def _b1_mirror(cx, cy, r, rot=0, sy=1.0):
    """Albedo's mirror plate: a steel-framed hexagon of bright glass."""
    o, i = _b1_hexd(cx, cy, r, rot, sy), _b1_hexd(cx, cy, r * 0.72, rot, sy)
    return (two_tone(o, "url(#M)", 3.2, cx + r * 0.2)
            + ink(f'<path d="{i}"/>', "url(#Gl)", 2.2)
            + f'<path d="{i}" fill="#FFFFFF" opacity="0.18"/>'
            + spec(f"M{cx - r * 0.5},{cy + r * 0.1 * sy} L{cx - r * 0.3},{cy - r * 0.42 * sy}", 2.4, 0.85)
            + spec(f"M{cx - r * 0.15},{cy + r * 0.2 * sy} L{cx + r * 0.05},{cy - r * 0.2 * sy}", 1.6, 0.6))


def _p1_arc(cx, cy, r, a):
    """An arc of radius r round (cx, cy), from -a to +a degrees about the +x axis."""
    c, s_ = _b1_math.cos(_b1_math.radians(a)), _b1_math.sin(_b1_math.radians(a))
    return f"M{cx + r * c:.1f},{cy - r * s_:.1f} A{r},{r} 0 0 1 {cx + r * c:.1f},{cy + r * s_:.1f}"


def _p1_band(cx, cy, r, t, a, jag=False):
    """A thick painted sound ring segment, opening right; jag gives its outer edge distortion teeth."""
    ro, ri = r + t / 2, r - t / 2
    rad = _b1_math.radians
    if jag:
        pts = []
        n = 9
        for i in range(n + 1):
            ang = rad(-a + 2 * a * i / n)
            rr = ro + (5 if i % 2 else 0)
            pts.append(f"{cx + rr * _b1_math.cos(ang):.1f},{cy + rr * _b1_math.sin(ang):.1f}")
        outer = "M" + " L".join(pts)
    else:
        outer = (f"M{cx + ro * _b1_math.cos(rad(-a)):.1f},{cy + ro * _b1_math.sin(rad(-a)):.1f} "
                 f"A{ro},{ro} 0 0 1 {cx + ro * _b1_math.cos(rad(a)):.1f},{cy + ro * _b1_math.sin(rad(a)):.1f}")
    d = (outer + f" L{cx + ri * _b1_math.cos(rad(a)):.1f},{cy + ri * _b1_math.sin(rad(a)):.1f} "
         f"A{ri},{ri} 0 0 0 {cx + ri * _b1_math.cos(rad(-a)):.1f},{cy + ri * _b1_math.sin(rad(-a)):.1f} Z")
    return (two_tone(d, "url(#P)", 3.2, cy + 2, True)
            + spec(f"M{cx + ri * _b1_math.cos(rad(-a + 6)) + 2:.1f},{cy + ri * _b1_math.sin(rad(-a + 6)):.1f} "
                   f"A{ri},{ri} 0 0 1 {cx + ri + 2:.1f},{cy - 4:.1f}", 1.8, 0.7))


def _p1_hook():
    """A crane hook upright on (64, 10): chain, swivel eye, shank and a thick tapered bowl, its point up on the left."""
    out = ink('<rect x="60" y="-6" width="8" height="12" rx="3"/><rect x="58" y="4" width="12" height="7" rx="3"/>', "url(#Md)", 2.4)
    out += f'<circle cx="64" cy="20" r="9" fill="none" stroke="{INK}" stroke-width="10"/><circle cx="64" cy="20" r="9" fill="none" stroke="url(#M)" stroke-width="5"/>'
    out += two_tone("M54,30 L74,30 L72,52 L56,52 Z", "url(#P)", 3.2, 66)
    out += rivets([(64, 41)], 2.4)
    out += two_tone("M57,52 L71,52 L72,58 Q96,66 94,88 Q92,112 64,112 Q38,112 34,90 L32,68 L44,58 L48,76 Q50,96 64,96 Q78,96 78,86 Q78,74 64,70 L57,68 Z", "url(#M)", 3.4, 70)
    out += spec("M60,56 L60,66", 1.8, 0.8) + spec("M38,90 Q42,106 60,108", 2, 0.7) + spec("M35,86 L34,70", 1.8, 0.7)
    out += rim("M90,82 Q90,100 76,106", 2, 0.55)
    return out


def _b1_round(x, y, r=0, s=1.0, case="url(#C)"):
    """A rifle round lying along +x: brass case, steel tip, centred on (x, y)."""
    el = (ink('<path d="M34,52 L74,52 L74,76 L34,76 Z"/>', case, 3)
          + ink('<path d="M74,52 L84,52 Q104,56 106,64 Q104,72 84,76 L74,76 Z"/>', "url(#M)", 3)
          + ink('<rect x="28" y="50" width="8" height="28" rx="2"/>', case, 2.6)
          + spec("M38,56 L72,56", 1.8, 0.75) + spec("M78,56 L90,57", 1.6, 0.8)
          + lines("M40,72 L72,72", 2, 0.4))
    return T(el, x - 64, y - 64, r, s)


# ---------------------------------------------------------------- Albedo (mirror-plated tank)
V2["albedo_passive"] = (
    # Albedo: an energy bolt strikes the mirror plate and bounces straight back at its source.
    _b1_mirror(58, 68, 32, 30, 0.9)
    + _b1_zarrow(16, 20, 54, 56, 0) + _b1_zarrow(60, 56, 106, 20, 9)
    + _b1_burst(57, 56, 9, 4, 6))

V2["albedo_q"] = (
    # Flash: a reflector lamp throws a blinding cone of light ahead.
    f'<path d="M44,56 L108,24 L108,92 Z" fill="ACC" opacity="0.22"/>'
    + f'<path d="M44,62 L108,46 L108,74 Z" fill="#FFFFFF" opacity="0.22"/>'
    + zap("M48,54 L106,26 M48,72 L104,90", 1.6, 4)
    + ink('<path d="M16,54 L30,48 L30,80 L16,74 Z"/>', "url(#Md)", 2.8)
    + two_tone("M28,40 Q24,64 28,88 L40,84 Q50,64 40,44 Z", "url(#M)", 3, 34)
    + ink('<ellipse cx="44" cy="64" rx="7" ry="22"/>', "url(#Gl)", 2.6)
    + spec("M30,46 Q27,64 30,82", 1.6, 0.8)
    + lamp(46, 64, 5)
    + zap("M80,40 L92,36 M84,64 L100,64 M80,80 L90,84", 2, 4.5))

V2["albedo_w"] = (
    # Mirror Plate: a tall mirror plate stands up and throws an incoming slug straight back at its owner.
    zap("M16,74 L50,74", 1.4, 3.5).replace('stroke="#FFFFFF"', 'stroke="#FFFFFF" stroke-dasharray="4 5"')
    + glow('<path d="M70,44 Q54,20 34,30" fill="none" stroke="ACC" stroke-width="5" opacity="0.5" stroke-linecap="round"/>'
           '<path d="M70,44 Q54,20 34,30" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/>'
           '<path d="M42,22 L32,30 L44,36" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>')
    + two_tone("M70,14 L104,22 L104,86 L70,98 Z", "url(#M)", 3.4, 96)
    + ink('<path d="M76,23 L98,28 L98,80 L76,88 Z"/>', "url(#Gl)", 2.4)
    + '<path d="M76,23 L98,28 L98,80 L76,88 Z" fill="#FFFFFF" opacity="0.14"/>'
    + spec("M80,52 L94,34 M80,70 L94,52", 2.6, 0.8) + spec("M73,20 L73,92", 1.6, 0.55)
    + rivets([(87, 19), (87, 92)], 2.2)
    + _b1_burst(72, 72, 9, 4, 6)
    + _b1_round(38, 54, 180, 0.6, "url(#P)")
    + _b1_streak(58, 54, 68, 5))

V2["albedo_e"] = (
    # Step In: Albedo's plate rushes in front of an ally's helmet, a shield bubble closing round them.
    glow('<path d="M70,22 A36,36 0 0 1 112,58" fill="none" stroke="ACC" stroke-width="4" opacity="0.5"/>'
         '<path d="M70,22 A36,36 0 0 1 112,58" fill="none" stroke="#FFFFFF" stroke-width="1.8"/>')
    + two_tone("M68,74 Q66,34 88,32 Q110,34 108,74 Z", "url(#W)", 3.2, 92)
    + ink('<path d="M74,52 Q88,46 104,52 L102,64 Q88,60 76,64 Z"/>', "url(#Gl)", 2.4)
    + ink('<rect x="64" y="72" width="48" height="10" rx="4"/>', "url(#Md)", 2.6)
    + spec("M72,58 Q74,40 86,36", 1.8, 0.75)
    + _b1_streak(14, 40, 30, 5) + _b1_streak(16, 58, 32, 6) + _b1_streak(14, 76, 30, 5)
    + _b1_mirror(50, 60, 20, 0, 1.15))

V2["albedo_r"] = (
    # White Out: a solid white dome slams down over the ground, no way to see out of it.
    _b1_disc(58, 82, 44, 13)
    + two_tone("M22,82 Q22,30 60,28 Q98,30 98,82 Q60,92 22,82 Z", "url(#W)", 3.4, 68)
    + lines("M32,50 Q60,42 88,50 M24,68 Q60,60 96,68 M60,28 L60,88 M42,34 Q36,58 40,86 M78,34 Q84,58 80,86", 1.6, 0.45)
    + spec("M30,70 Q30,40 52,32", 2.4, 0.8)
    + glow('<path d="M22,82 Q60,92 98,82" fill="none" stroke="ACC" stroke-width="5" opacity="0.5"/>'
           '<path d="M22,82 Q60,92 98,82" fill="none" stroke="#FFFFFF" stroke-width="2"/>')
    + zap("M14,36 L24,42 M60,14 L60,20 M108,36 L98,42", 2, 4.5))


# ---------------------------------------------------------------- Ansible (paired enchanter)
def _b1_radio(x, y, s=1.0, lit=True):
    """A handheld ansible unit: painted body, steel antenna, a screen and a lamp."""
    el = (ink('<rect x="61" y="22" width="6" height="22" rx="2"/>', "url(#M)", 2.4)
          + two_tone("M48,44 Q48,38 54,38 L74,38 Q80,38 80,44 L80,96 Q80,102 74,102 L54,102 Q48,102 48,96 Z", "url(#P)", 3.2, 68)
          + ink('<rect x="54" y="48" width="20" height="18" rx="2"/>', "#0A0E18", 2.2)
          + glow('<rect x="56" y="50" width="16" height="14" rx="1.5" fill="url(#L)" opacity="0.85"/>')
          + ink('<rect x="54" y="72" width="20" height="5" rx="2"/><rect x="54" y="82" width="20" height="5" rx="2"/>', "url(#Md)", 1.6)
          + spec("M51.5,46 L51.5,94", 1.6, 0.6))
    return T(el, x - 64, y - 64, 0, s) + (lamp(x, y - 42 * s, 3.4 * s) if lit else "")


V2["ansible_passive"] = (
    # Paired: two ansible handsets linked by one live channel.
    _b1_radio(36, 70, 0.82) + _b1_radio(92, 62, 0.82)
    + zap("M50,64 L58,56 L66,68 L78,58", 2, 5))

V2["ansible_q"] = (
    # Ping: a dish fires one pulse down a straight beam; where it lands, the target is lit up and seen.
    T(dish(), -18, 10, 0, 0.84)
    + zap("M62,48 L90,32", 2.2, 6)
    + lamp(74, 41, 5)
    + ink('<circle cx="98" cy="28" r="15"/>', "url(#Md)", 3)
    + glow('<circle cx="98" cy="28" r="15" fill="none" stroke="ACC" stroke-width="5" opacity="0.5"/>')
    + sym("eye", 98, 28, 0.78))

V2["ansible_w"] = (
    # Split Shield: one shield cracked into two halves, a half for each of the pair.
    T(two_tone("M64,16 L64,112 Q36,98 30,70 L28,28 Z", "url(#P)", 3.4, 50)
      + spec("M32,32 L60,22", 1.8, 0.75) + spec("M32,36 L34,68", 1.6, 0.6), -8, 2, -6, 0.92)
    + T(two_tone("M64,16 L100,28 L98,70 Q92,98 64,112 Z", "url(#P)", 3.4, 84)
        + spec("M68,22 L96,31", 1.8, 0.75) + rim("M96,70 Q90,94 70,106", 2, 0.6), 8, -6, 6, 0.92)
    + zap("M62,18 L58,40 L66,52 L60,70 L68,86 L62,104", 1.8, 5))

V2["ansible_e"] = (
    # Swap: two ansible beacons trade places, painted arrows crossing over.
    _b1_arrow("M30,40 Q48,14 82,22 L84,14 L100,30 L80,40 L82,32 Q54,26 40,46 Z")
    + _b1_arrow("M98,86 Q80,112 46,104 L44,112 L28,96 L48,86 L46,94 Q74,100 88,80 Z", "url(#M)")
    + spec("M34,40 Q50,20 80,24", 1.4, 0.6)
    + ink('<circle cx="34" cy="68" r="14"/>', "url(#P)", 3.2) + lamp(34, 68, 4)
    + ink('<circle cx="92" cy="56" r="14"/>', "url(#M)", 3.2) + lamp(92, 56, 4)
    + spec("M24,64 A10,10 0 0 1 32,56", 1.8, 0.75) + spec("M82,52 A10,10 0 0 1 90,44", 1.8, 0.75))

V2["ansible_r"] = (
    # Quantum Pair: two spheres entangled, a double helix of light carrying every hit between them.
    zap("M38,62 C52,36 76,88 90,62", 1.8, 4.5) + zap("M38,62 C52,88 76,36 90,62", 1.8, 4.5)
    + ink('<circle cx="30" cy="62" r="17"/>', "url(#P)", 3.2) + ink('<circle cx="98" cy="62" r="15"/>', "url(#P)", 3.2)
    + f'<ellipse cx="30" cy="62" rx="24" ry="7" fill="none" stroke="{INK}" stroke-width="6"/><ellipse cx="30" cy="62" rx="24" ry="7" fill="none" stroke="url(#M)" stroke-width="3"/>'
    + f'<ellipse cx="98" cy="62" rx="21" ry="6" fill="none" stroke="{INK}" stroke-width="6"/><ellipse cx="98" cy="62" rx="21" ry="6" fill="none" stroke="url(#M)" stroke-width="3"/>'
    + spec("M19,56 A12,12 0 0 1 28,47", 2, 0.75) + spec("M89,56 A10,10 0 0 1 96,49", 2, 0.75)
    + lamp(30, 62, 4) + lamp(98, 62, 3.6))


# ---------------------------------------------------------------- Astronaut (rescuer)
def _b1_helmet(x, y, s=1.0, shell="url(#W)"):
    """A round space helmet with a tinted visor, centred on (x, y)."""
    el = (two_tone("M64,26 A34,34 0 1 1 63.9,26 Z", shell, 3.4, 74)
          + ink('<path d="M40,56 Q64,40 88,56 L86,74 Q64,84 42,74 Z"/>', "url(#Gl)", 3)
          + spec("M46,58 Q56,50 66,50", 2.4, 0.85)
          + ink('<rect x="54" y="92" width="20" height="8" rx="3"/>', "url(#Md)", 2.4)
          + spec("M36,50 Q42,34 58,30", 2, 0.7) + rim("M94,70 Q88,88 70,94", 2, 0.55))
    return T(el, x - 64, y - 64, 0, s)


def _b1_rope(d, w=6, mat="url(#W)"):
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 3}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{mat}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="1.4" stroke-dasharray="2 4" opacity="0.55"/>')


V2["astronaut_passive"] = (
    # Field Samples: a sealed sample tube, a glowing specimen inside, rush chevrons beside it.
    ink('<rect x="44" y="18" width="40" height="13" rx="4"/>', "url(#M)", 3)
    + ink('<rect x="48" y="30" width="32" height="64" rx="5"/>', "#0E1322", 3)
    + _b1_rock(64, 64, 16, 20, "url(#P)", 2.8)
    + lamp(64, 64, 3.6)
    + '<rect x="48" y="30" width="32" height="64" rx="5" fill="url(#Gl)" opacity="0.35"/>'
    + spec("M53,36 L53,88", 2.4, 0.7)
    + ink('<rect x="44" y="92" width="40" height="13" rx="4"/>', "url(#M)", 3)
    + spec("M48,21.5 L80,21.5", 1.4, 0.7) + spec("M48,95.5 L80,95.5", 1.4, 0.6)
    + sym("chev", 102, 30, 0.75) + sym("chev", 102, 48, 0.75) + sym("chev", 102, 66, 0.75))

V2["astronaut_q"] = (
    # Safety Tether: a grapple hook shoots out on its tether line.
    _b1_rope("M14,108 Q30,100 40,92 Q48,86 54,80", 6)
    + zap("M30,70 L44,56 M58,106 L72,92", 2, 4.5)
    + T(f'<circle cx="64" cy="88" r="7" fill="none" stroke="{INK}" stroke-width="9"/><circle cx="64" cy="88" r="7" fill="none" stroke="url(#M)" stroke-width="4.5"/>'
        + two_tone("M58,80 L58,34 L64,20 L70,34 L70,80 Z", "url(#M)", 3, 64)
        + ink('<path d="M64,54 Q36,56 28,24 L42,28 Q46,44 64,44 Z"/><path d="M64,54 Q92,56 100,24 L86,28 Q82,44 64,44 Z"/>', "url(#M)", 3)
        + spec("M60.5,76 L60.5,36", 1.4, 0.8) + spec("M32,28 Q38,48 56,50", 1.4, 0.6)
        + ink('<rect x="56" y="62" width="16" height="9" rx="2"/>', "url(#P)", 2.4), 4, 0, 45, 0.85)
    + lamp(73, 59, 3.4))

V2["astronaut_w"] = (
    # Lifeline: a life ring reeled home on its line toward the winch.
    _b1_rope("M34,76 Q60,70 70,56", 5)
    + ink('<circle cx="30" cy="80" r="16"/>', "url(#Md)", 3) + ink('<circle cx="30" cy="80" r="11"/>', "url(#C)", 2.4)
    + ink('<circle cx="30" cy="80" r="4"/>', "url(#M)", 2) + lines("M22,74 L38,86 M38,74 L22,86", 2, 0.6)
    + ink('<path d="M14,100 L46,100 L40,92 L20,92 Z"/>', "url(#Md)", 2.6)
    + f'<circle cx="82" cy="44" r="21" fill="none" stroke="{INK}" stroke-width="16"/>'
    + f'<circle cx="82" cy="44" r="21" fill="none" stroke="url(#P)" stroke-width="10"/>'
    + ''.join(f'<path d="{d}" fill="none" stroke="url(#W)" stroke-width="10"/>' for d in ("M67,29 A21,21 0 0 1 75,24", "M100,34 A21,21 0 0 1 102,52", "M88,64 A21,21 0 0 1 72,62", "M62,48 A21,21 0 0 1 62,40"))
    + f'<circle cx="82" cy="44" r="26" fill="none" stroke="{INK}" stroke-width="2.6"/><circle cx="82" cy="44" r="16" fill="none" stroke="{INK}" stroke-width="2.6"/>'
    + spec("M60,38 A23,23 0 0 1 74,21", 2, 0.7)
    + _b1_zarrow(56, 22, 40, 34, 7))

V2["astronaut_e"] = (
    # Momentum Shot: the shot hurls its target into a wall and pins it there.
    two_tone("M90,14 L112,14 L112,88 L90,88 Z", "url(#Md)", 3, 101)
    + rivets([(95, 22), (107, 22), (95, 80), (107, 80)], 2)
    + lines("M92,38 L110,38 M92,62 L110,62", 2, 0.6)
    + _b1_streak(14, 40, 34, 5) + _b1_streak(18, 54, 40, 6) + _b1_streak(14, 68, 34, 5)
    + ink('<path d="M40,46 L58,46 Q72,54 58,62 L40,62 Z"/>', "url(#M)", 3) + ink('<rect x="44" y="46" width="6" height="16"/>', "url(#C)", 2)
    + _b1_burst(88, 52, 13, 5, 8, 10)
    + _b1_helmet(74, 54, 0.42, "url(#P)")
    + zap("M70,30 L82,36 M70,78 L80,72", 1.8, 4))

V2["astronaut_r"] = (
    # Slingshot Corridor: a lane opens across the map and flings a crewmate down it.
    ink('<path d="M14,86 L38,110 L110,40 L86,16 Z"/>', "url(#Pd)", 3)
    + '<path d="M14,86 L86,16" fill="none" stroke="url(#M)" stroke-width="5"/><path d="M38,110 L110,40" fill="none" stroke="url(#M)" stroke-width="5"/>'
    + lines("M14,86 L86,16 M38,110 L110,40", 1.4, 0.8)
    + spec("M18,82 L84,18", 1.6, 0.7)
    + sym("chev", 40, 84, 1.0).replace("translate(40,84)", "translate(40,84) rotate(-45)")
    + sym("chev", 60, 64, 0.9).replace("translate(60,64)", "translate(60,64) rotate(-45)")
    + _b1_trail(56, 40, 72, 30, 5) + _b1_trail(66, 50, 82, 40, 5)
    + _b1_helmet(90, 34, 0.5))


# ---------------------------------------------------------------- Ballast (sticky tank)
def _b1_weight(x, y, s=1.0, mat="url(#P)"):
    """A cast ballast weight: a squat trapezoid block with a lifting loop on top."""
    el = (f'<path d="M50,40 Q50,22 64,22 Q78,22 78,40" fill="none" stroke="{INK}" stroke-width="13"/>'
          f'<path d="M50,40 Q50,22 64,22 Q78,22 78,40" fill="none" stroke="url(#M)" stroke-width="7"/>'
          + spec("M52,34 Q54,26 62,25", 1.6, 0.8)
          + two_tone("M38,40 L90,40 L104,96 Q104,102 98,102 L30,102 Q24,102 24,96 Z", mat, 3.5, 70)
          + ink('<rect x="44" y="58" width="40" height="22" rx="3"/>', "url(#Md)", 2.6)
          + lines("M54,64 L54,74 M64,64 L64,74 M74,64 L74,74", 2.4, 0.7, "url(#M)")
          + spec("M40,44 L29,94", 2, 0.65) + rim("M96,70 L101,94", 2, 0.55)
          + rivets([(32, 94), (96, 94)], 2.2))
    return T(el, x - 64, y - 64, 0, s)


V2["ballast_passive"] = (
    # Second Haul: a heavy crane hook on its swivel swings in a wide arc; every fourth swing cleaves the crowd and heals.
    glow('<path d="M20,52 Q18,98 62,112 Q92,116 108,98" fill="none" stroke="ACC" stroke-width="9" opacity="0.4" stroke-linecap="round"/>'
         '<path d="M20,52 Q18,98 62,112 Q92,116 108,98" fill="none" stroke="#FFFFFF" stroke-width="2.6" stroke-linecap="round"/>')
    + T(_b1_rot(_p1_hook(), 14, 64, 10), -2, 4, 0, 0.84)
    + ''.join(f'<circle cx="{x}" cy="{y}" r="4.5" fill="url(#Md)" stroke="{INK}" stroke-width="2"/>' for x, y in ((96, 30), (106, 40), (112, 52)))
    + lamp(112, 66, 4.6)
    + sym("plus", 28, 32, 0.62))

V2["ballast_q"] = (
    # Heave: Ballast hurls itself forward like a dropped weight, dust trailing behind.
    _b1_streak(14, 42, 34, 6) + _b1_streak(16, 60, 36, 7) + _b1_streak(14, 78, 34, 6)
    + _b1_weight(64, 60, 0.74)
    + _b1_burst(102, 62, 12, 5, 8, 12))

V2["ballast_w"] = (
    # Ballast Plating: a tower shield hung with heavy steel ballast plates and rivets.
    plate("tower", "url(#P)", 3.5)
    + plate_rows(36, 92, (34, 56, 78), 13, "url(#M)")
    + rivets([(42, 40), (86, 40), (42, 62), (86, 62), (42, 84), (86, 84)], 2.2)
    + lamp(64, 98, 3.6))

V2["ballast_e"] = (
    # Dead Weight: a weight dropped on the ground, a heavy field pressing everything around it down.
    _b1_disc(58, 86, 46, 14)
    + lines("M30,84 L22,80 M86,86 L96,84 M58,96 L60,100", 2.4, 0.7)
    + _b1_weight(58, 62, 0.58)
    + sym("chev", 24, 50, 0.8).replace("translate(24,50)", "translate(24,50) rotate(90)")
    + sym("chev", 92, 50, 0.8).replace("translate(92,50)", "translate(92,50) rotate(90)"))

V2["ballast_r"] = (
    # Jettison: a cargo container blown loose and flung far ahead, Ballast riding it in.
    lines("M18,104 Q30,60 62,46", 3, 0.6, "ACC").replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="6 7"')
    + _b1_trail(34, 70, 52, 54, 6) + _b1_trail(46, 84, 62, 66, 6)
    + T(two_tone("M30,44 L98,44 L98,84 L30,84 Z", "url(#P)", 3.4, 64, True)
        + ink('<rect x="26" y="40" width="10" height="48" rx="2"/><rect x="92" y="40" width="10" height="48" rx="2"/>', "url(#M)", 2.6)
        + lines("M46,48 L46,80 M58,48 L58,80 M70,48 L70,80 M82,48 L82,80", 2.4, 0.6)
        + spec("M36,48 L90,48", 1.6, 0.7) + rivets([(31, 46), (97, 46), (31, 82), (97, 82)], 1.8), 14, -20, -24, 0.78)
    + _b1_burst(32, 96, 10, 4, 7))


# ---------------------------------------------------------------- Beepis (courier marksman)
V2["beepis_passive"] = (
    # Courier's Rhythm: two rounds in quick succession, the second hard on the first's heels.
    _b1_streak(14, 40, 28, 5) + _b1_streak(14, 80, 28, 5)
    + _b1_round(74, 42, -12, 0.72)
    + _b1_round(52, 80, -12, 0.72)
    + zap("M100,26 L108,22 M102,40 L110,40", 1.8, 4))

V2["beepis_q"] = (
    # Rail Spike: a finned steel spike shot down glowing rails.
    zap("M14,48 L60,48 M14,80 L60,80", 2, 5)
    + ink('<rect x="14" y="40" width="50" height="6" rx="2"/><rect x="14" y="82" width="50" height="6" rx="2"/>', "url(#Md)", 2.4)
    + ink('<path d="M30,52 L22,42 L38,42 L46,56 Z"/><path d="M30,76 L22,86 L38,86 L46,72 Z"/>', "url(#P)", 2.6)
    + two_tone("M26,58 L88,58 L114,64 L88,70 L26,70 Z", "url(#M)", 3.2, 64, True)
    + ink('<rect x="54" y="56" width="10" height="16" rx="2"/>', "url(#P)", 2.4)
    + spec("M30,61 L86,61", 1.6, 0.8)
    + lamp(36, 64, 3.2))

V2["beepis_w"] = (
    # Thruster Burst: a twin-tank thruster pack kicks Beepis forward on two jets.
    glow('<path d="M36,44 L14,38 L20,46 L12,52 L36,54 Z" fill="url(#E)"/><path d="M36,74 L14,68 L20,76 L12,82 L36,84 Z" fill="url(#E)"/>')
    + ink('<path d="M34,40 L44,36 L44,58 L34,56 Z"/><path d="M34,70 L44,66 L44,88 L34,86 Z"/>', "url(#Md)", 2.6)
    + two_tone("M44,34 L84,34 Q96,34 96,47 Q96,60 84,60 L44,60 Z", "url(#P)", 3.2, 48, True)
    + two_tone("M44,64 L84,64 Q96,64 96,77 Q96,90 84,90 L44,90 Z", "url(#P)", 3.2, 78, True)
    + ink('<rect x="58" y="30" width="10" height="64" rx="3"/>', "url(#M)", 2.6)
    + spec("M48,38 L86,38", 1.8, 0.7) + spec("M48,68 L86,68", 1.8, 0.7)
    + rivets([(63, 46), (63, 78)], 2)
    + _b1_streak(14, 24, 32, 4) + _b1_streak(14, 104, 32, 4))

V2["beepis_e"] = (
    # Charged Slug: one fat slug round, a glowing charge cell set into its case, crackling with stored power.
    zap("M18,58 L30,52 L28,62 L40,56 M58,104 L60,92 L68,96 L70,84", 2, 5)
    + T(ink('<rect x="14" y="44" width="12" height="40" rx="3"/>', "url(#C)", 3.2)
        + two_tone("M24,46 L80,46 L80,82 L24,82 Z", "url(#C)", 3.4, 64, True)
        + ink('<path d="M80,46 L88,46 Q114,52 116,64 Q114,76 88,82 L80,82 Z"/>', "url(#M)", 3.4)
        + ink('<rect x="32" y="52" width="40" height="24" rx="4"/>', "#0A0E18", 2.6)
        + glow('<rect x="35" y="55" width="34" height="18" rx="3" fill="url(#L)"/>')
        + sym("bolt", 52, 64, 0.62).replace("translate(52,64)", "translate(52,64) rotate(90)")
        + spec("M28,49.5 L78,49.5", 2, 0.75) + spec("M86,50 Q104,54 110,60", 1.8, 0.85)
        + rim("M84,79 Q104,76 112,68", 2, 0.55), -4, -6, -32, 0.86)
    + lamp(100, 22, 4.2))

V2["beepis_r"] = (
    # Long Haul: the long rail rifle lines up a shot on a target far down range.
    T(gun("rail", scope=True), -2, 14, -8, 0.92)
    + glow('<circle cx="96" cy="28" r="11" fill="none" stroke="ACC" stroke-width="5" opacity="0.5"/>'
           '<circle cx="96" cy="28" r="11" fill="none" stroke="#FFFFFF" stroke-width="2.2"/>'
           '<path d="M96,13 L96,21 M96,35 L96,43 M81,28 L89,28 M103,28 L111,28" stroke="#FFFFFF" stroke-width="2.4"/>'))


# ---------------------------------------------------------------- Bivouac (inflatable tank)
def _b1_puff(pts, mat="url(#W)", w=2.6):
    """A foam puff: overlapping inked circles, lit on top."""
    out = ink(''.join(f'<circle cx="{x}" cy="{y}" r="{r}"/>' for x, y, r in pts), mat, w)
    out += f'<g fill="{mat}">' + ''.join(f'<circle cx="{x}" cy="{y}" r="{r - w / 2}"/>' for x, y, r in pts) + '</g>'
    out += ''.join(spec(f"M{x - r * 0.6},{y - r * 0.1} A{r * 0.6},{r * 0.6} 0 0 1 {x - r * 0.05},{y - r * 0.62}", 1.4, 0.7) for x, y, r in pts)
    return out


V2["bivouac_passive"] = (
    # Pressurized: a pressure gauge on the suit, needle held up in the glowing safe band.
    ink('<path d="M20,96 Q20,70 40,70 L88,70 Q108,70 108,96 Z"/>', "url(#Pd)", 3)
    + lines("M32,78 Q34,90 30,98 M52,74 Q54,88 52,98 M76,74 Q74,88 76,98 M96,78 Q94,90 98,98", 2, 0.5)
    + ink('<circle cx="64" cy="58" r="38"/>', "url(#M)", 3.4)
    + ink('<circle cx="64" cy="58" r="29"/>', "#0E1322", 2.4)
    + f'<g stroke="url(#M)" stroke-width="3" stroke-linecap="round">' + ''.join(
        f'<path d="M{64 + 24 * _b1_math.cos(_b1_math.radians(a)):.1f},{58 + 24 * _b1_math.sin(_b1_math.radians(a)):.1f} L{64 + 19 * _b1_math.cos(_b1_math.radians(a)):.1f},{58 + 19 * _b1_math.sin(_b1_math.radians(a)):.1f}"/>'
        for a in range(150, 391, 30)) + '</g>'
    + zap("M76.5,36.3 A25,25 0 0 1 88.6,55", 4, 9)
    + ink('<path d="M62,61 L84,42 L66,63 Z"/>', "url(#P)", 2.2)
    + ink('<circle cx="64" cy="58" r="5"/>', "url(#M)", 2)
    + spec("M30,52 A34,34 0 0 1 52,26", 2, 0.75) + rim("M98,64 A34,34 0 0 1 72,92", 2, 0.55))

V2["bivouac_q"] = (
    # Burst Seal: a stubby foam gun blasts a fat burst of sealing foam.
    ink('<path d="M20,64 L48,58 L50,78 L36,80 L32,96 L20,96 L22,78 Z"/>', "url(#P)", 3.2)
    + two_tone("M28,50 L58,46 L60,74 L28,74 Z", "url(#P)", 3.2, 56, True)
    + ink('<path d="M58,50 L72,46 L72,74 L58,70 Z"/>', "url(#M)", 3)
    + ink('<rect x="34" y="38" width="12" height="10" rx="2"/>', "url(#Md)", 2.4)
    + spec("M31,52.5 L56,49.5", 1.6, 0.7)
    + _b1_puff([(86, 52, 12), (100, 42, 9), (96, 66, 10), (108, 56, 7), (80, 70, 6)])
    + zap("M74,40 L82,32 M76,80 L84,86", 1.8, 4)
    + lamp(66, 60, 3))

V2["bivouac_w"] = (
    # Patch: a shield slapped with crossed strips of repair tape.
    plate("heater", "url(#P)", 3.5)
    + T(ink('<rect x="22" y="54" width="84" height="18" rx="2"/>', "url(#W)", 2.6)
        + lines("M28,58 L100,58 M28,68 L100,68", 1.2, 0.35), 0, 0, -35)
    + T(ink('<rect x="22" y="54" width="84" height="18" rx="2"/>', "url(#W)", 2.6)
        + lines("M28,58 L100,58 M28,68 L100,68", 1.2, 0.35), 0, 0, 35)
    + glow('<circle cx="64" cy="63" r="6" fill="url(#E)"/>'))

V2["bivouac_e"] = (
    # Bounce: an inflated, quilted Bivouac bounds over in a high arc and slams down.
    lines("M14,100 Q20,40 38,34", 3, 0.7, "ACC").replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="6 7"')
    + _b1_disc(70, 98, 20, 6)
    + _b1_burst(70, 96, 10, 4.5, 8)
    + T(two_tone("M36,30 Q64,20 92,30 Q102,54 92,78 Q64,88 36,78 Q26,54 36,30 Z", "url(#P)", 3.4, 70)
        + lines("M44,36 Q64,44 84,36 M44,72 Q64,64 84,72 M44,36 Q52,54 44,72 M84,36 Q76,54 84,72", 2, 0.55)
        + rivets([(44, 36), (84, 36), (44, 72), (84, 72)], 2.2)
        + spec("M38,36 Q52,26 64,25", 2.2, 0.8), 2, -18, 12, 0.8)
    + zap("M56,84 L60,78 M84,84 L80,78", 1.6, 4))

V2["bivouac_r"] = (
    # Inflate: a quilted dome tent puffs up on the ground, ripcord pulled.
    _b1_disc(58, 82, 42, 12)
    + two_tone("M22,82 Q20,34 58,28 Q96,34 94,82 Q58,92 22,82 Z", "url(#P)", 3.4, 66)
    + lines("M28,62 Q58,52 90,62 M38,40 Q58,32 80,40 M58,28 Q46,56 48,88 M58,28 Q72,56 70,88", 2, 0.5)
    + spec("M30,72 Q30,42 54,32", 2.4, 0.75)
    + ink('<rect x="52" y="68" width="14" height="18" rx="7"/>', "#0E1322", 2.4)
    + _b1_rope("M22,52 Q14,40 22,28", 3.5, "url(#C)")
    + f'<circle cx="24" cy="22" r="7" fill="none" stroke="{INK}" stroke-width="7"/><circle cx="24" cy="22" r="7" fill="none" stroke="url(#C)" stroke-width="3.5"/>'
    + zap("M92,24 L100,16 M104,40 L112,36 M80,16 L82,10", 2, 4.5))


# ---------------------------------------------------------------- Bloom (sustain enchanter)
def _b1_leaf(x, y, rot=0, s=1.0, mat="url(#P)", w=2.6):
    """A leaf from its stem point (x, y), pointing up before rotation."""
    el = (ink('<path d="M0,0 Q16,-16 0,-40 Q-16,-16 0,0 Z"/>', mat, w / s)
          + f'<path d="M0,-2 Q2,-20 0,-34" fill="none" stroke="{INK}" stroke-width="{1.6 / s:.2f}" opacity="0.6"/>'
          + spec("M-4,-8 Q-10,-20 -2,-34", 1.4 / s, 0.6))
    return f'<g transform="translate({x},{y}) rotate({rot}) scale({s})">{el}</g>'


V2["bloom_passive"] = (
    # Pollinate: a flower in full bloom shedding glowing pollen to everyone nearby.
    _b1_leaf(52, 100, -60, 0.8) + _b1_leaf(76, 100, 60, 0.8)
    + ink('<path d="M60,104 Q60,84 64,72 L68,72 Q66,84 68,104 Z"/>', "url(#Pd)", 2.4)
    + ''.join(_b1_rot(two_tone("M64,58 Q48,40 54,24 Q64,16 74,24 Q80,40 64,58 Z", "url(#W)", 3, 66), a, 64, 58) for a in (0, 72, 144, 216, 288))
    + ink('<circle cx="64" cy="58" r="12"/>', "url(#P)", 3)
    + lamp(64, 58, 5)
    + ''.join(lamp(x, y, 2.4) for x, y in ((22, 34), (106, 30), (20, 70), (108, 74)))
    + spec("M34,46 Q36,32 46,28", 1.6, 0.5))

V2["bloom_q"] = (
    # Graft: a cutting bound onto a branch with a band; it takes and sprouts a fresh leaf.
    two_tone("M18,98 Q40,84 58,72 L66,82 Q48,96 26,108 Z", "url(#C)", 3.2, 40)
    + two_tone("M58,72 Q76,58 100,34 L108,42 Q86,68 66,82 Z", "url(#Pd)", 3.2, 84)
    + _b1_rot(ink('<rect x="52" y="68" width="22" height="18" rx="4"/>', "url(#W)", 2.8) + lines("M56,72 L56,82 M63,72 L63,82 M70,72 L70,82", 1.6, 0.5), -40, 62, 77)
    + _b1_leaf(86, 54, -20, 0.8) + _b1_leaf(98, 40, 50, 0.6)
    + spec("M22,98 Q40,86 56,74", 1.6, 0.6)
    + sym("plus", 30, 36, 0.9))

V2["bloom_w"] = (
    # Spore Cloud: a fat mushroom puffs a choking cloud of spores over the ground.
    _b1_disc(56, 88, 42, 12)
    + _b1_puff([(34, 30, 12), (54, 22, 10), (74, 28, 12), (90, 40, 9), (22, 46, 8)], "url(#Pd)", 2.4)
    + ink('<path d="M50,88 Q48,70 52,60 L66,60 Q70,72 68,88 Z"/>', "url(#W)", 3)
    + two_tone("M28,64 Q30,38 58,36 Q88,38 90,64 Q58,72 28,64 Z", "url(#P)", 3.4, 64)
    + ink('<circle cx="44" cy="50" r="4"/><circle cx="62" cy="44" r="3.5"/><circle cx="76" cy="52" r="4"/>', "url(#W)", 1.8)
    + spec("M34,58 Q38,44 52,40", 2, 0.7)
    + ''.join(lamp(x, y, 2.2) for x, y in ((40, 34), (64, 26), (84, 36), (26, 48))))

_b1_c = uid("b1")
V2["bloom_e"] = (
    # Bark Weave: a shield of woven bark strips, a living leaf growing from its rim.
    plate("heater", "url(#C)", 3.5)
    + f'<clipPath id="{_b1_c}"><path d="{SHAPE["heater"]}"/></clipPath><g clip-path="url(#{_b1_c})">'
    + ''.join(lines(f"M20,{y} L108,{y}", 6, 0.45) for y in (40, 56, 72, 88))
    + ''.join(lines(f"M{x},14 L{x},114", 2.4, 0.5) for x in (46, 64, 82))
    + '</g>'
    + f'<path d="{SHAPE["heater"]}" fill="none" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round"/>'
    + ''.join(ink(f'<rect x="{x - 4}" y="{y - 5}" width="8" height="10" rx="2"/>', "url(#Pd)", 1.6) for x, y in ((46, 48), (82, 48), (64, 64), (46, 80), (82, 80)))
    + _b1_leaf(92, 30, 40, 0.8) + _b1_leaf(36, 28, -40, 0.65)
    + spec("M32,32 L62,21", 1.8, 0.75)
    + lamp(64, 64, 3.2))

V2["bloom_r"] = (
    # Verdant Ring: a wreath of leaves springs up around the team, healing all inside.
    _b1_disc(56, 72, 42, 17)
    + ''.join(_b1_leaf(round(56 + 36 * _b1_math.cos(_b1_math.radians(a)), 1), round(70 + 15 * _b1_math.sin(_b1_math.radians(a)), 1), a + 180, 0.58)
              for a in sorted(range(0, 360, 30), key=lambda a: _b1_math.sin(_b1_math.radians(a))))
    + sym("plus", 56, 50, 1.4)
    + glow('<ellipse cx="56" cy="72" rx="20" ry="7" fill="none" stroke="ACC" stroke-width="3" opacity="0.55"/>'))


# ---------------------------------------------------------------- Breach (front-line engage)
V2["breach_passive"] = (
    # Momentum: every cast throws a shield up; a kite plate driven forward on glowing chevrons.
    _b1_streak(14, 46, 26, 5) + _b1_streak(14, 82, 26, 5)
    + T(plate("kite", "url(#P)", 3.5), 4, 0, 0, 0.88)
    + ink('<path d="M50,40 L78,40 L74,92 L54,92 Z"/>', "url(#M)", 2.6)
    + sym("chev", 64, 56, 1.0) + sym("chev", 64, 78, 1.0)
    + rivets([(42, 38), (86, 38)], 2.2))

V2["breach_q"] = (
    # Breaching Charge: a battering ram drives in hard and lands in an impact.
    _b1_streak(14, 48, 30, 6) + _b1_streak(16, 64, 32, 7) + _b1_streak(14, 80, 30, 6)
    + two_tone("M30,50 L74,50 L74,78 L30,78 Z", "url(#M)", 3.2, 64, True)
    + ink('<path d="M74,46 L84,46 L100,64 L84,82 L74,82 Z"/>', "url(#Md)", 3.2)
    + ink('<rect x="38" y="46" width="10" height="36" rx="2"/><rect x="58" y="46" width="10" height="36" rx="2"/>', "url(#P)", 2.6)
    + spec("M32,53.5 L72,53.5", 1.8, 0.8) + spec("M78,50 L90,62", 1.4, 0.6)
    + _b1_burst(102, 64, 14, 6, 8, 10))

V2["breach_w"] = (
    # Shockwave: an armored fist slams the deck, a shock ring blasting everyone away.
    _b1_disc(58, 90, 44, 12)
    + glow('<ellipse cx="58" cy="90" rx="30" ry="8" fill="none" stroke="ACC" stroke-width="5" opacity="0.5"/>'
           '<ellipse cx="58" cy="90" rx="30" ry="8" fill="none" stroke="#FFFFFF" stroke-width="2"/>')
    + T(gauntlet(), -6, -6, 180, 0.66)
    + _b1_trail(30, 74, 14, 76, 5) + _b1_trail(86, 74, 102, 72, 5)
    + zap("M22,60 L14,56 M94,60 L104,54", 1.8, 4.5))

V2["breach_e"] = (
    # Assault Plating: a heavy chest plate bolted on over the hull, spiked pauldrons.
    ink('<path d="M30,28 L18,16 L42,22 Z"/><path d="M98,28 L110,16 L86,22 Z"/>', "url(#M)", 2.6)
    + plate("chest", "url(#P)", 3.5)
    + ink('<path d="M24,30 Q34,18 50,24 L46,44 Q32,44 24,30 Z"/><path d="M104,30 Q94,18 78,24 L82,44 Q96,44 104,30 Z"/>', "url(#M)", 3)
    + plate_rows(46, 82, (52, 70), 12, "url(#M)")
    + rivets([(42, 32), (86, 32)], 2)
    + spec("M28,30 Q34,22 46,25", 1.6, 0.8)
    + lamp(64, 40, 4))

V2["breach_r"] = (
    # Hull Breach: Breach tears straight through a hull wall, plates bursting apart.
    two_tone("M14,18 L52,18 L46,42 L58,56 L44,78 L52,108 L14,108 Z", "url(#M)", 3.2, 36)
    + two_tone("M114,18 L80,18 L86,38 L74,56 L84,82 L80,90 L90,90 L90,18 Z", "url(#Md)", 3.2, 100)
    + rivets([(22, 26), (22, 98), (40, 26), (106, 26)], 2.2)
    + lines("M18,62 L42,62 M94,52 L110,52", 2, 0.5)
    + _b1_burst(64, 60, 24, 9, 8, 8)
    + _b1_rock(100, 72, 6, 10, "url(#M)", 2.2) + _b1_rock(30, 92, 5, 30, "url(#P)", 2) + _b1_rock(76, 102, 5, 60, "url(#M)", 2))


# ---------------------------------------------------------------- Bulkhead (peeling warden)
def _b1_hazard(x, y, w, h, clipid):
    """Hazard stripes (paint and ink) inside a rect."""
    out = f'<clipPath id="{clipid}"><rect x="{x}" y="{y}" width="{w}" height="{h}"/></clipPath><g clip-path="url(#{clipid})">'
    out += f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#P)"/>'
    out += ''.join(f'<path d="M{x + i},{y + h} L{x + i + h},{y} L{x + i + h + 6},{y} L{x + i + 6},{y + h} Z" fill="#14161E"/>' for i in range(-h, w + h, 12))
    return out + '</g>' + f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="none" stroke="{INK}" stroke-width="2.4"/>'


V2["bulkhead_passive"] = (
    # Reinforced: every cast locks shields over Bulkhead and the crew beside it.
    _b1_shield(44, 60, 0.6, "url(#M)")
    + _b1_shield(84, 60, 0.6, "url(#M)")
    + _b1_shield(64, 70, 0.72, "url(#P)")
    + ink('<rect x="50" y="62" width="28" height="9" rx="3"/>', "url(#Md)", 2.2)
    + rivets([(54, 66.5), (74, 66.5)], 1.8)
    + lamp(64, 84, 3.6))

V2["bulkhead_q"] = (T(
    # Blast Door: a hazard-striped blast door slams shut and shoves divers back out.
    ink('<path d="M24,16 L98,16 L98,96 L24,96 Z"/>', "url(#Md)", 3.2)
    + two_tone("M30,24 L60,24 L60,92 L30,92 Z", "url(#M)", 3, 48)
    + two_tone("M62,24 L92,24 L92,92 L62,92 Z", "url(#M)", 3, 80)
    + _b1_hazard(30, 60, 30, 12, uid("b1")) + _b1_hazard(62, 60, 30, 12, uid("b1"))
    + rivets([(36, 30), (54, 30), (68, 30), (86, 30), (36, 86), (54, 86), (68, 86), (86, 86)], 2)
    + spec("M33,28 L33,56", 1.6, 0.7) + spec("M65,28 L65,56", 1.6, 0.7)
    + zap("M61,26 L61,90", 1.6, 4)
    + _b1_trail(22, 40, 12, 40, 5) + _b1_trail(22, 54, 12, 54, 5)
    + _b1_trail(100, 40, 112, 40, 5) + _b1_trail(100, 54, 112, 54, 5), -4, -4, 0, 0.92))

V2["bulkhead_w"] = (T(
    # Seal Off: a round pressure hatch dogged shut, its seal glowing all the way round.
    glow('<circle cx="62" cy="62" r="44" fill="none" stroke="ACC" stroke-width="6" opacity="0.4"/>')
    + two_tone("M62,20 A42,42 0 1 1 61.9,20 Z", "url(#M)", 3.4, 74)
    + ink('<circle cx="62" cy="62" r="30"/>', "url(#P)", 3)
    + ink('<circle cx="62" cy="62" r="11"/>', "url(#Gl)", 2.6)
    + f'<circle cx="62" cy="62" r="20" fill="none" stroke="{INK}" stroke-width="7"/><circle cx="62" cy="62" r="20" fill="none" stroke="url(#Md)" stroke-width="3.5"/>'
    + ink('<rect x="59" y="38" width="6" height="10" rx="1"/><rect x="59" y="76" width="6" height="10" rx="1"/><rect x="38" y="59" width="10" height="6" rx="1"/><rect x="76" y="59" width="10" height="6" rx="1"/>', "url(#Md)", 1.8)
    + rivets([(62, 25), (99, 62), (62, 99), (25, 62), (36, 36), (88, 36), (36, 88), (88, 88)], 2.2)
    + spec("M27,54 A36,36 0 0 1 54,27", 2, 0.75) + spec("M56,58 A6,6 0 0 1 60,54", 1.6, 0.8)
    + zap("M90,30 A42,42 0 0 1 104,62", 2, 5), -4, -4, 0, 0.92))

V2["bulkhead_e"] = (
    # Pressure Leak: a cracked pipe vents a heavy cloud of gas over the floor.
    _b1_disc(58, 90, 40, 11)
    + ink('<path d="M26,90 Q16,80 28,72 Q24,60 40,60 Q44,48 58,52 Q70,44 78,56 Q94,56 90,70 Q100,80 88,90 Z"/>', "url(#Gl)", 2.8)
    + lines("M34,76 Q42,70 50,76 Q58,82 66,74 M44,64 Q52,58 60,64 M70,82 Q78,76 84,82", 2, 0.5, "#FFFFFF")
    + spec("M24,74 Q26,64 38,62", 1.8, 0.6)
    + two_tone("M14,26 L114,26 L114,44 L14,44 Z", "url(#M)", 3.2, 36, True)
    + ink('<rect x="28" y="22" width="10" height="26" rx="2"/><rect x="88" y="22" width="10" height="26" rx="2"/>', "url(#Md)", 2.6)
    + spec("M16,29.5 L112,29.5", 1.6, 0.75)
    + ink('<path d="M56,44 L60,36 L64,42 L68,34 L70,44 Z"/>', "#0A0E18", 2)
    + zap("M62,46 L58,54 M66,46 L70,54", 1.8, 4.5))

V2["bulkhead_r"] = (
    # Decompression: the floor hatch blows open; air and debris burst out in a ring.
    _b1_disc(54, 86, 40, 13)
    + glow('<ellipse cx="54" cy="86" rx="33" ry="10" fill="none" stroke="ACC" stroke-width="4" opacity="0.5"/>'
           '<ellipse cx="54" cy="86" rx="33" ry="10" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-dasharray="6 5"/>')
    + ink('<ellipse cx="54" cy="84" rx="18" ry="6"/>', "#0A0E18", 3)
    + zap("M40,80 L26,64 M68,80 L84,64 M54,76 L54,70", 2, 5)
    + T(two_tone("M64,30 A30,30 0 1 1 63.9,30 Z", "url(#M)", 3.6, 72)
        + ink('<circle cx="64" cy="60" r="18"/>', "url(#P)", 3)
        + f'<path d="M50,60 L78,60 M64,46 L64,74" stroke="{INK}" stroke-width="7"/><path d="M50,60 L78,60 M64,46 L64,74" stroke="url(#M)" stroke-width="3.5"/>'
        + spec("M38,52 A26,26 0 0 1 56,34", 2, 0.7), -10, -26, -20, 0.72)
    + _b1_rock(22, 36, 6, 0, "url(#M)", 2.2) + _b1_rock(96, 30, 6, 30, "url(#M)", 2.2) + _b1_rock(100, 56, 4.5, 10, "url(#M)", 2))


# ---------------------------------------------------------------- Cadence (tempo enchanter)
V2["cadence_passive"] = (
    # Harmony: a metronome ticking in time, its pendulum swinging between two lit beats.
    zap("M36,30 A44,44 0 0 1 50,20 M92,30 A44,44 0 0 0 78,20", 2, 5)
    + two_tone("M50,22 L78,22 L96,104 L32,104 Z", "url(#P)", 3.4, 68)
    + ink('<path d="M54,36 L74,36 L84,86 L44,86 Z"/>', "#0E1322", 2.4)
    + lines("M50,76 L78,76 M52,66 L76,66 M54,56 L74,56", 1.4, 0.4, "#FFFFFF")
    + ink('<rect x="28" y="100" width="72" height="9" rx="3"/>', "url(#Md)", 2.6)
    + _b1_rot(ink('<rect x="61" y="24" width="6" height="60" rx="2"/>', "url(#M)", 2.2)
              + ink('<path d="M56,38 L72,38 L70,50 L58,50 Z"/>', "url(#C)", 2.2), 18, 64, 82)
    + ink('<circle cx="64" cy="82" r="4"/>', "url(#M)", 2)
    + spec("M52,26 L36,98", 1.8, 0.6)
    + lamp(22, 44, 3.6) + lamp(106, 44, 3.6))

def _b1_dome(x, y, r, mat):
    """A small half-dome unit sitting on a base line at y."""
    return (two_tone(f"M{x - r},{y} Q{x - r},{y - r * 1.2} {x},{y - r * 1.2} Q{x + r},{y - r * 1.2} {x + r},{y} Z", mat, 3, x + r * 0.3)
            + ink(f'<rect x="{x - r - 3}" y="{y - 2}" width="{2 * r + 6}" height="7" rx="3"/>', "url(#Md)", 2.4)
            + spec(f"M{x - r * 0.75},{y - r * 0.3} Q{x - r * 0.7},{y - r * 1.0} {x - r * 0.1},{y - r * 1.08}", 1.8, 0.7))


V2["cadence_q"] = (
    # Carrier: a signal puck bouncing ally to enemy, healing one and hurting the other.
    zap("M30,64 Q32,40 50,34 M80,34 Q96,42 92,62", 2, 5)
    + _b1_dome(28, 92, 16, "url(#W)") + _b1_dome(92, 84, 14, "url(#Md)")
    + sym("plus", 28, 80, 0.6) + sym("cross", 92, 72, 0.5)
    + T(ink('<ellipse cx="64" cy="70" rx="22" ry="10"/>', "url(#Md)", 3)
        + ink('<ellipse cx="64" cy="62" rx="22" ry="10"/>', "url(#P)", 3)
        + ink('<rect x="61" y="38" width="6" height="20" rx="2"/>', "url(#M)", 2.2)
        + spec("M46,60 Q52,54 62,53", 1.8, 0.75), 2, -26, 0, 0.9)
    + lamp(66, 26, 3.6))

V2["cadence_w"] = (
    # Uptempo: a drum on the ground beats the group's tempo up, speed chevrons rising off it.
    _b1_disc(58, 90, 42, 12)
    + two_tone("M30,60 L86,60 L86,86 Q58,96 30,86 Z", "url(#P)", 3.4, 70)
    + ink('<ellipse cx="58" cy="60" rx="28" ry="9"/>', "url(#W)", 3)
    + lines("M34,66 L42,86 M50,68 L44,90 M66,68 L74,90 M82,66 L76,88", 2, 0.55, "url(#M)")
    + ink('<path d="M30,62 L30,68 Q58,78 86,68 L86,62"/>', "none", 2.4).replace('fill="none"', 'fill="none"')
    + _b1_rot(ink('<rect x="56" y="20" width="6" height="42" rx="3"/>', "url(#C)", 2.2), -30, 59, 56)
    + _b1_rot(ink('<rect x="56" y="20" width="6" height="42" rx="3"/>', "url(#C)", 2.2), 30, 59, 56)
    + sym("chev", 98, 60, 0.8).replace("translate(98,60)", "translate(98,60) rotate(-90)")
    + sym("chev", 98, 38, 0.8).replace("translate(98,38)", "translate(98,38) rotate(-90)")
    + spec("M34,66 L34,84", 1.6, 0.6))

V2["cadence_e"] = (
    # Static: a speaker blares a straight line of static that silences what it crosses.
    glow('<path d="M44,50 L114,42 L114,82 L44,74 Z" fill="ACC" opacity="0.18"/>')
    + zap("M44,62 L54,52 L60,72 L68,50 L76,74 L84,48 L92,72 L100,52 L108,64", 2, 5)
    + two_tone("M14,40 L44,40 L44,86 L14,86 Z", "url(#Md)", 3.2, 34)
    + ink('<circle cx="29" cy="56" r="10"/><circle cx="29" cy="76" r="6"/>', "url(#M)", 2.6)
    + ink('<circle cx="29" cy="56" r="4"/>', "#0E1322", 1.8)
    + spec("M17,44 L41,44", 1.4, 0.6)
    + sym("cross", 100, 26, 0.8))

V2["cadence_r"] = (
    # Open Channel: a studio microphone goes live, broadcasting to the whole crew.
    zap("M34,36 Q26,48 34,60 M24,28 Q12,48 24,68 M94,36 Q102,48 94,60 M104,28 Q116,48 104,68", 2, 5)
    + ink('<rect x="58" y="74" width="12" height="22" rx="2"/>', "url(#M)", 2.6)
    + ink('<path d="M40,100 L88,100 L84,108 L44,108 Z"/>', "url(#Md)", 2.6)
    + f'<path d="M44,50 Q44,76 64,76 Q84,76 84,50" fill="none" stroke="{INK}" stroke-width="9"/><path d="M44,50 Q44,76 64,76 Q84,76 84,50" fill="none" stroke="url(#M)" stroke-width="4.5"/>'
    + two_tone("M50,30 Q50,16 64,16 Q78,16 78,30 L78,58 Q78,68 64,68 Q50,68 50,58 Z", "url(#P)", 3.4, 68)
    + lines("M52,30 L76,30 M51,38 L77,38 M51,46 L77,46 M51,54 L77,54", 1.8, 0.6)
    + spec("M54,24 Q56,19 62,19", 1.8, 0.8) + spec("M53,30 L53,58", 1.6, 0.55)
    + lamp(64, 84, 3.2))


# ---------------------------------------------------------------- Capcom (mission control enchanter)
def _b1_crate(x, y, s=1.0, mark=None, mat="url(#P)"):
    """A supply crate: painted box with steel corner frame, centred on (x, y)."""
    el = (two_tone("M40,42 L88,42 L88,90 L40,90 Z", mat, 3.4, 72)
          + ink('<path d="M40,42 L88,42 L88,50 L40,50 Z"/><path d="M40,82 L88,82 L88,90 L40,90 Z"/>', "url(#M)", 2.4)
          + lines("M48,52 L80,80 M80,52 L48,80", 3, 0.45)
          + spec("M43,53 L43,79", 1.8, 0.6) + spec("M43,45.5 L85,45.5", 1.4, 0.8)
          + rivets([(44, 46), (84, 46), (44, 86), (84, 86)], 1.8))
    out = T(el, x - 64, y - 66, 0, s)
    if mark:
        out += sym(mark, x, y, 0.6 * s)
    return out


V2["capcom_passive"] = (
    # Manifest: the drop manifest on a clipboard, cycling heal, shield, speed.
    two_tone("M30,22 L98,22 L98,108 L30,108 Z", "url(#P)", 3.4, 82)
    + ink('<path d="M38,30 L90,30 L90,100 L38,100 Z"/>', "url(#W)", 2.6)
    + ink('<rect x="50" y="14" width="28" height="14" rx="3"/>', "url(#M)", 2.8)
    + ink('<rect x="44" y="40" width="14" height="14" rx="2"/><rect x="44" y="60" width="14" height="14" rx="2"/><rect x="44" y="80" width="14" height="14" rx="2"/>', "url(#Md)", 2.2)
    + sym("plus", 51, 47, 0.5) + sym("ring", 51, 67, 0.5) + sym("chev", 51, 87, 0.45)
    + lines("M64,44 L84,44 M64,50 L78,50 M64,64 L84,64 M64,70 L76,70 M64,84 L84,84 M64,90 L74,90", 2.2, 0.55)
    + spec("M54,17.5 L74,17.5", 1.4, 0.8) + spec("M33,26 L33,104", 1.6, 0.55))

V2["capcom_q"] = (
    # Drop Crate: a supply crate floats down to an ally under its parachute.
    f'<path d="M30,40 L52,72 M98,40 L76,72 M64,42 L64,70" stroke="{INK}" stroke-width="4.5"/><path d="M30,40 L52,72 M98,40 L76,72 M64,42 L64,70" stroke="url(#W)" stroke-width="2"/>'
    + two_tone("M24,42 Q26,12 64,12 Q102,12 104,42 Q94,36 84,42 Q74,36 64,42 Q54,36 44,42 Q34,36 24,42 Z", "url(#P)", 3.2, 70)
    + lines("M44,40 Q44,22 56,14 M84,40 Q84,22 72,14", 2, 0.5)
    + spec("M30,36 Q34,18 56,15", 1.8, 0.7)
    + _b1_crate(64, 86, 0.62, "plus"))

V2["capcom_w"] = (
    # Comms Burst: a megaphone blasts a line of jamming noise that silences.
    zap("M80,46 Q88,60 80,74 M92,38 Q104,60 92,82 M104,32 Q118,60 104,88", 2.2, 5.5)
    + ink('<path d="M30,72 L42,72 L46,94 L34,94 Z"/>', "url(#Md)", 2.8)
    + two_tone("M24,52 L40,52 L74,30 L74,90 L40,68 L24,68 Z", "url(#P)", 3.4, 60, True)
    + ink('<path d="M70,30 L78,28 L78,92 L70,90 Z"/>', "url(#M)", 2.8)
    + ink('<rect x="16" y="50" width="12" height="20" rx="3"/>', "url(#M)", 2.6)
    + spec("M42,55 L70,36", 1.8, 0.7))

V2["capcom_e"] = (
    # Homing Beacon: a beacon planted at an ally's feet calls the supply drops straight to them.
    _b1_disc(58, 92, 38, 11)
    + glow('<ellipse cx="58" cy="92" rx="24" ry="7" fill="none" stroke="ACC" stroke-width="3.5" opacity="0.55"/>')
    + ink('<path d="M54,64 L62,64 L60,96 L56,96 Z"/>', "url(#Md)", 2.6)
    + two_tone("M44,46 Q44,40 50,40 L66,40 Q72,40 72,46 L72,64 Q72,70 66,70 L50,70 Q44,70 44,64 Z", "url(#P)", 3.2, 62)
    + ink('<rect x="49" y="47" width="18" height="10" rx="2"/>', "#0A0E18", 2)
    + glow('<rect x="51" y="49" width="14" height="6" rx="1" fill="url(#L)"/>')
    + ink('<rect x="55" y="30" width="6" height="12" rx="2"/>', "url(#M)", 2.2)
    + spec("M47,46 L47,64", 1.6, 0.6)
    + lamp(58, 26, 4.5)
    + zap("M42,18 Q36,26 42,34 M74,18 Q80,26 74,34 M34,12 Q26,26 34,40 M82,12 Q90,26 82,40", 2, 4.5)
    + sym("chev", 100, 28, 0.8).replace("translate(100,28)", "translate(100,28) rotate(90)")
    + sym("chev", 100, 50, 0.8).replace("translate(100,50)", "translate(100,50) rotate(90)"))

V2["capcom_r"] = (
    # Resupply: a whole stack of crates drops on the team at once.
    _b1_disc(56, 100, 36, 8)
    + zap("M24,44 L24,58 M40,44 L40,58 M70,44 L70,58 M86,44 L86,58 M48,14 L48,24 M64,14 L64,24", 2, 4.5)
    + _b1_crate(32, 78, 0.6, "plus") + _b1_crate(78, 78, 0.6, "ring")
    + _b1_crate(56, 44, 0.6, "chev"))


# ---------------------------------------------------------------- Chorus (tempo enchanter)
V2["chorus_passive"] = (
    # Harmonics: a tuning fork rings two chords: a calm one that shields, a harsh one that hurts.
    zap("M38,30 Q28,46 38,62 M28,24 Q14,46 28,68", 2, 5)
    + zap("M90,26 L98,34 L92,42 L100,50 L94,58 L102,66", 2, 5)
    + two_tone("M50,20 L60,20 L60,62 Q60,70 64,70 Q68,70 68,62 L68,20 L78,20 L78,64 Q78,82 64,82 Q50,82 50,64 Z", "url(#M)", 3.2, 66)
    + ink('<rect x="58" y="80" width="12" height="26" rx="3"/>', "url(#P)", 2.8)
    + ink('<circle cx="64" cy="108" r="5"/>', "url(#M)", 2.4)
    + spec("M53,24 L53,64", 1.6, 0.8) + spec("M71,24 L71,58", 1.2, 0.5)
    + sym("ring", 24, 88, 0.6) + sym("bolt", 104, 88, 0.6))

V2["chorus_q"] = (
    # Uplink: a relay mast beams up to an ally and kicks their speed up.
    ink('<path d="M38,104 L54,40 L74,40 L90,104 L78,104 L68,56 L60,56 L50,104 Z"/>', "url(#Md)", 3)
    + lines("M52,90 L72,70 M56,70 L76,90 M54,60 L74,60", 2.2, 0.6, "url(#M)")
    + ink('<rect x="48" y="34" width="32" height="10" rx="3"/>', "url(#P)", 2.8)
    + ink('<path d="M56,34 L60,22 L68,22 L72,34 Z"/>', "url(#M)", 2.6)
    + spec("M52,38 L76,38", 1.4, 0.7)
    + lamp(64, 20, 4.5)
    + zap("M64,14 L64,6", 2.4, 6)
    + sym("chev", 26, 56, 0.8).replace("translate(26,56)", "translate(26,56) rotate(-90)")
    + sym("chev", 26, 36, 0.8).replace("translate(26,36)", "translate(26,36) rotate(-90)")
    + sym("chev", 102, 56, 0.8).replace("translate(102,56)", "translate(102,56) rotate(-90)")
    + sym("chev", 102, 36, 0.8).replace("translate(102,36)", "translate(102,36) rotate(-90)"))

V2["chorus_w"] = (
    # Patch Note: a music note bandaged up with a strip of tape, mended and ringing.
    ink('<path d="M64,22 L70,20 Q90,28 96,46 Q86,36 70,36 L70,86 L64,86 Z"/>', "url(#P)", 3.2)
    + two_tone("M30,88 Q30,74 50,72 Q68,72 70,84 Q70,98 50,100 Q30,100 30,88 Z", "url(#P)", 3.4, 56)
    + spec("M36,84 Q40,76 52,76", 2, 0.75) + spec("M66,26 L66,80", 1.4, 0.6)
    + _b1_rot(ink('<rect x="48" y="48" width="38" height="14" rx="3"/>', "url(#W)", 2.6)
              + ink('<rect x="60" y="51" width="14" height="8" rx="1"/>', "url(#C)", 1.6)
              + lines("M52,52 L52,58 M82,52 L82,58", 1.6, 0.4), -18, 67, 55)
    + sym("plus", 96, 76, 0.75))

V2["chorus_e"] = (
    # Feedback: a screeching sound blast flies out in three heavy rings, the front one jagged with distortion.
    _b1_streak(12, 46, 24, 5) + _b1_streak(10, 62, 24, 6) + _b1_streak(12, 78, 24, 5)
    + _p1_band(22, 60, 22, 9, 46)
    + _p1_band(22, 60, 40, 12, 46)
    + _p1_band(22, 60, 60, 16, 42, True)
    + zap(_p1_arc(22, 60, 60, 36), 2, 5)
    + sym("chev", 102, 30, 0.55).replace("translate(102,30)", "translate(102,30) rotate(90)"))

V2["chorus_r"] = (
    # Broadcast: signal bars max out and send a healing chord to every ally.
    ''.join(two_tone(f"M{x},{y} L{x + 14},{y} L{x + 14},104 L{x},104 Z", "url(#P)", 3, x + 10) + spec(f"M{x + 3},{y + 3} L{x + 3},100", 1.4, 0.6)
            for x, y in ((18, 82), (36, 68), (54, 52), (72, 36)))
    + ink('<rect x="14" y="102" width="76" height="8" rx="3"/>', "url(#Md)", 2.6)
    + zap("M88,30 Q96,20 106,22 M92,40 Q104,34 112,40", 2, 5)
    + sym("plus", 100, 64, 1.1))
