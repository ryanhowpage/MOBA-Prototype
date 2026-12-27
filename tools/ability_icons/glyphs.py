# Ability glyphs, one per ability: "<champion file id>_<q|w|e|r|passive>" and "spell_<id>".
# Drawn on a 128 box; keep the bottom-right corner (x, y > 88) light, the damage badge sits there.
# Tokens: FILL (dark body), ACC (accent), WHT (white), VOID, HULL. Helpers come from gen.py.

FLAME = "M64,22 Q84,44 82,66 Q80,90 64,98 Q48,90 46,66 Q46,52 56,40 Q58,54 64,58 Q70,44 64,22 Z"
SHIELD = "M64,20 L98,32 L98,62 Q96,90 64,106 Q32,90 30,62 L30,32 Z"
LEAF = "M0,0 Q10,-14 0,-30 Q-10,-14 0,0 Z"
CROSS = "M56,40 L72,40 L72,56 L88,56 L88,72 L72,72 L72,88 L56,88 L56,72 L40,72 L40,56 L56,56 Z"
MAGNET = "M36,30 L52,30 L52,64 Q52,76 64,76 Q76,76 76,64 L76,30 L92,30 L92,64 Q92,92 64,92 Q36,92 36,64 Z"
BOLT = "M70,18 L44,66 L60,66 L52,110 L84,56 L68,56 Z"

GLYPHS = {
# ---------------------------------------------------------------- Flashpoint (flashpoint)
"flashpoint_passive":
  S(f'<path d="{FLAME}"/>') + L('<path d="M64,66 Q72,74 64,86 Q56,76 64,66 Z"/>', 2.4)
  + L('<path d="M28,92 Q34,86 28,80 Q22,74 28,68 M100,92 Q106,86 100,80 Q94,74 100,68"/>', 2.4, "ACC"),
"flashpoint_q":
  S('<rect x="26" y="84" width="76" height="16" rx="3"/>') + L('<path d="M40,88 L40,96 M52,88 L52,96 M64,88 L64,96 M76,88 L76,96 M88,88 L88,96"/>', 2, "ACC")
  + HALO(64, 54, 30)
  + L('<path d="M64,82 L64,30 M64,82 L42,44 M64,82 L86,44 M64,82 L30,62 M64,82 L98,62"/>', 3)
  + DOT(64, 30, 5) + DOT(42, 44, 4) + DOT(86, 44, 4),
"flashpoint_w":
  L('<path d="M24,100 L58,66 M18,84 L48,58 M40,108 L66,80"/>', 3, "ACC")
  + HALO(78, 50, 30) + S('<circle cx="78" cy="50" r="20"/>') + DOT(78, 50, 8)
  + L('<path d="M70,40 Q78,34 86,40"/>', 2),
"flashpoint_e":
  S(f'<path d="{SHIELD}"/>') + L('<path d="M50,84 Q44,74 50,64 Q56,54 50,44 M64,88 Q58,76 64,64 Q70,52 64,40 M78,84 Q72,74 78,64 Q84,54 78,44"/>', 2.6),
"flashpoint_r":
  HALO(64, 58, 44) + S('<circle cx="64" cy="58" r="30"/>')
  + L('<path d="M64,28 L58,46 L68,54 L60,72 M94,58 L78,56 L72,66 M40,40 L52,50"/>', 2.6)
  + DOT(64, 58, 6)
  + S('<path d="M44,84 Q44,98 48,104 Q52,98 52,84 Z M60,88 Q60,104 64,112 Q68,104 68,88 Z M76,84 Q76,96 80,100 Q84,96 84,84 Z"/>', 3),

# ---------------------------------------------------------------- Beepis (beepis)
"beepis_passive":
  F('<path d="M18,34 L22,44 L32,46 L22,50 L18,60 L14,50 L4,46 L14,44 Z" transform="translate(6,0)"/>', "ACC")
  + L('<path d="M34,42 L54,42 M30,54 L48,54"/>', 2, "ACC")
  + S('<path d="M56,30 L88,30 Q102,36 88,42 L56,42 Z"/>', 3) + L('<path d="M62,36 L84,36"/>', 2)
  + S('<path d="M48,60 L74,60 Q86,65 74,70 L48,70 Z"/>', 2.6) + L('<path d="M30,65 L44,65"/>', 2, "ACC")
  + HALO(94, 36, 12) + DOT(98, 36, 3)
  + L('<path d="M22,84 L30,92 M40,84 L48,92"/>', 2.4, "ACC"),
"beepis_q":
  L('<path d="M16,48 L112,48 M16,80 L112,80"/>', 2, "ACC")
  + L('<path d="M24,48 L24,80 M40,48 L40,80 M56,48 L56,80"/>', 1.4, "ACC")
  + S('<path d="M30,58 L94,58 L114,64 L94,70 L30,70 Z"/>') + L('<path d="M40,64 L92,64"/>', 2) + HALO(108, 64, 12),
"beepis_w":
  S('<path d="M60,38 L104,64 L60,90 L68,64 Z"/>') + L('<path d="M74,64 L94,64"/>', 2)
  + HALO(52, 64, 22) + F('<path d="M58,56 L22,64 L58,72 Z"/>', "ACC")
  + L('<path d="M14,44 L40,44 M10,84 L36,84"/>', 2.4, "ACC"),
"beepis_e":
  RING(60, 64, 34, 2, "ACC", "6 6") + RING(60, 64, 24, 2)
  + S('<path d="M36,56 L72,56 Q88,56 92,64 Q88,72 72,72 L36,72 Z"/>') + L('<path d="M48,56 L48,72 M58,56 L58,72"/>', 2)
  + L('<path d="M86,32 L80,44 L88,44 L82,56"/>', 2.4),
"beepis_r":
  L('<path d="M14,108 Q26,58 70,48"/>', 8, "ACC") + L('<path d="M14,108 Q26,58 70,48"/>', 2.6)
  + S('<rect x="60" y="42" width="22" height="12" rx="3" transform="rotate(-14 71 48)"/>', 3)
  + HALO(92, 40, 22) + RING(92, 40, 20, 2.5, "WHT") + RING(92, 40, 11, 2, "ACC", "4 4")
  + L('<path d="M92,12 L92,24 M92,56 L92,68 M64,40 L76,40 M108,40 L120,40"/>', 2.6)
  + DOT(92, 40, 4),

# ---------------------------------------------------------------- Bloom
"bloom_passive":
  HALO(64, 58, 16)
  + S("".join(G(f'<path d="{LEAF}"/>', f"translate(64,58) rotate({a})") for a in (0, 72, 144, 216, 288)), 2.6)
  + DOT(64, 58, 6)
  + F('<circle cx="24" cy="32" r="3"/><circle cx="104" cy="30" r="2.5"/><circle cx="20" cy="84" r="2.5"/><circle cx="100" cy="76" r="3"/><circle cx="40" cy="104" r="2"/>', "ACC")
  + F('<path d="M20,22 L24,22 L24,18 L28,18 L28,22 L32,22 L32,26 L28,26 L28,30 L24,30 L24,26 L20,26 Z"/>')
  + F('<path d="M100,84 L104,84 L104,80 L108,80 L108,84 L112,84 L112,88 L108,88 L108,92 L104,92 L104,88 L100,88 Z" transform="translate(-6,-50)"/>'),
"bloom_q":
  L('<path d="M20,104 Q36,76 56,82 Q76,88 70,64 Q66,46 88,40"/>', 4, "ACC")
  + S(G(f'<path d="{LEAF}"/>', "translate(36,90) rotate(-70) scale(0.7)") + G(f'<path d="{LEAF}"/>', "translate(66,72) rotate(60) scale(0.7)"), 3)
  + HALO(92, 36, 22) + S('<path d="M86,20 L98,20 L98,30 L108,30 L108,42 L98,42 L98,52 L86,52 L86,42 L76,42 L76,30 L86,30 Z"/>', 3),
"bloom_w":
  HALO(64, 62, 40)
  + S('<circle cx="48" cy="66" r="18"/><circle cx="76" cy="56" r="22"/><circle cx="70" cy="82" r="14"/>', 3)
  + F('<circle cx="36" cy="38" r="3"/><circle cx="96" cy="32" r="2.5"/><circle cx="28" cy="96" r="2.5"/><circle cx="54" cy="28" r="2"/>', "ACC")
  + DOT(76, 56, 4) + DOT(48, 66, 3),
"bloom_e":
  S(f'<path d="{SHIELD}"/>')
  + L('<path d="M42,36 Q64,52 86,36 M38,54 Q64,70 90,54 M40,72 Q64,88 88,72"/>', 2.2)
  + L('<path d="M64,26 L64,100"/>', 2, "ACC"),
"bloom_r":
  HALO(64, 64, 26) + S(CROSS.join(['<path d="', '" transform="translate(64,64) scale(0.6) translate(-64,-64)"/>']), 3)
  + S("".join(G(f'<path d="{LEAF}"/>', f"rotate({a} 64 64) translate(64,30) scale(0.55)") for a in range(0, 360, 45)), 2.5)
  + RING(64, 64, 42, 1.6, "ACC", "3 6"),

# ---------------------------------------------------------------- Coil
"coil_passive":
  S(f'<path d="{MAGNET}" transform="translate(0,10) scale(1,0.92)"/>')
  + F('<rect x="36" y="26" width="16" height="12" rx="2"/><rect x="76" y="26" width="16" height="12" rx="2"/>')
  + F('<rect x="33" y="13" width="10" height="7" rx="2"/><rect x="46" y="13" width="10" height="7" rx="2"/><rect x="59" y="13" width="10" height="7" rx="2"/><rect x="72" y="13" width="10" height="7" rx="2"/>', "ACC")
  + F('<rect x="85" y="13" width="10" height="7" rx="2"/>')
  + L('<path d="M68,48 L56,68 L66,68 L58,86"/>', 3),
"coil_q":
  HALO(64, 62, 26)
  + RING(64, 62, 40, 2.2, "ACC", "10 7")
  + L('<path d="M64,22 A40,40 0 0 1 104,62 M64,102 A40,40 0 0 1 24,62"/>', 3)
  + F('<path d="M104,62 L96,52 L112,52 Z M24,62 L32,72 L16,72 Z"/>')
  + S('<rect x="50" y="48" width="28" height="28" rx="6"/>', 3)
  + L('<path d="M56,48 L56,58 M64,48 L64,58 M72,48 L72,58"/>', 1.8),
"coil_w":
  S(f'<path d="{SHIELD}" transform="translate(64,58) scale(0.78) translate(-64,-62)"/>', 2.4)
  + S('<rect x="44" y="30" width="18" height="34" rx="5"/><rect x="66" y="30" width="18" height="34" rx="5"/>', 3)
  + L('<path d="M64,70 L64,78 M50,72 L44,78 M78,72 L84,78"/>', 2.4, "ACC")
  + L('<path d="M18,96 L46,96 L54,88 L62,100 L70,86 L78,98 L84,92 L110,92"/>', 3)
  + L('<path d="M30,108 L44,100 M98,104 L86,98"/>', 2, "ACC"),
"coil_e":
  HALO(60, 62, 32)
  + S('<path d="M38,52 Q38,40 50,40 L80,40 Q90,40 90,50 L90,74 Q90,88 76,88 L50,88 Q38,88 38,76 Z"/><path d="M38,58 L28,58 Q22,58 22,64 Q22,70 28,70 L38,70"/>')
  + L('<path d="M50,40 L50,56 M62,40 L62,56 M74,40 L74,56"/>', 2)
  + L('<path d="M98,28 L90,40 L98,42 L90,54 M20,30 L30,38"/>', 2.6, "ACC"),
"coil_r":
  HALO(64, 64, 30)
  + L('<path d="M64,64 m-44,0 a44,44 0 0 1 44,-44 M64,64 m44,0 a44,44 0 0 1 -44,44 M64,64 m-30,-6 a30,30 0 0 1 36,-24 M64,64 m30,6 a30,30 0 0 1 -36,24"/>', 2.6, "ACC")
  + L('<path d="M20,64 L36,64 M108,64 L92,64 M64,20 L64,36 M64,108 L64,92"/>', 3)
  + S('<circle cx="64" cy="64" r="12"/>', 3) + DOT(64, 64, 4),

# ---------------------------------------------------------------- utility spells
"spell_jump_drive":
  S('<path d="M34,82 L44,96 L34,110 L24,96 Z"/>', 3)
  + L('<path d="M42,86 Q56,66 74,56"/>', 2.4, "ACC") + L('<path d="M42,86 Q56,66 74,56"/>', 2.4, "WHT").replace('stroke-width="2.4"', 'stroke-width="2.4" stroke-dasharray="2 8"')
  + HALO(86, 44, 26) + S('<path d="M86,18 L102,44 L86,70 L70,44 Z"/>') + DOT(86, 44, 4),
"spell_field_medkit":
  S('<rect x="24" y="40" width="80" height="58" rx="8"/><path d="M50,40 L50,30 Q50,26 54,26 L74,26 Q78,26 78,30 L78,40" fill="none"/>')
  + HALO(64, 69, 22) + F('<path d="M58,54 L70,54 L70,63 L79,63 L79,75 L70,75 L70,84 L58,84 L58,75 L49,75 L49,63 L58,63 Z"/>'),
"spell_thermite_tag":
  S('<path d="M30,52 L70,24 L104,58 L64,104 Z"/>') + RING(70, 46, 6, 2.4, "WHT")
  + L(f'<path d="{FLAME}" transform="translate(64,76) scale(0.38) translate(-64,-64)"/>', 2.6, "WHT")
  + HALO(64, 74, 14),
}

# Shared bits for the rest of the roster.
CRATE = '<rect x="38" y="44" width="52" height="46" rx="4"/>'
def arrow(x1, y1, x2, y2, w=3, col="ACC", head=8):
    """A line with an open arrowhead at (x2, y2)."""
    import math
    ang = math.atan2(y2 - y1, x2 - x1)
    a1, a2 = ang + 2.6, ang - 2.6
    hx1, hy1 = x2 + head * math.cos(a1), y2 + head * math.sin(a1)
    hx2, hy2 = x2 + head * math.cos(a2), y2 + head * math.sin(a2)
    return L(f'<path d="M{x1},{y1} L{x2},{y2} M{hx1:.1f},{hy1:.1f} L{x2},{y2} L{hx2:.1f},{hy2:.1f}"/>', w, col)
def star(cx, cy, r1, r2, n):
    import math
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = math.pi * i / n - math.pi / 2
        pts.append(f"{cx + r * math.cos(a):.1f},{cy + r * math.sin(a):.1f}")
    return '<path d="M' + " L".join(pts) + ' Z"/>'
def hexa(cx, cy, r):
    import math
    pts = [f"{cx + r * math.cos(math.pi / 3 * i):.1f},{cy + r * math.sin(math.pi / 3 * i):.1f}" for i in range(6)]
    return '<path d="M' + " L".join(pts) + ' Z"/>'
def flake(cx, cy, r, w=3, col="WHT"):
    import math
    d = ""
    for i in range(6):
        a = math.pi / 3 * i
        ex, ey = cx + r * math.cos(a), cy + r * math.sin(a)
        mx, my = cx + r * 0.6 * math.cos(a), cy + r * 0.6 * math.sin(a)
        d += f"M{cx},{cy} L{ex:.1f},{ey:.1f} "
        for s in (0.5, -0.5):
            d += f"M{mx:.1f},{my:.1f} L{mx + r * 0.3 * math.cos(a + s):.1f},{my + r * 0.3 * math.sin(a + s):.1f} "
    return L(f'<path d="{d}"/>', w, col)
DASHES = lambda y0: L(f'<path d="M14,{y0} L34,{y0} M18,{y0 + 14} L40,{y0 + 14} M14,{y0 + 28} L32,{y0 + 28}"/>', 2.6, "ACC")
ZONE = lambda cx=64, cy=86, rx=40, ry=14: f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="5 5" filter="url(#g1)"/>'

