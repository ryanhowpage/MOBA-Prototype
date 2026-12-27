"""Nutcracker, Broadside's Deep Space skin: a wooden jaw that clacks for every
shot, a key winding in her back, a snare drum, and one celesta note for each
fifth shell."""
from build import sound
from kits.skins._clockwork import sproing, tick, wind
from kits.skins._midnight import snare
from studio import *

NAME = "skins/broadside_nutcracker_"
# Each fifth shell plays the next note of the tune (one take for each).
TUNE = (1568.0, 1864.7)


def clack(r, f=520, size=1.0):
    """Her jaw: two blocks of hard wood shut on a nut."""
    return mix(strike(r, "wood", f / size, 0.16, 0.95, 1.2), strike(r, "wood", f * 1.62 / size, 0.08, 0.95, 0.8) * 0.6, smack(r, 0.03, 700, 6500, 0.005) * 0.9, thud(0.16, 210 / size, 90 / size, 0.035) * 0.7)


def crack(r, size=1.0):
    """The nut itself: the shell gives, and its halves rattle on the deck."""
    split = mix(smack(r, 0.05, 900, 8000, 0.008), at(smack(r, 0.04, 1200, 7000, 0.006), 0.018) * 0.7, strike(r, "wood", 830 / size, 0.07, 1.0, 0.6) * 0.6)
    halves = mix(*[at(strike(r, "wood", r.uniform(640, 1050) / size, 0.07, 0.8, 0.8), t) * a for t, a in ((0.11, 0.35), (0.17, 0.25), (0.21, 0.18))])
    return mix(split, halves)


def celesta(r, f, d=0.9):
    """A steel plate over a wooden box, struck with felt: round, and gone soon."""
    body = tone(np.full(n_of(d), f)) * decay(d, d * 0.30, 0.002) + tone(np.full(n_of(d), f * 4.0)) * decay(d, 0.05, 0.001) * 0.16
    return ease_out(mix(body * 0.8, strike(r, "wood", f * 0.4, 0.05, 0.4, 0.5) * 0.15), 0.3)


def roll(r, d, amp):
    """The guard's drum, sticks closing up."""
    hits = int(d / 0.042)
    xs, ys = [p[0] for p in amp], [p[1] for p in amp]
    return mix(*[at(snare(r, r.uniform(0.75, 1.0) * float(np.interp(d * i / hits, xs, ys))), d * i / hits + r.uniform(0, 0.004)) for i in range(hits)])


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # The clack is the shot. A walnut whirs off, and the key gives one tooth.
    return cut(room(r, mix(clack(r, 480, 1.1), at(whoosh(r, 0.15, 500, 1500, 0.4) * 0.4, 0.02), at(tick(r, 1900), 0.17) * 0.35), "tight"), 0.36, 0.08)


@sound(NAME + "hit", "hit", 2)
def hit(r):
    return cut(room(r, mix(crack(r) * 0.9, thud(0.16, 190, 85, 0.035) * 0.7), "tight"), 0.32, 0.08)


@sound(NAME + "shell", "hit", 2)
def shell(r):
    # The nut cracks open and sparks spill out.
    return cut(room(r, mix(crack(r, 1.1), thud(0.3, 160, 66, 0.06) * 0.9, at(shimmer(r, 0.3, [2093, 2637, 3136], [(0, 0.8), (0.3, 0)], 40, "bell"), 0.03) * 0.3), "deck", 0.14), 0.45, 0.12)


@sound(NAME + "last_shell", "land", 2)
def last_shell(r):
    # The big one, and a note of the celesta over it.
    f = TUNE[int(r.integers(0, 2))]
    return cut(room(r, mix(clack(r, 300, 1.5), at(crack(r, 1.5), 0.05) * 1.1, burst(r, 0.8, 120, 40, 0.18) * 0.9, at(celesta(r, f, 1.0), 0.09) * 0.75, at(celesta(r, f * 0.5, 0.8), 0.09) * 0.3), "hangar", 0.16), 0.99, 0.33)


@sound(NAME + "reload", "soft")
def reload(r):
    # 1.5 s: the key winds her up again, and the jaw is set at 1.3.
    return cut(room(r, mix(wind(r, 1.15, (7, 17), 1300) * 0.7, at(clack(r, 600, 0.9), 1.3) * 0.6), "deck", 0.1), 1.5, 0.08)


@sound(NAME + "loaded", "soft")
def loaded(r):
    # Five nuts drop in, up a scale of wood.
    return cut(room(r, mix(*[at(strike(r, "wood", 620 * 1.12 ** i, 0.12, 0.8, 1.4), 0.04 * i) * (0.6 + 0.1 * i) for i in range(5)], at(tick(r, 2200), 0.22) * 0.5), "tight"), 0.42, 0.1)


