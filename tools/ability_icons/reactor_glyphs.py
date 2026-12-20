# Reactor page glyphs (exec'd by reactor.py, so every gen_v2 and item motif helper is in scope).
# RG["<option id>"] = SVG body. ACC = the tree, class group or Strain color; url(#P) = its paint.
# Same rules as the v2 ability glyphs: solid inked bodies lit from the top left, only the
# energy glows, chunky shapes that read at 40 px, stay inside 14..114.
RG = {}

# ------------------------------------------------------------------ shared parts


def _bullet(x, y, r=0, s=1.0, mat="url(#C)"):
    """A round, nose pointing up, centered on (x, y)."""
    b = (ink('<path d="M56,52 Q56,28 64,16 Q72,28 72,52 Z"/>', mat, 3)
         + ink('<rect x="55" y="52" width="18" height="34" rx="2"/>', "url(#M)", 3)
         + ink('<rect x="53" y="84" width="22" height="7" rx="2"/>', "url(#Md)", 2.4)
         + spec("M59,48 Q59,32 63,24", 1.4, 0.8) + spec("M58,56 L58,82", 1.3, 0.6))
    return T(b, x - 64, y - 64, r, s)


def _skull(x, y, s=1.0, mat="url(#W)"):
    k = (two_tone("M64,26 Q94,26 96,56 Q96,72 86,78 L86,92 L42,92 L42,78 Q32,72 32,56 Q34,26 64,26 Z", mat, 3.4)
         + ink('<path d="M44,56 Q44,48 54,48 Q60,50 58,62 Q50,66 44,56 Z"/><path d="M84,56 Q84,48 74,48 Q68,50 70,62 Q78,66 84,56 Z"/>', "#0A0E18", 2.2)
         + ink('<path d="M64,64 L69,74 L59,74 Z"/>', "#0A0E18", 1.8)
         + lines("M52,82 L52,92 M60,82 L60,92 M68,82 L68,92 M76,82 L76,92", 2, 0.8)
         + spec("M40,50 Q42,34 58,30", 2, 0.75))
    return T(k, x - 64, y - 64, 0, s)


def _jet(x, y, r=0, s=1.0, flame=True):
    """A thruster nozzle pointing down, exhaust below."""
    j = (ink('<rect x="48" y="20" width="32" height="40" rx="6"/>', "url(#P)", 3.2)
         + ink('<path d="M50,60 L78,60 L86,86 L42,86 Z"/>', "url(#M)", 3.2)
         + ink('<rect x="40" y="84" width="48" height="6" rx="2"/>', "url(#Md)", 2.4)
         + spec("M52,24 L52,56", 1.6, 0.7) + spec("M53,63 L46,84", 1.4, 0.6)
         + rivets([(56, 30), (72, 30)], 1.8))
    if flame:
        j += glow('<path d="M46,92 Q64,130 82,92 Z" fill="ACC" opacity="0.6"/><path d="M54,92 Q64,118 74,92 Z" fill="url(#E)"/>')
    return T(j, x - 64, y - 64, r, s)


def _coin(x, y, r=16, mark=True):
    out = ink(f'<circle cx="{x}" cy="{y}" r="{r}"/>', "url(#C)", 3)
    out += f'<circle cx="{x}" cy="{y}" r="{r * 0.68}" fill="none" stroke="{INK}" stroke-width="1.6" opacity="0.7"/>'
    out += spec(f"M{x - r * 0.7},{y - r * 0.2} A{r * 0.75},{r * 0.75} 0 0 1 {x - r * 0.1},{y - r * 0.72}", 1.8, 0.8)
    if mark:
        out += lines(f"M{x},{y - r * 0.45} L{x},{y + r * 0.45} M{x - r * 0.3},{y - r * 0.2} L{x + r * 0.3},{y - r * 0.2}", 2.4, 0.75)
    return out


def _plus(x, y, s=1.0, mat="url(#W)"):
    d = "M-8,-22 L8,-22 L8,-8 L22,-8 L22,8 L8,8 L8,22 L-8,22 L-8,8 L-22,8 L-22,-8 L-8,-8 Z"
    return f'<g transform="translate({x},{y}) scale({s})">' + ink(f'<path d="{d}"/>', mat, 3) + spec("M-5,-19 L5,-19 M-19,-5 L-9,-5", 1.6, 0.8) + '</g>'


def _chip(x=64, y=64, w=56):
    h = w / 2
    out = ""
    for i in range(5):
        o = -h + 8 + i * (w - 16) / 4
        out += ink(f'<rect x="{x + o - 3}" y="{y - h - 9}" width="6" height="10" rx="1"/><rect x="{x + o - 3}" y="{y + h - 1}" width="6" height="10" rx="1"/>'
                   f'<rect x="{x - h - 9}" y="{y + o - 3}" width="10" height="6" rx="1"/><rect x="{x + h - 1}" y="{y + o - 3}" width="10" height="6" rx="1"/>', "url(#C)", 1.6)
    out += two_tone(f"M{x - h},{y - h + 5} Q{x - h},{y - h} {x - h + 5},{y - h} L{x + h - 5},{y - h} Q{x + h},{y - h} {x + h},{y - h + 5} L{x + h},{y + h - 5} Q{x + h},{y + h} {x + h - 5},{y + h} L{x - h + 5},{y + h} Q{x - h},{y + h} {x - h},{y + h - 5} Z", "url(#Md)", 3.2, x + 8)
    out += spec(f"M{x - h + 4},{y - h + 4} L{x + h - 8},{y - h + 4}", 1.4, 0.6)
    return out


