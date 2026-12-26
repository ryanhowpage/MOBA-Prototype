"""Photon: light through lenses. Glass that sings when it is lit, and a rifle that cracks the air."""
from build import sound
from studio import *

GLASS = [880.0, 1108.7, 1318.5, 1760.0]  # her lenses, always these four notes


def lens(r, f=880.0, d=0.8, soft=0.012):
    """A wine glass sung by light: it opens softly and rings on."""
    x = sum(tone(np.full(n_of(d), f * k)) * g for k, g in ((1, 1.0), (1.003, 0.6), (2.32, 0.35), (4.25, 0.12)))
    return mix(x * decay(d, d * 0.3, soft) * 0.4, strike(r, "glass", f, d, 0.6, 0.35) * 0.5)


def click(r, f=2100):
    """A focus ring's detent."""
    return mix(strike(r, "steel", f, 0.04, 0.9, 0.06), strike(r, "wood", f * 0.4, 0.04, 0.8, 0.6) * 0.6)


def burn(r, d, amp=None):
    """Air scorched along a beam: a torn, crackling hiss."""
    x = bp(white(r, d), 1100, 8500) * slow(r, d, 60, 0.3, 1.0) + bp(pink(r, d), 250, 1200) * slow(r, d, 24, 0.3, 1.0) * 1.2
    return x * line(d, *(amp or [(0, 1), (d * 0.25, 0.4), (d, 0)])) * 1.3


def crack(r, size=1.0):
    """The air snapping as the light goes through it."""
    return mix(bp(white(r, 0.05), 1200, 13000) * decay(0.05, 0.005 * size, 0.0002) * 3.2, smack(r, 0.08, 280, 3200, 0.014 * size) * 0.9, thump(0.2 * size, 230, 70, 0.045 * size) * 0.9)


def draw_in(r, d, power=2.0):
    """Light gathering into the glass."""
    x = sweep_filter(white(r, d), glide(d, 700, 5200, 1.4), 3.0) + 0.6 * sweep_filter(pink(r, d), glide(d, 200, 1400, 1.4), 1.4)
    return x * (tt(d) / d) ** power * 1.6


@sound("attacks/photon", "attack", 3)
def attack(r):
    return room(r, mix(crack(r, 0.85), burn(r, 0.16) * 0.7, lens(r, r.choice([1318.5, 1760.0]), 0.3, 0.002) * 0.6), "deck")


@sound("attacks/hit_photon", "hit", 2)
def hit(r):
    return room(r, mix(burn(r, 0.12) * 0.8, strike(r, "glass", 1318, 0.2, 0.9, 0.2) * 0.8, thump(0.12, 210, 90, 0.03)), "tight")


@sound("champions/photon_q")
def place_mirror(r):
    # An underhand toss at 0.05 s; shards fly together into the pane, which starts to sing.
    fly = scatter(r, 0.2, [(0, 50), (0.2, 140)], lambda q: strike(q, "glass", q.uniform(1500, 4200), 0.07, 0.8, 0.12), [(0, 0.3), (0.2, 1)], 0.4) * 0.5
    pane = mix(strike(r, "plate", 420, 0.3, 0.6, 0.3) * 0.7, lens(r, 880, 1.0), at(lens(r, 1318.5, 0.9), 0.06) * 0.7, thump(0.16, 190, 90, 0.05) * 0.7)
    return room(r, mix(whoosh(r, 0.22, 260, 1200, 0.4) * 0.8, at(fly, 0.05), at(pane, 0.24)), "deck")


@sound("champions/photon_w")
def focus(r):
    # Three lens rings close down on her at 0, 0.08 and 0.16 s, each a click and a clearer note.
    rings = mix(*[at(mix(click(r, 1700 + 300 * i) * 0.9, lens(r, GLASS[i], 0.8) * 0.8), 0.01 + 0.08 * i) for i in range(3)])
    return room(r, mix(rings, draw_in(r, 0.26) * 0.8, at(mix(lens(r, 1760, 1.0), burn(r, 0.3) * 0.35, click(r, 900)), 0.26) * 0.9, thump(0.2, 170, 80, 0.06) * 0.5), "deck")