@sound(NAME + "q")
def both_sides(r):
    # Two taps of the drum, then toy guns on both sides at once: a clack and a pop each.
    gun = lambda size: mix(clack(r, 360, size), thud(0.35, 170 / size, 58, 0.08), smack(r, 0.08, 350, 5200, 0.016) * 0.9)
    return cut(room(r, mix(snare(r, 0.5) * 0.6, at(gun(1.0), 0.045), at(gun(1.15), 0.085) * 0.9, at(whoosh(r, 0.35, 1500, 420, 0.2) * 0.5, 0.07), at(crack(r), 0.34) * 0.35), "hangar", 0.16), 0.85, 0.25)


@sound(NAME + "w")
def fresh_rack(r):
    # Three hard turns of the key, and the spring takes hold.
    turns = mix(*[at(wind(r, 0.13, (32, 44), 1350 + 160 * i), 0.15 * i) for i in range(3)])
    return cut(room(r, mix(turns, at(sproing(r, 230, 0.35, True), 0.44) * 0.45, at(clack(r, 560, 0.95), 0.46), *[at(celesta(r, f, 0.35), 0.48 + 0.045 * i) * 0.28 for i, f in enumerate((1174.7, 1396.9, 1760.0))]), "deck"), 0.95, 0.25)


@sound(NAME + "e")
def hard_to_port(r):
    # Stiff wooden boots plane along the deck: a long shaving comes off, two nuts drop in.
    plane = sweep_filter(white(r, 0.30), glide(0.30, 1300, 3000), 1.8) * line(0.30, (0, 0.3), (0.05, 1), (0.24, 0.8), (0.30, 0)) * slow(r, 0.30, 50, 0.4, 1.0)
    return cut(room(r, mix(clack(r, 260, 1.2) * 0.8, plane * 1.1, at(clack(r, 300, 1.1), 0.27) * 0.9, at(strike(r, "wood", 700, 0.1, 0.8, 1.4), 0.33) * 0.5, at(strike(r, "wood", 790, 0.1, 0.8, 1.4), 0.40) * 0.5), "deck"), 0.6, 0.12)


@sound(NAME + "r", "ult")
def rolling_barrage(r):
    # Heels together, the drum rolls the guard up, and a small march on the celesta.
    heels = mix(clack(r, 250, 1.4), at(clack(r, 280, 1.3), 0.09) * 0.8)
    march = mix(*[at(celesta(r, f, 0.5), t) for f, t in ((783.99, 0.30), (783.99, 0.42), (1046.5, 0.54), (1318.5, 0.72), (1568.0, 0.90))])
    return cut(room(r, mix(heels, thud(0.5, 120, 44, 0.12) * 0.7, at(roll(r, 1.0, [(0, 0.35), (0.75, 1), (1.0, 0.5)]), 0.12) * 0.8, march * 0.55, at(snare(r, 1.0), 1.14)), "hangar", 0.18), 1.55, 0.35)


@sound(NAME + "row", "land", 2)
def row(r):
    # Five nuts crack in a line, and five soldiers stand to at once.
    cracks = mix(*[at(crack(r, r.uniform(0.95, 1.3)), 0.022 * i) * r.uniform(0.6, 0.85) for i in range(5)])
    stand = mix(*[at(clack(r, r.uniform(380, 460), 1.0), 0.15 + r.uniform(0, 0.018)) for _ in range(4)]) * 0.45
    return cut(room(r, mix(cracks, burst(r, 0.6, 125, 42, 0.15), smack(r, 0.09, 280, 5600, 0.016), stand, at(snare(r, 0.8), 0.16) * 0.6), "hangar", 0.15), 0.74, 0.24)


@sound(NAME + "ceasefire", "soft")
def ceasefire(r):
    # The spring is let down.
    return cut(room(r, mix(sproing(r, 200, 0.4) * 0.5, clack(r, 420, 1.0) * 0.6), "deck"), 0.5, 0.15)


@sound(NAME + "fall", "land")
def fall(r):
    # The key runs out by 0.3 s, she lands like a plank at 1.14 s, the jaw clacks once, and a walnut hops away.
    nut = lambda f: strike(r, "wood", f, 0.07, 0.8, 0.8)
    plank = mix(strike(r, "wood", 165, 0.3, 0.9, 2.4), thud(0.3, 130, 48, 0.08), smack(r, 0.05, 350, 4200, 0.01) * 0.6)
    return cut(room(r, mix(wind(r, 0.3, (24, 9), 1250) * 0.6, at(clack(r, 560, 0.9), 0.27) * 0.5, at(whoosh(r, 0.6, 200, 700, 0.85), 0.5) * 0.4, at(plank, 1.13), at(clack(r, 480), 1.21) * 0.8, at(nut(900), 1.38) * 0.5, at(nut(960), 1.53) * 0.35), "deck"), 1.66, 0.12)
