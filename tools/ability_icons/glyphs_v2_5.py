# Hand-drawn v2 (Lit Hull) ability glyphs, batch 5. Exec'd by gen_v2.py after glyphs_v2.py, so every
# helper of gen_v2.py, the item motif kit and glyphs.py is in scope. Helpers here are prefixed _b5_.


def _b5_sphere(cx, cy, r, mat="url(#P)", w=3.2):
    """A lit ball: paint, a shaded lower-right crescent, a spec arc top-left, an accent rim bottom-right."""
    c = uid("b5")
    return (f'<clipPath id="{c}"><circle cx="{cx}" cy="{cy}" r="{r}"/></clipPath>'
            + ink(f'<circle cx="{cx}" cy="{cy}" r="{r}"/>', mat, w)
            + f'<g clip-path="url(#{c})"><circle cx="{cx - r * 0.35:.1f}" cy="{cy - r * 0.35:.1f}" r="{r * 1.15:.1f}" fill="none" stroke="#10131E" stroke-width="{r * 0.5:.1f}" opacity="0.45" transform="translate({r * 0.55:.1f},{r * 0.55:.1f})"/></g>'
            + f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{INK}" stroke-width="{w}"/>'
            + spec(f"M{cx - r * 0.72:.1f},{cy - r * 0.2:.1f} A{r * 0.75:.1f},{r * 0.75:.1f} 0 0 1 {cx - r * 0.2:.1f},{cy - r * 0.72:.1f}", max(1.4, r * 0.08), 0.75)
            + rim(f"M{cx + r * 0.82:.1f},{cy + r * 0.3:.1f} A{r * 0.88:.1f},{r * 0.88:.1f} 0 0 1 {cx + r * 0.3:.1f},{cy + r * 0.82:.1f}", 1.8, 0.55))


def _b5_ground(cx, cy, rx, ry, mat="url(#Pd)", w=3):
    """A zone: a painted disc seen at an angle, inked rim, lit back edge."""
    return (ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/>', mat, w)
            + spec(f"M{cx - rx * 0.8:.1f},{cy - ry * 0.55:.1f} Q{cx - rx * 0.3:.1f},{cy - ry * 1.02:.1f} {cx + rx * 0.2:.1f},{cy - ry * 0.95:.1f}", 1.6, 0.5)
            + rim(f"M{cx + rx * 0.2:.1f},{cy + ry * 0.95:.1f} Q{cx + rx * 0.7:.1f},{cy + ry * 0.7:.1f} {cx + rx * 0.95:.1f},{cy + ry * 0.2:.1f}", 1.8, 0.55))


def _b5_band(d, w=7, mat="url(#Pe)"):
    """A thick inked band along a path (rings, cables, hoops)."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 3.5}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{mat}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>')


def _b5_flame(x, y, s=1.0, mat="url(#P)"):
    """A solid painted flame tongue standing on (x, y), with a small glowing core."""
    p = lambda a, b: f"{x + a * s:.1f},{y + b * s:.1f}"
    return (ink(f'<path d="M{p(0, 0)} Q{p(-12, 0)} {p(-12, -12)} Q{p(-12, -24)} {p(-2, -36)} Q{p(-4, -24)} {p(4, -20)} Q{p(6, -30)} {p(2, -40)} Q{p(14, -28)} {p(12, -12)} Q{p(12, 0)} {p(0, 0)} Z"/>', mat, 2.6)
            + spec(f"M{p(-8, -6)} Q{p(-10, -18)} {p(-4, -28)}", 1.4, 0.6)
            + glow(f'<path d="M{p(0, -2)} Q{p(-5, -2)} {p(-5, -8)} Q{p(-4, -14)} {p(0, -18)} Q{p(5, -12)} {p(5, -8)} Q{p(5, -2)} {p(0, -2)} Z" fill="url(#E)"/>'))


def _b5_streak(d, w=6, o=1.0):
    """A painted (not glowing) speed streak: ink under an accent stroke with a pale core."""
    return (f'<g opacity="{o}"><path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 3.4}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="ACC" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{max(1.2, w * 0.28):.1f}" stroke-linecap="round" opacity="0.5"/></g>')


def _b5_kestrel(x=64, y=64, r=0, s=1.0):
    """Perihelion's sun-grazer: a swept steel dart with painted wings, nose up before T()."""
    body = (ink('<path d="M64,24 L36,74 L54,66 L64,82 L74,66 L92,74 Z"/>', "url(#P)", 3)
            + two_tone("M64,20 L72,60 L64,78 L56,60 Z", "url(#M)", 2.8, 64)
            + spec("M58,58 L63,28", 1.4, 0.8) + rim("M86,70 L74,62", 1.6, 0.6)
            + lamp(64, 52, 3))
    return T(body, x - 64, y - 64, r, s)


# ---------------------------------------------------------------- Perihelion (sun-grazer duelist, orange)
def _b5_burst(cx, cy, ro, ri, n, rot=0):
    import math
    pts = []
    for i in range(2 * n):
        a = math.radians(rot + i * 180 / n)
        r = ro if i % 2 == 0 else ri
        pts.append(f"{cx + r * math.cos(a):.1f},{cy + r * math.sin(a):.1f}")
    return "M" + " L".join(pts) + " Z"


V2["perihelion_passive"] = (
    # Perihelion: her dart skims a blazing sun, hottest where it passes closest.
    ink(f'<path d="{_b5_burst(54, 70, 36, 24, 12, 8)}"/>', "url(#Pe)", 2.8)
    + _b5_sphere(54, 70, 23)
    + glow('<circle cx="54" cy="70" r="8" fill="url(#E)" opacity="0.8"/>')
    + zap("M76,44 Q86,40 92,46", 1.8, 5) + zap("M70,52 Q76,58 74,66", 1.6, 4)
    + _b5_kestrel(88, 36, 135, 0.7))

V2["perihelion_q"] = (
    # Swing In: a heater shield sweeps in on a hooked comet trail (dash in, take less damage).
    ink('<path d="M16,108 Q18,70 46,50 L56,66 Q32,78 28,108 Z"/>', "url(#Pd)", 2.8)
    + spec("M19,102 Q22,74 44,56", 1.4, 0.4)
    + zap("M14,80 Q18,64 32,54", 1.8, 4.5) + zap("M34,96 Q38,84 48,76", 1.6, 4)
    + T(plate("heater", "url(#P)", 4), 6, -10, 25, 0.68)
    + T(ink('<path d="M64,34 L76,52 L64,86 L52,52 Z"/>', "url(#M)", 2.8) + spec("M60,52 L64,40", 1.4, 0.8), 6, -10, 25, 0.68)
    + lamp(72, 54, 3.6)
    + zap("M100,24 L110,18 M104,36 L114,34", 1.6, 4))

V2["perihelion_w"] = (
    # Heat Flare: a ring of flame tongues bursts up around her ground disc.
    _b5_ground(60, 80, 46, 14)
    + _b5_flame(38, 72, 0.7) + _b5_flame(60, 68, 0.78) + _b5_flame(82, 72, 0.7)
    + _b5_flame(24, 86, 0.9) + _b5_flame(60, 96, 1.05) + _b5_flame(94, 86, 0.8)
    + zap("M20,40 L26,32 M104,40 L98,30 M60,22 L60,14", 1.6, 4))

V2["perihelion_e"] = (
    # Aphelion: the dart swings back out and away (up-left), trailing a heal.
    zap("M68,72 Q84,82 104,78", 2, 5) + zap("M58,84 Q70,96 88,96", 1.6, 4)
    + ink('<path d="M44,58 Q70,92 108,86 L106,78 Q74,80 52,52 Z"/>', "url(#Pd)", 2.4)
    + _b5_kestrel(44, 46, -45, 0.82)
    + ink('<path d="M84,22 L94,22 L94,32 L104,32 L104,42 L94,42 L94,52 L84,52 L84,42 L74,42 L74,32 L84,32 Z"/>', "url(#W)", 2.6)
    + glow('<path d="M87,28 L91,28 L91,35 L98,35 L98,39 L91,39 L91,46 L87,46 L87,39 L80,39 L80,35 L87,35 Z" fill="url(#E)"/>'))

V2["perihelion_r"] = (
    # Orbit Lock: a big padlock snapped shut, its dart circling the shackle on a tight orbit.
    zap("M14,40 A42,14 0 0 1 98,40", 2, 5).replace('<g ', '<g opacity="0.7" ')
    + _b5_band("M38,60 L38,40 Q38,18 56,18 Q74,18 74,40 L74,60", 9, "url(#M)")
    + spec("M38,46 L38,40 Q38,22 52,20", 2, 0.8)
    + two_tone("M26,56 L86,56 Q90,56 90,60 L90,100 Q90,104 86,104 L26,104 Q22,104 22,100 L22,60 Q22,56 26,56 Z", "url(#P)", 3.6, 66)
    + ink('<rect x="22" y="64" width="68" height="8" rx="2"/>', "url(#Pd)", 2.4)
    + spec("M26,59 L86,59", 1.8, 0.7) + rim("M87,78 L87,100", 1.8, 0.55)
    + rivets([(30, 68), (82, 68)], 2.2)
    + ink('<path d="M50,80 A8,8 0 1 1 62,80 L64,96 L48,96 Z"/>', "#0A0E18", 2.4)
    + glow('<path d="M52,82 A5,5 0 1 1 60,82 L61,93 L51,93 Z" fill="url(#E)"/>')
    + zap("M98,40 A42,14 0 0 1 14,40", 2.4, 6)
    + _b5_kestrel(98, 42, 100, 0.42))


# ---------------------------------------------------------------- Photon (mirror marksman, yellow)
def _b5_mirror(x, y, s=1.0, r=0):
    """Photon's mirror: a steel-framed hexagonal glass pane, upright around (x, y) before scale/turn."""
    pane = (ink('<path d="M64,26 L94,42 L94,78 L64,94 L34,78 L34,42 Z"/>', "url(#M)", 3.2)
            + ink('<path d="M64,34 L87,46 L87,74 L64,86 L41,74 L41,46 Z"/>', "url(#Gl)", 2.2)
            + '<path d="M44,62 L62,40 L70,44 L48,70 Z M52,76 L78,46 L82,50 L56,80 Z" fill="#FFFFFF" opacity="0.45"/>'
            + spec("M37,44 L63,30", 1.6, 0.8) + rim("M91,76 L66,90", 1.6, 0.6))
    return T(pane, x - 64, y - 60, r, s)


