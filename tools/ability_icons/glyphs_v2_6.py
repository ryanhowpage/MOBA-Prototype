# Hand-drawn v2 (Lit Hull) ability glyphs, batch 6: Solstice, Spall, the utility spells, Stowaway,
# Strafe, Summit, Tachyon, Torque, Umbra, Vela, Vesper, Vigil, Wane, Zerus.
# Exec'd by gen_v2.py after glyphs_v2.py; every helper there and in the item motif kit is in scope.
# Helpers here are prefixed _b6_ so batches never clash.
import math as _b6_m


def _b6_pts(cx, cy, r1, r2, n, rot=-90):
    """Star polygon points (alternating outer r1 / inner r2)."""
    p = []
    for i in range(n * 2):
        a = _b6_m.radians(rot + i * 180 / n)
        r = r1 if i % 2 == 0 else r2
        p.append(f"{cx + r * _b6_m.cos(a):.1f},{cy + r * _b6_m.sin(a):.1f}")
    return "M" + " L".join(p) + " Z"


def _b6_zap(d, w=1.8, halo=4.5):
    """_b6_zap() with a canvas-sized glow filter, so short or axis-aligned lines keep their halo."""
    f = uid("b6g")
    return (f'<filter id="{f}" filterUnits="userSpaceOnUse" x="-8" y="-8" width="144" height="144"><feGaussianBlur stdDeviation="2.2" result="b"/>'
            f'<feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>'
            f'<g filter="url(#{f})"><path d="{d}" fill="none" stroke="ACC" stroke-width="{halo}" opacity="0.5" stroke-linejoin="round" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/></g>')


def _b6_disc(cx, cy, rx, ry, mat="url(#Md)", w=3, lit=True):
    """A ground disc seen at an angle, inked rim, lit back edge."""
    out = ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/>', mat, w)
    if lit:
        out += spec(f"M{cx - rx * 0.8},{cy - ry * 0.45} Q{cx - rx * 0.3},{cy - ry * 0.95} {cx + rx * 0.2},{cy - ry * 0.95}", 1.4, 0.5)
        out += rim(f"M{cx + rx * 0.35},{cy + ry * 0.9} Q{cx + rx * 0.8},{cy + ry * 0.6} {cx + rx * 0.95},{cy + ry * 0.15}", 1.6, 0.55)
    return out


def _b6_streak(d, w=5):
    """A painted (not glowing) speed streak: ink under an accent stroke."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 3}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="ACC" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="0.85"/>'
            f'<path d="{d}" fill="none" stroke="#FFFFFF" stroke-width="{max(1, w * 0.3):.1f}" stroke-linecap="round" opacity="0.45"/>')


def _b6_sun(cx, cy, r, n=10, core=True):
    """A copper sun: spiky ray ring with a domed disc."""
    out = ink(f'<path d="{_b6_pts(cx, cy, r, r * 0.68, n)}"/>', "url(#C)", 2.8)
    out += ink(f'<circle cx="{cx}" cy="{cy}" r="{r * 0.58:.1f}"/>', "url(#P)", 2.8)
    out += spec(f"M{cx - r * 0.42:.1f},{cy - r * 0.05:.1f} A{r * 0.45:.1f},{r * 0.45:.1f} 0 0 1 {cx - r * 0.05:.1f},{cy - r * 0.42:.1f}", 1.8, 0.75)
    if core:
        out += lamp(cx, cy, r * 0.22)
    return out


def _b6_moon(cx, cy, r, mat="url(#W)", w=3):
    """A crescent moon, horns to the right."""
    d = f"M{cx + r * 0.3:.1f},{cy - r * 0.95:.1f} A{r},{r} 0 1 0 {cx + r * 0.3:.1f},{cy + r * 0.95:.1f} A{r * 1.0:.1f},{r * 1.0:.1f} 0 0 1 {cx + r * 0.3:.1f},{cy - r * 0.95:.1f} Z"
    return (ink(f'<path d="{d}"/>', mat, w)
            + spec(f"M{cx - r * 0.72:.1f},{cy + r * 0.2:.1f} A{r * 0.75:.1f},{r * 0.75:.1f} 0 0 1 {cx - r * 0.1:.1f},{cy - r * 0.72:.1f}", 1.8, 0.75)
            + rim(f"M{cx - r * 0.55:.1f},{cy + r * 0.72:.1f} Q{cx - r * 0.1:.1f},{cy + r * 0.98:.1f} {cx + r * 0.3:.1f},{cy + r * 0.88:.1f}", 1.6, 0.5))


def _b6_shard(x, y, s=1.0, rot=0, mat="url(#Gl)"):
    """A small inked crystal chip."""
    return ink(f'<path d="M0,-10 L6,-2 L3,9 L-4,8 L-6,-3 Z" transform="translate({x},{y}) rotate({rot}) scale({s})"/>', mat, 2.2)


# ================================================================ Solstice (Day/Night stance mage)
V2["solstice_passive"] = (
    # Season: a medallion split down the middle, copper sun on the Day side, ceramic moon on the Night side.
    two_tone("M64,18 A44,44 0 1 1 63.9,18 Z", "url(#M)", 3.4)
    + ink('<path d="M64,28 A34,34 0 0 0 64,96 Z"/>', "url(#C)", 2.6)
    + ink('<path d="M64,28 A34,34 0 0 1 64,96 Z"/>', "#151A2C", 2.6)
    + ink(f'<path d="{_b6_pts(48, 62, 13, 8, 8)}"/>', "url(#P)", 2.2) + ink('<circle cx="48" cy="62" r="7"/>', "url(#C)", 2)
    + _b6_moon(80, 62, 15)
    + ink('<rect x="61" y="16" width="6" height="96" rx="2"/>', "url(#Md)", 2.4)
    + spec("M27,56 A38,38 0 0 1 52,24", 2, 0.7)
    + lamp(64, 20, 3.6) + lamp(64, 108, 3.6))

V2["solstice_q"] = (
    # Sunbolt: a spiked copper sun hurled down-left to up-right, painted wake and a hot core.
    _b6_streak("M18,102 L46,74", 6) + _b6_streak("M30,108 L50,88", 4) + _b6_streak("M14,86 L36,66", 4)
    + _b6_sun(72, 48, 26, 12)
    + _b6_zap("M42,74 L52,66", 1.8, 4))

V2["solstice_w"] = (
    # Noon: a sundial plate on the ground, gnomon casting no shadow, sun straight overhead.
    _b6_disc(60, 90, 44, 14, "url(#M)")
    + ink('<ellipse cx="60" cy="89" rx="32" ry="9"/>', "url(#Pd)", 2.4)
    + lines("M28,89 L92,89 M60,80 L60,98 M38,82 L82,96 M38,96 L82,82", 1.6, 0.6)
    + two_tone("M50,90 L60,52 L64,52 L70,90 Z", "url(#P)", 3, 62)
    + spec("M53,86 L60,56", 1.4, 0.7)
    + _b6_sun(62, 32, 15, 10)
    + _b6_zap("M62,48 L61,86", 1.6, 4))

V2["solstice_e"] = (
    # Twilight: she blinks along a dotted arc, landing as a crescent with a burst ring under her.
    _b6_disc(30, 96, 16, 6, "url(#Md)", 2.6)
    + _b6_zap("M30,90 Q44,40 76,34", 2, 5).replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="2 7"')
    + _b6_disc(82, 74, 24, 8, "url(#Pd)", 2.8)
    + glow('<ellipse cx="82" cy="74" rx="18" ry="5" fill="none" stroke="ACC" stroke-width="3" opacity="0.7"/>')
    + _b6_moon(80, 44, 20)
    + _b6_shard(108, 66, 0.8, 40, "url(#C)") + _b6_shard(58, 62, 0.8, -40, "url(#C)") + _b6_shard(104, 36, 0.7, 70, "url(#C)")
    + lamp(30, 94, 3))

V2["solstice_r"] = (
    # Solstice: Day and Night at once, the copper sun rising behind a ceramic crescent, ringed by a steel orbit.
    '<path d="M17,81 A50,16 -20 0 1 111,47" fill="none" stroke="#05070D" stroke-width="10"/>'
    '<path d="M17,81 A50,16 -20 0 1 111,47" fill="none" stroke="url(#Md)" stroke-width="5"/>'
    + _b6_sun(50, 52, 30, 12, False) + lamp(50, 52, 4)
    + _b6_moon(80, 66, 24, "url(#W)", 3.2)
    + '<path d="M111,47 A50,16 -20 0 1 17,81" fill="none" stroke="#05070D" stroke-width="10" stroke-linecap="round"/>'
    '<path d="M111,47 A50,16 -20 0 1 17,81" fill="none" stroke="url(#M)" stroke-width="5" stroke-linecap="round"/>'
    + spec("M100,58 Q70,76 30,84", 1.2, 0.6)
    + lamp(111, 47, 3.6) + lamp(17, 81, 3.6))


# ================================================================ Spall (tank-breaking marksman, shrapnel and grit)
def _b6_arrow(x1, y, x2, h=14, mat="url(#P)"):
    """A chunky painted arrow along y, head at x2 (either direction)."""
    k = 1 if x2 > x1 else -1
    hx = x2 - k * h * 1.2
    d = f"M{x1},{y - h * 0.35} L{hx},{y - h * 0.35} L{hx},{y - h * 0.8} L{x2},{y} L{hx},{y + h * 0.8} L{hx},{y + h * 0.35} L{x1},{y + h * 0.35} Z"
    return ink(f'<path d="{d}"/>', mat, 2.8) + spec(f"M{x1 + k * 3},{y - h * 0.35 + 2} L{hx},{y - h * 0.35 + 2}", 1.3, 0.6)


V2["spall_passive"] = (
    # Fracture: a heavy hex armor plate split by a hot crack, chips spalling off it.
    two_tone("M64,20 L100,40 L100,84 L64,104 L28,84 L28,40 Z", "url(#M)", 3.4)
    + ink('<path d="M64,32 L90,46 L90,78 L64,92 L38,78 L38,46 Z"/>', "url(#Pd)", 2.4)
    + spec("M31,42 L62,24", 2, 0.75) + rivets([(64, 26), (94, 44), (94, 80), (34, 44), (34, 80)], 1.8)
    + ink('<path d="M66,30 L58,52 L72,62 L60,96 L66,96 L78,62 L64,52 L72,30 Z"/>', "#0A0E18", 2)
    + _b6_zap("M68,32 L61,52 L74,62 L63,94", 1.8, 5)
    + _b6_zap("M74,62 L92,70", 1.4, 3.5)
    + _b6_shard(104, 30, 1, 30, "url(#M)") + _b6_shard(112, 54, 0.8, 70, "url(#M)") + _b6_shard(98, 16, 0.7, -10, "url(#M)"))

V2["spall_q"] = (
    # Crystal Shot: a hex-cut crystal slug in a copper casing, streaking right, grit spraying ahead.
    _b6_streak("M14,52 L34,52", 4) + _b6_streak("M18,66 L40,66", 5) + _b6_streak("M14,80 L32,80", 4)
    + ink('<path d="M40,52 L58,52 L58,80 L40,80 Q36,66 40,52 Z"/>', "url(#C)", 3)
    + lines("M46,52 L46,80 M52,52 L52,80", 1.6, 0.6)
    + two_tone("M58,50 L88,50 L106,66 L88,82 L58,82 Z", "url(#Gl)", 3.2, 66, True)
    + lines("M58,66 L106,66 M88,50 L88,82", 1.4, 0.5, "#FFFFFF")
    + spec("M60,53 L87,53 L100,64", 1.6, 0.8)
    + glow('<path d="M64,60 L86,60 L94,66 L86,72 L64,72 Z" fill="url(#E)" opacity="0.6"/>')
    + _b6_shard(100, 36, 0.8, 30) + _b6_shard(112, 46, 0.6, 80) + _b6_shard(90, 26, 0.6, -20))

def _b6_rifle():
    """Spall's long rifle facing right across the whole tile: stock, receiver, scope, long barrel, mag, raked grip."""
    out = ink('<path d="M14,48 L36,46 L42,54 L40,62 L18,70 L14,66 Z"/>', "url(#P)", 3)
    out += ink('<rect x="74" y="49" width="38" height="7" rx="2"/>', "url(#Md)", 2.8)
    out += ink('<rect x="104" y="47" width="8" height="11" rx="2"/>', "url(#M)", 2.4)
    out += ink('<path d="M52,58 L62,58 L64,76 L54,78 Z"/>', "url(#C)", 2.8)
    out += ink('<path d="M40,58 L48,58 L44,74 L35,72 Z"/>', "url(#Pd)", 2.8)
    out += two_tone("M34,44 L76,44 L80,50 L80,60 L34,60 Z", "url(#M)", 3.2, 52, True)
    out += ink('<path d="M66,46 L84,46 L84,58 L66,58 Z"/>', "url(#P)", 2.6)
    out += ink('<rect x="40" y="30" width="30" height="9" rx="4"/>', "url(#Md)", 2.8) + ink('<rect x="44" y="38" width="5" height="6"/><rect x="61" y="38" width="5" height="6"/>', "url(#M)", 2)
    out += glow('<circle cx="70" cy="34.5" r="3" fill="url(#E)"/>')
    out += spec("M36,47 L75,47", 1.6, 0.8) + spec("M16,52 L34,49", 1.4, 0.6) + spec("M76,51.5 L102,51.5", 1.2, 0.6)
    out += lines("M68,58 L68,46 M74,58 L74,46", 1.4, 0.5)
    return out


