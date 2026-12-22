"""Wane: the starry night itself. Tears of dark that breathe in, and small
silver stars that ring as they fall."""
from build import sound
from studio import *

STARS = [1568.0, 1864.7, 2349.3, 2793.8]


def star(r, f=1864.7, d=0.9, ring=0.3):
    """Her signature: a silver star."""
    return mix(strike(r, "glass", f, d, 0.35, ring, 0.004), strike(r, "steel", f * 0.5, d, 0.3, ring * 0.5, 0.004) * 0.35)


def night(r, d, f=360, amp=None):
    """Dark with a sky behind it: a long hollow breath over a low chord."""
    air = sweep_filter(pink(r, d), f * slow(r, d, 4, 0.6, 1.6), 2.0) * 1.6 + sweep_filter(pink(r, d), f * 2.7 * slow(r, d, 5, 0.7, 1.4), 5.0) * 0.9
    low = sum(tone(np.full(n_of(d), q) * slow(r, d, 2, 0.99, 1.01)) * a for q, a in ((116.5, 0.4), (174.6, 0.35), (277.2, 0.2)))
    return (air + low * 0.6) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def rip(r, d=0.25, lo=500, hi=2600):
    """The night opening: soft cloth torn slowly."""
    x = bp(white(r, d), lo, hi) * slow(r, d, 90, 0.0, 1.0) ** 2 * 2.2
    return x * line(d, (0, 0), (d * 0.3, 1), (d, 0.1))


def twinkle(r, d, rate=16, amp=None):
    return scatter(r, d, rate, lambda q: star(q, float(q.choice(STARS)), 0.45, 0.15), amp or [(0, 1), (d, 0.2)], 0.4) * 0.5


@sound("attacks/wane", "attack", 3)
def attack(r):
    return room(r, mix(rip(r, 0.1, 700, 3000) * 0.8, night(r, 0.3, 700, [(0, 1), (0.1, 0.6), (0.3, 0)]) * 0.9, star(r, r.choice(STARS[:3]), 0.35, 0.12) * 0.5, thud(0.14, 180, 85, 0.035) * 0.7), "tight")


@sound("champions/wane_q")
def lightless_bolt(r):
    # The raised hand chops down and a dead star goes, dragging the light after it.
    d = 0.8
    return room(r, mix(rip(r, 0.14, 500, 3200) * 1.1, thud(0.35, 150, 46, 0.1) * 1.1, at(night(r, d, line(d, (0, 900), (d, 280)), [(0, 1), (0.25, 0.6), (d, 0)]), 0.02) * 1.3, whoosh(r, 0.4, 260, 1400, 0.2, 1.3, 0.6) * 0.7, at(star(r, 1864.7, 0.7, 0.2), 0.02) * 0.4), "cave", 0.18)


@sound("champions/wane_q_impact", "hit", 2)
def lightless_bolt_hit(r):
    # It goes out in their chest, and the dark cracks away from it.
    return room(r, mix(thud(0.35, 165, 48, 0.09), smack(r, 0.05, 400, 4000, 0.011), rip(r, 0.3, 500, 3000) * 0.9, suck(r, 0.1, 300, 2500, 1.0) * 0.4, twinkle(r, 0.3, 28) * 0.7), "deck")


@sound("champions/wane_w")
def shade_pool(r):
    # The halo drops to the floor and the deck opens on the sky at 0.25 s.
    d = 1.15
    return room(r, mix(star(r, 1174.7, 0.8, 0.3) * 0.5, whoosh(r, 0.25, 900, 300, 0.4, 1.4, 0.4) * 0.6, at(mix(thud(0.5, 115, 40, 0.14), rip(r, 0.4, 260, 1700) * 1.2, night(r, d, line(d, (0, 240), (0.3, 520), (d, 260)), [(0, 0.3), (0.2, 1), (0.7, 0.5), (d, 0)]) * 1.4, at(twinkle(r, 0.5, 14), 0.1) * 0.5), 0.24)), "cave", 0.14)