def _b5_stand(x, y, h=16):
    """A short steel post with splayed feet under a mirror, foot line at y."""
    return (ink(f'<rect x="{x - 4}" y="{y - h}" width="8" height="{h}" rx="2"/>', "url(#Md)", 2.6)
            + ink(f'<path d="M{x - 16},{y + 4} L{x - 4},{y - 4} L{x + 4},{y - 4} L{x + 16},{y + 4} Z"/>', "url(#P)", 2.6))


V2["photon_q"] = (
    # Place Mirror: a hex mirror pane planted on its stand, a set-down ring under the feet.
    _b5_ground(60, 100, 40, 9)
    + _b5_stand(60, 98, 22)
    + _b5_mirror(60, 54, 0.92)
    + lamp(60, 88, 3)
    + zap("M20,34 L28,40 M100,34 L92,40 M60,14 L60,22", 1.6, 4))

V2["photon_w"] = (
    # Focus: a scope lens with a lit reticle, three speed chevrons racing past it.
    lens(54, 58, 28, False, "url(#Gl)", True)
    + ink('<rect x="84" y="50" width="26" height="16" rx="4"/>', "url(#P)", 3)
    + spec("M88,53 L106,53", 1.4, 0.6)
    + sym("chev", 34, 104, 0.7) + sym("chev", 60, 104, 0.7))

V2["photon_e"] = (
    # Lightstep: a light boot blinks along a dashed beam into a standing mirror.
    _b5_mirror(86, 42, 0.6)
    + zap("M14,74 L26,70 M18,92 L30,86 M58,62 L70,54", 2, 5)
    + T(boot("light", 0), -18, 16, -20, 0.62)
    + sym("star", 84, 44, 0.45))

V2["photon_r"] = (
    # Laser: a long rail cannon fires a heavy beam that splits at a mirror into two branches.
    zap("M54,78 L86,56", 3.2, 9)
    + zap("M90,52 L112,20", 2, 5) + zap("M92,54 L116,62", 2, 5)
    + _b5_mirror(92, 54, 0.42, 30)
    + T(gun("rail", glowline=""), -18, 22, -34, 0.62))

V2["photon_passive"] = (
    # Reflection: a round strikes her mirror and bounces off to a second target.
    _b5_mirror(64, 50, 0.7)
    + zap("M20,98 L60,64 L104,92", 2.2, 6)
    + ink('<path d="M18,102 L26,90 L32,96 Z"/>', "url(#M)", 2.4)
    + _b5_sphere(100, 88, 9, "url(#Md)", 2.6)
    + sym("star", 60, 64, 0.5))


# ---------------------------------------------------------------- Quasar (beam mage with a captured star core, purple)
def _b5_emitter(x, y, r=0, s=1.0):
    """Quasar's beam emitter: a painted barrel with steel collars and a core at the muzzle, firing right."""
    e = (ink('<path d="M30,50 L58,46 L58,82 L30,78 Z"/>', "url(#Md)", 3)
         + two_tone("M50,42 L84,48 L84,80 L50,86 Z", "url(#P)", 3.2, 72, True)
         + ink('<rect x="60" y="40" width="8" height="48" rx="2"/>', "url(#M)", 2.4)
         + ink('<ellipse cx="86" cy="64" rx="7" ry="17"/>', "url(#M)", 2.8)
         + spec("M53,46 L82,51", 1.4, 0.7) + lamp(88, 64, 5))
    return T(e, x - 64, y - 64, r, s)


V2["quasar_passive"] = (
    # Feed: her star core sits in a steel cage, three charge cells filling beside it.
    T(orb(24, True), -12, -6)
    + ''.join(ink(f'<rect x="88" y="{y}" width="18" height="14" rx="3"/>', "url(#Md)", 2.6) for y in (32, 52, 72))
    + glow('<rect x="91" y="75" width="12" height="8" rx="2" fill="url(#L)"/><rect x="91" y="55" width="12" height="8" rx="2" fill="url(#L)"/>')
    + zap("M76,62 L86,62", 1.6, 4)
    + ink('<path d="M30,92 L74,92 L80,102 L24,102 Z"/>', "url(#Md)", 2.8)
    + spec("M30,95 L74,95", 1.2, 0.5))

V2["quasar_q"] = (
    # Pulse: a heavy emitter fires one long straight beam across the lane.
    glow('<rect x="68" y="55" width="48" height="18" rx="9" fill="ACC" opacity="0.5"/><rect x="68" y="60" width="48" height="8" rx="4" fill="#FFFFFF"/>')
    + zap("M84,46 L106,46 M84,82 L102,82", 1.4, 3.5)
    + _b5_emitter(36, 64, 0, 0.8))

V2["quasar_w"] = (
    # Lensing: a dark lens-mass bends her beam round a corner.
    _b5_band("M32,66 A34,12 0 0 1 100,66", 4, "url(#Pd)")
    + _b5_sphere(66, 66, 20, "url(#Md)")
    + zap("M14,40 L44,40 Q84,40 84,70 L82,88", 2.4, 7)
    + _b5_band("M32,66 A34,12 0 0 0 100,66", 4, "url(#Pe)")
    + ink('<path d="M74,88 L90,88 L82,102 Z"/>', "url(#M)", 2.4))

V2["quasar_e"] = (
    # Recoil: a burst goes off where she stood and her core-pod jumps back out of it.
    ink(f'<path d="{_b5_burst(84, 62, 24, 12, 8, 10)}"/>', "url(#Pe)", 2.8)
    + glow('<circle cx="84" cy="62" r="8" fill="url(#E)"/>')
    + zap("M58,48 L40,46 M60,62 L44,62 M58,76 L40,78", 2, 5)
    + _b5_sphere(28, 62, 14)
    + lamp(28, 62, 4))

def _b5_pol(cx, cy, r, deg):
    import math
    a = math.radians(deg)
    return f"{cx + r * math.cos(a):.1f},{cy + r * math.sin(a):.1f}"


V2["quasar_r"] = (
    # Quasar: from her star core low in the corner, one huge beam sweeps across the fight
    # (a painted sweep fan, fading ghost beams behind, a heavy arrow showing which way it turns).
    ink(f'<path d="M30,94 L{_b5_pol(30, 94, 80, -100)} A80,80 0 0 1 {_b5_pol(30, 94, 80, -22)} Z"/>', "url(#Pd)", 3).replace('<g ', '<g opacity="0.75" ')
    + spec(f"M{_b5_pol(30, 94, 76, -98)} A76,76 0 0 1 {_b5_pol(30, 94, 76, -70)}", 1.6, 0.45)
    + zap(f"M30,94 L{_b5_pol(30, 94, 76, -92)}", 1.6, 5).replace('<g ', '<g opacity="0.4" ')
    + zap(f"M30,94 L{_b5_pol(30, 94, 76, -66)}", 2, 7).replace('<g ', '<g opacity="0.65" ')
    + zap(f"M30,94 L{_b5_pol(30, 94, 80, -36)}", 4.2, 13)
    + _b5_band(f"M{_b5_pol(30, 94, 54, -96)} A54,54 0 0 1 {_b5_pol(30, 94, 54, -54)}", 6, "url(#Pe)")
    + ink(f'<path d="M{_b5_pol(30, 94, 44, -52)} L{_b5_pol(30, 94, 64, -52)} L{_b5_pol(30, 94, 54, -38)} Z"/>', "url(#Pe)", 2.6)
    + _b5_sphere(30, 94, 15, "url(#P)")
    + lamp(30, 94, 5))


# ---------------------------------------------------------------- Redshift (afterimage assassin, red)
def _b5_figure(x, y, s=1.0, mat="url(#P)", hood=True, w=3):
    """A cloaked standing figure, feet at (x, y), about 64 px tall at s=1."""
    p = lambda a, b: f"{x + a * s:.1f},{y + b * s:.1f}"
    body = (f'<path d="M{p(-18, 0)} L{p(-14, -34)} Q{p(-12, -44)} {p(0, -46)} Q{p(12, -44)} {p(14, -34)} L{p(18, 0)} Q{p(0, 4)} {p(-18, 0)} Z"/>')
    head = (f'<path d="M{p(-10, -50)} Q{p(-12, -66)} {p(0, -66)} Q{p(12, -66)} {p(10, -50)} Q{p(0, -44)} {p(-10, -50)} Z"/>' if hood
            else f'<circle cx="{x}" cy="{y - 56 * s:.1f}" r="{10 * s:.1f}"/>')
    return (ink(body, mat, w) + ink(head, mat, w)
            + spec(f"M{p(-12, -6)} L{p(-10, -34)}", 1.4, 0.55) + rim(f"M{p(14, -6)} L{p(12, -32)}", 1.6, 0.5))


def _b5_ghost(x, y, s=1.0):
    """Redshift's afterimage: the same figure in pale glass behind a dashed glowing outline."""
    p = lambda a, b: f"{x + a * s:.1f},{y + b * s:.1f}"
    outline = (f'M{p(-18, 0)} L{p(-14, -34)} Q{p(-12, -44)} {p(0, -46)} Q{p(12, -44)} {p(14, -34)} L{p(18, 0)} Q{p(0, 4)} {p(-18, 0)} Z '
               f'M{p(-10, -50)} Q{p(-12, -66)} {p(0, -66)} Q{p(12, -66)} {p(10, -50)} Q{p(0, -44)} {p(-10, -50)} Z')
    return (f'<path d="{outline}" fill="url(#Gl)" opacity="0.5"/>'
            + f'<path d="{outline}" fill="none" stroke="{INK}" stroke-width="4" opacity="0.6"/>'
            + glow(f'<path d="{outline}" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="6 4"/>')
            + glow(f'<path d="M{p(-8, -10)} L{p(-6, -34)} M{p(0, -10)} L{p(0, -36)} M{p(8, -10)} L{p(6, -34)}" stroke="#FFFFFF" stroke-width="1.4" opacity="0.5" fill="none"/>'))


