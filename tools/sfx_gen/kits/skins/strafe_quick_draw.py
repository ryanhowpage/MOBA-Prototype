"""Quick Draw (Strafe): two six-shooters that don't sound alike, spurs, brass,
and one whistled bar when the sun goes down."""
from build import sound
from studio import *
from kits._pilots import thud, blast, brass, ease_out


def big_iron(r, k=1.0):
    """The Right gun: a long-barreled forty-five, wide and round."""
    f = r.uniform(0.94, 1.06)
    return mix(smack(r, 0.09, 260, 4200, 0.017) * 1.7, thud(0.22, 215 * f, 66, 0.055, 2.4) * 1.1, bp(white(r, 0.3), 300, 1700) * decay(0.3, 0.06, 0.001) * 1.1) * k


def light_iron(r, k=1.0):
    """The Left gun: a short thirty-two, dry and high, with a clack to it."""
    f = r.uniform(0.94, 1.06)
    return mix(smack(r, 0.05, 1500, 9000, 0.007) * 1.7, thud(0.09, 330 * f, 150, 0.022, 2.0) * 0.7, strike(r, "steel", 1450 * f, 0.16, 0.95, 0.14) * 0.35, bp(white(r, 0.16), 1100, 4800) * decay(0.16, 0.03, 0.001) * 0.9) * k


def hammer(r, k=1.0):
    """A hammer thumbed back: two clicks."""
    return mix(strike(r, "steel", 1750, 0.06, 0.9, 0.05), at(strike(r, "steel", 2300, 0.07, 0.9, 0.06), 0.028) * 1.1, strike(r, "plate", 760, 0.05, 0.7, 0.1) * 0.5) * k * 0.7


def cylinder(r, d=0.35, k=1.0):
    """A cylinder spun on its ratchet, running down."""
    return mix(scatter(r, d, [(0, 62), (d, 20)], lambda q: strike(q, "steel", 2100 * q.uniform(0.98, 1.02), 0.03, 0.85, 0.05), [(0, 1), (d, 0.5)], 0.1) * 0.55) * k


def spur(r, k=1.0):
    """A spur's rowel jingling."""
    return mix(*[at(strike(r, "steel", f * r.uniform(0.98, 1.02), 0.4, 0.7, 0.22), 0.022 * i + r.uniform(0, 0.012)) * a for i, (f, a) in enumerate([(3150, 1), (3920, 0.7), (3150, 0.5), (4400, 0.4)])]) * 0.5 * k


def whistle(r, tune, breath=0.16):
    """Someone whistling through a helmet: (start, length, Hz) for each note, slid into."""
    d = max(s + l for s, l, _ in tune) + 0.12
    pts, amp = [(0, tune[0][2] * 0.94)], [(0, 0)]
    for s, l, f in tune:
        pts += [(s + 0.035, f), (s + l, f)]
        amp += [(s + 0.004, 0.35), (s + 0.05, 1), (s + l - 0.03, 0.85), (s + l, 0.3)]
    amp += [(d, 0)]
    f = line(d, *pts)
    vib = 1 + 0.011 * tone(np.full(n_of(d), 5.6)) * line(d, (0, 0.3), (d * 0.6, 0.5), (d, 1.4))
    env = line(d, *amp)
    air = sweep_filter(white(r, d), f, 9.0) * breath * 6
    return (tone(f * vib) * 0.75 + tone(f * vib * 2) * 0.05 + air) * env


@sound("skins/strafe_quick_draw_attack", "attack", 3)
def right_gun(r):
    return room(r, mix(big_iron(r), at(hammer(r), 0.13) * 0.4, brass(r, 1, 0.26, 0.05) * 0.14), "deck")


@sound("skins/strafe_quick_draw_attack_left", "attack", 3)
def left_gun(r):
    return room(r, mix(light_iron(r), at(hammer(r), 0.11) * 0.45, brass(r, 1, 0.24, 0.05) * 0.12), "tight")


@sound("skins/strafe_quick_draw_attack_both", "attack", 3)
def both_guns(r):
    # Boom, crack, boom, crack.
    return room(r, mix(big_iron(r), at(light_iron(r), 0.055), at(big_iron(r, 0.8), 0.12), at(light_iron(r, 0.8), 0.17), brass(r, 3, 0.28, 0.12) * 0.15), "deck")


@sound("skins/strafe_quick_draw_q")
def dust_slide(r):
    # Boots through dust for 0.3 s, spurs ringing, and both guns spun once round at the end.
    d = 0.5
    dust = mix(bp(white(r, d), 500, 3000) * slow(r, d, 45, 0.3, 1.0), bp(pink(r, d), 150, 700) * 1.6) * line(d, (0, 0), (0.02, 1), (0.25, 0.7), (d, 0))
    spin = mix(*[at(whoosh(r, 0.09, 700, 2600, 0.5, 1.8, 0.2), 0.16 + 0.075 * i) * (0.9 - 0.15 * i) for i in range(4)])
    return room(r, mix(dust * 1.1, spur(r), at(spur(r, 0.7), 0.14), spin * 0.8, at(cylinder(r, 0.22), 0.2) * 0.7, at(hammer(r), 0.42)), "deck")


