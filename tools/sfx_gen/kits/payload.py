"""Payload: a radio link to an old gun platform. Key clicks and squelch on the
ground, then tungsten rods arriving from orbit."""
from build import sound
from studio import *


def radio(r, x):
    """Through a small helmet speaker."""
    return drive(bp(x, 520, 3300, 2), 2.2)


def squelch(r, d=0.12):
    """The push-to-talk key: click, a breath of static, click."""
    s = radio(r, white(r, d) * line(d, (0, 0.9), (d * 0.85, 0.7), (d, 0))) * 0.6
    key = lambda: mix(strike(r, "plate", 1500, 0.04, 0.9, 0.1), smack(r, 0.012, 1500, 8000, 0.002)) * 0.7
    return mix(key(), at(s, 0.008), at(key(), d) * 0.7)


def handshake(r, notes=(1318.5, 1760, 1318.5, 2093), step=0.045):
    """The satellite answering in its old code: a burst of short tones. Her
    signature."""
    return radio(r, mix(*[at(tone(np.full(n_of(step * 0.86), f)) * bell(step * 0.86, 0.3, 0.4), step * i) for i, f in enumerate(notes)]) + 0.0) * 0.55


def lock(n, gap, f=2093.0):
    return mix(*[at(bp(tone(np.full(n_of(0.045), f), shape="square"), 700, 6500) * bell(0.045, 0.25, 0.5) * 0.35, gap * i) for i in range(n)])


def rod(r, big=1.0):
    """A tungsten rod from orbit: a sonic crack, the hit, a long roll of thunder."""
    snap = mix(smack(r, 0.05, 1200, 12000, 0.005) * 1.3, at(smack(r, 0.05, 900, 9000, 0.007), 0.012 * big) * 0.9)
    d = 1.1 * big
    thunder = lp(pink(r, d), 420, 2) * slow(r, d, 11, 0.25, 1.1) * decay(d, 0.3 * big, 0.02) * 3.0
    return mix(snap, burst(r, 0.9 * big, 135, 36 / big ** 0.3, 0.17 * big) * 1.1, strike(r, "iron", 330 / big, 0.7, 1.0, 0.5) * 0.6, strike(r, "steel", 940 / big, 0.7, 1.0, 0.2) * 0.4, thunder)


@sound("attacks/payload", "attack", 3)
def attack(r):
    # A short burst of light through a big lens: capacitor thud, shutter, no bang.
    f = r.uniform(0.95, 1.06)
    beam = lp(tone(glide(0.12, 1240 * f, 420 * f), shape="saw"), 4500) * decay(0.12, 0.04, 0.001) * 0.7
    return room(r, mix(strike(r, "plate", 880 * f, 0.08, 0.9, 0.2) * 0.6, beam, smack(r, 0.05, 1600, 9000, 0.009) * 0.7, thud(0.18, 210, 84, 0.045)), "tight", 0.18)


@sound("attacks/hit_payload", "hit", 2)
def attack_hit(r):
    fizz = scatter(r, 0.22, [(0, 220), (0.22, 30)], lambda q: bp(white(q, 0.01), 2500, 9500) * decay(0.01, 0.002, 0.0002) * 2, None, 0.5) * 0.5
    return room(r, mix(smack(r, 0.05, 1100, 8000, 0.009), fizz, thud(0.14, 190, 90, 0.035) * 0.8), "tight")


@sound("champions/payload_q")
def paint(r):
    # The lens drum turns and flicks the spot; the platform reads it back.
    drum = mix(*[at(strike(r, "plate", 980 * 1.06 ** i, 0.07, 0.8, 0.18), 0.022 * i) * 0.6 for i in range(5)])
    flick = lp(tone(glide(0.16, 700, 1500), shape="saw"), 5000) * bell(0.16, 0.25, 1.0) * 0.5
    return room(r, mix(drum, at(flick, 0.03), at(thud(0.14, 200, 95, 0.035), 0.03) * 0.8, at(squelch(r, 0.1), 0.17) * 0.8, at(handshake(r), 0.31), at(lock(2, 0.09), 0.54) * 0.7), "tight", 0.16)


@sound("champions/payload_q_land", "land", 2)
def paint_land(r):
    return room(r, mix(rod(r, 0.8), at(rubble(r, 0.6, 560), 0.02) * 0.7, at(fire(r, 0.6, 0.6, [(0, 1), (0.6, 0)]), 0.03) * 0.5), "deck", 0.22)


@sound("champions/payload_w")
def overwatch(r):
    # The mast runs up its ratchet and locks; the link opens wide overhead.
    d = 0.34
    mast = mix(scatter(r, d, 62, lambda q: strike(q, "steel", 1150, 0.03, 0.85, 0.08), None, 0.15) * 0.5, lp(tone(glide(d, 210, 420), shape="saw"), 2400) * line(d, (0, 0), (0.03, 1), (d, 0.6)) * 0.35)
    stop = mix(strike(r, "plate", 430, 0.3, 0.8, 0.4), strike(r, "steel", 1568, 0.5, 0.6, 0.15) * 0.4, thud(0.15, 170, 85, 0.04) * 0.8)
    sky = swell(r, 1.0, [220, 329.6, 493.9], [(0, 0), (0.2, 1), (1.0, 0)], 1900) * 0.5
    ident = handshake(r, (1318.5, 1318.5, 1760, 2093, 2637), 0.055)
    return room(r, mix(mast, at(stop, d), at(sky, 0.3), at(ident, 0.44) * 0.9, at(squelch(r, 0.08), 0.76) * 0.6), "deck")


