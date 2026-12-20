# Hand-drawn v2 (Lit Hull) ability glyphs, batch 2. Exec'd by gen_v2.py after glyphs_v2.py, so the
# item motif kit, ink/spec/rim/glow/zap/lamp/two_tone and the old glyphs.py helpers are in scope.
# Helpers here are prefixed _b2_ so batches never clash.


def _b2_flame(x, y, s=1.0, mat="url(#P)", core=True, w=2.8):
    """A painted flame tongue standing on (x, y), about 40*s tall, with a small white-hot core."""
    d = "M0,-40 Q18,-20 16,-6 Q14,6 0,8 Q-14,6 -15,-6 Q-16,-18 -6,-26 Q-4,-14 2,-12 Q8,-24 0,-40 Z"
    out = f'<g transform="translate({x},{y}) scale({s})">' + ink(f'<path d="{d}"/>', mat, w / s)
    out += f'<path d="M-9,-6 Q-10,-16 -5,-21" fill="none" stroke="#FFFFFF" stroke-width="{2 / s:.2f}" stroke-linecap="round" opacity="0.7"/>'
    if core:
        out += glow('<path d="M0,-16 Q8,-6 6,0 Q4,4 0,4 Q-5,4 -6,-1 Q-6,-8 0,-16 Z" fill="url(#E)"/>')
    return out + '</g>'


def _b2_ground(cx, cy, rx, ry, mat="url(#Md)", w=3):
    """A painted ground disc seen at an angle, inked rim, lit back edge."""
    return (ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/>', mat, w)
            + spec(f"M{cx - rx * 0.8},{cy - ry * 0.45} Q{cx - rx * 0.3},{cy - ry * 1.02} {cx + rx * 0.3},{cy - ry * 0.95}", 1.6, 0.45)
            + rim(f"M{cx + rx * 0.85},{cy + ry * 0.4} Q{cx + rx * 0.3},{cy + ry * 1.0} {cx - rx * 0.3},{cy + ry * 0.95}", 1.6, 0.5))


def _b2_helm(x, y, s=1.0, mat="url(#Md)"):
    """An enemy Voyager: a round helmet with a dark visor (generic target)."""
    out = ink('<path d="M-14,6 Q-16,-16 0,-17 Q16,-16 14,6 Q0,11 -14,6 Z"/>', mat, 2.8)
    out += ink('<path d="M-10,-6 Q0,-11 11,-6 L10,1 Q0,4 -9,1 Z"/>', "#0A0E18", 2)
    out += spec("M-10,-10 Q-6,-14 0,-14", 1.5, 0.6)
    return f'<g transform="translate({x},{y}) scale({s})">{out}</g>'


def _p1_boot():
    """A sleek sprint boot facing right around (64, 64): tapered shin, pointed toe, a heel thruster firing back."""
    out = glow('<path d="M30,62 L2,52 L10,68 L0,82 L30,76 Z" fill="url(#E)"/>')
    out += ink('<path d="M26,58 L40,56 L40,80 L26,78 Z"/>', "url(#M)", 3)
    out += ink('<path d="M44,36 L30,22 L52,30 Z"/>', "url(#Pd)", 3)
    out += two_tone("M50,26 L72,26 Q76,26 76,32 L76,48 Q84,56 100,58 L116,62 Q126,66 124,78 L42,80 Q38,80 38,74 L44,32 Q44,26 50,26 Z", "url(#P)", 3.4, 72)
    out += ink('<path d="M36,78 L126,76 Q126,90 114,90 L42,90 Q34,90 36,78 Z"/>', "url(#Md)", 3)
    out += ink('<rect x="42" y="24" width="38" height="9" rx="3"/>', "url(#M)", 2.6)
    out += zap("M52,40 L58,68 L112,70", 2, 5)
    out += spec("M47,36 L44,72", 2, 0.7) + spec("M42,82 L112,82", 1.4, 0.45) + rim("M118,66 Q123,70 121,75", 1.8, 0.6)
    return out


def _p1_drawbar():
    """A rail drawbar lying along x through (64, 64): a heavy steel bar, round eyes at both ends with glowing pins."""
    out = two_tone("M26,54 L102,54 L102,74 L26,74 Z", "url(#M)", 3.6, 64, True)
    out += ink('<rect x="54" y="50" width="20" height="28" rx="3"/>', "url(#P)", 3)
    out += lines("M58,56 L70,72 M58,64 L66,74 M62,54 L70,64", 2, 0.5)
    for x in (18, 110):
        out += two_tone(f"M{x},46 A18,18 0 1 1 {x - 0.1},46 Z", "url(#M)", 3.4, 64 + 0, True).replace(f"M{x},46 A18,18 0 1 1 {x - 0.1},46 Z", f"M{x},46 A18,18 0 1 1 {x - 0.1},46 Z")
        out += ink(f'<circle cx="{x}" cy="64" r="8"/>', "#0A0E18", 2.4) + lamp(x, 64, 4.4)
    out += spec("M28,57.5 L100,57.5", 2.2, 0.8) + spec("M5,58 A14,14 0 0 1 14,48", 2, 0.75) + spec("M97,58 A14,14 0 0 1 106,48", 2, 0.75)
    return out


def _p1_sun(x, y, r):
    """A small sun: painted flame tongues all round a painted disc with a white-hot face and one dark spot."""
    out = ""
    for i in range(10):
        a_ = i * 36
        out += (f'<g transform="rotate({a_} {x} {y})">'
                + ink(f'<path d="M{x - r * 0.42},{y - r * 0.82} Q{x - r * 0.3},{y - r * 1.35} {x + r * 0.08},{y - r * 1.62} Q{x + r * 0.02},{y - r * 1.3} {x + r * 0.42},{y - r * 0.82} Z"/>', "url(#P)", 2.6)
                + '</g>')
    out += ink(f'<circle cx="{x}" cy="{y}" r="{r}"/>', "url(#P)", 3.2)
    out += glow(f'<circle cx="{x}" cy="{y}" r="{r * 0.68}" fill="url(#E)"/>')
    out += ink(f'<path d="M{x + r * 0.05},{y + r * 0.28} Q{x + r * 0.1},{y + r * 0.08} {x + r * 0.32},{y + r * 0.1} Q{x + r * 0.52},{y + r * 0.16} {x + r * 0.46},{y + r * 0.36} Q{x + r * 0.36},{y + r * 0.52} {x + r * 0.16},{y + r * 0.46} Q{x},{y + r * 0.42} {x + r * 0.05},{y + r * 0.28} Z"/>', "url(#Pd)", 2)
    out += ink(f'<circle cx="{x - r * 0.3}" cy="{y + r * 0.42}" r="{r * 0.09}"/>', "url(#Pd)", 1.6)
    out += spec(f"M{x - r * 0.82},{y - r * 0.2} A{r * 0.85},{r * 0.85} 0 0 1 {x - r * 0.2},{y - r * 0.82}", 2.2, 0.75)
    out += rim(f"M{x + r * 0.86},{y + r * 0.3} A{r * 0.9},{r * 0.9} 0 0 1 {x + r * 0.2},{y + r * 0.88}", 2, 0.55)
    return out


# ---------------------------------------------------------------- Cinder (re-entry burn assassin)
V2["cinder_passive"] = (
    # Afterburn: a sleek thruster boot dashes up-right on its heel jet, the ground strip behind it still burning.
    ink('<path d="M12,102 Q10,92 22,88 L62,70 Q72,66 75,73 Q78,80 68,84 L28,104 Q16,110 12,102 Z"/>', "url(#Md)", 3)
    + lines("M22,98 L64,78", 2.4, 0.6)
    + _b2_flame(28, 98, 0.62) + _b2_flame(52, 86, 0.5)
    + T(_p1_boot(), 14, -12, -18, 0.66)
    + zap("M22,40 L36,36 M20,54 L36,52", 2, 5))

V2["cinder_q"] = (
    # Ember Slash: a wide burning cone-cut licking with flame, a curved knife finishing the swing.
    ink('<path d="M16,86 Q14,64 24,50 Q16,44 18,34 Q26,40 35,41 Q44,33 54,30 Q52,22 58,14 Q62,24 67,28 Q78,27 88,31 Q92,22 102,20 Q98,28 100,37 Q108,42 112,52 Q92,40 66,44 Q36,52 28,88 Z"/>', "url(#P)", 3)
    + spec("M21,70 Q24,52 40,42", 2, 0.7) + rim("M34,80 Q42,56 66,48", 1.8, 0.55)
    + zap("M27,84 Q36,54 66,46 Q92,42 108,50", 2, 5)
    + T(blade("curved", "url(#M)", "bar", "url(#Pd)", True, None, 1.15), -4, 10, 48, 0.6))

V2["cinder_w"] = (
    # Flashover: every trail on the ground goes up at once, three flame columns flaring from the burn lines.
    _b2_ground(62, 92, 48, 14)
    + lines("M24,92 L50,86 M56,98 L84,90 M70,84 L98,88", 3, 0.7)
    + zap("M26,94 L48,88 M58,98 L80,92 M74,86 L96,88", 1.6, 4)
    + _b2_flame(36, 88, 0.72) + _b2_flame(88, 86, 0.66) + _b2_flame(62, 92, 1.12)
    + zap("M44,40 L36,30 M80,40 L90,32 M62,30 L62,18", 1.6, 4))

V2["cinder_e"] = (
    # Re-Entry: a drop capsule diving down-right behind its white-hot heat shield, plasma streaks behind it.
    zap("M14,40 L40,54 M18,64 L36,70 M34,18 L52,38", 2, 5)
    + T(ink('<path d="M44,40 L84,40 L96,82 L32,82 Z"/>', "url(#M)", 3.2)
        + ink('<path d="M50,52 L78,52 L80,62 L48,62 Z"/>', "#0A0E18", 2.2)
        + glow('<rect x="54" y="55" width="20" height="4" rx="2" fill="ACC" opacity="0.8"/>')
        + ink('<rect x="54" y="30" width="20" height="10" rx="3"/>', "url(#Md)", 2.6)
        + spec("M47,44 L37,78", 2, 0.75)
        + ink('<path d="M26,80 L102,80 Q100,98 64,100 Q28,98 26,80 Z"/>', "url(#P)", 3.2)
        + rim("M96,88 Q84,96 64,97", 2, 0.6)
        + glow('<path d="M22,100 Q64,124 106,100" fill="none" stroke="ACC" stroke-width="6" opacity="0.55" stroke-linecap="round"/>'
               '<path d="M28,102 Q64,120 100,102" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round"/>'),
        2, -4, -40, 0.82))

