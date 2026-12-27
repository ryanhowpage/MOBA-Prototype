"""War Beetle (Q.U.I.N.N.'s Deep Space skin): a rhinoceros beetle the size of a
truck. Shell plates click and lock, and the wings under them are far too big."""
from build import sound
from studio import *

ID = "skins/rover_war_beetle_"


def click(r, f=420, size=1.0):
    """Two shell plates meeting: hard, hollow and dry."""
    return mix(strike(r, "wood", f / size, 0.14, 0.95, 0.5), strike(r, "plate", f * 1.9 / size, 0.10, 0.9, 0.12) * 0.7, smack(r, 0.02, 900, 6000, 0.004) * 0.5, thud(0.08, 190 / size, 95, 0.02) * 0.6)


def clicks(r, times, f=420, rise=0.94):
    return mix(*[at(click(r, f * rise ** i * r.uniform(0.96, 1.04)), t) for i, t in enumerate(times)])


def buzz(r, d, f=52, amp=None):
    """Its wings: two huge sheets beating slowly enough to feel each stroke."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, 6, 0.97, 1.03)
    beat = np.abs(tone(f * 0.5))
    x = drive(tone(f, shape="saw") + 0.6 * tone(f * 1.013, shape="saw", ph=1.7), 1.6)
    edge = bp(white(r, d), 1200, 6000) * beat ** 4 * 0.9
    return (bp(x, 110, 2600) * (0.35 + 0.65 * beat) * 0.9 + edge) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def hiss(r, d=0.5, amp=None):
    """A beetle's own voice: a rasp drawn over the edge of its shell."""
    teeth = np.maximum(0, tone(line(d, (0, 95), (d * 0.5, 130), (d, 80)))) ** 3
    return bp(white(r, d), 900, 5200) * (0.25 + teeth) * (line(d, *amp) if amp else bell(d, 0.35, 1.0)) * 1.3


def horn(r, f=112, d=0.6):
    """The horn meeting something: a great hollow knock."""
    return mix(strike(r, "wood", f, d, 0.8, 1.6), strike(r, "wood", f * 2.35, d * 0.6, 0.85, 0.9) * 0.7, strike(r, "plate", f * 3.1, d * 0.5, 0.8, 0.25) * 0.4, thud(0.35, 145, 45, 0.1) * 1.1, smack(r, 0.05, 400, 4800, 0.01) * 0.8)


def legs(r, d, rate=(16, 30), f=520):
    """Six feet running."""
    out, t = [np.zeros(n_of(d))], 0.0
    while t < d - 0.05:
        out.append(at(mix(strike(r, "wood", f * r.uniform(0.8, 1.25), 0.06, 0.9, 0.4), thud(0.06, 170, 85, 0.015) * 0.6), t) * r.uniform(0.6, 1.0))
        t += 1.0 / np.interp(t, [0, d], rate)
    return mix(*out)


@sound(ID + "attack", "attack", 3)
def attack(r):
    return room(r, mix(click(r, 520) * 0.6, whoosh(r, 0.12, 160, 700, 0.8, 1.0, 0.7) * 0.5, at(horn(r, 150 * r.uniform(0.95, 1.06), 0.35), 0.03), at(click(r, 380), 0.13) * 0.4), "deck")


@sound(ID + "q")
def dozer_push(r):
    # The horn drops at 0.06 s and all six legs dig in.
    d = 0.8
    return room(r, mix(click(r, 460) * 0.8, at(horn(r, 104, 0.5), 0.055) * 0.8, at(legs(r, d, (18, 34)), 0.06) * 1.0, at(buzz(r, d, line(d, (0, 40), (0.3, 84), (d, 36)), [(0, 0.2), (0.12, 1), (d, 0)]), 0.05) * 0.7, at(rubble(r, 0.6, 520), 0.08) * 0.4, hiss(r, 0.4) * 0.5), "deck")


@sound(ID + "q_impact", "hit", 2)
def dozer_hit(r):
    return room(r, mix(horn(r, 124 * r.uniform(0.95, 1.06), 0.6) * 1.1, at(clicks(r, (0.0, 0.05), 600), 0.06) * 0.35), "deck")


