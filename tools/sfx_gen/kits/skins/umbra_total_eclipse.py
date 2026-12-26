"""Total Eclipse (Umbra): the birds stop, a low drone comes in, and then there is
no sound at all. A silence with an edge is his signature: his sounds end cut
off, not faded. Slots and timing are Umbra's own (kits/umbra.py)."""
from build import sound
from studio import *
from kits.skins._burning import *

ID = "skins/umbra_total_eclipse"


def bird(r, f=3000):
    """One short song: two or three slides."""
    out, t = [], 0.0
    for _ in range(int(r.integers(2, 4))):
        d = r.uniform(0.035, 0.07)
        out.append(at(tone(glide(d, f * r.uniform(0.85, 1.25), f * r.uniform(0.8, 1.3))) * bell(d, 0.4, 1.0), t))
        t += d + r.uniform(0.01, 0.03)
    return mix(*out) * 0.4


def birds(r, d, rate=9):
    """A field of them at noon, fewer and fewer, and then none."""
    return scatter(r, d, [(0, rate), (d * 0.6, rate * 0.5), (d, 0.3)], lambda q: bird(q, q.uniform(2200, 4200)), [(0, 1), (d, 0.4)], 0.4)


def drone(r, d, f=55.0, amp=None):
    """The shadow's edge crossing the ground: a low chord that leans on itself."""
    x = np.zeros(n_of(d))
    for q, a in ((1, 0.6), (1.006, 0.5), (2, 0.5), (2.99, 0.4), (4.02, 0.28), (6.0, 0.12)):
        x += tone(np.full(n_of(d), f * q), ph=r.uniform(0, 6)) * a * slow(r, d, 3, 0.5, 1.0)
    return drive(x * 0.5 + bp(pink(r, d), 110, 420) * 0.5, 1.4) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def crown(r, d, f=880, amp=None):
    """The white crown: thin and very high up."""
    x = sum(tone(np.full(n_of(d), f * q) * slow(r, d, 4, 0.998, 1.002)) * slow(r, d, 5, 0.3, 1.0) * a for q, a in ((1, 0.35), (1.5, 0.25), (2.0, 0.2), (3.01, 0.08)))
    return x * 0.6 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def hush(r, d, f0=2200, f1=160):
    """The day's own noise, turned down."""
    return sweep_filter(pink(r, d), glide(d, f0, f1), 0.9, "lp") * line(d, (0, 1), (d, 0.2)) * 1.4


def shut(r, k=1.0):
    """The disk closing over the sun: one soft, heavy stone."""
    return mix(strike(r, "stone", 180, 0.24, 0.7, 2.4), thud(0.3, 125, 44, 0.09) * 1.2, smack(r, 0.04, 250, 2400, 0.01) * 0.6) * k


@sound(ID + "_attack", "attack", 3)
def attack(r):
    f = r.uniform(0.94, 1.07)
    return fit(room(r, mix(whoosh(r, 0.12, 180, 850, 0.7) * 0.6, at(mix(shut(r), drone(r, 0.22, 110 * f, [(0, 1), (0.22, 0)]) * 0.6, crown(r, 0.2, 1174.7 * f, [(0, 0.7), (0.2, 0)]) * 0.5), 0.03)), "tight"), 0.3)


# Black Disk: the blow lands and takes the sound with it.
@sound(ID + "_attack_3", "attack", 2)
def attack_dark(r):
    f = r.uniform(0.96, 1.05)
    hit = mix(shut(r, 1.2), drop(0.3, 190, 42, 0.12, 0.06), drone(r, 0.26, 82 * f, [(0, 1), (0.2, 0.8), (0.21, 0), (0.26, 0)]), crown(r, 0.3, 1568 * f, [(0, 1), (0.3, 0)]) * 0.5)
    return fit(room(r, mix(suck(r, 0.03, 300, 1500, 1.0) * 0.8, at(hit, 0.03)), "tight"), 0.36)


@sound(ID + "_q")
def crescent_snap(r):
    return fit(room(r, mix(shut(r), strike(r, "steel", 587, 0.5, 0.5, 0.3) * 0.4, at(whoosh(r, 0.4, 320, 2100, 0.25, 1.3, 0.8), 0.02) * 1.1, at(crown(r, 0.5, 880, [(0, 0), (0.04, 1), (0.5, 0)]), 0.02) * 0.8), "deck"), 0.66)


@sound(ID + "_q_3")
def crescent_snap_dark(r):
    return fit(room(r, mix(shut(r, 1.1), drop(0.5, 170, 40, 0.16), at(whoosh(r, 0.44, 220, 1700, 0.25, 1.1, 1.0), 0.02) * 1.1, at(crown(r, 0.62, 1174.7, [(0, 0), (0.04, 1), (0.62, 0)]), 0.02) * 0.9, drone(r, 0.5, 73.4, [(0, 1), (0.4, 0.4), (0.41, 0), (0.5, 0)]) * 0.7), "deck"), 0.76)