V2["cinder_r"] = (
    # Burnout: a long white-hot dash punching through three enemy helmets, knocking them aside, burning trail behind.
    ink('<path d="M14,110 L84,34 Q92,18 108,16 Q112,30 98,46 L22,116 Q12,120 14,110 Z"/>', "url(#P)", 3)
    + spec("M18,108 L86,36", 2, 0.6)
    + _b2_helm(36, 64, 0.95) + _b2_helm(84, 76, 0.95) + _b2_helm(60, 40, 0.8)
    + zap("M18,112 L100,26", 2.6, 6.5)
    + lamp(102, 24, 5)
    + zap("M22,58 L14,54 M98,82 L108,86 M46,30 L42,22", 1.6, 4)
    + _b2_flame(28, 104, 0.42, core=False))


# ---------------------------------------------------------------- Coil (magnetic brawler)
def _b2_magnet(x=64, y=64, s=1.0, r=0):
    """A horseshoe magnet, open end up, painted body with steel pole caps."""
    out = two_tone("M36,30 L52,30 L52,62 Q52,76 64,76 Q76,76 76,62 L76,30 L92,30 L92,64 Q92,94 64,94 Q36,94 36,64 Z", "url(#P)", 3.4, 64)
    out += ink('<rect x="35" y="20" width="18" height="14" rx="2"/><rect x="75" y="20" width="18" height="14" rx="2"/>', "url(#M)", 3)
    out += spec("M40,38 L40,66 Q42,84 56,90", 2, 0.7) + spec("M38,23 L50,23", 1.4, 0.7)
    out += rim("M88,40 L88,64 Q88,84 72,90", 1.8, 0.55)
    return T(out, x - 64, y - 64, r, s)


V2["coil_passive"] = (
    # Polarity: a horseshoe magnet under a five-pip charge bar; the fifth pip arcs out as a chain shock.
    _b2_magnet(56, 72, 0.72)
    + ink('<rect x="22" y="20" width="74" height="16" rx="5"/>', "url(#Md)", 3)
    + ''.join(ink(f'<rect x="{27 + i * 13.5}" y="24" width="10" height="8" rx="2"/>', "#0A0E18", 1.6) for i in range(5))
    + glow(''.join(f'<rect x="{28 + i * 13.5}" y="25" width="8" height="6" rx="1.5" fill="url(#E)"/>' for i in range(5)))
    + zap("M44,52 L56,46 L54,54 L68,48", 1.8, 4.5)
    + zap("M92,38 L104,50 L98,54 L110,68 M100,52 L112,46", 1.8, 4.5))

V2["coil_q"] = (
    # Magnet Spin: a copper-wound drum whirling on its axis, two painted spin blades sweeping round it.
    _b2_ground(64, 88, 46, 13)
    + ink('<path d="M18,62 Q20,36 52,26 Q40,38 40,52 L48,50 L34,70 L22,52 L30,54 Q30,46 34,40 Q24,46 18,62 Z"/>', "url(#P)", 3)
    + ink('<path d="M110,66 Q108,92 76,100 Q88,88 88,76 L80,78 L94,58 L106,76 L98,74 Q98,82 94,88 Q104,82 110,66 Z"/>', "url(#P)", 3)
    + coil(64, 62, 30, 40, 5)
    + spec("M24,56 Q28,40 44,30", 1.6, 0.6)
    + zap("M44,34 Q64,22 84,32 M44,92 Q64,100 82,92", 1.6, 4.5))

V2["coil_w"] = (
    # Polar Slam: a magnet-crest shield driven into the ground, the shockwave cracking out to stun.
    _b2_ground(60, 94, 46, 12)
    + lines("M22,94 L34,92 L30,100 M86,96 L100,96 M48,104 L56,100", 2.4, 0.85)
    + T(plate("heater", "url(#P)", 3.6), -4, -6, 0, 0.76)
    + _b2_magnet(60, 58, 0.42)
    + zap("M24,90 L16,80 L22,78 L14,70 M96,90 L104,82 L100,80 L108,72", 1.8, 4.5)
    + sym("star", 22, 30, 0.5) + sym("star", 100, 30, 0.5))

V2["coil_e"] = (
    # Charged Fist: a coil-wrapped gauntlet punching right, sparks on the knuckles, dash streaks behind.
    zap("M14,46 L32,46 M12,62 L28,62 M16,78 L32,78", 2, 5)
    + T(gauntlet("url(#P)", "url(#M)")
        + coil(64, 106, 54, 12, 2, False), 6, -2, 90, 0.72)
    + zap("M104,40 L112,48 L106,52 L114,60 M106,74 L114,82", 1.8, 4.5))

V2["coil_r"] = (
    # Magnetic Collapse: a magnet core on a ground ring drags three enemies inward and stuns them.
    _b2_ground(64, 84, 50, 16)
    + glow('<ellipse cx="64" cy="84" rx="40" ry="12" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="6 5" opacity="0.8"/>')
    + _b2_helm(24, 70, 0.72) + _b2_helm(104, 70, 0.72) + _b2_helm(64, 28, 0.66)
    + zap("M34,72 L46,74 M94,72 L82,74 M64,40 L64,48", 2, 5)
    + _b2_magnet(64, 72, 0.5, 180)
    + lamp(64, 60, 4))


# ---------------------------------------------------------------- Comet (ice-hauler engage)
def _b2_shard(x, y, s=1.0, r=0, mat="url(#Gl)"):
    """A faceted ice shard pointing up (tip at y-40*s), for rotation by r."""
    out = two_tone("M64,20 L82,42 L78,96 L64,108 L50,96 L46,42 Z", mat, 3.4 / s ** 0.5, 64)
    out += lines("M64,22 L64,106 M46,42 L64,54 L82,42", 2, 0.5)
    out += spec("M50,46 L54,92", 2.4, 0.8) + spec("M61,26 L50,40", 2, 0.8)
    out += rim("M78,50 L75,92", 2, 0.5)
    return T(out, x - 64, y - 64, r, s)


V2["comet_passive"] = (
    # Coma: ice crystals growing ever bigger along a dead-straight track, frost building as he keeps going.
    ink('<path d="M14,100 L104,62 L108,72 L18,110 Z"/>', "url(#Md)", 3)
    + zap("M18,104 L104,66", 1.6, 4)
    + _b2_shard(30, 88, 0.32, 8) + _b2_shard(56, 72, 0.46, 8) + _b2_shard(88, 50, 0.62, 8)
    + sym("chev", 30, 40, 0.7) + sym("chev", 46, 40, 0.7))

V2["comet_q"] = (
    # Ice Shard: one long ice spear thrown up-right, frost streaks peeling off behind it.
    zap("M16,98 L40,74 M30,108 L50,88 M14,82 L30,68", 1.8, 5)
    + _b2_shard(66, 58, 0.9, 45)
    + sym("snow", 28, 32, 0.6))

V2["comet_w"] = (
    # Coma Shell: a faceted ice shell sealed round its owner, frost ready to burst out when it melts.
    _b2_ground(64, 92, 48, 13)
    + two_tone("M40,92 L22,70 L28,40 L50,22 L78,22 L100,40 L106,70 L88,92 Z", "url(#Gl)", 3.4, 64)
    + lines("M28,40 L46,52 L50,22 M46,52 L82,52 L78,22 M82,52 L100,40 M46,52 L40,92 M82,52 L88,92 M22,70 L46,52 M106,70 L82,52", 2, 0.55)
    + spec("M30,44 L50,26 L76,26", 2.6, 0.8) + rim("M102,46 L104,68 L88,88", 2, 0.6)
    + sym("snow", 64, 70, 0.9)
    + zap("M14,84 L22,78 M114,84 L106,78", 1.6, 4))

V2["comet_e"] = (
    # Tail Spin: the icy head whips its tail round in a full circle, flinging a diver back.
    ink('<path d="M64,24 Q100,24 104,58 Q106,90 72,98 Q40,102 28,78 Q46,92 70,86 Q94,78 90,56 Q86,36 64,36 Q44,36 38,52 L30,44 Q38,24 64,24 Z"/>', "url(#P)", 3)
    + spec("M40,36 Q52,26 70,26", 2, 0.7) + rim("M96,74 Q88,90 70,94", 2, 0.55)
    + T(orb(30, False), -2, 2, 0, 0.5)
    + _b2_helm(24, 36, 0.7)
    + zap("M34,50 L26,58 M18,50 L12,52 M32,24 L28,18", 1.6, 4))

V2["comet_r"] = (
    # Long Burn: the comet's icy head slams into a Voyager (stun), the path behind it frozen into ice spikes.
    ink('<path d="M12,100 Q14,90 26,86 L70,64 L78,76 L34,102 Q16,110 12,100 Z"/>', "url(#Md)", 3)
    + _b2_shard(24, 90, 0.3, -10) + _b2_shard(40, 82, 0.34, 10) + _b2_shard(56, 74, 0.3, -6)
    + zap("M16,98 L76,68", 1.6, 4.5)
    + glow('<path d="M56,74 Q50,48 70,28" fill="none" stroke="ACC" stroke-width="6" opacity="0.55" stroke-linecap="round"/>')
    + ink('<path d="M60,62 Q56,34 78,28 Q100,26 102,48 Q102,68 80,72 Q64,72 60,62 Z"/>', "url(#Gl)", 3.4)
    + lines("M66,40 L80,50 L96,40 M80,50 L80,70", 2, 0.5)
    + spec("M64,50 Q66,36 78,32", 2.4, 0.85) + rim("M98,54 Q94,66 82,68", 2, 0.6)
    + _b2_helm(104, 74, 0.68) + sym("star", 108, 52, 0.55))