V2["redshift_passive"] = (
    # Lag: a shot hits her glass afterimage and shatters on it; the real her is already gone.
    _b5_ghost(54, 106, 1.0)
    + ink(f'<path d="{_b5_burst(68, 60, 14, 6, 7, 0)}"/>', "#FFFFFF", 2.2)
    + glow('<circle cx="68" cy="60" r="5" fill="url(#E)"/>')
    + ink('<path d="M110,40 L90,50 L92,54 L112,46 Z"/>', "url(#M)", 2.4)
    + zap("M100,60 L84,62 M104,30 L94,36", 1.6, 4)
    + lines("M60,64 L50,72 L54,80 M66,70 L64,82", 1.8, 0.8))

V2["redshift_q"] = (
    # Slip: a red-shifted dagger dashes forward through enemies, each one cut as it passes.
    _b5_sphere(36, 34, 11, "url(#Md)", 2.8) + _b5_sphere(96, 70, 11, "url(#Md)", 2.8)
    + zap("M24,46 L48,22 M84,82 L108,58", 2.2, 6)
    + zap("M16,98 L34,80 M30,108 L46,92 M12,82 L24,70", 1.8, 5)
    + T(blade("dagger", "url(#P)", "wing", "url(#Md)", True, None, 1.3), -2, -4, 45, 0.72))

V2["redshift_w"] = (
    # Blur: a dash boot outruns its own red-shifted ghosts.
    # One big leaning boot, three long red-shifted streaks stretched out behind it.
    _b5_streak("M14,34 L54,34", 6, 0.55) + _b5_streak("M18,54 L50,54", 7, 0.8) + _b5_streak("M14,76 L52,76", 8, 1.0)
    + T(boot("wing", 1), 10, -8, -6, 0.8)
    + sym("chev", 22, 100, 0.6) + sym("chev", 38, 100, 0.6))

V2["redshift_e"] = (
    # Recall Image: she swaps places with her afterimage, a looped arrow between the two.
    _b5_ghost(32, 104, 0.92)
    + _b5_figure(96, 84, 0.78)
    + _b5_band("M38,36 Q64,14 92,26", 4, "url(#Pe)") + ink('<path d="M88,16 L100,28 L86,34 Z"/>', "url(#Pe)", 2.4)
    + zap("M90,94 Q66,100 50,90", 2, 5) + ink('<path d="M52,82 L42,90 L54,98 Z"/>', "#FFFFFF", 2))

V2["redshift_r"] = (
    # Light Delay: a marked Voyager, a clock counting down, and her image arriving behind them.
    _b5_ghost(90, 86, 0.72)
    + _b5_figure(58, 106, 0.92, "url(#Md)")
    + sym("cross", 58, 52, 0.8)
    + T(clock(), -38, -40, 0, 0.36))


# ---------------------------------------------------------------- Regolith (ore-plated tank engage)
def _b5_rock(d, facets="", mat="url(#P)", split=64, w=3):
    """A faceted rock chunk: two-tone paint, facet lines, inked outline."""
    return two_tone(d, mat, w, split) + (lines(facets, 1.6, 0.55) if facets else "")


def _b5_ore(x, y, s=1.0):
    """A small glowing ore crystal set into rock."""
    p = lambda a, b: f"{x + a * s:.1f},{y + b * s:.1f}"
    return (ink(f'<path d="M{p(0, -9)} L{p(6, -2)} L{p(4, 8)} L{p(-4, 8)} L{p(-6, -2)} Z"/>', "url(#Gl)", 2)
            + glow(f'<path d="M{p(0, -5)} L{p(3, -1)} L{p(2, 5)} L{p(-2, 5)} L{p(-3, -1)} Z" fill="url(#E)"/>'))


V2["regolith_passive"] = (
    # Ore Reserves: when her health bar runs low, a cluster of stored ore crystals bursts up as a shield.
    _b5_rock("M22,92 L32,74 L52,70 L64,76 L80,68 L98,74 L106,92 Z", "M32,74 L44,92 M64,76 L66,92 M80,68 L86,92", "url(#P)", 70)
    + T(crystal("url(#Gl)", True, "shard"), -22, -2, -18, 0.5)
    + T(crystal("url(#Gl)", True, "shard"), 20, -4, 20, 0.46)
    + T(crystal("url(#Gl)", True, "hex"), 0, -14, 0, 0.58)
    + ink('<rect x="30" y="96" width="68" height="12" rx="3"/>', "url(#Md)", 2.6)
    + glow('<rect x="33" y="99" width="12" height="6" rx="2" fill="url(#L)"/>'))

V2["regolith_q"] = (
    # Ram Boost: a boulder-headed ram charges in, banded in steel, dust streaming behind.
    zap("M10,46 L30,46 M6,64 L24,64 M10,82 L30,82", 2, 5)
    + ink('<path d="M28,50 L62,46 L62,82 L28,78 Z"/>', "url(#Md)", 3)
    + _b5_rock("M56,36 L86,30 L110,48 L112,74 L92,94 L58,92 L52,64 Z",
               "M56,36 L74,56 L110,48 M74,56 L72,92 M74,56 L112,74", "url(#P)", 82)
    + ink('<rect x="58" y="38" width="10" height="54" rx="2"/>', "url(#M)", 2.6)
    + rivets([(63, 46), (63, 64), (63, 82)])
    + spec("M60,38 L84,33", 1.8, 0.7) + _b5_ore(92, 62, 1.0))

V2["regolith_w"] = (
    # Seismic Charge: a charge punched into the ground cracks it open, rock spikes heaving up.
    _b5_ground(60, 84, 48, 15, "url(#Md)")
    + zap("M60,84 L34,90 L22,86 M60,84 L80,94 M60,84 L92,80 L104,82 M60,84 L44,76", 1.8, 4.5)
    + _b5_rock("M18,80 L26,58 L36,78 Z", "", "url(#P)", 28) + _b5_rock("M86,78 L98,52 L108,76 Z", "", "url(#P)", 98)
    + _b5_rock("M34,96 L44,74 L54,98 Z", "", "url(#P)", 45) + _b5_rock("M72,98 L82,78 L90,96 Z", "", "url(#P)", 82)
    + two_tone("M52,82 L52,46 Q52,40 60,40 Q68,40 68,46 L68,82 Z", "url(#M)", 3, 61)
    + ink('<rect x="48" y="52" width="24" height="8" rx="2"/>', "url(#P)", 2.4)
    + lamp(60, 34, 4) + zap("M44,28 L38,20 M76,28 L82,20 M60,22 L60,14", 1.6, 4))

V2["regolith_e"] = (
    # Ore Plating: rock plates bolt onto her body (shield) and she breaks into a run (speed).
    _b5_figure(62, 110, 1.35, "url(#Md)", False)
    + _b5_rock("M42,52 L82,52 L88,64 L84,96 Q72,106 62,108 Q52,106 40,96 L36,64 Z",
               "M38,72 L62,78 L86,72 M62,52 L62,78", "url(#P)", 62, 3.2)
    + _b5_rock("M30,46 L50,40 L54,56 L34,64 Z", "", "url(#P)", 44, 2.8)
    + _b5_rock("M74,40 L94,46 L90,64 L70,56 Z", "", "url(#P)", 84, 2.8)
    + rivets([(46, 62), (78, 62), (62, 96)])
    + _b5_ore(62, 88, 1.2)
    + sym("chev", 22, 100, 0.7) + sym("chev", 102, 30, 0.55))

V2["regolith_r"] = (
    # Core Drill: a huge drill bit bores forward, rock chips spraying off its flutes.
    zap("M10,40 L28,44 M8,58 L24,58 M12,76 L28,72", 2, 5)
    + ink('<rect x="22" y="44" width="24" height="30" rx="4"/>', "url(#Md)", 3)
    + ink('<rect x="40" y="38" width="12" height="42" rx="3"/>', "url(#P)", 3)
    + two_tone("M50,36 L112,58 L50,82 Z", "url(#M)", 3.2, 60, True)
    + lines("M62,40 L58,78 M76,46 L72,72 M90,51 L86,66", 2.6, 0.75)
    + spec("M54,40 L104,57", 1.6, 0.8)
    + _b5_rock("M86,24 L96,20 L98,30 L88,32 Z", "", "url(#P)", 92, 2.4) + _b5_rock("M104,32 L112,30 L112,38 Z", "", "url(#P)", 108, 2.2)
    + _b5_rock("M96,78 L104,82 L98,88 Z", "", "url(#P)", 100, 2.2)
    + lamp(46, 59, 3))


# ---------------------------------------------------------------- Rime (ice slowing tank)
def _b5_icicle(x, y, h=24, w=10, r=0):
    """An upright ice spike in tinted glass, base at (x, y)."""
    return T(two_tone(f"M{64 - w / 2},64 L64,{64 - h} L{64 + w / 2},64 Z", "url(#Gl)", 2.4, 64)
             + spec(f"M{64 - w / 4},62 L63,{64 - h + 4}", 1.2, 0.8), x - 64, y - 64, r)


V2["rime_passive"] = (
    # Frostbite: her gauntlet crusted in ice; every third hit (third pip lit) freezes the target.
    T(gauntlet("url(#P)", "url(#M)"), 0, -2, 0, 0.74)
    + _b5_icicle(44, 40, 24, 13, -50) + _b5_icicle(84, 40, 24, 13, 50) + _b5_icicle(64, 32, 18, 11)
    + sym("snow", 62, 66, 0.7)
    + ''.join(ink(f'<circle cx="{x}" cy="104" r="6"/>', "url(#Md)", 2.4) for x in (44, 64))
    + ink('<circle cx="84" cy="104" r="7"/>', "url(#Gl)", 2.4) + sym("snow", 84, 104, 0.55))

V2["rime_q"] = (
    # Ice Lance: a long faceted ice javelin flung up-right, frost trailing off it.
    zap("M18,100 L34,90 M14,86 L26,78 M30,110 L44,100", 1.8, 5)
    + T(two_tone("M58,112 L58,30 L64,8 L70,30 L70,112 Z", "url(#Gl)", 3, 64)
        + lines("M64,10 L64,112", 1.4, 0.5, "#FFFFFF") + spec("M60,100 L60,32 L63,18", 1.4, 0.8)
        + ink('<path d="M52,92 L76,92 L72,102 L56,102 Z"/>', "url(#M)", 2.4)
        + glow('<path d="M64,16 L67,30 L64,40 L61,30 Z" fill="url(#E)"/>'), 4, -4, 45, 0.92)
    + sym("snow", 32, 34, 0.6))

