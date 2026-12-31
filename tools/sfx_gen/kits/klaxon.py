"""Klaxon: a ship's alarm that learned to walk. A toothed-wheel horn, a chopper siren and a turning beacon."""
from build import sound
from studio import *


def horn(r, d, f, amp=None, bite=2.4):
    """A klaxon horn: a toothed wheel rattling a steel diaphragm behind a
    flared bell. `f` is how fast the teeth pass (Hz, a number or a curve)."""
    f = np.full(n_of(d), float(f)) if np.isscalar(f) else f
    f = f * slow(r, d, 7, 0.985, 1.015)
    raw = tone(f, shape="saw") + 0.7 * tone(f * 1.006, shape="saw", ph=2.0) + 0.5 * tone(f * 0.5, shape="square")
    raw = drive(raw * slow(r, d, 45, 0.75, 1.0), bite)
    bell_ = bp(raw, 330, 620, 1) * 1.0 + bp(raw, 950, 1500, 1) * 1.1 + bp(raw, 2300, 3300, 1) * 0.6 + lp(raw, 260) * 0.3
    return bell_ * (line(d, *amp) if amp else bell(d, 0.25, 0.5)) * 0.8


def ooga(d, low=175.0, high=390.0):
    """The wheel spinning up and running down: "a-oo-ga"."""
    return line(d, (0, low * 0.6), (d * 0.12, low), (d * 0.3, high), (d * 0.62, high * 0.97), (d, low * 0.75))


def siren(r, d, f):
    """A mechanical siren: two rows of ports chopping one stream of air."""
    x = tone(f, shape="square") * 0.6 + tone(f * 1.2, shape="square", ph=1.0) * 0.45
    return lp(x, 2600) * 0.6 + sweep_filter(white(r, d), f * 3, 2.0) * 0.35


def shutter(r, f=190):
    return mix(strike(r, "plate", f, 0.45, 0.75, 0.45), smack(r, 0.03, 600, 6000, 0.006) * 0.6, thump(0.2, 145, 62, 0.05) * 0.7)


@sound("attacks/klaxon", "attack", 3)
def attack(r):
    # A hammer fist that knocks a short honk out of the horns on his shoulders.
    hit = mix(thump(0.2, 165, 60, 0.05) * 1.0, strike(r, "plate", 390, 0.16, 0.8, 0.2) * 0.6, smack(r, 0.05, 400, 5000, 0.01) * 0.8)
    toot = horn(r, 0.24, 290 * r.uniform(0.92, 1.08), [(0, 0.2), (0.03, 1), (0.15, 0.7), (0.24, 0)]) * 0.95
    return room(r, mix(whoosh(r, 0.17, 140, 680, 0.8, 1.0, 0.7) * 0.7, at(hit, 0.035), at(toot, 0.05), at(strike(r, "bell", 840, 0.25, 0.6, 0.08), 0.045) * 0.4), "deck")


@sound("champions/klaxon_q")
def siren_pulse(r):
    # Both horns straight ahead: one hard blast that rolls away down the line for 0.25 s.
    blast = horn(r, 0.5, line(0.5, (0, 260), (0.04, 392), (0.3, 385), (0.5, 250)), [(0, 0), (0.015, 1), (0.28, 0.9), (0.5, 0)], 3.2)
    push = mix(thump(0.3, 170, 55, 0.08), whoosh(r, 0.45, 400, 1500, 0.2, 0.9, 0.6) * 0.8)
    away = mix(*[at(lp(horn(r, 0.16, 385, [(0, 1), (0.16, 0)]), 2200 - 450 * i), 0.42 + 0.17 * i) * (0.32 - 0.09 * i) for i in range(3)])
    return room(r, mix(blast * 1.1, push, away), "deck", 0.2)


@sound("champions/klaxon_q_impact", "hit", 2)
def siren_pulse_hit(r):
    # The sound shakes whoever it goes through: loose plating buzzing at the horn's pitch.
    d = 0.4
    buzz = np.maximum(0, tone(196.0, d)) ** 6 * bp(white(r, d), 700, 4200) * decay(d, 0.12, 0.002) * 3.2
    return room(r, mix(thump(0.28, 160, 58, 0.08), buzz, strike(r, "plate", 392, 0.4, 0.5, 0.5) * 0.6, smack(r, 0.05, 500, 4500, 0.01) * 0.6), "tight")


@sound("champions/klaxon_w")
def red_light(r):
    # Arms cross at 0.09 s, seven shutters drop round it, and a low warning buzzer holds the line.
    close = mix(*[at(shutter(r, 165 * 1.08 ** i), 0.03 + 0.022 * i) * (0.5 + 0.05 * i) for i in range(7)])
    buzz = mix(*[at(horn(r, 0.2, 130, [(0, 0), (0.015, 1), (0.16, 0.9), (0.2, 0)], 2.0), 0.26 + 0.34 * i) * (0.6 - 0.09 * i) for i in range(3)])
    turn = lp(tone(np.full(n_of(1.4), 74.0), shape="saw"), 500) * slow(r, 1.4, 6, 0.4, 1.0) * line(1.4, (0, 0), (0.2, 0.5), (1.25, 0)) * 0.4
    return room(r, mix(gas(r, 0.25, 1600, 0.8, [(0, 0.8), (0.25, 0)]) * 0.4, close, at(thump(0.35, 130, 46, 0.1), 0.18), buzz, turn), "deck")


@sound("champions/klaxon_w_impact", "hit", 2)
def red_light_pulse(r):
    # What it soaked up goes back out through the horns.
    return room(r, mix(horn(r, 0.3, line(0.3, (0, 330), (0.3, 190)), [(0, 1), (0.3, 0)], 3.0) * 0.8, thump(0.35, 160, 46, 0.1) * 1.1, smack(r, 0.06, 400, 6000, 0.012) * 0.8, shutter(r, 260) * 0.4), "deck")


