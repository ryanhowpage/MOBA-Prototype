"""Dragonworks, Regolith's Flagship skin: a mining dragon that grows up. The
hatchling squeaks, the drake growls, the ember dragon roars with fire in its
throat, and the drill turns under all of them.

A plain name is the hatchling's, _2 the drake's and _3 the ember dragon's
(Audio.skin_sound). Core Drill comes at level 6, so its plain name is the drake's."""
from build import sound
from kits._creatures import throat
from studio import *

NAME = "skins/regolith_dragonworks_"
FORMS = (1, 2, 3)


def each(slot, kind="cast", takes=1, forms=FORMS):
    """Registers one sound per form; the first form listed gets the plain name."""
    def add(fn):
        for form in forms:
            name = NAME + slot + ("" if form == forms[0] else "_%d" % form)
            sound(name, kind, takes)(lambda r, form=form: fn(r, form))
        return fn
    return add


def voice(r, form, d, lift=1.0, amp=None):
    """The dragon's own voice, `d` seconds long; `lift` moves its pitch."""
    amp = amp or [(0, 0), (min(0.04, d * 0.15), 1), (d * 0.6, 0.8), (d, 0)]
    if form == 1:
        # A squeak that cracks upward and has only a hint of gravel.
        f = line(d, (0, 430), (d * 0.3, 760), (d * 0.55, 690), (d, 480)) * lift * r.uniform(0.96, 1.05)
        x = throat(r, d, f, [(1000, 1750, 0.9), (2600, 3300, 0.5)], 0.30, 0.18, amp)
        return x + tone(f * 0.5) * 0.12 * line(d, *amp)
    if form == 2:
        # A growl that breaks at the top like a voice that is still changing.
        f = line(d, (0, 120), (d * 0.3, 205), (d * 0.6, 170), (d, 105)) * lift * r.uniform(0.96, 1.05)
        crack = tone(f * 3.02) * bell(d, 0.33, 5.0) * 0.22
        return throat(r, d, f, [(380, 860, 1.0), (1200, 1700, 0.55), (2500, 2700, 0.2)], 0.75, 0.4, amp) + crack
    # A roar: two chests a little apart, breath and fire through it.
    f = line(d, (0, 64), (d * 0.25, 104), (d * 0.6, 88), (d, 54)) * lift * r.uniform(0.97, 1.04)
    big = [(300, 720, 1.0), (850, 1350, 0.75), (2100, 2500, 0.35)]
    return mix(throat(r, d, f, big, 0.95, 0.75, amp), throat(r, d, f * 1.49, big, 0.9, 0.5, amp) * 0.55, fire(r, d, 0.9, amp, 0.8) * 0.45)


def bit(r, form, d, slow_to=None, load=1.0):
    """The drill under every growl: small and quick, then big and heavy."""
    top = {1: 38, 2: 28, 3: 22}[form]
    return drill(r, d, glide(d, top * 0.6, slow_to or top), load, [(0, 0.5), (min(0.08, d * 0.3), 1), (d * 0.75, 0.9), (d, 0)])


def foot(r, form, d=0.5):
    """A clawed foot or a horn meeting rock, as heavy as the dragon is."""
    size = {1: 0.6, 2: 0.85, 3: 1.2}[form]
    return mix(thump(d, 112 / size, 40, 0.12, 1.9) * (0.5 + 0.55 * size), strike(r, "stone", 150 / size, d, 0.85, 1.2), smack(r, 0.06, 500, 5200, 0.011) * 0.8)


def scrape(r, d=0.22):
    """Claws dragged over deck plate: three of them, a hair apart."""
    one = lambda: sweep_filter(white(r, d), glide(d, r.uniform(1500, 2100), r.uniform(2900, 3800)), 5.0) * bell(d, 0.3, 1.6)
    return mix(one(), at(one(), 0.02) * 0.8, at(one(), 0.045) * 0.6) * 0.7


@each("attack", "attack", 3)
def attack(r, form):
    # A bite of the drill with a short snap of voice on it.
    snap = voice(r, form, {1: 0.17, 2: 0.24, 3: 0.32}[form], r.uniform(0.95, 1.12), [(0, 0), (0.02, 1), (0.1, 0.7), ({1: 0.17, 2: 0.24, 3: 0.32}[form], 0)])
    return room(r, mix(bit(r, form, 0.32, 12), at(foot(r, form, 0.28), 0.02) * 0.8, at(snap, 0.015) * {1: 0.9, 2: 1.3, 3: 1.6}[form]), "deck")


@each("q")
def headbutt(r, form):
    # Digs in with its claws, head down, embers rushing past.
    d = 0.8
    wind = whoosh(r, 0.6, 110, 620, 0.4) * 0.8
    burn = fire(r, 0.65, 0.5 + 0.2 * form, [(0, 0), (0.08, 1), (0.65, 0)], 1.0) * (0.2 + 0.15 * form)
    return room(r, mix(scrape(r, 0.16), foot(r, form, 0.3) * 0.5, voice(r, form, 0.55, 1.05) * 1.7, bit(r, form, d) * 0.45, wind, at(burn, 0.03)), "deck")