GLYPHS.update({
# ---------------------------------------------------------------- Astronaut
"astronaut_passive":
  S('<rect x="50" y="30" width="28" height="56" rx="10"/>', 3) + S('<rect x="46" y="22" width="36" height="10" rx="3"/>', 2.6)
  + HALO(64, 66, 14) + DOT(64, 66, 6) + L('<path d="M54,48 L74,48"/>', 1.6, "ACC")
  + F(star(28, 34, 9, 3.5, 4), "ACC") + F(star(100, 54, 7, 2.6, 4)) + F(star(26, 84, 6, 2.2, 4)),
"astronaut_q":
  # Safety Tether: a hook flying out on a line that pulls taut.
  DOT(18, 100, 7, "ACC") + L('<path d="M18,100 L80,44"/>', 3, "WHT")
  + L('<path d="M30,82 L36,88 M44,70 L50,76 M58,58 L64,64"/>', 2, "ACC")
  + L('<path d="M80,44 L90,34 Q106,30 106,46 Q106,60 92,58"/>', 4.4, "ACC") + F('<path d="M92,58 L98,50 L100,62 Z"/>', "ACC"),
"astronaut_w":
  S(f'<path d="{SHIELD}" transform="translate(40,48) scale(0.55) translate(-64,-64)"/>', 3)
  + L('<path d="M62,30 Q92,30 100,70"/>', 3, "ACC") + arrow(104, 92, 62, 56, 3, "WHT", 9)
  + HALO(104, 92, 12) + DOT(104, 92, 6),
"astronaut_e":
  L('<path d="M10,64 L62,64"/>', 7, "ACC").replace('<g ', '<g opacity="0.45" ') + S('<circle cx="64" cy="64" r="11"/>', 3)
  + S('<rect x="98" y="20" width="16" height="88" rx="2"/>', 3) + L('<path d="M98,36 L114,36 M98,56 L114,56 M98,76 L114,76"/>', 1.6)
  + F(star(88, 64, 12, 4, 4), "WHT") + L('<path d="M72,64 L80,64"/>', 3),
"astronaut_r":
  L('<path d="M18,108 Q30,30 110,22"/>', 18, "ACC").replace('<g ', '<g opacity="0.3" ')
  + L('<path d="M10,100 Q22,24 104,14 M26,114 Q38,38 116,30"/>', 2.2, "ACC")
  + arrow(36, 76, 52, 52, 3, "WHT", 7) + arrow(62, 46, 84, 32, 3, "WHT", 7)
  + HALO(22, 106, 12) + DOT(22, 106, 5),

# ---------------------------------------------------------------- Goobler
"goobler_passive":
  RING(64, 64, 34, 2.2, "ACC", "4 5") + S('<circle cx="64" cy="64" r="14"/>', 3)
  + L('<path d="M64,44 L64,52 M64,76 L64,84 M44,64 L52,64 M76,64 L84,64"/>', 2)
  + HALO(30, 64, 9) + F(star(30, 64, 9, 3.5, 4)) + HALO(98, 64, 9) + F(star(98, 64, 9, 3.5, 4), "ACC"),
"goobler_q":
  L('<path d="M14,104 Q34,58 80,46"/>', 12, "ACC").replace('<g ', '<g opacity="0.35" ')
  + L('<path d="M14,104 Q34,58 80,46"/>', 2.6, "WHT")
  + S('<path d="M70,38 L90,40 L96,52 L84,58 L70,52 Z"/>', 3)
  + HALO(96, 40, 16) + F(star(96, 40, 16, 5, 6), "WHT"),
"goobler_w":
  S('<circle cx="64" cy="64" r="20"/>', 3) + HALO(64, 64, 14) + DOT(64, 64, 7)
  + F(star(64, 64, 44, 26, 12), "ACC").replace('<g ', '<g opacity="0.55" ')
  + RING(64, 64, 32, 2, "WHT", "3 6"),
"goobler_e":
  L('<path d="M30,64 L98,64"/>', 10, "ACC").replace('<g ', '<g opacity="0.45" ')
  + L('<path d="M30,58 L98,58 M30,70 L98,70"/>', 1.6, "WHT")
  + S('<circle cx="26" cy="64" r="12"/>', 3) + S(hexa(98, 64, 20), 3)
  + L(hexa(98, 64, 12), 2, "ACC") + DOT(26, 64, 4),
"goobler_r":
  RING(64, 64, 50, 1.6, "ACC", "2 6") + RING(64, 64, 42, 2.2, "ACC", "6 4")
  + S('<circle cx="64" cy="64" r="32"/>', 4) + HALO(64, 64, 24)
  + L('<path d="M50,58 Q64,44 78,58 M46,74 Q64,58 82,74"/>', 2.4, "WHT") + DOT(64, 70, 6),

# ---------------------------------------------------------------- Lodestar
"lodestar_passive":
  HALO(64, 40, 16) + F(star(64, 40, 16, 5, 4), "WHT")
  + arrow(28, 104, 54, 62, 3, "ACC", 8) + arrow(100, 104, 74, 62, 3, "ACC", 8)
  + RING(64, 40, 26, 1.6, "ACC", "3 5"),
"lodestar_q":
  L('<path d="M14,100 L74,46"/>', 10, "ACC").replace('<g ', '<g opacity="0.4" ')
  + HALO(84, 38, 14) + F(star(84, 38, 14, 4.5, 4), "WHT")
  + S('<circle cx="104" cy="70" r="10"/>', 3) + F(star(104, 70, 7, 2.5, 4), "ACC"),
"lodestar_w":
  S('<circle cx="30" cy="70" r="13"/>', 3) + S('<circle cx="98" cy="58" r="13"/>', 3)
  + L('<path d="M42,68 Q64,48 86,60"/>', 2.6, "ACC") + L('<path d="M42,72 Q64,80 86,62"/>', 1.6, "WHT")
  + F(star(64, 60, 8, 3, 4), "WHT"),
"lodestar_e":
  S(f'<path d="{SHIELD}" transform="translate(64,68) scale(0.7) translate(-64,-64)"/>', 3)
  + HALO(64, 64, 12) + F(star(64, 64, 12, 4, 4), "ACC")
  + L('<path d="M22,30 L34,42 M106,30 L94,42"/>', 2.2, "WHT"),
"lodestar_r":
  RING(64, 70, 46, 1.6, "ACC", "2 6") + RING(64, 70, 30, 2, "ACC", "6 4")
  + HALO(64, 50, 20) + F(star(64, 50, 20, 6, 4), "WHT")
  + L('<path d="M64,74 L64,110"/>', 3, "ACC"),

# ---------------------------------------------------------------- Comet
"comet_passive":
  L('<path d="M18,96 L60,54"/>', 9, "ACC").replace('<g ', '<g opacity="0.35" ')
  + L('<path d="M24,90 L60,54"/>', 2.4, "WHT")
  + HALO(74, 42, 18) + S('<circle cx="74" cy="42" r="14"/>', 3) + flake(74, 42, 9, 2.2, "WHT")
  + F('<path d="M30,98 l4,-8 l4,8 z M46,82 l4,-8 l4,8 z"/>', "ACC"),
"comet_q":
  L('<path d="M14,100 L70,52"/>', 8, "ACC").replace('<g ', '<g opacity="0.35" ')
  + S('<path d="M64,48 L104,24 L86,64 Z"/>', 3) + L('<path d="M74,48 L98,30"/>', 2, "WHT")
  + F('<path d="M26,86 l6,-3 l-2,6 z M40,74 l6,-3 l-2,6 z"/>', "WHT"),
"comet_w":
  S(f'<path d="{SHIELD}"/>', 3) + flake(64, 60, 18, 3, "WHT")
  + RING(64, 64, 50, 1.6, "ACC", "2 6"),
"comet_e":
  L('<path d="M64,26 A38,38 0 1,1 26,64"/>', 4, "ACC") + arrow(34, 48, 26, 66, 3, "ACC", 9)
  + HALO(64, 64, 14) + S('<circle cx="64" cy="64" r="12"/>', 3) + flake(64, 64, 7, 2, "WHT")
  + F('<path d="M98,40 l6,-6 l2,8 z M100,86 l8,0 l-4,7 z"/>', "WHT"),
"comet_r":
  F('<path d="M10,96 L76,52 L82,62 L16,104 Z"/>', "ACC").replace('<g ', '<g opacity="0.35" ')
  + L('<path d="M14,98 L78,56"/>', 2.6, "WHT")
  + HALO(92, 42, 18) + S('<circle cx="92" cy="42" r="14"/>', 3) + DOT(92, 42, 5)
  + flake(32, 92, 7, 2, "WHT") + flake(56, 76, 6, 2, "WHT"),

# ---------------------------------------------------------------- Magnetar
"magnetar_passive":
  HALO(64, 64, 14) + DOT(64, 64, 8)
  + L('<path d="M64,64 Q30,30 64,18 Q98,30 64,64 Q30,98 64,110 Q98,98 64,64"/>', 2.2, "ACC")
  + arrow(104, 64, 80, 64, 3, "WHT", 8) + arrow(24, 64, 48, 64, 3, "WHT", 8),
"magnetar_q":
  L('<path d="M14,64 L82,64"/>', 7, "ACC").replace('<g ', '<g opacity="0.3" ')
  + L('<path d="M22,52 L22,76 M38,52 L38,76 M54,52 L54,76"/>', 2, "ACC")
  + S('<path d="M72,50 L108,64 L72,78 L80,64 Z"/>', 3) + HALO(96, 64, 10),
"magnetar_w":
  HALO(64, 64, 14) + S('<circle cx="64" cy="64" r="11"/>', 3)
  + arrow(64, 46, 64, 16, 3, "ACC", 9) + arrow(64, 82, 64, 112, 3, "ACC", 9)
  + arrow(46, 64, 16, 64, 3, "ACC", 9) + arrow(82, 64, 112, 64, 3, "WHT", 9)
  + RING(64, 64, 30, 1.6, "WHT", "3 5"),
"magnetar_e":
  RING(64, 64, 40, 2, "ACC", "4 4") + RING(64, 64, 24, 1.6, "ACC")
  + arrow(24, 30, 50, 52, 3, "WHT", 8) + arrow(104, 30, 78, 52, 3, "WHT", 8) + arrow(64, 108, 64, 80, 3, "WHT", 8)
  + DOT(64, 64, 5, "ACC"),
"magnetar_r":
  HALO(64, 62, 30) + S('<circle cx="64" cy="62" r="18"/>', 3) + DOT(64, 62, 7)
  + L('<path d="M64,62 m-40,0 a40,16 0 1,0 80,0 a40,16 0 1,0 -80,0"/>', 2, "ACC")
  + L('<path d="M64,62 m-16,-38 a16,38 0 1,0 32,0 a16,38 0 1,0 -32,0"/>', 1.6, "ACC")
  + RING(64, 62, 46, 1.4, "WHT", "2 6"),

# ---------------------------------------------------------------- Meridian
"meridian_passive":
  L('<path d="M16,96 Q48,70 64,64 Q86,56 112,30"/>', 3, "ACC").replace('<g ', '<g stroke-dasharray="8 6" ')
  + arrow(40, 98, 58, 78, 3, "WHT", 8) + arrow(70, 74, 90, 54, 3, "WHT", 8)
  + RING(100, 36, 8, 2, "WHT"),
"meridian_q":
  L('<path d="M14,100 L108,30"/>', 3.2, "ACC").replace('<g ', '<g stroke-dasharray="10 6" ')
  + S('<path d="M30,82 L46,70 L50,88 Z"/>', 2.4) + S('<path d="M66,56 L82,44 L86,62 Z"/>', 2.4)
  + RING(108, 30, 7, 2.2, "WHT"),
"meridian_w":
  L('<path d="M64,100 L44,60 M64,100 L84,60 M64,100 L64,56"/>', 2.6, "WHT")
  + S('<path d="M64,20 L80,40 L64,60 L48,40 Z"/>', 3) + HALO(64, 40, 10)
  + RING(64, 104, 16, 1.6, "ACC", "3 4"),
"meridian_e":
  S('<rect x="22" y="36" width="10" height="64" rx="2"/><rect x="59" y="36" width="10" height="64" rx="2"/><rect x="96" y="36" width="10" height="64" rx="2"/>', 2.6)
  + L('<path d="M22,52 L106,52 M22,76 L106,76"/>', 2.6, "ACC")
  + arrow(64, 18, 64, 30, 2.4, "WHT", 6),
"meridian_r":
  RING(64, 64, 44, 1.6, "ACC", "3 5") + L('<path d="M64,14 L64,114"/>', 4, "WHT")
  + L('<path d="M22,44 Q64,34 106,44 M22,84 Q64,94 106,84"/>', 1.6, "ACC")
  + HALO(64, 64, 12) + DOT(64, 64, 5, "ACC"),

# ---------------------------------------------------------------- Corvid
"corvid_passive":
  S('<circle cx="64" cy="64" r="16"/>', 3) + DOT(64, 64, 5)
  + F('<path d="M30,34 L42,40 L30,46 L34,40 Z"/>', "ACC") + F('<path d="M98,34 L86,40 L98,46 L94,40 Z"/>', "ACC")
  + F('<path d="M64,100 L58,90 L64,94 L70,90 Z"/>', "ACC") + RING(64, 64, 30, 1.6, "WHT", "3 6"),
"corvid_q":
  L('<path d="M18,64 L100,40 M18,64 L104,64 M18,64 L100,88"/>', 2.4, "ACC")
  + F('<path d="M100,32 L114,40 L100,48 Z"/>', "WHT") + F('<path d="M104,56 L118,64 L104,72 Z"/>', "WHT")
  + F('<path d="M100,80 L114,88 L100,96 Z"/>', "WHT") + S('<circle cx="20" cy="64" r="9"/>', 3),
"corvid_w":
  F('<path d="M30,30 L40,36 L30,42 Z"/>', "ACC") + F('<path d="M86,24 L98,30 L86,36 Z"/>', "ACC")
  + F('<path d="M54,52 L64,58 L54,64 Z"/>', "WHT") + F('<path d="M92,74 L104,80 L92,86 Z"/>', "ACC")
  + F('<path d="M24,82 L36,88 L24,94 Z"/>', "ACC") + F('<path d="M60,94 L70,100 L60,106 Z"/>', "WHT")
  + RING(64, 64, 44, 1.4, "ACC", "2 7"),
"corvid_e":
  L('<path d="M18,96 Q50,30 98,50"/>', 3, "ACC") + arrow(80, 42, 100, 52, 3, "WHT", 8)
  + S('<circle cx="104" cy="66" r="12"/>', 3) + DOT(104, 66, 4)
  + F('<path d="M18,96 L28,92 L22,104 Z"/>', "ACC"),
"corvid_r":
  S('<circle cx="64" cy="72" r="14"/>', 3) + HALO(64, 72, 10)
  + arrow(24, 24, 54, 60, 3, "ACC", 8) + arrow(104, 24, 74, 60, 3, "ACC", 8) + arrow(64, 14, 64, 54, 3, "WHT", 8)
  + RING(64, 72, 28, 1.6, "ACC", "4 4"),

# ---------------------------------------------------------------- Drydock
"drydock_passive":
  S('<rect x="34" y="40" width="60" height="48" rx="4"/>', 3)
  + L('<path d="M40,52 L88,52 M40,76 L88,76"/>', 1.6, "ACC")
  + HALO(64, 64, 10) + F('<path d="M60,54 L68,54 L68,60 L74,60 L74,68 L68,68 L68,74 L60,74 L60,68 L54,68 L54,60 L60,60 Z"/>', "WHT"),
"drydock_q":
  L('<path d="M14,90 L80,56"/>', 8, "ACC").replace('<g ', '<g opacity="0.4" ')
  + S('<circle cx="90" cy="52" r="14"/>', 3) + DOT(86, 48, 3) + DOT(96, 56, 3)
  + L('<path d="M104,40 L112,32 M106,58 L116,60 M96,68 L100,78"/>', 2, "WHT"),
"drydock_w":
  S('<rect x="20" y="52" width="88" height="24" rx="3"/>', 3)
  + L('<path d="M30,52 L40,76 M50,52 L60,76 M70,52 L80,76 M90,52 L100,76"/>', 2.2, "ACC")
  + L('<path d="M20,40 L108,40"/>', 1.6, "WHT").replace('<g ', '<g opacity="0.6" '),
"drydock_e":
  L('<path d="M14,64 L70,64"/>', 10, "ACC").replace('<g ', '<g opacity="0.4" ')
  + S('<path d="M70,40 L100,40 L110,64 L100,88 L70,88 Z"/>', 3)
  + L('<path d="M80,52 L96,52 M80,76 L96,76"/>', 1.6, "ACC") + HALO(98, 64, 8),
"drydock_r":
  RING(64, 64, 48, 3, "ACC") + RING(64, 64, 38, 1.4, "WHT", "4 4")
  + L('<path d="M64,8 L64,24 M64,104 L64,120 M8,64 L24,64 M104,64 L120,64"/>', 3, "ACC")
  + S('<circle cx="64" cy="64" r="14"/>', 3) + DOT(64, 64, 5),

# ---------------------------------------------------------------- Ballast
"ballast_passive":
  L('<path d="M20,92 A50,50 0 0 1 108,92" stroke-dasharray="5 6"/>', 2.6, "ACC")
  + G(S(CRATE), "translate(64,70) scale(0.62) translate(-64,-67)")
  + F('<path d="M18,84 L30,92 L16,98 Z M110,84 L98,92 L112,98 Z"/>', "ACC")
  + HALO(64, 26, 13) + F('<path d="M60,15 L68,15 L68,22 L75,22 L75,30 L68,30 L68,37 L60,37 L60,30 L53,30 L53,22 L60,22 Z"/>'),
"ballast_q":
  DASHES(54) + G(S(CRATE), "rotate(-12 64 67) translate(6,0)")
  + L('<path d="M50,62 L102,52 M54,80 L104,70"/>', 1.6, "ACC") + arrow(70, 34, 104, 16, 3, "WHT"),
"ballast_w":
  S(f'<path d="{SHIELD}" transform="translate(64,52) scale(0.74) translate(-64,-64)"/>')
  + L('<path d="M42,42 L86,42 M42,56 L86,56"/>', 2.2, "ACC")
  + L('<path d="M26,104 L46,84 M102,104 L82,84 M50,108 L58,90 M78,108 L70,90"/>', 3, "WHT")
  + L('<path d="M14,110 L114,110"/>', 2.4, "ACC")
  + F('<circle cx="46" cy="84" r="3"/><circle cx="82" cy="84" r="3"/>', "ACC"),
"ballast_e":
  ZONE(64, 94, 44, 14) + S('<path d="M46,40 L82,40 L92,82 L36,82 Z"/><path d="M56,40 Q56,26 64,26 Q72,26 72,40" fill="none"/>')
  + L('<path d="M52,62 L76,62"/>', 3) + arrow(24, 54, 24, 82, 2.6) + arrow(104, 54, 104, 82, 2.6),
"ballast_r":
  L('<path d="M20,98 Q44,20 92,40" stroke-dasharray="4 7"/>', 2.6, "ACC")
  + G(S(CRATE), "translate(92,44) rotate(18) scale(0.55) translate(-64,-67)")
  + S('<path d="M10,104 L40,104 L34,96 L16,96 Z"/>', 3)
  + L('<path d="M78,74 L72,84 M92,74 L92,86 M106,72 L112,82"/>', 2.6),

# ---------------------------------------------------------------- Breach
"breach_passive":
  S('<path d="M30,26 L72,26 Q98,40 98,64 Q98,88 72,102 L30,102 Q46,64 30,26 Z"/>')
  + L('<path d="M14,46 L30,64 L14,82 M30,46 L46,64 L30,82"/>', 3, "WHT") + L('<path d="M78,36 Q90,64 78,92"/>', 2, "ACC"),
"breach_q":
  # Breaching Charge: a hard dash that ends in an impact.
  L('<path d="M10,48 L46,48 M4,64 L52,64 M10,80 L46,80"/>', 3, "ACC")
  + S('<path d="M50,50 L72,50 L80,64 L72,78 L50,78 Z"/>', 3)
  + HALO(94, 60, 20) + F(star(94, 60, 16, 6, 8)),
"breach_w":
  DOT(30, 64, 7) + HALO(30, 64, 16)
  + L('<path d="M48,40 Q60,64 48,88"/>', 4, "WHT") + L('<path d="M66,30 Q82,64 66,98"/>', 3.4, "ACC") + L('<path d="M86,22 Q104,64 86,106"/>', 2.6, "ACC"),
"breach_e":
  S('<path d="M64,18 L100,36 L94,74 L64,108 L34,74 L28,36 Z"/>')
  + L('<path d="M64,30 L64,96 M40,46 L88,46"/>', 2, "ACC") + F('<path d="M58,56 L64,44 L70,56 L64,90 Z"/>'),
"breach_r":
  S('<path d="M18,20 L54,20 L48,46 L58,60 L44,80 L52,108 L18,108 Z"/><path d="M110,20 L80,20 L86,40 L74,58 L84,82 L76,108 L110,108 Z"/>', 3)
  + HALO(64, 64, 22) + F(star(64, 64, 18, 7, 6)) + L('<path d="M22,40 L40,40 M22,72 L34,72 M92,52 L106,52"/>', 1.6, "ACC"),

# ---------------------------------------------------------------- Bulkhead
"bulkhead_passive":
  G(S(f'<path d="{SHIELD}"/>', 3), "translate(48,60) scale(0.62) translate(-64,-64)")
  + G(S(f'<path d="{SHIELD}"/>', 3), "translate(80,66) scale(0.62) translate(-64,-64)")
  + L('<path d="M70,62 L90,62 M80,52 L80,72"/>', 3),
"bulkhead_q":
  S('<rect x="34" y="24" width="28" height="80" rx="3"/><rect x="66" y="24" width="28" height="80" rx="3"/>', 3)
  + L('<path d="M40,34 L56,50 M40,50 L56,66 M72,34 L88,50 M72,50 L88,66"/>', 2, "ACC")
  + arrow(28, 64, 10, 64, 3, "WHT", 6) + arrow(100, 64, 118, 64, 3, "WHT", 6),
"bulkhead_w":
  # Seal Off: a sealed bulkhead door (porthole and locking bars), and the shield it gives.
  S('<rect x="26" y="20" width="58" height="86" rx="10"/>', 3.4) + RING(55, 44, 11, 2.4, "WHT")
  + L('<path d="M36,70 L74,70 M36,82 L74,82"/>', 3, "WHT") + DOT(30, 76, 3, "ACC") + DOT(80, 76, 3, "ACC")
  + S(f'<path d="{SHIELD}" transform="translate(90,82) scale(0.42) translate(-64,-64)"/>', 3),
"bulkhead_e":
  # Pressure Leak: a cracked pipe venting gas onto a slowing zone.
  S('<rect x="12" y="22" width="104" height="16" rx="5"/>', 3) + L('<path d="M60,22 L65,30 L59,38"/>', 2.4, "WHT")
  + L('<path d="M62,42 Q50,56 62,66 Q74,76 62,82 M46,46 Q38,58 46,70 M78,46 Q86,58 78,70"/>', 2.6, "ACC")
  + ZONE(62, 86, 36, 10) + DOT(34, 86, 2.6) + DOT(48, 90, 2.6) + DOT(76, 90, 2.6),
"bulkhead_r":
  # Decompression: the hatch blows and air bursts outward in a ring.
  RING(64, 62, 46, 2.4, "ACC", "6 6") + HALO(64, 62, 26) + S('<circle cx="64" cy="62" r="16"/>', 3) + RING(64, 62, 7, 2, "WHT")
  + arrow(64, 40, 64, 20, 3, "WHT", 7) + arrow(42, 62, 20, 62, 3, "WHT", 7) + arrow(86, 62, 108, 62, 3, "WHT", 7) + arrow(64, 84, 64, 104, 3, "WHT", 7)
  + L('<path d="M36,34 L44,42 M92,34 L84,42 M36,90 L44,82"/>', 2.4, "ACC"),

# ---------------------------------------------------------------- Chorus
"chorus_passive":
  S('<path d="M52,24 L52,58 Q52,72 64,72 Q76,72 76,58 L76,24 L69,24 L69,56 Q69,64 64,64 Q59,64 59,56 L59,24 Z"/><rect x="60" y="72" width="8" height="32" rx="3"/>', 3)
  + L('<path d="M38,32 Q28,46 38,60 M28,24 Q14,46 28,68"/>', 2.6, "ACC")
  + S('<path d="M20,78 L40,72 L40,90 Q38,100 30,104 Q22,100 20,90 Z"/>', 2.4)
  + L('<path d="M88,24 L98,32 L90,40 L100,48 L92,56 L102,64"/>', 2.6, "WHT")
  + L('<path d="M86,72 L96,78 L88,84 L98,90"/>', 2.2, "ACC"),
"chorus_q":
  S('<path d="M56,104 L64,46 L72,104 Z"/>', 3) + DOT(64, 40, 6) + HALO(64, 40, 16)
  + arrow(32, 70, 32, 30, 3, "ACC") + arrow(96, 70, 96, 30, 3, "ACC")
  + L('<path d="M46,30 Q40,40 46,50 M82,30 Q88,40 82,50"/>', 2),
"chorus_w":
  S('<path d="M34,22 L80,22 L94,36 L94,106 L34,106 Z"/>') + L('<path d="M80,22 L80,36 L94,36"/>', 2, "ACC")
  + L('<path d="M44,40 L70,40 M44,50 L62,50"/>', 2, "ACC")
  + F('<path d="M58,62 L70,62 L70,72 L80,72 L80,84 L70,84 L70,94 L58,94 L58,84 L48,84 L48,72 L58,72 Z"/>'),
"chorus_e":
  L('<path d="M14,64 L24,64 L30,48 L38,80 L46,40 L54,88 L62,52 L68,72 L74,64 L84,64"/>', 3, "ACC")
  + HALO(96, 64, 16) + S('<path d="M84,52 L108,64 L84,76 Z"/>', 3),
"chorus_r":
  S('<rect x="22" y="80" width="12" height="22" rx="2"/><rect x="40" y="66" width="12" height="36" rx="2"/><rect x="58" y="52" width="12" height="50" rx="2"/><rect x="76" y="36" width="12" height="66" rx="2"/>', 3)
  + HALO(96, 30, 16) + F('<path d="M92,16 L100,16 L100,26 L110,26 L110,34 L100,34 L100,44 L92,44 L92,34 L82,34 L82,26 L92,26 Z"/>'),

# ---------------------------------------------------------------- Corona
"corona_passive":
  L('<path d="M14,82 L114,82"/>', 2.6, "ACC")
  + S('<path d="M34,82 A30,30 0 0 1 94,82 Z"/>') + HALO(64, 82, 26)
  + L('<path d="M64,40 L64,28 M38,52 L30,44 M90,52 L98,44 M26,72 L16,70 M102,72 L112,70"/>', 3)
  + L('<path d="M30,96 L98,96 M44,106 L84,106"/>', 2, "ACC"),
"corona_q":
  ZONE(64, 92, 44, 14) + HALO(64, 54, 34) + S('<circle cx="64" cy="54" r="26"/>')
  + F('<circle cx="56" cy="48" r="5" fill="VOID"/><circle cx="72" cy="60" r="7" fill="VOID"/><circle cx="68" cy="42" r="3" fill="VOID"/>', "VOID"),
"corona_w":
  ZONE(64, 96, 34, 11) + L('<path d="M64,96 L64,92"/>', 2)
  + L('<path d="M84,14 L68,72 M100,20 L80,62"/>', 2.4, "ACC")
  + HALO(64, 82, 22) + S('<path d="M64,62 Q76,70 72,82 Q64,94 56,82 Q52,70 64,62 Z"/>', 3) + DOT(64, 80, 4),
"corona_e":
  S(f'<path d="{SHIELD}"/>') + L('<circle cx="64" cy="60" r="14"/>', 3)
  + L('<path d="M64,38 L64,32 M64,82 L64,88 M42,60 L36,60 M86,60 L92,60 M48,44 L44,40 M80,44 L84,40 M48,76 L44,80 M80,76 L84,80"/>', 2.4, "ACC"),
"corona_r":
  HALO(64, 64, 52) + S(star(64, 64, 50, 18, 8), 3) + F(star(64, 64, 24, 10, 8))
  + DOT(64, 64, 8),

# ---------------------------------------------------------------- Glass
"glass_passive":
  S('<path d="M64,24 L96,84 L32,84 Z"/>') + L('<path d="M10,62 L50,58"/>', 3)
  + L('<path d="M78,58 L118,40 M80,64 L118,62 M78,70 L116,86"/>', 2.6, "ACC"),
"glass_q":
  G(S('<path d="M22,64 L76,52 L106,64 L76,76 Z"/>', 3), "rotate(-30 64 64)")
  + G(L('<path d="M10,64 L64,52 L94,64 L64,76 Z"/>', 1.4, "ACC"), "rotate(-30 64 64) translate(-12,14)").replace('<g fill', '<g opacity="0.6" fill')
  + G(L('<path d="M10,64 L64,52 L94,64 L64,76 Z"/>', 1.2, "ACC"), "rotate(-30 64 64) translate(-24,28)").replace('<g fill', '<g opacity="0.35" fill'),
"glass_w":
  L('<path d="M14,90 Q50,90 64,64 Q78,38 114,38 M14,104 Q56,104 72,78 M28,74 Q46,70 54,54"/>', 2.6, "ACC")
  + S('<path d="M96,28 L116,38 L96,48 L102,38 Z"/>', 3),
"glass_e":
  HALO(64, 64, 22)
  + S('<path d="M64,64 L44,26 L74,30 Z"/><path d="M64,64 L100,46 L96,76 Z"/><path d="M64,64 L78,102 L48,96 Z"/><path d="M64,64 L28,82 L30,52 Z"/>', 3)
  + DOT(64, 64, 5),
"glass_r":
  "".join(G(S('<path d="M64,64 L70,58 L108,64 L70,70 Z"/>', 2.6), f"rotate({a} 64 64)") for a in range(-150, 180, 30))
  + HALO(64, 64, 16) + DOT(64, 64, 6),

# ---------------------------------------------------------------- Regolith (regolith)
"regolith_passive":
  S(f'<path d="{SHIELD}"/>', 3) + S('<path d="M52,48 L66,38 L80,48 L76,72 L58,78 L46,64 Z"/>', 3)
  + L('<path d="M66,38 L62,58 L76,72 M62,58 L46,64"/>', 2),
"regolith_q":
  L('<path d="M10,48 L28,48 M6,64 L24,64 M10,80 L28,80"/>', 3, "ACC")
  + S('<path d="M34,52 L84,52 L84,44 L110,64 L84,84 L84,76 L34,76 Z"/>')
  + L('<path d="M46,52 L46,76 M58,52 L58,76"/>', 2),
"regolith_w":
  HALO(64, 74, 30) + S('<path d="M14,84 L46,84 L56,70 L66,90 L76,74 L84,84 L114,84 L114,100 L14,100 Z"/>', 3)
  + L('<path d="M56,70 L60,92 M66,90 L74,100"/>', 2)
  + L('<path d="M40,58 Q30,64 40,72 M88,58 Q98,64 88,72 M30,48 Q16,64 30,80 M98,48 Q112,64 98,80"/>', 2.4, "ACC"),
"regolith_e":
  S('<path d="M64,20 L82,26 L98,36 L94,58 L98,74 L82,94 L64,106 L46,94 L30,74 L34,58 L30,36 L46,26 Z"/>')
  + L('<path d="M64,20 L64,56 L98,36 M64,56 L30,36 M64,56 L50,94 M64,56 L82,94 M64,56 L94,58 M64,56 L34,58"/>', 1.8, "ACC"),
"regolith_r":
  S('<path d="M44,22 L84,22 L84,42 L76,42 L64,112 L52,42 L44,42 Z"/>')
  + L('<path d="M54,52 L74,60 M56,66 L72,72 M58,80 L70,84 M60,94 L68,96"/>', 2.6)
  + L('<path d="M30,100 L44,94 M98,100 L84,94 M28,84 L40,82"/>', 2.6, "ACC"),

# ---------------------------------------------------------------- Ion
"ion_passive":
  L('<ellipse cx="64" cy="64" rx="44" ry="16" transform="rotate(30 64 64)"/><ellipse cx="64" cy="64" rx="44" ry="16" transform="rotate(-30 64 64)"/><ellipse cx="64" cy="64" rx="44" ry="16" transform="rotate(90 64 64)"/>', 2, "ACC")
  + HALO(64, 64, 18) + DOT(64, 64, 8) + L('<path d="M98,22 L90,34 L98,36 L90,48"/>', 2.6),
"ion_q":
  L('<path d="M14,64 L30,52 L42,74 L56,50 L68,76 L80,56 L94,66"/>', 3, "WHT")
  + L('<path d="M14,64 L30,52 L42,74 L56,50 L68,76 L80,56 L94,66"/>', 7, "ACC").replace('<g ', '<g opacity="0.45" ')
  + HALO(100, 64, 18) + S('<circle cx="100" cy="64" r="10"/>', 3),
"ion_w":
  ZONE(64, 98, 42, 12)
  + S('<path d="M30,62 Q22,62 22,52 Q22,40 36,40 Q40,24 58,24 Q74,24 80,36 Q96,32 102,46 Q108,62 92,62 Z"/>')
  + L('<path d="M46,66 L38,82 L48,82 L42,96 M80,66 L74,78 L84,78 L78,92"/>', 2.8, "WHT"),
"ion_e":
  # Static Fan: a 60-degree fan thrown up from Ion's palm, arcs crackling inside it.
  HALO(64, 100, 18)
  + S('<path d="M64,104 L30,40 Q64,22 98,40 Z"/>')
  + L('<path d="M64,104 L64,36 M64,104 L46,42 M64,104 L82,42"/>', 1.6, "ACC").replace('<g ', '<g opacity="0.7" ')
  + L('<path d="M40,52 L50,58 L46,66 L58,70 M88,52 L78,58 L82,66 L70,70 M60,44 L68,52 L60,58"/>', 2.6, "WHT")
  + DOT(64, 104, 6),
"ion_r":
  # Ion Storm: a wide bowed wall of static rolling forward, chevrons behind it.
  HALO(64, 52, 46)
  + S('<path d="M14,58 Q64,30 114,58 L114,70 Q64,42 14,70 Z"/>')
  + L('<path d="M24,52 L32,40 L36,48 L44,34 M58,40 L64,26 L68,36 L74,22 M86,36 L94,28 L96,38 L104,32"/>', 2.6, "WHT")
  + L('<path d="M34,92 L64,78 L94,92 M40,108 L64,96 L88,108"/>', 3, "ACC")
  + L('<path d="M14,64 Q64,36 114,64"/>', 1.6, "WHT"),

# ---------------------------------------------------------------- Cordon (cordon)
"cordon_passive":
  RING(50, 50, 18, 4, "ACC") + RING(78, 50, 18, 4, "WHT")
  + G(S(f'<path d="{SHIELD}"/>', 3), "translate(64,86) scale(0.42) translate(-64,-64)"),
"cordon_q":
  S('<circle cx="26" cy="96" r="10"/>', 3) + L('<path d="M34,88 L86,40"/>', 2.6, "ACC")
  + L('<path d="M34,88 L86,40"/>', 2.6, "WHT").replace('stroke-width="2.6"', 'stroke-width="2.6" stroke-dasharray="2 8"')
  + S('<path d="M86,40 L82,26 L96,30 L102,24 L104,32 L96,44 Z"/>', 3) + HALO(94, 34, 14),
"cordon_w":
  S(hexa(42, 46, 16) + hexa(70, 30, 16) + hexa(70, 62, 16) + hexa(42, 78, 16) + hexa(98, 46, 16) + hexa(98, 78, 16), 2.6)
  + L('<path d="M64,104 L64,116"/>', 2),
"cordon_e":
  ZONE(64, 94, 44, 14) + S('<path d="M50,26 L78,26 L82,94 L46,94 Z"/>')
  + L('<path d="M54,44 L74,44 M54,60 L74,60 M54,76 L74,76"/>', 2, "ACC")
  + L('<path d="M30,82 L22,72 M98,82 L106,72"/>', 2.6),
"cordon_r":
  L('<path d="M14,98 A50,50 0 0 1 114,98"/>', 3, "ACC")
  + S('<path d="M40,98 L40,56 L48,56 L48,48 L56,48 L56,56 L72,56 L72,48 L80,48 L80,56 L88,56 L88,98 Z"/>')
  + L('<path d="M58,98 L58,80 Q64,72 70,80 L70,98"/>', 2.2) + DOT(64, 66, 3),

# ---------------------------------------------------------------- Keel
"keel_passive":
  RING(64, 64, 46, 1.8, "ACC", "3 6")
  + S('<path d="M30,60 L66,60 L60,74 Q48,82 36,74 Z"/>', 3) + L('<path d="M48,60 L48,86"/>', 3, "ACC")
  + G(S('<path d="M0,-11 L26,0 L0,11 L6,0 Z"/>', 3), "translate(78,40)")
  + L('<path d="M60,32 L72,40 M58,48 L70,44"/>', 2.2, "WHT")
  + HALO(90, 40, 12),
"keel_q":
  S('<rect x="12" y="54" width="22" height="20" rx="4"/>', 3)
  + L('<path d="M34,64 Q56,52 78,64" stroke-dasharray="4 4"/>', 2.6, "ACC")
  + L('<path d="M78,52 Q90,52 92,64 Q90,76 78,76"/>', 3.4, "WHT")
  + G(S('<path d="M0,-10 L24,0 L0,10 L6,0 Z"/>', 3), "translate(96,64) rotate(180)")
  + arrow(64, 92, 36, 92, 2.6, "ACC", 7),
"keel_w":
  L('<path d="M10,46 L34,46 M6,62 L30,62 M10,78 L34,78"/>', 3, "ACC")
  + S(f'<path d="{SHIELD}" transform="translate(72,60) scale(0.7) translate(-64,-64)"/>')
  + L('<path d="M72,40 L72,82"/>', 2) + L('<path d="M40,108 L112,108"/>', 2.4, "ACC")
  + F('<path d="M100,24 L112,30 L100,36 Z"/>', "WHT"),
"keel_e":
  S('<circle cx="64" cy="28" r="8" fill="none"/><path d="M60,36 L68,36 L68,96 L60,96 Z"/><path d="M46,48 L82,48"/>', 4)
  + L('<path d="M30,74 Q32,100 64,104 Q96,100 98,74 M24,80 L30,72 L38,78 M104,80 L98,72 L90,78"/>', 4, "ACC")
  + ZONE(64, 108, 34, 7),
"keel_r":
  HALO(64, 62, 26) + S(f'<path d="{SHIELD}" transform="translate(64,62) scale(0.56) translate(-64,-64)"/>')
  + L('<path d="M64,48 L64,80 M50,62 L78,62"/>', 2.2, "WHT")
  + arrow(18, 22, 44, 44, 2.6, "ACC", 7) + arrow(110, 22, 84, 44, 2.6, "ACC", 7) + arrow(16, 96, 42, 80, 2.6, "ACC", 7)
  + F('<circle cx="14" cy="18" r="4"/><circle cx="114" cy="18" r="4"/><circle cx="12" cy="100" r="4"/>', "WHT"),

# ---------------------------------------------------------------- Kite
"kite_passive":
  S('<path d="M26,82 Q40,34 100,28 Q80,46 82,58 Q66,58 62,70 Q48,70 44,82 Z"/>', 3)
  + L('<path d="M30,98 Q60,86 80,96 Q96,104 108,92 M50,108 Q70,100 86,108"/>', 2.6, "ACC"),
"kite_q":
  S('<rect x="22" y="56" width="30" height="18" rx="5"/><path d="M18,52 L56,52 M18,78 L56,78"/>', 3)
  + F('<circle cx="18" cy="52" r="3"/><circle cx="56" cy="52" r="3"/>')
  + "".join(S(f'<path d="M{x},{y - 4} L{x + 14},{y} L{x},{y + 4} Z"/>', 2.4) for x, y in ((70, 46), (82, 64), (70, 82)))
  + L('<path d="M58,46 L66,46 M66,64 L78,64 M58,82 L66,82"/>', 2, "ACC"),
"kite_w":
  S('<path d="M68,34 L100,64 L68,94 L80,64 Z"/>', 3) + S('<path d="M40,34 L72,64 L40,94 L52,64 Z"/>', 3)
  + L(f'<path d="{FLAME}" transform="translate(28,64) rotate(-90) scale(0.32) translate(-64,-60)"/>', 2.4, "WHT"),
"kite_e":
  S('<path d="M30,56 L80,56 L80,72 L30,72 Z"/><path d="M40,72 L52,72 L48,90 L36,90 Z"/>', 3)
  + HALO(92, 64, 20) + F(star(94, 64, 14, 5, 6)) + arrow(52, 34, 18, 34, 3, "ACC", 7),
"kite_r":
  ZONE(64, 94, 44, 14)
  + "".join(S(f'<rect x="{x - 8}" y="{y - 4}" width="16" height="8" rx="2"/>', 2) + L(f'<path d="M{x - 12},{y - 6} L{x + 12},{y - 6}"/>', 1.6) for x, y in ((34, 34), (64, 24), (94, 34), (48, 50), (80, 50)))
  + L('<path d="M34,40 L40,80 M64,30 L64,84 M94,40 L88,80"/>', 1.6, "ACC").replace('<g ', '<g stroke-dasharray="3 5" '),

# ---------------------------------------------------------------- Lumen
"lumen_passive":
  S(hexa(64, 64, 40)) + RING(64, 64, 28, 1.6, "ACC", "3 5")
  + F('<path d="M58,44 L70,44 L70,58 L84,58 L84,70 L70,70 L70,84 L58,84 L58,70 L44,70 L44,58 L58,58 Z"/>'),
"lumen_q":
  L('<path d="M14,92 L56,72 M20,104 L54,84"/>', 2.4, "ACC")
  + HALO(78, 52, 28) + S(star(78, 52, 30, 8, 4), 3) + DOT(78, 52, 5),
"lumen_w":
  S(hexa(40, 44, 10) + hexa(30, 70, 8) + hexa(52, 92, 9) + hexa(94, 40, 8) + hexa(100, 70, 10), 2.4)
  + HALO(64, 64, 20) + F('<path d="M58,48 L70,48 L70,58 L80,58 L80,70 L70,70 L70,80 L58,80 L58,70 L48,70 L48,58 L58,58 Z"/>'),
"lumen_e":
  L('<ellipse cx="64" cy="28" rx="26" ry="8"/>', 3.4, "WHT")
  + S(f'<path d="{SHIELD}" transform="translate(64,74) scale(0.68) translate(-64,-64)"/>')
  + L('<path d="M64,62 L64,90"/>', 2, "ACC"),
"lumen_r":
  HALO(64, 64, 40) + RING(64, 64, 40, 2, "ACC", "2 7")
  + L('<path d="M48,44 A26,26 0 1 0 80,44"/>', 5) + L('<path d="M64,30 L64,62"/>', 5)
  + F('<circle cx="64" cy="22" r="3"/><circle cx="104" cy="64" r="3"/><circle cx="24" cy="64" r="3"/><circle cx="64" cy="106" r="3"/>', "ACC"),

# ---------------------------------------------------------------- Monolith
"monolith_passive":
  RING(64, 64, 48, 2, "ACC", "3 7")
  + S('<path d="M48,108 L52,26 L76,20 L80,108 Z"/>') + L('<path d="M52,26 L64,34 L76,20 M64,34 L64,108"/>', 1.6, "ACC")
  + HALO(64, 66, 18) + DOT(64, 66, 6),
"monolith_q":
  L('<ellipse cx="64" cy="64" rx="48" ry="18"/>', 2, "ACC") + L('<ellipse cx="64" cy="66" rx="32" ry="11"/>', 2.4, "ACC")
  + L('<ellipse cx="64" cy="68" rx="16" ry="5"/>', 2.6) + HALO(64, 70, 14)
  + arrow(18, 30, 42, 50, 2.4, "WHT", 6) + arrow(110, 30, 86, 50, 2.4, "WHT", 6)
  + arrow(64, 104, 64, 84, 2.4, "WHT", 6),
"monolith_w":
  S(hexa(64, 64, 42), 6) + L(hexa(64, 64, 28), 2, "ACC") + DOT(64, 64, 7) + HALO(64, 64, 18)
  + L('<path d="M64,10 L64,18 M110,37 L103,41 M110,91 L103,87 M64,118 L64,110 M18,91 L25,87 M18,37 L25,41"/>', 2.4, "ACC"),
"monolith_e":
  # Gravity Hook: a hook and chain flung from the monolith, reeling an enemy back.
  S('<path d="M14,104 L18,28 L36,24 L40,104 Z"/>', 3)
  + L('<path d="M40,58 L88,58"/>', 3, "WHT").replace('stroke-width="3"', 'stroke-width="3" stroke-dasharray="6 4"')
  + L('<path d="M88,58 Q106,58 106,44 Q106,30 92,32"/>', 4.4, "ACC") + F('<path d="M92,32 L100,26 L100,38 Z"/>', "ACC")
  + arrow(100, 80, 56, 80, 2.6, "ACC", 7),
"monolith_r":
  L('<ellipse cx="64" cy="64" rx="52" ry="16" transform="rotate(-18 64 64)"/>', 3, "ACC") + HALO(64, 64, 34)
  + '<circle cx="64" cy="64" r="20" fill="VOID" stroke="WHT" stroke-width="3" filter="url(#g1)"/>'
  + L('<path d="M14,80 A52,16 -18 0 0 112,48"/>', 4, "ACC")
  + L('<path d="M64,14 Q96,20 98,44 M64,114 Q32,108 30,84"/>', 2.4, "WHT")
  + F('<path d="M98,44 L92,36 L104,36 Z M30,84 L36,92 L24,92 Z"/>', "WHT"),

# ---------------------------------------------------------------- Null
"null_passive":
  L('<path d="M30,82 A38,38 0 1 1 64,102"/>', 3, "ACC") + L('<path d="M22,74 L30,84 L40,76"/>', 3, "ACC")
  + S('<path d="M60,34 L68,34 L70,74 L64,86 L58,74 Z"/><rect x="50" y="74" width="28" height="5" rx="2"/>', 3),
"null_q":
  S('<path d="M22,108 L22,30 Q22,20 32,20 L56,20 Q66,20 66,30 L66,108 Z"/>', 3)
  + '<path d="M30,104 L30,32 Q30,28 34,28 L54,28 Q58,28 58,32 L58,104 Z" fill="VOID"/>'
  + HALO(90, 50, 18) + S('<path d="M90,32 L104,50 L90,68 L76,50 Z"/>', 3)
  + L('<path d="M60,46 L70,46 M60,56 L70,56"/>', 2, "ACC")
  + L(f'<path d="{SHIELD}" transform="translate(90,76) scale(0.28) translate(-64,-64)"/>', 2.6, "WHT"),
"null_w":
  HALO(80, 44, 22) + '<circle cx="80" cy="44" r="14" fill="VOID" stroke="ACC" stroke-width="3" filter="url(#g1)"/>'
  + S('<path d="M26,104 Q36,60 72,36 Q52,66 40,108 Z"/>', 3) + L('<path d="M34,96 Q44,66 66,44"/>', 2),
"null_e":
  # Void Cut: a narrow cone slash with the bright true-damage line down its center.
  '<path d="M16,64 L102,40 L102,84 Z" fill="ACC" opacity="0.28" filter="url(#g1)"/>'
  + L('<path d="M16,64 L102,40 M16,64 L102,84"/>', 2.6, "ACC")
  + L('<path d="M16,64 L110,64"/>', 4.4, "WHT") + DOT(16, 64, 6, "ACC"),
"null_r":
  # Event Void: a tear in space with the burst's charges orbiting it (three
  # void shards, one lit brighter for the next recast) and the dash slicing in.
  HALO(64, 66, 38) + '<circle cx="64" cy="66" r="24" fill="VOID" stroke="ACC" stroke-width="4" filter="url(#g1)"/>'
  + RING(64, 66, 34, 1.6, "ACC", "3 5") + RING(64, 66, 13, 2, "WHT")
  + S('<path d="M64,14 L72,24 L64,34 L56,24 Z"/>', 2.6)
  + S('<path d="M22,40 L32,46 L28,58 L18,52 Z"/>', 2.2).replace('<g ', '<g opacity="0.8" ')
  + S('<path d="M106,40 L110,52 L100,58 L96,46 Z"/>', 2.2).replace('<g ', '<g opacity="0.8" ')
  + F('<path d="M64,19 L68,24 L64,29 L60,24 Z"/>', "WHT")
  + S('<path d="M16,112 L92,40 L102,34 L96,44 L22,116 Z"/>', 2.6) + L('<path d="M28,104 L90,46"/>', 2),

# ---------------------------------------------------------------- Rime
"rime_passive":
  flake(56, 56, 32, 3) + HALO(56, 56, 14)
  + F('<rect x="34" y="100" width="12" height="6" rx="2"/><rect x="52" y="100" width="12" height="6" rx="2"/><rect x="70" y="100" width="12" height="6" rx="2"/>', "ACC"),
"rime_q":
  S('<path d="M14,96 L80,46 L112,22 L90,56 L28,110 Z"/>', 3)
  + L('<path d="M30,98 L94,44"/>', 2) + L('<path d="M54,60 L48,48 M70,48 L66,36 M44,88 L32,84"/>', 2.4, "ACC"),
"rime_w":
  ZONE(64, 92, 46, 15) + flake(64, 52, 30, 3.2) + HALO(64, 52, 16),
"rime_e":
  S(f'<path d="{SHIELD}"/>') + flake(64, 60, 20, 2.4)
  + L('<path d="M30,32 L22,24 M98,32 L106,24"/>', 2.4, "ACC"),
"rime_r":
  S('<path d="M30,40 L64,24 L98,40 L98,88 L64,104 L30,88 Z"/>') + L('<path d="M30,40 L64,56 L98,40 M64,56 L64,104"/>', 2, "ACC")
  + L('<path d="M44,54 L52,70 M80,66 L86,78"/>', 2.4) + F(star(98, 30, 9, 3, 4) + star(24, 92, 7, 2.5, 4)),

# ---------------------------------------------------------------- Rivet
"rivet_passive":
  S('<path d="M24,46 L104,46 L104,56 L84,62 L80,78 L94,94 L34,94 L48,78 L44,62 L24,56 Z"/>')
  + L('<path d="M30,26 L40,36 M64,18 L64,32 M98,26 L88,36"/>', 3, "ACC"),
"rivet_q":
  S('<path d="M52,74 Q52,58 64,58 Q76,58 76,74 Z"/><rect x="60" y="74" width="8" height="30"/>', 3)
  + S('<rect x="26" y="20" width="44" height="22" rx="4" transform="rotate(-20 48 31)"/><rect x="76" y="14" width="10" height="44" rx="3" transform="rotate(-20 48 31)"/>', 3)
  + L('<path d="M36,62 L44,66 M92,62 L84,66 M40,52 L48,58"/>', 2.6),
"rivet_w":
  DASHES(44) + S('<path d="M44,92 Q40,46 70,36 Q96,32 102,56 L102,72 Q90,64 76,68 Q64,74 66,92 Z"/>')
  + L('<path d="M52,70 Q54,50 72,44 M58,84 Q58,64 76,56"/>', 2, "ACC") + F(star(112, 44, 10, 4, 4)),
"rivet_e":
  L('<path d="M64,64 m-30,0 a30,30 0 1 1 30,30 a18,18 0 1 1 18,-18"/>', 3, "ACC")
  + arrow(64, 104, 64, 18, 3.4, "WHT", 9),
"rivet_r":
  S('<rect x="18" y="48" width="56" height="32" rx="5"/><rect x="74" y="56" width="18" height="16" rx="2"/><path d="M30,80 L46,80 L42,104 L28,104 Z"/>', 3)
  + L('<path d="M28,58 L60,58 M28,68 L52,68"/>', 2, "ACC")
  + HALO(104, 64, 16) + F(star(104, 64, 14, 5, 6)),

# ---------------------------------------------------------------- Salvor
"salvor_passive":
  S('<rect x="20" y="52" width="36" height="22" rx="11" fill="none"/><rect x="46" y="52" width="36" height="22" rx="11" fill="none"/><rect x="72" y="52" width="36" height="22" rx="11" fill="none"/>', 5)
  + L('<path d="M30,90 L30,104 L22,98 M98,90 L98,104 L106,98"/>', 2.6),
"salvor_q":
  L('<path d="M30,104 Q60,90 76,56"/>', 3, "ACC")
  + S('<path d="M74,54 L84,54 L84,34 Q84,18 70,18 Q58,18 56,28 L64,28 Q66,24 70,24 Q78,24 78,34 L78,54 Z"/>', 3)
  + S('<rect x="88" y="10" width="26" height="58" rx="3"/>', 3) + L('<path d="M92,22 L110,22 M92,38 L110,38 M92,54 L110,54"/>', 1.8, "WHT")
  + RING(28, 106, 7, 3, "WHT"),
"salvor_w":
  S(f'<path d="{SHIELD}" transform="translate(64,54) scale(0.78) translate(-64,-64)"/>', 3) + S('<rect x="48" y="38" width="32" height="28" rx="3"/>', 2.6)
  + F('<circle cx="53" cy="43" r="2.2"/><circle cx="75" cy="43" r="2.2"/><circle cx="53" cy="61" r="2.2"/><circle cx="75" cy="61" r="2.2"/>')
  + L('<path d="M24,108 L42,90 M104,108 L86,90 M50,112 L56,96 M78,112 L72,96"/>', 3, "ACC")
  + L('<path d="M14,114 L114,114"/>', 2.2, "WHT"),
"salvor_e":
  HALO(64, 64, 18) + DOT(64, 64, 7)
  + S('<path d="M22,30 L52,30 L52,40 L36,40 L36,88 L52,88 L52,98 L22,98 Z"/><path d="M106,30 L76,30 L76,40 L92,40 L92,88 L76,88 L76,98 L106,98 Z"/>', 3)
  + arrow(28, 64, 46, 64, 2.6, "WHT", 6) + arrow(100, 64, 82, 64, 2.6, "WHT", 6),
"salvor_r":
  S('<circle cx="64" cy="64" r="26"/>', 4) + L('<circle cx="64" cy="64" r="16"/>', 2, "ACC") + DOT(64, 64, 5)
  + arrow(14, 30, 34, 44, 3, "WHT", 7) + arrow(114, 30, 94, 44, 3, "WHT", 7) + arrow(14, 98, 34, 84, 3, "WHT", 7),

# ---------------------------------------------------------------- Shear
"shear_passive":
  S('<path d="M22,98 L94,26 L104,24 L102,34 L30,106 Z"/>', 3) + L('<path d="M34,94 L98,30"/>', 2.4)
  + S('<path d="M58,74 Q58,86 62,92 Q66,86 66,74 Z M78,54 Q78,64 82,68 Q86,64 86,54 Z"/>', 2.4),
"shear_q":
  HALO(64, 64, 20) + S(star(64, 64, 42, 32, 16), 3) + L('<circle cx="64" cy="64" r="22"/>', 2, "ACC")
  + S('<circle cx="64" cy="64" r="9"/>', 3) + L('<path d="M64,14 Q100,18 112,50"/>', 2.4).replace('<g ', '<g opacity="0.8" '),
"shear_w":
  L('<path d="M28,28 L100,100"/>', 8, "ACC").replace('<g ', '<g opacity="0.6" ') + L('<path d="M28,28 L100,100"/>', 3)
  + L('<path d="M100,28 L28,100"/>', 8, "ACC").replace('<g ', '<g opacity="0.6" ') + L('<path d="M100,28 L28,100"/>', 3)
  + HALO(64, 64, 16),
"shear_e":
  S('<path d="M82,52 L110,64 L82,76 Z"/>', 3)
  + L(f'<path d="{FLAME}" transform="translate(48,64) rotate(-90) scale(0.55) translate(-64,-60)"/>', 3, "ACC")
  + L('<path d="M14,44 L32,48 M14,84 L32,80"/>', 2.4),
"shear_r":
  # Molten Rush: a toothed saw prow rams forward and leaves a burning seam.
  L('<path d="M8,98 L24,92 L34,100 L48,90 L60,98 L74,90 L86,96"/>', 8, "ACC").replace('<g ', '<g opacity="0.5" ')
  + L('<path d="M8,98 L24,92 L34,100 L48,90 L60,98 L74,90 L86,96"/>', 2.4)
  + S('<path d="M26,90 Q28,78 33,74 Q34,82 38,86 Z M52,88 Q55,74 61,70 Q61,80 65,84 Z"/>', 2.2)
  + HALO(84, 48, 26)
  + S('<path d="M50,24 L74,24 L82,30 L88,28 L94,36 L100,36 L104,44 L112,46 L112,50 L104,52 L100,60 L94,60 L88,68 L82,66 L74,72 L50,72 L60,48 Z"/>', 3.2)
  + L('<path d="M64,36 L84,36 M66,48 L96,48 M64,60 L84,60"/>', 2.2)
  + L('<path d="M10,30 L40,32 M6,48 L46,48 M10,66 L40,64"/>', 2.6, "ACC")
  + DOT(116, 34, 2.6) + DOT(118, 62, 2.2) + DOT(122, 48, 1.8),

# ---------------------------------------------------------------- Vesper
"vesper_passive":
  RING(64, 64, 34, 3, "ACC") + L('<path d="M64,18 L64,46 M64,82 L64,110 M18,64 L46,64 M82,64 L110,64"/>', 3)
  + DOT(64, 64, 4) + HALO(64, 64, 12),
"vesper_q":
  L('<path d="M12,64 L80,64"/>', 7, "ACC").replace('<g ', '<g opacity="0.45" ') + L('<path d="M12,64 L80,64 M22,56 L70,56 M22,72 L70,72"/>', 1.6, "ACC")
  + S('<path d="M78,56 L100,56 Q116,58 118,64 Q116,70 100,72 L78,72 Z"/>', 3),
"vesper_w":
  RING(64, 72, 44, 1.6, "ACC", "4 6") + S('<ellipse cx="64" cy="72" rx="28" ry="14"/>')
  + L('<path d="M64,58 L64,44 M44,62 L38,52 M84,62 L90,52"/>', 2.6) + DOT(64, 70, 5) + DOT(64, 42, 3.5, "ACC"),
"vesper_e":
  S('<path d="M22,88 A42,42 0 0 1 106,88 Z"/>') + L('<path d="M30,80 A34,34 0 0 1 50,52"/>', 3, "ACC")
  + L('<path d="M78,52 A34,34 0 0 1 98,80"/>', 3, "#FF6B6B") + L('<path d="M64,88 L92,58"/>', 3.4) + DOT(64, 88, 5),
"vesper_r":
  S('<rect x="50" y="10" width="28" height="14" rx="3"/><path d="M34,14 L50,14 M78,14 L94,14"/>', 3)
  + L('<path d="M64,24 L64,90"/>', 10, "ACC").replace('<g ', '<g opacity="0.5" ') + L('<path d="M64,24 L64,90"/>', 3)
  + ZONE(64, 96, 30, 9) + HALO(64, 94, 18),

# ---------------------------------------------------------------- utility spells
"spell_barrier_pulse":
  S('<path d="M20,90 Q20,36 64,36 Q108,36 108,90 Z"/>', 3) + L('<path d="M34,90 Q34,52 64,52 Q94,52 94,90"/>', 2, "ACC")
  + L('<path d="M10,96 L118,96"/>', 2.4) + DOT(64, 80, 5) + HALO(64, 80, 16),
"spell_jammer":
  S('<path d="M56,104 L64,58 L72,104 Z"/>', 3) + DOT(64, 52, 6)
  + L('<path d="M44,40 A26,26 0 0 1 84,40 M34,30 A40,40 0 0 1 94,30"/>', 2.4, "ACC")
  + L('<path d="M26,22 L102,98"/>', 4, "WHT"),
"spell_relay_transit":
  S('<path d="M30,104 L38,54 L50,54 L54,104 Z"/>', 3) + DOT(44, 46, 5)
  + L('<path d="M58,40 Q84,10 100,48"/>', 2.6, "ACC").replace('stroke-width="2.6"', 'stroke-width="2.6" stroke-dasharray="4 6"')
  + arrow(94, 36, 100, 50, 2.6, "WHT", 7) + ZONE(96, 70, 18, 6) + DOT(96, 70, 4),
"spell_revive":
  ZONE(64, 98, 40, 12) + HALO(64, 54, 30)
  + S('<path d="M64,20 L88,50 L74,50 L74,90 L54,90 L54,50 L40,50 Z"/>'),
"spell_salvage_claw":
  S('<rect x="56" y="14" width="16" height="30" rx="3"/><path d="M60,44 L36,62 L42,94 L50,92 L46,66 L64,54 L82,66 L78,92 L86,94 L92,62 L68,44 Z"/>', 3)
  + DOT(64, 84, 6) + HALO(64, 84, 14),
"spell_sprint_jets":
  S('<path d="M60,30 L92,30 L98,64 L54,64 Z"/><path d="M60,64 L68,64 L64,76 Z M80,64 L88,64 L84,76 Z"/>', 3)
  + F('<path d="M64,78 L60,94 L68,94 Z M84,78 L80,98 L88,98 Z"/>', "ACC")
  + L('<path d="M14,40 L44,40 M20,54 L46,54 M14,68 L40,68"/>', 2.6, "ACC"),
"spell_system_purge":
  L('<path d="M64,64 m-34,0 a34,34 0 0 1 58,-24 M64,64 m34,0 a34,34 0 0 1 -58,24"/>', 4, "ACC")
  + L('<path d="M90,26 L92,42 L76,42 M38,102 L36,86 L52,86"/>', 4, "ACC")
  + HALO(64, 64, 18) + F(star(64, 64, 14, 5, 4)),
})