V2["spall_w"] = (
    # Kickback: his long rifle fires right and the recoil throws him back left (a heavy arrow under it).
    G(_b6_rifle()
      + glow(f'<path d="{_b6_pts(116, 52, 12, 5, 6)}" fill="ACC" opacity="0.6"/><path d="{_b6_pts(116, 52, 7, 3, 6)}" fill="#FFFFFF"/>'),
      "translate(-2,0) rotate(-10 64 56)")
    + _b6_arrow(84, 92, 18, 20)
    + _b6_streak("M64,108 L84,108", 3.6) + _b6_streak("M70,76 L86,76", 3.6))

V2["spall_e"] = (
    # Hot Seam: a broken chunk of ore glowing along a molten seam, the heat speeding him up.
    two_tone("M24,72 L36,38 L62,26 L92,36 L104,62 L88,90 L52,96 L28,88 Z", "url(#Md)", 3.4, 66)
    + ink('<path d="M36,38 L62,26 L66,46 L44,56 Z"/>', "url(#P)", 2.4)
    + ink('<path d="M66,46 L92,36 L104,62 L78,64 Z"/>', "url(#Pd)", 2.4)
    + spec("M27,72 L37,42 L60,30", 1.8, 0.65)
    + ink('<path d="M30,66 L46,58 L58,70 L76,60 L96,70 L94,76 L76,68 L58,78 L46,66 L32,74 Z"/>', "#0A0E18", 2)
    + _b6_zap("M32,70 L46,62 L58,74 L76,64 L95,73", 2.2, 6)
    + sym("chev", 64, 16, 0.6))

V2["spall_r"] = (
    # Mother Lode: a cluster of crystal ore erupts from a cracked ground disc, grit thrown over the group.
    _b6_disc(58, 90, 42, 12, "url(#Md)")
    + _b6_zap("M24,90 L34,86 M78,94 L90,90", 1.4, 3.5)
    + two_tone("M30,90 L28,58 L40,48 L46,88 Z", "url(#Gl)", 3, 37)
    + two_tone("M80,90 L84,54 L96,64 L94,88 Z", "url(#Gl)", 3, 89)
    + two_tone("M44,92 L48,40 L60,22 L72,40 L78,92 Z", "url(#Gl)", 3.2, 60)
    + glow('<path d="M56,80 L58,46 L60,36 L63,46 L66,80 Z" fill="url(#E)" opacity="0.7"/>')
    + spec("M49,86 L52,42 L59,28", 1.8, 0.8) + spec("M31,86 L30,60", 1.4, 0.7)
    + _b6_shard(22, 34, 0.9, -30, "url(#M)") + _b6_shard(98, 32, 0.9, 40, "url(#M)") + _b6_shard(76, 20, 0.7, 10, "url(#M)"))


# ================================================================ Utility spells (spell double-rim frame, no badge)
V2["spell_barrier_pulse"] = (
    # Barrier Pulse: a hex-plated shield dome thrown up over the team, a pulse ring on the ground.
    _b6_disc(64, 96, 50, 13, "url(#Md)")
    + glow('<ellipse cx="64" cy="96" rx="42" ry="9" fill="none" stroke="ACC" stroke-width="3" opacity="0.6"/>')
    + two_tone("M22,96 Q22,32 64,30 Q106,32 106,96 Z", "url(#Gl)", 3.4, 70)
    + lines("M30,70 Q64,58 98,70 M24,84 Q64,74 104,84 M44,96 Q42,50 64,32 M84,96 Q86,50 64,32", 1.6, 0.5, "#FFFFFF")
    + ink('<path d="M46,96 Q46,58 64,56 Q82,58 82,96 Z"/>', "url(#P)", 2.6)
    + spec("M28,90 Q28,44 58,34", 2.2, 0.8) + spec("M50,90 Q50,64 62,60", 1.4, 0.6)
    + sym("plus", 64, 78, 0.75))

V2["spell_field_medkit"] = (
    # Field Medkit: a ceramic med case snapped open, the glowing cross on its lid.
    ink('<path d="M48,34 L48,24 Q48,18 54,18 L74,18 Q80,18 80,24 L80,34" fill="none"/>', "none", 0)
    + '<path d="M48,36 L48,26 Q48,20 54,20 L74,20 Q80,20 80,26 L80,36" fill="none" stroke="#05070D" stroke-width="10"/>'
    + '<path d="M48,36 L48,26 Q48,20 54,20 L74,20 Q80,20 80,26 L80,36" fill="none" stroke="url(#Md)" stroke-width="5"/>'
    + two_tone("M22,40 Q22,34 28,34 L100,34 Q106,34 106,40 L106,98 Q106,104 100,104 L28,104 Q22,104 22,98 Z", "url(#W)", 3.4, 82)
    + ink('<rect x="22" y="58" width="84" height="10"/>', "url(#P)", 2.6)
    + ink('<rect x="40" y="48" width="48" height="44" rx="6"/>', "url(#Md)", 2.6)
    + spec("M26,40 L100,40", 1.8, 0.7) + rivets([(28, 46), (100, 46), (28, 96), (100, 96)], 1.8)
    + sym("plus", 64, 70, 1.15))

V2["spell_jammer"] = (
    # Jammer: a squat jammer mast throwing out broken static rings, the signal crossed out.
    ink('<path d="M44,108 L52,78 L76,78 L84,108 Z"/>', "url(#Md)", 3)
    + two_tone("M40,62 Q40,54 48,54 L80,54 Q88,54 88,62 L88,80 L40,80 Z", "url(#P)", 3.2)
    + ink('<rect x="60" y="26" width="8" height="30" rx="2"/>', "url(#M)", 2.4)
    + ink('<rect x="48" y="62" width="32" height="10" rx="3"/>', "#0A0E18", 2)
    + spec("M44,60 Q44,57 50,57 L78,57", 1.6, 0.7)
    + _b6_zap("M38,40 Q36,28 46,20 M90,40 Q92,28 82,20", 2, 5)
    + _b6_zap("M24,46 Q20,28 32,14 M104,46 Q108,28 96,14", 1.8, 4.5).replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="6 5"')
    + lamp(64, 24, 4.5)
    + sym("cross", 64, 67, 0.4))

V2["spell_jump_drive"] = (
    # Jump Drive: a short jump: the hull leaves a fading ghost and pops out of a steel warp ring.
    ink('<path d="M32,76 L46,90 L32,104 L18,90 Z"/>', "url(#Pd)", 2.4).replace('<g ', '<g opacity="0.45" ')
    + _b6_zap("M38,80 Q44,58 58,52", 2, 5).replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="3 7"')
    + ink('<circle cx="78" cy="48" r="30"/>', "url(#M)", 3.2)
    + ink('<circle cx="78" cy="48" r="20"/>', "#0A0E18", 2.6)
    + glow('<circle cx="78" cy="48" r="17" fill="none" stroke="ACC" stroke-width="4" opacity="0.8"/>')
    + spec("M52,40 A27,27 0 0 1 70,21", 2, 0.75) + rim("M104,58 A27,27 0 0 1 84,75", 1.8, 0.6)
    + rivets([(78, 22), (104, 48), (78, 74), (52, 48)], 2)
    + two_tone("M78,30 L94,48 L78,66 L62,48 Z", "url(#P)", 3, 78)
    + spec("M65,48 L77,34", 1.6, 0.8) + lamp(78, 48, 3.4))

V2["spell_relay_transit"] = (
    # Relay Transit: a relay pylon beams the Voyager along an arc to a far landing pad.
    ink('<path d="M18,104 L46,104 L42,94 L22,94 Z"/>', "url(#Md)", 3)
    + two_tone("M32,36 L40,50 L38,94 L26,94 L24,50 Z", "url(#P)", 3.2, 32)
    + ink('<path d="M18,42 Q32,30 46,42 L40,48 Q32,40 24,48 Z"/>', "url(#M)", 2.6)
    + spec("M27,52 L28,90", 1.6, 0.6) + lamp(32, 30, 4.5)
    + _b6_zap("M38,26 Q66,0 94,52", 2, 5).replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="7 5"')
    + ink('<path d="M88,46 L100,48 L94,60 Z"/>', "url(#M)", 2.4)
    + _b6_disc(92, 84, 22, 8, "url(#M)")
    + ink('<ellipse cx="92" cy="83" rx="13" ry="4.5"/>', "url(#Pd)", 2)
    + glow('<path d="M82,82 L86,64 L98,64 L102,82 Z" fill="ACC" opacity="0.35"/><ellipse cx="92" cy="83" rx="9" ry="3" fill="url(#E)"/>'))

V2["spell_revive"] = (
    # Revive: a heavy painted arrow rising out of a glowing respawn pad.
    _b6_disc(64, 98, 44, 12, "url(#M)")
    + ink('<ellipse cx="64" cy="97" rx="30" ry="7"/>', "url(#Pd)", 2.4)
    + glow('<ellipse cx="64" cy="97" rx="24" ry="5" fill="url(#E)" opacity="0.8"/>')
    + glow('<path d="M46,96 L50,60 L78,60 L82,96 Z" fill="ACC" opacity="0.25"/>')
    + two_tone("M64,16 L94,50 L76,50 L76,90 L52,90 L52,50 L34,50 Z", "url(#P)", 3.4)
    + spec("M40,48 L62,22", 2, 0.8) + spec("M55,54 L55,86", 1.6, 0.6)
    + lamp(64, 36, 4)
    + _b6_zap("M24,76 L24,60 M104,76 L104,60 M34,58 L34,46", 1.8, 4))

V2["spell_salvage_claw"] = (
    # Salvage Claw: a crane claw on its cable clamps shut on a glowing scrap core.
    '<path d="M64,12 L64,30" stroke="#05070D" stroke-width="8"/><path d="M64,12 L64,30" stroke="url(#M)" stroke-width="4"/>'
    + two_tone("M50,28 L78,28 L82,46 L46,46 Z", "url(#P)", 3.2)
    + ink('<circle cx="64" cy="50" r="8"/>', "url(#Md)", 2.6)
    + ink('<path d="M58,52 L34,62 L30,90 L44,104 L50,98 L40,88 L44,68 L62,60 Z"/>', "url(#M)", 3)
    + ink('<path d="M70,52 L94,62 L98,90 L84,104 L78,98 L88,88 L84,68 L66,60 Z"/>', "url(#M)", 3)
    + spec("M36,64 L33,88", 1.6, 0.7) + spec("M52,31 L76,31", 1.4, 0.6) + rim("M95,66 L96,88", 1.6, 0.5)
    + ink(_b6_pts(64, 82, 15, 9, 6).join(['<path d="', '"/>']), "url(#Md)", 2.6)
    + lamp(64, 82, 6))

V2["spell_sprint_jets"] = (
    # Sprint Jets: a thruster boot firing both jets, painted speed streaks behind it.
    T(boot("std", 2), 8, -4, 0, 0.82)
    + _b6_streak("M14,40 L34,40", 4.5) + _b6_streak("M18,56 L38,56", 4.5) + _b6_streak("M14,72 L32,72", 4.5))

