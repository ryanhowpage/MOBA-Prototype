"""Reactor page glyphs, redrawn. Bold single objects for the hologram ports.

reactor.py loads this after lit_hull.py and paints it with holo_defs(). Every body sits on
opaque deep glass, so parts in front hide the parts behind them. INK turns into a bright
light line there and GLASS into deep tinted glass. fit_reactor.py centers and scales.
"""
import math

INK = "#05070D"    # reactor.py turns this ink into the bright outline
GLASS = "#0A0E18"  # and this one into deep tinted glass
HOT = "url(#L)"    # brightest: the part that matters
MID = "url(#P)"
LOW = "url(#Pd)"
CORE = "url(#E)"
PALE = "url(#M)"


# ------------------------------------------------------------------ materials

def body(d, mat=MID, w=4, gap=5):
    """A solid part on opaque glass, with a dark gap that cuts it out of what is behind it."""
    return (f'<path d="{d}" fill="{GLASS}" stroke="{GLASS}" stroke-width="{w + gap}"/>'
            f'<path d="{d}" fill="{mat}" stroke="{INK}" stroke-width="{w}"/>')


def disc(x, y, r, mat=MID, w=4, gap=5):
    return body(f"M{x - r},{y}A{r},{r} 0 1 1 {x + r},{y}A{r},{r} 0 1 1 {x - r},{y}Z", mat, w, gap)


def cut(d):
    """A hole or a dark mark in a bright part."""
    return f'<path d="{d}" fill="{GLASS}"/>'


def groove(d, w=5):
    return edge(d, GLASS, w)


def shine(d, o=0.4):
    return f'<path d="{d}" fill="#FFFFFF" opacity="{o}"/>'


def beam(d, w=5):
    """An energy line: dark gap, color, white middle."""
    return edge(d, GLASS, w + 5) + f'<g filter="url(#gl)">{edge(d, "ACC", w)}{edge(d, "#FFFFFF", w * 0.5)}</g>'


def white(d, w=8):
    return edge(d, GLASS, w + 6) + edge(d, "#FFFFFF", w)


def tube(d, w=10):
    """A bent pipe, cable or link."""
    return (edge(d, GLASS, w + 9) + edge(d, INK, w + 4) + edge(d, GLASS, w - 1)
            + f'<g opacity="0.62">{edge(d, "ACC", w - 1)}</g>')


def at(el, x, y, r=0, s=1.0):
    return f'<g transform="translate({x} {y}) rotate({r}) scale({s})">{el}</g>'


# ------------------------------------------------------------------ shared shapes (around 0,0)

BOLT = "M12,-44L-26,8H-5L-12,44L26,-12H5Z"
DROP = "M0,-32Q23,-2 22,12A22,22 0 0 1 -22,12Q-23,-2 0,-32Z"
FLAME = "M0,34C-30,34 -32,6 -14,-12C-13,-2 -7,0 -4,-6C2,-18 -4,-28 5,-42C8,-22 29,-6 27,13C26,28 14,34 0,34Z"
PLUS = "M-9,-25H9V-9H25V9H9V25H-9V9H-25V-9H-9Z"
HEART = "M0,34C-44,6 -40,-30 -18,-30C-8,-30 -2,-24 0,-16C2,-24 8,-30 18,-30C40,-30 44,6 0,34Z"
SHIELD = "M0,-46L38,-32V0Q36,32 0,48Q-36,32 -38,0V-32Z"
ARROW = "M0,-50L31,-14H13V42H-13V-14H-31Z"
PLATE = "M-30,-38H30L38,-30V30L30,38H-30L-38,30V-30Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in points) + "Z"


def star(n, r1, r0, turn=-90):
    return poly([((r1 if i % 2 == 0 else r0) * math.cos(math.radians(turn + i * 180 / n)),
                  (r1 if i % 2 == 0 else r0) * math.sin(math.radians(turn + i * 180 / n))) for i in range(2 * n)])


def arc(x, y, r, a0, a1):
    p = [(x + r * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))) for a in (a0, a1)]
    return f"M{p[0][0]:.1f},{p[0][1]:.1f}A{r},{r} 0 {int(abs(a1 - a0) > 180)} {int(a1 > a0)} {p[1][0]:.1f},{p[1][1]:.1f}"