# Nebula-Touched update package: Wane, Vigil, Hush, Spall, Crucible.
GLYPHS.update({
# Wane: Halcyon mage of dusk and darkness.
"wane_q":
  F('<circle cx="40" cy="64" r="20"/>', "ACC") + F('<circle cx="47" cy="58" r="17"/>', "#05060c")
  + arrow(58, 64, 104, 64, 4, "WHT", 10) + L('<path d="M30,50 L14,46 M30,78 L14,82"/>', 2.4, "ACC"),
"wane_w":
  ZONE(64, 80, 46, 18) + F('<ellipse cx="64" cy="80" rx="32" ry="11"/>', "#05060c")
  + L('<path d="M40,66 Q44,46 52,40 M64,62 Q64,38 70,30 M88,66 Q86,48 80,42"/>', 3, "ACC"),
"wane_e":
  RING(34, 86, 14, 2.4, "ACC", "4 4") + F(star(90, 36, 16, 6, 4))
  + L('<path d="M40,78 Q60,40 82,40"/>', 2.6, "ACC") + DOT(34, 86, 4, "ACC"),
"wane_r":
  F('<circle cx="64" cy="58" r="34"/>', "ACC") + F('<circle cx="78" cy="48" r="30"/>', "#05060c")
  + L('<path d="M24,58 Q64,84 104,58"/>', 3) + DOT(64, 72, 6) + HALO(64, 72, 12),
"wane_passive":
  L('<path d="M22,64 Q64,30 106,64 Q64,98 22,64 Z"/>', 4) + F('<circle cx="64" cy="64" r="12"/>', "ACC")
  + L('<path d="M30,96 L98,32"/>', 4, "WHT"),
# Vigil: Halcyon fighter of crystal shards. Q = Close the Gap (dash), E = Shard Lash.
"vigil_e":
  S('<path d="M20,90 Q50,70 70,50 L104,24"/>', 4)
  + F('<path d="M98,18 L110,22 L104,34 Z M74,40 L84,44 L78,54 Z M50,62 L60,66 L54,76 Z"/>', "ACC"),
"vigil_w":
  # Breakwater: an empowered blade strike with a wave crashing off it (slow).
  HALO(76, 44, 22)
  + S('<path d="M30,100 L42,88 L86,34 L98,22 L94,38 L50,94 L38,106 Z"/>', 3) + L('<path d="M44,92 L90,34"/>', 2, "WHT")
  + L('<path d="M10,72 Q22,52 40,60 Q30,64 34,76"/>', 3.4, "ACC") + L('<path d="M14,86 Q26,76 36,82"/>', 2.4, "ACC")
  + DOT(46, 52, 2.6) + DOT(54, 62, 2.2),
"vigil_q":
  F('<path d="M22,56 L66,56 L66,44 L92,64 L66,84 L66,72 L22,72 Z"/>', "ACC") + DASHES(40).replace("ACC", "WHT")
  + RING(100, 64, 10, 2.4, "WHT"),
"vigil_r":
  F('<path d="M64,16 L80,48 L64,100 L48,48 Z"/>') + F('<path d="M32,40 L42,58 L34,84 L26,58 Z M96,40 L106,58 L98,84 L90,58 Z"/>', "ACC")
  + HALO(64, 58, 30),
"vigil_passive":
  HALO(80, 42, 22)
  + S('<path d="M30,104 L44,90 L84,34 L96,22 L92,40 L52,96 L38,108 Z"/>', 3)
  + L('<path d="M46,92 L88,34"/>', 2, "WHT")
  + L('<path d="M22,82 L34,94 M26,74 L18,66 M40,100 L48,110"/>', 2.6, "ACC")
  + F('<path d="M104,52 L108,62 L118,66 L108,70 L104,80 L100,70 L90,66 L100,62 Z"/>', "WHT"),
# Hush: Halcyon assassin of static and silence.
"hush_q":
  F(f'<path d="{BOLT}"/>', "ACC")
  + L('<path d="M18,40 L38,40 M14,56 L34,56"/>', 2.4),
"hush_w":
  ZONE(64, 84, 42, 14) + S('<path d="M40,46 L52,46 L66,32 L66,82 L52,68 L40,68 Z"/>', 3.4)
  + L('<path d="M78,42 L100,72 M100,42 L78,72"/>', 4, "ACC"),
"hush_e":
  RING(32, 84, 12, 2.4, "ACC", "3 4") + RING(92, 40, 14, 3, "WHT")
  + L('<path d="M42,76 L56,62 L50,58 L66,48 L60,44 L80,40"/>', 3, "ACC"),
"hush_r":
  S('<path d="M40,64 a24,24 0 1 1 48,0"/>', 4) + L('<path d="M26,92 L102,36"/>', 4, "ACC")
  + L('<path d="M48,84 L52,84 M62,84 L66,84 M76,84 L80,84"/>', 4),
"hush_passive":
  DOT(64, 60, 10) + RING(64, 60, 22, 2.4, "ACC", "4 5") + RING(64, 60, 36, 2, "ACC", "2 7")
  + L('<path d="M28,100 L100,28"/>', 3),
# Spall: Kestrel marksman, shrapnel and grit.
"spall_q":
  S('<path d="M14,64 L70,64"/>', 4) + F('<path d="M70,56 L86,64 L70,72 Z"/>')
  + F('<path d="M92,48 L100,52 L94,58 Z M96,66 L106,68 L98,74 Z M90,78 L96,86 L88,86 Z"/>', "ACC"),
"spall_w":
  S('<path d="M34,74 L76,52 L82,60 L40,82 Z"/>', 3.4) + F('<circle cx="86" cy="50" r="7"/>', "ACC")
  + arrow(70, 98, 26, 98, 3.4, "ACC", 9),
"spall_e":
  F(f'<path d="{FLAME}"/>', "ACC") + L('<path d="M36,100 L92,28"/>', 3.4) + L('<path d="M40,86 L52,90 M58,64 L70,68"/>', 2.4),
"spall_r":
  ZONE(64, 90, 42, 14) + F('<path d="M40,84 L52,48 L64,62 L76,36 L90,84 Z"/>', "ACC")
  + F('<path d="M30,40 L36,44 L30,48 Z M98,30 L104,36 L96,38 Z M64,20 L70,26 L62,28 Z"/>'),
"spall_passive":
  S(hexa(64, 64, 34), 4) + L('<path d="M64,30 L58,52 L72,64 L60,98 M72,64 L96,70"/>', 3, "ACC"),
# Crucible: Kestrel warden of slag and forges.
"crucible_q":
  S('<path d="M30,42 L74,42 L66,64 L38,64 Z"/>', 3.4) + L('<path d="M74,42 L100,26"/>', 4)
  + F('<path d="M40,64 Q34,88 20,96 Q46,90 58,70 Z"/>', "ACC"),
"crucible_w":
  S(f'<path d="{SHIELD}"/>', 4) + F('<path d="M44,60 L84,60 L80,74 L48,74 Z M56,74 L72,74 L76,88 L52,88 Z"/>', "ACC"),
"crucible_e":
  F('<path d="M20,64 Q40,50 60,64 Q80,78 100,64 L100,72 Q80,86 60,72 Q40,58 20,72 Z"/>', "ACC")
  + flake(88, 36, 14, 2.6) + L('<path d="M30,96 L44,86 M48,100 L60,88"/>', 2.4),
"crucible_r":
  ZONE(64, 90, 46, 16) + S('<path d="M30,48 L98,48 L88,84 L40,84 Z"/>', 4)
  + F('<path d="M36,56 L92,56 L86,76 L42,76 Z"/>', "ACC") + L('<path d="M50,40 Q46,30 52,22 M74,40 Q70,30 76,22"/>', 2.6),
"crucible_passive":
  S('<path d="M64,22 L64,78"/>', 5) + F('<circle cx="64" cy="88" r="14"/>', "ACC")
  + L('<path d="M30,44 L48,44 M80,44 L98,44 M34,60 L48,60 M80,60 L94,60"/>', 3),
# Capcom: Home enchanter, supply crates and comms.
"capcom_q":
  S(CRATE, 3.4) + L('<path d="M38,60 L90,60 M64,44 L64,90"/>', 2.4, "ACC")
  + L('<path d="M64,8 L64,32 M56,24 L64,34 L72,24"/>', 3, "ACC"),
"capcom_w":
  S('<path d="M18,52 L36,52 L52,40 L52,88 L36,76 L18,76 Z"/>', 3.4)
  + L('<path d="M64,50 Q72,64 64,78 M76,42 Q90,64 76,86 M88,34 Q108,64 88,94"/>', 3, "ACC"),
"capcom_e":
  RING(64, 84, 20, 2.6, "ACC") + RING(64, 84, 31, 2.2, "ACC", "4 5")
  + S('<path d="M51,16 L77,16 L77,38 L51,38 Z"/>', 3.2) + L('<path d="M64,40 L64,62 M55,53 L64,64 L73,53"/>', 3.4, "ACC")
  + DOT(64, 84, 6),
"capcom_r":
  S('<rect x="14" y="70" width="30" height="28" rx="3"/><rect x="49" y="40" width="30" height="28" rx="3"/><rect x="84" y="70" width="30" height="28" rx="3"/>', 3)
  + L('<path d="M64,10 L64,30 M29,46 L29,62 M99,46 L99,62"/>', 3, "ACC"),
"capcom_passive":
  S('<path d="M30,96 L30,40 L98,40 L98,96 Z"/>', 3) + L('<path d="M44,56 L84,56 M44,70 L76,70 M44,84 L66,84"/>', 2.6)
  + F('<path d="M86,76 L98,88 L86,100 Z"/>', "ACC"),
# Accretor: Kestrel tank, debris drawn into orbit.
"accretor_q":
  # Gather: debris chunks flying IN to Accretor from all sides.
  HALO(64, 64, 22) + DOT(64, 64, 12, "ACC")
  + arrow(20, 24, 48, 50, 3, "ACC", 8) + arrow(108, 24, 80, 50, 3, "ACC", 8) + arrow(64, 116, 64, 82, 3, "ACC", 8)
  + F('<path d="M8,14 L20,10 L22,22 Z M106,10 L118,16 L110,24 Z M58,112 L70,112 L64,122 Z"/>'),
"accretor_w":
  S(hexa(64, 64, 40), 4) + S(hexa(64, 64, 24), 3) + L('<path d="M64,24 L64,40 M64,88 L64,104 M30,44 L44,52 M84,76 L98,84"/>', 2.6, "ACC"),
"accretor_e":
  # Roll: a faceted boulder rolling forward, speed lines behind it.
  L('<path d="M8,50 L28,50 M4,64 L26,64 M8,78 L28,78"/>', 3, "ACC")
  + S('<circle cx="64" cy="62" r="28"/>', 4)
  + L('<path d="M48,52 L62,44 L76,52 L72,70 L54,72 Z M62,44 L64,34 M76,52 L91,56 M54,72 L48,86"/>', 2.2, "ACC")
  + L('<path d="M62,26 A36,36 0 0 1 100,58"/>', 3, "WHT") + F('<path d="M100,58 L94,50 L106,50 Z"/>'),
"accretor_r":
  RING(64, 64, 44, 2.4, "ACC", "5 5") + DOT(64, 64, 14)
  + arrow(20, 64, 44, 64, 3, "ACC", 7) + arrow(108, 64, 84, 64, 3, "ACC", 7) + arrow(64, 20, 64, 44, 3, "ACC", 7) + arrow(64, 108, 64, 84, 3, "ACC", 7),
"accretor_passive":
  S(f'<path d="{SHIELD}"/>', 3.4) + F('<path d="M48,50 L62,44 L66,58 Z M70,66 L84,62 L80,78 Z M50,74 L60,72 L58,86 Z"/>', "ACC"),
# Rover: Home tank, a planetary rover on the move.
"rover_q":
  S('<path d="M20,60 L84,60 L84,84 L20,84 Z"/>', 3.4) + S('<path d="M88,52 L104,48 L104,96 L88,92 Z"/>', 3)
  + DOT(34, 92, 7) + DOT(70, 92, 7) + L('<path d="M6,64 L14,64 M4,76 L14,76"/>', 3, "ACC")
  + L('<path d="M110,40 L122,30 M110,104 L122,114"/>', 3, "ACC"),
"rover_w":
  F('<path d="M18,84 Q24,60 46,66 Q52,44 74,52 Q96,44 102,66 Q120,68 112,88 Z"/>', "ACC")
  + L('<path d="M30,98 L44,98 M58,100 L72,100 M86,98 L100,98"/>', 2.6),
"rover_e":
  S('<path d="M14,70 L46,70 L46,92 L14,92 Z"/>', 3) + L('<path d="M46,76 Q76,56 96,60"/>', 3, "ACC")
  + S('<path d="M96,48 Q112,52 110,66 Q108,80 94,78"/>', 3.4) + DOT(24, 98, 5) + DOT(38, 98, 5),
"rover_r":
  S('<path d="M30,30 L98,30 L98,54 L30,54 Z"/>', 3.4) + F('<path d="M52,54 L76,54 L64,104 Z"/>', "ACC")
  + L('<path d="M20,104 L44,96 M108,104 L84,96 M30,116 L50,108 M98,116 L78,108"/>', 2.6, "ACC"),
"rover_passive":
  S('<path d="M22,58 L106,58 L106,82 L22,82 Z"/>', 3.4) + DOT(36, 90, 8) + DOT(64, 90, 8) + DOT(92, 90, 8)
  + S(f'<path d="M64,20 L82,26 L82,42 Q80,52 64,56 Q48,52 46,42 L46,26 Z"/>', 3),

# ---------------------------------------------------------------- Tachyon: Kestrel gunslinger who shoots a half second ahead
"tachyon_passive":
  S('<circle cx="64" cy="60" r="34"/>', 3.4) + L('<path d="M64,60 L64,36 M64,60 L80,70"/>', 3)
  + L('<path d="M64,22 L64,28 M98,60 L92,60 M64,98 L64,92 M30,60 L36,60"/>', 2.4, "ACC")
  + arrow(20, 22, 40, 34, 2.6, "ACC", 7),
"tachyon_q":
  S('<path d="M22,58 L70,58 L70,70 L22,70 Z"/>', 3) + F('<path d="M70,56 L84,64 L70,72 Z"/>', "ACC")
  + L('<path d="M30,44 L78,44 L92,52" stroke-dasharray="5 4"/>', 2.4, "ACC").replace('<g ', '<g opacity="0.6" ')
  + DOT(100, 64, 4),
"tachyon_w":
  RING(78, 52, 24, 2.6, "ACC", "6 4") + L('<path d="M78,22 L78,34 M78,70 L78,82 M48,52 L60,52 M96,52 L108,52"/>', 2.6)
  + arrow(20, 104, 66, 62, 3, "WHT", 8) + DOT(78, 52, 4, "ACC"),
"tachyon_e":
  S('<path d="M70,40 L90,40 L90,90 L70,90 Z"/>', 3)
  + arrow(64, 64, 18, 64, 3.6, "ACC", 10)
  + L('<path d="M96,48 L110,48 M96,64 L114,64 M96,80 L110,80"/>', 2.2),
"tachyon_r":
  L('<path d="M64,20 A44,44 0 1 1 22,60"/>', 3.4, "ACC") + F('<path d="M14,52 L30,52 L22,68 Z"/>', "ACC")
  + S('<circle cx="64" cy="64" r="18"/>', 3) + L('<path d="M64,64 L64,52 M64,64 L56,72"/>', 2.6),

# ---------------------------------------------------------------- Quasar: Drifter who feeds a captured star core
"quasar_passive":
  HALO(64, 64, 30) + S('<circle cx="64" cy="64" r="20"/>', 3.4)
  + L('<path d="M64,20 L64,40 M64,88 L64,108"/>', 4, "ACC")
  + DOT(40, 52, 4) + DOT(88, 52, 4) + DOT(64, 64, 6),
"quasar_q":
  S('<circle cx="26" cy="64" r="12"/>', 3) + L('<path d="M38,64 L112,64"/>', 7, "ACC")
  + L('<path d="M40,64 L110,64"/>', 2.4),
"quasar_w":
  RING(64, 64, 30, 3, "ACC") + RING(64, 64, 18, 2, "WHT")
  + L('<path d="M14,40 Q50,44 64,64 Q78,84 114,88"/>', 2.6, "ACC").replace('<g ', '<g opacity="0.7" ')
  + DOT(64, 64, 5),
"quasar_e":
  ZONE(80, 86, 22, 8) + F(star(80, 74, 16, 6, 8), "ACC")
  + S('<circle cx="34" cy="44" r="12"/>', 3) + arrow(72, 66, 44, 50, 3, "WHT", 8),
"quasar_r":
  HALO(26, 64, 18) + S('<circle cx="26" cy="64" r="14"/>', 3.4)
  + F('<path d="M40,56 L118,30 L118,98 L40,72 Z"/>', "ACC").replace('<g ', '<g opacity="0.55" ')
  + L('<path d="M40,64 L118,64"/>', 3.4),

# ---------------------------------------------------------------- Solstice: Halcyon caster who turns between Day and Night
"solstice_passive":
  F('<path d="M64,24 A40,40 0 0 1 64,104 Z"/>', "ACC")
  + S('<path d="M64,24 A40,40 0 0 0 64,104 Z"/>', 3)
  + L('<path d="M50,50 Q42,64 50,78"/>', 2.4),
"solstice_q":
  HALO(84, 48, 22) + F(star(84, 48, 18, 9, 10), "ACC") + DOT(84, 48, 6)
  + L('<path d="M20,104 L66,62"/>', 3.4, "WHT").replace('<g ', '<g opacity="0.7" '),
"solstice_w":
  ZONE(64, 88, 44, 14) + S('<circle cx="64" cy="54" r="18"/>', 3)
  + L('<path d="M64,22 L64,30 M64,78 L64,84 M32,54 L40,54 M88,54 L96,54 M42,32 L48,38 M86,32 L80,38"/>', 2.6, "ACC"),
"solstice_e":
  S('<circle cx="30" cy="70" r="12"/>', 3) + L('<path d="M36,58 Q64,18 92,58" stroke-dasharray="5 4"/>', 2.6, "ACC")
  + F('<path d="M92,48 A14,14 0 1 0 106,66 A10,10 0 1 1 92,48 Z"/>', "ACC") + DOT(98, 60, 3),
"solstice_r":
  HALO(44, 48, 22) + F(star(44, 48, 16, 8, 10), "ACC")
  + S('<path d="M86,62 A20,20 0 1 0 104,90 A15,15 0 1 1 86,62 Z"/>', 3)
  + L('<path d="M20,100 L108,28"/>', 1.8, "WHT").replace('<g ', '<g opacity="0.5" '),
# Perihelion: Kestrel sun-grazer duelist (roadmap).
"perihelion_passive":
  HALO(64, 64, 22) + S('<circle cx="64" cy="64" r="14"/>', 3)
  + L('<path d="M64,64 m-38,0 a38,24 0 1,0 76,0 a38,24 0 1,0 -76,0"/>', 2, "ACC")
  + F('<circle cx="40" cy="80" r="6"/>') + L('<path d="M48,74 L58,68"/>', 2.4),
"perihelion_q":
  L('<path d="M18,96 Q40,30 92,40"/>', 3, "ACC") + S('<path d="M80,30 L104,40 L84,56 Z"/>', 3)
  + S(f'<path d="{SHIELD}" transform="translate(16,62) scale(0.35)"/>', 2.6),
"perihelion_w":
  HALO(64, 64, 40) + RING(64, 64, 36, 3, "ACC") + S(f'<path d="{FLAME}" transform="translate(64,64) scale(0.6) translate(-64,-62)"/>', 3)
  + F('<circle cx="28" cy="40" r="3"/><circle cx="100" cy="36" r="3"/><circle cx="24" cy="80" r="2.5"/>', "ACC"),
"perihelion_e":
  L('<path d="M96,98 Q26,92 32,28"/>', 3, "ACC") + S('<path d="M22,40 L32,18 L44,40 Z"/>', 3)
  + F(CROSS.join(['<path d="', '" transform="translate(84,40) scale(0.32) translate(-64,-64)"/>'])),
"perihelion_r":
  HALO(64, 64, 18) + S('<circle cx="64" cy="64" r="12"/>', 3)
  + L('<path d="M64,64 m-34,0 a34,34 0 1,0 68,0 a34,34 0 1,0 -68,0"/>', 3, "ACC")
  + S('<circle cx="98" cy="64" r="8"/>', 2.6) + L('<path d="M76,64 L90,64"/>', 3) + DOT(30, 64, 5),
# Equinox: Halcyon balance-sworn duelist (roadmap).
"equinox_passive":
  S('<path d="M64,26 L64,90"/>', 4) + L('<path d="M26,44 L102,36"/>', 3)
  + F('<path d="M18,52 L42,52 L36,66 L24,66 Z"/>', "WHT") + S('<path d="M86,44 L110,44 L104,58 L92,58 Z"/>', 2.6),
"equinox_q":
  # Balance Cut: a wide blade arc, with the scales that heal him when he's lower.
  L('<path d="M22,96 Q30,30 100,24"/>', 6, "ACC") + L('<path d="M22,96 Q30,30 100,24"/>', 2)
  + L('<path d="M22,96 L100,24 M22,96 L62,34"/>', 1.6, "ACC").replace('<g ', '<g opacity="0.5" ')
  + L('<path d="M64,70 L96,70 M80,70 L80,60"/>', 2.2) + F('<path d="M60,74 L72,74 L66,84 Z M88,74 L100,74 L94,84 Z"/>'),
"equinox_w":
  S('<path d="M30,30 L98,98"/>', 6) + L('<path d="M98,30 L30,98"/>', 6, "ACC") + L('<path d="M98,30 L30,98"/>', 2)
  + HALO(64, 64, 16),
"equinox_e":
  F('<path d="M24,74 L60,74 L60,62 L86,80 L60,98 L60,86 L24,86 Z"/>', "ACC") + S('<path d="M30,30 L56,30 L56,54 L30,54 Z"/>', 2.6)
  + L('<path d="M70,30 L96,30 L96,54 L70,54 Z"/>', 2.4),
"equinox_r":
  HALO(64, 64, 24) + S('<path d="M60,24 L68,24 L68,96 L60,96 Z"/>', 3) + L('<path d="M22,48 L106,48"/>', 3)
  + F('<path d="M14,56 L40,56 L34,72 L20,72 Z"/>') + F('<path d="M88,56 L114,56 L108,72 L94,72 Z"/>', "ACC")
  + L('<path d="M20,28 L44,28 M84,28 L108,28"/>', 2, "ACC"),
# Lagrange: Engage/Tank station-keeper (BETA).
"lagrange_passive":
  RING(64, 60, 40, 2, "ACC", "4 5") + S('<path d="M64,26 L92,60 L64,94 L36,60 Z"/>', 3)
  + DOT(64, 60, 7) + L('<path d="M64,16 L64,28 M64,92 L64,104 M20,60 L32,60 M96,60 L108,60"/>', 2.4),
"lagrange_q":
  # Lock Point: enemies pulled from every side into one point.
  RING(64, 62, 30, 1.8, "ACC", "4 5") + HALO(64, 62, 16) + RING(64, 62, 10, 2.6, "WHT") + DOT(64, 62, 4)
  + DOT(18, 20, 6, "ACC") + DOT(110, 20, 6, "ACC") + DOT(16, 106, 6, "ACC")
  + arrow(20, 22, 48, 48, 3, "WHT", 8) + arrow(108, 22, 80, 48, 3, "WHT", 8) + arrow(18, 102, 46, 76, 3, "WHT", 8),
"lagrange_w":
  RING(64, 64, 42, 2, "ACC", "5 5") + S(f'<path d="{SHIELD}" transform="translate(64,64) scale(0.55) translate(-64,-62)"/>', 3)
  + DOT(64, 22, 6, "ACC") + L('<path d="M40,30 Q64,14 88,30"/>', 2.4),
"lagrange_e":
  S('<path d="M70,26 L84,26 L84,62 Q84,74 77,74 Q70,74 70,62 Z"/>', 3)
  + L('<path d="M77,74 L77,86 M66,86 L88,86"/>', 2.6) + L('<path d="M18,40 Q40,62 70,50"/>', 2.6, "ACC")
  + DOT(24, 92, 6, "ACC") + L('<path d="M24,80 L24,86"/>', 2),
"lagrange_r":
  L('<path d="M20,96 Q64,4 108,96"/>', 3, "ACC") + RING(108, 92, 10, 2.4, "WHT")
  + S('<circle cx="20" cy="94" r="9"/>', 3) + S('<path d="M56,40 L72,40 L76,56 L52,56 Z"/>', 3)
  + L('<path d="M46,60 L36,70 M82,60 L92,70"/>', 2.4),
# ---------------------------------------------------------------- Summit (summit): Home highpoint surveyor (formerly Apogee).
"summit_passive":
  S('<path d="M22,56 L58,48 Q66,47 68,55 L74,94 Q75,102 67,103 L36,107 Q28,108 27,100 Z"/>', 3)
  + L('<path d="M24,58 Q30,70 62,64 Q70,63 68,55"/>', 2.4) + L('<path d="M38,82 L68,78"/>', 2, "ACC")
  + L('<path d="M26,66 Q10,80 30,96 M30,62 Q16,48 30,42"/>', 2.6, "ACC") + RING(44, 44, 9, 2.6, "#D9443A")
  + L('<path d="M74,44 Q84,28 98,34 Q110,42 102,52 Q94,58 90,50 Q88,44 96,42"/>', 2.6)
  + F('<path d="M92,72 L100,72 L100,80 L108,80 L108,88 L100,88 L100,96 L92,96 L92,88 L84,88 L84,80 L92,80 Z"/>', "#BFFFD6"),
"summit_q":
  HALO(56, 84, 18) + '<ellipse cx="56" cy="84" rx="38" ry="12" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="3 5" filter="url(#g1)"/>'
  + '<ellipse cx="56" cy="84" rx="15" ry="5" fill="none" stroke="WHT" stroke-width="3" filter="url(#g1)"/>'
  + S('<path d="M36,24 L50,20 L56,32 L46,40 L34,36 Z"/>', 3) + S('<path d="M64,36 L80,34 L84,48 L72,56 L60,50 Z"/>', 3)
  + S('<path d="M50,54 L60,52 L64,62 L56,68 L48,64 Z"/>', 2.6)
  + L('<path d="M42,8 L42,16 M74,18 L74,28 M90,30 L90,38 M24,20 L24,30"/>', 2, "ACC"),
"summit_w":
  L('<path d="M64,92 L74,76 L70,66 L84,54 L82,44 L102,26"/>', 3.4, "ACC")
  + L('<path d="M74,76 L84,80 M84,54 L94,60 M70,66 L60,62"/>', 2, "ACC")
  + S('<path d="M16,22 L24,16 L52,70 L44,76 Z"/>', 3)
  + S('<path d="M30,66 L56,60 Q62,62 62,68 L66,92 L58,76 Q46,72 34,80 Z"/>', 3)
  + L('<path d="M30,8 L38,18 M12,34 L6,24"/>', 2.4) + HALO(64, 92, 14),
"summit_e":
  L('<path d="M12,100 Q48,0 96,84"/>', 2.6, "ACC") + '<ellipse cx="98" cy="94" rx="20" ry="7" fill="none" stroke="WHT" stroke-width="2.6" filter="url(#g1)"/>'
  + S('<path d="M34,26 L52,26 L54,46 L74,50 Q80,53 78,60 L34,60 Z"/>', 3)
  + L('<path d="M38,60 L36,68 M48,60 L46,68 M58,60 L56,68 M68,60 L66,68"/>', 2.4) + L('<path d="M34,40 L52,40"/>', 2, "ACC"),
"summit_r":
  S('<path d="M6,104 L38,34 L52,62 L60,52 L76,80 L70,104 Z"/>', 3) + L('<path d="M30,52 L38,34 L46,50"/>', 2.4)
  + L('<path d="M14,104 Q20,60 38,34 L38,12"/>', 2.4, "#D9443A") + L('<path d="M32,16 L38,10 L44,16 M38,10 L38,20"/>', 2.4)
  + HALO(84, 76, 20) + RING(84, 76, 15, 2.6, "ACC") + DOT(84, 76, 4)
  + L('<path d="M60,22 L80,52 M80,52 L82,40 M80,52 L69,47"/>', 3),
# Parsec: Drifter long-haul jumper (roadmap).
"parsec_passive":
  S(f'<path d="{SHIELD}" transform="translate(64,60) scale(0.6) translate(-64,-62)"/>', 3)
  + L('<path d="M14,96 L40,96 M22,84 L44,84 M18,72 L36,72"/>', 3, "ACC"),
"parsec_q":
  L('<path d="M14,64 L40,64 M18,50 L36,50 M18,78 L36,78"/>', 3, "ACC")
  + S('<path d="M44,40 L84,40 L108,64 L84,88 L44,88 Z"/>', 3) + L('<path d="M60,52 L60,76"/>', 2),
"parsec_w":
  S(f'<path d="{SHIELD}"/>', 4) + L('<path d="M50,52 L78,52 M64,40 L64,84"/>', 3, "ACC")
  + RING(64, 64, 52, 2, "ACC", "4 6"),
"parsec_e":
  L('<path d="M24,96 Q64,24 104,96"/>', 3, "ACC") + S('<path d="M56,40 L72,40 L72,58 L56,58 Z"/>', 3)
  + L('<path d="M58,62 L54,74 M70,62 L74,74"/>', 2.4),
"parsec_r":
  RING(64, 84, 26, 3, "ACC") + RING(64, 84, 14, 2, "WHT", "3 4")
  + S('<path d="M56,14 L72,14 L72,44 L80,44 L64,62 L48,44 L56,44 Z"/>', 3)
  + L('<path d="M30,30 L40,40 M98,30 L88,40"/>', 2.4),
# ---------------------------------------------------------------- Ansible
# Drifter comms: paired orbs, link lines, dishes.
"ansible_passive":
  S('<circle cx="40" cy="64" r="13"/>', 3) + S('<circle cx="88" cy="64" r="13"/>', 3)
  + L('<path d="M53,64 L75,64"/>', 3, "WHT") + DOT(40, 64, 4) + DOT(88, 64, 4)
  + RING(64, 64, 40, 1.4, "ACC", "3 6"),
"ansible_q":
  S('<path d="M22,96 Q22,60 52,48 L58,58 Q36,70 36,96 Z"/>', 3)
  + L('<path d="M52,48 L100,28"/>', 3, "ACC") + HALO(100, 28, 12) + DOT(100, 28, 6)
  + L('<path d="M78,52 Q88,42 84,30 M88,62 Q104,48 98,26"/>', 2, "WHT"),
"ansible_w":
  S(f'<path d="{SHIELD}" transform="translate(44,66) scale(0.55) translate(-64,-64)"/>', 3)
  + S(f'<path d="{SHIELD}" transform="translate(86,66) scale(0.55) translate(-64,-64)"/>', 3)
  + L('<path d="M54,62 L76,62"/>', 2.6, "WHT") + DOT(64, 62, 4, "ACC"),
"ansible_e":
  S('<circle cx="34" cy="82" r="12"/>', 3) + S('<circle cx="94" cy="46" r="12"/>', 3)
  + arrow(44, 72, 82, 44, 3, "ACC", 8) + arrow(84, 56, 46, 84, 3, "WHT", 8),
"ansible_r":
  HALO(64, 64, 28) + S('<circle cx="42" cy="64" r="11"/>', 3) + S('<circle cx="86" cy="64" r="11"/>', 3)
  + L('<path d="M42,64 C54,40 74,88 86,64"/>', 2.6, "ACC") + L('<path d="M42,64 C54,88 74,40 86,64"/>', 2.6, "WHT")
  + RING(64, 64, 44, 1.6, "ACC", "6 4"),
# ---------------------------------------------------------------- Cadence
# Halcyon signal-keeper: lyre, carrier chevrons, broadcast rings.
"cadence_passive":
  L('<path d="M30,84 L44,70 L58,84 M58,70 L72,56 L86,70"/>', 3, "ACC")
  + L('<path d="M70,98 L84,84 L98,98"/>', 3, "WHT") + RING(64, 64, 42, 1.4, "ACC", "2 5"),
"cadence_q":
  S('<circle cx="24" cy="92" r="9"/>', 3) + S('<circle cx="64" cy="44" r="9"/>', 3) + S('<circle cx="104" cy="88" r="9"/>', 3)
  + L('<path d="M30,84 Q44,52 58,48 M70,48 Q88,52 98,80"/>', 2.6, "ACC") + DOT(64, 44, 4) + DOT(104, 88, 3, "ACC"),
"cadence_w":
  ZONE(64, 84, 42, 15) + L('<path d="M34,66 L48,54 L62,66 M54,66 L68,54 L82,66 M74,66 L88,54 L102,66"/>', 3, "ACC")
  + arrow(64, 46, 64, 22, 3, "WHT", 7),
"cadence_e":
  S('<rect x="18" y="52" width="92" height="24" rx="6"/>', 3)
  + L('<path d="M26,64 L34,56 L42,72 L50,56 L58,72 L66,56 L74,72 L82,56 L90,72 L98,64"/>', 2.4, "WHT")
  + L('<path d="M40,40 L88,88"/>', 3.4, "ACC"),
"cadence_r":
  S('<path d="M52,100 L52,52 Q52,34 64,34 Q76,34 76,52 L76,100 Z"/>', 3) + L('<path d="M58,42 L58,96 M64,40 L64,96 M70,42 L70,96"/>', 1.4, "WHT")
  + RING(64, 52, 30, 2, "ACC", "6 4") + RING(64, 52, 44, 1.6, "ACC", "2 6"),
# ---------------------------------------------------------------- Orrery
# Clockwork system: planets on brass arms, gears, orbit rings.
"orrery_passive":
  RING(64, 64, 34, 2, "ACC", "4 4") + HALO(64, 64, 14) + DOT(64, 64, 8)
  + S('<circle cx="98" cy="64" r="8"/>', 3) + S('<circle cx="40" cy="40" r="6"/>', 3),
"orrery_q":
  S(f'<path d="{SHIELD}" transform="translate(76,68) scale(0.62) translate(-64,-64)"/>', 3)
  + S('<circle cx="30" cy="40" r="10"/>', 3) + L('<path d="M40,44 Q56,46 62,54"/>', 2.6, "ACC")
  + RING(76, 68, 34, 1.6, "WHT", "3 5"),
"orrery_w":
  L('<path d="M20,64 L108,64"/>', 1.6, "WHT") + S('<circle cx="30" cy="64" r="9"/>', 3) + S('<circle cx="56" cy="64" r="11"/>', 3)
  + S('<circle cx="84" cy="64" r="8"/>', 3) + arrow(92, 64, 116, 64, 3, "ACC", 7) + DOT(56, 64, 4, "ACC"),
"orrery_e":
  RING(64, 64, 30, 2.4, "ACC") + L('<path d="M94,64 A30,30 0 0 1 64,94"/>', 4, "WHT")
  + S('<circle cx="94" cy="64" r="8"/>', 3) + S('<circle cx="34" cy="64" r="8"/>', 3)
  + L('<path d="M24,40 L36,46 M104,88 L92,82"/>', 2.4, "ACC"),
"orrery_r":
  HALO(64, 64, 16) + DOT(64, 64, 9) + RING(64, 64, 24, 1.6, "ACC") + RING(64, 64, 38, 1.6, "ACC", "4 3") + RING(64, 64, 52, 1.4, "WHT", "2 6")
  + S('<circle cx="88" cy="64" r="6"/>', 2.6) + S('<circle cx="37" cy="37" r="6"/>', 2.6) + S('<circle cx="64" cy="116" r="5"/>', 2.6),
})

