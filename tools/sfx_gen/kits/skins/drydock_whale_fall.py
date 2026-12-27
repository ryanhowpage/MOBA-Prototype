"""Whale Fall (Drydock): a whale that still sings, and the long creak of deep water on bone."""
from build import sound
from kits.skins._sea import *
from studio import *


def whale(r, d, pts, amp=None, buzz=0.35):
    """A humpback's call: a gliding moan with a cry on top of it."""
    f = line(d, *pts) * (1 + 0.010 * tone(np.full(n_of(d), 5.2)))
    x = tone(f) + 0.55 * tone(f * 2) + 0.35 * tone(f * 3) + 0.18 * tone(f * 4) + buzz * lp(tone(f * 0.5, shape="saw"), 900)
    return lp(x, 1900) * (line(d, *amp) if amp else bell(d, 0.4, 0.8)) * 0.5


def press(r, d, a=22, b=44, amp=None):
    """The weight of the sea on something hollow: a long slow creak."""
    return groan(r, d, glide(d, a, b), 0.9, amp or [(0, 0), (d * 0.35, 1), (d, 0)], (150, 360, 840))


def bone(r, f=240, d=0.35):
    """A rib knocked: hollow, between wood and stone."""
    return mix(strike(r, "wood", f, d, 0.7, 2.8), strike(r, "stone", f * 1.6, d * 0.6, 0.8, 2.0) * 0.6, tone(np.full(n_of(d), f * 0.98)) * decay(d, 0.09, 0.002) * 0.4)


@sound("skins/drydock_whale_fall_attack", "attack", 3)
def attack(r):
    return cut(room(r, mix(whoosh(r, 0.16, 120, 600, 0.8, 1.0, 0.8) * 0.6, at(mix(bone(r, r.uniform(150, 185), 0.35), thump(0.26, 140, 50, 0.08), bubbles(r, 0.25, 22, 480) * 0.5), 0.035)), "deck"), 0.58, 0.14)


@sound("skins/drydock_whale_fall_q")
def bolt_gun(r):
    # A cough from the blowhole, and the lantern fish is away at 0.045 s with a call trailing it.
    puff = mix(smack(r, 0.08, 250, 4200, 0.018), thump(0.32, 190, 54, 0.09) * 1.2, gas(r, 0.35, 1500, 0.7, [(0, 1), (0.35, 0)]) * 0.5)
    return room(r, mix(at(puff, 0.03), at(whale(r, 0.5, [(0, 320), (0.12, 620), (0.5, 380)], [(0, 0), (0.05, 1), (0.5, 0)]), 0.04) * 0.9, at(bubbles(r, 0.5, [(0, 40), (0.5, 8)], 640), 0.06) * 0.8), "deck")


@sound("skins/drydock_whale_fall_q_impact", "hit", 2)
def bolt_hit(r):
    return cut(room(r, mix(splash(r, 0.4, 0.9), bone(r, 210, 0.3) * 0.8, thump(0.26, 160, 55, 0.08), at(shimmer(r, 0.4, [880, 1174.7, 1318.5], None, 30), 0.03) * 0.8), "deck"), 0.65, 0.16)


@sound("skins/drydock_whale_fall_w")
def scaffold_wall(r):
    # Ribs come up one after the other, each a note higher, and lock at 0.4 s under a long creak.
    ribs = mix(*[at(bone(r, 150 * 1.13 ** i, 0.3), 0.04 + 0.06 * i) * (0.55 + 0.06 * i) for i in range(6)])
    shut = mix(bone(r, 118, 0.6), thump(0.35, 130, 48, 0.1), splash(r, 0.5, 1.0) * 0.4)
    return cut(room(r, mix(ribs, press(r, 1.0, 26, 60) * 1.0, at(shut, 0.4) * 1.2, at(whale(r, 0.8, [(0, 210), (0.3, 260), (0.8, 180)]), 0.35) * 0.5, bubbles(r, 0.6, 18, 460) * 0.5), "cave", 0.18), 1.4, 0.35)


