"""Manta Ray, Wingman's Deep Space skin: no engines, only water. Deep soft
whooshes, bubbles, shells that pop, and a whale a long way off."""
from kits.skins._deep_water import *
from kits.skins._small_heroes import whale
from studio import *
from studio import cut


def own(slot, d, kind="cast", takes=1):
    return forms("wingman_manta_ray", slot, kind, takes, (1,), d)


def glide_by(r, d=0.6, size=1.0, peak=0.45):
    """One slow beat of a wide wing under water: a soft push, and small bubbles off its edge."""
    push = under(sweep_filter(pink(r, d), glide(d, 180 / size, 620 / size, 0.8), 0.8), 1100) * bell(d, peak, 1.3) * 3.4
    silk = bp(white(r, d), 900, 3200) * bell(d, peak + 0.1, 2.0) * slow(r, d, 18, 0.3, 1.0) * 0.8
    return mix(push, silk, bubbles(r, d, 14, 900, [(0, 0), (d * peak, 1), (d, 0.1)]) * 0.5)


def shell(r, f=620.0, size=1.0):
    """A shell popping open: a dry clack, a round pop under it, a bubble out of it."""
    f *= r.uniform(0.94, 1.06)
    return mix(strike(r, "wood", f, 0.12, 0.9, 1.1), strike(r, "stone", f * 2.3, 0.05, 0.9, 0.5) * 0.4,
               tone(glide(0.07, f * 1.6, f * 0.7)) * decay(0.07, 0.022) * 0.8, at(bloop(r, f * 1.1, 0.10, 0.8), 0.03) * 0.6, thud(0.12, 200, 90, 0.03) * 0.6) * size


@own("attack", 0.3, "attack", 2)
def attack(r, _f):
    # Two shells let go, one after the other, as the two guns fire.
    return room(r, mix(shell(r, 640), at(shell(r, 760, 0.75), 0.055), whoosh(r, 0.2, 400, 1500, 0.3) * 0.4), "tight")


@own("passive", 0.32, "soft")
def cover(r, _f):
    return room(r, mix(shell(r, 820, 0.9), at(shell(r, 930, 0.9), 0.07), at(bloop(r, 1400, 0.1, 1.0), 0.11) * 0.6), "tight")


@own("q", 0.8)
def burst_of_shells(r, _f):
    # Both guns in one long run, 0.05 to 0.35 s; the last few bubbles run after it.
    run = mix(*[at(shell(r, 520 * 1.07 ** i, 0.85), 0.04 + 0.04 * i) for i in range(8)])
    jet = sweep_filter(white(r, 0.5), glide(0.5, 600, 3400, 1.1), 1.4) * bell(0.5, 0.6, 1.1) * 1.1
    return room(r, mix(run, jet, bubbles(r, 0.7, [(0, 20), (0.35, 60), (0.7, 8)], 1000) * 0.8, thump(0.4, 120, 55, 0.12) * 0.7), "deck")


@own("q_impact", 0.45, "hit")
def marked(r, _f):
    # A wet slap, and two notes of a glass float: this one.
    return room(r, mix(splash(r, 0.35, 0.6) * 0.9, thud(0.2, 175, 72, 0.05), at(mix(strike(r, "glass", 880, 0.35, 0.4, 0.3), at(strike(r, "glass", 1175, 0.3, 0.4, 0.3), 0.07)), 0.03) * 0.5), "tight")


@own("w", 1.3)
def cloud_of_fish(r, _f):
    # The roll; at 0.08 s the shells open and a school of silver fish comes out, all turning together.
    d = 1.15
    flick = scatter(r, d, [(0, 60), (0.15, 230), (d, 40)], lambda q: bp(white(q, 0.03), 2400, 7000) * decay(0.03, 0.007), [(0, 0.4), (0.15, 1), (d, 0.1)], 0.6)
    turn = slow(r, len(flick) / 44100, 7, 0.25, 1.0)[:len(flick)]
    flick = flick[:len(turn)] * turn * 1.6
    pops = mix(*[at(shell(r, 560 + 60 * i, 0.7), 0.07 + 0.05 * i) for i in range(4)])
    return room(r, mix(glide_by(r, 0.6, 1.2, 0.35) * 1.2, pops, at(flick, 0.09), at(bubbles(r, 0.9, [(0, 50), (0.9, 8)], 1300), 0.1) * 0.6), "deck")


