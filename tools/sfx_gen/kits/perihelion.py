"""Perihelion: boxing gauntlets, crackling gold foil and the roar of a ship
swinging close past the sun."""
from build import sound
from studio import *


def flyby(r, d, near=0.4, f=300, bend=0.55):
    """Her signature: a sun-grazer's pass. The roar climbs, and its note
    drops as she goes by."""
    t = tt(d)
    fall = f * (bend + (1 - bend) / (1 + np.exp((t - near * d) / (0.045 * max(d, 0.4)))))
    howl = lp(tone(fall, shape="saw") + tone(fall * 1.503, shape="saw", ph=2.0) * 0.6, 1700) * 0.55
    roar = sweep_filter(pink(r, d), fall * 4.2 * slow(r, d, 16, 0.8, 1.25), 0.8, "lp") * 2.0
    return (howl + roar) * bell(d, near, 1.4)


def foil(r, d=0.35, amp=None):
    """Thin gold foil crackling."""
    def crease(q):
        f = q.uniform(2200, 6500)
        return bp(white(q, 0.012), f * 0.7, min(f * 1.5, 14000)) * decay(0.012, 0.0022, 0.0002) * 2.2
    return scatter(r, d, 95, crease, amp or [(0, 1), (d, 0.1)], 0.7) * 0.6


def glove(r, big=1.0):
    """A plated fist landing: more weight than ring."""
    return mix(thud(0.32, 180 / big, 52 / big, 0.085) * 1.3, smack(r, 0.06, 350, 3600, 0.013) * 1.1, strike(r, "plate", 235 / big, 0.3, 0.6, 0.3) * 0.6, strike(r, "stone", 180, 0.12, 0.6, 1.4) * 0.4)


@sound("attacks/perihelion", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.14, 170, 760, 0.8, 1.0, 0.6) * 0.8, at(glove(r, r.uniform(0.95, 1.05)), 0.03), at(ignite(r, 0.22, 0.5), 0.035) * 0.6, at(foil(r, 0.12), 0.05) * 0.3), "tight", 0.16)


@sound("champions/perihelion_q")
def swing_in(r):
    # The whole dash is one close pass: nearest at 0.2 s, the hook coming round with it.
    d = 0.7
    kick = mix(thud(0.16, 190, 80, 0.04) * 0.8, ignite(r, 0.3, 0.5) * 0.6)
    return room(r, mix(kick, flyby(r, d, 0.3, 587) * 1.2, at(whoosh(r, 0.2, 300, 1500, 0.6, 1.2), 0.02) * 0.6, at(fire(r, 0.6, 0.7, [(0, 0), (0.1, 1), (0.6, 0)]), 0.05) * 0.6, foil(r, 0.7) * 1.1), "deck")


@sound("champions/perihelion_q_impact", "hit", 2)
def swing_in_hit(r):
    return room(r, mix(glove(r, 1.12), smack(r, 0.08, 800, 7000, 0.012) * 0.5, at(ignite(r, 0.35, 0.9), 0.01) * 0.9, at(fire(r, 0.4, 0.5, [(0, 1), (0.4, 0)], 2.0), 0.03) * 0.5), "deck")


@sound("champions/perihelion_w")
def heat_flare(r):
    # She bows, the back plates clack open one after another and the sun comes out.
    plates = mix(*[at(mix(strike(r, "plate", 300 * 1.19 ** i, 0.3, 0.7, 0.4), thud(0.1, 160, 85, 0.025) * 0.5), 0.03 + 0.035 * i) for i in range(3)])
    d = 1.75
    burn = fire(r, d, 1.5, [(0, 0), (0.12, 1), (0.6, 0.75), (1.2, 0.4), (d, 0)], 1.2) * 1.2
    sun = swell(r, d, [98, 146.8, 220, 277.2], [(0, 0), (0.2, 1), (0.9, 0.5), (d, 0)], 1300) * 0.6
    vent = gas(r, 0.8, 3100, 0.7, [(0, 0), (0.05, 1), (0.8, 0)]) * 0.4
    return room(r, mix(plates, at(ignite(r, 0.6, 1.4), 0.04) * 1.1, at(burn, 0.03), at(sun, 0.03), at(vent, 0.05)), "deck")