def bust(mat=MID):
    return (body("M-30,32Q-30,3 0,3Q30,3 30,32Z", mat) + disc(0, -16, 16, mat)
            + shine("M-10,-18Q-9,-27 1,-28Q-4,-22 -4,-14Z", 0.55))


def round_(tip=HOT, case=MID):
    """A cartridge, nose up."""
    return (body("M-15,-2H15V32H-15Z", case) + body("M-15,-4Q-15,-30 0,-46Q15,-30 15,-4Z", tip)
            + body("M-19,32H19V42H-19Z", case) + shine("M-9,-8Q-8,-24 0,-35Q-3,-20 -3,-8ZM-9,4H-4V28H-9Z", 0.5))


def coin(x, y, r):
    return disc(x, y, r, HOT) + cut(f"M{x},{y - r * 0.6:.1f}L{x + r * 0.5:.1f},{y}L{x},{y + r * 0.6:.1f}L{x - r * 0.5:.1f},{y}Z")


def rivet(*pts):
    return "".join(f'<circle cx="{x}" cy="{y}" r="4.5" fill="#FFFFFF" stroke="{GLASS}" stroke-width="2.5"/>' for x, y in pts)


def chevrons(xs, y, h, w=9):
    return white("".join(f"M{x},{y - h}L{x + h},{y}L{x},{y + h}" for x in xs), w)


V3 = {}

# ================================================================== Weapons tree

# A bolt of raw power in front of its coil.
V3["power_coil"] = (
    body("M46,10H82V118H46Z", LOW)
    + "".join(tube(f"M24,{y + 7}L104,{y - 7}", 11) for y in (32, 56, 80, 104))
    + at(body(BOLT, HOT, 3.5, 9) + shine("M8,-34L-18,3L-10,3Z", 0.7), 64, 66, 0, 1.25)
)

# A gunsight set to rapid fire.
V3["fire_control"] = (
    tube(arc(64, 64, 38, 0, 180) + arc(64, 64, 38, 180, 360), 10)
    + body("M58,8H70V38H58ZM58,90H70V120H58ZM8,58H38V70H8ZM90,58H120V70H90Z", HOT, 3.5)
    + chevrons((48, 65), 64, 15, 9)
)

# A fist landing at point-blank range.
V3["brawler"] = (
    body("M10,50H42V88H10Z", LOW)
    + body("M36,42Q36,32 48,32H76V96H48Q36,96 36,86Z")
    + "".join(body(f"M62,{y}H88Q96,{y} 96,{y + 8}Q96,{y + 16} 88,{y + 16}H62Q56,{y + 8} 62,{y}Z", HOT, 3.5, 3) for y in (31, 48, 65, 82))
    + body("M42,54Q44,46 54,50L76,60Q82,66 77,72Q72,77 64,73L44,68Z", MID, 4, 4)
    + white("M106,40L117,32M109,64H122M106,88L117,96", 7)
)

# A drill cone splitting an armor plate.
V3["breaker_bit"] = (
    body("M6,84L44,78L58,108L10,104Z", LOW) + body("M122,84L84,78L70,108L118,104Z", LOW)
    + body("M48,8H80V26H48Z")
    + body("M34,26H94L66,108H62Z", HOT)
    + groove("M36,44L88,32M42,62L85,48M49,81L77,68", 7)
    + white("M34,66L24,54M94,66L104,54", 6)
)

# A tracer dart in flight. Its nose pings the target for the team.
V3["tracer"] = (
    beam("M14,114L40,88M12,92L28,76M36,116L52,100", 6)
    + at(round_(), 60, 68, 45, 0.95)
    + white(arc(84, 44, 24, -92, 2) + arc(84, 44, 38, -88, -2), 7)
)

# A skull over a health bar that is down to its last third.
V3["finisher"] = (
    body("M64,8Q104,8 106,46Q106,64 92,70V86H36V70Q22,64 22,46Q24,8 64,8Z", HOT)
    + cut("M34,44Q38,36 54,42Q60,46 56,56Q48,64 38,58Q33,54 34,44ZM94,44Q90,36 74,42Q68,46 72,56Q80,64 90,58Q95,54 94,44ZM64,56L71,68H57Z")
    + groove("M52,74V86M64,74V86M76,74V86", 4)
    + body("M18,98H110V116H18Z", GLASS) + cut("M22,102H106V112H22Z") + paint("M23,103H50V111H23Z", "#FFFFFF")
)