# Oort, Gyre and Cinder (roadmap Voyagers, BETA).
SHARD = "M0,-16 L6,-4 L4,14 L-4,14 L-6,-4 Z"
GLYPHS.update({
# Oort: Drifter ice-hauler whose shards orbit and stop skillshots.
"oort_passive":
  S('<circle cx="64" cy="64" r="13"/>', 3) + RING(64, 64, 30, 1.8, "ACC", "4 6")
  + F(f'<path d="{SHARD}" transform="translate(64,34) rotate(0)"/>', "WHT")
  + F(f'<path d="{SHARD}" transform="translate(90,79) rotate(120)"/>', "ACC")
  + F(f'<path d="{SHARD}" transform="translate(38,79) rotate(240)"/>', "ACC"),
"oort_q":
  L('<path d="M18,96 L46,72 M22,108 L44,90"/>', 2.4, "ACC")
  + S(f'<path d="{SHARD}" transform="translate(76,50) rotate(45) scale(2.2)"/>', 3.4)
  + L('<path d="M70,44 L84,58"/>', 2) + flake(30, 34, 10, 2),
"oort_w":
  S('<circle cx="40" cy="74" r="12"/>', 3) + S('<circle cx="92" cy="58" r="12"/>', 3)
  + L('<path d="M52,70 Q66,40 80,56"/>', 2.6, "ACC") + arrow(70, 46, 80, 56, 2.6, "ACC", 7)
  + RING(92, 58, 24, 1.6, "ACC", "3 5")
  + F(f'<path d="{SHARD}" transform="translate(92,30) scale(0.8)"/>', "WHT")
  + F(f'<path d="{SHARD}" transform="translate(70,70) rotate(-100) scale(0.8)"/>', "WHT"),
"oort_e":
  L('<path d="M18,92 L82,52"/>', 3, "ACC") + S('<circle cx="94" cy="44" r="12"/>', 3)
  + flake(30, 86, 9, 2.2) + flake(50, 74, 8, 2.2) + flake(68, 62, 7, 2.2, "ACC"),
"oort_r":
  RING(64, 64, 46, 2, "ACC", "2 5") + S('<circle cx="64" cy="64" r="12"/>', 3) + HALO(64, 64, 14)
  + "".join(f'<g transform="translate({64 + 38 * __import__("math").cos(i * 0.785):.1f},{64 + 38 * __import__("math").sin(i * 0.785):.1f}) rotate({i * 45 + 90}) scale(0.7)">' + F(f'<path d="{SHARD}"/>', "WHT" if i % 2 == 0 else "ACC") + '</g>' for i in range(8)),

# Gyre: Kestrel storm who wraps allies in weather.
"gyre_passive":
  S('<circle cx="64" cy="60" r="14"/>', 3) + L('<path d="M30,60 Q64,22 98,60 M36,74 Q64,98 92,74"/>', 2.6, "ACC")
  + arrow(20, 96, 40, 84, 2.6, "WHT", 7) + L('<path d="M14,102 L20,96"/>', 2, "WHT"),
"gyre_q":
  S('<circle cx="24" cy="64" r="10"/>', 3)
  + L('<path d="M36,52 Q66,40 100,30 M36,64 L104,64 M36,76 Q66,88 100,98"/>', 3, "ACC")
  + L('<path d="M54,46 Q60,56 56,64 M74,40 Q82,56 76,70 M92,34 Q102,56 94,80"/>', 2.2),
"gyre_w":
  S('<circle cx="64" cy="64" r="12"/>', 3)
  + L('<path d="M64,26 A38,38 0 0 1 102,64 M64,102 A38,38 0 0 1 26,64"/>', 3.4, "ACC")
  + L('<path d="M90,36 A28,28 0 0 1 92,80 M38,92 A28,28 0 0 1 36,48"/>', 2.4)
  + arrow(102, 64, 116, 64, 2.4, "WHT", 6) + arrow(26, 64, 12, 64, 2.4, "WHT", 6),
"gyre_e":
  S(f'<path d="{SHIELD}" transform="translate(84,66) scale(0.55) translate(-64,-64)"/>', 3)
  + S(f'<path d="{SHIELD}" transform="translate(44,66) scale(0.55) translate(-64,-64)"/>', 3)
  + L('<path d="M30,40 Q64,14 98,40"/>', 2.6, "ACC") + arrow(80, 30, 98, 40, 2.6, "ACC", 7)
  + HALO(64, 64, 10) + DOT(64, 64, 4),
"gyre_r":
  F('<ellipse cx="64" cy="64" rx="40" ry="26"/>', "#2A1210")
  + L('<path d="M24,56 Q64,40 104,56 M24,72 Q64,88 104,72"/>', 2.4, "ACC")
  + S('<ellipse cx="72" cy="64" rx="18" ry="11"/>', 3.4) + HALO(72, 64, 12) + F('<ellipse cx="72" cy="64" rx="8" ry="5"/>', "#FF5030"),

# Cinder: Drifter re-entry burn, fast and fragile.
"cinder_passive":
  L('<path d="M14,98 Q44,90 64,70 Q84,50 112,44"/>', 4, "ACC")
  + F(f'<path d="{FLAME}" transform="translate(34,84) scale(0.32) translate(-64,-64)"/>', "ACC")
  + F(f'<path d="{FLAME}" transform="translate(62,66) scale(0.36) translate(-64,-64)"/>', "WHT")
  + F(f'<path d="{FLAME}" transform="translate(90,50) scale(0.3) translate(-64,-64)"/>', "ACC"),
"cinder_q":
  L('<path d="M22,84 Q64,20 106,84"/>', 5, "ACC") + L('<path d="M30,82 Q64,32 98,82"/>', 2, "WHT")
  + F(f'<path d="{FLAME}" transform="translate(64,88) scale(0.3) translate(-64,-64)"/>', "ACC"),
"cinder_w":
  L('<path d="M14,96 L52,72 L80,86 L114,58"/>', 3, "ACC")
  + F(f'<path d="{FLAME}" transform="translate(30,74) scale(0.4) translate(-64,-64)"/>', "WHT")
  + F(f'<path d="{FLAME}" transform="translate(64,62) scale(0.5) translate(-64,-64)"/>', "ACC")
  + F(f'<path d="{FLAME}" transform="translate(98,56) scale(0.4) translate(-64,-64)"/>', "WHT"),
"cinder_e":
  L('<path d="M16,96 L58,58 M28,106 L62,74"/>', 3, "ACC") + arrow(58, 58, 92, 28, 3.4, "WHT", 9)
  + S('<circle cx="70" cy="48" r="8"/>', 3) + L('<path d="M84,64 L104,44"/>', 2.2, "ACC"),
"cinder_r":
  L('<path d="M10,104 L118,24"/>', 6, "ACC") + L('<path d="M10,104 L118,24"/>', 2, "WHT")
  + S('<circle cx="40" cy="82" r="9"/>', 3) + S('<circle cx="64" cy="64" r="9"/>', 3) + S('<circle cx="88" cy="46" r="9"/>', 3)
  + arrow(96, 40, 116, 26, 3, "WHT", 8),


# Photon: Halcyon marksman of mirrors and light.
"photon_q":
  S(hexa(64, 58, 30), 4) + F('<path d="M50,44 L70,40 L58,76 L44,72 Z"/>', "ACC")
  + L('<path d="M64,88 L64,104 M48,104 L80,104"/>', 3.4),
"photon_w":
  S('<circle cx="64" cy="64" r="30"/>', 3.4) + L('<path d="M64,22 L64,40 M64,88 L64,106 M22,64 L40,64 M88,64 L106,64"/>', 3)
  + F('<circle cx="64" cy="64" r="9"/>', "ACC"),
"photon_e":
  S(hexa(92, 50, 18), 3.4) + arrow(22, 96, 74, 62, 3.4, "ACC", 9)
  + L('<path d="M24,74 L36,80 M30,60 L42,68"/>', 2.4),
"photon_r":
  F('<path d="M14,58 L114,52 L114,66 L14,70 Z"/>', "ACC") + S(hexa(86, 60, 16), 3)
  + L('<path d="M86,60 L108,30 M86,60 L106,92"/>', 2.6),
"photon_passive":
  S(hexa(64, 64, 22), 3.4) + L('<path d="M18,96 L64,64 L110,96"/>', 3, "ACC")
  + F('<circle cx="64" cy="64" r="5"/>'),
# Albedo: Halcyon tank who turns light back on attackers.
"albedo_q":
  F('<path d="M30,64 L104,30 L104,98 Z"/>', "ACC") + F('<circle cx="30" cy="64" r="10"/>')
  + L('<path d="M110,40 L120,34 M112,64 L124,64 M110,88 L120,94"/>', 2.6),
"albedo_w":
  S(f'<path d="{SHIELD}"/>', 4) + L('<path d="M44,50 L84,50 M44,66 L84,66"/>', 3, "ACC")
  + arrow(92, 86, 112, 106, 3, "ACC", 7),
"albedo_e":
  arrow(18, 64, 54, 64, 3.4, "ACC", 9) + S(f'<path d="{SHIELD}" transform="translate(30,14) scale(0.72)"/>', 3.4)
  + F('<circle cx="86" cy="60" r="8"/>', "ACC"),
"albedo_r":
  ZONE(64, 92, 46, 14) + S('<path d="M20,92 Q20,30 64,30 Q108,30 108,92"/>', 4)
  + F('<circle cx="64" cy="62" r="12"/>', "ACC") + L('<path d="M64,38 L64,46 M40,62 L48,62 M80,62 L88,62"/>', 2.6),
"albedo_passive":
  S(hexa(64, 64, 32), 4) + arrow(28, 34, 60, 60, 3, "ACC", 8) + arrow(64, 64, 98, 38, 3, "ACC", 8),
# Mirage: Drifter enchanter of heat shimmer and decoys.
"mirage_q":
  S(f'<path d="{SHIELD}"/>', 3.4) + L('<path d="M44,56 Q54,48 64,56 Q74,64 84,56 M44,74 Q54,66 64,74 Q74,82 84,74"/>', 3),
"mirage_w":
  F('<circle cx="46" cy="40" r="10"/><path d="M32,54 L60,54 L56,96 L36,96 Z"/>')
  + S('<circle cx="84" cy="40" r="10"/><path d="M70,54 L98,54 L94,96 L74,96 Z"/>', 3),
"mirage_e":
  F('<circle cx="74" cy="34" r="9"/><path d="M62,48 L86,48 L82,90 L66,90 Z"/>', "ACC")
  + L('<path d="M20,52 L46,52 M14,68 L46,68 M22,84 L48,84"/>', 2.6) + DOT(30, 100, 3),
"mirage_r":
  ZONE(64, 92, 46, 14) + S('<path d="M22,92 Q22,36 64,36 Q106,36 106,92"/>', 3.4)
  + F('<path d="M64,52 Q76,64 64,84 Q52,64 64,52 Z"/>') + L('<path d="M40,98 Q52,92 64,98 Q76,104 88,98"/>', 2.4),
"mirage_passive":
  S('<circle cx="64" cy="44" r="12"/><path d="M46,62 L82,62 L78,104 L50,104 Z"/>', 3)
  + L('<path d="M30,40 Q40,32 50,40 M78,40 Q88,32 98,40"/>', 2.4),
})