def _waves(x, y, n=3, gap=9, r0=10, a0=-50, a1=50, w=2.2):
    import math
    out = ""
    for i in range(n):
        r = r0 + i * gap
        p0 = (x + r * math.cos(math.radians(a0)), y + r * math.sin(math.radians(a0)))
        p1 = (x + r * math.cos(math.radians(a1)), y + r * math.sin(math.radians(a1)))
        out += zap(f"M{p0[0]:.1f},{p0[1]:.1f} A{r},{r} 0 0 1 {p1[0]:.1f},{p1[1]:.1f}", w, 5)
    return out


def _figure(x, y, s=1.0, mat="url(#M)"):
    """A small Voyager silhouette (head and shoulders)."""
    f = (ink('<circle cx="64" cy="40" r="13"/>', mat, 3)
         + ink('<path d="M38,96 Q38,62 64,60 Q90,62 90,96 Z"/>', mat, 3)
         + spec("M56,32 Q58,29 62,29", 1.6, 0.8) + spec("M44,90 Q44,70 58,66", 1.6, 0.6))
    return T(f, x - 64, y - 64, 0, s)


def _shield(x, y, s=1.0, mat="url(#P)"):
    return T(plate("heater", mat), x - 64, y - 64, 0, s)


# ================================================================== Weapons tree (amber)

RG["power_coil"] = (
    # Power Coil: a copper induction coil around a core, a bolt arcing off the top.
    coil(64, 70, 40, 58, 6)
    + ink('<rect x="44" y="96" width="40" height="10" rx="3"/>', "url(#Md)", 2.6)
    + zap("M64,34 L58,24 L68,22 L62,12", 2.2, 5.5)
    + lamp(64, 36, 4))

RG["fire_control"] = (
    # Fire Control: a gun sight, its reticle ring spinning up in speed ticks.
    lens(64, 64, 30, reticle=True)
    + ''.join(zap(d, 2, 4.5) for d in ("M18,40 A50,50 0 0 1 40,18", "M110,88 A50,50 0 0 1 88,110"))
    + glow('<path d="M36,14 L44,18 L36,22 Z M92,114 L84,110 L92,106 Z" fill="ACC"/>')
    + DOT(64, 64, 3.5, "ACC"))

RG["brawler"] = (
    # Brawler: an armored fist, close-range impact lines around the knuckles.
    T(gauntlet(), 0, 6, 0, 0.9)
    + zap("M20,30 L32,38 M16,52 L30,54 M108,30 L96,38 M112,52 L98,54", 2.2, 5))

RG["breaker_bit"] = (
    # Breaker Bit: a spiral drill bit punching through a cracked plate.
    ink('<path d="M14,84 L114,84 L114,100 L14,100 Z"/>', "url(#Pd)", 3)
    + lines("M54,84 L46,100 M74,84 L84,100 M64,84 L64,100", 2.2, 0.8)
    + ink('<rect x="48" y="14" width="32" height="18" rx="3"/>', "url(#Md)", 3)
    + two_tone("M46,32 L82,32 L64,92 Z", "url(#M)", 3.2)
    + lines("M50,42 L78,38 M53,54 L75,50 M57,66 L72,62 M60,78 L68,75", 2.2, 0.75)
    + spec("M50,36 L62,80", 1.6, 0.7)
    + zap("M50,84 L40,74 M78,84 L90,74 M64,92 L64,104", 2, 4.5))

RG["tracer"] = (
    # Tracer: a glowing tracer round streaking past, a spotting eye riding its trail.
    zap("M14,104 L66,52", 3.2, 8)
    + _bullet(80, 40, 45, 0.6)
    + G(ink('<path d="M-26,0 Q0,-20 26,0 Q0,20 -26,0 Z"/>', "url(#W)", 3)
        + ink('<circle r="10"/>', "url(#P)", 2.6) + glow('<circle r="4.5" fill="#FFFFFF"/>')
        + spec("M-20,-4 Q-6,-15 10,-13", 1.6, 0.8), "translate(40,88)"))

RG["finisher"] = (
    # Finisher: a skull with a red slash across it, a health bar nearly empty below.
    _skull(64, 56, 0.82)
    + ink('<rect x="22" y="98" width="84" height="12" rx="4"/>', "#0A0E18", 2.6)
    + glow('<rect x="25" y="101" width="22" height="6" rx="2" fill="ACC"/>')
    + zap("M26,90 L102,20", 3, 7))

RG["siege_rounds"] = (
    # Siege Rounds: a heavy shell slamming into a tower's crown, stone chips flying.
    ink('<path d="M26,112 L86,112 L80,62 L32,62 Z"/>', "url(#W)", 3.2)
    + ink('<path d="M24,48 L36,48 L36,40 L48,40 L48,48 L64,48 L64,40 L76,40 L76,48 L88,48 L88,64 L24,64 Z"/>', "url(#W)", 3)
    + lines("M36,78 L76,78 M34,94 L78,94 M52,64 L52,78 M62,78 L62,94 M46,94 L46,112", 1.8, 0.6)
    + ink('<rect x="50" y="98" width="12" height="14" rx="5"/>', "#0A0E18", 2)
    + _bullet(92, 34, 225, 0.95)
    + glow('<circle cx="74" cy="50" r="12" fill="ACC" opacity="0.45"/>')
    + zap("M72,46 L60,30 M80,54 L96,64 M66,52 L54,58", 2.2, 5)
    + F('<path d="M56,24 L62,18 L64,28 Z M100,66 L108,64 L104,72 Z M44,56 L50,52 L50,60 Z"/>', "ACC"))

