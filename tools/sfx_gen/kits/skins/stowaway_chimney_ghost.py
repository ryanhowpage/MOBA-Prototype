"""Chimney Ghost (Stowaway): a brush in a flue, bricks, wind over the
chimney's mouth, and a small dry cough."""
from build import sound
from studio import *
from kits.skins._fire_rock import *

ID = "skins/stowaway_chimney_ghost_"


def brush(r, d=0.18, a=900, b=3200):
    """Stiff bristles dragged over brick: many small scrapes, not one hiss."""
    x = sweep_filter(white(r, d), glide(d, a, b), 1.1) * bell(d, 0.4, 1.2) * (0.35 + 0.65 * np.abs(tone(np.full(n_of(d), 47.0)))) * 2.2
    return mix(x, scatter(r, d, 260, lambda q: bp(white(q, 0.012), 1500, 6500) * decay(0.012, 0.003) * 2.0, [(0, 0.4), (d * 0.5, 1), (d, 0.2)], 0.5) * 0.6)


def cough(r, k=1.0):
    """A child's cough with a hundred years of soot in it: a click, then air."""
    d = 0.15
    air = bp(white(r, d), 750 * k, 1900 * k) * 1.6 + bp(white(r, d), 2400 * k, 5200) * 0.7
    voice = bp(tone(glide(d, 390 * k, 265 * k), shape="saw"), 500, 2600) * 0.35
    return mix((air + voice) * decay(d, 0.032, 0.004), smack(r, 0.02, 700, 3500, 0.004) * 0.6)


