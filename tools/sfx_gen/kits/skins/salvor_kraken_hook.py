"""Kraken Hook (Salvor): suckers, wet chain, and something very big a long way down."""
from build import sound
from kits.skins._sea import *
from studio import *


def sucker(r, f=420.0):
    """One sucker letting go."""
    return mix(bloop(r, f, 0.05, 1.8), smack(r, 0.025, 500, 3500, 0.004) * 0.5)


def suckers(r, d, rate=22, amp=None, f=430):
    return scatter(r, d, rate, lambda q: sucker(q, f * q.uniform(0.6, 1.8)), amp, 0.6) * 0.9


def slither(r, d, amp=None):
    """Wet hide over the deck."""
    return bp(pink(r, d), 220, 1500) * slow(r, d, 20, 0.15, 1.0) * (line(d, *amp) if amp else bell(d, 0.5, 1.0)) * 1.8


def beast(r, d, a=38, b=62, amp=None):
    """It, down there: a throat as wide as a hold, heard through the floor."""
    f = glide(d, a, b) * slow(r, d, 7, 0.96, 1.04)
    x = drive(tone(f, shape="saw") * (0.6 + 0.4 * tone(f * 0.5)), 2.0)
    x = bp(x, 90, 260) * 1.3 + bp(x, 300, 620) * 1.0 + bp(x, 800, 1500) * 0.5 + lp(pink(r, d), 300) * 0.5
    return x * (line(d, *amp) if amp else bell(d, 0.4, 0.9)) * 0.8


def grab(r, size=1.0):
    """An arm slapping round something and taking hold."""
    return mix(smack(r, 0.09, 260 / size, 2800, 0.02), thump(0.3, 132 / size, 50, 0.09) * 1.1, *[at(sucker(r, r.uniform(280, 640)), 0.03 + 0.03 * i) * 0.5 for i in range(5)])


def brass(r, f=300):
    return mix(strike(r, "bell", f, 0.5, 0.9, 0.12, 0.002) * 0.6, strike(r, "iron", f * 0.8, 0.4, 0.9, 0.3) * 0.6)


@sound("skins/salvor_kraken_hook_attack", "attack", 3)
def attack(r):
    return cut(room(r, mix(whoosh(r, 0.17, 180, 820, 0.8, 1.2, 0.6) * 0.7, slither(r, 0.12) * 0.4, at(mix(grab(r, 0.9) * 0.8, brass(r, 320 * r.uniform(0.94, 1.06)) * 0.6), 0.035)), "deck"), 0.55, 0.14)


@sound("skins/salvor_kraken_hook_q")
def tow_line(r):
    # The arm lashes out from 0.05 s with the chain running after it, then hauls twice.
    haul = lambda: mix(slither(r, 0.22) * 0.6, chain(r, 0.2, 30, 1500, 1.3) * 0.4, beast(r, 0.24, 60, 84) * 0.4)
    return cut(room(r, mix(splash(r, 0.3, 0.7) * 0.5, whoosh(r, 0.4, 220, 1250, 0.35, 1.2) * 0.9, at(slither(r, 0.36, [(0, 0.5), (0.25, 1), (0.36, 0.2)]), 0.04) * 0.8, at(chain(r, 0.36, [(0, 70), (0.36, 30)], 1700, 1.1), 0.05) * 0.5, at(haul(), 0.45), at(haul(), 0.68) * 0.8), "deck"), 1.0, 0.25)


@sound("skins/salvor_kraken_hook_q_impact", "hit", 2)
def tow_line_hit(r):
    return cut(room(r, mix(grab(r, 1.0), brass(r, 270) * 0.6, splash(r, 0.35, 0.8) * 0.5, at(suckers(r, 0.3, 30, [(0, 1), (0.3, 0.2)]), 0.08) * 0.7), "deck"), 0.55, 0.14)


@sound("skins/salvor_kraken_hook_w")
def hull_patch(r):
    # Arm after arm folds over him and pulls the brass tight.
    folds = mix(*[at(grab(r, 0.8), t) * a for t, a in ((0.06, 0.9), (0.2, 0.65), (0.33, 0.6), (0.47, 0.5))])
    plates = mix(*[at(brass(r, f), t) * 0.4 for f, t in ((247, 0.09), (294, 0.24), (330, 0.38), (220, 0.56))])
    return cut(room(r, mix(folds, plates, slither(r, 0.65) * 0.7, at(beast(r, 0.5, 52, 40), 0.2) * 0.4), "deck"), 1.0, 0.25)


@sound("skins/salvor_kraken_hook_e")
def magclamp(r):
    # He stamps, and under the floor something hears: up it comes until 0.25 s.
    rise = mix(beast(r, 0.3, 36, 88, [(0, 0.1), (0.26, 1), (0.3, 0)]), bubbles(r, 0.27, [(0, 30), (0.27, 90)], 380, [(0, 0.3), (0.27, 1)]) * 0.9)
    return room(r, mix(at(mix(thump(0.3, 140, 48, 0.09), smack(r, 0.05, 300, 2500, 0.012) * 0.6), 0.06), rise * 1.0, slither(r, 0.27, [(0, 0.2), (0.27, 1)]) * 0.6), "deck")