V2["rime_w"] = (
    # Cryo Field: a frozen patch of ground bristling with ice, a snowflake hanging over it.
    _b5_ground(62, 84, 48, 16, "url(#Gl)")
    + lines("M30,84 L50,88 L62,80 L80,90 L96,84", 1.8, 0.6, "#FFFFFF")
    + _b5_icicle(28, 84, 16, 10, -10) + _b5_icicle(46, 94, 22, 12) + _b5_icicle(80, 94, 20, 12, 6) + _b5_icicle(98, 82, 14, 9, 12)
    + _b5_icicle(62, 76, 14, 9)
    + ink('<circle cx="62" cy="40" r="20"/>', "url(#Md)", 3) + sym("snow", 62, 40, 1.2))

V2["rime_e"] = (
    # Frost Shell: a dome of thick ice closes over her.
    ink('<ellipse cx="64" cy="98" rx="46" ry="10"/>', "url(#Md)", 3)
    + _b5_figure(64, 98, 0.9, "url(#P)", False)
    + '<path d="M20,98 Q20,30 64,26 Q108,30 108,98 Z" fill="url(#Gl)" opacity="0.6"/>'
    + '<path d="M20,98 Q20,30 64,26 Q108,30 108,98" fill="none" stroke="#05070D" stroke-width="3.4"/>'
    + lines("M40,44 L52,60 L46,74 M86,46 L78,62 L88,78 M64,28 L60,40", 2, 0.7, "#FFFFFF")
    + spec("M26,80 Q26,42 56,32", 3, 0.75) + rim("M102,82 Q102,50 86,38", 2, 0.6)
    + _b5_icicle(30, 98, 12, 8) + _b5_icicle(98, 98, 12, 8))

V2["rime_r"] = T(
    # Deep Freeze: an enemy locked solid inside a block of ice.
    _b5_ground(62, 98, 48, 12, "url(#Pd)")
    + _b5_figure(62, 96, 0.88, "url(#Md)")
    + '<path d="M28,40 L62,26 L96,40 L96,96 L62,108 L28,96 Z" fill="url(#Gl)" opacity="0.62"/>'
    + ink('<path d="M28,40 L62,26 L96,40 L96,96 L62,108 L28,96 Z M28,40 L62,54 L96,40 M62,54 L62,108" fill="none"/>', "none", 3.2)
    + spec("M32,44 L32,92", 2.4, 0.7) + spec("M34,40 L60,30", 2, 0.8) + rim("M92,46 L92,92", 2, 0.6)
    + sym("snow", 22, 26, 0.55) + sym("snow", 106, 24, 0.45), -6, -4, 0, 0.92)


# ---------------------------------------------------------------- Rivet (rivet-gun bruiser)
def _b5_rivet(x, y, r=8, mat="url(#M)"):
    """A big domed rivet head seen from above-front."""
    return (ink(f'<ellipse cx="{x}" cy="{y + r * 0.35:.1f}" rx="{r * 1.25:.1f}" ry="{r * 0.5:.1f}"/>', "url(#Md)", 2.4)
            + ink(f'<path d="M{x - r},{y + r * 0.3:.1f} A{r},{r * 0.9:.1f} 0 0 1 {x + r},{y + r * 0.3:.1f} Z"/>', mat, 2.6)
            + spec(f"M{x - r * 0.6:.1f},{y - r * 0.1:.1f} Q{x - r * 0.4:.1f},{y - r * 0.5:.1f} {x},{y - r * 0.55:.1f}", 1.4, 0.8))


V2["rivet_passive"] = (
    # Work Hardened: a steel plate with three rivets; the third is driven home red-hot.
    two_tone("M18,44 L106,44 L106,84 L18,84 Z", "url(#P)", 3.2, 64)
    + spec("M22,48 L102,48", 1.6, 0.6)
    + _b5_rivet(34, 64, 9) + _b5_rivet(60, 64, 9)
    + _b5_rivet(88, 62, 11, "url(#E)")
    + glow('<circle cx="88" cy="60" r="16" fill="ACC" opacity="0.25"/>')
    + zap("M76,42 L70,30 M88,40 L88,26 M100,42 L106,30", 1.8, 4.5))

V2["rivet_q"] = (
    # Rivet Slam: a heavy rivet hammer smashes down, the impact flashing out at its face.
    ink('<path d="M14,102 L96,102 L92,110 L18,110 Z"/>', "url(#Md)", 2.6)
    + ink(f'<path d="{_b5_burst(50, 92, 20, 8, 8, 0)}"/>', "url(#Pe)", 2.4)
    + glow('<ellipse cx="50" cy="94" rx="8" ry="5" fill="url(#E)"/>')
    + T(ink('<rect x="58" y="34" width="12" height="70" rx="3"/>', "url(#P)", 3)
        + lines("M59,80 L69,80 M59,88 L69,88 M59,96 L69,96", 1.6, 0.7)
        + two_tone("M34,14 L94,14 L94,40 L34,40 Z", "url(#M)", 3.2, 27, True)
        + ink('<rect x="28" y="18" width="8" height="18" rx="2"/><rect x="92" y="18" width="8" height="18" rx="2"/>', "url(#Md)", 2.4)
        + spec("M38,18 L90,18", 1.6, 0.8) + rivets([(46, 27), (82, 27)]), 6, -10, 210, 0.8)
    + zap("M20,74 L30,82 M82,72 L72,82", 1.8, 4.5))

V2["rivet_w"] = (
    # Shoulder Check: an armored shoulder plate barges forward, speed streaks behind.
    zap("M10,44 L30,44 M6,62 L26,62 M10,80 L30,80", 2, 5)
    + ink('<path d="M32,56 L56,48 L60,92 L34,88 Z"/>', "url(#Md)", 3)
    + two_tone("M40,36 Q70,16 98,34 Q112,46 110,66 Q96,58 80,62 Q62,68 58,88 L44,86 Q36,58 40,36 Z", "url(#P)", 3.4, 78)
    + ink('<path d="M48,44 Q72,28 96,42 L94,50 Q72,38 52,52 Z"/>', "url(#M)", 2.4)
    + rivets([(56, 46), (72, 38), (88, 42)], 2.4)
    + spec("M44,42 Q66,22 92,32", 2, 0.7)
    + sym("star", 112, 34, 0.55))

V2["rivet_e"] = (
    # Overtime: a punch-clock stopwatch wound past the hour, speed chevrons pushing on.
    T(clock(), -8, 0, 0, 0.72)
    + ink('<rect x="48" y="12" width="16" height="10" rx="2"/>', "url(#P)", 2.6)
    + ink('<rect x="76" y="20" width="10" height="8" rx="2" transform="rotate(40 81 24)"/>', "url(#P)", 2.4)
    + sym("chev", 102, 66, 0.8) + sym("chev", 18, 100, 0.55))

V2["rivet_r"] = (
    # Pneumatic Driver: a big air-hose rivet driver rams forward, piston punching out.
    _b5_band("M24,96 Q14,70 30,60", 5, "url(#Md)")
    + ink('<rect x="22" y="44" width="40" height="30" rx="6"/>', "url(#Md)", 3)
    + two_tone("M34,40 L82,40 L82,78 L34,78 Z", "url(#P)", 3.2, 59, True)
    + ink('<rect x="80" y="48" width="16" height="22" rx="2"/>', "url(#M)", 2.8)
    + ink('<rect x="94" y="54" width="12" height="10" rx="2"/>', "url(#M)", 2.6)
    + lines("M46,40 L46,78 M58,40 L58,78 M70,40 L70,78", 1.8, 0.55)
    + spec("M38,44 L78,44", 1.6, 0.7) + rivets([(40, 70), (76, 70)])
    + ink('<path d="M44,78 L60,78 L56,96 L42,96 Z"/>', "url(#Md)", 2.8)
    + ink(f'<path d="{_b5_burst(110, 59, 10, 4, 6)}"/>', "#FFFFFF", 1.8)
    + zap("M98,40 L108,32 M100,78 L110,84", 1.8, 4.5) + lamp(30, 59, 3.4))


# ---------------------------------------------------------------- Roche (tidal anti-heal enchanter)
def _b5_wave(x, y, s=1.0, mat="url(#P)"):
    """A solid curling wave crest breaking to the right, base at (x, y)."""
    p = lambda a, b: f"{x + a * s:.1f},{y + b * s:.1f}"
    return (ink(f'<path d="M{p(-40, 0)} Q{p(-30, -10)} {p(-18, -26)} Q{p(-2, -48)} {p(20, -44)} Q{p(38, -38)} {p(36, -20)} '
                f'Q{p(26, -30)} {p(14, -24)} Q{p(6, -18)} {p(14, -10)} Q{p(22, -4)} {p(34, -6)} Q{p(30, 0)} {p(20, 0)} Z"/>', mat, 3)
            + spec(f"M{p(-30, -6)} Q{p(-14, -36)} {p(16, -40)}", 2, 0.7)
            + lines(f"M{p(-24, -4)} Q{p(-12, -22)} {p(4, -30)}", 1.8, 0.5, "#FFFFFF"))


V2["roche_passive"] = (
    # Tidal Tithe: her moon draws the enemy's healing off as drops into a tithe bowl she pours to allies.
    _b5_sphere(64, 36, 18, "url(#W)")
    + '<path d="M58,22 A16,16 0 1 0 78,46 A18,18 0 0 1 58,22 Z" fill="#05070D" opacity="0.45"/>'
    + glow('<path d="M44,64 c0,0 -5,7 -5,10 c0,3 2.2,5 5,5 c2.8,0 5,-2 5,-5 c0,-3 -5,-10 -5,-10 Z M84,58 c0,0 -5,7 -5,10 c0,3 2.2,5 5,5 c2.8,0 5,-2 5,-5 c0,-3 -5,-10 -5,-10 Z M64,60 c0,0 -4,6 -4,9 c0,2.5 2,4 4,4 c2,0 4,-1.5 4,-4 c0,-3 -4,-9 -4,-9 Z" fill="url(#E)"/>')
    + ink('<path d="M26,80 L102,80 Q100,104 64,106 Q28,104 26,80 Z"/>', "url(#M)", 3.2)
    + ink('<ellipse cx="64" cy="80" rx="38" ry="6"/>', "url(#L)", 2.6)
    + spec("M32,86 Q36,98 54,102", 1.8, 0.7))

