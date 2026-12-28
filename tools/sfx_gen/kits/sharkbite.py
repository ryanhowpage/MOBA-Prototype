"""Sharkbite and Jarvis: a small repo robot with a javelin, and a steel shark
that swims through deck plating as if it were water. On foot it is servos and
spray; riding, it is weight, water and steel jaws."""
from build import sound
from studio import *
from kits._pilots import *


def jaws(r, size=1.0, d=0.5):
    """Two rows of steel teeth meeting: a heavy clap, the points clashing just after."""
    teeth = mix(*[at(strike(r, "steel", r.uniform(1300, 2900) / size ** 0.4, 0.14, 0.95, 0.16), r.uniform(0, 0.018)) for _ in range(7)]) * 0.35
    return mix(strike(r, "iron", 215 / size, d, 0.9, 0.4), strike(r, "plate", 390 / size, d * 0.7, 0.9, 0.3) * 0.8, teeth, thud(0.22, 180 / size, 56, 0.055) * 1.1, smack(r, 0.05, 500, 6000, 0.009))


def growl(r, d, f=58, amp=None):
    """Jarvis: a gearbox idling low in his throat."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    x = lp(tone(f * slow(r, d, 8, 0.9, 1.1), shape="saw"), 900) * (0.55 + 0.45 * tone(np.full(n_of(d), 27.0)))
    return drive(mix(x, bp(pink(r, d), 140, 700) * 0.5), 2.0) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def shaft(r, d=0.45, f=210):
    """The javelin's shaft quivering after it sticks."""
    t = tt(d)
    return (tone(np.full(n_of(d), float(f))) + 0.6 * tone(np.full(n_of(d), f * 2.76))) * (0.5 + 0.5 * tone(np.full(n_of(d), 26.0))) * np.exp(-t / 0.14) * 0.6


def throw(r, d=0.35):
    return mix(servo(r, 0.12, 240, 620, 0.3), whoosh(r, d, 500, 2300, 0.4) * 0.9, wake(r, d, 700, 2300) * 0.6)


@sound("champions/sharkbite_attack", "attack", 3)
def jab(r):
    # A lunging thrust: servo, point, plate.
    point = mix(strike(r, "steel", 1650 * r.uniform(0.95, 1.05), 0.2, 0.9, 0.22) * 0.7, strike(r, "plate", 500, 0.15, 0.85, 0.25) * 0.7, smack(r, 0.04, 600, 6500, 0.007), thud(0.14, 180, 76, 0.035) * 0.8)
    return room(r, mix(servo(r, 0.09, 300, 620, 0.25), slice_(r, 0.09, 1200, 4200, 2200) * 0.6, at(point, 0.035), at(drops(r, 0.2, 40), 0.05) * 0.2), "tight")


@sound("champions/sharkbite_attack_jarvis", "attack", 3)
def bite(r):
    return room(r, mix(servo(r, 0.06, 420, 200, 0.2), growl(r, 0.3, 66, [(0, 0.8), (0.3, 0)]) * 0.5, at(jaws(r, 0.95 * r.uniform(0.93, 1.07), 0.32), 0.03)), "tight")


@sound("champions/sharkbite_q")
def javelin(r):
    # Wound back and out of the hand at 0.14 s, dragging water behind it.
    return room(r, mix(servo(r, 0.15, 180, 560, 0.3), splash(r, 0.4, 0.6) * 0.45, at(throw(r, 0.45), 0.1) * 1.2, at(thud(0.16, 170, 70, 0.04), 0.13) * 0.7, at(strike(r, "steel", 1500, 0.3, 0.6, 0.25), 0.13) * 0.3), "deck")


@sound("champions/sharkbite_q_impact", "hit", 2)
def javelin_hit(r):
    return room(r, mix(smack(r, 0.06, 500, 7000, 0.01), strike(r, "plate", 410, 0.25, 0.9, 0.35) * 0.9, thud(0.22, 170, 60, 0.05), splash(r, 0.5, 0.6) * 0.6), "deck")