def _cover(r, f, birds_too):
    # The disk slides on for 0.15 s and shuts; what is left is one bead of light.
    slide = mix(groan(r, 0.17, glide(0.17, 60, 110), 0.5, [(0, 0.6), (0.17, 1)], (240, 560, 1150)), hush(r, 0.17) * 0.8)
    after = mix(shut(r, 1.1), drone(r, 0.8, f, [(0, 1), (0.8, 0)]), crown(r, 0.9, f * 16, [(0, 0), (0.1, 1), (0.9, 0)]))
    return mix(slide, at(after, 0.15), birds(r, 0.2, 26) * birds_too)


@sound(ID + "_w")
def totality(r):
    return fit(room(r, _cover(r, 65.4, 0.9), "deck"), 1.05)


@sound(ID + "_w_3")
def totality_dark(r):
    return fit(room(r, mix(_cover(r, 49.0, 0.5), at(drop(0.8, 120, 33, 0.28), 0.15)), "deck"), 1.15)


@sound(ID + "_e")
def eclipse_step(r):
    # The shadow's edge goes over you.
    d = 0.55
    return fit(room(r, mix(thud(0.3, 130, 46, 0.09), drone(r, d, 61.7, [(0, 0.2), (0.12, 1), (d, 0)]) * 1.1, whoosh(r, 0.46, 160, 950, 0.3, 0.9, 0.9), hush(r, 0.4, 1600, 180) * 0.5, crown(r, 0.4, 784, [(0, 0), (0.1, 0.7), (0.4, 0)]) * 0.5), "deck"), 0.68)


@sound(ID + "_e_stun", "hit")
def eclipse_step_hit(r):
    return fit(room(r, mix(shut(r, 1.2), burst(r, 0.45, 150, 46, 0.11), strike(r, "stone", 260, 0.2, 0.9, 1.8) * 0.7, at(crown(r, 0.4, 987.8, [(0, 1), (0.4, 0)]), 0.04) * 0.6), "deck"), 0.6)


@sound(ID + "_r", "ult")
def full_eclipse(r):
    # The birds go quiet, the drone comes up, and half the day goes out.
    d = 1.9
    return fit(room(r, mix(shut(r, 0.9), birds(r, 0.75, 16) * 0.9, hush(r, 0.8) * 0.8, at(drone(r, d, 49.0, [(0, 0.1), (0.45, 1), (1.2, 0.6), (d, 0)]), 0.08) * 1.3, at(shut(r, 1.1), 0.45), at(crown(r, 1.5, 587.3, [(0, 0), (0.25, 1), (1.5, 0)]), 0.45)), "hangar", 0.16), 2.15)


@sound(ID + "_r_3", "ult")
def full_eclipse_dark(r):
    # Everything at once, and then nothing: the drone is cut off at 0.95 s and only the crown is left.
    d = 0.95
    up = mix(birds(r, 0.45, 26) * 0.9, hush(r, 0.6) * 0.9, drone(r, d, 43.7, [(0, 0.2), (0.5, 0.9), (0.93, 1.1), (d, 0)]) * 1.4, suck(r, d, 90, 900, 2.0) * 1.1)
    after = mix(crown(r, 1.35, 1174.7, [(0, 0.0), (0.12, 0.5), (0.5, 0.6), (1.35, 0)]) * 0.7, strike(r, "glass", 2349.3, 0.8, 0.3, 0.3, 0.004) * 0.12)
    return fit(mix(shut(r), burst(r, 0.6, 120, 38, 0.15) * 0.7, up, at(mix(shut(r, 1.3), thud(0.3, 100, 34, 0.08)), 0.93), at(after, 1.05)), 2.4, 0.2)


@sound(ID + "_passive", "soft")
def penumbra(r):
    return fit(room(r, mix(bird(r, 2900) * 0.5, at(hush(r, 0.35, 1800, 200), 0.05) * 0.8, at(drone(r, 0.55, 73.4), 0.08) * 0.9, at(crown(r, 0.45, 880), 0.12) * 0.4), "deck"), 0.7)


@sound(ID + "_fall", "land")
def fall(r):
    # A bright point breaks out of him at 0.18 s and his hand shuts over it at 0.75 s; he goes down
    # black at 1.1 s, and when the light wins at 1.55 s the first bird is back.
    bead = mix(strike(r, "glass", 1568, 0.6, 0.7, 0.4, 0.003), crown(r, 0.58, 1568, [(0, 0.3), (0.17, 1), (0.52, 0.7), (0.58, 0)]))
    low = drone(r, 0.95, 55.0, [(0, 0.1), (0.3, 0.9), (0.9, 0.7), (0.95, 0)])
    day = mix(strike(r, "glass", 1174.7, 0.7, 0.6, 0.4, 0.003), crown(r, 0.7, 1174.7, [(0, 0.2), (0.12, 1), (0.7, 0)]), hush(r, 0.6, 300, 2400) * bell(0.6, 0.4, 1.0) * 0.5)
    return fit(room(r, mix(at(bead, 0.18) * 0.7, at(shut(r), 0.72), at(low, 0.6) * 0.8, at(mix(shut(r, 1.2), thud(0.4, 100, 38, 0.12)), 1.12), at(day, 1.55) * 0.6, at(bird(r, 3100), 1.8) * 0.5, at(bird(r, 3500), 2.05) * 0.4), "deck"), 2.3, 0.08)
