"""Pickle King (Goobler): a jar lid popping, a trumpet and a wet crunch. The
lid pops whenever he calls the Pickler. The cart has a kazoo of a trumpet, the
king a herald, and the Jar Kingdom two of them in harmony."""
from build import sound
from kits.skins._court import flag, horn
from kits.skins._sea import bubbles, splash
from kits.skins._weather import done
from kits.skins._wild import squelch
from studio import *

ID = "skins/goobler_pickle_king_"
## The fanfare: G, C, E and the top G.
FAN = [392.0, 523.3, 659.3, 784.0]


def pop(r, f=1.0, d=0.22):
    """The lid: a tin button, the seal letting go, and the glass ringing after."""
    seal = tone(glide(0.07, 240 * f, 760 * f)) * decay(0.07, 0.024, 0.002) * 1.1
    tin = mix(strike(r, "plate", 980 * f, 0.12, 0.9, 0.16), smack(r, 0.03, 900, 7000, 0.005) * 0.8)
    return mix(tin * 0.8, at(seal, 0.012), at(gas(r, 0.1, 3600, 0.8, [(0, 1), (0.1, 0)]), 0.02) * 0.4, at(strike(r, "glass", 1320 * f, d, 0.5, 0.18, 0.003), 0.01) * 0.4)


def crunch(r, d=0.2, f=1.0):
    """Teeth going through a very good pickle: crisp first, wet right behind."""
    crisp = scatter(r, d, [(0, 190), (d * 0.4, 90), (d, 20)], lambda q: mix(bp(white(q, 0.014), q.uniform(900, 2200) * f, q.uniform(3500, 8000)) * decay(0.014, 0.0025, 0.0002) * 2.4, strike(q, "wood", q.uniform(500, 1300) * f, 0.03, 0.9, 0.5) * 0.7), [(0, 1), (d, 0.3)], 0.5)
    return mix(crisp, at(squelch(r, 0.13, 460 * f), 0.03) * 0.9, thud(0.12, 210 * f, 90, 0.03) * 0.5)


def brass(r, notes, gap=0.09, d=0.12, last=0.35, form=1):
    """The trumpet: pinched and silly on the cart, open and royal later."""
    out = []
    for i, f in enumerate(notes):
        k = last if i == len(notes) - 1 else d
        x = horn(r, k, f, 1500 + 900 * form, [(0, 0), (0.018, 1), (k * 0.7, 0.8), (k, 0)], 0.3)
        if form == 1:
            x = bp(x, 650, 2600) * 1.7
        if form == 3:
            x = mix(x, horn(r, k, f * 0.75, 3000, None, 0.2) * 0.7, horn(r, k, f * 0.5, 2200, None, 0.2) * 0.5)
        out.append(at(x, gap * i))
    return mix(*out)


@sound(ID + "attack", "attack", 3)
def attack(r):
    # A flick of brine off the scepter, and a bite.
    return done(r, mix(whoosh(r, 0.14, 400, 1900, 0.4) * 0.7, crunch(r, 0.14, r.uniform(0.94, 1.08)), smack(r, 0.04, 400, 4000, 0.008) * 0.5), 0.3, "tight")


def _charge(r, form):
    # The lid pops, a note, and at 0.25 s the Pickler goes over the brine.
    go = mix(whoosh(r, 0.42, 300, 1700, 0.45), splash(r, 0.45, 0.8 + 0.1 * form) * 0.9, thud(0.25, 145, 52, 0.07), at(crunch(r, 0.16), 0.02) * 0.6)
    return mix(pop(r), at(brass(r, FAN[1:3], 0.08, 0.08, 0.2, form), 0.04) * 0.5, at(go, 0.25))


@sound(ID + "q")
def intercept(r):
    return done(r, _charge(r, 1), 0.8)


@sound(ID + "q_3")
def intercept_guard(r):
    # The giant guard goes: glass, boots and brine.
    return done(r, mix(_charge(r, 3), at(mix(strike(r, "glass", 520, 0.5, 0.8, 0.3) * 0.5, burst(r, 0.5, 130, 46, 0.12) * 0.7), 0.25)), 0.95)


def _flare(r, form):
    d = 0.95
    fizz = mix(bubbles(r, d, [(0, 60), (0.3, 40), (d, 10)], 620), hp(white(r, d), 3500) * line(d, (0, 0), (0.05, 0.4), (d, 0)))
    pops = mix(*[at(mix(pop(r, 0.85 + 0.12 * i, 0.15), splash(r, 0.25, 0.7) * 0.7), 0.02 + 0.11 * i) * (1 - 0.1 * i) for i in range(3 + form)])
    return mix(pops, fizz * 0.9, splash(r, 0.8, 1.0 + 0.2 * form) * 0.7)


@sound(ID + "w")
def brine_burst(r):
    return done(r, _flare(r, 1), 1.0)


@sound(ID + "w_2")
def brine_burst_royal(r):
    return done(r, mix(_flare(r, 2), at(brass(r, [FAN[0], FAN[2]], 0.1, 0.1, 0.3, 2), 0.05) * 0.45), 1.1)