GLYPHS.update({
# Sable: Halcyon assassin, night marks and a blade.
"sable_passive":
  S('<circle cx="64" cy="60" r="30"/>', 3) + F('<path d="M64,34 Q48,60 64,86 Q54,60 64,34 Z"/>', "ACC")
  + DOT(40, 100, 4, "ACC") + DOT(56, 100, 4, "ACC") + DOT(72, 100, 4),
"sable_q":
  L('<path d="M24,92 Q40,30 104,26"/>', 4, "ACC") + L('<path d="M30,98 Q52,46 108,42"/>', 2.2)
  + S('<path d="M20,104 L30,94 L34,98 L24,108 Z"/>', 3),
"sable_w":
  S('<path d="M22,96 L84,34 L94,44 L32,106 Z"/>', 3) + F('<path d="M84,34 L104,22 L94,44 Z"/>', "ACC")
  + L('<path d="M30,70 L44,70 M40,58 L54,58"/>', 2, "ACC"),
"sable_e":
  RING(40, 80, 14, 2, "ACC", "3 4") + arrow(50, 70, 86, 38, 3, "WHT", 9)
  + S('<circle cx="94" cy="32" r="10"/>', 3) + DOT(94, 32, 3, "ACC"),
"sable_r":
  HALO(64, 58, 40) + F('<path d="M84,24 A36,36 0 1,0 98,72 A28,28 0 1,1 84,24 Z"/>', "ACC")
  + L('<path d="M30,96 L52,74 M50,104 L70,82 M70,104 L88,86"/>', 3),
# Ferrite: Kestrel engage, iron and magnetism.
"ferrite_passive":
  S(f'<path d="{MAGNET}"/>', 3) + F('<rect x="36" y="30" width="16" height="10"/><rect x="76" y="30" width="16" height="10"/>', "ACC")
  + L('<path d="M24,58 L30,62 M104,58 L98,62 M20,80 L28,80 M108,80 L100,80"/>', 2.4),
"ferrite_q":
  S(hexa(80, 46, 20), 3) + L('<path d="M70,40 L82,52 L90,42"/>', 2, "ACC")
  + L('<path d="M18,96 L52,66 M28,106 L58,78 M14,82 L44,58"/>', 2.6, "ACC"),
"ferrite_w":
  S(f'<path d="{SHIELD}"/>', 4) + L('<path d="M46,50 L82,50 M46,64 L82,64"/>', 2.6, "ACC")
  + F('<path d="M56,74 L72,74 L72,90 L64,96 L56,90 Z"/>', "WHT"),
"ferrite_e":
  L('<path d="M14,90 L102,40 M20,100 L108,50"/>', 2.4, "ACC") + S('<rect x="42" y="60" width="26" height="18" rx="3" transform="rotate(-30 55 69)"/>', 3)
  + arrow(74, 54, 100, 40, 3, "WHT", 9),
"ferrite_r":
  ZONE(64, 90, 44, 14) + S('<path d="M40,30 L88,30 L88,52 L40,52 Z"/>', 4) + L('<path d="M64,52 L64,78"/>', 5)
  + arrow(22, 70, 44, 80, 2.6, "ACC", 7) + arrow(106, 70, 84, 80, 2.6, "ACC", 7),
# Redshift: Drifter assassin, afterimages and slow light.
"redshift_passive":
  F('<path d="M44,30 L60,30 L52,98 L36,98 Z"/>', "ACC") + S('<path d="M70,30 L86,30 L78,98 L62,98 Z"/>', 3)
  + L('<path d="M20,64 L32,64 M16,76 L30,76"/>', 2),
"redshift_q":
  L('<path d="M14,64 L90,64"/>', 3, "ACC") + L('<path d="M20,52 L70,52 M20,76 L70,76"/>', 1.8)
  + F('<path d="M90,52 L112,64 L90,76 Z"/>', "WHT"),
"redshift_w":
  L('<path d="M20,40 L60,40 M14,58 L66,58 M20,76 L60,76"/>', 2.6, "ACC")
  + S('<path d="M70,30 L104,58 L70,86 L80,58 Z"/>', 3),
"redshift_e":
  S('<circle cx="36" cy="70" r="12"/>', 3) + RING(92, 44, 12, 2, "ACC", "3 3")
  + L('<path d="M46,58 Q64,30 84,36"/>', 2.6) + L('<path d="M82,56 Q64,84 46,80"/>', 2.6, "ACC"),
"redshift_r":
  RING(64, 58, 40, 2, "ACC", "4 5") + RING(64, 58, 26, 2.4, "ACC") + S('<circle cx="64" cy="58" r="12"/>', 3)
  + L('<path d="M64,58 L64,38 M64,58 L78,64"/>', 2.6),
})


# Strafe: Drifter marksman with twin burst-fire SMGs. Right gun = hot orange
# (ACC) tracers, Left gun = pale cyan tracers (CYAN), so the alternation reads.
SMG = ("M-22,-8 L18,-8 L18,-4 L32,-4 L32,2 L18,2 L18,6 L6,6 L4,22 L-4,22 L-2,6 "
       "L-12,6 L-16,18 L-24,18 L-22,6 Z")