@sound("skins/salvor_kraken_hook_e_land", "land")
def magclamp_land(r):
    arms = mix(*[at(grab(r, r.uniform(0.8, 1.3)), 0.009 * i) * 0.36 for i in range(8)])
    return cut(room(r, mix(arms, thump(0.5, 138, 40, 0.13) * 1.1, splash(r, 0.7, 1.4) * 0.8, at(suckers(r, 0.5, [(0, 40), (0.5, 10)], [(0, 1), (0.5, 0.3)]), 0.12) * 0.7, at(beast(r, 0.6, 60, 40), 0.08) * 0.5), "deck", 0.2), 0.9, 0.23)


@sound("skins/salvor_kraken_hook_r_charge")
def reel_in_charge(r):
    # The full 1.5 s of holding it: arms creep out over the floor and the thing below draws its breath.
    d = 1.5
    return cut(room(r, mix(beast(r, d, 30, 84, [(0, 0.15), (1.2, 1), (1.48, 1), (d, 0.5)]) * 1.1, slither(r, d, [(0, 0.4), (d, 1)]) * 0.7, suckers(r, d, [(0, 8), (d, 34)], [(0, 0.5), (d, 1)]) * 0.7, chain(r, d, [(0, 10), (d, 32)], 1500, 1.3, [(0, 0.4), (d, 0.9)]) * 0.4,
                       bubbles(r, d, [(0, 8), (d, 40)], 360) * 0.5), "deck"), 1.6, 0.35)


@sound("skins/salvor_kraken_hook_r", "ult")
def reel_in(r):
    # Every arm comes home at once, and at 0.38 s they are all here. Then it says something.
    pull = mix(wash(r, 0.5, [(0, 0.3), (0.38, 1), (0.5, 0)], 200, 1700, 0.75) * 1.0, slither(r, 0.42, [(0, 0.5), (0.4, 1), (0.42, 0)]) * 0.9, chain(r, 0.42, 70, 1500, 1.3, [(0, 0.5), (0.42, 1)]) * 0.5)
    here = mix(boom(r, 1.1, 118, 34, 0.24), splash(r, 1.0, 1.8) * 1.0, *[at(grab(r, r.uniform(0.8, 1.4)), 0.012 * i) * 0.32 for i in range(8)])
    roar = beast(r, 1.5, 74, 34, [(0, 0), (0.12, 1), (0.8, 0.7), (1.5, 0)])
    return cut(room(r, mix(smack(r, 0.06, 400, 4000, 0.012), pull, at(here, 0.38) * 1.1, at(roar, 0.42) * 1.2, at(suckers(r, 0.9, [(0, 40), (0.9, 5)], [(0, 1), (0.9, 0.2)]), 0.5) * 0.7), "hangar", 0.2), 2.0, 0.35)


@sound("skins/salvor_kraken_hook_passive_slow_target", "soft", 2)
def heavy_haul(r):
    return room(r, mix(grab(r, 0.75) * 0.8, slither(r, 0.3, [(0, 1), (0.3, 0)]) * 0.6, at(suckers(r, 0.3, 26, [(0, 1), (0.3, 0.3)]), 0.05) * 0.7), "tight")


@sound("skins/salvor_kraken_hook_fall", "land")
def fall(r):
    # He lands on his back at 1.12 s, the hook just before; his last arm drops at 1.47 s.
    down = mix(thump(0.42, 118, 42, 0.12), smack(r, 0.06, 250, 2400, 0.015) * 0.7, splash(r, 0.6, 1.1) * 0.7)
    return cut(room(r, mix(slither(r, 1.1, [(0, 0.3), (0.7, 1), (1.1, 0.3)]) * 0.7, beast(r, 1.0, 66, 36) * 0.5, at(brass(r, 235), 0.96) * 0.8, at(chain(r, 0.6, [(0, 40), (0.6, 5)], 1500, 1.3, [(0, 1), (0.6, 0.2)]), 1.0) * 0.4, at(down, 1.12) * 1.1, at(smack(r, 0.08, 200, 1500, 0.02), 1.47) * 0.45), "deck"), 1.85, 0.3)


@sound("skins/salvor_kraken_hook_death")
def ends(r):
    # One arm at a time lets go. What is below sighs and sinks.
    lets = mix(*[at(mix(sucker(r, 620 - 60 * i), sucker(r, 420 - 30 * i) * 0.7, thump(0.12, 150, 80, 0.03) * 0.5), 0.12 + 0.24 * i) * (1.0 - 0.08 * i) for i in range(6)])
    return cut(room(r, mix(lets * 0.9, at(beast(r, 1.5, 52, 24, [(0, 0), (0.4, 1), (1.5, 0)]), 0.3) * 0.8, bubbles(r, 1.6, [(0, 14), (1.6, 6)], 340) * 0.6), "deck", 0.22), 1.7, 0.35)