RG["siphon_rounds"] = (
    # Siphon Rounds: a round with a glowing drop core, a draining droplet trail.
    _bullet(56, 62, 0, 1.0, "url(#P)")
    + glow('<path d="M64,62 Q71,72 71,76 Q71,82 64,82 Q57,82 57,76 Q57,72 64,62 Z" fill="url(#E)" transform="translate(-8,-6)"/>')
    + ink('<path d="M96,40 Q108,56 108,64 Q108,76 96,76 Q84,76 84,64 Q84,56 96,40 Z"/>', "url(#L)", 3)
    + spec("M90,58 Q90,52 94,48", 1.6, 0.8)
    + glow('<circle cx="92" cy="90" r="4" fill="ACC"/><circle cx="100" cy="102" r="2.6" fill="ACC"/>'))

RG["hot_barrel"] = (
    # Hot Barrel: a gun barrel glowing red-hot, heat shimmer rising off it.
    ink('<rect x="16" y="66" width="34" height="30" rx="4"/>', "url(#Md)", 3)
    + two_tone("M44,64 L106,64 L106,82 L44,82 Z", "url(#M)", 3.2, 73, True)
    + glow('<rect x="72" y="66" width="32" height="14" rx="2" fill="url(#L)"/>')
    + ''.join(ink(f'<rect x="{x}" y="60" width="5" height="26" rx="1.5"/>', "url(#Md)", 1.6) for x in (52, 60, 68))
    + spec("M46,67 L104,67", 1.4, 0.7)
    + glow(sym("flame", 88, 36, 1.3))
    + zap("M66,52 Q62,44 68,36 M106,50 Q110,42 104,34", 1.6, 4))

# ================================================================== Hull tree (blue)

RG["plating"] = (
    # Plating: a riveted heater plate, a second plate overlapping behind it.
    T(plate("heater", "url(#M)"), 14, -8, 12, 0.72)
    + T(plate("heater"), -8, 6, 0, 0.82)
    + rivets([(42, 40), (70, 40), (44, 72), (68, 72)], 2.4))

RG["insulation"] = (
    # Insulation: stacked padded layers, a kinetic spark and an energy bolt bouncing off.
    plate_rows(26, 102, (38, 58, 78), 14, "url(#P)")
    + plate_rows(30, 98, (52, 72), 5, "url(#W)")
    + sym("bolt", 104, 22, 0.8) + sym("star", 24, 22, 0.7)
    + zap("M30,30 L40,36 M98,30 L88,36", 1.8, 4))

RG["repair_drone"] = (
    # Repair Drone: a hovering drone holding a glowing repair cross.
    T(drone(), 0, -10, 0, 0.86)
    + _plus(64, 98, 0.52, "url(#W)")
    + glow('<circle cx="64" cy="98" r="5" fill="ACC" opacity="0.8"/>'))

RG["tenacity_brace"] = (
    # Tenacity Brace: a braced I-beam snapping the chain wrapped around it.
    two_tone("M20,54 L108,54 L108,74 L20,74 Z", "url(#M)", 3.2, 64, True)
    + ink('<path d="M34,36 L52,36 L52,92 L34,92 Z M76,36 L94,36 L94,92 L76,92 Z"/>', "url(#P)", 3.2)
    + ink('<rect x="30" y="30" width="26" height="8" rx="2"/><rect x="30" y="90" width="26" height="8" rx="2"/><rect x="72" y="30" width="26" height="8" rx="2"/><rect x="72" y="90" width="26" height="8" rx="2"/>', "url(#Md)", 2.4)
    + rivets([(43, 46), (43, 82), (85, 46), (85, 82)], 2)
    + spec("M37,40 L37,88 M79,40 L79,88", 1.4, 0.7)
    + ''.join(f'<g transform="translate({x},{y}) rotate({r})"><rect x="-8" y="-5" width="16" height="10" rx="5" fill="none" stroke="{INK}" stroke-width="7"/><rect x="-8" y="-5" width="16" height="10" rx="5" fill="none" stroke="url(#M)" stroke-width="3.5"/></g>'
              for x, y, r in ((22, 26, -35), (106, 102, -35), (110, 24, 50), (18, 104, 50)))
    + zap("M58,24 L64,16 L70,24 M58,104 L64,112 L70,104", 2.2, 5))

RG["med_bay"] = (
    # Med Bay: a ceramic med panel with a glowing cross and a heal ring around it.
    ink('<rect x="24" y="24" width="80" height="80" rx="12"/>', "url(#P)", 3.4)
    + ink('<rect x="32" y="32" width="64" height="64" rx="8"/>', "#0A0E18", 2.4)
    + _plus(64, 64, 0.95, "url(#W)")
    + spec("M28,30 Q30,26 36,26 L92,26", 1.6, 0.7)
    + RING(64, 64, 50, 2, "ACC", "6 5"))

RG["reinforced_frame"] = (
    # Reinforced Frame: a square truss frame with cross struts and corner gussets.
    ink('<path d="M20,20 L108,20 L108,108 L20,108 Z M32,32 L32,96 L96,96 L96,32 Z" fill-rule="evenodd"/>', "url(#M)", 3.2)
    + ink('<path d="M32,40 L40,32 L96,88 L88,96 Z M88,32 L96,40 L40,96 L32,88 Z"/>', "url(#P)", 2.8)
    + ink('<circle cx="64" cy="64" r="9"/>', "url(#Md)", 2.6) + lamp(64, 64, 3.4)
    + rivets([(26, 26), (102, 26), (26, 102), (102, 102)], 2.6)
    + spec("M24,24 L104,24", 1.6, 0.7))