# ---------------------------------------------------------------- Cordon (station security warden)
def _b2_hex(x, y, r, mat="url(#Gl)", w=2.8):
    pts = " ".join(f"{x + r * c:.1f},{y + r * s_:.1f}" for c, s_ in ((1, 0), (0.5, 0.866), (-0.5, 0.866), (-1, 0), (-0.5, -0.866), (0.5, -0.866)))
    return (ink(f'<polygon points="{pts}"/>', mat, w)
            + spec(f"M{x - r * 0.8},{y - r * 0.1} L{x - r * 0.42},{y - r * 0.72} L{x + r * 0.35},{y - r * 0.72}", 1.6, 0.7))


V2["cordon_passive"] = (
    # Sworn Guard: the officer's crest shield; an ability hit (spark top left) lights it and shields the squad.
    T(plate("heater", "url(#P)", 3.6), 2, 6, 0, 0.78)
    + ink('<circle cx="66" cy="62" r="14"/>', "url(#M)", 3)
    + sym("star", 66, 62, 0.85)
    + zap("M18,22 L30,34 L24,36 L38,46", 2, 5)
    + glow('<path d="M22,96 Q64,118 106,96" fill="none" stroke="ACC" stroke-width="5" opacity="0.5" stroke-linecap="round"/>'
           '<path d="M26,98 Q64,116 102,98" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-dasharray="6 5"/>'))

V2["cordon_q"] = (
    # Drag Line: a wrist reel fires a clamp on a cable; it bites an enemy and drags (slows) them back.
    zap("M42,80 L84,40", 1.8, 4.5)
    + ink('<path d="M12,76 L40,70 L46,96 L18,102 Z"/>', "url(#P)", 3)
    + ink('<circle cx="29" cy="86" r="9"/>', "url(#M)", 2.6) + ink('<circle cx="29" cy="86" r="3"/>', "url(#Md)", 1.6)
    + spec("M15,79 L38,74", 1.6, 0.6)
    + _b2_helm(96, 32, 0.82)
    + T(ink('<path d="M56,48 L72,48 L72,62 L82,74 L75,80 L64,68 L53,80 L46,74 L56,62 Z"/>', "url(#M)", 3)
        + spec("M58,51 L58,60", 1.4, 0.7), 20, -20, -135, 0.85)
    + T(sym("chev", 64, 64, 0.6), -2, 16, 135, 1)
    + T(sym("chev", 64, 64, 0.6), 8, 6, 135, 1))

V2["cordon_w"] = (
    # Hard-Light Barrier: a wrist emitter throws up a wall of hard-light hex panels in front of an ally.
    _b2_helm(64, 28, 0.9)
    + ''.join(_b2_hex(x, y, 12.6, w=2.6) for x in (26, 64, 102) for y in (46, 68))
    + ''.join(_b2_hex(x, y, 12.6, w=2.6) for x in (45, 83) for y in (57, 79))
    + zap("M30,98 L28,78 M30,98 L46,86", 1.6, 4)
    + ink('<path d="M16,96 L44,96 L42,108 L18,108 Z"/>', "url(#M)", 3)
    + lamp(30, 98, 3.4))

def _b2_bollard():
    c = uid("b2")
    body = "M42,50 Q42,34 64,34 Q86,34 86,50 L86,86 Q86,94 64,94 Q42,94 42,86 Z"
    return (ink(f'<path d="{body}"/>', "url(#P)", 3.4)
            + f'<clipPath id="{c}"><path d="{body}"/></clipPath>'
            + f'<g clip-path="url(#{c})"><path d="M30,74 L50,54 L60,54 L40,74 Z M50,74 L70,54 L80,54 L60,74 Z M70,74 L90,54 L100,54 L80,74 Z" fill="#141826"/>'
              f'<rect x="64" y="20" width="40" height="90" fill="#151A28" opacity="0.45"/></g>'
            + f'<path d="{body}" fill="none" stroke="{INK}" stroke-width="3.4"/>'
            + ink('<path d="M42,52 L86,52 M42,76 L86,76" fill="none"/>', "none", 2.6)
            + spec("M47,50 Q48,40 62,38", 2.2, 0.75) + rim("M82,80 L82,88", 2, 0.5))

V2["cordon_e"] = (
    # Stand Firm: a hazard-striped security bollard slams into the deck; its ring stuns anyone who stays close.
    _b2_ground(64, 88, 50, 16)
    + glow('<ellipse cx="64" cy="88" rx="40" ry="12" fill="none" stroke="ACC" stroke-width="3.4" stroke-dasharray="10 6" opacity="0.85"/>')
    + _b2_bollard()
    + lamp(64, 30, 4.5)
    + zap("M42,88 L24,78 L18,84 M86,88 L104,78 L108,82", 1.8, 4.5)
    + sym("star", 24, 48, 0.5) + sym("star", 104, 48, 0.5))

V2["cordon_r"] = (
    # Bastion Protocol: a fortified bastion gate, a hard-light dome raised over every ally around it.
    glow('<path d="M14,98 A50,58 0 0 1 114,98" fill="none" stroke="ACC" stroke-width="6" opacity="0.45"/>'
         '<path d="M18,98 A46,54 0 0 1 110,98" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="8 6"/>')
    + two_tone("M36,98 L36,54 L46,54 L46,46 L56,46 L56,54 L72,54 L72,46 L82,46 L82,54 L92,54 L92,98 Z", "url(#P)", 3.4, 64)
    + ink('<path d="M54,98 L54,78 Q64,66 74,78 L74,98 Z"/>', "url(#Md)", 3)
    + plate_rows(38, 90, (58,), 6, "url(#M)")
    + rivets([(42, 72), (86, 72), (42, 88), (86, 88)])
    + spec("M39,96 L39,58", 1.6, 0.6)
    + lamp(64, 82, 3.6))


# ---------------------------------------------------------------- Corona (solar physicist mage)
def _b2_sun(x, y, r, spots=True):
    """A painted star globe: class paint, dark sunspots, lit top-left."""
    out = ink(f'<circle cx="{x}" cy="{y}" r="{r}"/>', "url(#P)", 3.2)
    if spots:
        out += ink(f'<circle cx="{x - r * 0.25}" cy="{y - r * 0.1}" r="{r * 0.2}"/><circle cx="{x + r * 0.35}" cy="{y + r * 0.3}" r="{r * 0.26}"/><circle cx="{x + r * 0.15}" cy="{y - r * 0.45}" r="{r * 0.12}"/>', "url(#Pd)", 2)
    out += spec(f"M{x - r * 0.75},{y - r * 0.15} A{r * 0.78},{r * 0.78} 0 0 1 {x - r * 0.15},{y - r * 0.75}", 2.2, 0.75)
    out += rim(f"M{x + r * 0.8},{y + r * 0.3} A{r * 0.85},{r * 0.85} 0 0 1 {x + r * 0.2},{y + r * 0.82}", 2, 0.55)
    return out


V2["corona_passive"] = T(
    # Afterglow: the magnetic bottle with a captured flare inside; each hit lets a little sear out.
    ink('<rect x="38" y="28" width="52" height="70" rx="14"/>', "#0E1322", 3.2)
    + glow('<circle cx="64" cy="62" r="16" fill="url(#E)"/>')
    + glow('<path d="M50,62 Q64,40 78,62 Q64,84 50,62" fill="none" stroke="ACC" stroke-width="2.4" opacity="0.8"/>')
    + '<rect x="38" y="28" width="52" height="70" rx="14" fill="url(#Gl)" opacity="0.35"/>'
    + ink('<rect x="34" y="20" width="60" height="12" rx="4"/><rect x="34" y="94" width="60" height="12" rx="4"/>', "url(#M)", 3)
    + ink('<rect x="30" y="34" width="8" height="58" rx="3"/><rect x="90" y="34" width="8" height="58" rx="3"/>', "url(#C)", 2.4)
    + spec("M44,36 L44,88", 2.4, 0.7) + spec("M38,23 L90,23", 1.4, 0.6)
    + zap("M98,48 L110,40 L106,50 L116,46", 1.6, 4) + zap("M30,78 L18,86 L22,76 L12,80", 1.6, 4), -6, -4, 0, 0.94)

V2["corona_q"] = (
    # Sunspot: a small sun ringed in flame tongues, a dark spot on its white-hot face, burning a zone on the ground.
    _b2_ground(62, 94, 46, 13, "url(#Pd)")
    + glow('<ellipse cx="62" cy="94" rx="36" ry="9" fill="ACC" opacity="0.35"/>')
    + zap("M38,90 L34,80 M62,92 L62,82 M86,90 L90,80", 1.8, 4.5)
    + _p1_sun(62, 50, 20))