@sound("champions/sharkbite_w")
def circling(r):
    # He drops low and goes under; two fins cut rings around him.
    rings = mix(*[at(wake(r, 0.36, 420 + 90 * i, 1500 + 260 * i, 0.5), 0.12 + 0.22 * i) * (0.8 - 0.1 * i) for i in range(4)])
    return room(r, mix(splash(r, 0.6, 0.9) * 0.9, servo(r, 0.14, 420, 180, 0.2), rings * 1.2, gulp(r) * 0.6), "deck")


def gulp(r, d=0.5):
    """Water closing over something."""
    return mix(lp(pink(r, d), 420) * bell(d, 0.25, 1.2) * 1.6, drops(r, d, [(0, 30), (d, 14)], 180, 700) * 0.9)


@sound("champions/sharkbite_e")
def fin_hop(r):
    # Out of the water, a full tuck, and back in at 0.28 s.
    return room(r, mix(servo(r, 0.1, 260, 760, 0.3), splash(r, 0.35, 0.6) * 0.6, whoosh(r, 0.32, 420, 1500, 0.4) * 0.8, at(splash(r, 0.6, 0.8), 0.27) * 0.9, at(strike(r, "plate", 340, 0.15, 0.6, 0.25), 0.27) * 0.4), "deck")


@sound("champions/sharkbite_r", "ult")
def blood_trail(r):
    # A long wind-up, a full-body throw at 0.38 s, and Jarvis growls somewhere below.
    wind = mix(servo(r, 0.38, 130, 700, 0.35), suck(r, 0.36, 160, 900, 1.6) * 0.7, splash(r, 0.6, 1.1) * 0.6)
    go = mix(throw(r, 0.6) * 1.3, blast(r, 0.7, 130, 44, 0.14) * 0.8, strike(r, "steel", 1150, 0.7, 0.8, 0.4) * 0.5)
    return room(r, mix(wind, at(go, 0.37), at(growl(r, 1.2, glide(1.2, 74, 44), [(0, 0), (0.2, 1), (1.2, 0)]), 0.45) * 0.8), "hangar", 0.18)


@sound("champions/sharkbite_r_impact", "hit", 2)
def blood_trail_hit(r):
    # Straight through: in one side, out of the other.
    return room(r, mix(smack(r, 0.07, 400, 7500, 0.012), strike(r, "iron", 260, 0.45, 0.95, 0.45), at(strike(r, "plate", 520, 0.25, 0.9, 0.35), 0.045) * 0.8, slice_(r, 0.15, 1200, 4800, 1500), thud(0.3, 170, 50, 0.07), at(splash(r, 0.5, 0.8), 0.03) * 0.6), "deck")


@sound("champions/sharkbite_cq")
def chomp(r):
    # The lunge, jaws wide; they shut where it ends, at 0.19 s.
    return room(r, mix(growl(r, 0.24, glide(0.24, 60, 110), [(0, 0.5), (0.2, 1), (0.24, 0)]), wake(r, 0.4, 350, 1500, 0.45) * 1.1, servo(r, 0.16, 180, 420, 0.25), at(jaws(r, 1.15, 0.6), 0.18) * 1.3, at(splash(r, 0.55, 1.1), 0.18) * 0.7), "deck")


@sound("champions/sharkbite_cq_impact", "hit", 2)
def chomp_hit(r):
    crunch = scatter(r, 0.2, [(0, 130), (0.2, 30)], lambda q: strike(q, "plate", q.uniform(400, 1500), 0.07, 0.9, 0.15)) * 0.5
    return room(r, mix(thud(0.25, 170, 52, 0.06), smack(r, 0.06, 400, 5000, 0.011), crunch, strike(r, "iron", 240, 0.25, 0.9, 0.3) * 0.7), "tight")


@sound("champions/sharkbite_cw")
def thrash(r):
    # One full turn, the tail coming round last.
    d = 0.5
    turn = mix(whoosh(r, d, 160, 900, 0.45, 0.9, 0.9, 1.2) * 1.2, wake(r, d, 300, 1300, 0.55))
    tail = mix(strike(r, "plate", 260, 0.3, 0.8, 0.4), thud(0.3, 140, 46, 0.09), smack(r, 0.06, 300, 4500, 0.012))
    return room(r, mix(growl(r, 0.5, 72) * 0.8, turn, splash(r, 0.8, 1.4) * 0.9, at(tail, 0.2) * 0.9, at(splash(r, 0.7, 1.1), 0.24) * 0.7), "deck")


