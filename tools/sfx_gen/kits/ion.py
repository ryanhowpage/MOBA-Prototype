"""Ion: a signal pirate in a suit wired to discharge. Raw static, thunder, and a stolen radio sliding between stations."""
from build import sound
from studio import *


def bolt(r, d=0.35, size=1.0, forks=6):
    """Lightning close by: one tearing crack made of many, each fork a little later and duller."""
    out = np.zeros(n_of(d + 0.2))
    t = 0.0
    for i in range(forks):
        w = 0.05 * size
        g = bp(white(r, w * 2), 700 / size, 11000 - 900 * i, 1) * decay(w * 2, w * r.uniform(0.15, 0.4), 0.0002) * 3.2 * (1 - 0.11 * i) * r.uniform(0.6, 1)
        k = n_of(t) - 1
        if k + len(g) > len(out):
            break
        out[k:k + len(g)] += g
        t += float(r.exponential(d / forks)) * 0.7 + 0.004
    return out


def thunder(r, d=1.2, size=1.0, amp=None):
    """What rolls away after it."""
    x = lp(pink(r, d), 420 / size, 2) * slow(r, d, 9, 0.15, 1.0) * 3.2 + bp(pink(r, d), 300, 1400) * slow(r, d, 16, 0.0, 1.0) * 0.7
    return drive(x, 1.6) * (line(d, *amp) if amp else decay(d, d * 0.32, 0.01))


def static(r, d, amp=None, rate=70):
    """Cling and crackle on the cape: dry little snaps, never a hum."""
    return scatter(r, d, rate, lambda q: bp(white(q, 0.012), q.uniform(1200, 3500), q.uniform(5000, 12000)) * decay(0.012, q.uniform(0.0008, 0.003), 0.0001) * 2.4, amp or [(0, 1), (d, 0.1)], 0.6) * 0.7


def dial(r, d, a=2400, b=500, amp=None):
    """The shoulder dish sliding across the band: a whistle that dives, with scraps of a station under it."""
    f = glide(d, a, b, 0.8) * slow(r, d, 14, 0.9, 1.12)
    talk = bp(tone(np.full(n_of(d), 145.0) * slow(r, d, 9, 0.8, 1.3), shape="saw"), 500, 2300) * (slow(r, d, 13, 0, 1) > 0.5) * 0.5
    x = tone(f) * 0.45 + lp(talk, 2600) + bp(white(r, d), 900, 3200) * 0.35
    return x * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


@sound("attacks/ion", "attack", 3)
def attack(r):
    return room(r, mix(bolt(r, 0.09, 0.7, 4), dial(r, 0.14, r.uniform(1900, 2600), 700, [(0, 1), (0.14, 0)]) * 0.45, thump(0.12, 230, 95, 0.03) * 0.8), "tight")


@sound("attacks/hit_ion", "hit", 2)
def attack_hit(r):
    return room(r, mix(bolt(r, 0.06, 0.9, 3), thump(0.14, 190, 75, 0.04), static(r, 0.18, None, 110) * 0.7), "tight")


@sound("champions/ion_q")
def arc_pulse(r):
    # He stabs forward and a ball of lightning goes out, striking the deck as it flies.
    d = 0.8
    t = tt(d)
    ball = plasma(r, d, glide(d, 190, 120), 0.9, [(0, 0), (0.05, 1), (0.4, 0.6), (d, 0)], 12) * (0.6 + 0.4 * np.sin(2 * math.pi * 19 * t))
    strikes = mix(*[at(bolt(r, 0.06, 0.8, 3), 0.14 + 0.13 * i) * (0.6 - 0.12 * i) for i in range(4)])
    return room(r, mix(dial(r, 0.16, 900, 3200, [(0, 0.3), (0.14, 1), (0.16, 0)]) * 0.5, bolt(r, 0.12, 1.1, 5), thump(0.22, 190, 62, 0.06), ball * 0.8, strikes, whoosh(r, 0.5, 350, 1800, 0.2) * 0.5), "deck")


@sound("champions/ion_q_impact", "hit", 2)
def pulse_hit(r):
    return room(r, mix(bolt(r, 0.14, 1.3, 6), boom(r, 0.4, 160, 52, 0.09) * 0.8, static(r, 0.45, None, 120) * 0.8), "deck")


@sound("champions/ion_w")
def static_field(r):
    # It goes to ground through his boots and comes up over there at 0.3 s, a storm that stays.
    d = 1.15
    run = bp(white(r, 0.3), 500, 4200) * slow(r, 0.3, 40, 0.0, 1.0) * line(0.3, (0, 0.8), (0.3, 0.3))
    storm = mix(arc(r, d, 1.0, [(0, 1), (0.5, 0.7), (d, 0)]), static(r, d, [(0, 1), (d, 0.2)], 90), *[at(bolt(r, 0.08, 1.0, 4), 0.02 + 0.21 * i + r.uniform(0, 0.08)) * (0.8 - 0.13 * i) for i in range(5)])
    return room(r, mix(thump(0.25, 160, 50, 0.07), bolt(r, 0.05, 1.2, 3) * 0.6, run * 0.8, dial(r, 0.3, 480, 1900, [(0, 0.4), (0.3, 0.8)]) * 0.35, at(storm, 0.3), at(thunder(r, 0.9), 0.32) * 0.6), "deck")