RG["shock_dampers"] = (
    # Shock Dampers: a coil-spring damper squashing a hit, impact waves spread out.
    ink('<rect x="40" y="14" width="48" height="14" rx="3"/><rect x="40" y="96" width="48" height="14" rx="3"/>', "url(#M)", 3)
    + ink('<rect x="56" y="26" width="16" height="72" rx="3"/>', "url(#Md)", 2.6)
    + ''.join(ink(f'<path d="M42,{y} L86,{y + 6}"/>', "none", 6) + f'<path d="M42,{y} L86,{y + 6}" stroke="url(#P)" stroke-width="3.6" fill="none"/>' for y in (36, 48, 60, 72, 84))
    + spec("M44,17 L84,17", 1.4, 0.7)
    + _waves(64, 103, 2, 10, 30, 200, 250) + _waves(64, 103, 2, 10, 30, -70, -20))

RG["second_wind"] = (
    # Second Wind: a heart wrapped by a circular "again" arrow.
    ink('<path d="M64,98 Q24,72 26,48 Q28,30 46,30 Q58,30 64,42 Q70,30 82,30 Q100,30 102,48 Q104,72 64,98 Z"/>', "url(#P)", 3.4)
    + spec("M34,46 Q36,36 46,36", 2, 0.8)
    + zap("M100,92 A48,48 0 1 1 106,48", 2.6, 6)
    + F('<path d="M100,36 L114,48 L98,54 Z"/>', "ACC")
    + glow('<path d="M50,58 L58,58 L62,50 L68,68 L72,58 L80,58" fill="none" stroke="#FFFFFF" stroke-width="2.4"/>'))

RG["grounded"] = (
    # Grounded: an anchor biting into the ground, a knock-up arrow cut short.
    T(anchor(), 0, -6, 0, 0.82)
    + ink('<path d="M14,104 L114,104 L114,114 L14,114 Z"/>', "url(#Md)", 2.6)
    + zap("M104,62 L104,34", 2.4, 5.5) + F('<path d="M96,40 L104,26 L112,40 Z"/>', "ACC")
    + lines("M96,56 L112,48", 3, 0.9, "#FFFFFF"))

# ================================================================== Systems tree (violet)

RG["tempo_chip"] = (
    # Tempo Chip: a circuit chip with a small glowing clock face etched in it.
    _chip(64, 64, 60)
    + ink('<circle cx="64" cy="64" r="18"/>', "#0E1322", 2.4)
    + zap("M64,64 L64,52 M64,64 L73,68", 2, 4.5)
    + glow('<circle cx="64" cy="64" r="18" fill="none" stroke="ACC" stroke-width="2" stroke-dasharray="3 4"/>'))

RG["fuel_cell"] = (
    # Fuel Cell: a glass fuel cell filled with glowing mana.
    cell(64, 66, 46, 76, sy="drop"))

RG["thrusters"] = (
    # Thrusters: two thruster pods on a strut, both firing long exhaust plumes.
    ink('<rect x="24" y="22" width="80" height="12" rx="4"/>', "url(#Md)", 2.8)
    + ''.join(two_tone(f"M{x - 14},30 L{x + 14},30 L{x + 14},56 L{x + 20},72 L{x - 20},72 L{x - 14},56 Z", "url(#P)", 3.2, x + 4)
              + ink(f'<rect x="{x - 22}" y="70" width="44" height="7" rx="2"/>', "url(#M)", 2.4)
              + spec(f"M{x - 10},34 L{x - 10},56", 1.6, 0.7)
              + glow(f'<path d="M{x - 18},78 Q{x},128 {x + 18},78 Z" fill="ACC" opacity="0.55"/><path d="M{x - 10},78 Q{x},112 {x + 10},78 Z" fill="url(#E)"/>')
              for x in (42, 86))
    + lines("M14,84 L14,110 M114,84 L114,110", 2.4, 0.7, "#FFFFFF"))

RG["fast_recall"] = (
    # Fast Recall: a home beacon with a fast-forward arrow sweeping into it.
    two_tone("M64,20 L100,50 L92,50 L92,96 L36,96 L36,50 L28,50 Z", "url(#P)", 3.4)
    + ink('<rect x="54" y="66" width="20" height="30" rx="3"/>', "#0A0E18", 2.4)
    + glow('<rect x="57" y="70" width="14" height="24" rx="2" fill="url(#L)"/>')
    + spec("M34,48 L62,25", 1.8, 0.7)
    + ink('<rect x="22" y="96" width="84" height="10" rx="3"/>', "url(#Md)", 2.6)
    + sym("chev", 20, 72, 0.9) + sym("chev", 108, 72, 0.9).replace("scale(0.9)", "scale(-0.9,0.9)"))

RG["ward_runner"] = (
    # Ward Runner: a ward pylon with its eye lit and an extra-long timer ring.
    T(pylon(80), 0, 10, 0, 0.9)
    + sym("eye", 64, 40, 1.1)
    + RING(64, 64, 48, 2.4, "ACC")
    + glow('<path d="M64,16 A48,48 0 1 1 30,30" fill="none" stroke="#FFFFFF" stroke-width="3.2"/>'))

RG["spell_battery"] = (
    # Spell Battery: a battery with a glowing utility spell rune and a charge bar.
    ink('<rect x="54" y="14" width="20" height="10" rx="2"/>', "url(#M)", 2.6)
    + two_tone("M34,24 L94,24 Q98,24 98,28 L98,108 Q98,112 94,112 L34,112 Q30,112 30,108 L30,28 Q30,24 34,24 Z", "url(#P)", 3.4, 80)
    + ink('<rect x="40" y="34" width="48" height="68" rx="4"/>', "#0A0E18", 2.4)
    + glow(''.join(f'<rect x="44" y="{y}" width="40" height="10" rx="2" fill="ACC" opacity="{o}"/>' for y, o in ((88, 0.9), (75, 0.75), (62, 0.55))))
    + sym("star", 64, 48, 0.9)
    + spec("M34,28 L34,104", 1.6, 0.6))