@sound("champions/payload_e")
def evac(r):
    # A dive roll out while three canisters hit the deck, pop and pour smoke.
    roll = mix(cloth(r, 0.2, 0.7), at(thud(0.18, 160, 72, 0.05), 0.1), at(cloth(r, 0.18, 0.9), 0.12) * 0.8, whoosh(r, 0.28, 330, 1300, 0.4) * 0.7)
    cans = mix(*[at(mix(strike(r, "plate", 900 * r.uniform(0.85, 1.2), 0.18, 0.8, 0.3) * 0.6, at(mix(smack(r, 0.05, 500, 5000, 0.012), thud(0.12, 190, 90, 0.03)), 0.07)), t) for t in (0.05, 0.13, 0.2)])
    d = 1.35
    smoke = (gas(r, d, 1500, 0.6, [(0, 0), (0.15, 1), (0.6, 0.6), (d, 0)], 0.25) + bp(pink(r, d), 250, 900) * line(d, (0, 0), (0.2, 1), (d, 0)) * 1.2) * 0.65
    return room(r, mix(squelch(r, 0.05) * 0.5, roll, cans * 0.9, at(smoke, 0.12)), "deck")


@sound("champions/payload_r", "ult")
def danger_close(r):
    # Down on one knee, beam on, and the count runs until the platform fires (1.5 s).
    kneel = mix(thud(0.2, 150, 70, 0.05), cloth(r, 0.15, 0.8) * 0.6, strike(r, "plate", 500, 0.15, 0.7, 0.3) * 0.5)
    t, beeps = 0.42, []
    while t < 1.42:
        beeps.append(at(lock(1, 0, 1568.0 if t < 1.1 else 2093.0), t))
        t += max(0.045, 0.2 * (1.5 - t) / 1.08)
    d = 1.5
    sky = (sweep_filter(pink(r, d), glide(d, 180, 900, 1.8), 0.9) * 1.6 + lp(tone(glide(d, 55, 110, 1.6), shape="saw"), 700) * 0.5) * line(d, (0, 0.1), (1.4, 1), (d, 0)) * 0.9
    return room(r, mix(kneel, at(squelch(r, 0.12), 0.05), at(handshake(r, (2093, 1760, 2093, 1318.5, 2637, 2093)), 0.19) * 0.9, mix(*beeps), sky), "deck")


@sound("champions/payload_r_land", "ult_land")
def danger_close_land(r):
    d = 1.4
    column = (sweep_filter(white(r, d), glide(d, 5200, 500, 0.7), 0.9) * 1.1 + plasma(r, d, glide(d, 150, 60), 0.5, None, 12) * 0.5) * line(d, (0, 1), (0.35, 0.7), (d, 0))
    return room(r, mix(rod(r, 1.6) * 1.2, column * 0.7, at(rubble(r, 1.4, 340), 0.04) * 0.9, at(fire(r, 1.5, 1.6, [(0, 0), (0.1, 1), (1.5, 0)], 1.5), 0.05) * 0.8), "hangar", 0.24)


@sound("champions/payload_passive_paint", "soft")
def designate(r):
    return room(r, mix(squelch(r, 0.05) * 0.7, at(lock(3, 0.075), 0.05)), "tight")


@sound("champions/payload_passive_strike", "hit", 2)
def designator_strike(r):
    return room(r, mix(rod(r, 0.55), at(rubble(r, 0.3, 900, None, "plate"), 0.01) * 0.4), "deck")


@sound("champions/payload_fall", "land")
def fall(r):
    # The designator slips and lands at 0.75 s, she goes down at 1 s, and the mast folds with the link still talking.
    rifle = mix(strike(r, "plate", 360, 0.4, 0.8, 0.4), strike(r, "glass", 1900, 0.5, 0.9, 0.12) * 0.5, thud(0.15, 160, 80, 0.04))
    body = mix(thud(0.4, 128, 50, 0.1) * 1.3, cloth(r, 0.3, 0.9), strike(r, "plate", 250, 0.3, 0.6, 0.35) * 0.6)
    mast = mix(groan(r, 0.4, glide(0.4, 95, 45), 0.6, None, (420, 980, 1900)) * 0.5, at(strike(r, "steel", 780, 0.5, 0.8, 0.2), 0.36) * 0.6)
    static = radio(r, white(r, 0.75) * line(0.75, (0, 0.5), (0.7, 0.35), (0.72, 0), (0.75, 0)) * slow(r, 0.75, 20, 0.0, 1.0)) * 0.25
    return room(r, mix(squelch(r, 0.06) * 0.3, at(rifle, 0.75) * 0.4, at(body, 1.02) * 1.2, at(mast, 0.9) * 0.7, at(static, 1.2), at(handshake(r, (1318.5, 1318.5), 0.09), 1.35) * 0.35), "deck")