@sound("champions/ion_e")
def static_fan(r):
    # The whole charge at once, a bolt to every corner, then the leftovers jumping between them.
    fan = mix(*[at(bolt(r, 0.16, r.uniform(0.8, 1.3), 6), 0.02 + 0.016 * i) * 0.65 for i in range(6)])
    return room(r, mix(fan * 1.1, thump(0.3, 175, 55, 0.08, 2.0), at(thunder(r, 0.8, 0.8), 0.05) * 0.9, at(static(r, 0.5, [(0, 0.8), (0.5, 0)], 80), 0.2) * 0.7), "deck", 0.2)


@sound("champions/ion_r", "ult")
def ion_storm(r):
    # Strikes from above, every station at once, then he heaves and the thunderhead rolls out from 0.14 s.
    d = 2.6
    roll = thunder(r, d, 1.1, [(0, 0), (0.12, 1), (1.3, 0.8), (d, 0)])
    inside = mix(*[at(mix(bolt(r, 0.12, 1.3, 6), at(thunder(r, 0.6), 0.03) * 0.7), t) * a for t, a in ((0.0, 1.1), (0.42, 0.7), (0.78, 0.8), (1.25, 0.5), (1.7, 0.3))])
    wall = bp(pink(r, d), 200, 1500) * line(d, (0, 0), (0.3, 1), (1.4, 0.6), (d, 0)) * slow(r, d, 5, 0.5, 1.0)
    return cut(room(r, mix(bolt(r, 0.08, 1.0, 4) * 0.7, dial(r, 0.55, 3000, 300, [(0, 1), (0.55, 0)]) * 0.6, at(mix(boom(r, 1.4, 105, 30, 0.35) * 1.2, roll * 1.1, inside, wall * 1.1, static(r, 2.0, [(0, 0.8), (2.0, 0)], 45) * 0.6), 0.14)), "hangar", 0.2), 2.95, 0.6)


@sound("champions/ion_r_impact", "hit", 2)
def storm_hit(r):
    return room(r, mix(bolt(r, 0.12, 1.5, 5), at(thunder(r, 0.6, 1.0), 0.02) * 0.9, thump(0.3, 140, 46, 0.09)), "hangar", 0.14)


@sound("champions/ion_passive", "soft")
def static_charge(r):
    # It jumps from him and holds them in a cage.
    d = 0.5
    cage = arc(r, d, 0.7, [(0, 1), (d, 0)]) * (0.4 + 0.6 * (np.sin(2 * math.pi * 23 * tt(d)) > 0))
    return room(r, mix(bolt(r, 0.05, 0.8, 3) * 0.8, cage, dial(r, 0.3, 2600, 1300, [(0, 0.8), (0.3, 0)]) * 0.4), "deck")


@sound("champions/ion_stun", "hit")
def full_load(r):
    # Four charges go off at once: a clap, then the cage holds them.
    d = 0.75
    cage = arc(r, d, 1.0, [(0, 1), (0.5, 0.6), (d, 0)]) * (0.4 + 0.6 * (np.sin(2 * math.pi * 23 * tt(d)) > 0))
    return room(r, mix(bolt(r, 0.14, 1.5, 7), boom(r, 0.4, 150, 48, 0.1) * 0.9, at(cage, 0.05) * 0.8, at(static(r, 0.5, [(0, 0.8), (0.5, 0)], 90), 0.1) * 0.6), "deck")


@sound("champions/ion_full", "soft")
def charged_up(r):
    # The last charge settles: the crackle climbs and the dial finds its station.
    return room(r, mix(static(r, 0.4, [(0, 0.3), (0.35, 1), (0.4, 0)], 130), dial(r, 0.36, 700, 3400, [(0, 0.3), (0.3, 1), (0.36, 0)]) * 0.5, at(bolt(r, 0.05, 0.6, 3), 0.33) * 0.7), "tight")


@sound("champions/ion_spark", "soft")
def spark_jump(r):
    # One spark lets go of someone and finds the next.
    return room(r, mix(bolt(r, 0.07, 0.6, 4), at(bolt(r, 0.06, 0.8, 3), 0.07), at(static(r, 0.22, None, 100), 0.08) * 0.6, thump(0.1, 260, 120, 0.03) * 0.5), "tight")


@sound("champions/ion_fall", "land")
def fall(r):
    # The arc sputters, the radio loses its station, and he goes down on his side at 1.05 s.
    d = 1.1
    sput = mix(arc(r, d, 0.8, [(0, 1), (0.5, 0.5), (d, 0)]), static(r, d, [(0, 1), (d, 0.3)], 40))[:n_of(d)] * (slow(r, d, 13, 0, 1) > 0.42)
    return room(r, mix(sput * 0.5, dial(r, 0.9, 1800, 180, [(0, 0.8), (0.9, 0)]) * 0.5, at(cloth(r, 0.35, 0.3), 0.55) * 0.6, at(mix(thump(0.4, 125, 45, 0.11) * 1.9, strike(r, "plate", 340, 0.35, 0.7, 0.35), bolt(r, 0.06, 0.8, 3) * 0.5), 1.05), at(static(r, 0.35, [(0, 0.8), (0.35, 0)], 35), 1.12) * 0.6), "deck")


@sound("bodies/ion_loop", "loop", 1, True)
def cling(r):
    d = 6.6
    x = static(r, d, [(0, 1), (d, 1)], 16)[:n_of(d)]
    return mix(x, arc(r, d, 0.3, [(0, 1), (d, 1)]) * slow(r, d, 1.4, 0.0, 1.0) ** 2 * 0.5, bp(white(r, d), 1200, 4200) * slow(r, d, 0.9, 0.0, 0.3))