RG["prospector"] = (
    # Prospector: a pickaxe over a pile of gold coins, a glint of a find.
    _coin(44, 94, 15) + _coin(76, 96, 14) + _coin(60, 78, 15) + _coin(92, 82, 11, False)
    + ink('<path d="M30,62 L82,22 L88,28 L36,68 Z"/>', "url(#C)", 3)
    + ink('<path d="M58,18 Q84,10 104,30 Q90,22 74,28 Q66,24 58,18 Z"/>', "url(#M)", 3)
    + spec("M64,18 Q82,14 96,24", 1.4, 0.8)
    + F('<path d="M100,46 L104,54 L112,56 L104,60 L100,68 L96,60 L88,56 L96,54 Z"/>', "ACC"))

RG["pathfinder"] = (
    # Pathfinder: a dotted trail winding between jungle leaves to a glowing waypoint pin.
    ''.join(ink(f'<path d="M0,0 Q14,-16 34,-6 Q16,8 0,0 Z" transform="translate({x},{y}) rotate({r})"/>', "url(#P)", 2.6)
            + f'<path d="M2,0 Q16,-6 30,-6" transform="translate({x},{y}) rotate({r})" fill="none" stroke="{INK}" stroke-width="1.6" opacity="0.7"/>'
            for x, y, r in ((14, 58, -20), (20, 76, 10), (112, 96, 200), (108, 78, 170), (62, 26, 160)))
    + glow('<path d="M24,110 Q46,86 64,92 Q90,98 84,70 Q78,48 92,40" fill="none" stroke="ACC" stroke-width="7" opacity="0.4" stroke-linecap="round"/>'
           '<path d="M24,110 Q46,86 64,92 Q90,98 84,70 Q78,48 92,40" fill="none" stroke="#FFFFFF" stroke-width="3.2" stroke-dasharray="2 9" stroke-linecap="round"/>')
    + two_tone("M92,40 Q78,28 78,18 Q78,6 92,6 Q106,6 106,18 Q106,28 92,40 Z", "url(#M)", 3, 92)
    + lamp(92, 18, 4.5))

RG["night_watch"] = (
    # Night Watch: a spyglass under a crescent moon, a ward spotted in its lens.
    ink('<path d="M22,98 L76,44 L92,60 L38,114 Z"/>', "url(#P)", 3.2)
    + ink('<path d="M30,104 L40,94 M44,90 L54,80" fill="none"/>', "none", 4)
    + lens(84, 50, 24)
    + sym("eye", 84, 50, 0.8)
    + sym("moon", 28, 30, 1.2))

RG["shortcut"] = (
    # Shortcut: the long way round a corner, a bright arrow cutting straight across it.
    ink('<path d="M18,104 L18,28 L104,28" fill="none"/>', "none", 14) + '<path d="M18,104 L18,28 L104,28" fill="none" stroke="url(#Md)" stroke-width="8"/>'
    + lines("M18,96 L18,36 L96,28", 2, 0.4, "#FFFFFF")
    + zap("M30,100 L94,40", 3.6, 9)
    + F('<path d="M82,30 L110,24 L104,52 Z"/>', "ACC")
    + sym("chev", 50, 82, 0.8).replace("scale(0.8)", "rotate(-43) scale(0.8)")
    + sym("chev", 70, 62, 0.8).replace("scale(0.8)", "rotate(-43) scale(0.8)"))

# ================================================================== Modules: Assassin

RG["afterburner"] = (
    # Afterburner: a blade at the end of a dash, a burning afterburn plume trailing it.
    glow('<path d="M8,116 Q30,96 50,80 L62,92 Q40,104 8,116 Z" fill="ACC" opacity="0.5"/>'
         '<path d="M18,112 Q36,98 52,86 L58,92 Q40,102 18,112 Z" fill="url(#E)"/>')
    + zap("M10,96 L36,78 M30,118 L50,100", 2, 5)
    + T(blade("dagger"), 14, -10, 40, 0.74))

RG["clean_exit"] = (
    # Clean Exit: a marked skull, a heal cross lifting away from it.
    _skull(52, 70, 0.72)
    + RING(52, 70, 38, 2.2, "ACC", "5 4")
    + _plus(96, 34, 0.55, "url(#P)")
    + zap("M76,54 Q84,44 90,46", 2, 4.5))

RG["lone_signal"] = (
    # Lone Signal: a lone figure in a crosshair, two others far away and dim.
    _figure(30, 34, 0.32, "url(#Md)") + _figure(100, 100, 0.3, "url(#Md)")
    + _figure(64, 66, 0.62, "url(#P)")
    + RING(64, 66, 30, 2.4, "ACC")
    + zap("M64,26 L64,38 M64,94 L64,106 M24,66 L36,66 M92,66 L104,66", 2.2, 5))

# ================================================================== Modules: Fighter

RG["scavenger"] = (
    # Scavenger: a claw clutching a glowing scrap core over a coin.
    _coin(64, 98, 14)
    + ink('<circle cx="64" cy="58" r="18"/>', "#0E1322", 3) + lamp(64, 58, 9)
    + ink('<path d="M28,24 L46,40 L42,66 L34,62 L36,44 L22,30 Z M100,24 L82,40 L86,66 L94,62 L92,44 L106,30 Z M56,20 L72,20 L70,38 L58,38 Z"/>', "url(#M)", 3)
    + spec("M30,28 L42,40", 1.4, 0.7))