@sound("champions/sharkbite_ce")
def deep_dive(r):
    # Nose down and under; half a second of nothing but bubbles; then he comes up through the deck.
    under = mix(gulp(r, 0.42) * 1.0, growl(r, 0.42, glide(0.42, 40, 75), [(0, 0.2), (0.4, 1), (0.42, 0.3)]) * 0.5)
    up = mix(splash(r, 1.0, 1.7) * 1.4, blast(r, 0.9, 115, 38, 0.22), jaws(r, 1.3, 0.4) * 0.5, whoosh(r, 0.5, 220, 1100, 0.3) * 0.7, at(drops(r, 0.7, [(0, 60), (0.7, 8)]), 0.15) * 0.4)
    return room(r, mix(splash(r, 0.45, 1.2) * 0.7, at(under, 0.1), at(up, 0.5) * 1.3), "deck")


@sound("champions/sharkbite_cr", "ult")
def last_bite(r):
    # Jaws open, clamp on at 0.25 s and shake; the finish at 0.75 s is the bite's own hit.
    hold = mix(*[at(mix(strike(r, "plate", r.uniform(300, 620), 0.1, 0.8, 0.25), smack(r, 0.03, 300, 3000, 0.007) * 0.5), 0.34 + 0.055 * i) * (0.5 + 0.06 * i) for i in range(7)])
    roar = growl(r, 0.85, line(0.85, (0, 52), (0.3, 70), (0.75, 128), (0.85, 90)), [(0, 0.4), (0.25, 0.7), (0.74, 1.1), (0.85, 0)])
    return room(r, mix(servo(r, 0.2, 140, 380, 0.3), roar * 1.1, splash(r, 0.5, 1.2) * 0.5, at(jaws(r, 1.1, 0.35), 0.24), hold, wake(r, 0.75, 300, 1400, 0.8) * 0.5), "deck")


@sound("champions/sharkbite_cr_impact", "ult_land")
def last_bite_shut(r):
    crunch = scatter(r, 0.35, [(0, 150), (0.35, 20)], lambda q: strike(q, "plate", q.uniform(260, 1300), 0.1, 0.9, 0.2)) * 0.6
    return room(r, mix(jaws(r, 1.6, 1.0) * 1.3, blast(r, 1.0, 125, 34, 0.25), crunch, at(splash(r, 0.9, 1.5), 0.02) * 0.7), "hangar", 0.18)


@sound("champions/sharkbite_execute", "ult_land")
def execute(r):
    # Nothing left to let go of: a second, deeper snap, and the deck closes over it.
    return room(r, mix(jaws(r, 2.0, 1.2) * 1.3, at(jaws(r, 1.7, 0.6), 0.09) * 0.7, blast(r, 1.2, 100, 28, 0.32) * 1.1, at(splash(r, 1.1, 2.0), 0.05), at(gulp(r, 0.7), 0.35) * 0.9, at(growl(r, 0.8, glide(0.8, 60, 36)), 0.2) * 0.6), "hangar", 0.2)


@sound("champions/sharkbite_surface", "ult")
def surface(r):
    # The bar is full: a fin, then the whole shark, up through the deck under him.
    rise = mix(growl(r, 0.2, glide(0.2, 40, 90), [(0, 0.3), (0.2, 1)]), gulp(r, 0.2) * 0.8)
    out = mix(splash(r, 1.4, 2.2) * 1.5, blast(r, 1.2, 110, 30, 0.32) * 1.1, strike(r, "iron", 130, 0.9, 0.7, 0.6) * 0.5)
    roar = growl(r, 1.0, line(1.0, (0, 70), (0.25, 135), (1.0, 60)), [(0, 0.2), (0.2, 1), (1.0, 0)])
    return room(r, mix(rise, at(out, 0.14), at(roar, 0.22) * 1.0, at(jaws(r, 1.1, 0.4), 0.95) * 0.5, at(drops(r, 1.1, [(0, 60), (1.1, 6)]), 0.4) * 0.4), "hangar", 0.18)


@sound("champions/sharkbite_dive")
def dive(r):
    # The ride is over: he sinks and the water shuts.
    return room(r, mix(splash(r, 0.7, 1.4), growl(r, 0.7, glide(0.7, 80, 34), [(0, 0.8), (0.7, 0)]) * 0.7, at(gulp(r, 0.8), 0.15) * 1.0, servo(r, 0.4, 420, 110, 0.15)), "deck")