@sound("champions/photon_e")
def lightstep(r):
    # She folds into a column of light, and steps out of a mirror.
    fold = mix(*[at(lens(r, f, 0.25, 0.004) * 0.6, 0.03 * i) for i, f in enumerate(GLASS)])
    return room(r, mix(draw_in(r, 0.12, 1.0) * 1.0, fold, at(mix(crack(r, 0.9) * 0.9, whoosh(r, 0.3, 700, 3400, 0.12, 1.8, 0.4) * 0.8), 0.1), at(mix(lens(r, 1108.7, 0.9), shards(r, 0.4, [(0, 60), (0.4, 6)], 2600, None, 0.7, "glass") * 0.6, thump(0.18, 170, 75, 0.05) * 0.8), 0.17)), "deck")


@sound("champions/photon_r", "ult")
def laser(r):
    # Four rings close on the muzzle while the light is drawn in. The beam has its own sound (photon_r_land),
    # because Quick Charge fires it at 0.5 s instead of 0.8 s: the load is up by 0.45 s and then holds.
    d = 0.8
    rings = mix(*[at(mix(click(r, 1500 + 250 * i), lens(r, GLASS[i] / 2, 0.7)) * (0.5 + 0.12 * i), 0.01 + 0.11 * i) for i in range(4)])
    f = np.concatenate([glide(0.45, 110, 440, 1.5), np.full(n_of(d) - n_of(0.45), 440.0)])
    load = lp(tone(f, shape="saw") + tone(f * 1.006, shape="saw"), 1800) * line(d, (0, 0.05), (0.45, 1), (0.6, 0.6), (d, 0)) * 0.35
    return room(r, mix(rings, draw_in(r, 0.5, 2.0), load), "deck")


@sound("champions/photon_r_land", "land")
def laser_fires(r):
    b = 0.85
    beam = mix(burn(r, b, [(0, 1), (0.35, 0.8), (b, 0)]) * 1.2, lp(tone(np.full(n_of(b), 110.0), shape="saw") + tone(np.full(n_of(b), 165.4), shape="saw"), 1500) * line(b, (0, 1), (0.35, 0.7), (b, 0)) * 0.45)
    shot = mix(crack(r, 1.7) * 1.3, boom(r, 1.1, 125, 36, 0.24) * 1.1, beam, lens(r, 880, 1.4, 0.002) * 0.6, lens(r, 1318.5, 1.2, 0.002) * 0.4)
    return room(r, shot, "hangar", 0.17)


@sound("champions/photon_r_impact", "hit", 2)
def laser_hit(r):
    return room(r, mix(burn(r, 0.4) * 1.1, crack(r, 1.2) * 0.8, shards(r, 0.45, [(0, 90), (0.45, 6)], 2200, None, 0.7, "glass") * 0.7, thump(0.3, 150, 52, 0.08)), "deck")


@sound("champions/photon_passive_mirror_bounce", "soft", 2)
def bounce(r):
    return room(r, mix(lens(r, r.choice([1318.5, 1760.0]), 0.5, 0.001) * 1.0, strike(r, "glass", 2637, 0.2, 1.0, 0.2) * 0.4, burn(r, 0.09) * 0.5), "tight")


@sound("champions/photon_fall", "land")
def fall(r):
    # The lamp dies, she falls on her side at 1.0 s, the rifle's glass barrel cracks and two hand mirrors drop after it.
    d = 0.8
    dim = sum(tone(glide(d, f, f * 0.7, 1.6)) for f in (880.0, 1318.5)) * line(d, (0, 0.6), (d, 0)) * 0.2
    rifle = mix(strike(r, "plate", 300, 0.5, 0.8, 0.5), strike(r, "glass", 1046, 0.5, 1.0, 0.5) * 0.8, thump(0.3, 140, 55, 0.09), shards(r, 0.7, [(0, 110), (0.7, 5)], 2300, None, 0.8, "glass") * 0.8)
    pair = mix(*[at(mix(strike(r, "glass", 1480 + 280 * i, 0.4, 0.8, 0.4), strike(r, "plate", 620, 0.2, 0.7, 0.3) * 0.5), 1.17 + 0.13 * i) * (0.5 - 0.1 * i) for i in range(2)])
    return room(r, mix(dim, at(cloth(r, 0.3, 0.6), 0.4) * 0.6, at(rifle, 1.0), pair), "deck")
