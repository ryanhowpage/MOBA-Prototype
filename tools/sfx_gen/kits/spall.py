"""Spall: an ore miner with a rifle longer than he is. A drill that runs too
hot, rounds cut from crystal, and rock that comes down after everything."""
from build import sound
from studio import *


def round_(r, f=1650, d=0.35, ring=0.16):
    """The crystal in the shot."""
    return mix(strike(r, "glass", f, d, 1.0, ring, 0.015), strike(r, "ice", f * 0.6, d * 0.6, 0.95, 0.5) * 0.5)


def rifle(r, big=1.0):
    """His signature: a mining charge in a long pipe, and the pipe ringing."""
    pipe = sum(bp(white(r, 0.3), f * 0.94, f * 1.06, 1) * a for f, a in ((215, 1.0), (430, 0.8), (655, 0.6), (1090, 0.4))) * decay(0.3, 0.055 * big, 0.001) * 5.0
    return mix(smack(r, 0.05, 900, 9000, 0.007) * 0.9, smack(r, 0.14, 220, 2600, 0.024 * big), thud(0.3 * big, 195 / big, 56, 0.065 * big) * 0.95, pipe * 0.8)


def bolt(r, f=560):
    """The breech worked: clack, clack."""
    return mix(strike(r, "iron", f, 0.1, 0.9, 0.12), at(mix(strike(r, "iron", f * 1.3, 0.12, 0.9, 0.12), strike(r, "wood", 500, 0.04, 0.9, 0.6)), 0.07))


def dust(r, d=0.4):
    """A puff out of his suit joints."""
    return gas(r, d, 1700, 0.7, [(0, 1), (d, 0)], 0.5) * 0.4


def scree(r, d=0.9, f=420):
    return rubble(r, d, f, [(0, 80), (d * 0.4, 35), (d, 5)])


@sound("attacks/spall", "attack", 3)
def attack(r):
    f = r.uniform(0.95, 1.06)
    return room(r, mix(rifle(r, 0.72), round_(r, 1700 * f, 0.22, 0.08) * 0.5, at(bolt(r, 600 * f), 0.17) * 0.22), "deck", 0.2)


@sound("champions/spall_q")
def crystal_shot(r):
    # Cheek down on the stock for a blink, then the kick that rocks him back.
    fly = mix(whoosh(r, 0.4, 600, 3600, 0.14, 2.0, 0.3), strike(r, "glass", 2100, 0.4, 0.8, 0.15) * 0.3)
    return room(r, mix(rifle(r, 1.15) * 1.1, round_(r, 1320, 0.5, 0.25) * 0.8, at(fly, 0.02) * 0.9, at(dust(r), 0.05), at(bolt(r), 0.33) * 0.3), "hangar", 0.12)


@sound("champions/spall_q_impact", "hit", 2)
def crystal_shot_hit(r):
    # Straight through, and it takes plating with it.
    return room(r, mix(strike(r, "plate", 380, 0.25, 0.95, 0.25), smack(r, 0.05, 700, 8000, 0.009), thud(0.22, 175, 60, 0.055), round_(r, 1500, 0.25, 0.1) * 0.7, scatter(r, 0.35, [(0, 60), (0.35, 6)], lambda q: strike(q, "plate", q.uniform(900, 2200), 0.08, 0.9, 0.12)) * 0.6), "tight")


@sound("champions/spall_w")
def kickback(r):
    # The drill let off into the deck; he rides it back, boots ploughing.
    d = 0.5
    plough = scatter(r, d, [(0, 120), (d, 20)], lambda q: strike(q, "stone", q.uniform(350, 1300), 0.07, 0.9, 0.9), [(0, 1), (d, 0.2)], 0.5) * 0.8
    return room(r, mix(drill(r, 0.16, 26, 1.0, [(0, 1), (0.12, 1), (0.16, 0)]) * 0.7, at(mix(rifle(r, 1.3), burst(r, 0.6, 140, 44, 0.13)), 0.04), at(mix(whoosh(r, 0.4, 260, 1500, 0.2, 1.0, 0.7), plough, dust(r, 0.5)), 0.06), at(ignite(r, 0.3, 0.6), 0.09) * 0.6), "deck")