V2["spell_system_purge"] = (
    # System Purge: a microchip flushed clean, two heavy purge arrows cycling around it.
    two_tone("M42,46 Q42,42 46,42 L82,42 Q86,42 86,46 L86,82 Q86,86 82,86 L46,86 Q42,86 42,82 Z", "url(#M)", 3.2)
    + ''.join(ink(f'<rect x="{x}" y="34" width="5" height="9" rx="1"/><rect x="{x}" y="85" width="5" height="9" rx="1"/>', "url(#C)", 1.6) for x in (50, 61.5, 73))
    + ''.join(ink(f'<rect x="34" y="{y}" width="9" height="5" rx="1"/><rect x="85" y="{y}" width="9" height="5" rx="1"/>', "url(#C)", 1.6) for y in (50, 61.5, 73))
    + ink('<rect x="50" y="50" width="28" height="28" rx="3"/>', "#0A0E18", 2.2)
    + glow('<rect x="55" y="55" width="18" height="18" rx="2" fill="url(#E)" opacity="0.85"/>')
    + spec("M45,46 L80,46", 1.4, 0.7)
    + ink('<path d="M24,58 A40,40 0 0 1 86,26 L90,18 L100,40 L76,42 L80,34 A32,32 0 0 0 32,60 Z"/>', "url(#P)", 2.8)
    + ink('<path d="M104,70 A40,40 0 0 1 42,102 L38,110 L28,88 L52,86 L48,94 A32,32 0 0 0 96,68 Z"/>', "url(#P)", 2.8)
    + spec("M27,54 A37,37 0 0 1 60,24", 1.4, 0.6))

V2["spell_thermite_tag"] = (
    # Thermite Tag: a copper charge tag slapped on, its thermite strip burning white-hot.
    two_tone("M30,54 L62,24 L100,24 L100,92 L62,92 Z", "url(#C)", 3.4, 74)
    + ink('<circle cx="46" cy="58" r="6"/>', "#0A0E18", 2.4)
    + '<path d="M46,58 Q30,62 22,80 Q18,92 26,100" fill="none" stroke="#05070D" stroke-width="7" stroke-linecap="round"/>'
    + '<path d="M46,58 Q30,62 22,80 Q18,92 26,100" fill="none" stroke="url(#M)" stroke-width="3" stroke-linecap="round"/>'
    + ink('<rect x="66" y="36" width="24" height="44" rx="3"/>', "url(#Md)", 2.6)
    + glow('<rect x="70" y="56" width="16" height="20" rx="2" fill="url(#L)"/>')
    + spec("M34,54 L62,28 L96,28", 1.8, 0.75)
    + glow(f'<path d="{_b6_pts(78, 56, 13, 4, 6)}" fill="ACC" opacity="0.55"/><path d="{_b6_pts(78, 56, 8, 2.5, 6)}" fill="#FFFFFF"/>')
    + _b6_zap("M78,40 L78,44 M64,48 L67,50 M92,48 L89,50", 1.4, 3.5))