@sound("skins/strafe_quick_draw_w")
def six_shells(r):
    # Shells tipped out at 0.03 s, six fresh ones thumbed in, the cylinder spun and snapped shut at 0.5 s.
    load = mix(*[at(mix(strike(r, "steel", 1500 + 90 * i, 0.06, 0.8, 0.07), strike(r, "plate", 620 + 30 * i, 0.05, 0.6, 0.12) * 0.7), 0.13 + 0.042 * i) for i in range(6)])
    shut = mix(strike(r, "plate", 520, 0.18, 0.9, 0.25), strike(r, "steel", 1500, 0.12, 0.9, 0.12) * 0.6, thud(0.1, 200, 95, 0.025) * 0.7)
    return room(r, mix(hammer(r) * 0.7, brass(r, 7, 0.06, 0.4) * 0.45, load * 0.9, at(cylinder(r, 0.3), 0.36) * 1.1, at(shut, 0.54) * 1.1, at(spur(r, 0.5), 0.1)), "deck")


@sound("skins/strafe_quick_draw_e")
def fan_the_hammers(r):
    # Both hammers fanned from 0.045 s: high, low, high, low, six rounds in a third of a second and the echo off the hills.
    shots = mix(*[at(mix((light_iron if i % 2 == 0 else big_iron)(r, 0.75 + 0.05 * i), hammer(r, 0.5)), 0.04 + 0.068 * i) for i in range(6)])
    echo = lp(shots, 1500) * 0.22
    return room(r, mix(shots * 1.1, at(echo, 0.33), at(echo * 0.5, 0.62), brass(r, 6, 0.42, 0.4) * 0.3), "deck", 0.2)


@sound("skins/strafe_quick_draw_e_impact", "hit", 2)
def at_their_boots(r):
    # Bullets stitched into the deck, the last one whining off.
    chips = mix(*[at(mix(smack(r, 0.04, 700, 6500, 0.007), strike(r, "stone", 420 * r.uniform(0.8, 1.5), 0.08, 0.9, 1.3) * 0.8), 0.045 * i) for i in range(5)])
    whine = tone(glide(0.4, 2700 * r.uniform(0.9, 1.1), 1150, 0.7) * slow(r, 0.4, 30, 0.985, 1.015)) * decay(0.4, 0.11, 0.01) * 0.3
    return room(r, mix(chips * 1.1, thud(0.26, 170, 54, 0.07) * 0.9, at(whine, 0.18), at(rubble(r, 0.35, 480), 0.08) * 0.5), "deck")


@sound("skins/strafe_quick_draw_r", "ult")
def high_noon(r):
    # One whistled bar over a low wind; both guns spin and go off on the third beat, at 0.3 s.
    d = 2.1
    bar = [(0.0, 0.14, 1174.7), (0.15, 0.14, 1396.9), (0.42, 0.22, 1760.0), (0.66, 0.14, 1568.0), (0.81, 0.24, 1174.7), (1.07, 0.60, 1318.5)]
    wind = sweep_filter(pink(r, d), 420 * slow(r, d, 1.5, 0.7, 1.6), 2.2) * line(d, (0, 0), (0.3, 1), (1.2, 0.7), (d, 0)) * 0.8
    shots = mix(at(big_iron(r), 0.30), at(light_iron(r), 0.355), at(blast(r, 0.8, 115, 40, 0.18), 0.30) * 0.7)
    return room(r, mix(whistle(r, bar) * 0.85, wind, shots, cylinder(r, 0.28) * 0.6, spur(r, 0.7), at(spur(r, 0.5), 0.62), brass(r, 5, 0.5, 0.6) * 0.18), "hangar", 0.2)


@sound("skins/strafe_quick_draw_passive_tally", "soft")
def tally(r):
    # A shell flicked up and caught, and a notch cut in the grip.
    scratch = sweep_filter(white(r, 0.09), glide(0.09, 1700, 3600), 2.0) * bell(0.09, 0.6) * 1.6
    return room(r, mix(strike(r, "steel", 2900, 0.3, 0.8, 0.3), at(scratch, 0.09), at(strike(r, "plate", 900, 0.08, 0.7, 0.15), 0.18) * 0.7), "tight")


@sound("skins/strafe_quick_draw_passive_true_shot", "soft")
def true_shot(r):
    # Hammer back, and the star on her chest rings.
    return room(r, mix(cylinder(r, 0.16) * 0.7, at(hammer(r, 1.3), 0.12), at(mix(strike(r, "bell", 880, 1.0, 0.8, 0.35), strike(r, "steel", 2640, 0.5, 0.9, 0.25) * 0.4), 0.15) * 0.7), "deck")


@sound("skins/strafe_quick_draw_fall", "land")
def fall(r):
    # Both guns clatter down from 0.02 s and 0.42 s, she lands at 1.1 s, and one spur keeps turning.
    gun = lambda f: mix(strike(r, "plate", f, 0.3, 0.8, 0.35), strike(r, "steel", f * 2.7, 0.2, 0.8, 0.2) * 0.5, at(strike(r, "plate", f * 1.1, 0.2, 0.6, 0.3), 0.12) * 0.5, thud(0.12, 180, 90, 0.03) * 0.5)
    body = mix(thud(0.35, 130, 50, 0.08), cloth(r, 0.35, 1.0), bp(pink(r, 0.4), 200, 1500) * decay(0.4, 0.1, 0.01) * 0.8)
    turning = mix(*[at(spur(r, 0.6 * 0.72 ** i), 0.16 * i * (1 + 0.12 * i)) for i in range(4)])
    return room(r, mix(at(gun(410), 0.02), at(gun(560), 0.42) * 0.8, at(cylinder(r, 0.3), 0.5) * 0.4, at(body, 1.08) * 1.3, at(turning, 1.15) * 0.7), "deck")
