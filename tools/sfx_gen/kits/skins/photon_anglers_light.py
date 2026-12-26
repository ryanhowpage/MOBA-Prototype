"""Angler's Light (Photon): a creaking boat, dark water, and an accordion that has seen better days."""
from build import sound
from kits.skins._sea import *
from studio import *

## Her tune's notes, a slow waltz in D minor.
TUNE = [587.3, 698.5, 880.0, 1174.7]


def reed(r, notes, d, amp=None, sag=0.0, bright=2600):
    """An accordion: three reeds a note, never quite in tune, and the bellows."""
    x = np.zeros(n_of(d))
    bend = 1 - sag * (tt(d) / d) ** 2
    for f in np.atleast_1d(notes):
        for c in (-0.006, 0.0, 0.007):
            x += tone(np.full(n_of(d), float(f) * (1 + c)) * bend, shape="square", ph=r.uniform(0, 6)) * (0.8 if c else 1.0)
    air = bp(pink(r, d), 300, 1800) * 0.12
    x = lp(x / (3 * len(np.atleast_1d(notes))), bright) + air
    return x * slow(r, d, 5, 0.85, 1.0) * (line(d, *amp) if amp else line(d, (0, 0), (min(0.05, d / 4), 1), (d * 0.7, 0.8), (d, 0))) * 0.7


def boat(r, d, a=44, b=70, amp=None):
    """The rod and the boat under it, taking a strain."""
    return groan(r, d, glide(d, a, b), 0.7, amp or [(0, 0), (d * 0.3, 1), (d, 0)], (260, 560, 1150))


def lantern(r, f, d=0.7):
    """The lamp's glass with water on it: a soft wet ring."""
    t = tt(d)
    return mix(tone(np.full(n_of(d), f)) * (1 + 0.25 * tone(np.full(n_of(d), 6.0))) * decay(d, d * 0.28, 0.006) * 0.5, tone(f * (1 + 0.3 * np.exp(-t / 0.02))) * decay(d, 0.05, 0.002) * 0.5)


def beam(r, d, amp=None):
    """Light burning through water: it boils along the whole way."""
    x = bp(white(r, d), 700, 5200) * slow(r, d, 50, 0.2, 1.0) * 0.8 + bp(pink(r, d), 180, 1000) * slow(r, d, 20, 0.3, 1.0) * 1.3
    return mix(x * (line(d, *amp) if amp else decay(d, d * 0.3, 0.002)), bubbles(r, d, [(0, 60), (d, 14)], 700) * 0.5)


@sound("skins/photon_anglers_light_attack", "attack", 3)
def attack(r):
    return room(r, mix(smack(r, 0.06, 500, 5200, 0.010) * 0.8, thump(0.18, 220, 80, 0.045), beam(r, 0.18) * 0.7, lantern(r, r.choice([880.0, 1174.7]), 0.3) * 0.7, bloop(r, 640, 0.08, 0.9) * 0.5), "deck")


@sound("skins/photon_anglers_light_hit", "hit", 2)
def hit(r):
    return room(r, mix(splash(r, 0.25, 0.5), lantern(r, 1174.7, 0.2) * 0.6, thump(0.12, 200, 90, 0.03) * 0.7), "tight")


@sound("skins/photon_anglers_light_q")
def place_mirror(r):
    # A cast like an angler's: the reel runs out, the float drops in at 0.24 s, and the glass lights.
    reel_ = scatter(r, 0.22, 90, lambda q: strike(q, "wood", q.uniform(1100, 1500), 0.03, 0.9, 0.6), [(0, 1), (0.22, 0.5)], 0.4) * 0.8
    return cut(room(r, mix(whoosh(r, 0.24, 300, 1500, 0.45, 1.3) * 0.8, reel_ * 0.8, at(mix(splash(r, 0.4, 0.7), lantern(r, 587.3, 0.9) * 0.9, at(lantern(r, 880, 0.8), 0.07) * 0.7), 0.24), at(boat(r, 0.4, 60, 90), 0.3) * 0.35), "deck"), 1.05, 0.26)


@sound("skins/photon_anglers_light_w")
def focus(r):
    # Three buttons on the accordion, one after the other, and the chord held on a breath.
    keys = mix(*[at(reed(r, [f], 0.16), 0.08 * i) for i, f in enumerate(TUNE[:3])])
    return cut(room(r, mix(keys, at(reed(r, [293.7, 587.3, 698.5, 880.0], 0.7, [(0, 0), (0.06, 1), (0.4, 0.7), (0.7, 0)]), 0.25) * 1.1, boat(r, 0.3, 80, 50) * 0.35, at(bubbles(r, 0.6, 14, 760), 0.25) * 0.6), "deck"), 1.05, 0.26)