# ================================================================ Stowaway (wave ambusher hiding in minions)
def _b6_hood(x, y, s=1.0, r=0, eyes=True):
    """Her hooded head and shoulders, dark face opening with two eye lights."""
    out = ink('<path d="M-22,20 Q-22,4 -14,-2 Q-16,-22 0,-24 Q16,-22 14,-2 Q22,4 22,20 Z"/>', "url(#P)", 3)
    out += ink('<path d="M-9,-2 Q-10,-14 0,-15 Q10,-14 9,-2 Q0,4 -9,-2 Z"/>', "#0A0E18", 2)
    out += spec("M-18,14 Q-18,4 -12,0 M-12,-6 Q-12,-18 -2,-20", 1.6, 0.7)
    g = f'<g transform="translate({x},{y}) rotate({r}) scale({s})">{out}</g>'
    if eyes:
        c, sn = _b6_m.cos(_b6_m.radians(r)), _b6_m.sin(_b6_m.radians(r))
        for ex in (-4, 4):
            px, py = x + (ex * c - (-7) * sn) * s, y + (ex * sn + (-7) * c) * s
            g += glow(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{2.2 * s:.1f}" fill="#FFFFFF"/><circle cx="{px:.1f}" cy="{py:.1f}" r="{3.6 * s:.1f}" fill="ACC" opacity="0.5"/>')
    return g


def _b6_minion(x=0, y=0, s=1.0, lid=True):
    """A boxy lane minion walker seen from the side, hatch on its back."""
    out = ink('<path d="M44,92 L40,108 L50,108 L54,92 Z M74,92 L78,108 L88,108 L84,92 Z"/>', "url(#Md)", 2.6)
    out += two_tone("M30,62 Q30,52 40,52 L88,52 Q98,52 98,62 L98,86 Q98,94 90,94 L38,94 Q30,94 30,86 Z", "url(#M)", 3.2, 74, True)
    out += ink('<rect x="84" y="62" width="18" height="12" rx="4"/>', "#0A0E18", 2.2)
    out += glow('<rect x="90" y="65" width="9" height="6" rx="2" fill="url(#E)"/>')
    out += ink('<rect x="44" y="46" width="36" height="8" rx="3"/>', "url(#Md)", 2.4)
    out += spec("M34,58 Q34,55 40,55 L86,55", 1.6, 0.7) + rivets([(38, 86), (52, 86), (66, 86)], 1.7)
    return f'<g transform="translate({x},{y}) scale({s})">{out}</g>'


V2["stowaway_passive"] = (
    # Free Ride: she rides curled in an open crate, eyes lit, mending as she goes.
    ink('<path d="M20,56 L10,40 L52,38 L56,52 Z"/>', "url(#Pd)", 2.8)
    + _b6_hood(64, 56, 1.1)
    + two_tone("M22,58 L106,58 L100,108 L28,108 Z", "url(#Md)", 3.4, 70)
    + ink('<path d="M24,70 L104,70 L103,80 L25,80 Z M26,92 L102,92 L101,100 L27,100 Z"/>', "url(#P)", 2.4)
    + spec("M26,61 L102,61", 1.6, 0.7) + rivets([(32, 75), (96, 75), (34, 96), (94, 96)], 1.8)
    + sym("plus", 100, 32, 0.6))

def _b6_guthook(x, y, s=1.0, r=0):
    """A gut-hook skinning knife pointing right: broad belly, a hooked notch on the spine, wrapped grip."""
    out = two_tone("M0,-9 L42,-9 Q46,4 58,1 Q66,-4 54,-17 L68,-17 L92,-14 Q86,8 62,12 Q36,16 0,12 Z", "url(#M)", 3.2, 2, True)
    out += spec("M4,-6 L42,-6", 1.6, 0.8) + spec("M66,-12 L86,-11", 1.4, 0.7)
    out += _b6_zap("M8,9 Q40,12 62,8 Q80,3 86,-8", 1.4, 3.5)
    out += ink('<path d="M-6,-16 L4,-16 L4,18 L-6,18 Z"/>', "url(#Md)", 2.8)
    out += ink('<path d="M-40,-8 L-6,-9 L-6,11 L-40,10 Q-46,1 -40,-8 Z"/>', "url(#P)", 3)
    out += lines("M-30,-8 L-28,10 M-20,-8 L-18,10 M-12,-9 L-10,11", 2, 0.7)
    out += spec("M-38,-5 L-8,-6", 1.4, 0.6)
    return f'<g transform="translate({x},{y}) rotate({r}) scale({s})">{out}</g>'


V2["stowaway_q"] = (
    # Gut Hook: a broad skinning knife with its hooked spine, ripping two quick slashes.
    _b6_zap("M18,62 Q18,32 46,20", 2.6, 7) + _b6_zap("M30,70 Q32,46 56,34", 2, 5)
    + _b6_guthook(36, 84, 0.9, -38)
    + _b6_zap("M100,62 L108,70 M94,72 L100,82", 1.8, 4.5))

V2["stowaway_w"] = (
    # Stow: she drops into the hatch of a lane minion, the lid swinging shut over her.
    _b6_minion(2, 10, 0.9)
    + _b6_hood(58, 42, 0.85)
    + ink('<path d="M40,50 L84,50 L84,58 L40,58 Z"/>', "url(#Md)", 2.4)
    + ink('<path d="M84,50 L96,20 L104,24 L92,54 Z"/>', "url(#P)", 2.8)
    + spec("M88,46 L97,24", 1.4, 0.7)
    + _b6_zap("M100,40 Q108,46 106,56", 1.6, 4)
    + sym("chev", 30, 26, 0.55).replace('translate(30,26)', 'translate(30,26) rotate(90)'))

V2["stowaway_e"] = (
    # Jump Ship: she bursts out of a minion's hatch and leaps on a target, knife first.
    _b6_minion(-22, 22, 0.78)
    + _b6_streak("M30,64 Q36,42 52,32", 4) + _b6_streak("M44,70 Q52,50 64,42", 3.4)
    + _b6_hood(74, 34, 0.9, 30)
    + T(blade("dagger", "url(#M)", "bar", "url(#Pd)", False, None, 1.1), 36, -14, 70, 0.42)
    + _b6_zap("M96,46 L106,40 M98,56 L110,56", 1.6, 4))

V2["stowaway_r"] = (
    # Breakout: a cargo crate blown apart from inside, its planks flying, under a target reticle.
    lens(64, 30, 13, False, "url(#Gl)", True)
    + ink('<path d="M24,72 L46,64 L50,76 L28,84 Z"/>', "url(#P)", 2.8)
    + ink('<path d="M80,64 L104,70 L100,82 L78,76 Z"/>', "url(#P)", 2.8)
    + ink('<path d="M26,96 L50,88 L52,100 L30,106 Z"/>', "url(#Md)", 2.8)
    + ink('<path d="M66,98 L82,94 L84,106 L68,108 Z"/>', "url(#Md)", 2.8)
    + glow(f'<path d="{_b6_pts(62, 82, 18, 7, 8)}" fill="ACC" opacity="0.55"/><path d="{_b6_pts(62, 82, 10, 4, 8)}" fill="#FFFFFF"/>')
    + spec("M28,73 L45,67 M82,67 L101,72", 1.4, 0.6)
    + _b6_shard(18, 58, 0.7, -30, "url(#M)") + _b6_shard(110, 58, 0.7, 30, "url(#M)"))


# ================================================================ Strafe (twin-SMG duelist, Right then Left)
def _b6_smg(x, y, s=1.0, r=0, mag="url(#P)", flip=False):
    """A compact machine pistol facing right (or left when flipped), centered near its receiver."""
    out = ink('<rect x="22" y="-6" width="22" height="7" rx="2"/>', "url(#Md)", 2.6)
    out += ink('<path d="M2,4 L12,4 L16,26 L6,26 Z"/>', mag, 2.6)
    out += ink('<path d="M-18,4 L-8,4 L-12,22 L-22,22 Z"/>', "url(#Pd)", 2.6)
    out += two_tone("M-30,-12 L18,-12 L24,-6 L24,6 L-30,6 Z", "url(#M)", 3, -2, True)
    out += ink('<path d="M-30,-10 L-40,-6 L-40,4 L-30,4 Z"/>', "url(#Md)", 2.4)
    out += spec("M-28,-9 L17,-9", 1.4, 0.8) + lines("M-6,6 Q-4,14 -12,14", 2, 0.8)
    sx = -s if flip else s
    return f'<g transform="translate({x},{y}) rotate({r}) scale({sx},{s})">{out}</g>'


def _b6_mpistol(x, y, s=1.0, mag="url(#P)"):
    """A machine pistol facing right: slide over frame, one raked grip with a long mag out of its base, a trigger guard."""
    out = ink('<rect x="22" y="-8" width="16" height="7" rx="2"/>', "url(#Md)", 2.6)
    out += ink('<path d="M-22,2 L-6,2 L-12,30 L-28,28 Z"/>', "url(#Pd)", 2.8)
    out += ink('<path d="M-26,24 L-12,26 L-15,42 L-31,39 Z"/>', mag, 2.8) + spec("M-25,27 L-28,37", 1.2, 0.6)
    out += f'<path d="M-6,3 Q-4,14 6,10 L6,3" fill="none" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>'
    out += '<path d="M-6,3 Q-4,14 6,10 L6,3" fill="none" stroke="#7A849C" stroke-width="2" stroke-linejoin="round"/>'
    out += two_tone("M-30,-14 L18,-14 L24,-8 L24,4 L-30,4 Z", "url(#M)", 3.2, -4, True)
    out += ink('<rect x="-26" y="-19" width="8" height="5" rx="1"/><rect x="10" y="-19" width="6" height="5" rx="1"/>', "url(#Md)", 2)
    out += spec("M-28,-11 L17,-11", 1.4, 0.8) + lines("M-14,-14 L-14,4 M-8,-14 L-8,4", 1.4, 0.45)
    return f'<g transform="translate({x},{y}) scale({s})">{out}</g>'


V2["strafe_passive"] = (
    # Twin Rhythm + Tally: two machine pistols firing Right then Left, each muzzle flashing; a tally plate of kills.
    _b6_mpistol(44, 30, 0.86) + glow(f'<path d="{_b6_pts(80, 26, 9, 3.5, 5, 0)}" fill="ACC" opacity="0.6"/><path d="{_b6_pts(80, 26, 5, 2, 5, 0)}" fill="#FFFFFF"/>')
    + _b6_zap("M90,20 L100,16 M92,28 L104,28", 2, 5)
    + _b6_mpistol(76, 62, 0.86, "url(#C)") + glow(f'<path d="{_b6_pts(110, 58, 8, 3, 5, 0)}" fill="ACC" opacity="0.6"/><path d="{_b6_pts(110, 58, 4.5, 1.8, 5, 0)}" fill="#FFFFFF"/>')
    + two_tone("M14,84 L46,84 L46,106 L14,106 Z", "url(#Md)", 3, 30).replace("M14,84", "M16,84")
    + lines("M20,88 L20,102 M26,88 L26,102 M32,88 L32,102 M38,88 L38,102 M17,99 L42,90", 2.2, 0.95, "#E6EAF2")
    + spec("M18,87 L43,87", 1.2, 0.6))

V2["strafe_q"] = (
    # Slide Step: she slides in low, two fresh mags slapping home on the way.
    _b6_disc(58, 94, 40, 9, "url(#Md)", 2.6)
    + _b6_streak("M14,80 L36,80", 4) + _b6_streak("M20,94 L40,94", 4)
    + _b6_arrow(34, 80, 100, 20)
    + G(ink('<path d="M-8,-18 L8,-18 L11,18 L-5,18 Z"/>', "url(#P)", 3) + lines("M-5,-6 L8,-6 M-4,4 L9,4", 1.6, 0.6) + spec("M-5,-15 L6,-15", 1.2, 0.7), "translate(48,36) rotate(-16)")
    + G(ink('<path d="M-8,-18 L8,-18 L11,18 L-5,18 Z"/>', "url(#C)", 3) + lines("M-5,-6 L8,-6 M-4,4 L9,4", 1.6, 0.6) + spec("M-5,-15 L6,-15", 1.2, 0.7), "translate(76,32) rotate(-16)")
    + _b6_zap("M40,62 L44,57 M70,58 L73,53", 1.6, 4) + _b6_zap("M30,22 L36,28 M90,16 L86,24", 1.6, 4))

V2["strafe_w"] = (
    # Hot Mags: a magazine glowing through its witness window, heat shimmering off the top round.
    two_tone("M40,30 L78,30 L88,106 L50,106 Z", "url(#P)", 3.4, 66)
    + ink('<path d="M44,22 L74,22 L78,32 L40,32 Z"/>', "url(#C)", 2.6)
    + ink('<path d="M52,42 L72,42 L78,92 L58,92 Z"/>', "#0A0E18", 2.2)
    + glow('<path d="M56,58 L70,58 L75,88 L61,88 Z" fill="url(#L)"/>')
    + lines("M57,66 L72,66 M58,74 L73,74 M59,82 L74,82", 1.6, 0.7)
    + ink('<rect x="46" y="100" width="44" height="10" rx="3"/>', "url(#Md)", 2.6)
    + spec("M43,34 L52,102", 1.6, 0.6)
    + _b6_zap("M50,16 Q44,10 50,4 M64,16 Q58,10 64,4", 1.8, 4.5)
    + _b6_zap("M92,62 Q100,52 92,42 Q86,34 92,24 M104,70 Q112,60 104,50", 2, 5))

V2["strafe_e"] = (
    # Pin Down: a heavy round slams the target back against a wall.
    two_tone("M90,14 L110,14 L110,84 L90,84 Z", "url(#Md)", 3, 100)
    + lines("M90,30 L110,30 M90,48 L110,48 M90,66 L110,66 M100,14 L100,30 M100,48 L100,66", 1.6, 0.6, "#8892A8")
    + _b6_streak("M14,44 L34,44", 4) + _b6_streak("M14,62 L30,62", 4)
    + ink('<path d="M34,46 L52,46 Q62,52 52,58 L34,58 Z"/>', "url(#C)", 2.8) + spec("M36,49 L52,49", 1.2, 0.7)
    + ink('<circle cx="76" cy="52" r="14"/>', "url(#P)", 3)
    + spec("M66,46 A10,10 0 0 1 74,40", 1.6, 0.75)
    + glow(f'<path d="{_b6_pts(88, 52, 12, 4, 6)}" fill="ACC" opacity="0.55"/><path d="{_b6_pts(88, 52, 7, 2.4, 6)}" fill="#FFFFFF"/>')
    + _b6_arrow(40, 82, 84, 14)
    + _b6_shard(84, 20, 0.6, 20, "url(#M)") + _b6_shard(80, 90, 0.6, 60, "url(#M)"))

V2["strafe_r"] = (
    # Overclock: both guns crossed over a spinning overclock cog, firing at once.
    ink(_b6_pts(64, 56, 40, 33, 12, -90).join(['<path d="', '"/>']), "url(#Md)", 3)
    + ink('<circle cx="64" cy="56" r="22"/>', "#0A0E18", 2.6)
    + glow('<circle cx="64" cy="56" r="18" fill="none" stroke="ACC" stroke-width="4" opacity="0.7" stroke-dasharray="10 5"/>')
    + spec("M30,44 A36,36 0 0 1 52,22", 1.6, 0.6)
    + _b6_smg(66, 74, 0.85, -40)
    + _b6_smg(62, 74, 0.85, 40, "url(#C)", True)
    + _b6_zap("M90,38 L96,31 M100,26 L106,19", 2.2, 5) + _b6_zap("M38,38 L32,31 M28,26 L22,19", 2.2, 5))


# ================================================================ Summit (high-ground surveyor: rocks, ice axe, peaks)
def _b6_rock(x, y, s=1.0, r=0):
    d = "M-14,-4 L-6,-14 L8,-13 L15,-2 L10,11 L-6,13 L-15,6 Z"
    return (f'<g transform="translate({x},{y}) rotate({r}) scale({s})">' + two_tone(d, "url(#Md)", 3, 2)
            + ink('<path d="M-6,-14 L8,-13 L4,-4 L-8,-3 Z"/>', "url(#P)", 2) + spec("M-12,-4 L-6,-11", 1.4, 0.6) + "</g>")


V2["summit_passive"] = (
    # Second Wind: the outer pack dropped and falling away, a plus-shield and fresh legs left behind.
    _b6_streak("M30,16 L30,32", 3.4) + _b6_streak("M44,12 L44,30", 3.4) + _b6_streak("M58,18 L58,30", 3.4)
    + G(ink('<path d="M-6,-24 Q-6,-30 0,-30 L14,-30 Q20,-30 20,-24" fill="none" stroke-width="9"/>', "none", 0)
        + '<path d="M-6,-22 Q-6,-30 2,-30 L12,-30 Q20,-30 20,-22" fill="none" stroke="#05070D" stroke-width="8"/>'
        + '<path d="M-6,-22 Q-6,-30 2,-30 L12,-30 Q20,-30 20,-22" fill="none" stroke="url(#Md)" stroke-width="4"/>'
        + two_tone("M-20,-20 L34,-20 Q38,-20 38,-14 L36,26 Q36,32 30,32 L-16,32 Q-22,32 -22,26 L-24,-14 Q-24,-20 -20,-20 Z", "url(#P)", 3.4, 14)
        + ink('<path d="M-24,-20 L38,-20 L37,-4 Q7,2 -23,-4 Z"/>', "url(#Pd)", 2.6)
        + ink('<rect x="-4" y="6" width="22" height="16" rx="3"/>', "url(#Pd)", 2.4)
        + ink('<rect x="-28" y="34" width="70" height="8" rx="4"/>', "url(#W)", 2.4)
        + spec("M-20,-15 L32,-15", 1.4, 0.6), "translate(44,62) rotate(-14)")
    + ink('<path d="M90,50 L112,58 L110,80 Q106,96 90,104 Q74,96 70,80 L68,58 Z"/>', "url(#M)", 3)
    + spec("M72,60 L89,54", 1.6, 0.75)
    + sym("plus", 90, 78, 0.85))

V2["summit_q"] = (
    # Rockfall: boulders crashing down on a ringed ground disc, the core marked hot.
    _b6_disc(56, 88, 42, 13, "url(#Md)")
    + glow('<ellipse cx="56" cy="88" rx="13" ry="4" fill="none" stroke="ACC" stroke-width="3"/><ellipse cx="56" cy="88" rx="5" ry="1.6" fill="#FFFFFF"/>')
    + lines("M24,16 L28,26 M34,12 L38,22 M64,10 L68,20 M88,14 L90,22", 2.4, 0.55, "ACC")
    + _b6_rock(40, 40, 1.1, 10) + _b6_rock(78, 38, 1.25, -20) + _b6_rock(58, 66, 1.0, 35)
    + _b6_shard(24, 74, 0.6, 20, "url(#Md)") + _b6_shard(90, 70, 0.6, -20, "url(#Md)"))

V2["summit_w"] = (
    # Axe Drop: an ice axe buried in the ground, cracks splitting out ahead of it in a cone.
    _b6_disc(58, 88, 42, 12, "url(#Md)")
    + ink('<path d="M60,88 L92,74 L96,80 Z M60,88 L80,66 L86,68 Z M60,88 L86,90 L82,96 Z"/>', "#0A0E18", 2)
    + _b6_zap("M60,88 L76,82 L94,77 M60,88 L70,78 L84,67 M60,88 L74,90 L86,92", 1.8, 5)
    + G('<path d="M28,20 L62,86" stroke="#05070D" stroke-width="11" stroke-linecap="round"/><path d="M28,20 L62,86" stroke="url(#P)" stroke-width="6" stroke-linecap="round"/>'
        + spec("M27,22 L57,80", 1.4, 0.6)
        + ink('<path d="M10,36 Q22,22 40,10 L46,16 Q32,24 26,40 Z"/>', "url(#M)", 3)
        + ink('<path d="M24,12 L14,4 L8,10 L20,20 Z"/>', "url(#M)", 2.6)
        + spec("M14,32 Q26,20 38,13", 1.4, 0.8), "translate(2,6) scale(0.96)")
    + _b6_shard(82, 54, 0.6, 30, "url(#Md)") + _b6_shard(44, 66, 0.6, -30, "url(#Md)"))

V2["summit_e"] = (
    # Bound: a crampon boot launched in a long leap, landing ring waiting below.
    _b6_streak("M16,96 Q22,60 40,44", 4)
    + _b6_zap("M30,98 Q36,66 52,52", 1.6, 4)
    + _b6_disc(84, 86, 22, 7, "url(#Pd)", 2.6)
    + glow('<ellipse cx="84" cy="86" rx="14" ry="4" fill="none" stroke="ACC" stroke-width="3" opacity="0.8"/>')
    + G(two_tone("M-14,-26 L8,-26 L10,0 L28,6 Q34,9 32,16 L-16,16 Z", "url(#P)", 3.2, 10)
        + ink('<rect x="-18" y="14" width="52" height="8" rx="3"/>', "url(#Md)", 2.6)
        + ink('<path d="M-14,22 L-11,30 L-8,22 M0,22 L3,30 L6,22 M14,22 L17,30 L20,22 M26,22 L29,30 L32,22"/>', "url(#M)", 2)
        + ink('<rect x="-16" y="-12" width="26" height="7" rx="3"/>', "url(#W)", 2)
        + spec("M-11,-23 L-12,12", 1.4, 0.6), "translate(62,42) rotate(18)"))

V2["summit_r"] = (
    # Peak Drop: from the flagged summit she drops in a long arc onto a distant landing ring.
    two_tone("M12,100 L40,30 L52,52 L62,42 L84,100 Z", "url(#Md)", 3.2, 44)
    + ink('<path d="M40,30 L50,48 L44,46 L38,54 L34,46 L30,52 Z"/>', "url(#W)", 2.4)
    + spec("M16,96 L39,36", 1.6, 0.6)
    + ink('<rect x="38.5" y="12" width="4" height="22" rx="1"/>', "url(#M)", 2)
    + ink('<path d="M42,12 L58,16 L42,22 Z"/>', "url(#P)", 2.2)
    + _b6_zap("M58,24 Q90,8 96,50", 2, 5).replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="5 6"')
    + ink('<path d="M90,48 L102,50 L96,60 Z"/>', "url(#M)", 2.4)
    + _b6_disc(96, 74, 16, 6, "url(#Pd)", 2.6)
    + lamp(96, 73, 3.4))


# ================================================================ Tachyon (gunslinger who shoots ahead of time)
def _b6_bullet(x, y, s=1.0, r=0, mat="url(#C)", case="url(#M)"):
    """A rifle round pointing right: copper slug on a steel case."""
    out = ink('<path d="M-22,-8 L2,-8 L2,8 L-22,8 Z"/>', case, 2.8)
    out += ink('<path d="M2,-8 L12,-8 Q26,-6 28,0 Q26,6 12,8 L2,8 Z"/>', mat, 2.8)
    out += ink('<rect x="-26" y="-9" width="5" height="18" rx="1.5"/>', "url(#Md)", 2.2)
    out += spec("M-19,-5 L0,-5 M5,-5 L14,-5 Q22,-4 25,-1", 1.4, 0.75)
    return f'<g transform="translate({x},{y}) rotate({r}) scale({s})">{out}</g>'


V2["tachyon_passive"] = (
    # Pre-Fire: a stopwatch split in four; the fourth quarter is lit and its round already through.
    ink('<rect x="58" y="12" width="12" height="10" rx="3"/>', "url(#M)", 2.6)
    + ink('<rect x="82" y="20" width="10" height="8" rx="2" transform="rotate(40 87 24)"/>', "url(#Md)", 2.2)
    + two_tone("M64,20 A42,42 0 1 1 63.9,20 Z", "url(#M)", 3.4)
    + ink('<circle cx="64" cy="62" r="32"/>', "#0E1322", 2.4)
    + glow('<path d="M64,62 L64,32 A30,30 0 0 0 34,62 Z" fill="url(#L)" opacity="0.9"/>')
    + lines("M64,30 L64,94 M32,62 L96,62", 2.2, 0.8, "#8892A8")
    + spec("M26,52 A38,38 0 0 1 50,24", 1.8, 0.7)
    + _b6_bullet(76, 84, 0.8, -30)
    + _b6_zap("M48,50 L58,58", 1.6, 4))

V2["tachyon_q"] = (
    # Echo Round: the round, and its echo a second behind it, glass-ghosted on the same line.
    G(_b6_bullet(0, 0, 1.0, 0, "url(#Gl)", "url(#Gl)"), "translate(38,88) rotate(-24) scale(0.85)").replace('<g ', '<g opacity="0.55" ', 1)
    + _b6_zap("M50,78 Q58,70 62,62", 1.6, 4).replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="3 5"')
    + _b6_bullet(82, 40, 1.1, -24)
    + _b6_streak("M30,58 L50,49", 3.4) + _b6_streak("M40,36 L56,29", 3))

V2["tachyon_w"] = (
    # Lead Shot: the reticle sits ahead of where the target is going; the shot is already falling there.
    _b6_disc(56, 88, 40, 12, "url(#Md)")
    + ink('<path d="M18,88 L24,84 L30,88 L24,92 Z M32,92 L38,88 L44,92 L38,96 Z"/>', "url(#Pd)", 2)
    + _b6_arrow(44, 88, 60, 9, "url(#P)")
    + '<ellipse cx="76" cy="86" rx="16" ry="6" fill="none" stroke="#05070D" stroke-width="7"/><ellipse cx="76" cy="86" rx="16" ry="6" fill="none" stroke="url(#M)" stroke-width="3"/>'
    + glow('<ellipse cx="76" cy="86" rx="9" ry="3" fill="ACC" opacity="0.6"/><ellipse cx="76" cy="86" rx="4" ry="1.4" fill="#FFFFFF"/>')
    + _b6_bullet(68, 44, 1.05, 66)
    + _b6_zap("M50,20 L58,34 M62,14 L68,28", 1.6, 4))

V2["tachyon_e"] = (
    # Step Back: a rewind: two heavy chevrons kicking her backward out of a bright mark.
    _b6_disc(86, 84, 22, 7, "url(#Md)", 2.6)
    + glow('<ellipse cx="86" cy="84" rx="13" ry="4" fill="url(#E)" opacity="0.9"/>')
    + two_tone("M60,26 L60,82 L22,54 Z", "url(#P)", 3.4, 54, True)
    + two_tone("M98,26 L98,82 L60,54 Z", "url(#P)", 3.4, 54, True)
    + spec("M27,52 L57,30", 1.8, 0.75) + spec("M65,52 L95,30", 1.8, 0.75)
    + _b6_zap("M100,34 L110,30 M100,48 L112,46", 1.6, 4))

V2["tachyon_r"] = G(
    # Causality Loop: a heavy loop arrow around the round: every hit comes around again.
    ink('<path d="M64,18 A44,44 0 1 1 22.7,77 L13,81 L27,57 L45,69 L35.8,72.3 A30,30 0 1 0 64,32 Z"/>', "url(#P)", 3)
    + spec("M70,23 A37,37 0 0 1 100,50", 1.8, 0.75) + rim("M96,84 A40,40 0 0 1 60,104", 1.8, 0.55)
    + _b6_bullet(66, 60, 0.9, -40)
    + G(_b6_bullet(0, 0, 0.7, -40, "url(#Gl)", "url(#Gl)"), "translate(48,78)").replace('<g ', '<g opacity="0.55" ', 1)
    + lamp(64, 22, 3.6), "translate(3,2) scale(0.92)")


# ================================================================ Torque (juggernaut: flywheel and spanner)
_B6_SPANNER = "M-6,40 L-6,-18 Q-20,-22 -22,-38 L-12,-44 L-10,-30 Q0,-24 10,-30 L12,-44 L22,-38 Q20,-22 6,-18 L6,40 Q6,48 0,48 Q-6,48 -6,40 Z"


def _b6_spanner(x, y, s=1.0, r=0, mat="url(#M)"):
    out = two_tone(_B6_SPANNER, mat, 3.2, 0) + spec("M-3,38 L-3,-16", 1.6, 0.75) + spec("M-19,-36 Q-17,-24 -6,-20", 1.2, 0.6)
    out += ink('<rect x="-8" y="8" width="16" height="26" rx="3"/>', "url(#P)", 2.4) + lines("M-6,16 L6,16 M-6,24 L6,24", 1.4, 0.6)
    return f'<g transform="translate({x},{y}) rotate({r}) scale({s})">{out}</g>'


def _b6_cog(cx, cy, r, n=10, mat="url(#M)", hole=0.45):
    out = ink(f'<path d="{_b6_pts(cx, cy, r, r * 0.8, n, -90)}"/>', mat, 3)
    out += ink(f'<circle cx="{cx}" cy="{cy}" r="{r * hole:.1f}"/>', "#0A0E18", 2.4)
    out += spec(f"M{cx - r * 0.7:.1f},{cy - r * 0.2:.1f} A{r * 0.72:.1f},{r * 0.72:.1f} 0 0 1 {cx - r * 0.2:.1f},{cy - r * 0.7:.1f}", 1.6, 0.6)
    return out


V2["torque_passive"] = (
    # Flywheel: a heavy spoked flywheel, its rim band glowing with stored spin.
    ink('<circle cx="64" cy="64" r="44"/>', "url(#M)", 3.4)
    + glow('<circle cx="64" cy="64" r="38" fill="none" stroke="ACC" stroke-width="4" opacity="0.8" stroke-dasharray="16 24"/>')
    + ink('<circle cx="64" cy="64" r="33"/>', "url(#Md)", 2.6)
    + ink('<path d="M60,34 L68,34 L68,94 L60,94 Z M34,60 L94,60 L94,68 L34,68 Z"/>', "url(#M)", 2.2).replace("<g ", '<g transform="rotate(25 64 64)" ')
    + ink('<circle cx="64" cy="64" r="11"/>', "url(#P)", 2.6)
    + lamp(64, 64, 4)
    + spec("M24,54 A41,41 0 0 1 54,23", 2, 0.75) + rim("M104,74 A41,41 0 0 1 74,104", 2, 0.55)
    + _b6_streak("M18,28 Q24,18 34,14", 3.4) + _b6_streak("M110,100 Q104,110 94,114", 3.4))

V2["torque_q"] = (
    # Spanner Swing: the giant spanner whipping through a wide arc.
    _b6_streak("M18,92 Q14,46 50,20", 6) + _b6_streak("M30,100 Q28,64 52,40", 4)
    + _b6_spanner(70, 60, 0.95, 38)
    + _b6_zap("M94,22 L104,16 M100,36 L110,34", 1.6, 4))

V2["torque_w"] = (
    # Clutch: the clutch lever thrown, disengaging a locked gear so nothing holds him.
    _b6_cog(76, 66, 30, 12)
    + glow('<circle cx="76" cy="66" r="9" fill="none" stroke="ACC" stroke-width="3.5"/>')
    + '<path d="M40,96 L28,38" stroke="#05070D" stroke-width="11" stroke-linecap="round"/><path d="M40,96 L28,38" stroke="url(#P)" stroke-width="6" stroke-linecap="round"/>'
    + ink('<circle cx="27" cy="32" r="9"/>', "url(#M)", 2.8) + spec("M22,30 A5,5 0 0 1 27,25", 1.4, 0.8)
    + ink('<path d="M28,92 L52,92 L56,104 L24,104 Z"/>', "url(#Md)", 2.8)
    + _b6_zap("M34,20 Q44,24 46,34", 1.6, 4)
    + sym("chev", 98, 24, 0.5))

V2["torque_e"] = (
    # Lug Wrench: the four-way lug wrench hooks the target and hauls it back behind him.
    G(two_tone("M-4,-44 L4,-44 L4,-4 L44,-4 L44,4 L4,4 L4,44 L-4,44 L-4,4 L-44,4 L-44,-4 L-4,-4 Z", "url(#M)", 3, 0)
      + ink('<rect x="-9" y="-50" width="18" height="12" rx="3"/><rect x="-9" y="38" width="18" height="12" rx="3"/><rect x="-50" y="-9" width="12" height="18" rx="3"/><rect x="38" y="-9" width="12" height="18" rx="3"/>', "url(#Md)", 2.4)
      + ink('<circle r="7"/>', "url(#P)", 2.4), "translate(48,52) rotate(45) scale(0.82)")
    + ink('<circle cx="100" cy="42" r="11"/>', "url(#Pd)", 2.8) + spec("M93,39 A7,7 0 0 1 98,34", 1.4, 0.7)
    + _b6_zap("M76,30 Q86,30 91,37", 2, 5)
    + ink('<path d="M100,50 Q102,84 70,94 L72,102 L52,90 L68,76 L68,84 Q90,78 90,52 Z"/>', "url(#P)", 2.8))

V2["torque_r"] = (
    # Redline: a tachometer bezel with the needle buried in the glowing red zone.
    two_tone("M14,86 A50,50 0 0 1 114,86 L98,86 A34,34 0 0 0 30,86 Z", "url(#M)", 3.2)
    + ink('<path d="M24,86 A40,40 0 0 1 104,86 Z"/>', "#0E1322", 2.6)
    + lines("M30,86 L38,86 M33,66 L40,70 M45,52 L50,58 M64,46 L64,54 M83,52 L78,58", 2.6, 0.9, "#B7C1D3")
    + _b6_zap("M86,54 A34,34 0 0 1 98,84", 3, 7)
    + '<path d="M64,86 L94,58" stroke="#05070D" stroke-width="8" stroke-linecap="round"/><path d="M64,86 L94,58" stroke="url(#C)" stroke-width="4" stroke-linecap="round"/>'
    + ink('<circle cx="64" cy="86" r="9"/>', "url(#P)", 2.8)
    + spec("M18,82 A46,46 0 0 1 50,40", 2, 0.75)
    + ink('<rect x="24" y="92" width="62" height="10" rx="3"/>', "url(#Md)", 2.6)
    + glow(f'<path d="{_b6_pts(100, 32, 11, 4, 6)}" fill="ACC" opacity="0.55"/><path d="{_b6_pts(100, 32, 6, 2, 6)}" fill="#FFFFFF"/>'))


# ================================================================ Umbra (eclipse Warden: black disc, gold corona)
def _b6_ecl(cx, cy, r):
    """An eclipse: a dark sphere with a burning corona lip on its upper-left edge."""
    return (glow(f'<path d="M{cx - r * 0.98:.1f},{cy + r * 0.2:.1f} A{r},{r} 0 0 1 {cx + r * 0.6:.1f},{cy - r * 0.8:.1f}" fill="none" stroke="ACC" stroke-width="{r * 0.28:.1f}" opacity="0.7" stroke-linecap="round"/>')
            + ink(f'<circle cx="{cx}" cy="{cy}" r="{r}"/>', "#10131F", 3)
            + glow(f'<path d="M{cx - r * 0.92:.1f},{cy + r * 0.1:.1f} A{r * 0.95:.1f},{r * 0.95:.1f} 0 0 1 {cx + r * 0.5:.1f},{cy - r * 0.8:.1f}" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round"/>')
            + rim(f"M{cx + r * 0.9:.1f},{cy + r * 0.3:.1f} A{r * 0.95:.1f},{r * 0.95:.1f} 0 0 1 {cx - r * 0.1:.1f},{cy + r * 0.92:.1f}", 1.8, 0.5))


V2["umbra_passive"] = (
    # Penumbra: the eclipse hangs over his shield; healing crosses drawn near it crack and go dark.
    two_tone("M64,40 L100,52 L98,80 Q92,104 64,114 Q36,104 30,80 L28,52 Z", "url(#P)", 3.4)
    + spec("M32,56 L62,46", 1.8, 0.7)
    + _b6_ecl(64, 42, 24)
    + ''.join(ink(f'<path d="M{x - 3},{y - 9} L{x + 3},{y - 9} L{x + 3},{y - 3} L{x + 9},{y - 3} L{x + 9},{y + 3} L{x + 3},{y + 3} L{x + 3},{y + 9} L{x - 3},{y + 9} L{x - 3},{y + 3} L{x - 9},{y + 3} L{x - 9},{y - 3} L{x - 3},{y - 3} Z"/>', "url(#Pd)", 2)
              + lines(f"M{x - 6},{y - 6} L{x + 6},{y + 6}", 2, 0.9, "#05070D") for x, y in ((30, 38), (98, 38), (64, 86)))
    + lamp(64, 86, 2.4))

V2["umbra_q"] = (
    # Crescent Snap: a dark crescent blade snapping through a short cone.
    _b6_disc(52, 88, 38, 11, "url(#Md)", 2.6)
    + ink('<path d="M52,88 L96,56 L100,70 Z"/>', "url(#Pd)", 2).replace('<g ', '<g opacity="0.7" ')
    + ink('<path d="M24,60 Q30,24 72,16 Q100,14 112,30 Q96,24 78,28 Q46,36 38,72 Z"/>', "url(#M)", 3.2)
    + ink('<path d="M24,60 L38,72 L30,82 L18,72 Z"/>', "url(#Pd)", 2.6)
    + spec("M28,56 Q34,28 70,20", 1.8, 0.8)
    + _b6_zap("M42,66 Q50,38 80,32 Q96,30 106,32", 2, 5)
    + _b6_streak("M70,48 L94,44", 3.4) + _b6_streak("M66,62 L90,62", 3.4))

V2["umbra_w"] = (
    # Totality: the eclipse goes full and throws its stored shield out to the allies around him.
    _b6_zap("M50,58 L32,74 M78,58 L96,70 M64,66 L64,84", 2, 5)
    + _b6_ecl(64, 44, 24)
    + G(two_tone("M0,-14 L13,-9 L12,4 Q9,12 0,16 Q-9,12 -12,4 L-13,-9 Z", "url(#P)", 2.8, 0) + spec("M-10,-7 L-1,-11", 1.4, 0.7), "translate(26,82) scale(1.25)")
    + G(two_tone("M0,-14 L13,-9 L12,4 Q9,12 0,16 Q-9,12 -12,4 L-13,-9 Z", "url(#P)", 2.8, 0) + spec("M-10,-7 L-1,-11", 1.4, 0.7), "translate(102,74) scale(1.1)")
    + G(two_tone("M0,-14 L13,-9 L12,4 Q9,12 0,16 Q-9,12 -12,4 L-13,-9 Z", "url(#P)", 2.8, 0) + spec("M-10,-7 L-1,-11", 1.4, 0.7), "translate(64,98) scale(1.0)")
    + _b6_zap("M30,28 L22,22 M98,28 L106,22", 1.8, 4.5))

V2["umbra_e"] = (
    # Eclipse Step: the dark disc slides in on a painted wake and pops the target up.
    _b6_streak("M14,56 L36,56", 5) + _b6_streak("M18,72 L40,72", 5) + _b6_streak("M22,88 L42,88", 4)
    + _b6_ecl(62, 68, 22)
    + _b6_disc(96, 82, 14, 5, "url(#Md)", 2.4)
    + ink('<circle cx="96" cy="50" r="10"/>', "url(#Pd)", 2.6)
    + _b6_zap("M90,70 L92,62 M102,70 L100,62", 1.8, 4)
    + sym("chev", 96, 28, 0.5).replace("translate(96,28)", "translate(96,28) rotate(-90)"))

V2["umbra_r"] = G(
    # Full Eclipse: a black glass dome over the ground, its rim burning; nothing heals inside.
    _b6_disc(60, 92, 48, 13, "url(#Md)")
    + ink('<path d="M16,90 Q16,30 60,28 Q104,30 104,90 Q60,100 16,90 Z"/>', "#10131F", 3.2)
    + glow('<path d="M16,90 Q16,30 60,28 Q104,30 104,90" fill="none" stroke="ACC" stroke-width="4" opacity="0.6"/>')
    + spec("M22,82 Q22,40 54,33", 2.2, 0.7)
    + glow(f'<path d="{_b6_pts(46, 60, 5, 1.6, 4)}" fill="#FFFFFF"/><path d="{_b6_pts(74, 50, 6, 2, 4)}" fill="#FFFFFF"/><path d="{_b6_pts(80, 74, 4, 1.3, 4)}" fill="#FFFFFF"/>')
    + lines("M30,92 Q60,98 90,92", 2, 0.5, "ACC"), "translate(4,4) scale(0.92)")


# ================================================================ Vela (sail-rigged kiting marksman)
def _b6_sail(x, y, h, w, mat="url(#P)", k=1):
    """A light-sail on a steel mast at x, foot at y; k=-1 mirrors it to the left."""
    d = f"M{x + 3 * k},{y - h} Q{x + w * 0.75 * k},{y - h * 0.45} {x + w * k},{y} L{x + 3 * k},{y} Z"
    out = two_tone(d, mat, 3, x + w * 0.55 * k if k > 0 else x - w * 0.55, False) if k > 0 else ink(f'<path d="{d}"/>', mat, 3)
    out += lines(f"M{x + 3 * k},{y - h * 0.62} Q{x + w * 0.4 * k},{y - h * 0.3} {x + w * 0.72 * k},{y - 1} M{x + 3 * k},{y - h * 0.3} Q{x + w * 0.25 * k},{y - h * 0.12} {x + w * 0.4 * k},{y - 1}", 2, 0.9, "#E2B04A")
    out += spec(f"M{x + 6 * k},{y - h + 8} Q{x + w * 0.55 * k},{y - h * 0.5} {x + w * 0.8 * k},{y - 6}", 1.4, 0.6)
    return out


def _b6_mast(x, y0, y1):
    return (f'<path d="M{x},{y0} L{x},{y1}" stroke="#05070D" stroke-width="8" stroke-linecap="round"/>'
            f'<path d="M{x},{y0} L{x},{y1}" stroke="url(#M)" stroke-width="4" stroke-linecap="round"/>')


V2["vela_passive"] = (
    # Trade Wind: a full sail heeled over by the wind, painted wind streaks feeding it.
    _b6_streak("M14,44 L36,44", 4) + _b6_streak("M18,60 L40,60", 4.6) + _b6_streak("M14,76 L34,76", 4)
    + _b6_mast(50, 20, 98)
    + _b6_sail(50, 92, 70, 50)
    + ink('<path d="M30,96 L102,96 L94,106 L38,106 Z"/>', "url(#Md)", 3)
    + spec("M34,98.5 L98,98.5", 1.2, 0.6)
    + lamp(50, 18, 3.4))

V2["vela_q"] = (
    # Sail Shot: a sail-finned dart of light punching right through the line.
    _b6_streak("M14,48 L38,54", 4) + _b6_streak("M12,66 L40,64", 5) + _b6_streak("M16,82 L38,76", 4)
    + ink('<path d="M40,58 L92,58 L112,64 L92,70 L40,70 Z"/>', "url(#M)", 3)
    + ink('<path d="M44,58 Q58,34 74,30 Q70,46 72,58 Z"/>', "url(#P)", 2.8)
    + ink('<path d="M44,70 Q58,90 72,94 Q68,80 70,70 Z"/>', "url(#P)", 2.8)
    + lines("M50,56 Q60,42 70,36", 1.8, 0.9, "#E2B04A")
    + spec("M42,61 L92,61 L106,64", 1.4, 0.8)
    + _b6_zap("M88,64 L111,64.5", 1.8, 4.5).replace("M88,64", "M88,63.5"))

V2["vela_w"] = (
    # Unfurl: twin sails flung wide off her back rig.
    _b6_mast(64, 24, 96)
    + _b6_sail(66, 84, 58, 42)
    + _b6_sail(62, 84, 58, 42, "url(#P)", -1)
    + ink('<rect x="44" y="84" width="40" height="12" rx="4"/>', "url(#Md)", 2.8)
    + ink('<circle cx="64" cy="90" r="5"/>', "url(#M)", 2)
    + lamp(64, 22, 3.6)
    + _b6_zap("M14,48 Q10,64 16,80 M114,48 Q118,64 112,80", 1.6, 4))

V2["vela_e"] = (
    # Tack: a big sail boat comes about at the end of a sharp zig-zag wake, a glint at each turn.
    _b6_streak("M14,110 L40,102 L16,88 L44,78", 7.5)
    + lamp(40, 102, 3.2) + lamp(16, 88, 3.2)
    + _b6_mast(66, 14, 72)
    + two_tone("M70,16 Q96,36 110,68 L70,68 Z", "url(#Pe)", 3.2, 92)
    + lines("M70,32 Q88,46 98,66 M70,48 Q80,56 86,66", 2.2, 0.9, "#E2B04A")
    + spec("M74,22 Q94,38 104,60", 1.8, 0.7)
    + ink('<path d="M62,24 L40,66 L62,66 Z"/>', "url(#P)", 3)
    + spec("M59,32 L45,61", 1.6, 0.6)
    + two_tone("M34,70 L112,70 L100,86 L46,86 Z", "url(#Md)", 3.2, 78, True)
    + spec("M40,73 L108,73", 1.4, 0.65) + lamp(92, 78, 2.4))

V2["vela_r"] = (
    # Solar Sail: a great square sail panel spread to the sun, a gold range ring under her.
    _b6_disc(50, 96, 36, 9, "url(#Md)", 2.6)
    + glow('<ellipse cx="50" cy="96" rx="28" ry="5" fill="none" stroke="#E2B04A" stroke-width="2.4" stroke-dasharray="6 4"/>')
    + _b6_sun(96, 30, 14, 10)
    + ink('<path d="M20,26 L82,40 L74,88 L28,80 Z"/>', "url(#Gl)", 3.2)
    + lines("M51,33 L51,84 M24,53 L78,64", 2.2, 0.9, "#E2B04A")
    + spec("M24,30 L78,42", 1.8, 0.75) + spec("M26,34 L30,76", 1.4, 0.6)
    + _b6_mast(50, 82, 96)
    + _b6_zap("M84,36 L78,40 M88,46 L80,50", 1.6, 4))


# ================================================================ Vesper (long-range, low-mobility gunner)
def _b6_round(x, y, s=1.0, tip="url(#C)"):
    """A standing rifle cartridge, base at y."""
    out = ink('<path d="M-8,0 L-8,-30 L8,-30 L8,0 Z"/>', "url(#M)", 2.8)
    out += ink('<path d="M-7,-30 L-7,-38 Q0,-56 7,-38 L7,-30 Z"/>', tip, 2.8)
    out += ink('<rect x="-10" y="-4" width="20" height="6" rx="2"/>', "url(#Md)", 2.2)
    out += spec("M-5,-4 L-5,-28 M-4,-34 Q-2,-44 0,-47", 1.4, 0.75)
    return f'<g transform="translate({x},{y}) scale({s})">{out}</g>'


V2["vesper_passive"] = G(
    # Steady Aim: three rounds in the clip; the third is the charged one, crackling hot.
    two_tone("M20,90 L102,90 L98,104 L24,104 Z", "url(#Md)", 3, 62)
    + _b6_round(36, 90, 1.0) + _b6_round(62, 90, 1.0)
    + glow('<path d="M88,30 Q76,44 80,56 Q88,62 96,56 Q100,44 88,30 Z" fill="ACC" opacity="0.4"/>')
    + _b6_round(88, 90, 1.0, "url(#P)")
    + lamp(88, 44, 3.4)
    + _b6_zap("M100,36 L106,30 M76,34 L70,28 M102,52 L110,52.5", 1.6, 4)
    + spec("M24,92.5 L98,92.5", 1.2, 0.5), "translate(-2,-6)")

V2["vesper_q"] = (
    # Longshot: a long scoped rail rifle, the shot charging down its rails.
    T(gun("rail", scope=True) + _b6_zap("M86,56 L110,56", 2, 5), -4, -2, 0, 0.88))

V2["vesper_w"] = (
    # Proximity Mine: a squat prong mine dug into the ground, its sensor ring armed.
    _b6_disc(58, 86, 44, 14, "url(#Md)")
    + glow('<ellipse cx="58" cy="86" rx="36" ry="10" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="5 5" opacity="0.8"/>')
    + ink('<path d="M34,84 Q34,62 58,60 Q82,62 82,84 Q58,94 34,84 Z"/>', "url(#P)", 3.2)
    + ink('<path d="M34,80 Q58,90 82,80 L82,86 Q58,96 34,86 Z"/>', "url(#M)", 2.4)
    + ''.join(ink(f'<path d="M{x - 3},{y} L{x},{y - 14} L{x + 3},{y} Z"/>', "url(#M)", 2.2) for x, y in ((44, 66), (58, 62), (72, 66)))
    + spec("M38,78 Q40,66 54,63", 1.8, 0.7)
    + lamp(58, 74, 3.6))

V2["vesper_e"] = (
    # Hair Trigger: the trigger in its guard, pulled so fast it blurs.
    two_tone("M18,30 L108,30 L108,50 L56,50 L50,56 L18,56 Z", "url(#M)", 3.2, 42, True)
    + ink('<path d="M30,56 L52,56 L40,104 L18,104 Z"/>', "url(#P)", 3)
    + lines("M28,70 L44,70 M25,82 L41,82 M22,94 L38,94", 1.6, 0.6)
    + ink('<path d="M50,56 Q50,84 74,84 Q92,84 92,56 L84,56 Q84,76 72,76 Q58,76 58,56 Z"/>', "url(#Md)", 2.8)
    + ink('<path d="M68,52 Q64,66 72,74 L76,70 Q72,64 74,52 Z"/>', "url(#M)", 2.4)
    + G(ink('<path d="M68,52 Q64,66 72,74 L76,70 Q72,64 74,52 Z"/>', "url(#M)", 2), "translate(6,0)").replace('<g ', '<g opacity="0.45" ', 1)
    + spec("M21,33 L105,33", 1.6, 0.75)
    + _b6_zap("M84,64 L96,62 M82,74 L94,76", 1.8, 4.5)
    + sym("chev", 84, 104, 0.5).replace("translate(84,104)", "translate(76,100)"))

V2["vesper_r"] = (
    # Orbital Lance: a satellite gun overhead drives a lance of light into the ground.
    _b6_disc(60, 92, 36, 11, "url(#Md)")
    + glow('<path d="M52,40 L68,40 L72,92 L48,92 Z" fill="ACC" opacity="0.35"/>')
    + _b6_zap("M60,40 L60,90.5", 3, 8)
    + glow('<ellipse cx="60" cy="92" rx="16" ry="5" fill="url(#E)"/>')
    + ink('<rect x="14" y="22" width="26" height="12" rx="2"/><rect x="80" y="22" width="26" height="12" rx="2"/>', "url(#Gl)", 2.6)
    + lines("M23,22 L23,34 M31,22 L31,34 M89,22 L89,34 M97,22 L97,34", 1.4, 0.6, "#FFFFFF")
    + ink('<path d="M38,27 L82,27"/>', "none", 4)
    + two_tone("M46,18 L74,18 L72,36 L48,36 Z", "url(#P)", 3.2)
    + ink('<path d="M54,36 L66,36 L64,44 L56,44 Z"/>', "url(#M)", 2.4)
    + spec("M49,21 L71,21", 1.4, 0.7))


# ================================================================ Vigil (duelist with a crystal arm)
def _b6_armblade(x, y, s=1.0, r=0):
    """Her crystal arm: a steel-cuffed forearm ending in a long crystal blade, pointing up."""
    out = two_tone("M-9,-6 L-7,-52 L0,-70 L7,-52 L9,-6 Z", "url(#Gl)", 3, 0)
    out += lines("M0,-68 L0,-8", 1.4, 0.5, "#FFFFFF")
    out += spec("M-5,-10 L-4,-50 L-1,-62", 1.6, 0.85)
    out += ink('<path d="M-14,-8 L14,-8 L12,8 L-12,8 Z"/>', "url(#M)", 2.8)
    out += ink('<path d="M-11,8 L11,8 L9,32 L-9,32 Z"/>', "url(#P)", 2.8)
    out += spec("M-11,-5 L11,-5", 1.2, 0.6) + rivets([(-8, 0), (8, 0)], 1.6)
    return f'<g transform="translate({x},{y}) rotate({r}) scale({s})">{out}</g>'


V2["vigil_passive"] = (
    # Fixation: the crystal arm charged after a cast: its core lit, ready to bite and heal.
    _b6_armblade(56, 92, 1.0, 22)
    + glow('<path d="M70,50 L77,34 L80,50 L75,62 Z" fill="url(#E)" opacity="0.8"/>')
    + lamp(74, 48, 3.4)
    + _b6_zap("M92,30 L100,22 M96,44 L108,42 M84,18 L86,10", 1.6, 4)
    + sym("plus", 30, 34, 0.7))

V2["vigil_q"] = (
    # Close the Gap: she lunges arm-first along a painted wake at the marked target.
    _b6_streak("M14,72 L38,64", 5) + _b6_streak("M18,92 L44,80", 5) + _b6_streak("M30,106 L52,94", 4)
    + _b6_armblade(62, 76, 0.95, 60)
    + '<ellipse cx="100" cy="40" rx="12" ry="12" fill="none" stroke="#05070D" stroke-width="7"/><ellipse cx="100" cy="40" rx="12" ry="12" fill="none" stroke="url(#M)" stroke-width="3"/>'
    + glow('<circle cx="100" cy="40" r="4" fill="url(#E)"/>'))

V2["vigil_w"] = (
    # Breakwater: the crystal arm swings and a heavy wave breaks off the blade, slowing what it hits.
    ink('<path d="M14,96 Q16,60 44,50 Q66,44 74,60 Q58,56 50,66 Q60,64 62,74 Q44,72 38,96 Z"/>', "url(#P)", 3)
    + spec("M18,90 Q20,62 44,54 Q60,50 68,56", 1.8, 0.7)
    + lines("M24,92 Q26,74 40,68", 2, 0.6, "#FFFFFF")
    + _b6_armblade(76, 84, 0.9, 32)
    + _b6_zap("M30,46 Q40,36 54,38 M76,40 L88,30", 1.6, 4)
    + ''.join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#Gl)" stroke="#05070D" stroke-width="1.6"/>' for x, y, r in ((22, 42, 3.4), (36, 28, 2.6), (62, 32, 3))))

V2["vigil_e"] = (
    # Shard Lash: a chain of crystal shards whipped out in a curling line.
    _b6_zap("M22,96 Q30,50 64,46 Q92,42 104,20", 1.8, 4.5)
    + ink('<path d="M14,100 L30,88 L36,98 L22,108 Z"/>', "url(#M)", 2.6)
    + _b6_shard(34, 66, 1.3, -30) + _b6_shard(56, 48, 1.4, 10) + _b6_shard(80, 42, 1.45, 40) + _b6_shard(100, 24, 1.55, 60)
    + glow(f'<path d="{_b6_pts(104, 20, 8, 3, 4)}" fill="#FFFFFF"/>'))

V2["vigil_r"] = (
    # Let It Take Me: her crystal heart cracked open and blazing: more power, at a price.
    T(crystal("url(#Gl)", False, "diamond"), -4, -6, 0, 0.84)
    + glow('<path d="M64,26 L58,46 L68,56 L60,80 M68,56 L80,52" fill="none" stroke="ACC" stroke-width="6" opacity="0.6" stroke-linejoin="round"/>'
           '<path d="M64,26 L58,46 L68,56 L60,80 M68,56 L80,52" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linejoin="round"/>')
    + lamp(64, 56, 4)
    + _b6_shard(34, 92, 1.0, -20) + _b6_shard(48, 106, 0.8, 30) + _b6_shard(22, 74, 0.7, -50)
    + _b6_zap("M94,26 L104,18 M98,44 L110,44.5", 1.6, 4))


# ================================================================ Wane (fog mage of dusk)
def _b6_fog(x, y, s=1.0, mat="url(#Pd)"):
    """A low fog bank of three puffs."""
    d = "M-40,10 Q-44,-4 -30,-6 Q-28,-20 -12,-18 Q-4,-30 12,-22 Q28,-26 30,-10 Q44,-8 40,10 Z"
    return (f'<g transform="translate({x},{y}) scale({s})">' + ink(f'<path d="{d}"/>', mat, 3)
            + spec("M-36,2 Q-38,-4 -28,-4 M-24,-12 Q-18,-20 -10,-16", 1.6, 0.6) + "</g>")


V2["wane_passive"] = (
    # Dark Adaptation: an enemy lost in her fog is struck from it (a hit flashing on its chest) and revealed (an eye over it).
    ink('<path d="M38,100 L42,62 Q44,50 58,48 Q72,50 74,62 L78,100 Z"/>', "url(#Md)", 3.2)
    + ink('<circle cx="58" cy="36" r="12"/>', "url(#Md)", 3.2)
    + ink('<path d="M49,36 L67,36 L66,41 L50,41 Z"/>', "#05070D", 1.6)
    + spec("M45,64 Q46,54 56,52 M49,30 A10,10 0 0 1 58,25", 1.6, 0.6) + rim("M72,66 L75,94", 1.8, 0.55)
    + glow('<circle cx="58" cy="36" r="17" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="5 4" opacity="0.9"/>')
    + ink(f'<path d="{_b6_pts(68, 66, 21, 8, 7, -80)}"/>', "#FFFFFF", 2.6)
    + glow('<circle cx="68" cy="66" r="7" fill="url(#E)"/>')
    + _b6_streak("M108,30 L86,52", 6) + _b6_streak("M112,50 L94,60", 4)
    + _b6_fog(48, 96, 0.95) + _b6_fog(86, 86, 0.55, "url(#Md)")
    + sym("eye", 30, 30, 0.85))

V2["wane_q"] = (
    # Lightless Bolt: a black-glass bolt head with one burning edge, fog shredding off its tail.
    _b6_fog(36, 88, 0.62, "url(#Md)")
    + _b6_streak("M16,58 L36,52", 3.4) + _b6_streak("M20,74 L34,70", 3)
    + ink('<path d="M106,20 L54,36 L42,84 L92,70 Z"/>', "#10131F", 3.2)
    + ink('<path d="M104,22 L62,44 L52,74 L84,62 Z"/>', "url(#Pd)", 2.2)
    + _b6_zap("M104,22 L56,37 L44,81", 1.8, 4.5)
    + rim("M90,70 L46,82", 1.8, 0.55)
    + lamp(104, 22, 2.6))

V2["wane_w"] = (
    # Shade Pool: a pool of liquid dark spread on the ground, shadow wisps reaching up out of it.
    _b6_disc(60, 86, 46, 15, "url(#Md)")
    + ink('<path d="M24,86 Q28,74 50,76 Q70,70 88,78 Q100,84 94,92 Q70,100 40,96 Q22,94 24,86 Z"/>', "#10131F", 2.6)
    + glow('<path d="M36,88 Q50,80 70,82 Q86,84 88,88" fill="none" stroke="ACC" stroke-width="2.4" opacity="0.7"/>')
    + ''.join(ink(f'<path d="{d}"/>', "url(#Pd)", 2.6) for d in (
        "M38,84 Q30,64 40,52 Q44,46 42,38 Q52,50 48,62 Q46,74 48,84 Z",
        "M58,82 Q54,56 64,40 Q68,32 64,22 Q78,36 72,54 Q68,68 70,82 Z",
        "M80,84 Q78,68 86,58 Q90,52 88,46 Q98,56 92,68 Q90,76 90,84 Z"))
    + spec("M42,80 Q36,64 42,54 M60,78 Q58,56 66,42", 1.4, 0.6))

V2["wane_e"] = (
    # Starfall Step: she falls as a star from a fading mark onto the landing point.
    _b6_disc(32, 92, 18, 6, "url(#Md)", 2.4)
    + glow('<ellipse cx="32" cy="92" rx="10" ry="3" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="3 3"/>')
    + _b6_zap("M36,86 Q48,44 76,36", 1.6, 4).replace('stroke-linecap="round"', 'stroke-linecap="round" stroke-dasharray="3 6"')
    + _b6_streak("M58,20 L70,30", 3.4) + _b6_streak("M48,32 L62,40", 3)
    + ink(f'<path d="{_b6_pts(84, 46, 24, 9, 4, -90)}"/>', "url(#W)", 3)
    + spec("M66,46 L80,42 L84,24", 1.6, 0.8)
    + lamp(84, 46, 4)
    + _b6_disc(88, 84, 16, 5, "url(#Pd)", 2.4))

V2["wane_r"] = (
    # Nightfall: an enemy eye squeezed shut by dark: four chevrons close in on its shrinking sight ring.
    ink('<path d="M24,60 Q64,22 104,60 Q64,98 24,60 Z"/>', "url(#W)", 3.2)
    + ink('<circle cx="64" cy="60" r="16"/>', "url(#Pd)", 2.6)
    + ink('<circle cx="64" cy="60" r="6"/>', "#05070D", 2)
    + ink('<path d="M24,60 Q64,22 104,60 Q64,48 24,60 Z"/>', "#10131F", 3)
    + spec("M30,60 Q48,46 60,44", 1.4, 0.0)
    + glow('<circle cx="64" cy="60" r="24" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="6 5" opacity="0.8"/>')
    + ''.join(ink(f'<path d="{d}"/>', "url(#P)", 2.6) for d in (
        "M56,10 L72,10 L64,22 Z", "M14,52 L14,68 L26,60 Z", "M114,52 L114,68 L102,60 Z", "M56,104 L72,104 L64,92 Z"))
    + lamp(60, 56, 2))


# ================================================================ Zerus (dust in Shroud Form, black glass in Condensed Form)
def _b6_puff(x, y, s=1.0, mat="url(#P)"):
    """A billowing dust cloud."""
    d = "M-34,14 Q-44,4 -34,-6 Q-34,-22 -16,-20 Q-8,-34 8,-28 Q22,-36 30,-20 Q44,-16 40,-2 Q46,10 34,16 Z"
    return (f'<g transform="translate({x},{y}) scale({s})">' + ink(f'<path d="{d}"/>', mat, 3)
            + lines("M-20,6 Q-10,0 2,4 M6,-10 Q16,-16 26,-10", 1.8, 0.5)
            + spec("M-36,-2 Q-34,-18 -18,-18 M-10,-24 Q-2,-30 8,-26", 1.6, 0.65) + "</g>")


def _b6_grain(x, y, r=4.5, mat="url(#Md)"):
    return ink(f'<path d="M{x - r},{y} L{x - r * 0.4},{y - r} L{x + r * 0.7},{y - r * 0.8} L{x + r},{y + r * 0.2} L{x + r * 0.3},{y + r} L{x - r * 0.7},{y + r * 0.8} Z"/>', mat, 2.2)


_B6_GLASS = "M0,-30 L16,-12 L12,22 L0,32 L-12,22 L-16,-12 Z"


def _b6_glass(x, y, s=1.0, r=0, core=True):
    """A black-glass crystal."""
    out = two_tone(_B6_GLASS, "#141828", 3.2, 0)
    out += ink('<path d="M0,-30 L-6,-8 L0,32 M-16,-12 L-6,-8 L16,-12"/>', "none", 1.4).replace(f'stroke="{INK}"', 'stroke="#5A6488"')
    out += spec("M-13,-11 L-9,20", 1.6, 0.7) + rim("M14,-10 L11,20", 1.6, 0.6)
    g = f'<g transform="translate({x},{y}) rotate({r}) scale({s})">{out}</g>'
    if core:
        g += lamp(x, y, 3.2 * s)
    return g


V2["zerus_passive"] = (
    # Residue: six grains of dust orbit his mark; two are lit and ready to shatter.
    '<ellipse cx="64" cy="64" rx="40" ry="40" fill="none" stroke="#05070D" stroke-width="6" opacity="0.6"/>'
    + '<ellipse cx="64" cy="64" rx="40" ry="40" fill="none" stroke="url(#Md)" stroke-width="2.4" stroke-dasharray="4 6"/>'
    + ink('<circle cx="64" cy="64" r="18"/>', "url(#Pd)", 3) + spec("M50,58 A14,14 0 0 1 60,48", 1.6, 0.7)
    + lamp(64, 64, 5)
    + ''.join(_b6_grain(round(64 + 40 * _b6_m.cos(_b6_m.radians(a)), 1), round(64 + 40 * _b6_m.sin(_b6_m.radians(a)), 1), 8, "url(#P)" if i < 2 else "url(#Md)")
              for i, a in enumerate((-90, -30, 30, 90, 150, 210)))
    + lamp(64, 24, 3) + lamp(98.6, 44, 3))

V2["zerus_q"] = (
    # Dust Bank: a heavy dust cloud settles onto the ground, grains raining out of it.
    _b6_disc(56, 94, 38, 10, "url(#Md)")
    + glow('<ellipse cx="56" cy="94" rx="28" ry="6" fill="none" stroke="ACC" stroke-width="2.4" opacity="0.6"/>')
    + _b6_grain(40, 78, 4) + _b6_grain(58, 84, 4.6) + _b6_grain(78, 76, 4) + _b6_grain(50, 68, 3.4)
    + _b6_puff(60, 48, 1.05)
    + lamp(70, 82, 2.4))

V2["zerus_w"] = (
    # Veil Ring: a ring wall of dust on the ground; a shot crossing it sparks and dies.
    '<ellipse cx="62" cy="78" rx="44" ry="18" fill="none" stroke="#05070D" stroke-width="15"/>'
    + '<ellipse cx="62" cy="78" rx="44" ry="18" fill="none" stroke="url(#P)" stroke-width="10"/>'
    + '<ellipse cx="62" cy="78" rx="44" ry="18" fill="none" stroke="#FFFFFF" stroke-width="2" opacity="0.35" stroke-dasharray="3 9"/>'
    + ''.join(_b6_grain(x, y, 4.2, "url(#Pd)") for x, y in ((22, 70), (40, 62), (84, 62), (102, 72), (62, 59)))
    + spec("M22,74 Q30,62 52,60", 1.6, 0.6)
    + ink('<path d="M14,22 L40,42 L44,36 L48,52 L32,50 L36,46 L10,26 Z"/>', "url(#M)", 2.6)
    + glow(f'<path d="{_b6_pts(48, 54, 12, 4, 6)}" fill="ACC" opacity="0.6"/><path d="{_b6_pts(48, 54, 6, 2, 6)}" fill="#FFFFFF"/>'))

V2["zerus_e"] = (
    # Inversion: four heavy arrows drive everything into a collapsing centre.
    ''.join(G(two_tone("M-8,-46 L8,-46 L8,-28 L16,-28 L0,-14 L-16,-28 L-8,-28 Z", "url(#P)", 2.8, 0) + spec("M-5,-43 L-5,-30", 1.4, 0.7), f"translate(64,62) rotate({a})")
            for a in (0, 90, 180, 270))
    + ink('<circle cx="64" cy="62" r="11"/>', "#10131F", 3)
    + glow('<circle cx="64" cy="62" r="7" fill="url(#E)"/>')
    + _b6_zap("M52,50 L58,56 M76,50 L70,56 M52,74 L58,68 M76,74 L70,68", 1.4, 3.5))

V2["zerus_cq"] = (
    # Wick: a glowing thread drawn from his black-glass forearm blade to a target, beads running along it.
    _b6_glass(32, 86, 0.85, 50, False)
    + ink('<path d="M14,104 L24,94 L32,102 L22,112 Z"/>', "url(#Md)", 2.4)
    + _b6_zap("M44,76 Q68,58 92,40", 1.8, 4.5)
    + ''.join(ink(f'<circle cx="{x}" cy="{y}" r="4"/>', "url(#Gl)", 2) for x, y in ((56, 67), (70, 57), (82, 48)))
    + ink('<circle cx="100" cy="32" r="12"/>', "url(#Pd)", 3) + spec("M92,30 A8,8 0 0 1 98,23", 1.4, 0.7)
    + glow('<circle cx="100" cy="32" r="17" fill="none" stroke="ACC" stroke-width="2" stroke-dasharray="3 4" opacity="0.8"/>'))

V2["zerus_cw"] = (
    # Seep: he pours as a stream of dust out of one dust field and arcs over into the next.
    _b6_disc(32, 94, 24, 9, "url(#Pd)", 3) + glow('<ellipse cx="32" cy="94" rx="15" ry="5" fill="none" stroke="ACC" stroke-width="2.6"/>')
    + _b6_disc(88, 76, 24, 9, "url(#Pd)", 3) + glow('<ellipse cx="88" cy="76" rx="15" ry="5" fill="none" stroke="ACC" stroke-width="2.6"/>')
    + _b6_grain(20, 92, 3.2, "url(#P)") + _b6_grain(44, 94, 2.8, "url(#P)") + _b6_grain(76, 74, 3.2, "url(#P)") + _b6_grain(100, 76, 2.8, "url(#P)")
    + _b6_streak("M32,88 Q36,30 66,28 Q88,28 88,62", 7)
    + ink('<path d="M78,58 L98,58 L88,71 Z"/>', "url(#P)", 2.8)
    + _b6_grain(40, 52, 3.4) + _b6_grain(52, 38, 3) + _b6_grain(78, 40, 3) + _b6_grain(28, 64, 2.6)
    + _b6_puff(60, 30, 0.42)
    + lamp(66, 28, 3))

V2["zerus_ce"] = (
    # Crystallize: his black-glass body cracks open, shards flying off.
    _b6_glass(62, 62, 1.45, 0, False)
    + glow('<path d="M62,26 L56,50 L68,62 L58,88 M56,50 L44,56 M68,62 L80,58" fill="none" stroke="ACC" stroke-width="5" opacity="0.55" stroke-linejoin="round"/>'
           '<path d="M62,26 L56,50 L68,62 L58,88 M56,50 L44,56 M68,62 L80,58" fill="none" stroke="#FFFFFF" stroke-width="1.8" stroke-linejoin="round"/>')
    + _b6_shard(98, 30, 1.2, 40, "#1A1F33") + _b6_shard(26, 34, 1.1, -40, "#1A1F33") + _b6_shard(24, 86, 0.9, -120, "#1A1F33") + _b6_shard(100, 64, 0.9, 80, "#1A1F33"))

V2["zerus_r"] = G(
    # Phase Change: half dust cloud, half black-glass crystal, split by a seam of light.
    ink('<path d="M62,18 Q46,16 40,30 Q24,32 26,50 Q12,60 24,74 Q18,92 38,94 Q46,108 62,104 Z"/>', "url(#P)", 3.2)
    + lines("M32,52 Q42,46 52,52 M34,78 Q44,72 54,78", 1.8, 0.5)
    + spec("M30,48 Q30,36 42,34 M38,30 Q48,20 58,22", 1.6, 0.65)
    + ink('<path d="M66,18 L96,44 L90,90 L66,104 Z"/>', "#141828", 3.2)
    + ink('<path d="M66,18 L80,50 L66,104 M80,50 L96,44"/>', "none", 1.4).replace(f'stroke="{INK}"', 'stroke="#5A6488"')
    + rim("M94,48 L89,88", 1.8, 0.6) + spec("M70,24 L78,48", 1.4, 0.7)
    + _b6_zap("M64,14 L64,110.5", 2, 5)
    + lamp(64, 60, 4), "translate(4,4) scale(0.92)")