RG["grinder"] = (
    # Grinder: a spinning sawblade throwing sparks, its teeth glowing hotter.
    ink('<path d="' + " ".join(
        f"M{64 + 40 * __import__('math').cos(__import__('math').radians(a)):.1f},{64 + 40 * __import__('math').sin(__import__('math').radians(a)):.1f} "
        f"L{64 + 30 * __import__('math').cos(__import__('math').radians(a + 18)):.1f},{64 + 30 * __import__('math').sin(__import__('math').radians(a + 18)):.1f}"
        for a in range(0, 360, 30)) + '"/>', "none", 0)
    + ink('<circle cx="64" cy="64" r="36"/>', "url(#M)", 3.4)
    + ''.join(ink(f'<path d="M64,22 L72,32 L56,32 Z" transform="rotate({a} 64 64)"/>', "url(#P)", 2.2) for a in range(0, 360, 30))
    + ink('<circle cx="64" cy="64" r="14"/>', "url(#Md)", 2.6) + lamp(64, 64, 4)
    + spec("M34,52 A32,32 0 0 1 52,32", 2, 0.75)
    + zap("M98,92 L112,104 M92,100 L100,116 M104,84 L118,88", 2, 4.5))

RG["field_welder"] = (
    # Field Welder: a welding torch with a hot arc closing a cross-shaped seam.
    _plus(52, 80, 0.85, "url(#P)")
    + lines("M34,80 L70,80 M52,62 L52,98", 2, 0.8)
    + ink('<path d="M70,56 L104,22 L114,32 L80,66 Z"/>', "url(#M)", 3)
    + ink('<rect x="62" y="56" width="16" height="10" rx="2" transform="rotate(-45 70 61)"/>', "url(#C)", 2.4)
    + spec("M76,52 L104,24", 1.4, 0.7)
    + zap("M66,66 L58,74", 2.4, 6) + F('<path d="M56,70 L62,76 L54,78 Z"/>', "WHT")
    + glow('<circle cx="58" cy="74" r="7" fill="ACC" opacity="0.5"/>'))

# ================================================================== Modules: Mage

RG["overload"] = (
    # Overload: three bolts converging on one target, which bursts.
    ink('<circle cx="64" cy="80" r="16"/>', "url(#Md)", 3) + lamp(64, 80, 7)
    + ''.join(G(F('<path d="M3,-12 L-6,2 L1,2 L-3,12 L7,-3 L0,-3 Z" transform="scale(1.4)"/>', "ACC"), t) for t in ("translate(26,32) rotate(-30)", "translate(64,22)", "translate(102,32) rotate(30)"))
    + zap("M34,46 L52,68 M64,40 L64,62 M94,46 L76,68", 2, 4.5)
    + RING(64, 80, 28, 2, "ACC", "4 4"))

RG["long_fuse"] = (
    # Long Fuse: a long, burning fuse curling far out to a round charge.
    ink('<circle cx="40" cy="80" r="24"/>', "url(#P)", 3.4)
    + ink('<rect x="34" y="50" width="14" height="10" rx="2"/>', "url(#M)", 2.4)
    + spec("M24,72 Q28,60 40,58", 2, 0.75)
    + f'<path d="M42,50 Q50,24 78,28 Q104,32 96,58" fill="none" stroke="{INK}" stroke-width="6"/><path d="M42,50 Q50,24 78,28 Q104,32 96,58" fill="none" stroke="url(#C)" stroke-width="3"/>'
    + F('<path d="M96,58 L90,70 L96,66 L102,72 L100,62 Z"/>', "ACC") + DOT(96, 60, 3.5)
    + lines("M74,80 L114,80 M86,92 L114,92 M98,104 L114,104", 2.2, 0.6, "#FFFFFF"))

RG["mana_furnace"] = (
    # Mana Furnace: a furnace mouth roaring with mana fire, a drop feeding the grate.
    two_tone("M24,40 Q24,26 38,26 L90,26 Q104,26 104,40 L104,104 L24,104 Z", "url(#M)", 3.4)
    + ink('<path d="M38,104 L38,64 Q38,46 64,46 Q90,46 90,64 L90,104 Z"/>', "#0A0E18", 2.6)
    + glow('<path d="M44,104 Q40,78 54,70 Q54,84 62,86 Q60,64 74,56 Q72,74 84,78 Q90,90 84,104 Z" fill="url(#L)"/>')
    + lines("M40,92 L88,92 M40,98 L88,98", 2, 0.8)
    + sym("drop", 64, 16, 0.8)
    + spec("M28,40 Q28,30 38,30 L88,30", 1.6, 0.7))

# ================================================================== Modules: Marksman

RG["kite_jets"] = (
    # Kite Jets: a boot with a heel jet kicking backward, a fired shot going forward.
    glow('<path d="M36,80 Q6,78 2,92 Q10,100 36,94 Z" fill="ACC" opacity="0.6"/><path d="M36,82 Q16,84 12,90 Q20,94 36,92 Z" fill="url(#E)"/>')
    + T(boot(), 10, 4, 0, 0.8)
    + zap("M64,22 L110,22", 2.8, 6.5) + F('<path d="M108,14 L122,22 L108,30 Z"/>', "ACC"))

RG["belt_feed"] = (
    # Belt Feed: rounds clipped into an ammo belt, the lamps under them lighting one by one.
    f'<path d="M10,90 Q40,76 64,74 Q90,72 118,72" fill="none" stroke="{INK}" stroke-width="16"/><path d="M10,90 Q40,76 64,74 Q90,72 118,72" fill="none" stroke="url(#Pd)" stroke-width="10"/>'
    + ''.join(_bullet(x, y, r, 0.46) for x, y, r in ((24, 64, -14), (44, 56, -8), (64, 52, -3), (84, 51, 0), (104, 51, 0)))
    + ''.join(ink(f'<rect x="{x - 7}" y="{y}" width="14" height="10" rx="2"/>', "url(#M)", 2) for x, y in ((24, 78), (44, 72), (64, 69), (84, 68), (104, 68)))
    + glow(''.join(f'<circle cx="{x}" cy="104" r="{r}" fill="ACC"/>' for x, r in ((48, 2.5), (64, 3.2), (80, 4))))
    + glow('<circle cx="96" cy="104" r="5" fill="#FFFFFF"/>'))