V2["roche_q"] = (
    # Fracture Line: a thick ground slab splits along a glowing crack and big shards heave up where it ends.
    # left slab half (lit) and right slab half (shade), pulled apart along the crack
    ink('<path d="M14,104 L14,96 L52,62 L58,62 L50,70 L54,76 L40,86 L44,92 L34,104 Z"/>', "url(#P)", 3.2)
    + ink('<path d="M14,104 L34,104 L34,110 L14,110 Z"/>', "url(#Pd)", 2.6)
    + ink('<path d="M44,104 L54,92 L50,86 L64,76 L60,70 L70,62 L112,62 L84,100 L84,104 Z"/>', "url(#Pd)", 3.2)
    + ink('<path d="M44,104 L84,104 L84,110 L44,110 Z"/>', "#10131F", 2.6)
    + spec("M18,96 L52,65", 2, 0.75) + spec("M72,65 L108,65", 1.6, 0.5) + rim("M84,100 L110,66", 1.8, 0.55)
    # the glowing fissure between the halves
    + ink('<path d="M34,104 L44,92 L40,86 L54,76 L50,70 L58,62 L70,62 L60,70 L64,76 L50,86 L54,92 L44,104 Z"/>', "#05070D", 2)
    + zap("M39,104 L48,92 L45,86 L58,76 L55,70 L64,62", 2.6, 7)
    # shards bursting up at the far end of the line
    + two_tone("M50,64 L44,34 L54,40 Z", "url(#Pe)", 3, 49)
    + two_tone("M56,64 L64,12 L78,64 Z", "url(#Pe)", 3.2, 66)
    + two_tone("M74,64 L92,30 L90,64 Z", "url(#Pe)", 3, 86)
    + spec("M59,60 L64,22", 1.8, 0.85) + spec("M77,60 L89,38", 1.4, 0.7)
    + glow('<path d="M62,58 L65,30 L70,58 Z" fill="url(#E)" opacity="0.75"/>')
    + _b5_rock("M30,40 L38,32 L42,42 L34,46 Z", "", "url(#Pe)", 37, 2.4)
    + _b5_rock("M98,22 L108,20 L106,30 L98,30 Z", "", "url(#Pe)", 103, 2.4))

V2["roche_w"] = (
    # Turn the Tide: a wave of stolen healing curls over and becomes a shield.
    T(plate("heater", "url(#M)", 3.4), 18, -8, 0, 0.66)
    + glow('<circle cx="82" cy="50" r="7" fill="url(#E)"/>')
    + _b5_wave(46, 102, 1.0))

V2["roche_e"] = (
    # Tidebind: a small moon tethers an enemy and draws their shield back along the line.
    _b5_figure(86, 106, 0.86, "url(#Md)")
    + '<ellipse cx="86" cy="78" rx="24" ry="32" fill="none" stroke="#05070D" stroke-width="5" stroke-dasharray="10 8" opacity="0.7"/>'
    + glow('<ellipse cx="86" cy="78" rx="24" ry="32" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="10 8"/>')
    + zap("M42,42 Q64,50 82,60", 2.2, 6)
    + glow('<circle cx="56" cy="47" r="3.4" fill="#FFFFFF"/><circle cx="68" cy="52" r="3" fill="#FFFFFF"/>')
    + _b5_sphere(32, 36, 16, "url(#W)")
    + '<path d="M26,22 A14,14 0 1 0 44,44 A16,16 0 0 1 26,22 Z" fill="#05070D" opacity="0.45"/>')

V2["roche_r"] = (
    # Roche Limit: a planet's ring is torn into chunks and dragged inward.
    _b5_sphere(64, 60, 20)
    + _b5_rock("M14,62 L26,54 L32,64 L22,70 Z", "", "url(#Pe)", 24, 2.6) + _b5_rock("M36,80 L48,76 L50,86 L38,88 Z", "", "url(#Pe)", 44, 2.6)
    + _b5_rock("M100,44 L112,48 L108,58 L98,54 Z", "", "url(#Pe)", 104, 2.6) + _b5_rock("M80,30 L90,28 L92,36 L82,38 Z", "", "url(#Pe)", 86, 2.4)
    + _b5_rock("M78,82 L88,80 L88,88 Z", "", "url(#Pe)", 84, 2.2) + _b5_rock("M34,40 L42,36 L44,44 Z", "", "url(#Pe)", 39, 2.2)
    + zap("M14,60 A50,16 0 0 1 36,48 M92,40 A50,16 0 0 1 112,52", 1.8, 4.5)
    + sym("chev", 24, 92, 0.6).replace("scale(0.6)", "scale(0.6) rotate(-35)")
    + sym("chev", 104, 26, 0.6).replace("scale(0.6)", "scale(0.6) rotate(145)"))


# ---------------------------------------------------------------- Rover (Q.U.I.N.N., tracked tank)
def _b5_track(x, y, w=80, h=26):
    """A side-on tank track: dark belt loop, steel road wheels, tread teeth."""
    l, t = x - w / 2, y - h / 2
    out = ink(f'<rect x="{l}" y="{t}" width="{w}" height="{h}" rx="{h / 2}"/>', "url(#Md)", 3.2)
    out += ''.join(f'<rect x="{l + 6 + i * (w - 12) / 7:.1f}" y="{t - 3}" width="5" height="5" rx="1" fill="url(#Md)" stroke="{INK}" stroke-width="1.4"/>' for i in range(8))
    out += ''.join(f'<rect x="{l + 6 + i * (w - 12) / 7:.1f}" y="{t + h - 2}" width="5" height="5" rx="1" fill="url(#Md)" stroke="{INK}" stroke-width="1.4"/>' for i in range(8))
    r = h / 2 - 3.5
    for i in range(4):
        cx = l + h / 2 + i * (w - h) / 3
        out += ink(f'<circle cx="{cx:.1f}" cy="{y}" r="{r:.1f}"/>', "url(#M)", 2.4) + f'<circle cx="{cx:.1f}" cy="{y}" r="{r * 0.35:.1f}" fill="#1A2030"/>'
    return out


V2["rover_passive"] = (
    # Treads: the rover's armored track rolls on; the faster it goes, the tougher its plating.
    two_tone("M24,64 L36,40 L92,40 L104,64 Z", "url(#P)", 3.2, 64)
    + spec("M30,62 L39,44 L88,44", 1.6, 0.7)
    + rivets([(44, 54), (64, 54), (84, 54)])
    + _b5_track(64, 80, 84, 28)
    + zap("M14,48 L26,48 M10,64 L20,64", 1.8, 4.5)
    + sym("chev", 64, 28, 0.6))

V2["rover_q"] = (
    # Dozer Push: a big dozer blade shoves forward, the rover's track driving it.
    zap("M8,52 L22,52 M6,70 L20,70", 2, 5)
    + _b5_track(46, 86, 56, 22)
    + two_tone("M24,46 L68,46 L72,74 L22,74 Z", "url(#Md)", 3, 48)
    + ink('<path d="M66,52 L84,44 L86,52 L70,62 Z"/><path d="M68,68 L86,70 L86,78 L68,76 Z"/>', "url(#M)", 2.4)
    + two_tone("M84,22 Q100,24 106,34 Q98,58 106,86 Q98,94 84,94 Q92,58 84,22 Z", "url(#P)", 3.4, 96)
    + spec("M87,26 Q95,58 88,88", 1.8, 0.7)
    + lamp(36, 58, 3.4))

V2["rover_w"] = (
    # Dust Cloud: the rover kicks up a thick billowing dust cloud that clogs everything in it.
    _b5_track(40, 98, 48, 18)
    + ink('<path d="M20,80 Q12,66 26,58 Q24,38 46,38 Q54,22 74,30 Q94,24 100,42 Q116,48 110,64 Q118,80 100,84 Q88,96 70,88 Q54,96 42,86 Q26,92 20,80 Z"/>', "url(#W)", 3)
    + '<path d="M28,74 Q40,66 52,74 Q64,82 80,74 Q94,68 104,74" fill="none" stroke="#5E5B57" stroke-width="3" opacity="0.6"/>'
    + spec("M24,58 Q30,46 44,42 M56,32 Q66,26 76,32", 2, 0.75)
    + ''.join(lines(f"M{x},{y} L{x + 0.1},{y}", 4, 0.6) for x, y in ((40, 58), (62, 50), (82, 58), (54, 66)))
    + sym("chev", 30, 26, 0.5).replace("scale(0.5)", "scale(-0.5,0.5)"))

V2["rover_e"] = (
    # Winch Line: a cable winch reels its hook back in, dragging the catch with it.
    ink('<rect x="14" y="44" width="10" height="44" rx="2"/><rect x="54" y="44" width="10" height="44" rx="2"/>', "url(#Md)", 2.6)
    + ink('<rect x="22" y="48" width="34" height="36" rx="5"/>', "url(#C)", 3)
    + lines("M22,54 L56,54 M22,60 L56,60 M22,66 L56,66 M22,72 L56,72 M22,78 L56,78", 1.4, 0.55)
    + spec("M26,51 L52,51", 1.4, 0.7)
    + _b5_band("M56,58 Q76,52 92,42", 3, "url(#M)")
    + ink('<path d="M90,36 L98,44 L96,62 Q94,76 82,76 Q72,76 70,66 L78,64 Q80,70 84,70 Q90,70 90,62 L88,46 Z"/>', "url(#M)", 2.8)
    + spec("M92,44 L93,60", 1.2, 0.7)
    + zap("M74,32 L60,38 M84,24 L70,28", 1.8, 4.5)
    + ink('<path d="M14,92 L64,92 L68,100 L10,100 Z"/>', "url(#P)", 2.6))