CYAN = "#A8ECFF"
GLYPHS.update({
# Twin Rhythm + Tally: two guns stacked, each with its own tracer burst, and a scratched tally.
"strafe_passive":
  S(f'<path d="{SMG}" transform="translate(52,36)"/>', 3) + L('<path d="M90,35 L96,35 M100,35 L106,35 M110,35 L116,35"/>', 3, "ACC")
  + S(f'<path d="{SMG}" transform="translate(52,68)"/>', 3) + L('<path d="M90,67 L96,67 M100,67 L106,67 M110,67 L116,67"/>', 3, CYAN)
  + L('<path d="M22,98 L22,112 M30,98 L30,112 M38,98 L38,112 M46,98 L46,112 M18,110 L52,100"/>', 2.2),
# Slide Step: a low dash forward, both mags slapping home.
"strafe_q":
  L('<path d="M14,92 L50,92 M20,80 L44,80 M24,104 L46,104"/>', 2.6, "ACC")
  + arrow(48, 92, 104, 60, 4, "WHT", 10)
  + S('<rect x="40" y="26" width="14" height="30" rx="2" transform="rotate(-12 47 41)"/>', 3)
  + S('<rect x="62" y="22" width="14" height="30" rx="2" transform="rotate(-12 69 37)"/>', 3)
  + L('<path d="M44,34 L52,32 M66,30 L74,28"/>', 2, "ACC"),
# Hot Mags: a glowing magazine with heat rising off it.
"strafe_w":
  HALO(56, 70, 30)
  + S('<path d="M42,46 L70,46 L76,104 L50,104 Z"/>', 4)
  + L('<path d="M48,60 L70,60 M50,74 L72,74 M52,88 L74,88"/>', 2.4, "ACC")
  + F('<path d="M48,46 L64,46 L64,38 L48,38 Z"/>', "ACC")
  + L('<path d="M84,58 Q92,48 84,38 Q76,28 84,18 M98,64 Q106,54 98,44 Q90,34 98,24"/>', 2.8, "ACC"),
# Pin Down: a heavy round slamming a target back into a wall.
"strafe_e":
  F('<rect x="96" y="14" width="12" height="70"/>', "WHT")
  + L('<path d="M100,24 L106,30 M100,44 L106,50 M100,64 L106,70"/>', 1.6, "VOID")
  + L('<path d="M14,50 L42,50"/>', 3, "ACC") + F('<path d="M42,44 L58,44 Q66,50 58,56 L42,56 Z"/>', "ACC")
  + S('<circle cx="80" cy="50" r="12"/>', 3)
  + arrow(62, 74, 88, 74, 3, "WHT", 7)
  + F(star(78, 28, 7, 2.6, 4), "ACC"),
# Overclock: both guns crossed under a spinning overclock ring, firing at once.
"strafe_r":
  HALO(64, 56, 42) + RING(64, 56, 40, 2.4, "ACC", "6 4")
  + S(f'<path d="{SMG}" transform="translate(80,76) rotate(-60)"/>', 3)
  + S(f'<path d="{SMG}" transform="translate(48,76) scale(-1,1) rotate(-60)"/>', 3)
  + L('<path d="M99,40 L105,29 M108,23 L113,14"/>', 3, "ACC")
  + L('<path d="M29,40 L23,29 M20,23 L15,14"/>', 3, CYAN),
})


# Epoch: Mage master clock (DEV). Clock faces, hands, chimes and a winding key.
def _ticks(cx, cy, r0, r1, skip=()):
    import math
    d = ""
    for i in range(12):
        if i in skip:
            continue
        a = math.radians(i * 30)
        s, c = math.sin(a), -math.cos(a)
        d += f"M{cx + s * r0:.1f},{cy + c * r0:.1f} L{cx + s * r1:.1f},{cy + c * r1:.1f} "
    return d


GLYPHS.update({
"epoch_passive":
  # A clock face with four chime marks (I to IV) lit around the top of its rim.
  HALO(62, 60, 30) + S('<circle cx="62" cy="60" r="36"/>', 3.5)
  + L(f'<path d="{_ticks(62, 60, 29, 33)}"/>', 1.8)
  + L('<path d="M62,60 L62,34 M62,60 L76,68"/>', 3.2) + DOT(62, 60, 4)
  + F('<path d="M57,13 L67,13 L66,21 L58,21 Z"/>', "ACC")
  + F('<path d="M92,22 L99,29 L93,34 L87,28 Z"/>', "ACC")
  + F('<path d="M106,55 L106,65 L98,64 L98,56 Z"/>', "ACC")
  + F('<path d="M99,91 L92,98 L87,92 L93,86 Z" opacity="0.35"/>', "ACC"),
"epoch_q":
  # A long clock hand flung end over end: motion arcs behind it.
  L('<path d="M24,82 Q20,50 44,30 M34,96 Q26,72 34,52"/>', 2.4, "ACC")
  + HALO(70, 56, 26)
  + S('<path d="M96,26 L101,31 L60,82 L52,86 L56,78 Z"/>', 3)
  + S('<circle cx="62" cy="76" r="7"/>', 3) + DOT(62, 76, 2.5)
  + L('<path d="M54,84 L44,94"/>', 3) + DOT(98, 28, 3),
"epoch_w":
  # A brass winding key turning over a dial.
  RING(64, 70, 36, 2, "ACC", "3 6") + L(f'<path d="{_ticks(64, 70, 31, 36)}"/>', 1.6, "ACC")
  + L('<path d="M30,48 Q38,30 58,26" />', 2.4) + L('<path d="M52,20 L59,26 L51,32"/>', 2.4)
  + S('<path d="M50,34 Q38,34 38,46 Q38,58 50,58 L56,58 L56,52 Q60,46 68,46 Q76,46 80,52 L80,58 L86,58 Q98,58 98,46 Q98,34 86,34 L80,34 L80,40 Q76,46 68,46 Q60,46 56,40 L56,34 Z" transform="translate(-4,0)"/>', 3)
  + S('<rect x="58" y="56" width="12" height="30" rx="2"/>', 3)
  + L('<path d="M64,86 L64,96 M58,92 L64,92"/>', 3) + DOT(64, 70, 3, "ACC"),
"epoch_e":
  # A clock face with one tick missing: the rim breaks where the skipped
  # second should be, and the hand jumps across the gap.
  HALO(64, 60, 24)
  + L('<path d="M78.0,24.6 A38,38 0 1 0 98.6,43.0"/>', 3, "ACC")
  + L(f'<path d="{_ticks(64, 60, 28, 34, skip=(2,))}"/>', 2.6)
  + RING(93, 43, 6, 2, "WHT", "2 3")
  + L('<path d="M64,60 L84,48 M64,60 L64,34"/>', 3) + DOT(64, 60, 4)
  + L('<path d="M74,30 Q90,26 96,34"/>', 2, "ACC"),
"epoch_r":
  # Midnight: both hands at twelve, a ring of bell light around the dial.
  HALO(64, 60, 40) + RING(64, 60, 46, 2, "ACC", "6 4")
  + S('<circle cx="64" cy="60" r="32"/>', 3.5)
  + L(f'<path d="{_ticks(64, 60, 25, 29)}"/>', 1.8)
  + S('<path d="M60,62 L62,22 L66,22 L68,62 Z"/>', 2.6) + S('<path d="M59,62 L62,36 L66,36 L69,62 Z"/>', 2.2)
  + DOT(64, 60, 5) + DOT(64, 14, 4)
  + L('<path d="M44,14 L50,22 M84,14 L78,22"/>', 2.4, "ACC"),
})



# Zerus: Drifter Shroud skimmer. Shroud Form (Q/W/E) is soft dust clouds and
# rings; Condensed Form (CQ/CW/CE) is black glass with violet light. GLASS is
# a faceted crystal; PUFF a heavy dust cloud.
GLASS = "M0,-30 L16,-12 L12,22 L0,32 L-12,22 L-16,-12 Z"
PUFF = "M34,78 A12,12 0 0 1 38,56 A20,20 0 0 1 72,40 A17,17 0 0 1 96,60 A10,10 0 0 1 94,78 Z"
GLYPHS.update({
# Residue: a cluster of six dust motes circling a mark, two of them lit.
"zerus_passive":
  HALO(64, 64, 18) + S('<circle cx="64" cy="64" r="9"/>', 3) + RING(64, 64, 32, 1.4, "ACC", "2 6")
  + "".join(DOT(round(64 + 32 * __import__("math").cos(i * 1.047 - 1.57), 1), round(64 + 32 * __import__("math").sin(i * 1.047 - 1.57), 1),
                6 if i < 2 else 4.5, "WHT" if i < 2 else "ACC") for i in range(6)),
# Dust Bank: a heavy cloud settling on the ground, dust falling out of it.
"zerus_q":
  S(f'<path d="{PUFF}"/>', 3.4) + ZONE(64, 102, 40, 10)
  + DOT(48, 90, 2.4, "ACC") + DOT(64, 94, 2.8) + DOT(80, 88, 2.2, "ACC") + DOT(56, 84, 1.8)
  + L('<path d="M48,52 Q56,44 66,46"/>', 2.2),
# Veil Ring: a dotted dust ring; an arrow crossing its edge sparks.
"zerus_w":
  RING(64, 66, 38, 3, "ACC", "3 6") + RING(64, 66, 30, 1.2, "WHT", "1 7")
  + arrow(20, 30, 50, 50, 3, "WHT", 8) + F(star(54, 34, 10, 3.4, 4), "ACC")
  + S('<circle cx="76" cy="76" r="8"/>', 2.6),
# Inversion: arrows from every side pointing into a collapsing centre.
"zerus_e":
  HALO(64, 64, 20) + S('<circle cx="64" cy="64" r="10"/>', 3) + RING(64, 64, 46, 1.6, "ACC", "4 5")
  + arrow(64, 16, 64, 44, 3, "WHT", 8) + arrow(64, 112, 64, 84, 3, "WHT", 8)
  + arrow(16, 64, 44, 64, 3, "ACC", 8) + arrow(112, 64, 84, 64, 3, "ACC", 8),
# Wick: a glowing thread from a glass forearm blade to a target, beads on it.
"zerus_cq":
  S(f'<path d="{GLASS}" transform="translate(30,88) rotate(55) scale(0.75)"/>', 3)
  + L('<path d="M44,80 Q70,58 94,40"/>', 2.4, "ACC")
  + DOT(58, 70, 3.2) + DOT(72, 60, 3.2, "ACC") + DOT(84, 50, 3.2)
  + S('<circle cx="100" cy="34" r="11"/>', 3) + RING(100, 34, 18, 1.4, "ACC", "2 4"),
# Seep: Zerus as a dust streak running between two fields.
"zerus_cw":
  RING(26, 92, 14, 2, "ACC", "2 4") + RING(102, 36, 14, 2, "ACC", "2 4")
  + DOT(26, 92, 5, "ACC") + DOT(102, 36, 5)
  + L('<path d="M36,82 L92,44"/>', 6, "ACC") + L('<path d="M40,84 L94,48 M34,78 L88,40"/>', 1.6)
  + DOT(50, 78, 1.8) + DOT(62, 64, 2.2, "ACC") + DOT(80, 60, 1.6),
# Crystallize: a black-glass crystal cracking open, shards flying off.
"zerus_ce":
  HALO(64, 64, 26) + S(f'<path d="{GLASS}" transform="translate(64,64) scale(1.3)"/>', 3.6)
  + L('<path d="M64,30 L58,52 L70,62 L60,84 M58,52 L46,58 M70,62 L82,58"/>', 2.4)
  + F(f'<path d="{SHARD}" transform="translate(100,32) rotate(40) scale(0.6)"/>', "ACC")
  + F(f'<path d="{SHARD}" transform="translate(26,36) rotate(-40) scale(0.55)"/>', "WHT")
  + F(f'<path d="{SHARD}" transform="translate(104,96) rotate(130) scale(0.5)"/>', "WHT"),
# Phase Change: half dust cloud, half faceted crystal, split down the middle.
"zerus_r":
  HALO(64, 64, 40)
  + S('<path d="M64,26 A14,14 0 0 0 42,40 A16,16 0 0 0 34,66 A14,14 0 0 0 40,92 A13,13 0 0 0 64,104 Z"/>', 3)
  + S('<path d="M64,26 L92,52 L86,92 L64,104 Z"/>', 3)
  + L('<path d="M64,34 L80,56 L76,88 M64,60 L86,56"/>', 1.8)
  + L('<path d="M64,18 L64,110"/>', 2.6, "WHT")
  + DOT(30, 40, 2.4, "ACC") + DOT(24, 58, 1.8) + DOT(28, 92, 2, "ACC"),
})

# Bivouac (Home): shelter specialist; cream canvas, safety-orange seal tape.
TAPE = "#FF8A3D"
GAUGE_OK = "#6FE39A"
GLYPHS.update({
"bivouac_passive":
  # Pressure gauge, needle in the green, over a quilted suit pattern.
  L('<path d="M14,40 Q24,34 34,40 Q44,46 54,40 Q64,34 74,40 Q84,46 94,40 Q104,34 114,40'
    ' M14,96 Q24,90 34,96 Q44,102 54,96 Q64,90 74,96 Q84,102 94,96" />', 1.6, "ACC")
  + S('<circle cx="64" cy="64" r="32"/>', 4)
  + f'<path d="M84.7,48.5 A26,26 0 0,1 90,64" fill="none" stroke="{GAUGE_OK}" stroke-width="6" filter="url(#g1)"/>'
  + L('<path d="M39,64 A25,25 0 0,1 64,39 A25,25 0 0,1 89,64"/>', 1.6)
  + L('<path d="M41,58 L46,59 M47,46 L51,49 M58,40 L59,45 M70,40 L69,45 M81,46 L77,49"/>', 2.2)
  + L('<path d="M64,64 L84,52"/>', 3.4) + DOT(64, 64, 5) + DOT(64, 64, 2.2, "ACC")
  + S('<rect x="57" y="96" width="14" height="12" rx="2"/>', 2.6),
"bivouac_q":
  # Stubby foam gun nozzle spraying a burst of foam.
  S('<path d="M14,78 L46,70 L52,62 L66,60 L68,78 L54,80 L48,94 L36,96 L38,82 L16,88 Z"/>', 3.4)
  + S('<rect x="22" y="58" width="22" height="12" rx="5"/>', 2.6)
  + L('<path d="M68,64 L76,62 M68,74 L76,76"/>', 2.6, "ACC")
  + HALO(92, 66, 26)
  + F('<circle cx="88" cy="56" r="9"/><circle cx="100" cy="66" r="10"/><circle cx="86" cy="74" r="8"/><circle cx="104" cy="50" r="6"/><circle cx="112" cy="78" r="5"/>')
  + F('<circle cx="82" cy="44" r="3"/><circle cx="116" cy="60" r="3"/><circle cx="96" cy="86" r="3"/>', TAPE),
"bivouac_w":
  # Patch: a shield with a strip of orange repair tape across it.
  HALO(64, 62, 40) + S(f'<path d="{SHIELD}"/>', 4)
  + L('<path d="M38,76 L90,46"/>', 11, TAPE) + L('<path d="M38,76 L90,46"/>', 1.6, "WHT")
  + L('<path d="M48,66 L52,73 M62,58 L66,65 M76,50 L80,57"/>', 1.6, "VOID"),
"bivouac_e":
  # A boot sole bounding over an arc, a dust ring below.
  L('<path d="M18,96 Q58,8 108,80"/>', 2.4, "ACC")
  + L('<path d="M18,96 Q58,8 108,80"/>', 1.2) 
  + S('<path d="M44,22 L68,22 L70,42 L84,48 Q90,52 86,58 L44,58 Z"/>', 3.4)
  + L('<path d="M46,50 L84,50 M50,58 L50,64 M60,58 L60,64 M70,58 L70,64 M80,58 L80,64"/>', 2.2)
  + f'<ellipse cx="54" cy="100" rx="34" ry="9" fill="none" stroke="{TAPE}" stroke-width="2.6" stroke-dasharray="6 5" filter="url(#g1)"/>'
  + F('<circle cx="22" cy="94" r="4"/><circle cx="34" cy="104" r="3.5"/><circle cx="76" cy="104" r="3"/>', "ACC"),
"bivouac_r":
  # A red ripcord ring in front of a half-inflated dome.
  HALO(64, 70, 44)
  + L('<path d="M14,92 Q14,34 64,32 Q114,34 114,92"/>', 3, "ACC")
  + L('<path d="M30,92 Q32,52 64,48 M64,32 L64,48 M98,92 Q96,52 64,48"/>', 2, TAPE)
  + L('<path d="M14,92 L114,92"/>', 2.4, "ACC")
  + L('<path d="M64,62 L64,74"/>', 3)
  + f'<circle cx="64" cy="88" r="14" fill="none" stroke="#FF4A3A" stroke-width="6" filter="url(#g1)"/>'
  + RING(64, 88, 14, 1.6, "WHT"),
})


# Payload: Kestrel orbital spotter. Designator red dots (RED) and sky columns.
RED = "#FF4A3A"
SAT = ('<rect x="-6" y="-5" width="12" height="10" rx="1"/>'
       '<rect x="-22" y="-3" width="13" height="6"/><rect x="9" y="-3" width="13" height="6"/>')
GLYPHS.update({
# Laser Designator: a red dot inside a three-segment ring, a thin strike column dropping on it.
"payload_passive":
  HALO(64, 74, 30)
  + L('<path d="M64,74 m-26,0 a26,26 0 0,1 22,-25.7 M68,48.3 a26,26 0 0,1 21.5,30 M86,86 a26,26 0 0,1 -44,0"/>', 4, "ACC")
  + DOT(64, 74, 6, RED)
  + L('<path d="M64,8 L64,40"/>', 5, "WHT") + L('<path d="M58,8 L58,30 M70,8 L70,30"/>', 1.6, "ACC"),
# Paint: three red dots in a triangle, each in its own ground ring.
"payload_q":
  RING(64, 38, 14, 2.6, "ACC", "5 3") + DOT(64, 38, 5, RED)
  + RING(36, 86, 14, 2.6, "ACC", "5 3") + DOT(36, 86, 5, RED)
  + RING(92, 86, 14, 2.6, "ACC", "5 3") + DOT(92, 86, 5, RED)
  + L('<path d="M64,38 L36,86 L92,86 Z"/>', 1.4, RED),
# Overwatch: an antenna mast with signal arcs reaching up to the sky.
"payload_w":
  S('<path d="M58,110 L70,110 L66,48 L62,48 Z"/>', 3)
  + S('<rect x="48" y="96" width="32" height="14" rx="2"/>', 3)
  + DOT(64, 44, 5, RED)
  + L('<path d="M48,34 A22,22 0 0,1 80,34 M38,24 A36,36 0 0,1 90,24 M28,14 A50,50 0 0,1 100,14"/>', 3, "ACC"),
# Evac: an arrow diving out of a smoke circle.
"payload_e":
  S('<ellipse cx="42" cy="84" rx="30" ry="14"/>', 3)
  + L('<path d="M22,78 Q32,70 42,78 Q52,70 62,78"/>', 2.2, "WHT")
  + arrow(48, 76, 110, 34, 4.5, "WHT", 12)
  + L('<path d="M58,82 L80,68 M64,92 L88,76"/>', 2, "ACC"),
# Danger Close: a satellite above a beam hitting a warning ring.
"payload_r":
  G(S(SAT, 3), "translate(64,22)")
  + L('<path d="M64,30 L64,92"/>', 8, "WHT") + L('<path d="M54,34 L54,88 M74,34 L74,88"/>', 2, RED)
  + f'<ellipse cx="60" cy="96" rx="36" ry="11" fill="none" stroke="{RED}" stroke-width="4" stroke-dasharray="7 4" filter="url(#g1)"/>'
  + F(star(64, 96, 12, 4, 8), "ACC"),
})


# Drogue: Drifter drop-pod assassin. Re-entry embers (EMB), white chute cloth.
EMB = "#FF9A4A"
POD = "M-14,-18 L14,-18 L20,6 Q0,22 -20,6 Z"
GLYPHS.update({
# High Orbit: a planet arc with a pod riding high above it.
"drogue_passive":
  HALO(64, 112, 40)
  + L('<path d="M16,112 Q64,72 112,112"/>', 4, "ACC")
  + L('<path d="M20,96 Q64,52 108,96"/>', 1.6, "WHT")
  + G(S(f'<path d="{POD}"/>', 3), "translate(64,40) scale(0.9)")
  + L('<path d="M46,58 L40,68 M64,62 L64,74 M82,58 L88,68"/>', 2, EMB),
# Pod Spike: a forearm piton with a double impact mark.
"drogue_q":
  S('<path d="M10,80 L56,58 L64,72 L18,94 Z"/>', 3)
  + F('<path d="M56,58 L98,48 L64,72 Z"/>', "WHT")
  + F(star(98, 48, 14, 5, 8), EMB)
  + RING(98, 48, 18, 2.4, "ACC") + RING(98, 48, 24, 1.6, "ACC", "4 4"),
# Radar Blackout: a silhouette fading into a scatter of foil strips.
"drogue_w":
  f'<g opacity="0.45">{S("<circle cx=\"56\" cy=\"36\" r=\"12\"/><path d=\"M38,108 L42,60 Q56,50 70,60 L74,108 Z\"/>", 3)}</g>'
  + L('<path d="M84,30 L94,36 M98,52 L110,50 M88,70 L96,80 M104,88 L114,94 M22,48 L30,40 M18,78 L28,82 M80,102 L88,112"/>', 3, "WHT")
  + L('<path d="M92,20 L100,22 M108,70 L116,66 M14,62 L20,58"/>', 2.4, "ACC"),
# Ripcord: a severed cord with an arrow kicking away.
"drogue_e":
  L('<path d="M20,14 Q30,40 24,60 M44,14 Q40,40 46,58"/>', 3, "WHT")
  + L('<path d="M18,70 L52,50"/>', 3, EMB)
  + L('<path d="M24,74 Q30,94 22,112 M48,66 Q56,90 50,110"/>', 3, "WHT")
  + arrow(58, 88, 112, 60, 4.5, "ACC", 12),
# Drop: a pod with a flame trail diving onto a reticle.
"drogue_r":
  L('<path d="M14,10 L56,58 M26,6 L62,50 M8,22 L50,64"/>', 3, EMB)
  + G(S(f'<path d="{POD}"/>', 3), "translate(62,58) rotate(-42)")
  + RING(80, 88, 16, 3, "ACC") + L('<path d="M80,66 L80,76 M80,100 L80,110 M58,88 L68,88 M92,88 L102,88"/>', 2.6, "WHT"),
})



# Stowaway: Drifter wave ambusher. Crate slats (CRT), magenta knife glow (accent).
CRT = "#C9B8D6"
HOOD = "M0,-22 Q16,-22 18,-4 L18,14 L-18,14 L-18,-4 Q-16,-22 0,-22 Z"
KNIFE = "M0,0 L6,-34 Q18,-44 14,-56 Q10,-44 -2,-38 L-6,0 Z"
GLYPHS.update({
# Free Ride: a hooded figure curled inside an open cargo crate, eye-lights glowing.
"stowaway_passive":
  S('<path d="M22,62 L106,62 L100,108 L28,108 Z"/>', 3)
  + L('<path d="M30,76 L98,76 M32,92 L96,92"/>', 2, CRT)
  + G(S(f'<path d="{HOOD}"/>', 3), "translate(64,48) scale(0.95)")
  + DOT(58, 46, 2.6, "ACC") + DOT(70, 46, 2.6, "ACC")
  + L('<path d="M22,62 L12,48 M106,62 L116,48"/>', 3, CRT),
# Gut Hook: a hooked knife with two magenta crescent slashes.
"stowaway_q":
  G(S(f'<path d="{KNIFE}"/>', 2.4), "translate(36,112) rotate(28) scale(1.5)")
  + L('<path d="M58,30 Q92,34 100,66"/>', 4, "ACC")
  + L('<path d="M50,46 Q80,52 86,80"/>', 3, "ACC")
  + L('<path d="M60,24 L56,18 M102,70 L108,74"/>', 2, "WHT"),
# Stow: a round hatch slamming shut over a crouched figure.
"stowaway_w":
  HALO(64, 64, 42)
  + S('<circle cx="64" cy="64" r="34"/>', 3)
  + f'<g opacity="0.5">{S("<path d=\"M50,80 Q50,58 64,56 Q78,58 78,80 Z\"/>", 2)}</g>'
  + L('<path d="M30,64 L98,64"/>', 4, "ACC")
  + L('<path d="M64,30 L64,40 M40,40 L46,46 M88,40 L82,46"/>', 2.4, "WHT")
  + DOT(64, 64, 5, "WHT"),
# Jump Ship: a figure leaping out of a crate along a magenta arc.
"stowaway_e":
  S('<path d="M10,84 L50,84 L50,116 L10,116 Z"/>', 3)
  + L('<path d="M14,96 L46,96 M14,106 L46,106"/>', 2, CRT)
  + L('<path d="M32,80 Q52,22 96,40"/>', 3.5, "ACC")
  + G(S(f'<path d="{HOOD}"/>', 3), "translate(92,44) rotate(30) scale(0.7)")
  + L('<path d="M20,80 L14,70 M44,80 L52,70"/>', 2.4, "WHT"),
# Breakout: a crate bursting apart under a target reticle.
"stowaway_r":
  RING(64, 34, 18, 3, "ACC") + L('<path d="M64,10 L64,20 M64,48 L64,58 M40,34 L50,34 M78,34 L88,34"/>', 2.4, "WHT")
  + S('<path d="M30,76 L54,70 L52,100 L28,104 Z"/>', 3)
  + S('<path d="M74,70 L98,76 L100,104 L76,100 Z"/>', 3)
  + L('<path d="M34,86 L50,82 M78,82 L94,86"/>', 2, CRT)
  + F(star(64, 82, 14, 5, 8), "ACC")
  + L('<path d="M20,64 L10,56 M108,64 L118,56 M64,62 L64,52"/>', 2.6, CRT),
})

# Torque: Kestrel juggernaut. A flywheel (ACC rim) and a giant spanner (WHT).
SPANNER = "M58,112 L64,46 L54,36 L56,20 L66,30 L76,30 L86,20 L88,36 L78,46 L72,112 Z"
def WHEEL(cx, cy, r, w=3):
    return (S(f'<circle cx="{cx}" cy="{cy}" r="{r}"/>', w) + RING(cx, cy, r - 5, 2.4, "ACC")
            + L(f'<path d="M{cx - r + 6},{cy} L{cx + r - 6},{cy} M{cx},{cy - r + 6} L{cx},{cy + r - 6}"/>', 2, "WHT")
            + DOT(cx, cy, 4))
