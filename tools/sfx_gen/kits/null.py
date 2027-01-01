"""Null: the void opened like a door, used like a blade, and shut. Things are
torn, pulled in, and stop dead; what is left is a very low hum."""
from build import sound
from studio import *


def tear(r, d=0.22, lo=700, hi=5200, up=True):
    """Its signature: the air itself ripped along a seam."""
    f = glide(d, lo, hi) if up else glide(d, hi, lo)
    fib = np.sign(tone(slow(r, d, 30, 90, 260))) * 0.5 + 0.5
    x = sweep_filter(white(r, d), f, 1.3) * (0.25 + 0.75 * fib * slow(r, d, 70, 0.1, 1.0)) * 2.4
    return x * line(d, (0, 0.2), (d * 0.15, 1), (d * 0.8, 0.8), (d, 0))


def void(r, d, f=55, amp=None):
    """Behind the door: nothing, and it is loud. Two low notes a half step apart."""
    x = tone(np.full(n_of(d), float(f))) + 0.8 * tone(np.full(n_of(d), f * 1.06)) + 0.5 * tone(np.full(n_of(d), f * 4.02)) * slow(r, d, 7, 0.2, 1.0) + 0.35 * tone(np.full(n_of(d), f * 5.67)) * slow(r, d, 6, 0.2, 1.0)
    return drive(x * 0.5 + bp(pink(r, d), 200, 700) * slow(r, d, 12, 0.1, 1.0) * 0.9, 1.6) * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


def blade(r, f=620, d=0.5, ring=0.25):
    """A long, dull edge: it rings wrong."""
    return mix(strike(r, "plate", f, d, 0.95, ring), strike(r, "steel", f * 2.13, d, 0.95, ring * 0.7, 0.02) * 0.7)


def shut(r, big=1.0):
    """The door closing: pulled in and gone."""
    d = 0.14 * big
    return mix(suck(r, d, 220, 3400, 1.6), at(mix(thud(0.3 * big, 150 / big, 42, 0.07 * big) * 1.1, bp(white(r, 0.03), 300, 4000) * decay(0.03, 0.005) * 1.6), d))


def splinters(r, d=0.4):
    return shards(r, d, [(0, 90), (d, 8)], 1500, None, 0.4, "glass") * 0.7


@sound("attacks/null", "attack", 3)
def attack(r):
    f = r.uniform(0.93, 1.08)
    return room(r, mix(whoosh(r, 0.1, 500 * f, 3400 * f, 0.6, 1.6, 0.3) * 0.9, at(mix(blade(r, 640 * f, 0.18, 0.09) * 0.8, thud(0.18, 175, 66, 0.045), tear(r, 0.09, 1200, 5200) * 0.7), 0.025)), "tight")


@sound("champions/null_q")
def blink(r):
    # A door cut in the air, a point, and it stands on the other side.
    return room(r, mix(tear(r, 0.09, 900, 6000), at(shut(r, 0.6), 0.03) * 1.0, at(tear(r, 0.16, 800, 4600, False), 0.13) * 0.9, at(void(r, 0.45, 65, [(0, 1), (0.45, 0)]), 0.12) * 0.8, at(splinters(r, 0.3), 0.14) * 0.6), "deck")


@sound("champions/null_w")
def void_edge(r):
    # The blade is drawn out long before the visor, and the dark comes with it.
    d = 0.9
    return room(r, mix(at(blade(r, 520, 0.9, 0.5), 0.02) * 0.8, tear(r, 0.3, 500, 4800) * 0.9, whoosh(r, 0.28, 400, 2600, 0.6, 1.4, 0.4) * 0.6, at(void(r, d, 73, [(0, 0.3), (0.15, 1), (d, 0)]), 0.05) * 0.9), "deck")


@sound("champions/null_w_impact", "hit", 2)
def void_edge_hit(r):
    # Through, and the wound stays open a moment before it closes.
    return room(r, mix(smack(r, 0.06, 500, 7500, 0.011) * 1.1, blade(r, 560, 0.3, 0.15) * 0.8, thud(0.3, 165, 48, 0.08) * 1.1, at(tear(r, 0.28, 600, 3600), 0.02), at(shut(r, 0.7), 0.24) * 0.6), "deck")


@sound("champions/null_mark", "soft")
def void_edge_mark(r):
    # An eye opens over whoever was cut: a small tear, and the hum behind it.
    return room(r, mix(tear(r, 0.1, 1600, 5200) * 0.7, at(void(r, 0.5, 98, [(0, 0), (0.06, 1), (0.5, 0)]), 0.04) * 0.8, at(strike(r, "glass", 980, 0.3, 1.0, 0.25), 0.05) * 0.35), "tight")


@sound("champions/null_door")
def void_edge_door(r):
    # The marked one falls, and what is behind them stays open.
    return room(r, mix(shut(r, 0.9) * 0.7, at(tear(r, 0.35, 350, 2600), 0.1), at(void(r, 1.1, 61, [(0, 0), (0.2, 1), (1.1, 0)]), 0.1)), "deck")


@sound("champions/null_follow")
def void_edge_follow(r):
    # Through that door, blade first.
    return room(r, mix(suck(r, 0.12, 300, 4200, 1.2) * 0.8, at(mix(tear(r, 0.2, 700, 6800) * 1.1, blade(r, 780, 0.5, 0.25) * 0.8, thud(0.3, 170, 50, 0.07)), 0.1), at(splinters(r, 0.35), 0.14) * 0.6, at(void(r, 0.5, 73, [(0, 1), (0.5, 0)]), 0.12) * 0.7), "deck")