@sound("skins/photon_anglers_light_e")
def lightstep(r):
    # Under here, up there.
    down = mix(splash(r, 0.3, 0.8), bubbles(r, 0.25, 40, 520) * 0.7)
    up_ = mix(splash(r, 0.5, 0.9), lantern(r, 880, 0.7) * 0.7, thump(0.18, 170, 75, 0.05))
    return room(r, mix(down * 0.9, at(whoosh(r, 0.24, 300, 1900, 0.6, 1.4, 0.5), 0.04) * 0.8, at(up_, 0.17), at(reed(r, [587.3, 880.0], 0.22), 0.2) * 0.35), "deck")


@sound("skins/photon_anglers_light_r", "ult")
def laser(r):
    # The bellows are drawn out as the light gathers: loaded by 0.45 s, and held (the beam's own sound is r_land).
    d = 0.8
    f = np.concatenate([glide(0.45, 146.8, 293.7, 1.3), np.full(n_of(d) - n_of(0.45), 293.7)])
    x = sum(tone(f * k * (1 + c), shape="square", ph=c * 900) for k in (1, 1.5, 2) for c in (-0.006, 0.006)) / 6
    draw = lp(x, 2200) * line(d, (0, 0.05), (0.45, 1), (0.6, 0.7), (d, 0)) * 0.9
    lamps = mix(*[at(lantern(r, TUNE[i] / 2, 0.6), 0.01 + 0.11 * i) * (0.5 + 0.1 * i) for i in range(4)])
    return cut(room(r, mix(draw, lamps, boat(r, 0.6, 40, 110, [(0, 0.2), (0.45, 1), (0.6, 0)]) * 0.6, bubbles(r, 0.6, [(0, 10), (0.5, 60), (0.6, 20)], 620) * 0.7), "deck"), 0.95, 0.24)


@sound("skins/photon_anglers_light_r_land", "land")
def laser_fires(r):
    b = 0.95
    shot = mix(smack(r, 0.09, 260, 6000, 0.018) * 1.3, boom(r, 1.1, 120, 36, 0.24) * 1.0, beam(r, b, [(0, 1.3), (0.35, 0.8), (b, 0)]) * 1.3, reed(r, [146.8, 220.0, 293.7, 440.0], b, [(0, 1), (0.35, 0.8), (b, 0)], 0.03, 1900) * 0.8, splash(r, 0.7, 1.2) * 0.5)
    return cut(room(r, shot, "hangar", 0.17), 1.6, 0.35)


@sound("skins/photon_anglers_light_r_impact", "hit", 2)
def laser_hit(r):
    return cut(room(r, mix(splash(r, 0.5, 1.1), beam(r, 0.35) * 0.9, thump(0.3, 150, 52, 0.08), lantern(r, 698.5, 0.3) * 0.5), "deck"), 0.6, 0.15)


@sound("skins/photon_anglers_light_passive_mirror_bounce", "soft", 2)
def bounce(r):
    return room(r, mix(lantern(r, r.choice([880.0, 1174.7]), 0.45), bloop(r, 900, 0.09, 1.2) * 0.7, beam(r, 0.09) * 0.4), "tight")


@sound("skins/photon_anglers_light_fall", "land")
def fall(r):
    # The rod bends down, the coat folds over it, and she is on the deck at 0.92 s; the lamp gives one slow pulse at 1.25 s.
    down = mix(thump(0.34, 125, 50, 0.1), strike(r, "wood", 190, 0.4, 0.6, 2.4) * 0.8, cloth(r, 0.35, 1.4), splash(r, 0.5, 0.9) * 0.6)
    return cut(room(r, mix(boat(r, 0.9, 90, 30, [(0, 0.3), (0.5, 1), (0.9, 0.2)]) * 0.9, at(cloth(r, 0.4, 1.2), 0.45) * 0.9, at(down, 0.92) * 1.1, at(lantern(r, 587.3, 0.7), 1.22) * 0.5), "deck"), 1.7, 0.35)


@sound("skins/photon_anglers_light_death")
def ends(r):
    # Three notes of the waltz; the bellows give out on the last.
    tune = mix(reed(r, [880.0, 293.7], 0.36), at(reed(r, [698.5, 293.7], 0.36), 0.36), at(reed(r, [587.3, 220.0, 293.7], 1.3, [(0, 0), (0.06, 1), (0.6, 0.6), (1.3, 0)], 0.22), 0.72))
    return cut(room(r, mix(tune, at(bubbles(r, 1.1, [(0, 14), (1.1, 5)], 480), 0.7) * 0.6), "deck", 0.22), 2.0, 0.35)