# A siege shell slamming into a tower.
V3["siege_rounds"] = (
    body("M62,116L68,62H106L112,116Z")
    + body("M58,64V40H71V49H81V40H93V49H103V40H116V64Z")
    + groove("M80,66L88,80L78,92L86,104", 6)
    + at(body(star(8, 27, 13), HOT, 3), 64, 52)
    + at(round_(HOT, PALE), 36, 32, 130, 0.95)
)

# A drop of drained life with the round that took it inside.
V3["siphon_rounds"] = (
    at(body(DROP, MID, 2.6, 3), 64, 72, 0, 1.72)
    + shine("M34,84Q34,100 48,110Q42,98 42,84Z", 0.7)
    + at(round_(HOT, HOT), 64, 82, 0, 0.72)
)

# A gun barrel glowing from fast fire.
V3["hot_barrel"] = at(
    at(body(star(8, 32, 14, 0), HOT, 3.5), 44, 0, 0, 1.0)
    + body("M-62,-14H18V14H-62Z") + body("M-62,-20H-44V20H-62Z", PALE) + body("M12,-20H30V20H12Z", PALE)
    + "".join(disc(x, 0, 6.5, CORE, 0, 3) for x in (-31, -14, 3))
    + white("M-34,-40Q-26,-33 -34,-26M-14,-40Q-6,-33 -14,-26M6,-40Q14,-33 6,-26", 6), 58, 72, -38)

# ================================================================== Hull tree

# A riveted hull plate with a heart: more health.
V3["plating"] = (
    at(body(PLATE, LOW), 76, 54, 8, 1.0)
    + at(body(PLATE) + shine("M-32,-16L-16,-32H4L-32,4Z", 0.3) + rivet((-27, -27), (27, -27), (-27, 27), (27, 27))
         + at(body(HEART, HOT, 4), 0, 1, 0, 0.62), 54, 70, 0, 1.08)
)

# A cable cut back to show two jackets over the live core.
V3["insulation"] = at(
    white("M22,-4H52M22,5H50", 7)
    + body("M4,-17H24Q31,0 24,17H4Z", HOT)
    + body("M-54,-30H0Q12,0 0,30H-54Q-64,0 -54,-30Z")
    + shine("M-52,-22H-2V-13H-55Z", 0.45) + groove("M-36,-28Q-44,0 -36,28M-20,-28Q-28,0 -20,28", 4), 64, 64, -38)

# A small drone carrying a repair cross.
V3["repair_drone"] = (
    tube("M46,50L30,34M82,50L98,34", 7)
    + body("M10,18H50V29H10ZM78,18H118V29H78Z", HOT, 3.5)
    + body("M32,48Q34,30 64,30Q94,30 96,48L88,72Q64,84 40,72Z")
    + disc(64, 50, 12, CORE, 3)
    + at(body(PLUS, HOT), 64, 96, 0, 1.0)
)

# A chain snapping: crowd control lets go sooner.
V3["tenacity_brace"] = at(
    at(tube("M20,-18H-6A18,18 0 0 0 -6,18H20", 13), -34, 4, 12)
    + at(tube("M-20,-18H6A18,18 0 0 1 6,18H-20", 13), 34, -4, 12)
    + body(star(7, 25, 11), HOT, 3.5, 8), 64, 64, -36)

# A medical cross on a shield: both get stronger on you.
V3["med_bay"] = (
    at(body(SHIELD, MID, 3.4) + shine("M-31,-27L0,-39V-31L-24,-22V0H-31Z", 0.45), 64, 63, 0, 1.2)
    + at(body(PLUS, HOT), 64, 60, 0, 1.12)
)