@sound("champions/null_e")
def void_cut(r):
    # One low backhand, and a seam torn open down the middle of it.
    return room(r, mix(whoosh(r, 0.24, 280, 2400, 0.3, 1.3, 0.6) * 1.0, blade(r, 700, 0.3, 0.12) * 0.5, at(tear(r, 0.26, 700, 6200), 0.04) * 1.2, at(thud(0.28, 150, 48, 0.07), 0.05), at(void(r, 0.5, 82, [(0, 1), (0.5, 0)]), 0.06) * 0.7), "deck")


@sound("champions/null_e_band", "hit")
def void_cut_band(r):
    # Whoever stood on the seam: the deepest bite.
    return room(r, mix(smack(r, 0.05, 900, 9000, 0.008) * 1.1, blade(r, 880, 0.22, 0.12), tear(r, 0.14, 1500, 7000) * 0.9, thud(0.2, 190, 62, 0.05)), "tight")


@sound("champions/null_r", "ult")
def event_void(r):
    # A coiled dip and one long thrust, with everything pulled along behind it.
    d = 0.9
    return room(r, mix(suck(r, 0.07, 400, 3600, 1.0) * 0.8, at(mix(tear(r, 0.3, 500, 7000) * 1.2, blade(r, 520, 0.6, 0.3) * 0.7, burst(r, 0.7, 140, 40, 0.16), whoosh(r, 0.4, 350, 3000, 0.2, 1.1, 0.5)), 0.05), void(r, d, 55, [(0, 0), (0.08, 1), (d, 0)]) * 1.0), "hangar", 0.12)


@sound("champions/null_r_land", "land")
def event_void_land(r):
    # The hole opens under the blow and takes the ground around it.
    return room(r, mix(smack(r, 0.08, 300, 5000, 0.016), burst(r, 0.8, 125, 36, 0.2) * 1.1, at(tear(r, 0.4, 400, 2800, False), 0.02), at(suck(r, 0.42, 160, 1900, 1.6), 0.06) * 0.8, splinters(r, 0.5), at(void(r, 0.8, 49, [(0, 1), (0.8, 0)]), 0.05) * 0.8), "deck")


@sound("champions/null_r_recast", "ult")
def event_void_again(r):
    d = 0.6
    return room(r, mix(tear(r, 0.22, 800, 7600) * 1.2, blade(r, 620, 0.4, 0.2) * 0.8, burst(r, 0.5, 155, 46, 0.12), whoosh(r, 0.3, 450, 3400, 0.2, 1.2, 0.4) * 0.9, void(r, d, 65, [(0, 1), (d, 0)]) * 0.8), "deck")


@sound("champions/null_r_quick", "ult")
def quick_collapse(r):
    # The free recast: white hot, over before it starts.
    return room(r, mix(tear(r, 0.13, 1800, 9500) * 1.2, strike(r, "glass", 1320, 0.4, 1.0, 0.3) * 0.7, strike(r, "steel", 1760, 0.4, 1.0, 0.25, 0.02) * 0.4, burst(r, 0.4, 175, 56, 0.09), at(gas(r, 0.35, 5200, 0.8, [(0, 1), (0.35, 0)]), 0.03) * 0.5, splinters(r, 0.35) * 0.9), "deck")


@sound("champions/null_r_final", "ult_land")
def horizon_shuts(r):
    # The last charge: all of it falls in, stops, and slams.
    fall_ = mix(suck(r, 0.5, 120, 5200, 2.0) * 1.5, tone(glide(0.5, 440, 55)) * line(0.5, (0, 0.1), (0.48, 0.6), (0.5, 0)), tear(r, 0.5, 400, 6000) * line(0.5, (0, 0.2), (0.5, 0.9)))
    return room(r, mix(fall_, at(mix(burst(r, 1.4, 120, 29, 0.4) * 1.4, smack(r, 0.1, 250, 7000, 0.02), blade(r, 300, 1.0, 0.5) * 0.5, void(r, 1.4, 44, [(0, 1), (1.4, 0)])), 0.51)), "hangar", 0.2)


@sound("champions/null_passive", "soft")
def reset(r):
    # What was spent falls back in, step by step.
    steps = mix(*[at(blade(r, 420 * 1.26 ** i, 0.2, 0.1), 0.07 * i) * (0.4 + 0.15 * i) for i in range(4)])
    return room(r, mix(void(r, 0.7, 73) * 0.7, tear(r, 0.3, 600, 4200, False)[::-1] * 0.6, steps, at(shut(r, 0.6), 0.24) * 0.8), "deck")


@sound("champions/null_fall", "land")
def fall(r):
    # Spun round, the blade folds with a click, down at 1.0 s, and the last door closes on it.
    return room(r, mix(whoosh(r, 0.5, 250, 1300, 0.5, 1.2, 0.5) * 0.7, void(r, 1.5, 55, [(0, 0.4), (0.8, 1), (1.5, 0)]) * 0.6, at(mix(blade(r, 760, 0.2, 0.08), thud(0.06, 220, 130, 0.015)), 0.62) * 0.6, at(mix(thud(0.38, 128, 48, 0.1), strike(r, "plate", 340, 0.25, 0.6, 0.25) * 0.5, cloth(r, 0.25, 0.8)), 1.0), at(shut(r, 1.4), 1.3) * 0.7), "cave", 0.18)