GLYPHS.update({
# Flywheel: a big flywheel with spin arrows winding it up.
"torque_passive":
  HALO(64, 64, 36) + WHEEL(64, 64, 34, 3.5)
  + L('<path d="M64,64 m-44,-12 a46,46 0 0 1 30,-34"/>', 3, "ACC") + arrow(40, 22, 52, 18, 3, "ACC", 7)
  + L('<path d="M64,64 m44,12 a46,46 0 0 1 -30,34"/>', 3, "ACC") + arrow(88, 106, 76, 110, 3, "ACC", 7),
# Spanner Swing: a spanner sweeping a wide arc.
"torque_q":
  S('<path d="M30,100 L84,40 L80,26 L92,22 L98,34 L106,40 L102,52 L90,48 L36,106 Z"/>', 3)
  + L('<path d="M22,62 Q30,24 72,18"/>', 4, "ACC") + L('<path d="M16,82 Q18,44 50,26"/>', 2.6, "ACC")
  + L('<path d="M98,74 L110,80 M92,88 L104,98"/>', 2.4, "WHT"),
# Clutch: a lever pulled down beside a locked gear.
"torque_w":
  HALO(72, 70, 30)
  + S(f'<path d="{hexa(72, 70, 28)[9:-3]}"/>', 3)
  + RING(72, 70, 12, 3, "ACC") + DOT(72, 70, 4)
  + L('<path d="M28,30 L42,88"/>', 4, "WHT") + DOT(28, 30, 7, "ACC")
  + L('<path d="M34,100 L50,100 M100,30 L108,22 M104,44 L114,42"/>', 2.4, "ACC"),
# Lug Wrench: the spanner jaw hooks an enemy and hauls it back.
"torque_e":
  S('<path d="M20,96 L70,58 L66,46 L76,40 L84,50 L96,50 L104,40 L110,54 L100,66 L88,66 L28,104 Z"/>', 3)
  + RING(94, 34, 12, 2.6, "WHT")
  + arrow(104, 92, 56, 110, 3.5, "ACC", 9)
  + L('<path d="M110,82 L118,76 M112,100 L120,98"/>', 2.2, "ACC"),
# Redline: the flywheel overspun, a tachometer needle in the red.
"torque_r":
  HALO(64, 70, 40)
  + L('<path d="M20,90 A46,46 0 0 1 108,90"/>', 4, "WHT")
  + L('<path d="M86,46 A46,46 0 0 1 108,90"/>', 6, "ACC")
  + L('<path d="M64,90 L98,56"/>', 4, "ACC") + DOT(64, 90, 7)
  + L('<path d="M26,62 L34,66 M44,40 L50,48 M64,32 L64,42"/>', 2.4, "WHT")
  + F(star(104, 28, 10, 4, 6), "ACC"),
})

# Klaxon: Kestrel alarm robot. A beacon dome and horns (WHT), red alarm waves (ACC).
GLYPHS.update({
# Drawn Fire: a target reticle locked on, alarm arcs pulsing off it.
"klaxon_passive":
  HALO(64, 64, 26)
  + RING(64, 64, 22, 3, "WHT") + DOT(64, 64, 6, "ACC")
  + L('<path d="M64,30 L64,44 M64,84 L64,98 M30,64 L44,64 M84,64 L98,64"/>', 3, "WHT")
  + L('<path d="M22,40 A50,50 0 0 1 40,20 M106,40 A50,50 0 0 0 88,20 M22,88 A50,50 0 0 0 40,108 M106,88 A50,50 0 0 1 88,108"/>', 3, "ACC"),
# Siren Pulse: a horn blasting sound waves down a line.
"klaxon_q":
  S('<path d="M14,54 L34,54 L58,36 L58,92 L34,74 L14,74 Z"/>', 3)
  + L('<path d="M70,46 Q78,64 70,82"/>', 3.5, "ACC")
  + L('<path d="M84,36 Q96,64 84,92"/>', 3, "ACC")
  + L('<path d="M98,28 Q114,64 98,100"/>', 2.6, "ACC"),
# Red Light: a beacon locked solid red behind a raised guard.
"klaxon_w":
  HALO(64, 50, 28)
  + S('<path d="M40,64 Q40,26 64,26 Q88,26 88,64 Z"/>', 3)
  + F('<path d="M48,62 Q48,36 64,36 Q80,36 80,62 Z"/>', "ACC")
  + S('<rect x="32" y="64" width="64" height="12" rx="3"/>', 3)
  + S('<path d="M30,86 L98,86 L94,110 L34,110 Z"/>', 3)
  + L('<path d="M22,40 L30,44 M106,40 L98,44 M64,12 L64,20"/>', 2.6, "WHT"),
# All Hands: a heavy shoulder charge with speed lines into a reticle.
"klaxon_e":
  S('<path d="M38,40 L74,40 L82,58 L74,90 L38,90 L30,64 Z"/>', 3)
  + L('<path d="M10,50 L26,50 M6,66 L24,66 M10,82 L26,82"/>', 3, "WHT")
  + RING(102, 64, 14, 3, "ACC") + DOT(102, 64, 4, "ACC")
  + L('<path d="M82,64 L88,64"/>', 3, "ACC"),
# Red Alert: a spinning beacon throwing red rings across the ground.
"klaxon_r":
  f'<ellipse cx="64" cy="96" rx="52" ry="16" fill="none" stroke="ACC" stroke-width="3" filter="url(#g1)"/>'
  + f'<ellipse cx="64" cy="96" rx="34" ry="10" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="6 4" filter="url(#g1)"/>'
  + HALO(64, 50, 24)
  + S('<path d="M48,70 Q48,34 64,34 Q80,34 80,70 Z"/><rect x="42" y="70" width="44" height="10" rx="3"/>', 3)
  + L('<path d="M64,34 L64,18 M40,40 L26,28 M88,40 L102,28 M34,60 L18,58 M94,60 L110,58"/>', 3, "ACC"),
})

# Roche: Halcyon tidal Enchanter. A broken debris ring around a moon; silver streams (SIL).
SIL = "#E8F0F2"
GLYPHS.update({
# Tidal Tithe: a moon over a wave, a thin stream drawn up into the moon.
"roche_passive":
  HALO(64, 42, 24) + S('<circle cx="64" cy="42" r="18"/>', 3)
  + L('<path d="M56,36 a4,4 0 1,0 0.1,0 M72,48 a3,3 0 1,0 0.1,0"/>', 1.6, "WHT")
  + L('<path d="M14,92 Q30,76 46,92 Q62,108 78,92 Q94,76 110,92"/>', 4, "ACC")
  + L('<path d="M14,104 Q30,90 46,104 Q62,118 78,104"/>', 2, "WHT")
  + L('<path d="M64,84 Q58,72 64,62"/>', 2, SIL) + DOT(64, 62, 2.4, SIL),
# Fracture Line: a jagged crack thrown forward, a shard bursting on impact.
"roche_q":
  L('<path d="M14,108 L34,90 L30,80 L52,66 L48,56 L76,40"/>', 4, "WHT")
  + L('<path d="M34,90 L44,96 M52,66 L62,72"/>', 2, "ACC")
  + G(S('<path d="M0,-16 L6,-4 L4,14 L-4,14 L-6,-4 Z"/>', 3), "translate(84,34) rotate(55)")
  + F(star(94, 28, 14, 5, 7), "ACC") + RING(94, 28, 20, 2, "ACC", "4 4"),
# Turn the Tide: a wave curling back into a shield.
"roche_w":
  S(f'<path d="{SHIELD}"/>', 3)
  + L('<path d="M36,72 Q48,48 70,52 Q86,56 80,70 Q74,80 64,74"/>', 4, "ACC")
  + L('<path d="M40,88 Q56,80 72,88 Q84,94 92,86"/>', 2.4, "WHT"),
# Tidebind: a small moon tethered to a figure, particles flowing back along the tether.
"roche_e":
  HALO(28, 40, 16) + S('<circle cx="28" cy="40" r="12"/>', 3)
  + L('<path d="M38,46 Q64,52 82,70"/>', 3, "ACC")
  + DOT(52, 50, 2.6, SIL) + DOT(66, 56, 2.6, SIL)
  + S('<circle cx="92" cy="58" r="9"/><path d="M78,108 L82,74 Q92,68 102,74 L106,108 Z"/>', 3),
# Roche Limit: a planet whose ring tears apart into fragments, pull arrows inward.
"roche_r":
  HALO(64, 60, 36) + S('<circle cx="64" cy="60" r="16"/>', 3)
  + G(L('<path d="M22,60 A42,14 0 0,1 46,48 M82,48 A42,14 0 0,1 106,60 M102,68 A42,14 0 0,1 78,73 M50,73 A42,14 0 0,1 26,68"/>', 4, "ACC")
      + F('<path d="M60,44 l4,-4 l3,5 Z M112,52 l4,-2 l1,5 Z M12,66 l5,-2 l0,5 Z M66,78 l4,1 l-2,4 Z"/>', "WHT"), "rotate(-22 64 60)")
  + arrow(16, 22, 34, 36, 2.6, "WHT", 7) + arrow(112, 22, 94, 36, 2.6, "WHT", 7),
})


# Vela: Halcyon sail-rigged Marksman. Pale-blue foil sails with sun-gold seams (GOLD).
GOLD = "#F2C14E"
def sail(x, y, k=1.0):
    """A triangular light-sail, mast at x from y up 58*|k|; k<0 mirrors it left (absolute coords: no transform, so the glow filter isn't clipped)."""
    return f'<path d="M{x},{y} L{x},{y - 58 * abs(k):g} Q{x + 30 * k:g},{y - 34 * abs(k):g} {x + 38 * k:g},{y} Z"/>'
GLYPHS.update({
# Trade Wind: a sail with speed lines streaming behind it.
"vela_passive":
  S(sail(56, 98), 3)
  + L('<path d="M58,92 Q76,68 84,96"/>', 2, GOLD)
  + L('<path d="M54,104 L100,104"/>', 3, "WHT")
  + L('<path d="M14,52 L42,52 M10,66 L40,66 M18,80 L44,80"/>', 2.6, "ACC"),
# Sail Shot: a lance of light piercing three rings.
"vela_q":
  RING(36, 64, 12, 2.4, "ACC") + RING(62, 64, 12, 2.4, "ACC") + RING(88, 64, 12, 2.4, "ACC")
  + L('<path d="M10,64 L116,64"/>', 6, "WHT") + L('<path d="M10,64 L116,64"/>', 2, "ACC")
  + F('<path d="M116,64 L102,56 L104,64 L102,72 Z"/>', "WHT")
  + DOT(36, 64, 2.4, GOLD) + DOT(62, 64, 2.4, GOLD) + DOT(88, 64, 2.4, GOLD),
# Unfurl: two sails spreading wide from a back rig, wind trails thinning out.
"vela_w":
  S(sail(68, 92), 3)
  + S(sail(60, 92, -1), 3)
  + L('<path d="M64,94 L64,108"/>', 3, "WHT")
  + L('<path d="M70,80 Q90,60 100,92 M58,80 Q38,60 28,92"/>', 1.8, GOLD)
  + L('<path d="M14,100 L30,100 M18,112 L28,112"/>', 2.2, "ACC"),
# Tack: a zig-zag course with an arrow head, a short wake arc.
"vela_e":
  L('<path d="M18,104 L46,76 L34,58 L70,40"/>', 4, "WHT")
  + arrow(70, 40, 100, 26, 4, "ACC", 11)
  + L('<path d="M14,112 Q30,104 44,110"/>', 2, GOLD),
# Solar Sail: a glowing sail turned to a sun, a gold range ring at its foot.
"vela_r":
  HALO(90, 30, 18) + F(star(90, 30, 14, 9, 12), GOLD) + DOT(90, 30, 7, "WHT")
  + S(sail(36, 100), 3)
  + L('<path d="M40,90 Q56,70 68,96"/>', 1.8, GOLD)
  + f'<ellipse cx="54" cy="106" rx="36" ry="9" fill="none" stroke="{GOLD}" stroke-width="3" stroke-dasharray="6 4" filter="url(#g1)"/>',
})


# Umbra: Drifter eclipse Warden. Black disc (VOID) ringed by a gold corona (ACC).
def ECL(cx, cy, r, w=4):
    return (f'<circle cx="{cx}" cy="{cy}" r="{r + 6}" fill="url(#core)" opacity="0.7"/>'
            + f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="VOID" stroke="ACC" stroke-width="{w}" filter="url(#g1)"/>')
GLYPHS.update({
# Penumbra: an eclipse disc with motes drifting in to it from three sides.
"umbra_passive":
  ECL(64, 64, 22)
  + RING(64, 64, 40, 2, "ACC", "3 5")
  + DOT(20, 40, 3.5) + DOT(108, 44, 3.5) + DOT(64, 112, 3.5)
  + L('<path d="M26,44 L40,52 M102,48 L88,54 M64,106 L64,92"/>', 2, "ACC"),
# Crescent Snap: a crescent of flame sweeping across.
"umbra_q":
  S('<path d="M22,96 A48,48 0 0,1 100,26 A38,38 0 0,0 34,98 Z"/>', 3.5)
  + L('<path d="M30,92 A42,42 0 0,1 96,32"/>', 2.2, "WHT")
  + F(star(100, 26, 12, 4, 6), "ACC") + F(star(22, 96, 8, 3, 6), "ACC"),
# Totality: a full eclipse throwing rays out all round.
"umbra_w":
  L(''.join(f'<path d="M{64 + 30 * c:.1f},{64 + 30 * s:.1f} L{64 + 52 * c:.1f},{64 + 52 * s:.1f}"/>'
            for c, s in [(1, 0), (.707, .707), (0, 1), (-.707, .707), (-1, 0), (-.707, -.707), (0, -1), (.707, -.707)]), 4, "ACC")
  + ECL(64, 64, 24, 5),
# Eclipse Step: a dark disc sliding across a sun, with a motion streak.
"umbra_e":
  DOT(80, 60, 30, "ACC") + f'<circle cx="80" cy="60" r="30" fill="url(#core)"/>'
  + '<circle cx="66" cy="64" r="26" fill="VOID" stroke="WHT" stroke-width="2"/>'
  + L('<path d="M10,58 L36,58 M14,72 L40,72 M20,86 L44,84"/>', 3, "WHT"),
# Full Eclipse: a black dome with a burning rim and stars inside.
"umbra_r":
  f'<path d="M14,98 A50,50 0 0,1 114,98 Z" fill="VOID" stroke="ACC" stroke-width="5" filter="url(#g1)"/>'
  + L('<path d="M8,100 L120,100"/>', 4, "ACC")
  + F(star(46, 74, 4, 1.5, 4)) + F(star(78, 62, 5, 2, 4)) + F(star(90, 84, 3, 1, 4)) + F(star(60, 54, 3, 1, 4))
  + L('<path d="M64,18 L64,34 M30,30 L38,42 M98,30 L90,42"/>', 3, "ACC"),
})


# Kessler: Kestrel debris Mage. Scrap shards (WHT) linked by cyan streaks (ACC).
def SHARD(x, y, s=1.0, rot=0):
    return G(S('<path d="M-6,-8 L7,-5 L5,7 L-7,5 Z"/>', 2.5), f"translate({x},{y}) rotate({rot}) scale({s})")
GLYPHS.update({
# Cascade: a debris ring orbiting a bright core.
"kessler_passive":
  HALO(64, 64, 22) + DOT(64, 64, 7)
  + f'<ellipse cx="64" cy="64" rx="46" ry="20" fill="none" stroke="ACC" stroke-width="2.4" stroke-dasharray="6 4" transform="rotate(-20 64 64)" filter="url(#g1)"/>'
  + SHARD(22, 78, 1.1, 20) + SHARD(104, 50, 1.1, -30) + SHARD(84, 86, 0.9, 60) + SHARD(42, 40, 0.9, -10),
# Shrapnel Burst: a cluster exploding over a target circle.
"kessler_q":
  RING(64, 92, 26, 2.6, "ACC", "6 4")
  + F(star(64, 60, 18, 7, 9), "ACC")
  + SHARD(28, 34, 1, 30) + SHARD(100, 30, 1, -20) + SHARD(24, 74, 0.9, 70) + SHARD(104, 72, 0.9, 10)
  + L('<path d="M54,52 L34,38 M74,52 L94,36 M52,66 L30,74 M76,66 L98,72"/>', 2, "WHT"),
# Debris Field: a swirl of fragments over a ground disc.
"kessler_w":
  f'<ellipse cx="64" cy="90" rx="50" ry="16" fill="url(#tint)" stroke="ACC" stroke-width="2.4" filter="url(#g1)"/>'
  + L('<path d="M64,74 m-34,0 a34,14 0 1,1 68,0 M44,60 a20,9 0 1,1 40,0"/>', 2.4, "WHT")
  + SHARD(34, 72, 0.9, 10) + SHARD(94, 70, 0.9, 50) + SHARD(64, 46, 1, -30) + SHARD(80, 56, 0.7, 20),
# Clear Orbit: a ring of shards closing around a shield.
"kessler_e":
  S('<path d="M64,30 L92,40 Q92,80 64,100 Q36,80 36,40 Z"/>', 3.5)
  + L('<path d="M64,42 L64,86 M48,58 L80,58"/>', 2.2, "WHT")
  + RING(64, 64, 48, 2, "ACC", "4 6")
  + SHARD(18, 60, 0.9, 0) + SHARD(110, 66, 0.9, 40) + SHARD(64, 16, 0.9, 80) + SHARD(64, 112, 0.9, 20),
# Kessler Syndrome: a branching collision chain between impact sparks.
"kessler_r":
  L('<path d="M14,108 L44,72 L80,84 L98,44 M44,72 L52,34 M80,84 L114,104"/>', 4, "ACC")
  + L('<path d="M14,108 L44,72 L80,84 L98,44"/>', 1.6, "WHT")
  + F(star(44, 72, 10, 3.5, 6)) + F(star(80, 84, 10, 3.5, 6)) + F(star(98, 44, 12, 4, 6), "ACC")
  + F(star(52, 34, 7, 2.5, 6)) + F(star(114, 104, 7, 2.5, 6)) + SHARD(14, 108, 1.1, 30),
})

# Retouch pass (2026-12-06 icon sweep): shrink glyphs that ran into the frame
# edge or under the damage badge. "edge" scales about the center; "badge"
# scales toward the top left, away from the bottom-right badge.
_EDGE, _BADGE = "translate(8.96,8.96) scale(0.86)", "translate(6,6) scale(0.86)"
for _n, _t in {
	"rover_q": _EDGE, "rivet_q": _EDGE, "magnetar_r": _EDGE, "vesper_r": _EDGE,
	"summit_w": _EDGE, "summit_r": _BADGE, "summit_e": _BADGE, "coil_w": _BADGE,
	"astronaut_e": _BADGE, "monolith_e": _BADGE,
}.items():
	GLYPHS[_n] = G(GLYPHS[_n], _t)


# The Drone Druid: Drifter minion-wave Enchanter. Each brood's spells use its
# own accent (green Bramble melee, amber Hornet ranged, copper Carapace cannon);
# the passive and Brood Shift keep his moss green. Brood spells are not read
# from data/ slots, so EXTRA_INFO gives their slot, accent and badge.
DD_GREEN, DD_AMBER, DD_COPPER, DD_HONEY = "#8CFF5A", "#FFC23A", "#FF8A4A", "#FFD27A"
EXTRA_INFO = {}
# Voyager id -> icon accent that wins over its data tint (keeps a hue apart from a neighbor's).
ACCENT_OVERRIDE = {}
for _b, _acc in ((1, DD_GREEN), (2, DD_AMBER), (3, DD_COPPER)):
    for _k in "RWE":
        EXTRA_INFO[f"drone_druid_{_k.lower()}{_b}"] = (_k, _acc, "")
EXTRA_INFO["drone_druid_passive"] = ("P", DD_GREEN, "")
EXTRA_INFO["drone_druid_q"] = ("Q", DD_GREEN, "")
GLYPHS.update({
# Hive Tending: a honeycomb hive with a leaf and orbiting drone dots.
"drone_druid_passive":
  HALO(64, 64, 30) + S(hexa(56, 60, 16), 3) + S(hexa(84, 60, 16), 3) + S(hexa(70, 84, 16), 3)
  + F(f'<path d="{LEAF}" transform="translate(70,84) rotate(30)"/>', "WHT")
  + RING(64, 64, 46, 1.6, "ACC", "3 7") + DOT(22, 50, 3.5, DD_HONEY) + DOT(106, 72, 3.5, DD_HONEY) + DOT(60, 18, 3, DD_HONEY),
# Brood Shift: three brood dots (green, amber, copper) chasing each other around a cycle.
"drone_druid_q":
  HALO(64, 64, 34)
  + L('<path d="M64,26 A38,38 0 0,1 97,83 M90,91 A38,38 0 0,1 33,86 M30,78 A38,38 0 0,1 56,27"/>', 3.4, "WHT")
  + DOT(64, 26, 9, DD_GREEN) + DOT(97, 83, 9, DD_AMBER) + DOT(31, 83, 9, DD_COPPER)
  + F(hexa(64, 64, 10), "ACC"),
# Sprout: a pod splitting open on the ground with two leaves rising.
"drone_druid_r1":
  S('<path d="M34,96 Q64,108 94,96 L88,84 Q64,92 40,84 Z"/>', 3)
  + S('<path d="M46,86 Q42,58 64,50 Q86,58 82,86 Q64,94 46,86 Z"/>', 3)
  + L('<path d="M64,86 L64,40"/>', 3.2, "WHT")
  + F(f'<path d="{LEAF}" transform="translate(64,44) rotate(-50) scale(0.9)"/>', "WHT")
  + F(f'<path d="{LEAF}" transform="translate(64,40) rotate(45) scale(0.9)"/>', "ACC"),
# Hornet Nest: a hanging paper nest with banded layers and a wasp leaving.
"drone_druid_r2":
  L('<path d="M58,10 L58,24"/>', 3, "WHT")
  + S('<ellipse cx="58" cy="64" rx="30" ry="40"/>', 3)
  + L('<path d="M32,46 Q58,54 84,46 M29,64 Q58,72 87,64 M32,82 Q58,90 84,82"/>', 2, "ACC")
  + F('<ellipse cx="58" cy="96" rx="8" ry="5"/>', "#0B0F1A")
  + F('<ellipse cx="100" cy="34" rx="7" ry="4.5"/>', "WHT") + L('<path d="M94,28 L90,22 M100,28 L104,22"/>', 1.6, "ACC"),
# Carapace Hatch: a large egg with a jagged crack and a glow inside.
"drone_druid_r3":
  HALO(64, 66, 30) + S('<path d="M64,18 Q94,24 96,70 Q94,104 64,108 Q34,104 32,70 Q34,24 64,18 Z"/>', 3.4)
  + L('<path d="M34,66 L46,58 L54,70 L64,56 L74,72 L84,58 L95,66"/>', 3.2, "WHT")
  + L('<path d="M44,40 Q48,32 56,28"/>', 2, "ACC"),
# Thornhide: a shield bristling with thorns.
"drone_druid_w1":
  S(f'<path d="{SHIELD}"/>', 3.4)
  + L('<path d="M30,40 L18,32 M98,40 L110,32 M32,70 L18,72 M96,70 L110,72 M46,94 L38,106 M82,94 L90,106 M64,20 L64,8"/>', 3, "ACC")
  + L('<path d="M64,34 L64,90 M64,50 L50,40 M64,50 L78,40 M64,68 L48,58 M64,68 L80,58"/>', 2.6, "WHT"),
# Stinger Frenzy: a stinger with speed lines and attack-speed chevrons.
"drone_druid_w2":
  S('<path d="M30,40 Q60,30 92,62 L108,78 L86,72 Q54,64 30,40 Z"/>', 3)
  + L('<path d="M44,44 L52,54 M58,44 L64,58 M72,50 L76,64"/>', 2.2, "WHT")
  + L('<path d="M14,70 L40,70 M10,82 L34,82 M18,94 L46,94"/>', 2.6, "ACC")
  + L('<path d="M58,98 L66,90 L74,98 M58,110 L66,102 L74,110"/>', 3, "WHT"),
# Commandeer: a yoke ring around a cannon minion, a lead line back to him.
"drone_druid_w3":
  RING(64, 58, 34, 4, "ACC") + RING(64, 58, 26, 1.6, "WHT", "4 4")
  + S('<rect x="50" y="48" width="28" height="22" rx="5"/>', 3) + L('<path d="M78,56 L92,52"/>', 4, "WHT")
  + L('<path d="M64,92 Q60,104 40,112"/>', 2.6, "WHT") + DOT(38, 112, 4.5, "ACC"),
# Overrun: forward-charging chevrons swarming a marked target.
"drone_druid_e1":
  L('<path d="M14,40 L34,64 L14,88 M34,40 L54,64 L34,88 M54,40 L74,64 L54,88"/>', 5, "ACC")
  + RING(96, 64, 16, 3, "WHT") + DOT(96, 64, 5, "WHT")
  + L('<path d="M96,40 L96,48 M96,80 L96,88 M120,64 L112,64"/>', 2.4, "WHT"),
# Crossfire: crossed stinger arrows over a target with a splash ring.
"drone_druid_e2":
  RING(64, 64, 22, 2.4, "ACC", "4 4") + DOT(64, 64, 6, "WHT")
  + arrow(18, 106, 58, 70, 3.6, "WHT", 10) + arrow(110, 106, 70, 70, 3.6, "WHT", 10) + arrow(64, 12, 64, 50, 3.6, "ACC", 10),
# Bombard: a cannonball under a shield arc, flying at a target.
"drone_druid_e3":
  # Bombard: a shielded cannon minion firing on its target.
  S('<path d="M28,74 L82,44 L90,58 L36,88 Z"/>', 3.4) + S('<circle cx="42" cy="90" r="12"/>', 3) + RING(42, 90, 4, 2, "WHT")
  + S(f'<path d="{SHIELD}" transform="translate(30,36) scale(0.4) translate(-64,-64)"/>', 3)
  + HALO(100, 42, 14) + DOT(100, 42, 4) + L('<path d="M96,30 L104,22 M106,40 L118,38 M104,52 L112,58"/>', 2.2),
})

# Hawser: Halcyon mooring rigger. Braided cable and a weighted grapnel head (WHT), cyan glow (ACC).
def GRAP(cx, cy, r=9):  # the fist-sized weighted cable head, glowing
    return HALO(cx, cy, r + 8) + S(f'<circle cx="{cx}" cy="{cy}" r="{r}"/>', 3) + DOT(cx, cy, r * 0.38)
GLYPHS.update({
# Tip Weight: a cable ending in a glowing weight, the outer band of its reach ringed.
"hawser_passive":
  L('<path d="M34,30 A64,64 0 0 1 98,94"/>', 1.8, "ACC").replace('stroke-width="1.8"', 'stroke-width="1.8" stroke-dasharray="3 5"')
  + L('<path d="M34,50 A44,44 0 0 1 78,94"/>', 1.8, "ACC").replace('stroke-width="1.8"', 'stroke-width="1.8" stroke-dasharray="3 5"')
  + L('<path d="M30,98 Q44,72 70,60"/>', 3, "WHT")
  + GRAP(76, 56, 10)
  + L('<path d="M92,36 L98,28 M96,58 L106,60 M84,74 L90,82"/>', 2.4, "WHT"),
# Whipcrack: the cable lashed out in an arc, cracking at the tip.
"hawser_q":
  L('<path d="M14,106 Q20,52 78,36"/>', 4, "WHT")
  + L('<path d="M26,110 Q40,68 88,56"/>', 2.2, "ACC") + L('<path d="M38,114 Q60,86 98,80"/>', 1.6, "ACC")
  + HALO(90, 32, 26) + F(star(90, 32, 22, 8, 8), "ACC") + DOT(90, 32, 6)
  + L('<path d="M90,6 L90,14 M114,32 L122,32 M107,15 L113,9 M107,49 L113,55 M66,14 L72,19"/>', 2.6, "WHT"),
# Snag: a grapnel hook flying down a line, its cable trailing behind.
"hawser_w":
  L('<path d="M10,114 C34,104 18,72 40,70 C58,68 52,84 66,74"/>', 3, "WHT").replace('stroke-width="3"', 'stroke-width="3" stroke-dasharray="7 4"')
  + HALO(80, 50, 22)
  + S('<path d="M66,74 L82,48"/>', 6)
  + S('<path d="M82,48 Q66,32 72,16 M82,48 Q90,26 106,22 M82,48 Q104,50 112,68"/>', 5.5)
  + L('<path d="M72,16 L80,22 M106,22 L104,32 M112,68 L102,66"/>', 3.4, "WHT")
  + RING(64, 76, 5, 3, "ACC"),
# Belay: an anchor spiked into the ground with a rope loop through its ring.
"hawser_e":
  L('<path d="M10,108 L118,108"/>', 2.4, "ACC")
  + L('<path d="M22,116 L30,108 M44,116 L52,108 M76,116 L84,108 M98,116 L106,108"/>', 1.8, "ACC")
  + S('<path d="M56,40 L72,40 L67,108 L61,108 Z"/>', 3)
  + S('<rect x="52" y="32" width="24" height="10" rx="2"/>', 3)
  + L('<ellipse cx="64" cy="66" rx="16" ry="6"/><ellipse cx="64" cy="78" rx="15" ry="5.5"/>', 4, "WHT")
  + L('<path d="M48,70 Q30,62 26,40 Q24,26 14,20"/>', 4, "WHT")
  + L('<path d="M96,56 L84,66 M96,84 L84,76 M100,70 L86,70"/>', 3, "ACC")
  + HALO(64, 72, 22),
# Hard Over: a cable swirled round in a full turn, two bodies flung off it.
"hawser_r":
  HALO(64, 64, 28)
  + L('<path d="M64,64 m-34,0 a34,34 0 1 1 22,32"/>', 4, "WHT")
  + arrow(52, 96, 40, 92, 3.5, "WHT", 9)
  + GRAP(64, 64, 8)
  + DOT(104, 30, 7, "ACC") + DOT(112, 52, 7, "ACC")
  + L('<path d="M86,40 L98,33 M92,58 L104,54"/>', 2.4, "ACC"),
})

# Coupler: Halcyon freight tug. Chain links and coupling claws (WHT), lime glow (ACC).
def CHAIN(x1, y1, x2, y2, n, w=3, col="WHT", rx=7, ry=4):  # n oval links along a line, alternating flat/edge-on
    import math
    a = math.degrees(math.atan2(y2 - y1, x2 - x1))
    out = ""
    for i in range(n):
        t = (i + 0.5) / n
        cx, cy = x1 + (x2 - x1) * t, y1 + (y2 - y1) * t
        r2 = ry if i % 2 == 0 else ry * 0.35
        out += f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx}" ry="{r2:.1f}" transform="rotate({a:.1f} {cx:.1f} {cy:.1f})"/>'
    return L(out, w, col)