V2["rover_r"] = (
    # Drill Anchor: a screw-pile drives deep into the ground and locks everything around it in place.
    _b5_ground(62, 88, 48, 15, "url(#Pd)")
    + zap("M62,88 L30,80 M62,88 L96,82 M62,88 L40,100 M62,88 L84,100", 1.8, 4.5)
    + ink('<rect x="54" y="20" width="16" height="16" rx="3"/>', "url(#P)", 3)
    + two_tone("M56,34 L68,34 L68,82 L62,94 L56,82 Z", "url(#M)", 3, 62)
    + lines("M52,46 L72,42 M52,58 L72,54 M52,70 L72,66", 3.4, 0.9)
    + lines("M52,46 L72,42 M52,58 L72,54 M52,70 L72,66", 1.4, 0.7, "#EEF2F8")
    + ink('<path d="M36,22 L54,26 L54,32 L36,32 Z"/><path d="M88,22 L70,26 L70,32 L88,32 Z"/>', "url(#Md)", 2.4)
    + lamp(62, 28, 3)
    + ''.join(ink(f'<rect x="{x - 4}" y="{y - 10}" width="8" height="12" rx="2"/>', "url(#M)", 2.2) for x, y in ((26, 84), (98, 84))))


# ---------------------------------------------------------------- Sable (night-mark assassin)
def _b5_crescent(x, y, r=10, rot=0):
    """Sable's mark: a small glowing crescent."""
    return glow(f'<g transform="translate({x},{y}) rotate({rot})"><path d="M2,-{r} A{r},{r} 0 1 0 2,{r} A{r * 1.25:.1f},{r * 1.25:.1f} 0 0 1 2,-{r} Z" fill="ACC" opacity="0.55" transform="scale(1.25)"/>'
                f'<path d="M2,-{r} A{r},{r} 0 1 0 2,{r} A{r * 1.25:.1f},{r * 1.25:.1f} 0 0 1 2,-{r} Z" fill="#FFFFFF"/></g>')


def _b5_kunai(x, y, r=0, s=1.0):
    """A throwing knife: leaf blade, wrapped grip, ring pommel; tip up before T()."""
    k = (two_tone("M64,14 L74,46 L64,62 L54,46 Z", "url(#M)", 3, 64)
         + spec("M58,46 L63,22", 1.4, 0.8)
         + ink('<rect x="58" y="60" width="12" height="26" rx="2"/>', "url(#P)", 2.8)
         + lines("M58,66 L70,70 M58,74 L70,78", 1.6, 0.7)
         + ink('<circle cx="64" cy="94" r="7"/>', "none", 0) + _b5_band("M64,87 a7,7 0 1,0 0.1,0", 2.4, "url(#M)"))
    return T(k, x - 64, y - 64, r, s)


def _b5_moonchip(x, y, r=12, rot=0, mat="url(#P)", lit=False):
    """A solid crescent token (a Sable mark), concave side turned by rot (0 = facing right)."""
    a, h = r * 0.4, r * 0.917
    d = f"M{a:.1f},-{h:.1f} A{r},{r} 0 1 0 {a:.1f},{h:.1f} A{r * 0.95:.1f},{r * 0.95:.1f} 0 0 1 {a:.1f},-{h:.1f} Z"
    out = ink(f'<path d="{d}"/>', mat, 3) + spec(f"M-{r * 0.55:.1f},-{r * 0.6:.1f} A{r * 0.8:.1f},{r * 0.8:.1f} 0 0 0 -{r * 0.8:.1f},{r * 0.2:.1f}", 1.6, 0.7)
    if lit:
        out = glow(f'<path d="{d}" fill="ACC" opacity="0.6" transform="scale(1.3)"/>') + ink(f'<path d="{d}"/>', "url(#E)", 3)
    return f'<g transform="translate({x},{y}) rotate({rot})">{out}</g>'


V2["sable_passive"] = (
    # Mark: three crescent marks stack up in a row; the third is lit and sets off the detonation under them.
    ink(f'<path d="{_b5_burst(60, 84, 28, 12, 8, 22)}"/>', "url(#Pe)", 3)
    + spec("M40,76 L48,77 M55,60 L57,70", 1.6, 0.7)
    + ink('<circle cx="60" cy="84" r="10"/>', "#0A0E18", 2.4)
    + glow('<circle cx="60" cy="84" r="7" fill="url(#E)"/>')
    + _b5_moonchip(30, 38, 15, -15, "url(#W)")
    + _b5_moonchip(62, 34, 15, -15, "url(#W)")
    + _b5_moonchip(96, 38, 16, -15, "", True)
    + zap("M92,56 L80,64", 2.2, 6))

V2["sable_q"] = (
    # Cut: a curved night blade sweeps a wide arc in front of her.
    ink('<path d="M30,100 Q18,46 72,20 Q110,8 112,30 Q86,22 64,40 Q42,60 46,100 Z"/>', "url(#Pd)", 2.6).replace('<g ', '<g opacity="0.85" ')
    + zap("M34,96 Q28,52 70,28 Q96,16 108,24", 2.2, 6)
    + T(blade("curved", "url(#M)", "wing", "url(#P)", True, None, 1.2), -4, 8, -30, 0.62))

V2["sable_w"] = (
    # Throw: a throwing knife spins out flat and fast, a mark riding the wind behind it.
    zap("M14,92 L34,76 M22,108 L44,90 M10,74 L24,62", 2, 5)
    + _b5_kunai(72, 54, 45, 0.86)
    + _b5_crescent(36, 36, 8))

V2["sable_e"] = (
    # Night Step: she melts into shadow and steps out on the marked enemy.
    '<path d="M18,104 Q30,90 26,74 Q40,80 46,66 Q54,78 66,72" fill="none" stroke="#05070D" stroke-width="10" stroke-linecap="round" opacity="0.6"/>'
    + ink('<path d="M14,104 Q26,96 24,82 Q34,88 40,78 Q44,90 54,86 Q46,100 28,106 Z"/>', "url(#Pd)", 2.4)
    + _b5_figure(84, 102, 0.66, "url(#Md)")
    + _b5_crescent(84, 46, 7)
    + _b5_figure(64, 80, 0.82, "url(#P)")
    + zap("M34,70 L46,62 M30,56 L42,50", 1.8, 4.5))

V2["sable_r"] = (
    # Dead of Night: a huge black moon rises over a ground ring and every marked enemy on it bursts at once.
    _b5_ground(60, 94, 46, 12, "url(#Pd)")
    + glow('<circle cx="62" cy="40" r="28" fill="none" stroke="ACC" stroke-width="7" opacity="0.4"/>')
    + _b5_sphere(62, 40, 26, "#14182A", 3.4)
    + glow('<path d="M44,24 A26,26 0 0 0 62,66 A22,22 0 0 1 44,24 Z" fill="url(#E)"/>')
    + ''.join(_b5_figure(x, y, 0.46, "url(#Md)", True, 2.6) + ink(f'<path d="{_b5_burst(x, y - 22, 12, 5, 7)}"/>', "#FFFFFF", 2)
              + glow(f'<circle cx="{x}" cy="{y - 22}" r="4" fill="ACC"/>')
              for x, y in ((22, 96), (58, 106), (90, 88))))


# ---------------------------------------------------------------- Salvor (tow-line salvage engage)
def _b5_chain(pts, w=6):
    """Chain links along a polyline: alternating inked steel ovals."""
    out = ""
    for i, (x, y, a) in enumerate(pts):
        if i % 2 == 0:
            out += f'<g transform="translate({x},{y}) rotate({a})"><rect x="-8" y="-4.5" width="16" height="9" rx="4.5" fill="none" stroke="{INK}" stroke-width="{w}"/><rect x="-8" y="-4.5" width="16" height="9" rx="4.5" fill="none" stroke="#B7C1D3" stroke-width="{w - 3.4}"/></g>'
        else:
            out += f'<g transform="translate({x},{y}) rotate({a})"><rect x="-8" y="-1.8" width="16" height="3.6" rx="1.8" fill="#8892A8" stroke="{INK}" stroke-width="2"/></g>'
    return out


def _b5_grapple(x, y, r=0, s=1.0):
    """A three-prong grappling hook, prongs up before T()."""
    g = (ink('<rect x="59" y="40" width="10" height="56" rx="3"/>', "url(#M)", 2.8)
         + ink('<path d="M64,46 Q40,44 34,24 L42,22 Q46,36 62,38 Z"/><path d="M64,46 Q88,44 94,24 L86,22 Q82,36 66,38 Z"/>', "url(#M)", 2.6)
         + ink('<path d="M59,42 L64,16 L69,42 Z"/>', "url(#M)", 2.6)
         + ink('<rect x="54" y="52" width="20" height="10" rx="2"/>', "url(#P)", 2.6)
         + spec("M61,90 L61,46", 1.4, 0.7) + _b5_band("M64,96 a5,5 0 1,0 0.1,0", 2.4, "url(#M)"))
    return T(g, x - 64, y - 64, r, s)


V2["salvor_passive"] = (
    # Heavy Haul: a salvage anchor on its chain; whatever it catches is dragged slow.
    _b5_chain([(20, 18, 28), (30, 23, 28), (40, 28, 28), (50, 33, 20)])
    + T(anchor(), 6, 2, -20, 0.74)
    + sym("chev", 24, 92, 0.6).replace("scale(0.6)", "scale(-0.6,0.6)"))

V2["salvor_q"] = (
    # Tow Line: a grappling hook flies out on its tow cable to latch on.
    _b5_band("M16,110 Q24,90 46,74", 3, "url(#C)")
    + _b5_grapple(66, 54, 45, 0.8)
    + zap("M50,40 L40,30 M60,30 L54,18", 1.8, 4.5))

V2["salvor_w"] = (
    # Hull Patch: a riveted steel patch is welded over the hull, shield-strong; the seam still glows.
    two_tone("M14,30 L104,22 L110,96 L18,104 Z", "url(#Md)", 3, 60)
    + lines("M16,64 L108,58", 2.4, 0.5)
    + ink('<path d="M32,36 L92,32 L96,82 L36,88 Z"/>', "url(#P)", 3.4)
    + spec("M36,40 L88,36", 1.8, 0.7) + rim("M92,40 L94,78", 1.8, 0.6)
    + rivets([(40, 44), (86, 40), (42, 80), (88, 76), (64, 42), (64, 84)], 2.6)
    + zap("M30,34 L28,58 L32,90", 1.8, 4.5)
    + sym("plus", 64, 62, 0.8))

