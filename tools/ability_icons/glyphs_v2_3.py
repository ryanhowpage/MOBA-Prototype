# Hand-drawn v2 (Lit Hull) ability glyphs, batch 3. Exec'd by gen_v2.py after glyphs_v2.py, so
# every helper of gen_v2.py and the item motif kit is in scope. Helpers here are prefixed _b3_.
import math as _b3_math


def _b3_rod(d, w=3.0, col="#B7C1D3", lit=True):
    """An inked steel rod / cable / chain along a path (solid colour, so straight lines render)."""
    out = (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 2.6:.2f}" stroke-linecap="round" stroke-linejoin="round"/>'
           f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w:.2f}" stroke-linecap="round" stroke-linejoin="round"/>')
    if lit:
        out += f'<path d="{d}" fill="none" stroke="#F2F5FA" stroke-width="{max(0.8, w * 0.35):.2f}" stroke-linecap="round" stroke-linejoin="round" opacity="0.7"/>'
    return out


def _b3_band(d, w=6.0, col="ACC", o=1.0):
    """A thick painted stroke (cable, trail) in a flat colour with an ink edge."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 3:.2f}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w:.2f}" stroke-linecap="round" stroke-linejoin="round" opacity="{o}"/>')


def _b3_streak(x, y, ln, h=6, mat="url(#P)"):
    return ink(f'<rect x="{x}" y="{y - h / 2}" width="{ln}" height="{h}" rx="{h / 2}"/>', mat, 2.4)


def _b3_disc(cx, cy, rx, ry, mat="url(#Pd)", w=3):
    """A painted ground disc seen at an angle, inked, with an accent rim on its front edge."""
    return (ink(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}"/>', mat, w)
            + rim(f"M{cx - rx + 3},{cy + 2} Q{cx},{cy + ry * 2 - 1} {cx + rx - 3},{cy + 2}", 2, 0.6)
            + spec(f"M{cx - rx + 6},{cy - 3} Q{cx - rx * 0.4},{cy - ry + 1} {cx},{cy - ry + 1}", 1.4, 0.45))


def _b3_pt(cx, cy, r, deg):
    a = _b3_math.radians(deg)
    return cx + r * _b3_math.cos(a), cy + r * _b3_math.sin(a)


def _b3_arrowhead(x, y, deg, s=1.0, mat="url(#P)"):
    return T(ink('<path d="M76,64 L56,52 L60,64 L56,76 Z"/>', mat, 2.6), x - 64, y - 64, deg, s)


def _b3_pan(x, y, rx=14, fill="url(#M)"):
    """A shallow balance pan hung from (x, y - 22) by three steel chains."""
    return (_b3_rod(f"M{x},{y - 22} L{x - rx + 2},{y} M{x},{y - 22} L{x + rx - 2},{y} M{x},{y - 22} L{x},{y}", 1.6, lit=False)
            + ink(f'<path d="M{x - rx},{y} L{x + rx},{y} Q{x + rx - 2},{y + 11} {x},{y + 11} Q{x - rx + 2},{y + 11} {x - rx},{y} Z"/>', fill, 3)
            + spec(f"M{x - rx + 4},{y + 3} Q{x - rx + 6},{y + 8} {x - 3},{y + 8}", 1.4, 0.6)
            + ink(f'<circle cx="{x}" cy="{y - 23}" r="3"/>', "url(#M)", 2))


# ---------------------------------------------------------------- Equinox (balance-sworn duelist)
def _b3_eq_sword_beam():
    # A sword laid flat as a balance beam (tip left, hilt right), drawn level around (64, 50).
    return (two_tone("M22,50 L32,45 L84,45 L84,55 L32,55 Z", "url(#M)", 3, 50, True)
            + spec("M33,47.5 L82,47.5", 1.4, 0.85)
            + ink('<rect x="84" y="38" width="8" height="24" rx="3"/>', "url(#Md)", 2.8)
            + ink('<rect x="92" y="46" width="14" height="8" rx="2"/>', "url(#P)", 2.6)
            + ink('<circle cx="109" cy="50" r="4"/>', "url(#M)", 2.2))


V2["equinox_passive"] = (
    # Equal Measure: two health gauges side by side, his own low and the target's high; the gap
    # between their levels is bracketed in light and turned into a blade's bonus.
    ''.join(ink(f'<rect x="{x}" y="22" width="22" height="80" rx="6"/>', "url(#Md)", 3) for x in (24, 76))
    + '<rect x="28" y="78" width="14" height="20" rx="3" fill="url(#P)"/>'
    + '<rect x="80" y="34" width="14" height="64" rx="3" fill="url(#P)"/>'
    + spec("M30,80 L30,96", 1.4, 0.6) + spec("M82,36 L82,96", 1.4, 0.6)
    + ''.join(lines(f"M{x},{y} L{x + 8},{y}", 1.4, 0.55) for x in (24, 90) for y in (42, 58, 74, 90))
    + zap("M48,78 L56,78 L56,34 L48,34 M56,56 L66,56", 2.0, 5)
    + glow('<path d="M60,50 L70,56 L60,62 Z" fill="#FFFFFF"/>'))

V2["equinox_q"] = (
    # Balance Cut: a wide 100-degree sweep, the sword riding the crescent it cuts; heals him when he's lower.
    ink('<path d="M18,78 A50,50 0 0 1 108,72 A110,110 0 0 0 18,78 Z"/>', "url(#Pe)", 3)
    + rim("M24,76 A80,80 0 0 1 104,72", 2, 0.5)
    + zap("M18,78 A50,50 0 0 1 108,72", 2.0, 5)
    + T(blade("broad"), -10, 6, 48, 0.74)
    + sym("plus", 26, 26, 0.6))

V2["equinox_w"] = (
    # Parry: his blade braced upright catches an enemy blade at the spark, and the blow is turned back.
    T(blade("broad"), -12, 8, 18, 0.8)
    + T(blade("serrated", mat="url(#Md)", grip="url(#Md)", guard="spike"), 21, -24, -135, 0.6)
    + zap("M64,74 Q86,88 106,62", 2.2, 5.5)
    + glow('<path d="M106,62 L94,62 L102,72 Z" fill="#FFFFFF" stroke="ACC" stroke-width="2" stroke-linejoin="round"/>')
    + F('<path d="M58,48 L61,57 L70,58 L62,62 L64,71 L57,64 L49,67 L53,59 L47,52 L55,54 Z"/>'))


# Polish pass helpers: equinox_e
_B3_STEP = "M34,22 L58,18 L68,56 L94,62 Q110,66 108,80 L42,80 Q38,60 34,22 Z"
_B3_SOLE = "M38,78 L110,78 Q112,88 104,90 L42,90 Q36,86 38,78 Z"


V2["equinox_e"] = (
    # Step: a duelist's lunging step forward, two afterimages of the boot peeling off behind it.
    ''.join(G(f'<path d="{_B3_STEP}" fill="ACC" stroke="ACC" stroke-width="3" stroke-linejoin="round" opacity="{o}"/>'
              f'<path d="{_B3_SOLE}" fill="ACC" stroke="ACC" stroke-width="3" stroke-linejoin="round" opacity="{o}"/>',
              f"translate({dx},6) rotate(-10 72 80) scale(0.78)") for dx, o in ((-6, 0.2), (8, 0.42)))
    + G(two_tone(_B3_STEP, "url(#P)", 3.6, 66)
        + ink(f'<path d="{_B3_SOLE}"/>', "url(#Md)", 3.2)
        + ink('<path d="M32,16 L60,12 L62,24 L34,28 Z"/>', "url(#M)", 3)
        + spec("M38,30 Q41,56 44,74", 2, 0.7) + spec("M70,60 L92,65", 1.6, 0.6)
        + rim("M60,30 L67,54", 2, 0.55)
        + zap("M44,52 L54,50", 2.2, 5) + lamp(56, 70, 3.4), "translate(30,2) rotate(-10 72 80) scale(0.78)")
    + _b3_streak(14, 40, 16, 6) + _b3_streak(14, 56, 10, 6) + _b3_streak(14, 72, 16, 6))

V2["equinox_r"] = (
    # Even Scales: a tall upright scale held dead level, two equal weights in its pans.
    ink('<path d="M38,108 L90,108 L84,98 L44,98 Z"/>', "url(#Md)", 3)
    + two_tone("M58,98 L60,34 L68,34 L70,98 Z", "url(#M)", 3, 64)
    + spec("M61,94 L62,38", 1.4, 0.7)
    + ink('<rect x="18" y="30" width="92" height="9" rx="4"/>', "url(#P)", 3)
    + spec("M22,32.5 L106,32.5", 1.4, 0.7)
    + _b3_pan(28, 66, 15) + _b3_pan(100, 66, 15)
    + ink('<path d="M64,14 L74,30 L64,40 L54,30 Z"/>', "url(#P)", 3)
    + lamp(64, 28, 3.5)
    + lamp(28, 62, 4.5) + lamp(100, 62, 4.5)
    + zap("M40,52 L88,52", 1.6, 4))


# ---------------------------------------------------------------- Ferrite (iron hull, magnetism)
def _b3_magnet(mat="url(#P)"):
    # A heavy horseshoe magnet, poles up, steel pole caps; drawn around (64, 60).
    d = "M34,40 L34,66 A30,30 0 0 0 94,66 L94,40 L76,40 L76,66 A12,12 0 0 1 52,66 L52,40 Z"
    return (two_tone(d, mat, 3.4, 64)
            + ink('<rect x="32" y="28" width="22" height="14" rx="3"/><rect x="74" y="28" width="22" height="14" rx="3"/>', "url(#M)", 3)
            + spec("M37,46 L37,66 Q38,84 52,92", 1.8, 0.7) + spec("M35,31 L51,31", 1.4, 0.7)
            + rim("M91,48 L91,68 Q90,86 76,94", 2, 0.55))


def _b3_ore(x, y, s=1.0):
    # A chunk of iron ore: dark faceted rock with a copper vein.
    return T(two_tone("M44,46 L62,34 L84,40 L92,60 L82,82 L58,88 L40,72 Z", "url(#Md)", 3.2, 66)
             + ink('<path d="M50,52 L62,42 L70,52 L60,62 Z"/><path d="M72,66 L82,58 L84,70 Z"/>', "url(#C)", 2)
             + lines("M62,42 L60,62 L58,88 M60,62 L82,82", 1.4, 0.5)
             + spec("M46,50 L61,38 L82,43", 1.8, 0.75), x, y, 0, s)


V2["ferrite_passive"] = (
    # Ferrous Skin: the iron magnet at his core, armor plates snapping onto it from every side.
    T(_b3_magnet(), 0, 8, 0, 0.92)
    + zap("M42,30 Q64,10 86,30", 2, 5)
    + ''.join(T(ink('<path d="M52,54 L64,48 L76,54 L76,70 L64,76 L52,70 Z"/>', "url(#M)", 2.8)
                + spec("M55,56 L64,51", 1.4, 0.7), x, y, r, 0.62) for x, y, r in ((-44, -6, -12), (44, -6, 12), (-40, 34, 0), (40, 34, 0)))
    + zap("M30,60 L38,62 M98,60 L90,62 M32,98 L40,94 M96,98 L88,94", 1.6, 4))

V2["ferrite_q"] = (
    # Ore Throw: a chunk of iron ore hurled forward, magnetized (sparks crackling on it).
    _b3_streak(14, 46, 26) + _b3_streak(20, 62, 30) + _b3_streak(14, 78, 20)
    + _b3_ore(10, -4, 0.9)
    + zap("M70,30 L78,24 L80,30 L90,22", 1.6, 4)
    + zap("M100,52 L108,46", 1.6, 4))

V2["ferrite_w"] = (
    # Polarity Shield: a round iron shield split into two poles, ore chips bouncing off it.
    two_tone("M64,18 A40,40 0 1 1 63.9,18 Z", "url(#P)", 3.4, 64)
    + ink('<path d="M28,58 L100,58 L100,62 Q64,66 28,62 Z"/>', "url(#Md)", 0)
    + ink('<path d="M64,58 A40,40 0 0 1 24,58 Z" transform="rotate(180 64 58)"/>', "url(#Md)", 0)
    + '<path d="M24,58 A40,40 0 0 0 104,58 Z" fill="#151A28" opacity="0.45"/>'
    + '<circle cx="64" cy="58" r="40" fill="none" stroke="#05070D" stroke-width="3.4"/>'
    + ink('<circle cx="64" cy="58" r="13"/>', "url(#M)", 3)
    + zap("M24,58 L51,58 M77,58 L104,58", 2, 5)
    + spec("M30,44 A36,36 0 0 1 56,22", 2, 0.75)
    + glow('<path d="M58,38 L70,38 M64,32 L64,44" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round"/>'
           '<path d="M58,80 L70,80" stroke="#FFFFFF" stroke-width="3" stroke-linecap="round"/>')
    + zap("M16,40 Q10,58 16,76 M112,40 Q118,58 112,76", 2, 5))

V2["ferrite_e"] = (
    # Rail Slide: Ferrite's iron sled riding a magnetic rail up to his marked target, sparks under it.
    ''.join(ink(f'<path d="M{x},{y} L{x + 10},{y + 14} L{x + 16},{y + 10} L{x + 6},{y - 4} Z"/>', "url(#Md)", 2.4) for x, y in ((16, 92), (38, 76), (82, 44)))
    + _b3_rod("M14,94 L106,26", 5) + _b3_rod("M26,110 L114,46", 5)
    + T(two_tone("M40,50 L84,50 L92,62 L84,78 L40,78 L34,64 Z", "url(#P)", 3.4, 64, True)
        + ink('<rect x="44" y="40" width="30" height="12" rx="3"/>', "url(#M)", 2.8)
        + spec("M38,62 L42,53 L82,53", 1.6, 0.7) + rivets([(48, 70), (76, 70)]), 0, -6, -36, 0.95)
    + zap("M40,84 L30,90 M50,78 L44,88 M30,92 L22,96", 1.6, 4)
    + sym("ring", 102, 22, 0.55))

V2["ferrite_r"] = (
    # Slam: an iron fist driven knuckles-first into the deck, cracks and a shock ring bursting out.
    _b3_disc(60, 92, 44, 11)
    + lines("M22,92 L32,90 L38,96 M86,96 L94,90 L102,90 M60,102 L58,96", 2.4, 0.85)
    + zap("M18,92 A42,10 0 0 0 102,92", 2.2, 6)
    + ink('<rect x="40" y="12" width="44" height="14" rx="3"/>', "url(#Md)", 3)
    + rivets([(46, 19), (62, 19), (78, 19)], 1.8)
    + two_tone("M36,26 L88,26 L92,64 L32,64 Z", "url(#P)", 3.4, 62)
    + ink('<path d="M34,36 Q18,44 22,64 L34,70 L38,56 Z"/>', "url(#P)", 3)
    + ''.join(ink(f'<rect x="{x}" y="60" width="14" height="28" rx="5"/>', "url(#M)", 2.8) + spec(f"M{x + 4},64 L{x + 4},80", 1.4, 0.7)
              for x in (33, 47, 61, 75))
    + spec("M40,30 L84,30", 1.8, 0.75) + spec("M24,62 Q22,48 32,40", 1.6, 0.6)
    + rim("M88,32 L91,60", 2, 0.55)
    + zap("M16,22 L16,46 M108,22 L108,46", 2, 5)
    + lamp(62, 44, 4))


# ---------------------------------------------------------------- Flashpoint (reactor technician)
V2["flashpoint_passive"] = (
    # Residual Heat: an enemy's armor plate still glowing where an ability scorched it, embers rising.
    two_tone("M30,28 L98,28 L104,50 L96,100 L64,112 L32,100 L24,50 Z", "url(#M)", 3.4, 64)
    + lines("M30,50 L98,50 M36,92 L92,92", 2, 0.55)
    + rivets([(34, 36), (94, 36), (36, 96), (92, 96)])
    + spec("M33,31 L95,31", 1.6, 0.7)
    + glow('<path d="M64,48 Q78,56 76,72 Q74,86 62,88 Q48,86 48,72 Q48,60 56,56 Q56,64 62,66 Q68,58 64,48 Z" fill="ACC" opacity="0.6"/>'
           '<path d="M64,60 Q70,66 69,74 Q68,82 62,82 Q55,81 55,74 Q56,68 60,66 Q61,70 64,70 Q66,66 64,60 Z" fill="#FFFFFF"/>')
    + '<path d="M44,72 Q40,84 50,92 M82,68 Q88,80 78,92" fill="none" stroke="#2A1408" stroke-width="3" opacity="0.6" stroke-linecap="round"/>'
    + glow('<circle cx="40" cy="22" r="2.6" fill="#FFF"/><circle cx="84" cy="18" r="2.2" fill="#FFF"/><circle cx="62" cy="16" r="1.8" fill="ACC"/>'))

V2["flashpoint_q"] = (
    # Vent Flare: a reactor vent hatch on the ground blows a column of flame out of its grate.
    _b3_disc(56, 84, 40, 11)
    + ink('<ellipse cx="56" cy="82" rx="24" ry="7"/>', "url(#M)", 3)
    + lines("M40,80 L72,80 M38,84 L74,84", 2, 0.8)
    + glow('<path d="M56,80 Q30,62 40,40 Q46,52 50,46 Q46,28 60,14 Q60,32 68,36 Q72,26 76,24 Q86,48 72,66 Q66,76 56,80 Z" fill="ACC" opacity="0.55"/>'
           '<path d="M56,78 Q40,64 46,48 Q52,58 56,54 Q54,40 62,30 Q62,46 70,50 Q76,62 66,72 Q62,76 56,78 Z" fill="url(#E)"/>')
    + ink('<path d="M24,98 L32,92 M88,98 L80,92" fill="none"/>', "none", 0))

V2["flashpoint_w"] = (
    # Plasma Bolt: a white-hot plasma slug held in a steel sabot ring, streaking forward.
    _b3_streak(14, 48, 30) + _b3_streak(18, 64, 36) + _b3_streak(14, 80, 26)
    + ink('<path d="M50,44 L74,36 L74,92 L50,84 Z"/>', "url(#Md)", 3)
    + glow('<circle cx="82" cy="64" r="22" fill="ACC" opacity="0.5"/><circle cx="82" cy="64" r="17" fill="url(#E)"/>')
    + ink('<path d="M64,40 L72,36 L72,92 L64,88 Z"/>', "url(#M)", 2.8)
    + ink('<rect x="44" y="50" width="12" height="28" rx="3"/>', "url(#P)", 2.8)
    + spec("M66,44 L66,84", 1.4, 0.7) + spec("M46,53 L46,74", 1.4, 0.6))

V2["flashpoint_e"] = (
    # Heat Shield: a ceramic-tiled heat shield, its lower rim glowing from the heat it soaks up.
    plate("heater", "url(#W)")
    + lines("M30,46 L98,46 M30,66 L96,66 M36,86 L92,86 M50,28 L48,46 M78,28 L80,46 M64,46 L64,66 M46,66 L48,86 M82,66 L80,86 M64,86 L64,106", 2, 0.5)
    + zap("M30,72 Q36,98 64,110 Q92,98 98,72", 2.2, 5.5)
    + sym("flame", 64, 56, 0.9))

V2["flashpoint_r"] = (
    # Core Meltdown: the reactor core canister splitting open, its light bursting out in a stunning blast.
    _b3_disc(58, 94, 42, 9)
    + T(cell(body="url(#P)", sy="bolt"), -6, -4, 0, 0.8)
    + glow('<path d="M50,40 L58,52 L52,58 L60,70" fill="none" stroke="ACC" stroke-width="6" opacity="0.6" stroke-linejoin="round"/>'
           '<path d="M50,40 L58,52 L52,58 L60,70" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linejoin="round"/>')
    + zap("M24,34 L14,26 M92,34 L104,24 M20,62 L12,62 M96,62 L108,62 M30,18 L26,12 M86,18 L90,12", 2, 5))


# ---------------------------------------------------------------- Geyser (the ice moon)
def _b3_puff(x, y, r=8, mat="url(#W)"):
    """A chunky steam cloud: overlapping lobes with one ink outline round the whole cloud."""
    lobes = ((x - r * 0.9, y + r * 0.15, r * 0.7), (x, y - r * 0.25, r), (x + r * 0.95, y + r * 0.2, r * 0.68), (x + r * 0.1, y + r * 0.45, r * 0.75))
    c = ''.join(f'<circle cx="{a:.1f}" cy="{b:.1f}" r="{rr:.1f}"/>' for a, b, rr in lobes)
    return (f'<g fill="{INK}" stroke="{INK}" stroke-width="5.2">{c}</g><g fill="{mat}">{c}</g>'
            + spec(f"M{x - r * 1.2:.1f},{y:.1f} A{r * 0.7:.1f},{r * 0.7:.1f} 0 0 1 {x - r * 0.4:.1f},{y - r * 0.8:.1f} A{r * 0.9:.1f},{r * 0.9:.1f} 0 0 1 {x + r * 0.4:.1f},{y - r * 1.05:.1f}", 1.5, 0.8))


V2["geyser_passive"] = (
    # Thin Crust: a plate of ice crust split by cracks, its slabs heaving up as the eruption breaks through.
    ink('<ellipse cx="64" cy="78" rx="48" ry="20"/>', "url(#Gl)", 3)
    + lines("M64,78 L28,70 M64,78 L44,94 M64,78 L92,94 M64,78 L102,70 M64,78 L70,60", 2.6, 0.9)
    + two_tone("M24,64 L44,52 L58,70 L36,80 Z", "url(#W)", 3, 44)
    + two_tone("M74,70 L92,50 L106,62 L96,80 Z", "url(#W)", 3, 92)
    + spec("M27,64 L44,55", 1.4, 0.8) + spec("M77,70 L92,53", 1.4, 0.8)
    + zap("M64,76 L60,60 L66,50 L62,38", 2.2, 5.5)
    + glow('<ellipse cx="64" cy="78" rx="9" ry="4" fill="url(#E)"/>')
    + _b3_puff(62, 28, 10))

V2["geyser_q"] = (
    # Crackline: a jagged crack splitting a long strip of ice, steam venting along it.
    ink('<path d="M14,98 L40,108 L114,40 L98,30 Z"/>', "url(#Gl)", 3)
    + spec("M18,97 L97,33", 1.4, 0.6)
    + ink('<path d="M24,102 L36,96 L44,88 L56,84 L62,74 L74,70 L80,60 L92,54 L104,40 L100,38 L88,50 L76,56 L70,66 L58,70 L52,80 L40,84 L32,92 L22,98 Z"/>', "#0A0E18", 2)
    + zap("M28,98 L40,90 L54,82 L66,72 L78,64 L90,52 L102,40", 2, 5)
    + _b3_puff(38, 70, 10) + _b3_puff(70, 46, 10) + _b3_puff(98, 22, 7))

V2["geyser_w"] = (
    # Steam Mantle: a domed shell of frost over the ground, a ring of scalding steam wrapped round it.
    _b3_disc(62, 88, 46, 11)
    + ink('<path d="M24,86 Q24,30 62,28 Q100,30 100,86 Q62,96 24,86 Z"/>', "url(#Gl)", 3.4)
    + lines("M44,40 L52,58 L46,72 M80,40 L72,60 L82,76 M62,30 L62,50", 1.8, 0.6, "#FFFFFF")
    + spec("M30,72 Q30,40 54,32", 2.4, 0.8) + rim("M94,52 Q98,66 96,80", 2, 0.6)
    + _b3_puff(24, 86, 9) + _b3_puff(50, 96, 8) + _b3_puff(82, 92, 8) + _b3_puff(100, 74, 7)
    + sym("snow", 62, 56, 0.8))

V2["geyser_e"] = (
    # Blowhole: a jet of steam punches up out of a vent, Geyser's crawler riding the top of it.
    _b3_disc(56, 92, 32, 8, "#0A0E18")
    + ink('<path d="M46,92 Q42,66 50,46 L62,46 Q70,66 66,92 Z"/>', "url(#W)", 3)
    + glow('<path d="M52,88 Q50,68 54,50 L58,50 Q62,68 60,88 Z" fill="url(#E)" opacity="0.85"/>')
    + _b3_puff(38, 66, 8) + _b3_puff(74, 74, 7) + _b3_puff(56, 46, 10)
    + T(ink('<path d="M44,36 L36,48 M84,36 L92,48 M52,40 L48,52 M76,40 L80,52" fill="none"/>', "none", 4.5)
        + _b3_rod("M44,36 L36,48 M84,36 L92,48 M52,40 L48,52 M76,40 L80,52", 2.4, lit=False)
        + two_tone("M40,38 Q40,16 64,14 Q88,16 88,38 Z", "url(#P)", 3.2, 64)
        + ink('<rect x="54" y="22" width="20" height="8" rx="4"/>', "#0A0E18", 2) + lamp(64, 26, 2.6)
        + spec("M44,34 Q44,22 58,18", 1.6, 0.75), -8, 2, 0, 0.82)
    + zap("M94,30 L94,56 M104,38 L104,60", 1.8, 4.5))

V2["geyser_r"] = (
    # Cryovolcano: an ice cone erupting from its crater, frost rings rolling out over the ground.
    _b3_disc(60, 92, 48, 12)
    + zap("M20,92 A40,9 0 0 0 100,92", 1.6, 4) + zap("M32,92 A28,6 0 0 0 88,92", 1.4, 3.5)
    + two_tone("M26,92 L50,40 L70,40 L94,92 Q60,100 26,92 Z", "url(#Gl)", 3.4, 60)
    + ink('<path d="M44,54 L50,40 L70,40 L76,54 L68,50 L62,56 L56,50 Z"/>', "url(#W)", 2.6)
    + spec("M30,88 L50,44", 1.8, 0.75)
    + glow('<path d="M50,40 Q40,26 46,14 L56,24 L60,10 L66,24 L76,12 Q80,28 70,40 Z" fill="ACC" opacity="0.55"/>'
           '<path d="M53,40 Q48,30 52,22 L58,28 L62,18 L66,28 L72,22 Q74,32 67,40 Z" fill="url(#E)"/>')
    + ink('<path d="M24,26 L30,20 L34,28 Z"/><path d="M92,20 L100,16 L98,26 Z"/><path d="M84,36 L90,34 L88,40 Z"/>', "url(#Gl)", 2))


# ---------------------------------------------------------------- Glass (phase-knife thrower)
def _b3_gknife(edge=True):
    # A glass throwing knife, point up around (64, 64): tinted glass blade, steel ring grip.
    d = "M64,14 L76,44 L72,82 L56,82 L52,44 Z"
    c = uid("b3")
    return (ink(f'<path d="{d}"/>', "url(#Gl)", 3.2)
            + f'<clipPath id="{c}"><path d="{d}"/></clipPath><g clip-path="url(#{c})"><rect x="64" y="0" width="30" height="100" fill="#0A0E18" opacity="0.35"/></g>'
            + f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>'
            + lines("M64,18 L64,80", 1.4, 0.5, "#FFFFFF") + spec("M55,46 L62,22", 2, 0.85)
            + ink('<rect x="50" y="82" width="28" height="7" rx="3"/>', "url(#M)", 2.6)
            + ink('<rect x="59" y="89" width="10" height="14" rx="2"/>', "url(#P)", 2.6)
            + f'<circle cx="64" cy="108" r="5" fill="none" stroke="{INK}" stroke-width="5.5"/><circle cx="64" cy="108" r="5" fill="none" stroke="#B7C1D3" stroke-width="2.6"/>'
            + (zap("M74,44 L70,80", 1.4, 3.5) if edge else ""))


V2["glass_passive"] = (
    # Refraction: a glass prism splitting one beam into three, each a cooldown cut short.
    zap("M14,74 L46,62", 2.4, 6)
    + T(crystal(shape="prism", core=False), 0, -2, 0, 0.72)
    + zap("M78,56 L112,40 M80,64 L114,64 M78,72 L110,88", 2.2, 5.5))

V2["glass_q"] = (
    # Phase Knife: a glass knife thrown flat and fast, phase streaks trailing behind it.
    T(_b3_gknife(), 0, -2, 80, 0.86)
    + zap("M14,70 L30,68 M16,84 L40,80 M24,98 L50,92", 1.8, 4.5))

V2["glass_w"] = (
    # Slipstream: Glass slips forward as a glass arrowhead, a slipstream of wind ribbons peeling off behind.
    _b3_band("M14,44 Q34,44 48,54", 6, "ACC", 0.8) + _b3_band("M14,84 Q34,84 48,74", 6, "ACC", 0.8)
    + _b3_band("M14,64 L50,64", 7, "ACC", 0.8)
    + zap("M16,64 L46,64", 1.4, 3.5)
    + ink('<path d="M44,30 L108,64 L44,98 L60,64 Z"/>', "url(#Gl)", 3.4)
    + f'<path d="M60,64 L108,64 L44,98 Z" fill="#0A0E18" opacity="0.35"/>'
    + lines("M60,64 L108,64", 1.4, 0.6, "#FFFFFF")
    + ink('<path d="M44,30 L108,64 L44,98 L60,64 Z" fill="none"/>', "none", 3.4)
    + spec("M50,36 L96,60", 2, 0.85)
    + glow('<path d="M64,64 L80,58 L80,70 Z" fill="url(#E)"/>'))

V2["glass_e"] = (
    # Shatter: a pane bursts around her, glass shards flying out in a ring over the ground.
    _b3_disc(60, 84, 46, 12)
    + ''.join(T(ink('<path d="M64,40 L72,62 L64,72 L56,58 Z"/>', "url(#Gl)", 2.8) + spec("M58,58 L63,46", 1.4, 0.8), x, y, r, 0.9)
              for x, y, r in ((-36, -6, -70), (34, -8, 70), (-22, -28, -30), (18, -34, 20), (-6, -38, -4), (-40, 16, -110), (30, 14, 110)))
    + glow('<path d="M60,58 L64,50 L68,58 L76,60 L68,64 L64,72 L60,64 L52,60 Z" fill="url(#E)"/>')
    + zap("M40,48 L30,40 M80,48 L90,40 M60,40 L60,30", 1.6, 4))

V2["glass_r"] = (
    # Thousand Edges: a wide wall of glass knives flung forward together.
    ''.join(T(_b3_gknife(i == 2), x, y, 90, 0.5) for i, (x, y) in enumerate(((-6, -42), (6, -22), (16, -2), (6, 18), (-6, 38))))
    + zap("M14,22 L30,22 M14,42 L42,42 M14,62 L50,62 M14,82 L42,82 M14,102 L30,102", 1.6, 4))


# ---------------------------------------------------------------- Goobler (debris field wrangler)
def _b3_probe(core=True, eye=True):
    # The Pickler: a round star-probe with a steel equator band and four swept-back antennae, around (64, 64), r 22.
    out = _b3_rod("M50,50 L28,24 M78,50 L100,24 M48,76 L22,96 M80,76 L106,96", 3, lit=True)
    out += ink('<circle cx="28" cy="24" r="3.5"/><circle cx="100" cy="24" r="3.5"/><circle cx="22" cy="96" r="3.5"/><circle cx="106" cy="96" r="3.5"/>', "url(#M)", 2)
    out += two_tone("M64,42 A22,22 0 1 1 63.9,42 Z", "url(#P)", 3.4, 64)
    out += ink('<path d="M42,62 Q64,70 86,62 L86,68 Q64,76 42,68 Z"/>', "url(#M)", 2.4)
    out += spec("M47,56 A18,18 0 0 1 60,45", 2, 0.8) + rim("M82,70 A19,19 0 0 1 70,83", 2, 0.55)
    if eye:
        out += lamp(64, 56, 4.5 if core else 3)
    return out


def _b3_reticle(x, y, r=14):
    return (f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{INK}" stroke-width="8"/>'
            f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="#B7C1D3" stroke-width="4"/>'
            + ink(f'<path d="M{x - r - 6},{y - 2.5} L{x - r + 5},{y - 2.5} L{x - r + 5},{y + 2.5} L{x - r - 6},{y + 2.5} Z M{x + r - 5},{y - 2.5} L{x + r + 6},{y - 2.5} L{x + r + 6},{y + 2.5} L{x + r - 5},{y + 2.5} Z'
                  f' M{x - 2.5},{y - r - 6} L{x + 2.5},{y - r - 6} L{x + 2.5},{y - r + 5} L{x - 2.5},{y - r + 5} Z M{x - 2.5},{y + r - 5} L{x + 2.5},{y + r - 5} L{x + 2.5},{y + r + 6} L{x - 2.5},{y + r + 6} Z"/>', "url(#M)", 2))


V2["goobler_passive"] = (
    # Binary Lock: Goobler's fist and the Pickler both strike one target, locking it for a bonus blow.
    zap("M40,38 L66,60 M44,90 L66,70", 2, 5)
    + _b3_reticle(76, 64, 16)
    + lamp(76, 64, 5)
    + T(_b3_probe(eye=True), -32, -30, 0, 0.5)
    + T(gauntlet(), -32, 28, 90, 0.42))

V2["goobler_q"] = (
    # Intercept Course: the Pickler launched at a marked target, streaking in on it.
    _b3_streak(14, 50, 22) + _b3_streak(14, 66, 30) + _b3_streak(14, 82, 20)
    + T(_b3_probe(), -6, 2, -90, 0.72)
    + _b3_reticle(98, 30, 10)
    + zap("M70,44 L88,36", 1.6, 4))

V2["goobler_w"] = (
    # Solar Flare: the Pickler's core flares up, painted flame tongues licking out round it.
    ''.join(T(ink('<path d="M58,40 Q64,16 70,40 Z"/>', "url(#Pe)", 2.6), 0, 0, a, 1.0) for a in range(0, 360, 45))
    + T(_b3_probe(eye=False), 0, 0, 45, 0.92)
    + glow('<circle cx="64" cy="64" r="15" fill="ACC" opacity="0.5"/><circle cx="64" cy="64" r="11" fill="url(#E)"/>'))

V2["goobler_e"] = (
    # Docking Burn: the Pickler docks home onto Goobler's shield, the shield shared between them.
    plate("heater", "url(#P)")
    + ink('<circle cx="64" cy="62" r="14"/>', "url(#Md)", 3)
    + T(_b3_probe(), 0, -2, 0, 0.5)
    + zap("M100,20 Q112,40 98,56", 2, 5)
    + glow('<path d="M98,56 L92,46 L104,48 Z" fill="#FFFFFF" stroke="ACC" stroke-width="2" stroke-linejoin="round"/>'))

V2["goobler_r"] = (
    # Red Giant: the Pickler swells huge, its swelling pushing outward in rings that stun.
    zap("M16,60 A46,46 0 0 1 60,16 M112,60 A46,46 0 0 0 68,16", 1.8, 4.5)
    + '<g opacity="0.4">' + T(ink('<circle cx="64" cy="64" r="22"/>', "none", 2.4), 0, -6, 0, 0.6) + '</g>'
    + T(_b3_probe(), 0, -6, 0, 0.98)
    + glow('<path d="M60,82 L64,74 L68,82 L76,84 L68,88 L64,96 L60,88 L52,84 Z" fill="#FFFFFF" transform="translate(0,-8)"/>'))


# ---------------------------------------------------------------- Gyre (the eye, storm warden)
def _b3_swirl(cx, cy, rx, ry, turns=((1.0, 0, 200), (0.72, 120, 320), (0.46, 240, 440)), w=7, mat="url(#P)"):
    """Painted spiral wind bands: each band an elliptical arc (radius share, start deg, end deg)."""
    out = ""
    for k, a0, a1 in turns:
        pts = [_b3_pt(0, 0, 1, a) for a in range(a0, a1 + 1, 10)]
        d = "M" + " L".join(f"{cx + rx * k * x:.1f},{cy + ry * k * y:.1f}" for x, y in pts)
        out += _b3_band(d, w, mat)
    return out


V2["gyre_passive"] = (
    # Pressure Front: a weather-front wall of pressure teeth, a dashing enemy chevron slowed against it.
    ink('<path d="M24,22 Q60,52 52,106 L66,106 Q74,50 38,14 Z"/>', "url(#P)", 3.2)
    + ''.join(T(ink('<path d="M54,54 L80,64 L54,74 Z"/>', "url(#P)", 2.8), x, y, r, 1.0)
              for x, y, r in ((-22, -38, -40), (-6, -16, -20), (2, 10, 0), (0, 34, 10)))
    + spec("M30,22 Q58,46 56,90", 1.6, 0.65)
    + ink('<path d="M84,44 L104,64 L84,84 L92,64 Z"/>', "url(#Md)", 3) + ink('<path d="M100,44 L118,64 L100,84" fill="none"/>', "none", 0)
    + zap("M96,46 L112,64 L96,82", 2, 5)
    + sym("snow", 96, 28, 0.55))

V2["gyre_q"] = (
    # Squall: a storm turbine blasts a cone of gale forward, knocking a target back.
    ink('<path d="M14,50 L38,42 L38,86 L14,78 Z"/>', "url(#Md)", 3)
    + two_tone("M34,40 L52,34 L52,94 L34,88 Z", "url(#P)", 3.2, 64, True)
    + spec("M37,44 L49,40", 1.4, 0.7)
    + _b3_band("M58,48 Q76,38 100,34", 6, "url(#Pe)") + _b3_band("M58,64 Q80,62 106,58", 7, "url(#Pe)") + _b3_band("M58,80 Q76,86 94,84", 6, "url(#Pe)")
    + zap("M60,64 L102,60", 1.4, 3.5)
    + ink('<path d="M100,66 L112,64 L114,76 L104,80 Z"/>', "url(#Md)", 2.6)
    + zap("M102,30 L114,26 M108,52 L116,50", 1.6, 4))


# Polish pass helpers: gyre_w
def _b3_comma(cx, cy, r, a0, a1, th, n=14):
    """A tapered storm band along a circle from a0 (thin tail) to a1 (thick rounded head), degrees."""
    out, inn = [], []
    for i in range(n + 1):
        t = i / n
        a = _b3_math.radians(a0 + (a1 - a0) * t)
        h = th * (0.12 + 0.88 * t ** 0.8) / 2
        out.append(f"{cx + (r + h) * _b3_math.cos(a):.1f},{cy + (r + h) * _b3_math.sin(a):.1f}")
        inn.append(f"{cx + (r - h) * _b3_math.cos(a):.1f},{cy + (r - h) * _b3_math.sin(a):.1f}")
    a = _b3_math.radians(a1)
    tip = f"{cx + r * _b3_math.cos(a) - th * 0.5 * _b3_math.sin(a) * (1 if a1 > a0 else -1):.1f},{cy + r * _b3_math.sin(a) + th * 0.5 * _b3_math.cos(a) * (1 if a1 > a0 else -1):.1f}"
    return "M" + " L".join(out) + f" Q{tip} " + " L".join(reversed(inn)) + " Z"


V2["gyre_w"] = (
    # Storm Wall: a ring of storm bands whirling round an ally, shoving enemies back out of it.
    ''.join(two_tone(_b3_comma(62, 62, 38, a, a + 74, 13), "url(#P)", 3, 80) for a in (-150, -60, 30, 120))
    + ''.join(spec(f"M{62 + 41 * _b3_math.cos(_b3_math.radians(a + 40)):.1f},{62 + 41 * _b3_math.sin(_b3_math.radians(a + 40)):.1f} "
                   f"A41,41 0 0 1 {62 + 41 * _b3_math.cos(_b3_math.radians(a + 66)):.1f},{62 + 41 * _b3_math.sin(_b3_math.radians(a + 66)):.1f}", 1.6, 0.7)
              for a in (-150, -60))
    + two_tone("M42,84 Q42,62 56,60 L68,60 Q82,62 82,84 Z", "url(#M)", 3, 66)
    + ink('<circle cx="62" cy="46" r="11"/>', "url(#M)", 3)
    + spec("M54,44 A8,8 0 0 1 60,37", 1.6, 0.8) + spec("M46,80 Q46,66 56,63", 1.4, 0.6)
    + zap("M14,40 L22,46 M110,40 L102,46 M62,10 L62,18", 2, 5))

V2["gyre_e"] = (
    # Eye of the Storm: Gyre whips across to an ally and wraps you both in one shield, the storm's eye on it.
    zap("M16,96 Q20,60 44,54", 2, 5)
    + plate("heater", "url(#P)")
    + ink('<circle cx="66" cy="60" r="20"/>', "url(#Md)", 3)
    + _b3_swirl(66, 60, 16, 16, ((1.0, 200, 420), (0.55, 20, 240)), 3.5, "url(#Pe)")
    + lamp(66, 60, 4))

V2["gyre_r"] = (
    # Great Red Spot: a huge banded storm oval, enemies caught spinning at its rim.
    ink('<ellipse cx="62" cy="62" rx="48" ry="36"/>', "url(#C)", 3.4)
    + ink('<ellipse cx="60" cy="62" rx="34" ry="24"/>', "url(#P)", 3)
    + ink('<ellipse cx="58" cy="62" rx="18" ry="12"/>', "url(#Pd)", 3)
    + _b3_swirl(60, 62, 40, 30, ((1.0, 200, 330), (0.6, 20, 150)), 4, "url(#Pe)")
    + spec("M20,54 Q28,30 58,26", 2, 0.7) + rim("M104,72 Q96,94 64,98", 2, 0.6)
    + lamp(58, 62, 5)
    + ink('<path d="M100,22 L110,28 L104,36 Z"/><path d="M14,92 L24,88 L24,98 Z"/>', "url(#Md)", 2.6)
    + zap("M96,18 L104,14 M18,104 L26,104", 1.6, 4))


# ---------------------------------------------------------------- Hawser (mooring rigger, weighted cable)
def _b3_rope(d, w=5.0):
    """A braided hawser: inked tan rope with a twisted-strand pattern."""
    return (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w + 3:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="#C9A974" stroke-width="{w:.1f}" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="none" stroke="#6B5230" stroke-width="{w:.1f}" stroke-dasharray="2 4" opacity="0.8"/>'
            f'<path d="{d}" fill="none" stroke="#FFF4DC" stroke-width="{w * 0.25:.1f}" stroke-linecap="round" opacity="0.5" transform="translate(-0.8,-0.8)"/>')


def _b3_weight(x, y, r=12):
    # The tip weight: a banded steel-and-paint ball.
    return (ink(f'<circle cx="{x}" cy="{y}" r="{r}"/>', "url(#P)", 3.2)
            + ink(f'<path d="M{x - r},{y - 3} Q{x},{y + 3} {x + r},{y - 3} L{x + r},{y + 3} Q{x},{y + 9} {x - r},{y + 3} Z"/>', "url(#M)", 2)
            + spec(f"M{x - r * 0.7},{y - r * 0.3} A{r * 0.7},{r * 0.7} 0 0 1 {x - r * 0.1},{y - r * 0.75}", 1.8, 0.8))


V2["hawser_passive"] = (
    # Tip Weight: the cable's weighted tip, its outer meter of reach ringed in light.
    _b3_rope("M16,104 Q22,60 50,58 Q74,56 76,46", 5.5)
    + glow('<circle cx="82" cy="40" r="26" fill="none" stroke="ACC" stroke-width="6" opacity="0.45"/>'
           '<circle cx="82" cy="40" r="26" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="6 5"/>')
    + _b3_weight(82, 40, 15)
    + sym("plus", 40, 86, 0.6))

V2["hawser_q"] = (
    # Whipcrack: the cable lashed out in a wide arc from Hawser's grip, cracking at the tip.
    zap("M30,62 Q44,24 86,20", 1.6, 4.5).replace('opacity="0.5"', 'opacity="0.3"')
    + _b3_rope("M30,94 Q26,52 58,34 Q80,24 96,32", 5.5)
    + ink('<path d="M22,88 L36,84 L42,104 L28,108 Z"/>', "url(#P)", 3) + ink('<rect x="24" y="80" width="16" height="7" rx="2" transform="rotate(-16 32 84)"/>', "url(#M)", 2.4)
    + _b3_weight(98, 34, 9)
    + F('<path d="M108,46 L110,54 L116,56 L110,58 L108,66 L104,59 L98,58 L104,55 Z"/>')
    + zap("M106,22 L112,14 M112,32 L116,30", 1.8, 4.5))

V2["hawser_w"] = (
    # Snag: a barbed cargo hook flung out on its cable, bitten in, the line snapping taut to haul the target back.
    _b3_rope("M14,110 Q24,84 50,70", 6)
    + G('<circle cx="64" cy="20" r="9" fill="none" stroke="#05070D" stroke-width="10"/><circle cx="64" cy="20" r="9" fill="none" stroke="url(#M)" stroke-width="4.5"/>'
        + two_tone("M56,28 L72,28 L73,70 Q73,100 50,100 Q28,100 27,76 L28,56 L18,58 L34,42 L42,58 L42,74 Q44,84 51,84 Q57,84 57,70 Z", "url(#M)", 3.2, 64)
        + ink('<rect x="54" y="36" width="20" height="11" rx="2"/>', "url(#P)", 2.6)
        + spec("M60,50 L60,70", 1.6, 0.75) + spec("M31,78 Q34,94 48,96", 1.4, 0.6),
        "translate(51,67) rotate(-135) scale(0.86) translate(-64,-30)")
    + zap("M100,10 L106,18 M112,26 L104,28 M90,10 L92,16", 2, 5))

V2["hawser_e"] = (
    # Belay: a mooring bollard bolted to the ground, the hawser wrapped round it in a figure eight.
    _b3_disc(60, 92, 42, 10)
    + two_tone("M46,90 L46,50 L74,50 L74,90 Z", "url(#M)", 3.2, 60)
    + two_tone("M34,44 Q34,32 46,32 L74,32 Q86,32 86,44 Q86,52 74,52 L46,52 Q34,52 34,44 Z", "url(#P)", 3.2, 60)
    + spec("M38,40 Q40,35 48,35 L70,35", 1.6, 0.8) + spec("M49,56 L49,86", 1.4, 0.6)
    + _b3_rope("M14,70 Q40,80 60,68 Q80,56 60,62 Q40,68 58,78 Q76,88 96,76", 5)
    + rivets([(42, 92), (78, 92)])
    + lamp(60, 42, 3))

V2["hawser_r"] = (
    # Hard Over: the ship's wheel thrown hard over, flinging two enemies round toward her crew.
    zap("M20,46 A44,44 0 0 1 86,18", 2, 5)
    + glow('<path d="M86,18 L78,12 L80,24 Z" fill="#FFFFFF" stroke="ACC" stroke-width="2" stroke-linejoin="round"/>')
    + _b3_rod("M60,26 L60,98 M24,62 L96,62 M35,37 L85,87 M85,37 L35,87", 4.5)
    + ''.join(ink(f'<circle cx="{x}" cy="{y}" r="4.5"/>', "url(#C)", 2.2) for x, y in ((60, 22), (60, 102), (20, 62), (100, 62), (32, 34), (88, 34), (32, 90)))
    + f'<circle cx="60" cy="62" r="28" fill="none" stroke="{INK}" stroke-width="12"/><circle cx="60" cy="62" r="28" fill="none" stroke="url(#C)" stroke-width="7"/>'
    + spec("M36,50 A26,26 0 0 1 50,38", 1.8, 0.8)
    + ink('<circle cx="60" cy="62" r="9"/>', "url(#P)", 3)
    + T(ink('<path d="M52,54 L64,48 L76,54 L76,70 L64,76 L52,70 Z"/>', "url(#M)", 2.8), 46, -40, 20, 0.6)
    + T(ink('<path d="M52,54 L64,48 L76,54 L76,70 L64,76 L52,70 Z"/>', "url(#M)", 2.8), -46, 36, -20, 0.6)
    + zap("M100,36 L112,26 M14,92 L22,84", 1.6, 4))


# ---------------------------------------------------------------- Hush (static listener, silence assassin)
V2["hush_passive"] = T(
    # Dead Signal: Hush's listening headset, the line between its cups gone flat but for one killing spike.
    f'<path d="M30,70 Q30,22 64,22 Q98,22 98,70" fill="none" stroke="{INK}" stroke-width="13"/>'
    + '<path d="M30,70 Q30,22 64,22 Q98,22 98,70" fill="none" stroke="#B7C1D3" stroke-width="7"/>'
    + spec("M34,58 Q36,30 60,26", 1.8, 0.8)
    + two_tone("M20,62 Q20,56 26,56 L38,56 Q44,56 44,62 L44,92 Q44,98 38,98 L26,98 Q20,98 20,92 Z", "url(#P)", 3.2, 32)
    + two_tone("M84,62 Q84,56 90,56 L102,56 Q108,56 108,62 L108,92 Q108,98 102,98 L90,98 Q84,98 84,92 Z", "url(#P)", 3.2, 96)
    + ink('<rect x="40" y="62" width="6" height="30" rx="2"/><rect x="82" y="62" width="6" height="30" rx="2"/>', "url(#Md)", 2)
    + zap("M48,80 L58,80 L62,62 L66,96 L70,80 L80,80", 2.2, 5.5), -4, -6, 0, 0.88)

V2["hush_q"] = (
    # Feedback Spike: a steel spike shot forward on a screech of jagged feedback.
    zap("M14,74 L22,64 L28,80 L36,58 L42,82 L50,62 L56,72", 2, 5)
    + T(ink('<path d="M64,80 L42,108 L56,104 L64,112 L72,104 L86,108 Z"/>', "url(#P)", 3)
        + two_tone("M64,10 L78,62 L64,96 L50,62 Z", "url(#M)", 3.2, 64)
        + spec("M53,60 L63,20", 1.8, 0.85), 10, -8, 72, 0.8)
    + glow('<circle cx="108" cy="46" r="5" fill="url(#E)"/>'))

V2["hush_w"] = (
    # Dead Air: a speaker cut dead over a zone of silence, enemies in it hushed and slowed.
    _b3_disc(58, 86, 44, 12)
    + two_tone("M30,46 L44,46 L66,28 L66,92 L44,74 L30,74 Z", "url(#P)", 3.4, 60, True)
    + ink('<rect x="22" y="46" width="12" height="28" rx="3"/>', "url(#Md)", 3)
    + spec("M33,49 L44,49 L63,33", 1.6, 0.8)
    + sym("cross", 88, 58, 0.9))

V2["hush_e"] = (
    # Signal Jump: Hush blinks out of one spot and lands striking on the nearest enemy.
    _b3_disc(28, 88, 15, 5, "#0A0E18")
    + glow('<circle cx="28" cy="74" r="10" fill="none" stroke="ACC" stroke-width="5" opacity="0.45"/><circle cx="28" cy="74" r="10" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="4 3"/>')
    + zap("M30,62 Q42,14 72,30", 2, 5).replace('stroke="#FFFFFF" stroke-width="2"', 'stroke="#FFFFFF" stroke-width="2" stroke-dasharray="5 4"')
    + T(blade("kris", guard="spike"), 12, -2, 160, 0.7)
    + F('<path d="M70,82 L74,74 L78,82 L86,84 L78,88 L74,96 L70,88 L62,86 Z"/>')
    + _b3_disc(74, 88, 18, 5))

V2["hush_r"] = (
    # Dropout: Hush dives into a blackout cloud that kills the sight of everyone inside.
    _b3_disc(68, 88, 40, 10, "#0A0E18")
    + _b3_puff(70, 60, 22, "url(#Md)")
    + _b3_puff(56, 78, 12, "url(#Md)")
    + sym("eye", 70, 60, 1.2)
    + zap("M54,48 L86,74", 2.4, 6)
    + _b3_streak(14, 40, 20) + _b3_streak(14, 56, 26) + _b3_streak(14, 72, 18))


# ---------------------------------------------------------------- Ion (signal pirate, static mage)
V2["ion_passive"] = (
    # Static Charge: a copper static dome on its insulator stack, a stunning arc jumping off it.
    ink('<path d="M40,106 L88,106 L82,96 L46,96 Z"/>', "url(#Md)", 3)
    + ''.join(ink(f'<rect x="{52 - i}" y="{y}" width="{24 + 2 * i}" height="8" rx="4"/>', "url(#W)", 2.4) for i, y in ((0, 66), (1, 74), (2, 82), (3, 90)))
    + ink('<circle cx="64" cy="44" r="24"/>', "url(#C)", 3.4)
    + spec("M46,38 A20,20 0 0 1 60,22", 2.2, 0.85) + rim("M84,50 A21,21 0 0 1 70,66", 2, 0.55)
    + zap("M84,32 L96,36 L94,28 L108,26", 2, 5)
    + zap("M42,30 L32,24 L34,32 L20,34", 1.8, 4.5)
    + F('<path d="M108,40 L110,46 L116,47 L111,50 L112,56 L108,52 L103,55 L104,49 L100,46 L106,45 Z"/>'))

V2["ion_q"] = (
    # Arc Pulse: a copper emitter fires a crackling pulse that stuns the first thing it meets.
    ink('<path d="M14,52 L30,46 L30,82 L14,76 Z"/>', "url(#Md)", 3)
    + T(coil(64, 64, 30, 40, 5), -30, 0, 90, 0.9)
    + ink('<path d="M50,58 L58,54 L58,74 L50,70 Z"/>', "url(#M)", 2.6)
    + zap("M60,64 L70,54 L76,70 L86,56 L92,64", 2.2, 5.5)
    + glow('<circle cx="100" cy="62" r="12" fill="ACC" opacity="0.5"/><circle cx="100" cy="62" r="8" fill="url(#E)"/>'))

V2["ion_w"] = (
    # Static Field: a dome of static clamped over a patch of ground, bolts crackling inside it.
    ink('<ellipse cx="62" cy="86" rx="50" ry="15"/>', "url(#Pd)", 3.2)
    + '<ellipse cx="62" cy="86" rx="44" ry="11.5" fill="none" stroke="ACC" stroke-width="3" stroke-dasharray="2 6" stroke-linecap="round" opacity="0.9"/>'
    + ink('<path d="M14,86 Q14,24 62,22 Q110,24 110,86 Q62,100 14,86 Z"/>', "url(#Gl)", 3.4).replace('<g ', '<g opacity="0.6" ', 1)
    + '<path d="M14,86 Q14,24 62,22 Q110,24 110,86" fill="none" stroke="#05070D" stroke-width="3.4"/>'
    + spec("M22,70 Q22,34 52,28", 2.4, 0.75) + rim("M104,52 Q106,68 104,80", 2, 0.55)
    + zap("M62,74 L46,54 L56,52 L36,36 M62,74 L78,52 L70,48 L88,34", 2.6, 6.5)
    + ink('<ellipse cx="62" cy="80" rx="14" ry="5"/>', "url(#M)", 2.6)
    + ink('<rect x="56" y="70" width="12" height="10" rx="2"/>', "url(#C)", 2.4)
    + lamp(62, 70, 3.8))

V2["ion_e"] = (
    # Static Fan: a 60-degree fan of static thrown up from Ion's open palm, arcs crackling inside it.
    ink('<path d="M56,92 L26,30 Q64,14 102,30 Z"/>', "url(#Pe)", 3)
    + '<path d="M56,92 L26,30 Q64,14 102,30 Z" fill="#0A0E18" opacity="0.35"/>'
    + zap("M44,40 L52,50 L46,56 L58,66 M76,30 L72,44 L80,50 L68,64 M92,36 L84,48", 1.8, 4.5)
    + T(gauntlet(), -6, 30, -14, 0.42)
    + spec("M30,32 Q64,18 98,30", 1.6, 0.7))

V2["ion_r"] = (
    # Ion Storm: a wide wall of static cloud rolling forward, lightning lashing down beneath it.
    ''.join(_b3_puff(x, y, 11, "url(#Md)") for x, y in ((32, 40), (54, 32), (76, 32), (96, 40)))
    + zap("M36,50 L30,60 L38,62 L32,74 M64,44 L58,56 L68,58 L62,70 M92,50 L98,60 L90,62 L96,72", 2, 5)
    + ''.join(ink(f'<path d="M{x},{y} L{x + 24},{y + 10} L{x + 48},{y} L{x + 48},{y + 9} L{x + 24},{y + 19} L{x},{y + 9} Z"/>', "url(#P)", 2.8)
              for x, y in ((40, 78), (40, 92))))


# ---------------------------------------------------------------- Keel (escort captain)
def _b3_hull(mat="url(#P)"):
    # A chunky escort hull seen from the side, bow to the right, around (64, 64).
    out = two_tone("M18,56 L104,56 Q100,74 84,84 L30,84 Q22,72 18,56 Z", mat, 3.4, 70, True)
    out += ink('<path d="M36,56 L36,40 L72,40 L80,56 Z"/>', "url(#M)", 3)
    out += ink('<rect x="44" y="28" width="16" height="12" rx="2"/>', "url(#Md)", 2.6)
    out += ink('<rect x="42" y="45" width="10" height="6" rx="1"/><rect x="56" y="45" width="10" height="6" rx="1"/>', "#0A0E18", 1.6)
    out += spec("M22,59 L100,59", 1.6, 0.75) + lines("M26,70 L92,70", 1.6, 0.5)
    return out


V2["keel_passive"] = (
    # Full Escort: Keel's hull pulls alongside, an ally's shield lit and a speed chevron on the bow.
    T(_b3_hull(), 0, 6, 0, 0.95)
    + zap("M14,96 Q30,90 46,96 Q62,102 78,96 Q90,92 100,96", 1.8, 4.5)
    + T(plate("heater", "url(#M)"), 30, -34, 0, 0.3)
    + sym("plus", 94, 30, 0.42)
    + sym("chev", 30, 26, 0.7))

V2["keel_q"] = (
    # Tow Cable: a winch reels a towing cable in, hauling a caught ally's pod back out of the fight.
    two_tone("M16,48 L40,48 L40,84 L16,84 Z", "url(#Md)", 3, 28)
    + ink('<ellipse cx="28" cy="66" rx="10" ry="16"/>', "url(#C)", 3)
    + lines("M20,58 L36,58 M20,66 L36,66 M20,74 L36,74", 1.6, 0.6)
    + _b3_rod("M34,62 L80,48", 3)
    + f'<path d="M80,46 L88,46 L88,58 Q88,66 80,66" fill="none" stroke="{INK}" stroke-width="8"/><path d="M80,46 L88,46 L88,58 Q88,66 80,66" fill="none" stroke="#B7C1D3" stroke-width="4"/>'
    + T(two_tone("M44,52 Q44,40 64,40 Q84,40 84,52 L84,76 Q84,88 64,88 Q44,88 44,76 Z", "url(#P)", 3.2, 64)
        + ink('<rect x="52" y="50" width="24" height="10" rx="4"/>', "#0A0E18", 2) + lamp(64, 55, 2.6), 32, 10, 0, 0.6)
    + zap("M64,92 L44,92 M52,86 L44,92 L52,98", 2, 5))

V2["keel_w"] = (
    # Brace: Keel drives a shield forward onto an ally, bracing them behind it.
    _b3_streak(14, 42, 24) + _b3_streak(14, 60, 30) + _b3_streak(14, 78, 22)
    + T(plate("kite", "url(#P)") + ink('<path d="M64,26 L84,38 L80,74 L64,98 L48,74 L44,38 Z"/>', "url(#M)", 2.6)
        + sym("chev", 66, 58, 1.0), 12, -6, 12, 0.76))

V2["keel_e"] = (
    # Anchor Drop: a ship's anchor slammed into the ground, knocking the ground up around it.
    _b3_disc(60, 88, 44, 11)
    + ''.join(T(ink('<path d="M56,56 L72,52 L74,66 L58,70 Z"/>', "url(#Md)", 2.6), x, y, r, 0.8) for x, y, r in ((-44, 0, -20), (38, -4, 24), (-30, -26, 10)))
    + T(anchor(), -6, -8, 0, 0.7)
    + zap("M18,88 L30,82 M100,82 L88,80 M60,104 L60,98", 1.6, 4)
    + zap("M22,40 L22,28 M98,40 L98,26", 1.8, 4.5))

V2["keel_r"] = (
    # Last Line: Keel's tower shield planted in front of the crew, every hit on them landing on it.
    ink('<path d="M14,86 Q14,70 24,70 Q34,70 34,86 Z"/><path d="M14,58 Q14,42 24,42 Q34,42 34,58 Z"/>', "url(#Md)", 2.6)
    + ink('<circle cx="24" cy="64" r="6"/><circle cx="24" cy="36" r="6"/>', "url(#Md)", 2.6)
    + zap("M34,52 L44,58 M34,80 L44,74", 1.6, 4)
    + T(plate("tower", "url(#P)"), 8, -4, 0, 0.76)
    + ink('<path d="M50,52 L94,52 L94,60 L50,60 Z"/>', "url(#M)", 2.4) + ink('<rect x="66" y="30" width="12" height="52" rx="2"/>', "url(#M)", 2.4)
    + lamp(72, 56, 4)
    + zap("M114,24 L100,32 M114,44 L102,46", 2, 5)
    + F('<path d="M98,28 L100,34 L106,34 L101,38 L103,44 L98,40 L93,44 L95,38 L90,34 L96,34 Z"/>'))


# ---------------------------------------------------------------- Kessler (the cascade, scrap mage)
_B3_SHARD = "M54,54 L70,50 L76,60 L66,64 L72,74 L56,72 Z"


def _b3_shard(x, y, r=0, s=0.6, mat="url(#M)"):
    return T(ink(f'<path d="{_B3_SHARD}"/>', mat, 2.8) + spec("M56,56 L69,53", 1.4, 0.8), x - 64, y - 64, r, s)


def _b3_sat(x, y, r=0, s=1.0):
    # A small satellite: a boxy bus with two solar panels.
    return T(ink('<rect x="28" y="56" width="22" height="16" rx="2"/><rect x="78" y="56" width="22" height="16" rx="2"/>', "url(#Gl)", 2.4)
             + lines("M35,56 L35,72 M42,56 L42,72 M85,56 L85,72 M92,56 L92,72", 1.2, 0.6, "#FFFFFF")
             + two_tone("M52,52 L76,52 L76,76 L52,76 Z", "url(#P)", 3, 64)
             + spec("M55,55 L73,55", 1.4, 0.75), x - 64, y - 64, r, s)


V2["kessler_passive"] = (
    # Cascade: up to four scrap shards circling Kessler's caged core, ready to spend on the next hit.
    '<ellipse cx="64" cy="62" rx="46" ry="24" fill="none" stroke="#05070D" stroke-width="7" transform="rotate(-28 64 62)"/>'
    '<ellipse cx="64" cy="62" rx="46" ry="24" fill="none" stroke="ACC" stroke-width="3" opacity="0.6" transform="rotate(-28 64 62)"/>'
    + T(orb(30, cage=True), 0, -2, 0, 0.7)
    + _b3_shard(26, 86, 10, 1.0) + _b3_shard(102, 38, -30, 1.0) + _b3_shard(38, 34, 40, 0.85) + _b3_shard(88, 84, 0, 0.85))

V2["kessler_q"] = (
    # Shrapnel Burst: a scrap cluster bursts over a marked circle, wounding everything inside.
    _b3_disc(56, 86, 42, 11)
    + glow('<ellipse cx="56" cy="86" rx="30" ry="7" fill="none" stroke="#FFFFFF" stroke-width="2" stroke-dasharray="6 4"/>')
    + glow('<path d="M56,26 L62,40 L76,36 L68,48 L80,56 L64,58 L66,72 L56,62 L46,72 L48,58 L32,56 L44,48 L36,36 L50,40 Z" fill="ACC" opacity="0.6"/>'
           '<circle cx="56" cy="52" r="9" fill="url(#E)"/>')
    + _b3_shard(24, 36, -30, 0.6) + _b3_shard(90, 34, 40, 0.6) + _b3_shard(20, 66, 200, 0.55) + _b3_shard(90, 70, 130, 0.55)
    + _b3_shard(56, 20, 0, 0.5))

V2["kessler_w"] = (
    # Scrap Field: a field of tumbling scrap over the ground, healing and shields cut inside it.
    _b3_disc(60, 80, 46, 16)
    + _b3_shard(32, 76, 20, 0.85) + _b3_shard(60, 88, -30, 0.85, "url(#C)") + _b3_shard(86, 72, 60, 0.85)
    + _b3_shard(44, 56, 100, 0.7, "url(#C)") + _b3_shard(80, 52, 150, 0.7)
    + glow('<path d="M58,20 L66,20 L66,28 L74,28 L74,36 L66,36 L66,44 L58,44 L58,36 L50,36 L50,28 L58,28 Z" fill="ACC" opacity="0.5"/>'
           '<path d="M59,22 L65,22 L65,29 L72,29 L72,35 L65,35 L65,42 L59,42 L59,35 L52,35 L52,29 L59,29 Z" fill="#FFFFFF"/>')
    + _b3_shard(80, 40, 210, 0.62))

V2["kessler_e"] = (
    # Clear Orbit: Kessler spends her shards in a tight orbit round an ally, cleansing and shielding them.
    zap("M24,66 A40,22 0 0 1 104,66", 1.6, 4).replace('opacity="0.5"', 'opacity="0.3"')
    + T(plate("heater", "url(#P)"), 0, -4, 0, 0.62)
    + sym("star", 64, 56, 0.6)
    + zap("M24,66 A40,22 0 0 0 104,66", 2, 5)
    + _b3_shard(24, 66, 0, 0.7) + _b3_shard(104, 66, 180, 0.7) + _b3_shard(52, 87, 90, 0.6) + _b3_shard(88, 34, -60, 0.55))

V2["kessler_r"] = (
    # Kessler Syndrome: one collision knocks satellite into satellite in a bouncing chain of impacts.
    zap("M34,36 L86,44 L42,82", 2.2, 5.5)
    + _b3_sat(34, 34, -20, 0.66) + _b3_sat(86, 44, 15, 0.66) + _b3_sat(42, 84, 10, 0.66)
    + F('<path d="M62,30 L65,37 L72,38 L66,42 L68,49 L62,45 L56,49 L58,42 L52,38 L59,37 Z"/>')
    + F('<path d="M70,56 L73,63 L80,64 L74,68 L76,75 L70,71 L64,75 L66,68 L60,64 L67,63 Z"/>')
    + _b3_shard(106, 70, 40, 0.6) + _b3_shard(18, 60, -40, 0.55))


# ---------------------------------------------------------------- Kite (drone handler marksman)
def _b3_dart():
    # A small dart drone pointing right around (64, 64): painted fuselage, steel wings, a lamp eye.
    return (ink('<path d="M50,50 L70,58 L70,70 L50,78 L56,64 Z"/>', "url(#M)", 2.8)
            + two_tone("M34,58 L80,56 Q96,64 80,72 L34,70 Z", "url(#P)", 3, 64, True)
            + ink('<path d="M30,56 L38,56 L38,72 L30,72 Z"/>', "url(#Md)", 2.4)
            + spec("M38,60 L78,59", 1.4, 0.75)
            + lamp(84, 64, 2.6))


V2["kite_passive"] = (
    # Wingwash: Kite's rotor drone kicks a rush of air down and back with every cast, speeding her on.
    T(drone(), 4, -12, -10, 0.8)
    + zap("M30,84 Q44,92 40,106 M54,88 Q64,96 62,108 M78,84 Q88,90 92,100", 2, 5)
    + sym("chev", 24, 40, 0.8))

V2["kite_q"] = (
    # Drone Volley: a tight flight of dart drones loosed in a line, slowing what they hit.
    T(_b3_dart(), -18, -28, 0, 0.72) + T(_b3_dart(), 10, -4, 0, 0.86) + T(_b3_dart(), -18, 20, 0, 0.72)
    + zap("M14,38 L30,38 M14,62 L42,62 M14,86 L30,86", 1.6, 4))

V2["kite_w"] = (
    # Boost Pack: Kite's thruster pack lit at both nozzles, kicking her clear.
    T(cell(body="url(#P)", window=False), -4, -10, 0, 0.7)
    + ink('<rect x="34" y="30" width="10" height="40" rx="4"/><rect x="76" y="30" width="10" height="40" rx="4"/>', "url(#Md)", 2.6)
    + ink('<path d="M44,80 L56,80 L58,88 L42,88 Z"/><path d="M64,80 L76,80 L78,88 L62,88 Z"/>', "url(#M)", 2.6)
    + glow('<path d="M42,89 L58,89 L50,110 Z M62,89 L78,89 L70,110 Z" fill="url(#E)"/>')
    + sym("chev", 98, 40, 0.8) + sym("chev", 98, 40, 0.8).replace("translate(98,40)", "translate(98,60)"))

V2["kite_e"] = (
    # Recoil Blast: a stubby blast gun bucks back in her hands, a shock cone hurling the diver away.
    T(gun("pistol"), -18, 0, 0, 0.82)
    + glow('<path d="M78,44 L108,26 Q116,46 108,70 Z" fill="ACC" opacity="0.4"/>')
    + zap("M84,48 Q96,36 106,30 M86,50 L112,48 M84,54 Q98,62 106,68", 2, 5)
    + zap("M44,82 L22,82 M30,76 L22,82 L30,88", 2, 5))

V2["kite_r"] = (
    # Swarm Barrage: a swarm of drones hangs over a zone, raining fire down onto it.
    _b3_disc(60, 88, 44, 11)
    + zap("M30,48 L36,84 M60,40 L60,86 M88,48 L82,84", 1.8, 4.5)
    + T(_b3_dart(), -34, -22, 90, 0.5) + T(_b3_dart(), -4, -30, 90, 0.5) + T(_b3_dart(), 24, -22, 90, 0.5)
    + F('<circle cx="36" cy="86" r="3"/><circle cx="60" cy="88" r="3"/><circle cx="82" cy="86" r="3"/>'))