@sound(ID + "w")
def dust_cloud(r):
    # The shell opens a hand's width and the wings throw the floor into the air.
    d = 1.8
    fan = buzz(r, 1.1, line(1.1, (0, 36), (0.15, 96), (0.6, 88), (1.1, 34)), [(0, 0.2), (0.12, 1), (0.6, 0.8), (1.1, 0)])
    f = line(d, (0, 420), (0.25, 1300), (d, 380))
    cloud = sweep_filter(pink(r, d), f, 0.7) * line(d, (0, 0), (0.2, 1), (0.7, 0.55), (d, 0)) * 1.8
    return room(r, mix(clicks(r, (0.0, 0.045), 440) * 0.9, at(fan, 0.05) * 1.1, cloud, at(rubble(r, 1.0, 900), 0.12) * 0.5, at(clicks(r, (0.0, 0.05), 380), 1.12) * 0.5), "deck")


@sound(ID + "e")
def winch_line(r):
    # The line flies out with a wet snap, then a leg reels it in, click by click.
    fling = mix(whoosh(r, 0.32, 420, 1900, 0.3, 1.6, 0.4), smack(r, 0.05, 900, 5000, 0.01) * 0.7, strike(r, "wood", 330, 0.25, 0.8, 0.8) * 0.6)
    reel = clicks(r, [0.055 * i for i in range(11)], 610, 1.035)
    return room(r, mix(click(r, 400), hiss(r, 0.35) * 0.6, at(fling, 0.075), at(reel, 0.24) * 0.75, at(horn(r, 190, 0.3), 0.86) * 0.4), "deck")


@sound(ID + "r", "ult")
def drill_anchor(r):
    # Shell open, wings out: somehow it flies. It hangs for a breath and tips over, horn first, at 0.5 s.
    d = 0.62
    return room(r, mix(clicks(r, (0.0, 0.05, 0.1), 400) * 0.6, thud(0.2, 140, 60, 0.05) * 0.6, at(buzz(r, d, line(d, (0, 34), (0.4, 108), (d, 84)), [(0, 0.2), (0.2, 1), (0.5, 0.9), (d, 0)]), 0.05) * 1.2, at(hiss(r, 0.4), 0.02) * 0.6, at(whoosh(r, 0.3, 160, 900, 0.8, 1.0, 0.8), 0.32) * 0.7), "deck")


@sound(ID + "r_land", "ult_land")
def drill_anchor_land(r):
    # Horn into the deck; it wrenches it round, and the shell claps shut.
    hit = mix(burst(r, 1.1, 112, 33, 0.26) * 1.2, horn(r, 76, 1.2) * 1.1, smack(r, 0.08, 300, 6000, 0.016))
    twist = groan(r, 0.9, glide(0.9, 90, 38), 0.9, [(0, 1), (0.9, 0)], (240, 560, 1250)) * 0.6
    return room(r, mix(hit, at(rubble(r, 1.0, 380), 0.04) * 0.9, at(twist, 0.12), at(buzz(r, 0.7, line(0.7, (0, 90), (0.7, 30)), [(0, 0.8), (0.7, 0)]), 0.03) * 0.45, at(clicks(r, (0.0, 0.07), 330), 1.05) * 0.7), "hangar", 0.18)


@sound(ID + "fall", "land")
def fall(r):
    # The wings cut out, it rolls onto its back at 0.74 s, and kicks at 1.0 and 1.3 s.
    kick = lambda f: mix(legs(r, 0.16, (30, 30), f), click(r, f * 0.8) * 0.5)
    back = mix(thud(0.5, 120, 40, 0.13) * 1.2, horn(r, 92, 0.8) * 0.7, strike(r, "plate", 140, 0.7, 0.7, 0.5) * 0.7)
    return room(r, mix(buzz(r, 0.7, glide(0.7, 80, 20), [(0, 0.9), (0.45, 0.5), (0.7, 0)]) * 0.35, hiss(r, 0.6) * 0.25, at(back, 0.74) * 1.5, at(groan(r, 0.35, 60, 0.6, None, (260, 600, 1200)), 0.82) * 0.3, at(kick(600), 0.99) * 0.7, at(kick(520), 1.3) * 0.5), "deck", 0.17)