# A steel I-beam.
V3["reinforced_frame"] = (
    body("M18,38L46,18H110L82,38Z", HOT)
    + body("M82,38L110,18V36L82,56Z", LOW)
    + body("M62,56H82L84,55V74L62,90Z", LOW)
    + body("M62,90L84,74H110L82,90Z", HOT) + body("M82,90L110,74V92L82,110Z", LOW)
    + body("M18,38H82V56H62V90H82V110H18V90H38V56H18Z", MID)
    + rivet((27, 47), (73, 47), (27, 100), (73, 100)) + shine("M43,58H49V88H43Z", 0.4)
)

# A coil-over shock absorber.
V3["shock_dampers"] = at(
    body("M-7,-34H7V34H-7Z", HOT) + body("M-15,4H15V34H-15Z")
    + tube("M-22,-14L22,-24M-22,3L22,-7M-22,20L22,10", 9)
    + body("M-28,-42H28V-32H-28Z", PALE) + body("M-28,32H28V42H-28Z", PALE)
    + disc(0, -52, 10) + disc(0, 52, 10) + cut("M-4,-52A4,4 0 1 1 4,-52A4,4 0 1 1 -4,-52ZM-4,52A4,4 0 1 1 4,52A4,4 0 1 1 -4,52Z"),
    64, 64, 34)

# A heart inside a restart arrow: back sooner.
V3["second_wind"] = (
    tube(arc(64, 64, 45, -20, 262), 10)
    + body("M56,0L84,19L56,38Z", HOT)
    + at(body(HEART, HOT, 4) + shine("M-28,-6Q-28,-22 -16,-22Q-20,-14 -20,-2Z", 0.7), 64, 66, 0, 0.8)
)

# An anchor biting into broken ground.
V3["grounded"] = (
    body("M4,92L38,84L46,112L12,118Z", LOW) + body("M124,92L90,84L82,112L116,118Z", LOW)
    + tube("M64,30A11,11 0 1 1 64.1,30", 7)
    + body("M56,30H72V44H92V56H72V88Q88,84 92,72L84,72L104,50L114,80L106,76Q98,106 64,112Q30,106 22,76L14,80L24,50L44,72L36,72Q40,84 56,88V56H36V44H56Z", HOT)
)

# ================================================================== Systems tree

# A processor running at fast forward.
V3["tempo_chip"] = (
    white("".join(f"M{p},16V112M16,{p}H112" for p in (42, 64, 86)), 8)
    + body("M34,28H94L100,34V94L94,100H34L28,94V34Z")
    + shine("M34,34H88L82,40H40V82L34,88Z", 0.3)
    + chevrons((38, 62), 64, 20, 10)
)

# A fuel can full of mana.
V3["fuel_cell"] = (
    body("M18,34L36,16L46,26L28,44Z", HOT)
    + body("M26,46L48,24H94Q102,24 102,32V106Q102,114 94,114H34Q26,114 26,106Z")
    + body("M58,35H88V46H58Z", GLASS, 4, 0)
    + shine("M34,52L44,42V104H34Z", 0.35)
    + at(body(DROP, HOT), 66, 80, 0, 0.92)
)

# Two engine bells at full burn.
V3["thrusters"] = "".join(at(
    body("M-19,10Q-20,40 0,66Q20,40 19,10Z", HOT) + cut("M-7,14Q-7,30 0,42Q7,30 7,14Z")
    + body("M-14,-48H14V-20H-14Z") + body("M-12,-20H12L23,10H-23Z", PALE) + shine("M-9,-43H-3V-24H-9Z", 0.5),
    x, 58) for x in (36, 92))

# Rushing in through the door of home.
V3["fast_recall"] = (
    body("M34,54H106V112H34Z") + body("M70,10L118,54H22Z", HOT)
    + body("M78,72H98V112H78Z", CORE)
    + chevrons((16, 40), 84, 18, 10)
)

# A planted ward with extra time on its clock.
V3["ward_runner"] = (
    body("M42,64H66L54,120Z")
    + body("M54,6L88,40L54,74L20,40Z", HOT)
    + cut("M30,40Q54,18 78,40Q54,62 30,40Z") + disc(54, 40, 8, CORE, 0, 0)
    + disc(92, 90, 23) + white("M92,77V90L102,96", 5)
)