V2["salvor_e"] = (
    # Magclamp: two electromagnet jaws slam shut around her, arcs stunning everything between.
    _b5_ground(64, 92, 46, 12, "url(#Md)")
    + two_tone("M14,40 L40,30 L46,42 L32,50 L32,78 L46,86 L40,98 L14,88 Z", "url(#P)", 3.2, 30)
    + two_tone("M114,40 L88,30 L82,42 L96,50 L96,78 L82,86 L88,98 L114,88 Z", "url(#P)", 3.2, 104)
    + ink('<rect x="42" y="36" width="8" height="14" rx="2"/><rect x="42" y="78" width="8" height="14" rx="2"/><rect x="78" y="36" width="8" height="14" rx="2"/><rect x="78" y="78" width="8" height="14" rx="2"/>', "url(#C)", 2.2)
    + zap("M50,44 L58,52 L54,58 L64,64 L72,58 L70,52 L78,44 M50,86 L60,76 L68,80 L78,86", 2, 5)
    + lamp(64, 64, 4))

V2["salvor_r"] = (
    # Reel In: a big horseshoe magnet hauls everything around it inward.
    two_tone("M40,22 L56,22 L56,62 Q56,74 64,74 Q72,74 72,62 L72,22 L88,22 L88,62 Q88,90 64,90 Q40,90 40,62 Z", "url(#P)", 3.4, 64)
    + ink('<rect x="40" y="16" width="16" height="12" rx="1"/><rect x="72" y="16" width="16" height="12" rx="1"/>', "url(#M)", 2.6)
    + spec("M44,30 L44,64 Q46,82 58,86", 1.8, 0.7)
    + zap("M48,12 Q64,2 80,12", 2, 5)
    + _b5_rock("M14,40 L24,36 L26,46 L16,48 Z", "", "url(#M)", 20, 2.2) + _b5_rock("M104,38 L114,42 L110,50 L102,46 Z", "", "url(#M)", 108, 2.2)
    + _b5_rock("M14,84 L24,80 L26,90 Z", "", "url(#M)", 20, 2.2)
    + sym("chev", 30, 44, 0.5) + sym("chev", 98, 46, 0.5).replace("scale(0.5)", "scale(-0.5,0.5)") + sym("chev", 30, 84, 0.5))


# ---------------------------------------------------------------- Shear (molten cutter finisher)
def _b5_saw(cx, cy, r=26, n=14):
    """A circular saw blade: toothed steel disc, dark hub ring, bolt."""
    import math
    pts = []
    for i in range(n):
        a0 = 2 * math.pi * i / n
        a1 = a0 + 2 * math.pi / n * 0.55
        pts.append(f"{cx + (r - 5) * math.cos(a0):.1f},{cy + (r - 5) * math.sin(a0):.1f}")
        pts.append(f"{cx + r * math.cos(a1):.1f},{cy + r * math.sin(a1):.1f}")
    d = "M" + " L".join(pts) + " Z"
    return (two_tone(d, "url(#M)", 3, cx + 2)
            + ink(f'<circle cx="{cx}" cy="{cy}" r="{r * 0.45:.1f}"/>', "url(#P)", 2.6)
            + ink(f'<circle cx="{cx}" cy="{cy}" r="{r * 0.16:.1f}"/>', "url(#Md)", 2)
            + spec(f"M{cx - r * 0.7:.1f},{cy - r * 0.2:.1f} A{r * 0.72:.1f},{r * 0.72:.1f} 0 0 1 {cx - r * 0.2:.1f},{cy - r * 0.7:.1f}", 1.8, 0.75))


V2["shear_passive"] = (
    # Molten Edge: every cut she leaves is a glowing molten seam that feeds her back.
    two_tone("M26,32 L98,26 L102,88 L30,96 Z", "url(#Md)", 3, 64)
    + spec("M30,36 L94,30", 1.6, 0.5)
    + ink('<path d="M34,86 L88,36 L94,42 L40,92 Z"/>', "#1A0E08", 2.4)
    + glow('<path d="M38,86 L88,40 L90,42 L40,88 Z" fill="url(#E)"/><path d="M56,72 q-2,8 0,12 q3,-3 2,-12 Z M70,58 q-2,9 1,14 q3,-4 1,-14 Z" fill="url(#L)"/>')
    + T(ink('<path d="M70,82 L78,82 L78,74 L86,74 L86,82 L94,82 L94,90 L86,90 L86,98 L78,98 L78,90 L70,90 Z"/>', "url(#P)", 2.4), -32, -34)
    + rivets([(92, 36), (36, 88), (94, 80)]))

V2["shear_q"] = (
    # Spin Cut: a whirling saw blade spins out low over the ground, cutting all around her.
    _b5_ground(62, 86, 46, 13, "url(#Pd)")
    + _b5_saw(62, 56, 32, 16)
    + zap("M22,46 Q24,30 38,22 M102,66 Q100,82 86,90", 2.2, 6)
    + zap("M62,22 Q84,22 96,36", 1.6, 4))

def _b5_shear_half(flip=False):
    """One half of Shear's hydraulic cutters: a hooked steel jaw above the pivot, a painted handle below."""
    h = (two_tone("M57,68 L52,26 Q56,14 68,14 Q72,16 70,22 Q64,26 66,34 L71,68 Z", "url(#M)", 3.2, 61)
         + spec("M55,60 L53,30 Q56,20 64,18", 1.6, 0.8)
         + ink('<path d="M55,66 L73,66 L74,94 Q66,100 58,94 Z"/>', "url(#P)", 3.2)
         + lines("M58,78 L72,78 M58,86 L72,86", 1.8, 0.7))
    return G(h, "translate(128,0) scale(-1,1)") if flip else h


V2["shear_w"] = (
    # Finishing Cut: heavy hydraulic cutters snap shut on a hot spark; the stun stars ring the bite.
    T(G(_b5_shear_half(), "rotate(-18 64 66)") + G(_b5_shear_half(True), "rotate(18 64 66)")
      + ink('<circle cx="64" cy="66" r="9"/>', "url(#Md)", 2.8) + lamp(64, 66, 3.4),
      -6, 4, 40, 1.0)
    + ink(f'<path d="{_b5_burst(84, 32, 15, 6, 8, 10)}"/>', "#FFFFFF", 2.2)
    + glow('<circle cx="84" cy="32" r="5" fill="url(#E)"/>')
    + sym("star", 108, 20, 0.42) + sym("star", 108, 52, 0.42) + sym("star", 60, 16, 0.42))

V2["shear_e"] = (
    # Cutting Torch Dash: she rides her cutting torch forward, its jet slicing the way open.
    zap("M8,48 L26,48 M6,66 L22,66 M10,84 L26,84", 2, 5)
    + _b5_band("M34,92 Q28,104 16,106", 4, "url(#Md)")
    + ink('<rect x="30" y="50" width="40" height="22" rx="6"/>', "url(#P)", 3)
    + ink('<rect x="34" y="70" width="14" height="24" rx="3"/>', "url(#Md)", 2.8)
    + two_tone("M68,54 L92,56 L92,66 L68,68 Z", "url(#M)", 2.8, 61, True)
    + spec("M34,54 L66,54", 1.6, 0.7) + rivets([(40, 61), (60, 61)])
    + glow('<path d="M92,52 Q116,58 120,61 Q116,64 92,70 Z" fill="ACC" opacity="0.55"/><path d="M92,57 Q108,60 112,61 Q108,62 92,65 Z" fill="#FFFFFF"/>'))

V2["shear_r"] = (
    # Molten Rush: a toothed saw prow charges through, leaving a burning seam in the ground.
    glow('<path d="M8,100 L22,94 L32,100 L46,92 L58,98" fill="none" stroke="ACC" stroke-width="7" opacity="0.5" stroke-linejoin="round"/>'
         '<path d="M8,100 L22,94 L32,100 L46,92 L58,98" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linejoin="round"/>')
    + _b5_flame(24, 94, 0.45) + _b5_flame(46, 90, 0.5)
    + zap("M10,32 L30,34 M6,50 L26,50 M10,68 L30,66", 2, 5)
    + ink('<path d="M32,30 L66,26 L66,78 L32,74 Z"/>', "url(#Md)", 3)
    + two_tone("M62,22 L84,22 L90,28 L96,26 L100,34 L106,36 L108,44 L114,50 L108,56 L106,64 L100,66 L96,74 L90,72 L84,78 L62,78 Z", "url(#P)", 3.2, 50, True)
    + spec("M66,26 L84,26", 1.6, 0.7) + rivets([(70, 38), (70, 62)])
    + lamp(46, 52, 3.6))


# ---------------------------------------------------------------- Sharkbite (Corsa bounty hunter) and Jarvis (robo-shark)
# Base kit in his teal; the riding kit (c*) in Jarvis's steel blue. RED (glyphs.py) marks Bite Marks and blood only.
def _b5_fin(x, y, s=1.0, mat="url(#M)"):
    """Jarvis's swept dorsal fin standing on (x, y)."""
    p = lambda a, b: f"{x + a * s:.1f},{y + b * s:.1f}"
    d = f"M{p(-18, 0)} Q{p(-6, -20)} {p(10, -36)} Q{p(8, -14)} {p(20, 0)} Z"
    return (two_tone(d, mat, 3, x + 4 * s) + spec(f"M{p(-12, -4)} Q{p(-2, -18)} {p(8, -30)}", 1.6, 0.8)
            + ink(f'<path d="M{p(6, -28)} L{p(10, -36)} L{p(9, -24)} Z"/>', RED, 1.6))