def CLAW(cx, cy, s=1.0):  # an open coupling knuckle facing right
    p = lambda x, y: f"{cx + x * s:.1f},{cy + y * s:.1f}"
    return S(f'<path d="M{p(-12,-10)} L{p(4,-10)} L{p(14,-18)} L{p(18,-12)} L{p(8,-2)} L{p(8,2)} L{p(18,12)} L{p(14,18)} L{p(4,10)} L{p(-12,10)} Z"/>', 3)
GLYPHS.update({
# Slack: two enemy rings linked by a chain, the far one lit as an effect jumps across.
"coupler_passive":
  RING(36, 76, 15, 3.5, "WHT") + RING(92, 52, 15, 3.5, "ACC") + HALO(92, 52, 20)
  + CHAIN(50, 70, 78, 58, 3, 3, "WHT")
  + L('<path d="M86,30 L82,22 M104,36 L112,30 M110,58 L118,60"/>', 2.4, "ACC")
  + DOT(92, 52, 4, "ACC"),
# Hitch Chain: a coupling claw flung out on its chain, a second link line trailing to another target.
"coupler_q":
  CHAIN(14, 112, 64, 62, 5, 3, "WHT")
  + CLAW(76, 50, 1.0).replace("<path", '<path transform="rotate(-45 76 50)"')
  + L('<path d="M92,36 Q106,50 104,64"/>', 2, "ACC").replace('stroke-width="2"', 'stroke-width="2" stroke-dasharray="4 4"')
  + RING(104, 74, 8, 3, "ACC"),
# Buffer: a rail buffer plate on its spring rod, with a shield arc in front.
"coupler_w":
  L('<path d="M14,90 L114,90"/>', 2, "ACC")
  + L('<path d="M22,82 l6,-10 l6,10 l6,-10 l6,10 l6,-10 l6,10 M70,82 l6,-10 l6,10 l6,-10 l6,10 l6,-10 l6,10"/>', 2.6, "WHT")
  + HALO(64, 52, 32)
  + S('<circle cx="64" cy="52" r="30"/>', 3.5)
  + RING(64, 52, 20, 2.6, "WHT") + DOT(64, 52, 6, "ACC")
  + DOT(64, 28, 2.6) + DOT(64, 76, 2.6) + DOT(40, 52, 2.6) + DOT(88, 52, 2.6)
  + L('<path d="M16,40 L26,44 M112,40 L102,44 M18,26 L28,32 M110,26 L100,32"/>', 2.6, "ACC"),
# Drawbar: a drawbar locking two cars together, arrows pulling both ends in.
"coupler_e":
  L('<path d="M6,100 L122,100"/>', 2, "ACC")
  + S('<path d="M8,48 L50,48 L50,84 L8,84 Z"/>', 3) + S('<path d="M78,48 L120,48 L120,84 L78,84 Z"/>', 3)
  + L('<path d="M14,58 L44,58 M84,58 L114,58"/>', 2, "WHT")
  + S('<rect x="48" y="62" width="32" height="10" rx="2"/>', 3.4) + L('<path d="M52,67 L76,67"/>', 2.6, "ACC")
  + S('<circle cx="20" cy="90" r="8"/><circle cx="40" cy="90" r="8"/><circle cx="88" cy="90" r="8"/><circle cx="108" cy="90" r="8"/>', 3)
  + DOT(20, 90, 2.6) + DOT(40, 90, 2.6) + DOT(88, 90, 2.6) + DOT(108, 90, 2.6)
  + HALO(64, 67, 18) + DOT(56, 67, 3, "ACC") + DOT(72, 67, 3, "ACC"),
# Runaway Train: a locomotive front charging at you, headlight blazing, track rails underneath.
"coupler_r":
  HALO(64, 50, 30)
  + S('<path d="M34,96 L34,46 Q34,26 64,26 Q94,26 94,46 L94,96 Z"/>', 3.5)
  + RING(64, 50, 11, 4, "ACC") + DOT(64, 50, 5)
  + L('<path d="M42,76 L86,76 M46,86 L82,86"/>', 2.4, "WHT")
  + L('<path d="M24,118 L44,98 M104,118 L84,98 M30,110 L98,110"/>', 2.6, "ACC")
  + L('<path d="M14,42 L24,46 M114,42 L104,46 M18,60 L28,60 M110,60 L100,60"/>', 2.4, "WHT"),
})
# Geyser: Drifter ice-moon crawler. Cracked frost plates (WHT lines), steam
# plumes and eruptions in pale ice-cyan (ACC). Icons are drawn before
# data/geyser.tres exists, so EXTRA_INFO gives slot, accent and badge (data wins later).
def PLUME(cx, base, top, w=12):  # a rising steam column that billows into three puffs at the top
    r = w * 0.6
    y = top + w * 0.9
    pts = [(cx - 1.0 * w, y + 0.45 * w), (cx - 0.45 * w, y - 0.45 * w), (cx + 0.45 * w, y - 0.45 * w), (cx + 1.0 * w, y + 0.45 * w)]
    d = f"M{cx - 0.3 * w:.1f},{base} L{pts[0][0]:.1f},{pts[0][1]:.1f} "
    for x, yy in pts[1:]:
        d += f"A{r:.1f},{r:.1f} 0 1 1 {x:.1f},{yy:.1f} "
    return f'<path d="{d}L{cx + 0.3 * w:.1f},{base} Z"/>'
GEY = "#9FF0FF"
GLYPHS.update({
# Thin Crust: a cracked circle of crust with a small eruption at its centre.
"geyser_passive":
  S('<ellipse cx="64" cy="76" rx="50" ry="26"/>', 3)
  + L('<path d="M64,76 L44,64 L28,68 M44,64 L40,52 M64,76 L88,62 L104,70 M88,62 L84,52 M64,76 L52,94 L40,96 M64,76 L80,96 L96,92 M64,76 L66,100"/>', 2.6, "ACC")
  + HALO(64, 76, 14) + DOT(64, 76, 4, "ACC")
  + F('<path d="M40,36 L50,30 L54,40 L44,44 Z"/>', "WHT") + F('<path d="M78,28 L90,32 L86,42 L76,38 Z"/>', "WHT")
  + L('<path d="M46,48 L48,54 M82,46 L80,52"/>', 2, "WHT"),
# Crackline: a jagged crack running away across the ground, steam rising along it.
"geyser_q":
  L('<path d="M10,116 L48,58 M118,116 L80,58"/>', 1.8, "ACC")
  + L('<path d="M64,118 L58,104 L68,94 L60,84 L66,74 L62,66 L65,58"/>', 5, "ACC")
  + L('<path d="M58,104 L46,102 M68,94 L80,92 M60,84 L52,80 M66,74 L74,72"/>', 2, "WHT")
  + S('<circle cx="46" cy="94" r="7"/><circle cx="40" cy="88" r="5"/>', 2.4)
  + S('<circle cx="80" cy="84" r="6"/><circle cx="86" cy="78" r="4.5"/>', 2.4)
  + S('<circle cx="58" cy="62" r="5"/><circle cx="54" cy="56" r="3.5"/>', 2.2)
  + DOT(65, 54, 3, "ACC"),
# Steam Mantle: a domed frost shell wrapped in a ring of steam.
"geyser_w":
  HALO(64, 66, 40)
  + S('<path d="M32,86 Q34,44 64,38 Q94,44 96,86 Z"/>', 3.4)
  + L('<path d="M64,38 L60,56 L70,68 L64,86 M46,52 L54,64 M82,52 L74,64"/>', 2.4, "ACC")
  + L('<path d="M16,94 Q12,62 34,38 Q52,20 78,22"/>', 3.4, "WHT")
  + L('<path d="M112,74 Q116,104 88,108 Q60,112 40,102"/>', 3.4, "WHT")
  + L('<path d="M90,24 Q104,28 110,40 M22,100 Q18,96 16,94"/>', 2.4, "WHT")
  + arrow(84, 22, 94, 26, 2.6, "WHT", 7),
# Blowhole: a vertical steam jet with the crawler riding the top.
"geyser_e":
  S('<ellipse cx="64" cy="108" rx="30" ry="8"/>', 2.6)
  + S(PLUME(64, 106, 48, 14), 3)
  + S('<path d="M44,40 Q46,22 64,20 Q82,22 84,40 Z"/>', 3)
  + L('<path d="M46,40 L38,48 M54,40 L50,50 M74,40 L78,50 M82,40 L90,48"/>', 2.4, "WHT")
  + arrow(104, 92, 104, 34, 2.6, "ACC", 8),
# Cryovolcano: an ice cone erupting, three rings spreading on the ground.
"geyser_r":
  RING(64, 100, 14, 2.4, "ACC") + '<ellipse cx="64" cy="100" rx="38" ry="13" fill="none" stroke="ACC" stroke-width="2" stroke-dasharray="5 4" filter="url(#g1)"/>'
  + '<ellipse cx="64" cy="100" rx="58" ry="20" fill="none" stroke="WHT" stroke-width="1.6" stroke-dasharray="3 6" filter="url(#g1)"/>'
  + S('<path d="M34,98 L54,58 L74,58 L94,98 Z"/>', 3.4)
  + L('<path d="M54,58 L60,72 L56,86 M74,58 L70,76"/>', 2.2, "WHT")
  + HALO(64, 48, 26)
  + L('<path d="M64,54 L64,14 M60,54 L36,20 M68,54 L92,20 M58,56 L22,38 M70,56 L106,38"/>', 3, "ACC")
  + F('<path d="M64,6 L69,16 L64,24 L59,16 Z"/>', "WHT") + F('<path d="M30,12 L38,18 L36,28 L28,22 Z"/>', "WHT")
  + F('<path d="M98,12 L100,22 L92,28 L90,18 Z"/>', "WHT") + F('<path d="M14,32 L24,32 L22,42 L14,40 Z"/>', "WHT")
  + F('<path d="M114,32 L114,42 L106,42 L104,32 Z"/>', "WHT"),
})
for _k, _s, _d in (("passive", "P", "energy"), ("q", "Q", "energy"), ("w", "W", ""), ("e", "E", "energy"), ("r", "R", "energy")):
    EXTRA_INFO[f"geyser_{_k}"] = (_s, GEY, _d)
# Pale ice-cyan, not the deeper blue his tint gives, so his icons stay apart from Hawser's.
ACCENT_OVERRIDE["geyser"] = GEY
# Sharkbite (Corsa repo robot) and Jarvis (his robo-shark). Teal-cyan accent
# (ACC), white detail, blood-red (#FF3A4A) for Bite Marks, teeth and the fin
# tip. Drawn before data/sharkbite.tres exists, so EXTRA_INFO gives slot,
# accent and badge; riding forms are sharkbite_cq/cw/ce/cr.
SB = "#4FE6FF"
RED = "#FF3A4A"
def FIN(x, y, s=1.0, broken=False):  # a swept-back dorsal fin standing on (x, y)
    p = lambda a, b: f"{x + a * s:.1f},{y + b * s:.1f}"
    if broken:
        return S(f'<path d="M{p(-16,0)} L{p(-2,-26)} L{p(6,-28)} L{p(8,-22)} L{p(18,0)} Z"/>', 3)
    return S(f'<path d="M{p(-16,0)} Q{p(-4,-20)} {p(12,-34)} Q{p(8,-14)} {p(18,0)} Z"/>', 3)
def WAVE(y, x0=10, x1=118, amp=5, n=4, w=2.6, col="WHT"):
    step = (x1 - x0) / n
    d = f"M{x0},{y} " + " ".join(f"Q{x0 + step * (i + 0.5):.1f},{y - amp if i % 2 == 0 else y + amp} {x0 + step * (i + 1):.1f},{y}" for i in range(n))
    return L(f'<path d="{d}"/>', w, col)
def JAV(x1, y1, x2, y2, w=4):  # the Javelin of Jarvis: shaft plus a fin-tip head at (x2, y2)
    import math
    ang = math.atan2(y2 - y1, x2 - x1)
    hx, hy = x2 - 16 * math.cos(ang), y2 - 16 * math.sin(ang)
    nx, ny = -math.sin(ang) * 7, math.cos(ang) * 7
    head = f'<path d="M{x2},{y2} L{hx + nx:.1f},{hy + ny:.1f} L{hx - nx * 0.4:.1f},{hy - ny * 0.4:.1f} Z"/>'
    return L(f'<path d="M{x1},{y1} L{hx:.1f},{hy:.1f}"/>', w, "WHT") + S(head, 2.6)
def JAWS(cx, cy, gap, s=1.0):  # front view of open shark jaws, red plasma teeth
    p = lambda a, b: f"{cx + a * s:.1f},{cy + b * s:.1f}"
    top = S(f'<path d="M{p(-40,-gap)} Q{p(0,-gap-34)} {p(40,-gap)} Q{p(0,-gap-10)} {p(-40,-gap)} Z"/>', 3)
    bot = S(f'<path d="M{p(-36,gap)} Q{p(0,gap+30)} {p(36,gap)} Q{p(0,gap+9)} {p(-36,gap)} Z"/>', 3)
    teeth = "".join(f'<path d="M{p(-28 + 11 * i, -gap - 4)} l{4 * s:.1f},{11 * s:.1f} l{4 * s:.1f},{-11 * s:.1f} Z"/>' for i in range(6))
    teeth += "".join(f'<path d="M{p(-24 + 11 * i, gap + 4)} l{4 * s:.1f},{-10 * s:.1f} l{4 * s:.1f},{10 * s:.1f} Z"/>' for i in range(5))
    return top + bot + F(teeth, RED)
def NOTCHES(x, y, n=3, col=RED):  # the three tally notches / Bite Marks
    return L("".join(f'<path d="M{x + 9 * i},{y} l6,-12"/>' for i in range(n)), 3.2, col)
def JAV_BIG(x1, y1, x2, y2, w=4.5):  # javelin with an oversized shark-fin head at (x2, y2)
    import math
    ang = math.atan2(y2 - y1, x2 - x1)
    c, sn = math.cos(ang), math.sin(ang)
    P = lambda a, b: f"{x2 + a * c - b * sn:.1f},{y2 + a * sn + b * c:.1f}"
    head = f'<path d="M{P(0,0)} Q{P(-18,-8)} {P(-44,-22)} Q{P(-34,-5)} {P(-40,9)} Z"/>'
    return L(f'<path d="M{x1},{y1} L{x2 - 38 * c:.1f},{y2 - 38 * sn:.1f}"/>', w, "WHT") + S(head, 3.2) + L(f'<path d="M{P(-30,-3)} L{P(-14,-3)}"/>', 2.4, RED)
GLYPHS.update({
# Each icon has one clear subject, so none read alike: passive = blood drop
# in the water; Q = thrown javelin; Q recast = dash to the stuck javelin;
# W = fin circling a target; E = hop and bounce; R = blood trail to a
# revealed eye. Jarvis icons use a steel-blue accent (JV): CQ = shark head
# in profile, jaw open; CW = curled spinning shark; CE = drill nose bursting
# out of the ground; CR = jaws over an execute health bar.
"sharkbite_passive":
  HALO(64, 54, 34)
  + F('<path d="M64,16 C64,16 40,46 40,62 C40,76 51,86 64,86 C77,86 88,76 88,62 C88,46 64,16 64,16 Z"/>', RED)
  + L('<path d="M54,52 Q49,62 54,72"/>', 3, "WHT")
  + L('<ellipse cx="64" cy="100" rx="30" ry="6"/>', 2.6, "ACC")
  + L('<ellipse cx="64" cy="100" rx="50" ry="12"/>', 2, "ACC").replace('stroke-width="2"', 'stroke-width="2" stroke-dasharray="5 5"'),
"sharkbite_q":
  L('<path d="M12,104 Q44,10 92,44"/>', 2.6, "ACC").replace('stroke-width="2.6"', 'stroke-width="2.6" stroke-dasharray="4 6"')
  + HALO(90, 70, 26) + JAV_BIG(38, 18, 102, 84, 5),
"sharkbite_q_recast":
  L('<path d="M70,108 L118,108"/>', 2.4, "WHT")
  + HALO(94, 50, 26) + JAV_BIG(84, 112, 100, 14, 5)
  + L('<path d="M14,98 L66,72"/>', 3, "ACC").replace('stroke-width="3"', 'stroke-width="3" stroke-dasharray="2 7"')
  + L('<path d="M20,66 L32,78 L20,90 M36,58 L48,70 L36,82"/>', 3.4, "WHT")
  + arrow(52, 80, 76, 68, 3.4, "ACC", 9),
"sharkbite_w":
  HALO(64, 74, 20) + RING(64, 74, 32, 2.6, "ACC", "6 6")
  + RING(64, 74, 11, 2.6, RED) + DOT(64, 74, 5, RED)
  + L('<path d="M54,42 Q40,44 28,56 M58,46 Q46,52 38,64"/>', 2.6, "WHT")
  + L('<path d="M50,43 L84,43"/>', 2.2, "ACC")
  + FIN(68, 42, 0.85),
"sharkbite_e":
  L('<path d="M10,104 L118,104"/>', 2, "WHT").replace('stroke-width="2"', 'stroke-width="2" stroke-dasharray="3 5"')
  + L('<path d="M18,102 Q46,12 76,98"/>', 4.4, "ACC") + L('<path d="M78,98 Q90,62 102,98"/>', 3.2, "ACC")
  + arrow(99, 86, 102, 99, 3.2, "ACC", 8)
  + L('<path d="M76,100 L66,90 M76,100 L76,86 M76,100 L86,90"/>', 2.6, "WHT"),
"sharkbite_r":
  F("".join(f'<path d="M{x},{y} c0,0 -6,8 -6,12 c0,3.5 2.5,6 6,6 c3.5,0 6,-2.5 6,-6 c0,-4 -6,-12 -6,-12 Z"/>' for x, y in ((20, 98), (36, 84), (48, 68), (62, 56))), RED)
  + HALO(92, 40, 28) + S('<path d="M64,40 Q92,12 120,40 Q92,68 64,40 Z"/>', 3.2)
  + DOT(92, 40, 9, RED) + DOT(92, 40, 3, "WHT"),
"sharkbite_cq":
  L('<path d="M8,52 L26,52 M4,66 L22,66 M8,80 L26,80"/>', 2.6, "WHT")
  + S('<path d="M32,44 Q60,24 96,34 Q112,40 120,54 L80,58 Q56,60 32,64 Z"/>', 3.2)
  + S('<path d="M38,74 Q62,70 82,70 L112,88 Q80,96 58,92 Q44,88 38,82 Z"/>', 3.2)
  + F("".join(f'<path d="M{80 + 9 * i},{57.5 - 0.6 * i} l3.5,9 l3.5,-9 Z"/>' for i in range(4)), RED)
  + F("".join(f'<path d="M{80 + 9 * i},{72 + 4 * i} l3.5,-9 l3.5,9 Z"/>' for i in range(3)), RED)
  + F('<path d="M84,40 L98,42 L96,47 L84,46 Z"/>', RED),
"sharkbite_cw":
  L('<path d="M22,40 A46,30 -25 0 1 100,22"/>', 3, "WHT") + arrow(92, 18, 102, 23, 3, "WHT", 8)
  + L('<path d="M106,90 A46,30 -25 0 1 28,106"/>', 3, "WHT") + arrow(36, 110, 26, 105, 3, "WHT", 8)
  + G(S('<path d="M112,64 Q96,46 64,48 L58,32 L48,49 Q32,52 22,60 L8,48 L14,66 L8,82 L22,72 Q36,82 64,82 Q92,82 104,72 Z"/>', 3.2)
      + F('<path d="M90,70 l4,-7 l4,7 Z M98,70 l4,-6 l4,6 Z"/>', RED)
      + F('<rect x="88" y="56" width="10" height="4" rx="1"/>', RED)
      + L('<path d="M44,56 L44,74 M56,54 L56,76 M70,54 L70,76"/>', 1.8, "ACC"), "rotate(-24 64 64)"),
"sharkbite_ce":
  L('<path d="M8,96 L44,96 M86,96 L120,96"/>', 3, "WHT")
  + L('<path d="M44,96 L36,110 M48,98 L54,114 M86,96 L94,110 M82,98 L76,116"/>', 2.4, "WHT")
  + HALO(66, 58, 30)
  + S('<path d="M46,98 L52,60 Q58,28 82,14 Q80,44 88,98 Z"/>', 3.2)
  + S('<path d="M76,74 L98,56 L94,84 Z"/>', 2.8)
  + F('<path d="M62,44 L76,36 L77,41 L63,49 Z"/>', RED)
  + F('<path d="M24,70 l8,-4 l3,7 l-7,3 Z M100,40 l7,-2 l1,7 l-7,1 Z M30,46 l5,-3 l2,5 l-5,2 Z M108,72 l6,-1 l0,6 l-6,0 Z"/>', "WHT")
  + L('<path d="M36,84 L26,76 M96,90 L108,86"/>', 2.2, "ACC"),
"sharkbite_cr":
  HALO(64, 50, 34) + JAWS(64, 48, 10, 1.2)
  + S('<rect x="20" y="100" width="88" height="14" rx="4"/>', 2.6)
  + F('<rect x="24" y="104" width="24" height="6" rx="2"/>', RED)
  + L('<path d="M50,94 L50,120"/>', 3.4, "WHT"),
})
JV = "#8FB2FF"
for _k, _s, _d in (("passive", "P", "energy"), ("q", "Q", "energy"), ("w", "W", "energy"), ("e", "E", "energy"), ("r", "R", "energy"),
                   ("cq", "Q", "energy"), ("cw", "W", "energy"), ("ce", "E", "energy"), ("cr", "R", "energy"),
                   ("q_recast", "Q", "energy")):
    EXTRA_INFO[f"sharkbite_{_k}"] = (_s, JV if _k.startswith("c") else SB, _d)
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
# Delta-V: a delta triangle with a plus, speed lines behind.
"flyby_w":
  HALO(70, 60, 28) + S('<path d="M70,22 L104,90 L36,90 Z"/>', 3.4)
  + L('<path d="M70,48 L70,74 M57,61 L83,61"/>', 4, "WHT")
  + L('<path d="M10,52 L28,52 M14,68 L30,68 M10,84 L26,84"/>', 2.6, "ACC"),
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