# A charged battery with a spell's spark.
V3["spell_battery"] = (
    body("M104,50H116V78H104Z", HOT)
    + body("M12,32H104V96H12Z")
    + paint("M20,40H34V88H20ZM82,40H96V88H82Z", "#FFFFFF")
    + at(body("M0,-46Q6,-8 38,0Q6,8 0,46Q-6,8 -38,0Q-6,-8 0,-46Z", HOT), 58, 64)
)

# A pickaxe and the coin it digs up.
V3["prospector"] = (
    at(body("M-7,-34H7V58H-7Z") + body("M-52,-8Q-34,-46 0,-46Q34,-46 52,-8Q30,-26 0,-26Q-30,-26 -52,-8Z", HOT), 58, 66, 38)
    + coin(92, 92, 22)
)

# A compass for the jungle, a leaf across its rim.
V3["pathfinder"] = (
    disc(66, 60, 48) + disc(66, 60, 35, GLASS, 3, 0)
    + at(body("M0,-32L13,0H-13Z", HOT, 3, 0) + body("M0,32L13,0H-13Z", MID, 3, 0), 66, 60, 35)
    + body("M10,118Q0,76 50,78Q56,112 10,118Z", HOT) + groove("M12,116L38,90M25,103V92M25,103H37", 4)
)

# A night lantern whose light is an eye.
V3["night_watch"] = (
    tube("M40,34Q40,8 64,8Q88,8 88,34", 6)
    + body("M50,22H78L92,38H36Z")
    + body("M38,38H90V94H38Z", LOW)
    + f'<circle cx="64" cy="66" r="34" fill="url(#Eh)"/>'
    + body("M40,66Q64,38 88,66Q64,94 40,66Z", HOT, 3, 0) + disc(64, 66, 10, GLASS, 0, 0) + disc(67, 63, 3.5, "#FFFFFF", 0, 0)
    + body("M30,94H98V112H30Z")
)

# A sprint that starts on the recall pad.
V3["shortcut"] = (
    body("M8,94A40,16 0 1 1 88,94A40,16 0 1 1 8,94Z", LOW) + beam("M24,94A24,8 0 1 1 72,94A24,8 0 1 1 24,94Z", 4)
    + at(body(ARROW, HOT) + shine("M-3,-38L-20,-20H-7V34H-3Z", 0.6), 72, 58, 38, 1.05)
    + white("M22,64L38,44M96,96L108,80", 7)
)

# ================================================================== Modules

# A dagger with a jet engine for a hilt.
V3["afterburner"] = at(
    body("M-24,30Q-30,52 -13,58Q-10,68 0,80Q10,68 13,58Q30,52 24,30Z", HOT) + cut("M-9,38Q-7,54 0,64Q7,54 9,38Z")
    + body("M0,-52L22,-26L18,4H-18L-22,-26Z", HOT) + groove("M0,-28V0", 6)
    + body("M-34,4H34V15H-34Z") + body("M-14,15H14L26,33H-26Z", PALE), 58, 70, 42)

# The exit sign: out the door, healed.
V3["clean_exit"] = (
    body("M54,10H112V116H54Z") + body("M66,22H100V116H66Z", CORE, 3, 0)
    + white("M60,48L48,76M62,50L80,64L94,54M58,50L38,54L30,70M48,76L70,86L66,108M48,76L36,94L14,94", 11)
    + disc(66, 32, 11, "#FFFFFF", 0, 7)
    + at(body(PLUS, HOT, 5), 24, 32, 0, 0.62)
)

# One enemy, alone in the sights.
V3["lone_signal"] = (
    white("M16,38V16H38M90,16H112V38M112,90V112H90M38,112H16V90", 9)
    + at(bust(HOT), 64, 62, 0, 1.12)
)

# A salvage claw closing on a power core.
V3["scavenger"] = (
    body("M50,4H78V30H50Z")
    + at(body(star(4, 26, 26, 22.5), CORE), 64, 78)
    + white("M54,82L64,72L74,82", 6)
    + body("M56,26L20,46L16,84L42,112L48,102L34,80L36,58L62,44Z") + body("M72,26L108,46L112,84L86,112L80,102L94,80L92,58L66,44Z")
    + disc(64, 34, 12, HOT)
)