def _b2_loop(d):
    """A thick painted arch (a solar prominence loop) with an energy core line."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="11" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="ACC" stroke-width="6.5" stroke-linecap="round"/>'
            + glow(f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/>'))


V2["corona_w"] = (
    # Coronal Drop: a slow, heavy flare falls from above onto a targeted ring and stuns.
    _b2_ground(56, 94, 40, 12)
    + glow('<ellipse cx="56" cy="94" rx="30" ry="8" fill="none" stroke="ACC" stroke-width="3" opacity="0.85"/>'
           '<path d="M26,94 L36,94 M76,94 L86,94" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/>')
    + _b2_flame(56, 76, 1.45)
    + zap("M84,20 L84,44 M96,30 L96,52 M26,24 L26,40", 2, 5)
    + sym("star", 100, 72, 0.55))

V2["corona_e"] = (
    # Flux Shield: a round solar buckler, magnetic flux loops arching off its rim.
    _b2_loop("M38,44 C12,22 34,4 50,32") + _b2_loop("M90,44 C116,22 94,4 78,32") + _b2_loop("M38,84 C14,102 30,118 48,96")
    + T(plate("round", "url(#P)", 3.6), 0, 0, 0, 0.74)
    + ''.join(f'<rect x="61.5" y="34" width="5" height="10" rx="2" fill="url(#Pd)" stroke="{INK}" stroke-width="1.6" transform="rotate({a_} 64 64)"/>' for a_ in range(0, 360, 45))
    + ink('<circle cx="64" cy="64" r="15"/>', "url(#M)", 3)
    + lamp(64, 64, 7))

V2["corona_r"] = (
    # Supernova: the captured star bursts in a huge spiked blast, a shock ring stunning everything around.
    glow('<ellipse cx="64" cy="90" rx="50" ry="14" fill="none" stroke="ACC" stroke-width="4" opacity="0.55"/>')
    + ink(star(64, 58, 48, 20, 8), "url(#P)", 3.2)
    + ink(star(64, 58, 30, 14, 8).replace("<path", '<path transform="rotate(22.5 64 58)"'), "url(#Pe)", 2.4)
    + spec("M30,42 L44,46 M46,22 L54,36", 2, 0.7)
    + glow('<circle cx="64" cy="58" r="14" fill="url(#E)"/>'))


# ---------------------------------------------------------------- Corvid (drone-swarm assassin)
def _p1_crow(x, y, s=1.0, r=0, glide=False):
    """A chunky crow drone seen from above, flying up around (64, 64), about 124 wide at s=1:
    broad painted wings with three fingered tips, a slim body, fan tail, steel beak and a glowing eye.
    r turns it (90 = flying right); glide sweeps the wings back for a dive."""
    k = min(3.2 / s, 7.5)  # keep the ink line chunky after scaling down
    wl = "M58,44 Q36,26 2,22 L12,36 L0,42 L14,50 L4,58 L20,62 L14,72 Q40,66 58,70 Z"
    sp = "M6,25 Q36,28 54,44"
    if glide:
        wl = "M58,44 Q36,44 14,72 L28,72 L18,86 L34,84 L30,98 L42,90 Q50,80 58,70 Z"
        sp = "M18,68 Q36,48 54,46"
    wr = re.sub(r"(-?\d+(?:\.\d+)?),", lambda m: f"{128 - float(m.group(1)):g},", wl)
    out = ink('<path d="M58,80 L46,106 Q64,114 82,106 L70,80 Z"/>', "url(#Pd)", k)
    out += ink(f'<path d="{wl}"/>', "url(#P)", k) + ink(f'<path d="{wr}"/>', "url(#Pd)", k)
    out += two_tone("M64,30 Q76,34 75,54 L72,84 Q64,92 56,84 L53,54 Q52,34 64,30 Z", "url(#P)", k, 66)
    out += ink('<path d="M57,24 L64,2 L71,24 Z"/>', "url(#M)", k * 0.8)
    out += ink('<circle cx="64" cy="30" r="12"/>', "url(#Pd)", k)
    out += spec(sp, 2.6, 0.75) + spec("M58,46 L57,74", 2.4, 0.6)
    out += glow('<circle cx="64" cy="29" r="8" fill="ACC" opacity="0.5"/><circle cx="64" cy="29" r="5" fill="url(#E)"/>')
    return T(out, x - 64, y - 64, r, s)


V2["corvid_passive"] = (
    # Flock Mark: a crow drone latches onto an enemy Voyager's helmet; three lit pips count the marks, the third arms the pop.
    _b2_helm(64, 86, 1.75)
    + _p1_crow(62, 44, 0.62, -16)
    + lamp(22, 92, 4.4) + lamp(22, 76, 4.4) + lamp(22, 60, 4.4))

V2["corvid_q"] = (
    # Peck Swarm: three chunky crow drones shot out in a fan to the right, speed streaks behind.
    zap("M14,36 L28,40 M12,64 L26,64 M14,92 L28,88", 2, 5)
    + _p1_crow(58, 30, 0.44, 70, True)
    + _p1_crow(56, 96, 0.44, 110, True)
    + _p1_crow(76, 62, 0.56, 90, True))

V2["corvid_w"] = (
    # Scatter: Corvid bursts apart: crow drones fly off in every direction from a flash where she stood.
    glow('<circle cx="62" cy="64" r="14" fill="ACC" opacity="0.45"/><circle cx="62" cy="64" r="7.5" fill="url(#E)"/>')
    + zap("M62,44 L62,36 M45,74 L39,78 M79,74 L85,78", 2, 5)
    + _p1_crow(30, 38, 0.42, -60)
    + _p1_crow(96, 38, 0.42, 60)
    + _p1_crow(62, 96, 0.42, 180))

V2["corvid_e"] = (
    # Reform: the drones snap back into one crow that blinks along a dashed arc onto a marked target.
    glow('<path d="M14,108 Q14,64 40,48" fill="none" stroke="ACC" stroke-width="5" stroke-dasharray="3 9" stroke-linecap="round" opacity="0.9"/>')
    + _b2_helm(96, 78, 1.15)
    + glow('<circle cx="96" cy="76" r="22" fill="none" stroke="ACC" stroke-width="4" opacity="0.5"/><circle cx="96" cy="76" r="22" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="7 5"/>')
    + _p1_crow(56, 42, 0.58, 125, True))

V2["corvid_r"] = (
    # Flock Strike: the whole flock wheels round one target, diving in pass after pass.
    _b2_ground(60, 92, 42, 12)
    + _b2_helm(60, 78, 1.2)
    + glow('<path d="M22,70 A40,40 0 0 1 100,64" fill="none" stroke="ACC" stroke-width="3" opacity="0.7" stroke-dasharray="4 7"/>')
    + _p1_crow(26, 46, 0.34, 135)
    + _p1_crow(96, 44, 0.34, 225)
    + _p1_crow(60, 30, 0.36, 180)
    + sym("cross", 60, 60, 0.45))


# ---------------------------------------------------------------- Coupler (freight-link tank)
def _b2_chain(x1, y1, x2, y2, n, rx=8, ry=5, mat="url(#M)"):
    """n chunky steel links along a line, alternating flat and edge-on."""
    import math
    a = math.degrees(math.atan2(y2 - y1, x2 - x1))
    out = ""
    for i in range(n):
        t = (i + 0.5) / n
        x, y = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t
        if i % 2 == 0:
            out += (f'<g transform="translate({x:.1f},{y:.1f}) rotate({a:.1f})"><ellipse rx="{rx}" ry="{ry}" fill="none" stroke="{INK}" stroke-width="7"/>'
                    f'<ellipse rx="{rx}" ry="{ry}" fill="none" stroke="{mat}" stroke-width="3.4"/>'
                    f'<path d="M{-rx * 0.7},{-ry * 0.6} Q0,{-ry - 1} {rx * 0.6},{-ry * 0.7}" fill="none" stroke="#FFF" stroke-width="1.2" opacity="0.7"/></g>')
        else:
            out += (f'<g transform="translate({x:.1f},{y:.1f}) rotate({a:.1f})">' + ink(f'<rect x="{-rx}" y="-2.6" width="{rx * 2}" height="5.2" rx="2.6"/>', mat, 2.4) + '</g>')
    return out


def _b2_knuckle(x, y, s=1.0, r=0, mat="url(#M)"):
    """A rail knuckle coupler head, jaw open to the right."""
    out = ink('<rect x="22" y="56" width="34" height="16" rx="3"/>', "url(#Md)", 3)
    out += two_tone("M50,40 L80,40 Q100,40 104,56 L90,58 Q86,52 78,52 L72,52 L72,76 L78,76 Q86,76 90,70 L104,72 Q100,88 80,88 L50,88 Z", mat, 3.2, 64, True)
    out += spec("M54,44 L80,44 Q94,45 99,52", 1.8, 0.75) + rivets([(58, 50), (58, 78)], 2.2)
    return T(out, x - 64, y - 64, r, s)


V2["coupler_passive"] = (
    # Slack: two enemy Voyagers chained together; a stun on one jolts down the chain into the other.
    zap("M40,60 L54,52 L54,60 L70,50 L70,58 L84,48", 1.6, 4)
    + _b2_chain(36, 84, 92, 56, 5, 10, 6.5)
    + _b2_helm(28, 88, 1.0) + _b2_helm(98, 52, 1.0)
    + sym("star", 28, 62, 0.6) + sym("star", 98, 26, 0.5))

V2["coupler_q"] = (
    # Hitch Chain: a knuckle coupler flung out on its chain bites one enemy, a dashed link leaps to the next.
    _b2_chain(14, 108, 50, 72, 4)
    + _b2_knuckle(64, 58, 0.56, -45)
    + _b2_helm(88, 32, 0.82)
    + glow('<path d="M100,40 Q116,52 112,66" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="5 4" stroke-linecap="round"/>')
    + _b2_helm(108, 74, 0.56))

V2["coupler_w"] = (
    # Buffer: a sprung rail buffer, its round steel plate braced on a coiled spring, shield arcs in front.
    ink('<rect x="14" y="40" width="18" height="52" rx="3"/>', "url(#Pd)", 3)
    + ink('<rect x="30" y="58" width="34" height="16" rx="3"/>', "url(#Md)", 3)
    + ''.join(ink(f'<rect x="{x}" y="52" width="6" height="28" rx="3"/>', "url(#C)", 2) for x in (34, 42, 50, 58))
    + ink('<rect x="62" y="54" width="14" height="24" rx="3"/>', "url(#M)", 3)
    + ink('<ellipse cx="82" cy="66" rx="12" ry="34"/>', "url(#P)", 3.4)
    + ink('<ellipse cx="84" cy="66" rx="5" ry="20"/>', "url(#Pd)", 2)
    + spec("M74,46 Q72,62 74,84", 2, 0.75) + rim("M92,48 Q95,66 92,84", 2, 0.55)
    + zap("M100,30 Q114,66 100,102", 2.2, 6)
    + rivets([(23, 48), (23, 84)]))

V2["coupler_e"] = (
    # Drawbar: a massive rigid drawbar pinned between two linked enemies hauls both ends in toward the middle.
    T(_p1_drawbar(), 0, -2, -30, 1.0)
    + T(sym("chev", 64, 64, 0.75), -26, -26, -30, 1) + T(sym("chev", 64, 64, 0.75), 26, 6, 150, 1))

V2["coupler_r"] = (
    # Runaway Train: a freight locomotive charging right at full throttle, headlamp blazing.
    zap("M12,40 L24,40 M10,56 L22,56 M14,72 L24,72", 2, 5)
    + ink('<rect x="26" y="26" width="28" height="52" rx="4"/>', "url(#Pd)", 3.2)
    + ink('<rect x="32" y="34" width="16" height="14" rx="2"/>', "#0A0E18", 2.2)
    + ink('<rect x="84" y="24" width="12" height="22" rx="2"/>', "url(#Md)", 3)
    + two_tone("M50,44 L100,44 Q110,44 110,58 Q110,72 100,72 L50,72 Z", "url(#P)", 3.4, 58, True)
    + ink('<rect x="64" y="40" width="6" height="36" rx="2"/><rect x="82" y="40" width="6" height="36" rx="2"/>', "url(#M)", 2)
    + ink('<rect x="24" y="72" width="80" height="9" rx="3"/>', "url(#Md)", 3)
    + ink('<path d="M100,72 L116,86 L98,86 Z"/>', "url(#M)", 3)
    + ''.join(ink(f'<circle cx="{x}" cy="84" r="8"/>', "url(#M)", 3) + f'<circle cx="{x}" cy="84" r="2.6" fill="{INK}"/>' for x in (38, 60, 82))
    + spec("M54,47 L100,47", 1.8, 0.75) + spec("M29,30 L29,72", 1.6, 0.6)
    + lamp(110, 54, 4.5)
    + zap("M114,50 L120,46 M114,58 L120,62", 1.6, 4))


# ---------------------------------------------------------------- Crucible (foundry anti-dive warden)
def _b2_puff(x, y, s=1.0, mat="url(#W)"):
    """A steam puff: three ceramic-white lobes."""
    return T(ink('<path d="M40,76 Q30,76 30,66 Q30,56 42,56 Q44,42 58,44 Q66,34 78,42 Q94,42 94,58 Q100,66 94,74 Q90,80 80,78 Z"/>', mat, 3)
             + spec("M38,60 Q44,52 50,50", 1.8, 0.7), x - 64, y - 60, 0, s)


V2["crucible_passive"] = (
    # Heat Sink: a finned heat sink glowing at its core; a dash nearby dumps into it as a shield.
    ink('<rect x="30" y="76" width="68" height="16" rx="4"/>', "url(#P)", 3)
    + ''.join(two_tone(f"M{x},78 L{x},34 Q{x + 6},28 {x + 12},34 L{x + 12},78 Z", "url(#M)", 2.8, x + 6) for x in (33, 49, 65, 81))
    + glow('<rect x="32" y="66" width="64" height="8" rx="3" fill="url(#L)"/>')
    + spec("M34,80 L94,80", 1.6, 0.6)
    + zap("M45,24 Q41,18 45,12 M61,24 Q57,18 61,12 M77,24 Q73,18 77,12", 1.6, 4)
    + sym("chev", 18, 52, 0.6) + zap("M8,66 L26,66", 1.8, 4.5))

V2["crucible_q"] = (
    # Ladle Sweep: a foundry ladle swung low, slinging an arc of molten slag that shoves enemies back.
    ink('<path d="M86,24 L106,14 L110,22 L90,32 Z"/>', "url(#Md)", 2.6)
    + ink('<path d="M60,42 L96,22 L100,30 L64,50 Z"/>', "url(#M)", 3)
    + ink('<path d="M24,42 L70,42 Q70,72 47,74 Q24,72 24,42 Z"/>', "url(#Md)", 3.4)
    + ink('<rect x="20" y="38" width="54" height="9" rx="3"/>', "url(#M)", 3)
    + spec("M28,50 Q28,64 38,68", 2, 0.6)
    + glow('<path d="M22,44 Q14,70 22,92 Q36,108 66,104 Q46,98 36,86 Q28,72 34,46 Z" fill="url(#L)"/>')
    + f'<path d="M22,44 Q14,70 22,92 Q36,108 66,104" fill="none" stroke="{INK}" stroke-width="2"/>'
    + ink('<circle cx="74" cy="96" r="5"/><circle cx="84" cy="84" r="3.6"/>', "url(#L)", 2)
    + zap("M90,60 L104,66 M86,72 L100,80", 1.8, 4.5))

V2["crucible_w"] = (
    # Forge Ward: a shield fresh off the anvil, its seams still glowing, warded over an ally.
    ink('<path d="M24,92 L104,92 L96,82 L84,82 L84,74 L44,74 L44,82 L32,82 Z"/>', "url(#Md)", 3)
    + ink('<path d="M44,92 L40,106 L88,106 L84,92 Z"/>', "url(#Md)", 3)
    + spec("M30,84 L44,84", 1.4, 0.5)
    + T(plate("heater", "url(#P)", 3.6), 0, -16, 0, 0.62)
    + zap("M44,38 Q64,46 84,38 M48,56 Q64,62 80,56", 1.6, 4)
    + zap("M20,38 Q14,52 22,66 M108,38 Q114,52 106,66", 2, 5))

V2["crucible_e"] = (
    # Quench: a quench nozzle fires one heavy slug of coolant; steam peels off it and a dasher it hits locks up.
    ink('<path d="M12,48 L32,44 L32,80 L12,76 Z"/>', "url(#M)", 3)
    + ink('<rect x="30" y="52" width="12" height="20" rx="2"/>', "url(#Md)", 2.6)
    + spec("M15,51 L29,48", 1.6, 0.7)
    + ink('<path d="M40,62 Q62,40 88,40 Q110,40 110,62 Q110,84 88,84 Q62,84 40,62 Z"/>', "url(#Gl)", 3.4)
    + glow('<path d="M56,62 Q72,50 88,50 Q100,50 100,62 Q100,74 88,74 Q72,74 56,62 Z" fill="url(#L)" opacity="0.85"/>')
    + spec("M50,56 Q66,44 88,45", 2.4, 0.8) + rim("M106,70 Q100,82 86,81", 2, 0.6)
    + sym("snow", 88, 62, 0.72)
    + _b2_puff(54, 30, 0.4) + _b2_puff(52, 96, 0.36))

V2["crucible_r"] = (
    # Crucible: a great crucible of molten metal set down in a ringed zone where nobody can dash or blink.
    _b2_ground(64, 92, 50, 15)
    + glow('<ellipse cx="64" cy="92" rx="42" ry="11" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="3 6" opacity="0.9"/>')
    + two_tone("M30,40 L98,40 L90,86 Q64,96 38,86 Z", "url(#W)", 3.4, 64)
    + ink('<ellipse cx="64" cy="40" rx="36" ry="9"/>', "url(#Md)", 3)
    + glow('<ellipse cx="64" cy="41" rx="29" ry="6" fill="url(#L)"/>')
    + ink('<path d="M26,52 L34,52 L34,64 L26,64 Z M94,52 L102,52 L102,64 L94,64 Z"/>', "url(#M)", 2.4)
    + spec("M36,46 L42,82", 2, 0.7)
    + '<ellipse cx="64" cy="58" rx="54" ry="12" fill="none" stroke="#0A0E18" stroke-width="7" stroke-dasharray="58 22" stroke-dashoffset="20"/>'
    + '<ellipse cx="64" cy="58" rx="54" ry="12" fill="none" stroke="url(#Gl)" stroke-width="4" stroke-dasharray="58 22" stroke-dashoffset="20"/>'
    + zap("M56,30 Q52,22 58,14 M72,30 Q68,22 74,16", 1.6, 4))


# ---------------------------------------------------------------- Drogue (drop-pod assassin)
def _b2_pod(x, y, s=1.0, r=0):
    """A drop pod, nose up: painted bullet body, steel nose and fins, porthole, scorched base."""
    out = ink('<path d="M40,74 L26,98 L42,94 Z M88,74 L102,98 L86,94 Z"/>', "url(#Md)", 3)
    out += two_tone("M64,14 Q88,30 88,64 L88,92 L40,92 L40,64 Q40,30 64,14 Z", "url(#P)", 3.4, 64)
    out += ink('<path d="M64,14 Q78,24 82,38 L46,38 Q50,24 64,14 Z"/>', "url(#M)", 3)
    out += ink('<rect x="36" y="90" width="56" height="10" rx="3"/>', "url(#Md)", 3)
    out += ink('<circle cx="64" cy="60" r="9"/>', "url(#M)", 2.6) + ink('<circle cx="64" cy="60" r="5"/>', "#0A0E18", 1.6)
    out += spec("M45,84 L45,58 Q46,40 52,32", 2, 0.75) + rim("M84,48 L84,86", 2, 0.5)
    out += rivets([(48, 74), (80, 74)])
    return T(out, x - 64, y - 64, r, s)


V2["drogue_passive"] = (
    # High Orbit: the pod parked high above the planet's limb, a long dashed reach line under it.
    ink('<path d="M10,118 Q64,74 118,118 Z"/>', "url(#Pd)", 3)
    + spec("M22,106 Q64,80 106,106", 1.8, 0.5)
    + glow('<path d="M16,96 Q64,52 112,96" fill="none" stroke="ACC" stroke-width="2.6" stroke-dasharray="6 6" stroke-linecap="round"/>')
    + _b2_pod(64, 44, 0.62)
    + sym("chev", 98, 30, 0.55) + sym("chev", 30, 30, 0.55).replace('translate(30,30)', 'translate(30,30) rotate(180)'))

V2["drogue_q"] = (
    # Pod Spike: a forearm piton slammed clean through a target, bursting out the back for a second hit.
    _b2_helm(78, 50, 1.2)
    + T(two_tone("M44,53 L114,64 L44,75 Z", "url(#M)", 3.2, 64, True)
        + ink('<rect x="12" y="50" width="38" height="28" rx="6"/>', "url(#P)", 3.2)
        + ink('<rect x="18" y="56" width="26" height="6" rx="2"/>', "url(#M)", 2)
        + spec("M16,54 L46,54", 1.8, 0.7) + rivets([(20, 72), (42, 72)]), -6, 4, -34, 1)
    + sym("star", 66, 66, 0.5) + sym("star", 104, 26, 0.6))

V2["drogue_w"] = (
    # Radar Blackout: an enemy radar scope blanked out, chaff foil strips scattering across it.
    ink('<circle cx="58" cy="62" r="38"/>', "url(#M)", 3.2)
    + ink('<circle cx="58" cy="62" r="29"/>', "#0A0E18", 2.6)
    + glow('<path d="M58,62 L58,36" stroke="ACC" stroke-width="3" opacity="0.35" stroke-linecap="round"/>')
    + lines("M34,62 L82,62 M58,38 L58,86", 1.4, 0.5, "#4A5470")
    + spec("M26,52 A32,32 0 0 1 50,26", 2, 0.75)
    + ''.join(ink(f'<rect x="-7" y="-2.5" width="14" height="5" rx="1" transform="translate({x},{y}) rotate({a_})"/>', "url(#M)", 2)
              for x, y, a_ in ((90, 28, 30), (102, 50, -20), (96, 76, 60), (20, 30, -40), (72, 44, 10), (44, 78, -30), (108, 30, 70), (18, 96, 20)))
    + sym("cross", 58, 62, 0.9))

V2["drogue_e"] = (
    # Ripcord: the drogue chute pops and yanks his harness away, the shackle that slowed him snapping off.
    lines("M42,74 L58,36 M42,74 L80,30 M42,74 L102,40", 2, 0.9, "#B7C1D3")
    + ink('<path d="M52,40 Q56,14 84,12 Q112,14 110,46 Q96,38 82,40 Q66,36 52,40 Z"/>', "url(#P)", 3.2)
    + lines("M70,38 Q72,22 82,14 M92,40 Q98,24 96,14", 2, 0.6)
    + spec("M58,34 Q62,20 78,16", 2, 0.75) + rim("M106,40 Q108,26 100,18", 2, 0.55)
    + ink('<rect x="30" y="66" width="24" height="18" rx="4"/>', "url(#Md)", 3)
    + spec("M34,69 L50,69", 1.4, 0.6)
    + f'<path d="M14,104 Q10,92 20,88" fill="none" stroke="{INK}" stroke-width="8" stroke-linecap="round"/><path d="M14,104 Q10,92 20,88" fill="none" stroke="url(#M)" stroke-width="4" stroke-linecap="round"/>'
    + f'<path d="M30,92 Q38,98 32,108" fill="none" stroke="{INK}" stroke-width="8" stroke-linecap="round"/><path d="M30,92 Q38,98 32,108" fill="none" stroke="url(#M)" stroke-width="4" stroke-linecap="round"/>'
    + zap("M24,84 L26,90 L22,94", 1.6, 4)
    + zap("M14,62 L26,58 M16,48 L30,48", 2, 5))

V2["drogue_r"] = (
    # Drop: the pod comes down out of the sky on fire, onto a warning ring around one enemy.
    _b2_ground(64, 96, 34, 10)
    + glow('<ellipse cx="64" cy="96" rx="26" ry="7" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="6 4"/>')
    + _b2_helm(64, 90, 0.66)
    + zap("M20,12 L40,40 M34,10 L50,34 M12,26 L30,50", 2.2, 6)
    + _b2_pod(56, 48, 0.56, 150))


# ---------------------------------------------------------------- Drydock (repair-rig tank)
def _b2_wrench(x, y, s=1.0, r=0):
    """An open-ended steel spanner, upright (jaw at the top)."""
    out = two_tone("M58,40 L70,40 L72,104 Q72,112 64,112 Q56,112 56,104 Z", "url(#M)", 3, 64)
    out += ink('<path d="M48,22 Q46,46 64,48 Q82,46 80,22 L72,22 L72,34 L56,34 L56,22 Z"/>', "url(#M)", 3.2)
    out += spec("M60,50 L60,104", 1.8, 0.75) + spec("M51,26 Q51,40 60,44", 1.6, 0.7)
    return T(out, x - 64, y - 64, r, s)


V2["drydock_passive"] = (
    # Running Repairs: a spanner at work on a riveted hull patch; a repair glow seeps out to allies nearby.
    two_tone("M26,34 L96,34 L102,88 L30,94 Z", "url(#P)", 3.4, 64)
    + ink('<path d="M40,48 L72,46 L74,72 L42,76 Z"/>', "url(#Md)", 2.6)
    + rivets([(34, 42), (88, 42), (36, 86), (94, 82), (48, 52), (68, 50), (70, 70), (46, 72)])
    + spec("M30,38 L92,38", 1.6, 0.6)
    + _b2_wrench(84, 66, 0.62, 40)
    + sym("plus", 58, 62, 0.75))

V2["drydock_q"] = (
    # Bolt Gun: an industrial rivet gun firing a heavy bolt, the bolt streaking out to slow its target.
    T(ink('<path d="M20,54 L62,54 L62,80 L44,80 L40,100 L24,100 L28,80 L20,80 Z"/>', "url(#P)", 3.2)
      + ink('<rect x="60" y="58" width="20" height="16" rx="2"/>', "url(#M)", 3)
      + ink('<rect x="26" y="44" width="28" height="10" rx="3"/>', "url(#C)", 2.4)
      + spec("M24,58 L58,58", 1.6, 0.7) + lines("M30,86 L40,86 M28,92 L38,92", 1.4, 0.7), -6, 0, -10, 1)
    + '<g transform="translate(98,42) rotate(150) scale(1.3)">' + ink('<path d="M-14,-4 L4,-4 L4,-8 L12,-8 L12,8 L4,8 L4,4 L-14,4 L-18,0 Z"/>', "url(#M)", 2.4) + '</g>'
    + zap("M76,52 L84,48 M80,64 L90,58", 1.6, 4))

V2["drydock_w"] = (
    # Scaffold Wall: a cross-braced scaffold of poles and planks raised as a wall that stops shots.
    ''.join(ink(f'<rect x="{x}" y="22" width="7" height="80" rx="2"/>', "url(#M)", 2.6) for x in (18, 52, 86))
    + f'<path d="M24,30 L54,94 M54,30 L24,94 M58,30 L88,94 M88,30 L58,94" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
    + '<path d="M24,30 L54,94 M54,30 L24,94 M58,30 L88,94 M88,30 L58,94" stroke="url(#Md)" stroke-width="2.6" stroke-linecap="round"/>'
    + ''.join(ink(f'<rect x="12" y="{y}" width="88" height="9" rx="2"/>', "url(#P)", 2.8) + spec(f"M16,{y + 2.5} L96,{y + 2.5}", 1.2, 0.6) for y in (26, 56, 86))
    + zap("M112,40 L104,42 M114,66 L106,66", 1.6, 4)
    + ink('<rect x="98" y="34" width="10" height="5" rx="1" transform="rotate(-20 103 36)"/>', "url(#M)", 2))

V2["drydock_e"] = (
    # Tow Clamp: a hydraulic clamp lunges forward on its ram and bites shut, the rig braced behind it.
    zap("M12,50 L28,50 M10,64 L26,64 M12,78 L28,78", 2, 5)
    + ink('<rect x="30" y="46" width="30" height="36" rx="5"/>', "url(#P)", 3.2)
    + ink('<rect x="58" y="56" width="18" height="16" rx="2"/>', "url(#M)", 3)
    + spec("M34,50 L56,50", 1.6, 0.7)
    + ink('<path d="M74,52 L84,38 L110,36 L114,46 L94,48 L90,58 Z"/>', "url(#M)", 3.2)
    + ink('<path d="M74,76 L84,90 L110,92 L114,82 L94,80 L90,70 Z"/>', "url(#Md)", 3.2)
    + ink('<circle cx="80" cy="64" r="8"/>', "url(#Md)", 2.6) + lamp(80, 64, 3)
    + spec("M86,41 L108,39", 1.4, 0.7)
    + zap("M108,52 L104,64 L108,76", 1.6, 4))

V2["drydock_r"] = (
    # Dry Dock: two gantry cranes stand over a ringed repair berth, the ring healing everyone inside.
    _b2_ground(64, 84, 50, 15)
    + glow('<ellipse cx="64" cy="84" rx="42" ry="11" fill="none" stroke="ACC" stroke-width="3.4" opacity="0.9"/>')
    + ''.join(ink(f'<path d="M{x - 10},88 L{x - 2},28 L{x + 2},28 L{x + 10},88 L{x + 4},88 L{x},50 L{x - 4},88 Z"/>', "url(#M)", 2.8) for x in (28, 96))
    + ink('<rect x="16" y="20" width="96" height="10" rx="3"/>', "url(#P)", 3)
    + spec("M20,23 L108,23", 1.4, 0.6)
    + ink('<rect x="58" y="30" width="12" height="10" rx="2"/>', "url(#Md)", 2.4)
    + lines("M64,40 L64,52", 2.4, 0.9, "#B7C1D3")
    + sym("plus", 64, 66, 0.9))


# ---------------------------------------------------------------- Epoch (master-clock burst mage)
def _b2_dial(x, y, r, hands=((0, 0.7), (120, 0.5)), bezel="url(#M)", ticks=True, skip=()):
    """A clock face: steel bezel, dark face, steel hour ticks, painted hands (angle deg from 12, length share)."""
    import math
    out = ink(f'<circle cx="{x}" cy="{y}" r="{r}"/>', bezel, 3.2)
    out += ink(f'<circle cx="{x}" cy="{y}" r="{r * 0.8}"/>', "#0E1322", 2.4)
    if ticks:
        d = ""
        for i in range(12):
            if i in skip:
                continue
            a = math.radians(i * 30)
            s_, c_ = math.sin(a), -math.cos(a)
            r0, r1 = r * (0.6 if i % 3 == 0 else 0.66), r * 0.74
            d += f"M{x + s_ * r0:.1f},{y + c_ * r0:.1f} L{x + s_ * r1:.1f},{y + c_ * r1:.1f} "
        out += f'<path d="{d}" stroke="{STEEL}" stroke-width="{max(2, r * 0.07):.1f}" stroke-linecap="round"/>'
    for ang, ln in hands:
        w = r * 0.12 + 1.5
        out += ink(f'<path d="M{x - w},{y + w * 1.5} L{x - w * 0.7},{y - r * ln + w * 2} L{x},{y - r * ln} L{x + w * 0.7},{y - r * ln + w * 2} L{x + w},{y + w * 1.5} Z" transform="rotate({ang} {x} {y})"/>', "url(#P)", 2.4)
    out += ink(f'<circle cx="{x}" cy="{y}" r="{max(3, r * 0.1):.1f}"/>', "url(#M)", 2)
    out += spec(f"M{x - r * 0.85},{y - r * 0.2} A{r * 0.87},{r * 0.87} 0 0 1 {x - r * 0.2},{y - r * 0.85}", 2, 0.75)
    return out


V2["epoch_passive"] = (
    # Strike the Hour: a stopwatch clamped on a target, its countdown arc burning down to the strike.
    ink('<rect x="56" y="12" width="16" height="10" rx="3"/>', "url(#M)", 2.6)
    + ink('<rect x="60" y="20" width="8" height="8" rx="1"/>', "url(#Md)", 2.2)
    + ink('<rect x="86" y="22" width="12" height="8" rx="2" transform="rotate(40 92 26)"/>', "url(#M)", 2.4)
    + _b2_dial(64, 64, 38, ((0, 0.62),))
    + glow('<path d="M64,34 A30,30 0 0 1 94,64 A30,30 0 0 1 64,94" fill="none" stroke="ACC" stroke-width="5" opacity="0.6" stroke-linecap="round"/>'
           '<path d="M64,34 A30,30 0 0 1 94,64 A30,30 0 0 1 64,94" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/>')
    + lamp(64, 94, 3.4))

V2["epoch_q"] = (
    # Second Hand: a long ornate clock hand thrown like a dart, spin arcs trailing behind it.
    zap("M22,86 Q16,60 34,42 M36,98 Q28,78 36,62", 2, 5)
    + T(ink('<path d="M64,8 L76,32 L69,32 L69,56 Q82,64 69,76 L69,100 L59,100 L59,76 Q46,64 59,56 L59,32 L52,32 Z"/>', "url(#P)", 3.4)
        + ink('<circle cx="64" cy="66" r="5"/>', "url(#M)", 2)
        + ink('<path d="M58,100 L70,100 L72,112 L56,112 Z"/>', "url(#M)", 2.6)
        + spec("M63,32 L63,56", 1.6, 0.75), 4, -6, 45, 0.95)
    + lamp(96, 30, 3.4))

V2["epoch_w"] = (
    # Wind Up: a brass winding key cranked into a dial on the ground; every clock in it gains time and a chime.
    _b2_ground(64, 90, 48, 15)
    + glow('<ellipse cx="64" cy="90" rx="40" ry="11" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="3 7" stroke-linecap="round"/>')
    + ink('<rect x="58" y="50" width="12" height="40" rx="3"/>', "url(#C)", 3)
    + ink('<path d="M64,52 Q40,52 34,38 Q30,22 44,20 Q56,20 60,32 L68,32 Q72,20 84,20 Q98,22 94,38 Q88,52 64,52 Z"/>', "url(#C)", 3.4)
    + ink('<circle cx="45" cy="34" r="6"/><circle cx="83" cy="34" r="6"/>', "#0E1322", 2.2)
    + spec("M38,34 Q38,24 46,23", 1.8, 0.8) + spec("M61,56 L61,86", 1.6, 0.7)
    + zap("M24,60 Q20,44 30,32 M104,60 Q108,44 98,32", 2, 5)
)

V2["epoch_e"] = (
    # Leap Second: a dial with one second cut out of it; she blinks across the gap.
    _b2_dial(56, 66, 36, ((0, 0.6), (60, 0.66)), skip=(1, 2))
    + ink('<path d="M56,66 L74,34.8 A36,36 0 0 1 87.2,48 Z"/>', "#0A0E18", 0)
    + f'<path d="M56,66 L74,34.8 M56,66 L87.2,48" stroke="{INK}" stroke-width="3"/>'
    + glow('<path d="M70,22 Q94,6 108,34" fill="none" stroke="ACC" stroke-width="5" opacity="0.55" stroke-linecap="round" stroke-dasharray="4 6"/>'
           '<path d="M70,22 Q94,6 108,34" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-dasharray="4 6"/>')
    + T(sym("chev", 64, 64, 0.6), 44, -24, 70, 1))

V2["epoch_r"] = (
    # Midnight: a great bell with the master clock on its face, both hands at twelve, struck so every clock strikes.
    zap("M14,40 Q8,60 16,80 M114,40 Q120,60 112,80 M22,48 Q18,60 24,72 M106,48 Q110,60 104,72", 2, 5)
    + T(bell(), 0, 0, 0, 0.92)
    + _b2_dial(64, 64, 20, ((0, 0.75), (0, 0.5)), bezel="url(#C)"))


# ---------------------------------------------------------------- The Drone Druid (minion-brood enchanter)
# Brood spells take their brood's accent (green Bramble melee, amber Hornet caster, copper Carapace cannon)
# from EXTRA_INFO, so ACC / url(#P) are already in the brood's hue on r1/w1/e1, r2/w2/e2 and r3/w3/e3.
_B2_LEAF = "M0,0 Q12,-10 6,-28 Q-8,-16 0,0 Z"


def _b2_leaf(x, y, r=0, s=1.0, mat="url(#P)"):
    return (f'<g transform="translate({x},{y}) rotate({r}) scale({s})">' + ink(f'<path d="{_B2_LEAF}"/>', mat, 2.6 / s)
            + f'<path d="M0,-2 Q4,-12 5,-24" fill="none" stroke="{INK}" stroke-width="{1.4 / s:.2f}" opacity="0.6"/></g>')


def _b2_bramble(x, y, s=1.0):
    """Bramble melee minion facing right: round painted drone body, leaf crest, thorns, visor eye, stubby legs."""
    out = ink('<path d="M44,84 L40,100 L50,100 L54,86 Z M74,86 L78,100 L88,100 L84,84 Z"/>', "url(#Md)", 2.8)
    out += ink('<path d="M34,58 L22,52 L32,66 Z M60,34 L58,22 L68,32 Z M90,72 L104,78 L92,82 Z"/>', "url(#Pd)", 2.4)
    out += two_tone("M64,34 Q94,34 94,62 Q94,90 64,90 Q34,90 34,62 Q34,34 64,34 Z", "url(#P)", 3.4, 68)
    out += ink('<path d="M60,52 L92,50 Q96,58 92,66 L60,66 Z"/>', "url(#Md)", 2.6)
    out += glow('<rect x="76" y="55" width="12" height="6" rx="3" fill="url(#E)"/>')
    out += spec("M40,58 Q42,42 58,38", 2.2, 0.75)
    out += _b2_leaf(56, 36, -30, 0.8) + _b2_leaf(70, 36, 25, 0.7)
    return T(out, x - 64, y - 64, 0, s)


def _b2_hornet(x, y, s=1.0, r=0):
    """Hornet caster minion flying right: glass wings, painted thorax, banded abdomen, steel stinger."""
    out = ink('<ellipse cx="54" cy="40" rx="20" ry="10" transform="rotate(-25 54 40)"/><ellipse cx="72" cy="38" rx="16" ry="8" transform="rotate(20 72 38)"/>', "url(#Gl)", 2.6)
    out += ink('<path d="M30,62 L14,72 L32,70 Z"/>', "url(#M)", 2.4)
    c = uid("b2")
    ab = "M30,64 Q40,48 60,52 Q66,64 60,76 Q40,80 30,64 Z"
    out += ink(f'<path d="{ab}"/>', "url(#P)", 3) + f'<clipPath id="{c}"><path d="{ab}"/></clipPath>'
    out += f'<g clip-path="url(#{c})" fill="#141826"><rect x="38" y="40" width="6" height="40"/><rect x="50" y="40" width="6" height="40"/></g>'
    out += f'<path d="{ab}" fill="none" stroke="{INK}" stroke-width="3"/>'
    out += ink('<ellipse cx="72" cy="62" rx="13" ry="11"/>', "url(#P)", 3)
    out += ink('<circle cx="92" cy="60" r="10"/>', "url(#Md)", 3)
    out += glow('<circle cx="95" cy="58" r="3.6" fill="url(#E)"/>')
    out += ink('<path d="M64,72 L60,84 M74,72 L76,84 M84,68 L90,80" fill="none"/>', "none", 3)
    out += spec("M64,56 Q68,52 74,52", 1.6, 0.7) + spec("M36,58 Q40,54 46,53", 1.4, 0.6)
    return T(out, x - 64, y - 64, r, s)


def _b2_carapace(x, y, s=1.0):
    """Carapace cannon minion facing right: beetle-shell dome over a dark chassis, steel barrel forward."""
    out = ink('<rect x="26" y="72" width="76" height="14" rx="5"/>', "url(#Md)", 3)
    out += ''.join(ink(f'<circle cx="{cx}" cy="88" r="7"/>', "url(#M)", 2.6) for cx in (38, 64, 90))
    out += two_tone("M24,76 Q24,36 60,34 Q92,36 92,76 Z", "url(#P)", 3.4, 58)
    out += lines("M58,36 L58,76", 2.6, 0.7)
    out += spec("M30,70 Q30,44 54,39", 2.2, 0.75) + rim("M88,60 L89,72", 2, 0.5)
    out += ink('<rect x="80" y="52" width="30" height="14" rx="3"/>', "url(#M)", 3)
    out += ink('<rect x="106" y="49" width="9" height="20" rx="2"/>', "url(#Md)", 2.6)
    out += spec("M84,55.5 L106,55.5", 1.6, 0.75)
    return T(out, x - 64, y - 64, 0, s)


V2["drone_druid_passive"] = (
    # Hive Tending: a honeycomb hive with a leaf sprouting from it; minion kills nearby drip honey (gold and mana).
    ''.join(_b2_hex(x, y, 15, "url(#C)", 3) for x, y in ((40, 64), (64, 50), (88, 64), (64, 78), (40, 92), (88, 92)) if not (x > 80 and y > 80))
    + glow('<polygon points="72,78 68,84.9 60,84.9 56,78 60,71.1 68,71.1" fill="url(#L)"/>')
    + glow('<polygon points="48,64 44,70.9 36,70.9 32,64 36,57.1 44,57.1" fill="url(#L)"/>')
    + _b2_leaf(64, 36, 20, 1.1) + _b2_leaf(62, 38, -40, 0.85)
    + ink('<circle cx="98" cy="34" r="10"/>', "url(#C)", 2.6) + sym("plus", 98, 34, 0.45)
    + glow('<path d="M40,98 Q38,106 40,110" fill="none" stroke="ACC" stroke-width="4" stroke-linecap="round"/>'))


def _b2_badge_col(x, y, r, col, inner):
    return (f'<circle cx="{x}" cy="{y}" r="{r}" fill="{col}" stroke="{INK}" stroke-width="3"/>'
            + f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#Md)" opacity="0.45"/>'
            + spec(f"M{x - r * 0.7},{y - r * 0.3} A{r * 0.75},{r * 0.75} 0 0 1 {x - r * 0.2},{y - r * 0.75}", 1.6, 0.7) + inner)


V2["drone_druid_q"] = (
    # Brood Shift: a three-part cycle wheel turning Bramble (leaf), Hornet (stinger) and Carapace (shell).
    ''.join(f'<g transform="rotate({a_} 64 64)">'
            + f'<path d="M78,32 A34,34 0 0 1 96,78" fill="none" stroke="{INK}" stroke-width="11" stroke-linecap="round"/>'
            + '<path d="M78,32 A34,34 0 0 1 96,78" fill="none" stroke="url(#M)" stroke-width="6" stroke-linecap="round"/>'
            + ink('<path d="M88,80 L104,76 L96,90 Z"/>', "url(#M)", 2.4) + '</g>' for a_ in (0, 120, 240))
    + _b2_badge_col(64, 26, 13, DD_GREEN, f'<path d="M64,34 Q74,26 68,16 Q58,22 64,34 Z" fill="#E9FFE0" stroke="{INK}" stroke-width="1.6"/>')
    + _b2_badge_col(97, 83, 13, DD_AMBER, f'<path d="M90,78 L106,83 L90,88 Z" fill="#FFF3D0" stroke="{INK}" stroke-width="1.6"/>')
    + _b2_badge_col(31, 83, 13, DD_COPPER, f'<path d="M23,88 Q23,74 31,74 Q39,74 39,88 Z" fill="#FFE3D0" stroke="{INK}" stroke-width="1.6"/>')
    + lamp(64, 64, 6))

V2["drone_druid_r1"] = (
    # Sprout: a seed pod splits open in the ground and a Bramble melee minion grows up out of it.
    _b2_ground(60, 96, 44, 12)
    + ink('<path d="M28,96 Q24,74 40,70 L46,90 Z M92,96 Q96,74 80,70 L74,90 Z"/>', "url(#Pd)", 3)
    + _b2_bramble(60, 62, 0.78)
    + _b2_leaf(24, 70, -50, 0.8) + _b2_leaf(98, 68, 50, 0.7)
    + zap("M30,40 L36,46 M94,36 L88,44", 1.6, 4))

V2["drone_druid_r2"] = (
    # Hornet Nest: a banded paper nest hangs from its branch, a Hornet caster minion flying out of it.
    ink('<path d="M14,20 L70,14 L70,22 L14,28 Z"/>', "url(#Md)", 2.6)
    + two_tone("M46,22 Q76,26 78,60 Q78,94 48,100 Q18,94 18,60 Q20,26 46,22 Z", "url(#W)", 3.4, 50)
    + lines("M22,44 Q48,52 74,44 M18,62 Q48,72 78,62 M22,80 Q48,90 74,80", 2.6, 0.55)
    + ink('<ellipse cx="48" cy="90" rx="9" ry="5"/>', "#0A0E18", 2.2)
    + spec("M26,52 Q28,34 42,28", 2, 0.75)
    + _b2_hornet(92, 50, 0.56, -10)
    + zap("M58,92 L66,80 M64,98 L76,88", 1.4, 3.6))

V2["drone_druid_r3"] = (
    # Carapace Hatch: a great armored egg cracks open and a Carapace cannon's barrel pokes out.
    ink('<path d="M32,84 Q30,104 60,106 Q90,104 92,84 L80,88 L72,80 L62,90 L52,80 L44,90 Z"/>', "url(#W)", 3.2)
    + glow('<ellipse cx="62" cy="78" rx="22" ry="8" fill="ACC" opacity="0.5"/>')
    + '<g transform="translate(2,-4) rotate(-12 62 60) translate(62,60) scale(0.9) translate(-62,-60)">'
    + ink('<path d="M30,66 Q30,24 62,20 Q94,24 94,66 L84,60 L76,70 L64,58 L54,70 L44,60 L36,70 Z"/>', "url(#P)", 3.4)
    + lines("M62,22 L62,56", 2.4, 0.6)
    + spec("M36,58 Q36,34 56,26", 2.2, 0.75) + rim("M90,46 Q92,54 92,62", 2, 0.5) + '</g>'
    + ink('<rect x="62" y="64" width="38" height="12" rx="3" transform="rotate(-24 62 70)"/>', "url(#M)", 3)
    + ink('<rect x="96" y="50" width="8" height="16" rx="2" transform="rotate(-24 100 58)"/>', "url(#Md)", 2.4)
    + zap("M24,82 L16,78 M100,82 L108,78 M62,104 L62,112", 1.6, 4))

V2["drone_druid_w1"] = (
    # Thornhide: a Bramble minion wrapped in a thorned bark plate: tougher and hitting harder.
    _b2_bramble(56, 66, 0.92)
    + f'<path d="M22,46 Q16,72 30,92 Q52,108 84,96" fill="none" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
    + '<path d="M22,46 Q16,72 30,92 Q52,108 84,96" fill="none" stroke="url(#Pd)" stroke-width="5" stroke-linecap="round"/>'
    + ink('<path d="M17,58 L6,54 L16,66 Z M20,80 L10,86 L24,86 Z M38,98 L34,110 L44,100 Z M62,102 L64,114 L70,100 Z"/>', "url(#M)", 2.2)
    + sym("plus", 98, 30, 0.6))

V2["drone_druid_w2"] = (
    # Stinger Frenzy: a Hornet minion firing stingers in a rapid stream: attack speed up.
    _b2_hornet(48, 58, 0.82)
    + ''.join(ink(f'<path d="M{x},{y - 3} L{x + 14},{y} L{x},{y + 3} Z"/>', "url(#M)", 2) for x, y in ((90, 52), (98, 64), (90, 76)))
    + zap("M76,52 L88,52 M84,64 L96,64 M76,76 L88,76", 1.6, 4)
    + sym("chev", 40, 100, 0.55) + sym("chev", 56, 100, 0.55))

V2["drone_druid_w3"] = (
    # Commandeer: a Carapace cannon under the druid's yoke ring, led on a glowing lead to follow him.
    glow('<ellipse cx="60" cy="40" rx="26" ry="8" fill="none" stroke="ACC" stroke-width="5" opacity="0.55"/>')
    + '<ellipse cx="60" cy="40" rx="26" ry="8" fill="none" stroke="#0A0E18" stroke-width="7" stroke-dasharray="20 8"/>'
    + '<ellipse cx="60" cy="40" rx="26" ry="8" fill="none" stroke="url(#C)" stroke-width="3.6" stroke-dasharray="20 8"/>'
    + _b2_carapace(60, 74, 0.74)
    + zap("M32,44 Q16,58 22,84 Q24,100 18,108", 1.8, 4.5)
    + ink('<rect x="12" y="104" width="12" height="10" rx="3"/>', "url(#M)", 2.4))

V2["drone_druid_e1"] = (
    # Overrun: two Bramble minions charging a marked enemy Voyager, faster than before.
    _b2_helm(100, 42, 0.9)
    + glow('<circle cx="100" cy="42" r="17" fill="none" stroke="ACC" stroke-width="2.6" stroke-dasharray="5 4"/>')
    + _b2_bramble(66, 66, 0.52) + _b2_bramble(40, 88, 0.52)
    + zap("M14,60 L30,60 M12,80 L22,80 M30,48 L44,48", 1.8, 4.5))

V2["drone_druid_e2"] = (
    # Crossfire: stingers from two sides converge on a marked Voyager and splash around it.
    _b2_ground(64, 80, 30, 9)
    + glow('<ellipse cx="64" cy="80" rx="24" ry="7" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="5 4"/>')
    + _b2_helm(64, 70, 0.9)
    + ''.join(f'<g transform="translate({x},{y}) rotate({a_})">' + ink('<path d="M-16,-4 L10,0 L-16,4 Z"/>', "url(#M)", 2.2) + '</g>' for x, y, a_ in ((40, 46, 40), (88, 46, 140), (64, 30, 90)))
    + zap("M18,22 L32,36 M110,22 L96,36 M64,12 L64,18", 1.8, 4.5))

V2["drone_druid_e3"] = (
    # Bombard: a shielded Carapace cannon focusing fire on one enemy Voyager.
    glow('<path d="M22,96 Q12,62 36,40" fill="none" stroke="ACC" stroke-width="6" opacity="0.5" stroke-linecap="round"/>'
         '<path d="M22,96 Q12,62 36,40" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round"/>')
    + _b2_carapace(52, 74, 0.7)
    + ink('<circle cx="90" cy="38" r="6"/>', "url(#Md)", 2.4)
    + zap("M78,52 L86,44", 1.6, 4)
    + _b2_helm(104, 26, 0.6) + sym("star", 104, 50, 0.45))