@sound("champions/sharkbite_passive", "soft", 2)
def bite_mark(r):
    # A notch filed into a debtor's hull.
    return room(r, mix(sweep_filter(white(r, 0.08), glide(0.08, 1500, 3300), 2.0) * bell(0.08, 0.6) * 1.8, at(strike(r, "steel", 1750 * r.uniform(0.95, 1.05), 0.2, 0.85, 0.18), 0.05), at(bubble(r, 520, 0.09), 0.08) * 0.5), "tight")


@sound("champions/sharkbite_passive_cash", "soft", 2)
def cash(r):
    return room(r, mix(jaws(r, 0.65, 0.25), at(splash(r, 0.3, 0.5), 0.01) * 0.4), "tight")


@sound("champions/sharkbite_passive_javelin_stick", "soft", 2)
def stick(r):
    return room(r, mix(strike(r, "plate", 360, 0.16, 0.85, 0.25), smack(r, 0.03, 500, 5000, 0.006) * 0.6, shaft(r, 0.45, 205 * r.uniform(0.95, 1.05)) * 1.1), "tight")


@sound("champions/sharkbite_passive_javelin_pull", "soft")
def pull(r):
    # Hand over hand to the javelin, skimming.
    return room(r, mix(servo(r, 0.22, 260, 900, 0.4), splash(r, 0.35, 0.6) * 0.6, wake(r, 0.45, 500, 2100, 0.45) * 1.2), "deck")


@sound("champions/sharkbite_fall", "land")
def fall(r):
    # On foot he shorts out, his knees hit at 0.64 s, the javelin lies down at
    # 1.2 s and he lands on his face at 1.32 s. A last spark in the wet.
    short = arc(r, 0.5, 1.0, [(0, 1), (0.35, 0.8), (0.5, 0)])
    knees = mix(strike(r, "plate", 420, 0.2, 0.8, 0.3), at(strike(r, "plate", 470, 0.16, 0.8, 0.3), 0.045) * 0.7, thud(0.18, 150, 62, 0.045) * 0.8)
    pole = mix(strike(r, "steel", 1500, 0.4, 0.7, 0.3), at(strike(r, "steel", 1580, 0.25, 0.7, 0.3), 0.21) * 0.5)
    land = mix(strike(r, "plate", 260, 0.4, 0.8, 0.4), strike(r, "iron", 190, 0.4, 0.8, 0.35) * 0.6, thud(0.32, 130, 48, 0.08) * 1.2, smack(r, 0.05, 400, 4500, 0.009) * 0.6)
    last = mix(arc(r, 0.12, 0.6), at(drops(r, 0.5, 16), 0.06) * 0.5) * 0.4
    return room(r, mix(short * 0.6, servo(r, 1.25, 520, 70, 0.32), at(knees, 0.64) * 0.7, at(pole, 1.2) * 0.35, at(land, 1.32) * 1.7, at(last, 1.66)), "deck")


@sound("champions/sharkbite_fall_jarvis", "land")
def fall_riding(r):
    # Jarvis drops through the deck by 0.8 s. The rider slides off sideways and
    # lands beside the hole at 0.6 s, then the water closes.
    under = mix(splash(r, 0.7, 1.2), at(growl(r, 0.75, glide(0.75, 70, 34), [(0, 0.9), (0.5, 0.5), (0.75, 0)]), 0.02) * 0.6)
    land = mix(strike(r, "plate", 260, 0.35, 0.8, 0.4), strike(r, "plate", 430, 0.2, 0.8, 0.3) * 0.5, thud(0.3, 130, 50, 0.08) * 1.2, smack(r, 0.05, 400, 4500, 0.009) * 0.6)
    pole = strike(r, "steel", 1500, 0.4, 0.7, 0.3)
    return room(r, mix(under * 0.8, servo(r, 0.6, 480, 90, 0.3), at(land, 0.6) * 1.6, at(pole, 0.7) * 0.3, at(gulp(r, 0.8), 0.82) * 0.9, at(drops(r, 0.6, 26), 1.0) * 0.35), "deck")