# A cutting disc throwing sparks.
V3["grinder"] = (
    white("M98,92L118,104M88,102L98,120M106,78L122,82", 7)
    + body(poly([(58 + r * math.cos(math.radians(a)), 58 + r * math.sin(math.radians(a)))
                 for k in range(12) for a, r in ((k * 30, 50), (k * 30 + 4, 36))]), HOT)
    + disc(58, 58, 24, GLASS, 4, 0) + disc(58, 58, 11)
    + body("M8,56A50,50 0 0 1 82,14L72,32A30,30 0 0 0 28,58Z")
)

# A welder's mask with its visor lit, and a repair cross.
V3["field_welder"] = (
    body("M8,38H26V66H8ZM102,38H120V66H102Z", LOW)
    + body("M22,44Q24,10 64,10Q104,10 106,44L102,78L84,112H44L26,78Z")
    + body("M34,40H94L90,68H38Z", GLASS, 4, 0) + paint("M40,46H88L85,62H43Z", "#FFFFFF")
    + groove("M52,84H70M54,96H66", 5)
    + at(body(PLUS, HOT, 4, 8), 94, 96, 0, 0.95)
)

# The third hit sets off the blast. Three pips count them.
V3["overload"] = (
    at(body(star(9, 52, 33), MID), 64, 56)
    + at(body(BOLT, HOT, 4, 8) + shine("M8,-34L-18,3L-10,3Z", 0.7), 64, 54, 0, 0.98)
    + "".join(disc(x, 112, 8, "#FFFFFF", 0, 8) for x in (40, 64, 88))
)

# A bomb at the end of a very long fuse.
V3["long_fuse"] = (
    tube("M66,48C78,24 104,34 100,58C96,80 122,86 118,58Q114,36 104,24", 5)
    + at(body("M-13,-10H13V10H-13Z", PALE), 64, 52, 38)
    + disc(44, 78, 34) + shine("M20,76Q20,58 38,54Q28,64 28,78Z", 0.6)
    + at(body(star(6, 20, 9), CORE, 3), 100, 18)
)

# A furnace burning mana.
V3["mana_furnace"] = (
    body("M18,112V56Q18,16 64,16Q110,16 110,56V112Z")
    + body("M34,112V64Q34,36 64,36Q94,36 94,64V112Z", GLASS, 4, 0)
    + at(body(FLAME, HOT, 4, 0), 64, 80, 0, 0.88) + at(cut(DROP), 64, 93, 0, 0.4)
    + rivet((28, 46), (100, 46), (64, 26))
)

# A boot with jets under the sole and a wing at the heel.
V3["kite_jets"] = (
    body("M44,96Q42,112 54,124Q66,112 64,96ZM86,96Q84,110 95,120Q106,110 104,96Z", HOT, 3.5)
    + body("M46,10H84V48L108,60Q120,67 118,84H46Z")
    + groove("M46,28H84", 5) + shine("M53,34H61V76H53Z", 0.45)
    + body("M40,84H120V95H40Z", PALE)
    + body("M58,46L8,20Q8,34 20,42Q12,42 14,50Q20,58 30,58Q26,62 32,68Q44,74 58,66Z", HOT)
)

# A belt of rounds, each one brighter than the last.
V3["belt_feed"] = at(
    "".join(at(round_(tip, case), x, 0, 0, 0.98) for x, tip, case in (
        (-51, LOW, LOW), (-17, MID, LOW), (17, HOT, MID), (51, HOT, HOT)))
    + tube("M-68,14H68", 9), 64, 64, 40)


def _fan(r0, r1, a):
    s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
    return (f"M{64 - r1 * s:.1f},{114 - r1 * c:.1f}A{r1},{r1} 0 0 1 {64 + r1 * s:.1f},{114 - r1 * c:.1f}"
            f"L{64 + r0 * s:.1f},{114 - r0 * c:.1f}A{r0},{r0} 0 0 0 {64 - r0 * s:.1f},{114 - r0 * c:.1f}Z")


# The attack range from above: only the outer band is lit.
V3["sweet_spot"] = (
    body(_fan(14, 58, 40), LOW) + body(_fan(68, 104, 40), HOT)
    + at(cut("M0,-17Q3,-3 17,0Q3,3 0,17Q-3,3 -17,0Q-3,-3 0,-17Z"), 64, 27, 0, 1.0)
    + disc(64, 108, 11, HOT)
)