@sound("champions/spall_e")
def hot_seam(r):
    # The drill spun up past its limit and the seam under him catching.
    d = 1.1
    return room(r, mix(bolt(r, 480) * 0.6, drill(r, d, line(d, (0, 9), (0.4, 31), (d, 26)), 0.6, [(0, 0.3), (0.25, 1), (0.6, 0.6), (d, 0)]) * 1.0, at(mix(ignite(r, 0.45, 1.1), fire(r, 0.9, 0.9, [(0, 1), (0.9, 0)]) * 0.8, thud(0.3, 130, 50, 0.08)), 0.13), at(ice_crack(r, 0.2, 800, 1.2, 7), 0.12) * 0.6), "deck")


@sound("champions/spall_splinter", "hit", 2)
def splinter(r):
    # Full of cracks, the far side lets go: a snap, then shards skating off.
    return room(r, mix(thud(0.12, 210, 90, 0.03) * 0.8, ice_crack(r, 0.12, 1500, 1.1, 5) * 0.9, at(scree(r, 0.4, 1900), 0.04) * 0.7, at(strike(r, "glass", 1760, 0.3, 0.9, 0.18), 0.02) * 0.5), "tight")


@sound("champions/spall_r", "ult")
def mother_lode(r):
    # The charge goes up at 0.07 s; the deck shakes until the vein comes out of it at 0.8 s.
    d = 0.8
    shake = mix(groan(r, d, line(d, (0, 26), (d, 62)), 0.7, [(0, 0.2), (0.75, 1), (d, 0.6)], (120, 290, 640)) * 1.2, lp(pink(r, d), 260, 2) * line(d, (0, 0.1), (0.75, 1), (d, 0.5)) * slow(r, d, 18, 0.4, 1.0) * 2.4)
    grit = scatter(r, d, [(0, 15), (d, 110)], lambda q: strike(q, "stone", q.uniform(420, 1500), 0.08, 0.9, 1.0), [(0, 0.3), (d, 1)], 0.5) * 0.7
    points = scatter(r, d, [(0, 4), (d, 60)], lambda q: strike(q, "glass", q.uniform(900, 2500), 0.1, 0.9, 0.2), [(0, 0.2), (d, 1)], 0.5) * 0.5
    return room(r, mix(bolt(r, 480) * 0.4, at(mix(rifle(r, 1.4) * 1.1, burst(r, 0.7, 140, 42, 0.15), whoosh(r, 0.55, 500, 2600, 0.12, 1.4, 0.4)), 0.06), at(mix(shake, grit, points), 0.08), at(dust(r, 0.5), 0.1)), "hangar", 0.12)


@sound("champions/spall_r_land", "ult_land")
def mother_lode_land(r):
    # The whole vein stands up at once.
    up = mix(*[at(mix(strike(r, "glass", f, 0.8, 0.95, 0.4, 0.02), strike(r, "stone", f * 0.6, 0.3, 0.9, 1.6) * 0.7), t) for f, t in ((370, 0.0), (520, 0.03), (690, 0.07), (930, 0.12))])
    return room(r, mix(burst(r, 1.3, 130, 32, 0.34) * 1.3, smack(r, 0.09, 300, 6500, 0.018), ice_crack(r, 0.25, 620, 1.8, 18), up * 0.7, at(scree(r, 1.4, 360), 0.08) * 1.1, at(shards(r, 1.0, [(0, 80), (1.0, 5)], 1700, None, 0.7, "glass"), 0.05) * 0.6), "hangar", 0.2)


@sound("champions/spall_fall", "land")
def fall(r):
    # He coughs dust, goes flat on his back at 1.0 s, and the long rifle clatters off to the side.
    pipe = lambda f: mix(strike(r, "iron", f, 0.5, 0.9, 0.35), strike(r, "iron", f * 2.6, 0.3, 0.9, 0.15) * 0.4, thud(0.1, 170, 90, 0.025) * 0.6)
    roll = scatter(r, 0.6, [(0, 26), (0.6, 7)], lambda q: strike(q, "iron", q.uniform(300, 420), 0.12, 0.6, 0.15), [(0, 1), (0.6, 0.2)], 0.3) * 0.5
    return room(r, mix(dust(r, 0.4), at(dust(r, 0.3), 0.3) * 0.8, at(pipe(260), 0.82) * 0.7, at(pipe(290), 1.03) * 0.5, at(roll, 1.12) * 0.7, at(mix(burst(r, 0.45, 122, 46, 0.11), strike(r, "plate", 260, 0.3, 0.6, 0.35) * 0.5, cloth(r, 0.3, 1.4)), 0.99), at(mix(dust(r, 0.8), scree(r, 0.7, 520) * 0.6), 1.05), at(round_(r, 1200, 0.5, 0.2), 1.3) * 0.35), "cave", 0.18)