def flue(r, d, f=150, amp=None):
    """Wind across a chimney pot: hollow, and never quite on the note."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, 3, 0.94, 1.06)
    x = sweep_filter(pink(r, d), f, 9.0) * 1.6 + sweep_filter(pink(r, d), f * 3.02, 10.0) * 1.0 + sweep_filter(pink(r, d), f * 5.0, 9.0) * 0.5
    return x * line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)])) * 1.4


def puff(r, d=0.3, k=1.0):
    """Soot let go of: a soft, dry thump of air."""
    return mix(bp(pink(r, d), 140 * k, 900 * k) * decay(d, 0.07, 0.006) * 2.6, thud(0.12, 150, 70, 0.03) * 0.6)


def brick(r, f=520):
    return mix(strike(r, "stone", f, 0.1, 0.8, 1.3), strike(r, "stone", f * 1.7, 0.06, 0.9, 1.0) * 0.5, thud(0.06, 230, 120, 0.015) * 0.5)


def bricks(r, n, gap, f=460, up=1.03):
    return mix(*[at(brick(r, f * up ** i * r.uniform(0.95, 1.05)), gap * i + r.uniform(0, 0.006)) for i in range(n)])


@sound(ID + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.92, 1.1)
    return room(r, mix(whoosh(r, 0.12, 380, 1700, 0.45, 1.3, 0.3) * 0.6, at(brush(r, 0.13, 1000 * k, 3400 * k), 0.02) * 1.1, at(mix(thud(0.12, 210, 90, 0.03), strike(r, "wood", 420 * k, 0.1, 0.8, 1.0) * 0.6), 0.05)), "tight")


@sound(ID + "q")
def first_sweep(r):
    return room(r, mix(whoosh(r, 0.16, 300, 1500, 0.4, 1.2, 0.4) * 0.7, brush(r, 0.24, 700, 2900) * 1.2, at(puff(r, 0.3), 0.08) * 0.8, at(flue(r, 0.4, 210), 0.05) * 0.5), "deck")


@sound(ID + "q_impact", "hit", 2)
def first_sweep_hit(r):
    k = r.uniform(0.93, 1.08)
    return room(r, mix(thud(0.16, 200, 75, 0.04), brush(r, 0.14, 1100 * k, 2600 * k), strike(r, "wood", 330 * k, 0.12, 0.85, 1.2) * 0.8, at(puff(r, 0.22), 0.01) * 0.6), "tight")


@sound(ID + "passive_second_stab", "hit", 2)
def second_sweep(r):
    # Back up the flue: higher, longer, and something comes loose.
    k = r.uniform(0.94, 1.07)
    return room(r, mix(brush(r, 0.24, 1500 * k, 4300 * k) * 1.2, thud(0.18, 220, 75, 0.045), strike(r, "wood", 440 * k, 0.12, 0.85, 1.2) * 0.7, at(clatter(r, 0.25, 40, 720), 0.08) * 0.6, at(puff(r, 0.25, 1.2), 0.03) * 0.6), "tight")


@sound(ID + "w")
def into_the_flue(r):
    # Up and in, feet first; the damper shuts at 0.25 s, and then a cough from inside.
    lid = mix(strike(r, "iron", 260, 0.3, 0.8, 0.2), strike(r, "plate", 340, 0.2, 0.7, 0.3) * 0.5, thud(0.14, 170, 75, 0.035))
    return room(r, mix(brush(r, 0.2, 2600, 800), suck(r, 0.25, 160, 900) * 0.7, at(clatter(r, 0.2, 45, 620), 0.04) * 0.5, at(lid, 0.25), at(lp(cough(r, 0.95), 2600), 0.55) * 0.8, at(lp(cough(r, 1.02), 2600), 0.7) * 0.5), "deck")


@sound(ID + "e")
def out_of_the_flue(r):
    # Out of the pot by 0.07 s, soot and all.
    return room(r, mix(puff(r, 0.4, 0.9) * 1.3, at(bricks(r, 5, 0.022, 560), 0.01) * 0.7, at(flue(r, 0.45, glide(0.45, 190, 420), [(0, 0.3), (0.08, 1), (0.45, 0)]), 0.03) * 1.1, at(whoosh(r, 0.35, 300, 1600, 0.4, 1.2, 0.5), 0.05), at(brush(r, 0.18, 900, 2800), 0.06) * 0.6), "deck")


@sound(ID + "e_impact", "hit", 2)
def soot_in_the_face(r):
    # A faceful of soot: a flat puff, and nothing more to say.
    return room(r, mix(puff(r, 0.3, 1.1) * 1.4, thud(0.2, 190, 65, 0.05), brush(r, 0.16, 1700, 600), at(lp(cough(r, r.uniform(0.7, 0.78)), 1500), 0.12) * 0.7), "tight")


@sound(ID + "r", "ult")
def every_chimney(r):
    # A ring of brick is laid at a run, the last one tapped home at 0.4 s; then the wind finds the pots, and something laughs in soot.
    n = 14
    laid = mix(*[at(brick(r, 380 * 1.035 ** i), 0.03 + 0.027 * i) * (0.6 + 0.03 * i) for i in range(n)])
    home = mix(stone(r, 190, 1.1), thud(0.3, 140, 50, 0.08), strike(r, "iron", 300, 0.4, 0.7, 0.2) * 0.4)
    pots = mix(*[at(flue(r, 1.1, f, [(0, 0), (0.25, 1), (0.7, 0.7), (1.1, 0)]), 0.3 + 0.12 * i) for i, f in enumerate((147.0, 175.0, 208.0))])
    return room(r, mix(brush(r, 0.35, 600, 2600) * 0.8, laid, at(home, 0.41) * 1.2, pots * 1.0, at(fire(r, 0.9, 0.5, [(0, 0), (0.3, 0.7), (0.9, 0)]), 0.4) * 0.5, at(cough(r, 0.9), 1.02) * 0.6, at(cough(r, 0.98), 1.17) * 0.4), "deck", 0.18)


@sound(ID + "r_impact", "hit", 2)
def burst_from_the_stack(r):
    k = r.uniform(0.94, 1.07)
    return room(r, mix(burst(r, 0.4, 135, 48, 0.09), bricks(r, 5, 0.025, 430 * k) * 0.9, puff(r, 0.3) * 1.0, at(brush(r, 0.18, 1000 * k, 3000 * k), 0.02) * 0.9), "deck")


@sound(ID + "passive", "soft")
def riding_along(r):
    # In the dark, holding a cough.
    return room(r, mix(flue(r, 0.6, 165) * 0.9, lp(brush(r, 0.25, 700, 1500), 2200) * 0.6, at(lp(cough(r, 1.05), 1800), 0.3) * 0.7), "tight")


@sound(ID + "passive_exit", "soft")
def climbs_out(r):
    return room(r, mix(puff(r, 0.25, 1.2), bricks(r, 3, 0.05, 620) * 0.7, at(brush(r, 0.16, 1200, 3000), 0.05) * 0.8), "tight")


@sound(ID + "passive_hop", "soft")
def next_chimney(r):
    # Down one flue, up the next.
    return room(r, mix(brush(r, 0.16, 2800, 900), at(flue(r, 0.3, glide(0.3, 170, 330)), 0.08) * 1.0, at(brick(r, 540), 0.24), at(brush(r, 0.14, 900, 2600), 0.25) * 0.7), "tight")


@sound(ID + "passive_crit", "soft")
def deep_sweep(r):
    return room(r, mix(thud(0.2, 200, 62, 0.055) * 1.1, brush(r, 0.22, 1300, 4600) * 1.1, strike(r, "iron", 480, 0.25, 0.9, 0.18) * 0.6, at(clatter(r, 0.3, 55, 800), 0.04) * 0.6), "tight")


@sound(ID + "passive_mark", "soft")
def chalked_brick(r):
    # Three bricks go round the one she wants, and a cough close by.
    return room(r, mix(bricks(r, 3, 0.09, 470, 1.08), at(flue(r, 0.5, 156), 0.15) * 0.8, at(cough(r, 1.1), 0.38) * 0.5), "tight")


@sound(ID + "passive_burst", "land")
def chimney_bursts(r):
    # The stack goes over from the inside.
    return room(r, mix(burst(r, 0.6, 130, 44, 0.13), puff(r, 0.45, 0.8) * 1.3, at(clatter(r, 0.62, [(0, 75), (0.62, 8)], 480, [(0, 1.2), (0.62, 0.3)]), 0.02) * 1.2, at(flue(r, 0.5, glide(0.5, 180, 380), [(0, 0.2), (0.1, 1), (0.5, 0)]), 0.03) * 0.8), "deck")


@sound(ID + "fall", "land")
def fall(r):
    # A cough, a shrug, and she drops straight down into soot by 0.88 s; the hat lands on top at 1.15 s, and the last ember goes out at 1.45 s.
    heap = mix(puff(r, 0.6, 0.7) * 1.8, thud(0.35, 130, 48, 0.09), brush(r, 0.3, 1600, 500) * 0.6)
    hat = mix(strike(r, "wood", 210, 0.16, 0.35, 1.4), thud(0.12, 170, 80, 0.03))
    return room(r, mix(at(cough(r, 1.0), 0.06) * 0.7, at(cough(r, 0.94), 0.24) * 0.6, at(flue(r, 0.42, glide(0.42, 300, 140)), 0.5) * 0.6, at(heap, 0.88) * 1.4, at(hat, 1.15) * 0.8, at(strike(r, "wood", 250, 0.1, 0.3, 1.2), 1.24) * 0.3, at(gas(r, 0.3, 3400, 0.9, [(0, 0.8), (0.3, 0)]), 1.43) * 0.3), "deck")