# A round pressure door, its bright wheel locked tight.
V3["bulkhead_seal"] = (
    disc(64, 64, 54, LOW)
    + white("M37,37L91,91M37,91L91,37", 12)
    + white(arc(64, 64, 30, 0, 180) + arc(64, 64, 30, 180, 360), 10)
    + disc(64, 64, 8, GLASS, 0, 0)
    + rivet((64, 17), (111, 64), (64, 111), (17, 64))
)

# Salvaged plates stacking up, one per takedown.
V3["salvage_armor"] = (
    "".join(body(f"M10,{y}L64,{y - 27}L118,{y}V{y + 12}L64,{y + 39}L10,{y + 12}Z", LOW)
            + body(f"M10,{y}L64,{y - 27}L118,{y}L64,{y + 27}Z", m, 4, 0) for y, m in ((82, LOW), (60, MID), (38, HOT)))
    + cut("M58,24H70V32H86V44H70V52H58V44H42V32H58Z")
)

# A target dummy on a post that draws the fire.
V3["decoy_beacon"] = (
    body("M56,92H72V122H56Z", PALE) + body("M8,48H120V64H8Z", PALE)
    + body("M28,42H100L92,104H36Z")
    + disc(64, 23, 18)
    + disc(64, 71, 27, "#FFFFFF", 0, 4) + disc(64, 71, 18, GLASS, 0, 0) + disc(64, 71, 10, "#FFFFFF", 0, 0)
)

# A shield dropping in point first, flame curling back off its front edge.
V3["ablative_entry"] = at(
    body("M0,64C-40,54 -60,28 -56,-2C-54,-22 -44,-32 -48,-56C-34,-50 -28,-40 -26,-28"
         "C-20,-38 -20,-48 -24,-62C-8,-54 -2,-44 0,-32C2,-44 8,-54 24,-62C20,-48 20,-38 26,-28"
         "C28,-40 34,-50 48,-56C44,-32 54,-22 56,-2C60,28 40,54 0,64Z", MID)
    + at(body(SHIELD, HOT, 5, 6) + shine("M-30,-26L-3,-37V-28L-22,-20V0Q-22,14 -14,26Q-30,14 -30,0Z", 0.7), 0, 4, 0, 1.0),
    60, 60, -40)

# A charge straight at an enemy.
V3["closing_speed"] = (
    at(bust(LOW), 100, 62, 0, 0.86)
    + body("M30,46H54V22L96,64L54,106V82H30Z", HOT) + shine("M36,52H60V38L78,56Z", 0.6)
    + white("M4,48H16M-2,64H16M4,80H16", 7)
)

# The flag drops: go, go.
V3["go_signal"] = (
    tube("M26,14V116", 8)
    + body("M32,14Q54,2 74,16Q94,28 114,18V76Q94,86 74,74Q54,62 32,74Z")
    + chevrons((46, 72), 45, 17, 10)
)

# You and an ally, joined by one heavy link.
V3["escort_link"] = (
    "".join(disc(x, y, 33, MID) + disc(x, y, 25, GLASS, 0, 0)
            + paint(f"M{x - 17},{y + 18}Q{x - 16},{y + 1} {x},{y + 1}Q{x + 16},{y + 1} {x + 17},{y + 18}Q{x},{y + 31} {x - 17},{y + 18}Z", "#FFFFFF")
            + disc(x, y - 9, 9, "#FFFFFF", 0, 3) for x, y in ((34, 42), (94, 86)))
    + at(white("M-13,-10H13A10,10 0 0 1 13,10H-13A10,10 0 0 1 -13,-10Z", 8), 64, 64, 36)
)

# A guard with a shield, standing in front of an ally.
V3["bodyguard"] = (
    at(bust(LOW), 98, 44, 0, 0.9)
    + at(bust(MID), 52, 64, 0, 1.45)
    + at(body(SHIELD, HOT, 5) + groove("M-20,-6L0,8L20,-6M-20,10L0,24L20,10", 7), 52, 88, 0, 0.72)
)