@each("surface", "land")
def surface(r, form):
    # Up through the deck, horn first.
    horn = strike(r, "stone", 360 - 70 * form, 0.4, 0.95, 0.9)
    return room(r, mix(foot(r, form, 0.45), horn * 0.8, strike(r, "plate", 290 - 20 * form, 0.4, 0.9, 0.5) * 0.85, burst(r, 0.7, 104 - 8 * form, 36, 0.18) * 0.7, at(rubble(r, 0.6, 600), 0.02) * 0.6), "deck")


@each("w")
def stamp(r, form):
    # Rears up and both front feet come down; the claw marks are left hissing.
    d = 0.42
    hiss = gas(r, d, 2600, 0.8, [(0, 0), (0.1, 0.6), (0.34, 1), (d, 0)])
    return room(r, mix(foot(r, form, 0.35), at(foot(r, form, 0.3), 0.05) * 0.8, at(scrape(r, 0.28), 0.06), voice(r, form, 0.3, 0.9), bit(r, form, d) * 0.5, hiss * 0.5), "deck")


@each("blast", "land")
def claw_marks_burn(r, form):
    d = 0.9
    walls = mix(ignite(r, 0.35, 0.7 + 0.2 * form), at(fire(r, d, 0.6 + 0.25 * form, [(0, 1), (0.3, 0.8), (d, 0)], 1.2), 0.03))
    return room(r, mix(burst(r, 0.9, 96 - 6 * form, 32, 0.24), foot(r, form, 0.6), walls * 0.9, at(rubble(r, 0.8, 480), 0.04) * 0.6), "hangar", 0.18)


@each("e")
def scales(r, form):
    # Three rows of scales snap shut from the feet up, each a quick clatter, and the last one locks.
    base = {1: 900, 2: 690, 3: 520}[form]

    def row(k):
        n = 6 - k
        snaps = mix(*[at(mix(strike(r, "plate", base * (1 + 0.18 * k) * r.uniform(0.9, 1.12), 0.16, 0.9, 0.35), smack(r, 0.025, 900, 7000, 0.005) * 0.6) * r.uniform(0.6, 1.0), 0.013 * i) for i in range(n)])
        return mix(snaps, thump(0.14, 190 - 25 * form, 80, 0.04) * 0.7)
    lock = mix(strike(r, "iron", base * 0.45, 0.55, 0.85, 0.5), strike(r, "plate", base * 0.7, 0.4, 0.8, 0.4) * 0.6)
    return room(r, mix(at(row(0), 0.015), at(row(1), 0.13) * 1.05, at(row(2), 0.25) * 1.1, at(lock, 0.36), at(voice(r, form, 0.4, 0.8), 0.05) * 0.4, bit(r, form, 0.7, 9) * 0.3), "deck")


@each("r", "ult", 1, (2, 3))
def dive(r, form):
    # One beat of the wings, and it dives in with a roar, the bit screaming under it.
    d = 1.45
    beat = mix(cloth(r, 0.25, 1.0) * 1.6, whoosh(r, 0.32, 70, 420, 0.4, 0.9, 0.9) * 1.3)
    roar = voice(r, form, 1.1, 1.08, [(0, 0), (0.05, 1), (0.55, 0.9), (1.1, 0)])
    return room(r, mix(beat, roar * 2.0, bit(r, form, d, 10, 1.2) * 0.5, at(foot(r, form, 0.6), 0.2) * 0.9, at(rubble(r, 0.9, 420), 0.22) * 0.6), "hangar", 0.17)


@each("breakout", "ult_land", 1, (2, 3))
def breakout(r, form):
    # The deck goes up in fire around it.
    return room(r, mix(burst(r, 1.0, 88, 31, 0.3) * 1.2, ignite(r, 0.4, 1.0), foot(r, form, 0.5), bit(r, form, 0.3) * 0.8, fire(r, 1.0, 1.1, [(0, 1), (0.4, 0.8), (1.0, 0)], 1.2) * 0.9, rubble(r, 0.8, 480) * 0.5), "hangar", 0.17)


@each("fall", "land")
def fall(r, form):
    # A last breath sinks away, the drill runs down, the body sits at 0.65 s, the wings fold,
    # and one puff of smoke leaves the snout.
    d = 0.75
    sigh = voice(r, form, d, 0.72, [(0, 0), (0.05, 0.9), (0.4, 0.5), (d, 0)])
    down = drill(r, d, glide(d, 24, 4), 0.6, [(0, 0.8), (0.5, 0.5), (d, 0)])
    out = [] if form == 1 else [at(fire(r, 0.5, 0.7, [(0, 1), (0.5, 0)], 0.8), 0.05) * 0.5, at(cloth(r, 0.35, 1.0), 0.9) * 0.9, at(cloth(r, 0.3, 0.8), 1.05) * 0.6]
    puff = sweep_filter(pink(r, 0.45), glide(0.45, 900, 320), 1.0) * line(0.45, (0, 0), (0.05, 1), (0.45, 0)) * 1.6
    return room(r, mix(sigh * (0.55 if form < 3 else 0.35), down * 0.45, at(foot(r, form, 0.7), 0.65) * 1.9, at(rubble(r, 0.7, 460), 0.68) * 0.5, *out, at(puff, 1.45) * 0.6), "deck")