@sound("champions/perihelion_e")
def aphelion(r):
    # The slingshot out: the pass played backwards, away into cool air.
    d = 0.8
    away = flyby(r, d, 0.1, 520, 0.38)
    cool = sweep_filter(white(r, 0.9), glide(0.9, 3800, 900), 1.8) * line(0.9, (0, 0), (0.12, 0.9), (0.9, 0))
    heal = shimmer(r, 0.8, [587.3, 880, 1174.7], None, 20) * 0.7
    return room(r, mix(thud(0.22, 200, 80, 0.05) * 0.9, away, at(cool, 0.04) * 0.9, at(heal, 0.12), at(foil(r, 0.5), 0.02) * 0.6), "deck")


@sound("champions/perihelion_r", "ult")
def orbit_lock(r):
    # The left hand latches on (0.07 s), one full turn (0.09 to 0.43 s), and the ring closes.
    latch = mix(strike(r, "iron", 207.7, 0.9, 0.85, 0.7), glove(r, 0.9) * 0.7, smack(r, 0.04, 1000, 8000, 0.008))
    d = 1.6
    # Two passes in a widening orbit: the roar goes round her.
    spin = np.sin(2 * np.pi * np.cumsum(line(d, (0, 2.8), (0.45, 2.4), (d, 1.2))) / SR - 1.2)
    f = 247 * (1 + 0.16 * spin)
    orbit = (lp(tone(f, shape="saw") + tone(f * 1.498, shape="saw", ph=1.0), 1500) * 0.6 + sweep_filter(pink(r, d), 1500 * (1 + 0.6 * spin), 1.6) * 1.8) * (0.62 + 0.38 * spin) * line(d, (0, 0), (0.08, 1), (0.6, 0.85), (d, 0))
    ring = mix(strike(r, "bell", 415.3, 1.7, 0.45, 0.6), strike(r, "bell", 623, 1.4, 0.4, 0.4) * 0.5)
    return room(r, mix(at(latch, 0.065), at(orbit, 0.04), at(ring, 0.43) * 0.65, at(burst(r, 0.4, 130, 55, 0.09), 0.42) * 0.5, at(fire(r, 1.1, 0.4, [(0, 0), (0.2, 1), (1.1, 0)]), 0.1) * 0.6), "hangar", 0.18)


@sound("bodies/perihelion_loop", "loop", 1, True)
def halo_loop(r):
    # The broken halo: a small sun behind her head, and the foil at her hips.
    d = 6.6
    hum = (tone(np.full(n_of(d), 98.0)) + 0.5 * tone(np.full(n_of(d), 147.3))) * slow(r, d, 0.7, 0.2, 0.5) * 0.5
    return mix(fire(r, d, 1.1, None, 0.25) * 0.9, hum, foil(r, d, [(0, 0.3), (d, 0.3)])[:n_of(d)] * 0.10)


@sound("champions/perihelion_fall", "land")
def fall(r):
    # The halo gutters out, she drops to her knees at 0.6 s and pitches over at 1.3 s.
    die = fire(r, 1.0, 1.2, [(0, 1), (0.5, 0.5), (1.0, 0)]) * 0.8
    knees = mix(thud(0.3, 130, 52, 0.08), strike(r, "plate", 205, 0.4, 0.6, 0.4) * 0.7, foil(r, 0.25) * 0.6)
    body = mix(thud(0.45, 112, 42, 0.13) * 1.4, strike(r, "plate", 148, 0.7, 0.7, 0.6) * 0.8, foil(r, 0.5) * 0.7)
    plates = mix(*[at(strike(r, "plate", 340 * 0.85 ** i, 0.25, 0.6, 0.3), 0.07 * i) * (0.5 - 0.1 * i) for i in range(3)])
    return room(r, mix(die * 0.7, at(knees, 0.6) * 0.45, at(body, 1.3), at(plates, 1.38), at(gas(r, 0.7, 1500, 0.8, [(0, 0.8), (0.7, 0)]), 1.3) * 0.3), "deck")