@own("e", 1.0)
def form_up(r, _f):
    # One long glide to an ally's shoulder, and there the water closes softly round both.
    return room(r, mix(glide_by(r, 0.75, 1.3, 0.4) * 1.5, wash(r, 0.7, None, 200, 1300, 0.45) * 0.5, at(whale(r, 0.5, 250, 1.35), 0.32) * 0.45), "deck")


@own("e_land", 0.6, "land")
def at_the_shoulder(r, _f):
    ball = mix(bloop(r, 210, 0.3, 0.5), bloop(r, 320, 0.25, 0.4) * 0.6)
    return room(r, mix(ball * 1.1, thud(0.24, 130, 62, 0.07) * 0.8, wash(r, 0.4, [(0, 1), (0.4, 0)], 500, 1500, 0.2) * 0.5, at(strike(r, "glass", 660, 0.4, 0.3, 0.3, 0.004), 0.05) * 0.35, bubbles(r, 0.4, 24, 900) * 0.5), "deck")


@own("e_break", 0.45, "soft")
def peels_off(r, _f):
    return room(r, mix(glide_by(r, 0.4, 0.9, 0.35) * 1.2, bubbles(r, 0.35, [(0, 40), (0.35, 6)], 1200) * 0.7), "tight")


@own("r", 1.9, "ult")
def scramble(r, _f):
    # The whale calls, the ray goes over the top (0.75 s), and five small ones come down after it.
    call = whale(r, 1.2, 170, 1.8)
    five = mix(*[at(mix(glide_by(r, 0.55, 0.75, 0.45), bloop(r, 480 * r.uniform(0.9, 1.2), 0.14, 0.9) * 0.4), 0.55 + 0.14 * i) * 0.75 for i in range(5)])
    return room(r, mix(call * 0.95, glide_by(r, 0.9, 1.7, 0.45) * 1.4, at(splash(r, 0.7, 1.6), 0.7) * 0.8, five, at(boom(r, 0.7, 95, 38, 0.18), 0.7) * 0.7), "hangar", 0.16)


@own("paid", 0.35, "soft")
def paid_out(r, _f):
    return room(r, mix(shell(r, 540), at(strike(r, "glass", 1175, 0.28, 0.4, 0.3), 0.04) * 0.5, at(strike(r, "glass", 880, 0.28, 0.4, 0.3), 0.10) * 0.5), "tight")


@own("miss", 0.3, "soft")
def among_the_fish(r, _f):
    dart = bp(white(r, 0.22), 1800, 6000) * bell(0.22, 0.3, 1.5) * slow(r, 0.22, 40, 0.1, 1.0) * 1.6
    return room(r, mix(dart, at(bloop(r, 1500, 0.07, 1.2), 0.08) * 0.6, at(bloop(r, 1900, 0.06, 1.2), 0.13) * 0.4), "tight")


@own("block", 0.42, "hit")
def takes_the_hit(r, _f):
    # Thick skin, not plate: a padded slap with water in it.
    return room(r, mix(smack(r, 0.09, 220, 2600, 0.022) * 1.3, thud(0.26, 150, 60, 0.07) * 1.2, cloth(r, 0.16, 1.0) * 0.8, at(bubbles(r, 0.3, 40, 900), 0.04) * 0.8), "deck")


@own("fall", 1.65, "land")
def sinks(r, _f):
    # Half a beat of the wing (to 0.62 s), a long sinking breath of bubbles, the belly
    # on the floor from 0.95 to 1.28 s, and the tail laid down joint by joint to 1.59 s.
    sink = under(sweep_filter(pink(r, 1.3), glide(1.3, 520, 130), 0.8), 900) * line(1.3, (0, 0), (0.2, 0.9), (1.0, 0.7), (1.3, 0)) * 2.6
    floor = mix(thud(0.4, 105, 45, 0.12) * 1.3, bp(pink(r, 0.45), 250, 1400) * bell(0.45, 0.4, 1.2) * 1.8)
    tail = mix(*[at(mix(thud(0.12, 190 + 20 * i, 90, 0.03), smack(r, 0.03, 500, 2600, 0.007) * 0.5), 1.20 + 0.12 * i) * (0.6 - 0.1 * i) for i in range(4)])
    sigh = whale(r, 1.0, 165, 0.8, [(0, 0), (0.2, 0.9), (1.0, 0)])
    return room(r, mix(glide_by(r, 0.62, 1.4, 0.35) * 1.1, sink, at(sigh, 0.15) * 0.55, bubbles(r, 1.5, [(0, 30), (0.9, 14), (1.5, 3)], 800, [(0, 0.8), (1.5, 0.2)]) * 0.8, at(floor, 0.98) * 1.2, tail), "cave", 0.12)