@sound("champions/klaxon_e")
def all_hands(r):
    # The general quarters gong, struck fast, as it drops a shoulder and goes.
    gong = mix(*[at(strike(r, "bell", 587.3, 0.5, 0.85, 0.16, 0.002), 0.075 * i) * (0.75 - 0.06 * i) for i in range(7)])
    run = mix(*[at(mix(thump(0.16, 135, 52, 0.045), strike(r, "plate", 185, 0.2, 0.6, 0.3) * 0.6), 0.05 + 0.085 * i) * 0.8 for i in range(3)])
    return room(r, mix(gong, run, whoosh(r, 0.42, 130, 720, 0.7, 0.9, 0.8) * 1.0, gas(r, 0.3, 1700, 0.8, [(0, 1), (0.3, 0)]) * 0.35), "deck", 0.2)


@sound("champions/klaxon_e_impact", "hit", 2)
def all_hands_hit(r):
    # The horn housing hits them and honks.
    return room(r, mix(thump(0.4, 150, 44, 0.11) * 1.2, strike(r, "iron", 188, 0.5, 0.8, 0.35) * 0.7, smack(r, 0.06, 400, 5500, 0.012), at(horn(r, 0.22, line(0.22, (0, 300), (0.22, 200)), [(0, 1), (0.22, 0)]), 0.02) * 0.55), "deck")


@sound("champions/klaxon_r", "ult")
def red_alert(r):
    # Arms wide by 0.19 s; the siren winds up for the whole 0.75 s warning, eight lamps popping on round
    # the rim, then the alarm goes off.
    d = 0.78
    up = siren(r, d, glide(d, 120, 640, 0.75)) * line(d, (0, 0.25), (0.5, 0.9), (0.74, 1), (d, 0))
    lamps = mix(*[at(mix(shutter(r, 340 + 22 * i) * 0.6, strike(r, "bell", 1175, 0.2, 0.6, 0.05) * 0.3), 0.04 + 0.08 * i) * (0.45 + 0.05 * i) for i in range(8)])
    wheel = horn(r, d, glide(d, 45, 170, 1.2), [(0, 0.2), (0.7, 0.7), (d, 0)], 2.0) * 0.5
    return room(r, mix(thump(0.3, 130, 48, 0.09) * 0.35, up * 1.4, lamps * 0.7, wheel, at(full_alarm(r), 0.75) * 0.65), "hangar", 0.08)


def full_alarm(r):
    # The full klaxon, once, as loud as it goes, and the whole deck answers.
    d = 1.15
    call = horn(r, d, ooga(d), [(0, 0.5), (0.1, 1), (0.75, 0.95), (d, 0)], 3.4)
    under = horn(r, d, ooga(d) * 0.667, [(0, 0.4), (0.12, 1), (0.8, 0.9), (d, 0)], 2.6) * 0.6
    rush = whoosh(r, 0.45, 300, 1300, 0.7, 0.9, 0.8) * 0.8
    return room(r, mix(boom(r, 0.9, 118, 36, 0.22) * 1.0, call, under, rush, at(siren(r, 1.2, glide(1.2, 640, 210)) * line(1.2, (0, 0.3), (1.2, 0)), 0.2) * 0.5), "hangar", 0.26)


@sound("champions/klaxon_passive", "soft")
def drawn_fire(r):
    # Two quick bells: everybody on that one.
    return room(r, mix(strike(r, "bell", 880, 0.5, 0.7, 0.18, 0.002), at(strike(r, "bell", 880, 0.6, 0.7, 0.22, 0.002), 0.1) * 0.9, horn(r, 0.1, 220, [(0, 1), (0.1, 0)]) * 0.3), "deck")


@sound("bodies/klaxon_loop", "loop", 1, True)
def beacon(r):
    # The beacon's little motor: a low whirr that swells each time the lamp comes round.
    d = 6.6
    t = tt(d)
    # The turns fit the finished loop (6.0 s after the 0.6 s join) exactly.
    sweep = 0.55 + 0.45 * np.sin(2 * np.pi * t * (4 / 6.0))
    whirr = lp(tone(np.full(n_of(d), 116.5) * slow(r, d, 0.8, 0.99, 1.01), shape="saw"), 900) * 0.4
    gear = bp(white(r, d), 900, 2100) * (0.5 + 0.5 * tone(29.0, d)) ** 2 * 0.35
    return mix(whirr * sweep, gear * sweep, lp(pink(r, d), 260) * 0.5)


@sound("champions/klaxon_fall", "land")
def fall(r):
    # Its death: the horn runs out of breath as it topples back, and lands at 1.1 s.
    d = 1.15
    die = horn(r, d, glide(d, 300, 62, 0.8), [(0, 0.9), (0.5, 0.7), (d, 0.1)], 2.4) * slow(r, d, 9, 0.35, 1.0) * 0.8
    down = mix(boom(r, 0.8, 115, 38, 0.2), shutter(r, 132) * 1.0, strike(r, "iron", 150, 0.8, 0.7, 0.5) * 0.7, at(rubble(r, 0.5, 480, None, "plate"), 0.04) * 0.5)
    bells = mix(at(strike(r, "bell", 587.3, 0.9, 0.5, 0.35, 0.002), 1.14) * 0.4, at(horn(r, 0.25, glide(0.25, 95, 50), [(0, 0.8), (0.25, 0)]), 1.42) * 0.4)
    return room(r, mix(die, at(down, 1.1), bells), "deck", 0.2)