@sound(ID + "e")
def docking(r):
    # Back in the jar: it plops in, and the lid is screwed on in three turns.
    turns = mix(*[at(mix(strike(r, "plate", 620 + 70 * i, 0.12, 0.7, 0.2), bp(pink(r, 0.08), 900, 3800) * bell(0.08, 0.4) * 1.0, strike(r, "glass", 900 + 110 * i, 0.2, 0.5, 0.15) * 0.4), 0.26 + 0.1 * i) for i in range(3)])
    return done(r, mix(whoosh(r, 0.22, 500, 1600, 0.6) * 0.6, brass(r, [FAN[2], FAN[0]], 0.09, 0.09, 0.16, 1) * 0.4, at(splash(r, 0.4, 0.8), 0.18), at(bubbles(r, 0.4, 26, 520), 0.22) * 0.7, turns, at(pop(r, 0.7), 0.56) * 0.6), 0.85)


def _giant(r, form):
    # The jar fizzes up for 0.4 s, the lid goes, and the biggest pickle in the kingdom stands up.
    shake = mix(bubbles(r, 0.4, [(0, 15), (0.4, 80)], 520), suck(r, 0.4, 140, 1300, 1.8) * 0.6, strike(r, "glass", 700, 0.3, 0.5, 0.2) * 0.3)
    out = mix(pop(r, 0.6, 0.4) * 1.3, burst(r, 0.9, 110, 36, 0.24), splash(r, 0.9, 1.5 + 0.15 * form), at(crunch(r, 0.3, 0.75), 0.05) * 0.9)
    return mix(shake, at(out, 0.4), at(brass(r, FAN, 0.11, 0.12, 0.6, form), 0.5) * (0.6 + 0.08 * form))


@sound(ID + "r", "ult")
def dill_giant(r):
    return done(r, _giant(r, 1), 1.75, "hangar", 0.12, 0.35)


@sound(ID + "r_2", "ult")
def dill_giant_royal(r):
    return done(r, mix(_giant(r, 2), at(flag(r, 0.35), 0.45) * 0.6), 1.8, "hangar", 0.14, 0.35)


@sound(ID + "r_3", "ult")
def dill_giant_kingdom(r):
    # Both heralds, the drums and every bell in the jar.
    bells = mix(*[at(strike(r, "bell", f, 0.8, 0.6, 0.2, 0.004), 0.95 + 0.09 * i) * 0.35 for i, f in enumerate((784.0, 1046.5, 1318.5, 1568.0))])
    boots = mix(*[at(thud(0.25, 150, 54, 0.07), 0.5 + 0.22 * i) * 0.6 for i in range(3)])
    return done(r, mix(_giant(r, 3), bells, boots), 2.15, "hangar", 0.18, 0.45)


@sound(ID + "passive", "soft")
def royal_mark(r):
    # Two notes from the herald: that one.
    return done(r, mix(pop(r, 1.1, 0.15) * 0.7, at(brass(r, [FAN[1], FAN[3]], 0.08, 0.08, 0.18, 2), 0.03)), 0.42, "tight")


@sound(ID + "passive_bonus_damage", "soft")
def royal_bite(r):
    # The jaws come together at 0.12 s.
    return done(r, mix(whoosh(r, 0.14, 400, 1700, 0.9) * 0.6, at(mix(crunch(r, 0.24, 0.85) * 1.2, thud(0.22, 170, 58, 0.06)), 0.12)), 0.48)


@sound(ID + "fall", "land")
def fall(r):
    # The fanfare slides down with the crown (0.27 s), two grabs at it miss, it
    # falls at 0.74 and he goes flat at 0.88. He jiggles, and the crown rolls
    # until 1.49 and lies down at 1.60.
    sad = mix(*[at(horn(r, k, glide(k, f, f * 0.93), 1800, None, 0.35), t) for t, k, f in ((0.0, 0.24, 523.3), (0.25, 0.22, 466.2), (0.48, 0.32, 392.0))])
    grabs = mix(*[at(mix(cloth(r, 0.12, 0.3), whoosh(r, 0.1, 600, 1800, 0.5)), t) * 0.4 for t in (0.36, 0.56)])
    ring = lambda i, f=1500: strike(r, "steel", f + 30 * i, 0.2, 0.7, 0.2, 0.004)
    flat = mix(thud(0.4, 125, 46, 0.11) * 1.5, splash(r, 0.5, 1.1), crunch(r, 0.24, 0.75), smack(r, 0.08, 250, 3000, 0.018))
    jiggle = mix(*[at(squelch(r, 0.1, 440 + 50 * (i % 2)), 1.02 + 0.095 * i) * (0.5 * 0.8 ** i) for i in range(5)])
    rolls = mix(*[at(ring(i), t) * (0.45 * 0.93 ** i) for i, t in enumerate(0.9 + 0.59 * (np.arange(8) / 7.0) ** 0.8)])
    lies = mix(*[at(ring(i, 1350), 1.52 + t) * (0.5 * 0.75 ** i) for i, t in enumerate((0.0, 0.035, 0.06, 0.08))])
    return done(r, mix(sad * 0.5, grabs, at(ring(0, 1400), 0.74) * 0.5, at(flat, 0.88) * 1.2, jiggle, rolls, lies), 1.95)
