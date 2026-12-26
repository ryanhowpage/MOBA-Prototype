"""Clockwork Racer (Tachyon's Deep Space skin): a wind-up racing driver. A key,
an escapement that never stops ticking, and six brass pipes that go off at once."""
from build import sound
from kits.skins._clockwork import *

ID = "skins/tachyon_clockwork_racer_"


def pop(r, size=1.0, f=1.0):
    """One exhaust pipe barking: a hollow brass cough."""
    d = 0.18 * size
    return mix(smack(r, 0.04, 700, 6500, 0.006) * 0.9, bp(pink(r, d), 160 * f, 1500 * f) * decay(d, 0.03 * size, 0.001) * 3.0,
               strike(r, "plate", 330 * f, 0.16, 0.8, 0.18) * 0.5, thud(d, 185 * f, 74, 0.035 * size) * 0.9)


def six(r, size=1.0, gap=0.013):
    """All six pipes, near enough together to be one ragged bang."""
    return mix(*[at(pop(r, size, 0.86 + 0.07 * i), gap * i) * (1.0 - 0.07 * i) for i in range(6)])


def rev(r, d, a, b, amp=None):
    """The little engine: six quick pops a turn, blurred into a snarl."""
    f = line(d, (0, a), (d * 0.45, b), (d, a * 1.2)) * slow(r, d, 7, 0.97, 1.03)
    x = drive(tone(f, shape="saw") * 0.7 + tone(f * 1.5, shape="square") * 0.3 + bp(pink(r, d), 200, 2200) * np.maximum(0, tone(f * 0.5)), 1.8)
    return bp(x, 130, 3400) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


@sound(ID + "attack", "attack", 3)
def attack(r):
    return room(r, mix(pop(r, 0.85, r.uniform(0.95, 1.12)), at(tick(r, 2700), 0.0) * 0.5, at(tick(r, 2130), 0.12) * 0.5, at(cog(r, 1500, 0.12), 0.05) * 0.18), "deck", 0.16)


@sound(ID + "passive_prefire", "soft")
def prefire(r):
    # The tick comes first; the bang was already there.
    return room(r, mix(ticks(r, (0.0, 0.07), 2900), at(pop(r, 0.7), 0.0) * 0.6, at(sproing(r, 420, 0.3, True), 0.05) * 0.5), "tight")


@sound(ID + "q")
def echo_round(r):
    # Two turns of the key, and a spare round is left ticking in the air.
    return room(r, mix(wind(r, 0.3, (20, 40), 1450), at(mix(strike(r, "iron", 560, 0.16, 0.9, 0.14), thud(0.12, 210, 100, 0.03)), 0.30), at(sproing(r, 330, 0.45, True), 0.31) * 0.45, ticks(r, (0.42, 0.52, 0.62, 0.72, 0.82), 2500, 0.65)), "deck")


@sound(ID + "w")
def lead_shot(r):
    # Fired straight up; the clock counts it down for the rest of the second.
    count = ticks(r, (0.24, 0.42, 0.57, 0.69, 0.78, 0.85, 0.91, 0.96), 2300)
    return room(r, mix(pop(r, 1.4, 0.9) * 1.1, sproing(r, 240, 0.4, True) * 0.4, whoosh(r, 0.45, 500, 3000, 0.15, 1.6, 0.3) * 0.6, count * 0.75, at(whirr(r, 0.5, glide(0.5, 60, 170), [(0, 0), (0.5, 1)]), 0.47) * 0.35), "hangar", 0.14)


@sound(ID + "w_land", "land")
def lead_shot_land(r):
    # The clock strikes, and its works go everywhere.
    strike_ = mix(strike(r, "bell", 392, 1.1, 0.8, 0.35), strike(r, "bell", 587, 0.9, 0.7, 0.25) * 0.5)
    return room(r, mix(burst(r, 0.6, 150, 46, 0.12), pop(r, 1.6, 0.8), strike_ * 0.55, at(spill(r, 0.7, 9), 0.06) * 0.6, at(sproing(r, 210, 0.5), 0.03) * 0.4), "deck")


@sound(ID + "e")
def step_back(r):
    # The key spins backward and drags her with it: a ratchet slipping, tires squealing.
    slip = wind(r, 0.34, (60, 26), 1900)[::-1]
    squeal = tone(glide(0.26, 1500, 1050) * slow(r, 0.26, 20, 0.97, 1.03), shape="saw") * line(0.26, (0, 0), (0.03, 1), (0.26, 0))
    return room(r, mix(pop(r, 0.8) * 0.8, slip * 0.9, rev(r, 0.4, 80, 170) * 0.8, bp(squeal, 800, 4500) * 0.18, whoosh(r, 0.34, 420, 2500, 0.25, 1.3, 0.4) * 0.7, at(mix(tick(r, 1700), thud(0.12, 170, 80, 0.03)), 0.32)), "deck")


@sound(ID + "r", "ult")
def causality_loop(r):
    # Wound to the last tooth, held for a breath, then all six pipes at once and she is flat out.
    d = 1.15
    run = mix(rev(r, d, 95, 215, [(0, 1), (0.5, 0.8), (d, 0)]), whirr(r, d, line(d, (0, 80), (0.4, 170), (d, 60)), [(0, 0.6), (0.4, 1), (d, 0)]) * 0.5)
    bang = mix(six(r, 1.5), burst(r, 0.9, 125, 40, 0.18) * 0.8, strike(r, "bell", 294, 1.2, 0.7, 0.4) * 0.45)
    return room(r, mix(wind(r, 0.76, (13, 48), 1250) * 1.0, thud(0.25, 150, 62, 0.06) * 0.6, at(whirr(r, 0.4, glide(0.4, 40, 150), [(0, 0), (0.4, 1)]), 0.38) * 0.4, at(bang, 0.87) * 1.2, at(run, 0.92) * 0.8, ticks(r, [0.95 + 0.11 * i for i in range(9)], 2700, 0.35)), "hangar", 0.16)


@sound(ID + "fall", "land")
def fall(r):
    # A spring pops out, the ticking drags, stops on one leg at 0.9 s, she
    # topples onto her side at 1.32 s, and the key gives one last tick.
    down = ticks(r, beats(0.05, 0.9, 0.07, 0.24), 2300, 0.8)
    drop = mix(thud(0.4, 130, 48, 0.1), strike(r, "plate", 210, 0.4, 0.7, 0.35) * 0.7, cog(r, 700))
    return room(r, mix(sproing(r, 230, 0.8) * 0.55, pop(r, 0.6) * 0.2, whirr(r, 0.9, glide(0.9, 110, 18), [(0, 0.8), (0.9, 0.1)]) * 0.5, down, at(tick(r, 5200), 0.36) * 0.3, at(groan(r, 0.36, 62, 0.5, None, (420, 900, 1700)), 0.96) * 0.25, at(drop, 1.32) * 1.7, at(spill(r, 0.6, 7), 1.36) * 0.55, at(tick(r, 1500), 1.58) * 0.5), "deck", 0.18)