def _b5_javelin(x1, y1, x2, y2, w=5, head=1.0):
    """The Javelin of Jarvis: painted shaft with steel collars, a big fin-shaped steel head at (x2, y2)."""
    import math
    a = math.atan2(y2 - y1, x2 - x1)
    c, s_ = math.cos(a), math.sin(a)
    P = lambda u, v: f"{x2 + (u * c - v * s_) * head:.1f},{y2 + (u * s_ + v * c) * head:.1f}"
    hx, hy = x2 - 30 * c * head, y2 - 30 * s_ * head
    shaft = _b5_band(f"M{x1},{y1} L{hx:.1f},{hy:.1f}", w, "url(#P)")
    collar = ''.join(f'<circle cx="{x1 + (hx - x1) * t:.1f}" cy="{y1 + (hy - y1) * t:.1f}" r="{w * 0.75:.1f}" fill="url(#M)" stroke="{INK}" stroke-width="1.8"/>' for t in (0.12, 0.88))
    hd = f"M{P(0, 0)} Q{P(-14, -6)} {P(-36, -16)} Q{P(-28, -4)} {P(-34, 8)} Z"
    return (shaft + collar + ink(f'<path d="{hd}"/>', "url(#M)", 3)
            + spec(f"M{P(-6, -2)} Q{P(-18, -8)} {P(-30, -13)}", 1.4, 0.8)
            + ink(f'<path d="M{P(-22, -2)} L{P(-12, -1)} L{P(-14, 2)} Z"/>', RED, 1.4))


def _b5_drop(x, y, s=1.0):
    p = lambda a, b: f"{x + a * s:.1f},{y + b * s:.1f}"
    return ink(f'<path d="M{p(0, -12)} Q{p(9, 0)} {p(8, 5)} Q{p(6, 12)} {p(0, 12)} Q{p(-6, 12)} {p(-8, 5)} Q{p(-9, 0)} {p(0, -12)} Z"/>', RED, 2.2) + spec(f"M{p(-4, 4)} Q{p(-4, -1)} {p(-1, -5)}", 1.2, 0.8)


def _b5_shark_head(open_=True):
    """Jarvis in profile, facing right: steel snout, painted hull, open jaw with ceramic teeth, red eye."""
    up = "M18,50 Q40,30 78,30 Q104,32 118,48 L86,56 Q62,62 18,64 Z"
    lo = "M26,72 Q60,70 86,70 L112,86 Q86,98 58,94 Q36,90 26,80 Z" if open_ else "M26,66 Q60,64 86,62 L114,54 Q90,80 58,82 Q36,80 26,74 Z"
    return (two_tone(lo, "url(#Md)", 3, 70, True)
            + ''.join(ink(f'<path d="M{80 + 8 * i},{70 + 2.6 * i:.1f} l3.5,-9 l3.5,9 Z"/>', "url(#W)", 1.6) for i in range(3))
            + two_tone(up, "url(#P)", 3.2, 50, True)
            + ''.join(ink(f'<path d="M{82 + 8 * i},{56 - 1.6 * i:.1f} l3.5,9 l3.5,-9 Z"/>', "url(#W)", 1.6) for i in range(4))
            + ink('<path d="M60,32 Q80,30 98,36 L92,44 Q76,40 58,42 Z"/>', "url(#M)", 2.4)
            + spec("M24,48 Q46,34 76,34", 1.8, 0.7)
            + lines("M42,44 L38,58 M50,42 L46,58 M58,42 L54,58", 2.2, 0.7)
            + glow(f'<circle cx="90" cy="44" r="3.4" fill="{RED}"/>'))


V2["sharkbite_passive"] = (
    # Blood in the Water: a drop of blood hits the water and Jarvis's fin is already circling in.
    _b5_ground(64, 92, 44, 13, "url(#Pd)")
    + zap("M34,92 A30,8 0 0 0 94,92", 1.6, 4)
    + _b5_fin(70, 94, 1.15)
    + _b5_drop(40, 50, 1.2)
    + glow(f'<ellipse cx="40" cy="80" rx="10" ry="3" fill="none" stroke="{RED}" stroke-width="2"/>'))

V2["sharkbite_q"] = (
    # Javelin of Jarvis: he hurls the fin-headed javelin; it flies true to stick in the first enemy.
    zap("M18,104 L30,94 M12,88 L22,80 M30,112 L40,104", 1.8, 5)
    + _b5_javelin(24, 100, 106, 22, 6.5, 1.45))

V2["sharkbite_q_recast"] = (
    # Javelin recast: the javelin stands stuck in the ground and he dashes to it.
    ink('<ellipse cx="88" cy="94" rx="20" ry="6"/>', "url(#Md)", 2.6)
    + _b5_javelin(102, 22, 86, 92, 5, 1.0)
    + sym("chev", 28, 72, 0.8) + sym("chev", 50, 72, 0.8)
    + zap("M12,90 L36,90 M18,56 L40,56", 1.8, 4.5))

V2["sharkbite_w"] = (
    # Circling: he goes under, a fin circles the quarry; his next lunge lands two Bite Marks.
    ink('<ellipse cx="62" cy="80" rx="46" ry="16" fill="none"/>', "none", 6)
    + '<ellipse cx="62" cy="80" rx="46" ry="16" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="8 6" opacity="0.8"/>'
    + _b5_figure(62, 88, 0.6, "url(#Md)")
    + NOTCHES(52, 40, 2)
    + _b5_fin(30, 92, 0.8)
    + zap("M46,96 Q62,100 80,96", 1.6, 4))

V2["sharkbite_e"] = (
    # Fin Hop: he hops onto a unit and bounces on, farther, the same way.
    ink('<ellipse cx="50" cy="100" rx="16" ry="5"/>', "url(#Md)", 2.4)
    + _b5_band("M12,98 Q24,34 40,68", 3, "url(#Pe)")
    + zap("M64,70 Q84,26 106,66", 2.2, 5.5)
    + ink('<path d="M98,58 L112,64 L104,76 Z"/>', "#FFFFFF", 2)
    + _b5_figure(50, 100, 0.4, "url(#Md)")
    + T(boot("light", 0), -14, -8, -10, 0.42)
    + zap("M36,82 L30,78 M64,82 L70,78", 1.6, 4))

V2["sharkbite_r"] = (
    # Blood Trail: a javelin punches through a Voyager, revealing and marking them for the hunt.
    _b5_drop(20, 96, 0.6) + _b5_drop(34, 84, 0.7) + _b5_drop(48, 104, 0.5)
    + _b5_figure(66, 104, 0.82, "url(#Md)")
    + _b5_javelin(22, 76, 108, 30, 4.5, 0.9)
    + sym("eye", 32, 38, 1.1))

V2["sharkbite_cq"] = (
    # Chomp: Jarvis lunges, jaws wide, to bite everything in front of him.
    zap("M6,48 L18,48 M4,62 L14,62 M6,76 L16,76", 2, 5)
    + T(_b5_shark_head(True), 0, 0, 0, 0.98))

V2["sharkbite_cw"] = (
    # Thrash: Jarvis whips round in a tight spin, tail and fins lashing everyone nearby.
    _b5_band("M24,40 A44,30 -20 0 1 100,26", 3, "url(#M)") + ink('<path d="M96,18 L108,26 L96,34 Z"/>', "url(#M)", 2.4)
    + _b5_band("M104,88 A44,30 -20 0 1 28,104", 3, "url(#M)") + ink('<path d="M32,96 L20,104 L32,112 Z"/>', "url(#M)", 2.4)
    + T(two_tone("M112,64 Q96,46 64,48 L58,32 L48,49 Q32,52 22,60 L8,48 L14,66 L8,82 L22,72 Q36,82 64,82 Q92,82 104,72 Z", "url(#P)", 3.2, 64, True)
        + ink('<path d="M58,32 L48,49 L64,48 Z"/>', "url(#M)", 2.4)
        + lines("M46,56 L46,74 M56,54 L56,76 M70,54 L70,76", 2, 0.6)
        + spec("M30,56 Q50,48 90,52", 1.6, 0.7)
        + glow(f'<circle cx="96" cy="60" r="3" fill="{RED}"/>'), 0, 0, -24))

V2["sharkbite_ce"] = (
    # Deep Dive: Jarvis bursts nose-first out of the ground, flinging enemies and rock up.
    ink('<path d="M10,96 L44,94 L50,104 L80,104 L86,94 L118,96 L118,104 L10,104 Z"/>', "url(#Md)", 2.8)
    + _b5_rock("M30,80 L38,72 L44,80 Z", "", "url(#Pd)", 38, 2.2) + _b5_rock("M92,70 L100,64 L104,74 Z", "", "url(#Pd)", 98, 2.2)
    + two_tone("M44,98 L52,56 Q58,28 80,14 Q82,44 86,98 Z", "url(#P)", 3.2, 66)
    + ink('<path d="M80,14 Q82,30 74,40 L66,38 Q70,24 80,14 Z"/>', "url(#M)", 2.4)
    + ink('<path d="M82,70 L100,56 L94,84 Z"/>', "url(#M)", 2.6)
    + spec("M50,90 L55,58 Q60,36 74,22", 1.8, 0.7)
    + glow(f'<circle cx="70" cy="48" r="3" fill="{RED}"/>')
    + zap("M24,64 L30,50 M108,52 L112,40 M18,84 L26,72", 1.8, 4.5))

V2["sharkbite_cr"] = (
    # Last Bite: Jarvis's jaws close on a nearly empty health bar: the execute.
    T(ink('<path d="M24,58 Q64,10 104,58 Q64,40 24,58 Z"/>', "url(#P)", 3.2)
      + ink('<path d="M28,70 Q64,104 100,70 Q64,84 28,70 Z"/>', "url(#Md)", 3.2)
      + ''.join(ink(f'<path d="M{34 + 11 * i},{52 - (4 if 1 <= i <= 4 else 0)} l4.5,12 l4.5,-12 Z"/>', "url(#W)", 1.6) for i in range(6))
      + ''.join(ink(f'<path d="M{38 + 11 * i},{78 + (4 if 1 <= i <= 3 else 0)} l4.5,-11 l4.5,11 Z"/>', "url(#W)", 1.6) for i in range(5))
      + spec("M34,52 Q64,20 94,52", 1.8, 0.7), 0, -6)
    + ink('<rect x="18" y="94" width="68" height="14" rx="4"/>', "url(#Md)", 2.6)
    + glow(f'<rect x="21" y="97" width="12" height="8" rx="2" fill="{RED}"/>')
    + zap("M38,90 L38,112", 2.2, 5))