@sound("champions/wane_e")
def starfall_step(r):
    # Through a door in the night, and one star lets go high above where she stood.
    falling = mix(tone(glide(0.95, 2637, 1396.9, 1.4)) * line(0.95, (0, 0), (0.2, 0.10), (0.9, 0.34), (0.95, 0)), sweep_filter(white(r, 0.95), glide(0.95, 5200, 1500), 3.0) * line(0.95, (0, 0), (0.9, 0.6), (0.95, 0)))
    return room(r, mix(rip(r, 0.18, 600, 3600), suck(r, 0.09, 300, 2600, 1.0) * 0.6, at(night(r, 0.5, 620, [(0, 1), (0.5, 0)]), 0.05) * 1.1, thud(0.18, 150, 70, 0.045) * 0.7, twinkle(r, 0.3, 24) * 0.6, at(falling, 0.05) * 0.8), "deck")


@sound("champions/wane_e_land", "land")
def starfall_land(r):
    return room(r, mix(burst(r, 0.7, 140, 44, 0.16), mix(*[star(r, f, 1.1, 0.4) for f in (1174.7, 1568, 2349.3)]) * 0.5, strike(r, "glass", 700, 0.4, 0.95, 0.3) * 0.6, shards(r, 0.7, [(0, 110), (0.7, 6)], 2300, None, 0.7, "glass") * 0.8, rip(r, 0.35, 400, 2600) * 0.8, night(r, 0.8, 400, [(0, 1), (0.8, 0)]) * 0.7), "cave", 0.18)


@sound("champions/wane_r", "ult")
def nightfall(r):
    # Both arms sweep down and every light goes out: a long fall, then stars.
    d = 2.3
    curtain = mix(night(r, d, line(d, (0, 1100), (0.55, 260), (d, 200)), [(0, 0.2), (0.35, 1), (1.4, 0.7), (d, 0)]) * 1.6, tone(line(d, (0, 233), (0.6, 58.3), (d, 55))) * line(d, (0, 0), (0.1, 0.4), (0.8, 0.5), (d, 0)))
    out = mix(*[at(strike(r, "plate", f, 0.12, 0.8, 0.2), t) for f, t in ((900, 0.08), (760, 0.17), (620, 0.25), (500, 0.32))])  # the deck lamps cutting out, one by one
    return room(r, mix(rip(r, 0.4, 260, 2600) * 1.1, curtain, out * 0.45, at(burst(r, 0.8, 100, 34, 0.2), 0.36) * 0.7, *[at(star(r, f, 1.1, 0.4), t) * 0.75 for f, t in ((2349.3, 0.55), (1864.7, 0.74), (1568, 0.98), (1174.7, 1.28), (932.3, 1.62))]), "hangar", 0.24)


@sound("champions/wane_passive", "soft")
def night_looks_back(r):
    # An eye opens over whoever didn't see her.
    return room(r, mix(suck(r, 0.05, 300, 2200, 1.0) * 0.8, at(mix(star(r, 1396.9, 0.7, 0.3) * 0.8, star(r, 1480, 0.7, 0.3) * 0.6, rip(r, 0.2, 700, 3000) * 0.6, night(r, 0.5, 520, [(0, 1), (0.5, 0)]) * 0.7), 0.04)), "deck", 0.2)


@sound("champions/wane_fall", "land")
def fall(r):
    # Knees at 0.55 s, the halo rings on the deck, and she slumps at 1.35 s as the stars go out.
    return room(r, mix(night(r, 1.8, line(1.8, (0, 600), (1.8, 220)), [(0, 0.5), (0.6, 1), (1.8, 0)]) * 0.9, at(mix(thud(0.3, 130, 56, 0.08), cloth(r, 0.35, 0.9)), 0.55), at(mix(star(r, 1174.7, 0.9, 0.4), at(star(r, 1174.7, 0.5, 0.2), 0.16) * 0.5, at(star(r, 1174.7, 0.4, 0.15), 0.26) * 0.3), 0.78) * 0.7,
                       at(mix(thud(0.35, 112, 46, 0.1), cloth(r, 0.4, 1.3) * 1.2), 1.34), at(twinkle(r, 0.6, 9, [(0, 1), (0.6, 0.2)]), 1.4) * 0.4), "cave", 0.14)