# A radar sweep catching an intruder.
V3["perimeter"] = (
    disc(64, 64, 52) + disc(64, 64, 42, GLASS, 3, 0)
    + edge(arc(64, 64, 22, 0, 180) + arc(64, 64, 22, 180, 360) + "M64,24V104M24,64H104", "ACC", 3)
    + body("M64,64L64,24A40,40 0 0 1 98.6,44Z", HOT, 3, 0)
    + at(body("M0,-15L15,0L0,15L-15,0Z", CORE, 4), 44, 82)
)

# A mast sending a stronger signal both ways.
V3["signal_boost"] = (
    tube("M60,46L34,116M68,46L94,116", 8) + tube("M50,76H78M42,98H86", 5)
    + disc(64, 34, 14, CORE)
    + white(arc(64, 34, 29, 140, 220) + arc(64, 34, 29, -40, 40) + arc(64, 34, 45, 138, 222) + arc(64, 34, 45, -42, 42), 7)
)

# A supply crate of gold under a parachute.
V3["supply_line"] = (
    edge("M18,50L46,80M110,50L82,80", INK, 5)
    + body("M12,52Q14,8 64,8Q114,8 116,52Q103,42 90,52Q77,42 64,52Q51,42 38,52Q25,42 12,52Z", HOT)
    + groove("M38,48Q41,22 59,12M90,48Q87,22 69,12", 5)
    + body("M36,68H92V118H36Z") + coin(64, 93, 18)
)

# One drop of mana feeding two allies.
V3["power_share"] = (
    beam("M50,54L32,62M78,54L96,62", 7)
    + at(bust(), 30, 94, 0, 0.88) + at(bust(), 98, 94, 0, 0.88)
    + at(body(DROP, HOT, 4, 7) + shine("M-15,8Q-14,-2 -5,-14Q-8,2 -7,14Z", 0.7), 64, 40, 0, 1.15)
)

# ================================================================== Strains

# The Plating plate, heart and all, cracked through.
V3["thin_hull"] = at(
    body(PLATE) + rivet((-27, -27), (27, -27), (-27, 27), (27, 27))
    + at(body(HEART, HOT, 4), 0, 1, 0, 0.8)
    + groove("M9,-40L-6,-18L9,-3L-7,12L5,26L-3,40", 7), 64, 64, -8, 1.25)

# A drum with a hole in it.
V3["leaky_tank"] = (
    body("M18,22V96Q18,110 52,110Q86,110 86,96V22Z")
    + body("M18,22A34,12 0 1 1 86,22A34,12 0 1 1 18,22Z", HOT)
    + groove("M20,48Q52,60 84,48M20,76Q52,88 84,76", 6) + shine("M27,36L35,39V98L27,95Z", 0.45)
    + disc(76, 60, 8, GLASS, 4, 0)
    + white("M78,60Q98,58 102,76", 8)
    + at(body(DROP, HOT, 6), 104, 102, 0, 0.6)
)

# A turbine that everyone can hear.
V3["loud_engine"] = (
    disc(64, 64, 38)
    + disc(64, 64, 29, GLASS, 3, 0)
    + "".join(at(paint("M-3,-8Q-12,-20 -6,-28Q4,-29 10,-26Q2,-18 4,-8Z", "#FFFFFF"), 64, 64, a) for a in range(0, 360, 60))
    + disc(64, 64, 9, HOT, 3)
    + white(arc(64, 64, 51, 145, 215) + arc(64, 64, 51, -35, 35) + arc(64, 64, 65, 150, 210) + arc(64, 64, 65, -30, 30), 7)
)

# A snail with a cable spool for a shell.
V3["slow_spool"] = (
    white("M98,58L92,38M110,58L118,40", 5) + disc(92, 36, 4, "#FFFFFF", 0, 3) + disc(118, 38, 4, "#FFFFFF", 0, 3)
    + body("M4,112Q8,94 30,92H76Q88,88 90,70Q92,54 106,54Q122,56 118,78Q112,112 84,112Z", HOT)
    + disc(52, 58, 41)
    + white("M52,58Q58,50 62,58Q64,72 50,72Q34,70 36,54Q40,38 56,38Q76,40 76,60Q74,84 50,85", 6)
)