RG["sweet_spot"] = (
    # Sweet Spot: an attack range ring with its outer edge lit, a target sitting right on it.
    RING(64, 64, 48, 6, "ACC")
    + f'<circle cx="64" cy="64" r="36" fill="none" stroke="{INK}" stroke-width="3" stroke-dasharray="4 6" opacity="0.8"/>'
    + _figure(64, 64, 0.36, "url(#M)")
    + _figure(100, 32, 0.34, "url(#P)")
    + lines("M64,64 L94,36", 2, 0.8, "#FFFFFF")
    + RING(100, 30, 12, 2, "ACC"))

# ================================================================== Modules: Tank

RG["bulkhead_seal"] = (
    # Bulkhead Seal: a sealed hatch with its locking wheel spun shut.
    two_tone("M64,14 A50,50 0 1 1 63.9,14 Z", "url(#M)", 3.4)
    + ink('<circle cx="64" cy="64" r="38"/>', "url(#P)", 3)
    + ink('<circle cx="64" cy="64" r="22" fill="none"/>', "none", 0)
    + f'<circle cx="64" cy="64" r="22" fill="none" stroke="{INK}" stroke-width="9"/><circle cx="64" cy="64" r="22" fill="none" stroke="url(#M)" stroke-width="5"/>'
    + ink('<path d="M62,40 L66,40 L66,88 L62,88 Z M40,62 L88,62 L88,66 L40,66 Z"/>', "url(#M)", 2.2)
    + ink('<circle cx="64" cy="64" r="7"/>', "url(#Md)", 2.4)
    + rivets([(64, 20), (108, 64), (64, 108), (20, 64)], 2.6)
    + spec("M30,50 A36,36 0 0 1 50,30", 2, 0.7)
    + zap("M96,24 L104,32", 2, 4.5))

RG["salvage_armor"] = (
    # Salvage Armor: scrap plates bolted on top of each other, one more dropping in.
    ink('<path d="M24,104 L104,104 L100,66 L28,70 Z"/>', "url(#M)", 3.2)
    + ink('<path d="M30,74 L90,58 L96,86 L34,96 Z"/>', "url(#P)", 3.2)
    + ink('<path d="M40,58 L82,44 L88,62 L44,72 Z"/>', "url(#C)", 3)
    + rivets([(40, 86), (84, 72), (52, 62), (76, 54), (36, 98), (96, 96)], 2.2)
    + T(ink('<path d="M46,30 L82,22 L86,38 L50,46 Z"/>', "url(#P)", 3), 0, -6, 0, 1)
    + zap("M58,14 L58,4 M72,12 L72,2", 1.8, 4)
    + spec("M32,76 L88,61", 1.4, 0.6))

RG["decoy_beacon"] = (
    # Decoy Beacon: a beacon pulsing, a glowing hologram of the holder beside it drawing fire.
    T(buoy(), -22, 6, 0, 0.7)
    + _waves(42, 36, 2, 10, 14, -60, 30)
    + glow('<circle cx="90" cy="50" r="12" fill="ACC" opacity="0.25"/><path d="M68,104 Q68,72 90,70 Q112,72 112,104 Z" fill="ACC" opacity="0.25"/>'
           '<circle cx="90" cy="50" r="12" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-dasharray="5 4"/><path d="M68,104 Q68,72 90,70 Q112,72 112,104 Z" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-dasharray="5 4"/>')
    + lines("M70,62 L110,62 M70,84 L110,84", 1.4, 0.5, "#FFFFFF")
    + F('<path d="M106,18 L110,26 L118,28 L110,32 L106,40 L102,32 L94,28 L102,26 Z"/>', "WHT"))

# ================================================================== Modules: Engage

RG["ablative_entry"] = (
    # Ablative Entry: a shield charging in on a dash streak, its front edge flaking off.
    zap("M12,46 L44,46 M8,64 L38,64 M12,82 L44,82", 2.4, 6)
    + _shield(74, 64, 0.8)
    + F('<path d="M104,34 L112,30 L110,40 Z M108,60 L118,58 L112,66 Z M102,86 L112,90 L104,94 Z"/>', "ACC")
    + lamp(74, 58, 4))

RG["closing_speed"] = (
    # Closing Speed: stacked chevrons charging toward an enemy target.
    sym("chev", 32, 64, 1.6) + sym("chev", 56, 64, 1.6)
    + RING(98, 64, 16, 2.6, "ACC")
    + _figure(98, 64, 0.32, "url(#P)")
    + lines("M12,40 L28,40 M8,88 L24,88", 2.4, 0.7, "#FFFFFF"))

RG["go_signal"] = (
    # Go Signal: a raised flare pistol firing a starburst over the fight.
    T(gun("pistol"), -10, 26, -35, 0.95)
    + glow('<circle cx="86" cy="28" r="22" fill="ACC" opacity="0.35"/>')
    + F('<path d="M86,8 L90,22 L104,20 L94,28 L104,38 L90,34 L86,48 L82,34 L68,38 L78,28 L68,20 L82,22 Z"/>', "ACC")
    + DOT(86, 28, 4.5)
    + zap("M66,52 Q72,44 78,38", 2.2, 5))

# ================================================================== Modules: Warden