@sound("skins/drydock_whale_fall_e")
def tow_clamp(r):
    # The jaw opens with a crack and he goes after it, all that water moving out of the way.
    crack = mix(bone(r, 300, 0.2), smack(r, 0.05, 400, 4000, 0.012))
    return room(r, mix(crack, at(wash(r, 0.5, [(0, 0.2), (0.3, 1), (0.5, 0)], 180, 1500, 0.65), 0.03) * 1.1, whale(r, 0.5, [(0, 150), (0.4, 300), (0.5, 280)], [(0, 0.2), (0.35, 1), (0.5, 0)]) * 0.8, press(r, 0.45, 40, 100) * 0.6), "deck")


@sound("skins/drydock_whale_fall_e_land", "land")
def tow_clamp_land(r):
    # The rib cage bites shut.
    bite = mix(*[at(bone(r, 200 * r.uniform(0.8, 1.35), 0.35), 0.007 * i) * 0.4 for i in range(9)])
    return room(r, mix(bite, thump(0.5, 138, 42, 0.13) * 1.2, smack(r, 0.06, 500, 5000, 0.012), splash(r, 0.6, 1.2) * 0.6, at(press(r, 0.7, 70, 30), 0.1) * 0.8), "deck", 0.2)


@sound("skins/drydock_whale_fall_r", "ult")
def dry_dock(r):
    # It calls once from far down, the ring of ribs stands up at 0.5 s, and a second whale answers it.
    first = whale(r, 1.0, [(0, 130), (0.35, 330), (0.7, 290), (1.0, 170)], [(0, 0), (0.25, 1), (0.8, 0.8), (1.0, 0)])
    answer = whale(r, 1.3, [(0, 440), (0.3, 660), (0.55, 523), (1.3, 392)], [(0, 0), (0.2, 0.9), (0.7, 0.6), (1.3, 0)], 0.1)
    ribs = mix(*[at(bone(r, 120 * 1.11 ** i, 0.35), 0.06 + 0.055 * i) * (0.35 + 0.05 * i) for i in range(8)])
    stand = mix(bone(r, 98, 0.8), boom(r, 1.0, 100, 34, 0.26), splash(r, 0.8, 1.5) * 0.7)
    return cut(room(r, mix(first * 1.1, ribs, press(r, 1.4, 20, 46) * 0.8, at(stand, 0.5) * 1.0, at(answer, 0.72) * 0.75, at(bubbles(r, 1.3, [(0, 24), (1.3, 6)], 560), 0.5) * 0.7), "cave", 0.26), 2.3, 0.35)


@sound("skins/drydock_whale_fall_fall", "land")
def fall(r):
    # One rib cage lands at 0.7 s, the other at 0.87 s, the skull last, at 1.12 s, on its chin.
    ribs = mix(*[at(bone(r, r.uniform(170, 330), 0.25), (0.7 if i < 4 else 0.87) + 0.035 * (i % 4)) * 0.6 for i in range(7)])
    down = mix(bone(r, 95, 0.6), boom(r, 0.8, 108, 38, 0.2), bp(pink(r, 0.6), 200, 1500) * decay(0.6, 0.18, 0.01) * 0.9)
    return cut(room(r, mix(press(r, 1.15, 58, 18, [(0, 0.4), (0.6, 1), (1.15, 0.2)]) * 1.0, ribs, at(down, 1.12) * 1.1, at(bubbles(r, 0.7, [(0, 26), (0.7, 5)], 420), 1.15) * 0.6), "cave", 0.2), 1.9, 0.35)


@sound("skins/drydock_whale_fall_death")
def ends(r):
    # The last song goes down and down.
    d = 1.9
    return cut(room(r, mix(whale(r, d, [(0, 392), (0.4, 440), (1.0, 262), (d, 98)], [(0, 0), (0.2, 1), (1.0, 0.8), (d, 0)]) * 1.1, bubbles(r, 1.6, [(0, 16), (1.6, 4)], 500) * 0.6, at(shimmer(r, 0.8, [784, 1046.5, 1174.7]), 1.0) * 0.4), "cave", 0.28), 2.2, 0.35)