RG["escort_link"] = (
    # Escort Link: two figures joined by a glowing tether.
    _figure(36, 70, 0.52, "url(#P)") + _figure(92, 70, 0.52, "url(#M)")
    + zap("M44,52 Q64,30 84,52", 2.6, 6)
    + lamp(64, 40, 4.5)
    + RING(36, 70, 28, 1.8, "ACC", "4 4") + RING(92, 70, 28, 1.8, "ACC", "4 4"))

RG["bodyguard"] = (
    # Bodyguard: a big shield stepping in front of an ally, a hit glancing off it.
    _figure(90, 70, 0.5, "url(#M)")
    + _shield(52, 64, 0.78)
    + zap("M12,30 L30,48 M8,52 L26,58", 2.4, 6)
    + F('<path d="M30,44 L38,48 L32,54 Z"/>', "WHT")
    + lamp(52, 58, 4))

RG["perimeter"] = (
    # Perimeter: a watch eye ringed by a dashed perimeter, an intruder lit at its edge.
    RING(64, 64, 46, 2.6, "ACC", "8 6")
    + ink('<path d="M30,64 Q64,30 98,64 Q64,98 30,64 Z"/>', "url(#W)", 3.4)
    + ink('<circle cx="64" cy="64" r="15"/>', "url(#P)", 2.8) + glow('<circle cx="64" cy="64" r="6" fill="#FFFFFF"/>')
    + spec("M38,60 Q54,44 74,46", 1.8, 0.8)
    + F('<path d="M104,22 L110,30 L104,38 L98,30 Z"/>', "ACC"))

# ================================================================== Modules: Enchanter

RG["signal_boost"] = (
    # Signal Boost: a transmitter dish broadcasting boost waves.
    T(dish(), -6, 8, 0, 0.86)
    + _waves(86, 38, 3, 10, 12, -80, 10))

RG["supply_line"] = (
    # Supply Line: gold passed down a glowing line between two hands of coins.
    _coin(28, 84, 16) + _coin(100, 44, 16)
    + zap("M40,74 Q64,64 88,52", 2.6, 6)
    + _coin(64, 64, 9, False)
    + F('<path d="M80,46 L92,50 L84,60 Z"/>', "ACC"))

RG["power_share"] = (
    # Power Share: a mana cell splitting its glow into three branches to allies.
    cell(64, 74, 34, 56, sy="drop")
    + zap("M64,38 L64,22 M64,38 L30,22 M64,38 L98,22", 2.2, 5)
    + lamp(64, 20, 4) + lamp(28, 20, 4) + lamp(100, 20, 4))

# ================================================================== Strains (red, hazard octagon)

RG["thin_hull"] = (
    # Thin Hull: a hull plate cracked through, a shard breaking off.
    T(plate("heater", "url(#M)"), 0, 0, 0, 0.82)
    + lines("M64,24 L58,44 L70,56 L56,76 L66,96", 3.2, 0.95)
    + zap("M64,24 L58,44 L70,56 L56,76 L66,96", 1.4, 4)
    + ink('<path d="M90,70 L104,74 L98,86 Z"/>', "url(#M)", 2.4))

RG["leaky_tank"] = (
    # Leaky Tank: a mana tank with a punctured side dribbling glowing drops.
    cell(56, 60, 46, 70, window=True)
    + ink('<circle cx="80" cy="64" r="4"/>', "#0A0E18", 1.6)
    + glow('<path d="M82,66 Q92,70 94,80" fill="none" stroke="ACC" stroke-width="3"/>'
           '<path d="M94,88 Q99,95 99,98 Q99,103 94,103 Q89,103 89,98 Q89,95 94,88 Z" fill="ACC"/>'
           '<path d="M100,108 Q103,112 103,114 Q103,117 100,117 Q97,117 97,114 Q97,112 100,108 Z" fill="ACC"/>'))

RG["loud_engine"] = (
    # Loud Engine: a rattling engine block blasting sound waves out both sides.
    two_tone("M38,42 L90,42 L96,52 L96,90 L32,90 L32,52 Z", "url(#M)", 3.4)
    + ink('<rect x="44" y="30" width="14" height="14" rx="2"/><rect x="70" y="30" width="14" height="14" rx="2"/>', "url(#Md)", 2.4)
    + ''.join(ink(f'<rect x="{x}" y="54" width="6" height="28" rx="2"/>', "url(#Md)", 1.8) for x in (42, 54, 66, 78))
    + _waves(96, 66, 2, 9, 10, -55, 55) + _waves(32, 66, 2, 9, 10, 125, 235)
    + spec("M36,54 L36,86", 1.4, 0.6))

RG["slow_spool"] = (
    # Slow Spool: a cable reel jammed by a knot, a stopwatch hand dragging behind it.
    ink('<rect x="26" y="44" width="14" height="64" rx="4"/><rect x="74" y="44" width="14" height="64" rx="4"/>', "url(#M)", 3)
    + ink('<rect x="38" y="54" width="38" height="44" rx="3"/>', "url(#C)", 2.8)
    + lines("M38,62 L76,62 M38,70 L76,70 M38,78 L76,78 M38,86 L76,86 M38,94 L76,94", 1.8, 0.7)
    + spec("M29,48 L29,104", 1.6, 0.7)
    + f'<path d="M76,74 Q92,66 96,80 Q100,96 86,92 Q78,86 92,80 Q104,76 110,96" fill="none" stroke="{INK}" stroke-width="7"/><path d="M76,74 Q92,66 96,80 Q100,96 86,92 Q78,86 92,80 Q104,76 110,96" fill="none" stroke="url(#C)" stroke-width="3.4"/>'
    + T(clock(), 26, -34, 0, 0.42)
    + zap("M30,28 A26,26 0 0 1 60,16", 2, 4.5) + F('<path d="M28,20 L26,34 L38,28 Z"/>', "ACC"))
