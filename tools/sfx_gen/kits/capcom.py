"""Capcom: mission control. Radio blips, a crate drone's rotors, straps and latches."""
from build import sound
from studio import *


def blip(r, f=1040, d=0.07, a=1.0):
    """A radio beep, squared off and squeezed through a small speaker."""
    return bp(np.tanh(tone(np.full(n_of(d), float(f))) * 3), 500, 3400) * line(d, (0, 0), (0.004, 1), (d - 0.008, 1), (d, 0)) * a * 0.6


def static(r, d, amp=None):
    return bp(white(r, d), 700, 3200) * slow(r, d, 60, 0.2, 1.0) * line(d, *(amp or [(0, 1), (d, 0.6)]))


def rotors(r, d, amp=None, f=118, bend=None):
    """Four little rotors carrying a crate."""
    f = line(d, *bend) if bend else np.full(n_of(d), float(f))
    x = sum(tone(f * k * slow(r, d, 3, 0.985, 1.015), shape="saw") for k in (1.0, 1.03, 1.97, 2.05))
    chop = 0.55 + 0.45 * tone(f * 0.5)
    return (lp(x, 1500) * 0.3 + bp(white(r, d), 600, 3000) * chop * 0.5) * line(d, *(amp or [(0, 0), (d * 0.5, 1), (d, 0)]))


def crate(r, size=1.0, d=0.4):
    return mix(strike(r, "plate", 230 / size, d, 0.8, 0.35), strike(r, "wood", 165 / size, d * 0.6, 0.8, 0.7) * 0.8, thump(0.28, 135 / size, 52, 0.07), smack(r, 0.04, 600, 5000, 0.008) * 0.6)


@sound("attacks/capcom", "attack", 3)
def attack(r):
    return room(r, mix(blip(r, r.choice([880, 988]), 0.05), at(whoosh(r, 0.22, 700, 2600, 0.25, 1.8, 0.2), 0.02) * 0.9, thump(0.15, 200, 90, 0.04) * 0.9), "tight")


@sound("champions/capcom_q")
def drop_crate(r):
    # Tap tap on the tablet, the drone dives, and the crate is down at 0.75 s.
    return room(r, mix(blip(r, 1175, 0.05), at(blip(r, 1568, 0.06), 0.075), at(rotors(r, 1.05, [(0, 0), (0.25, 1), (0.62, 0.9), (1.05, 0)], 118, [(0, 110), (0.45, 170), (0.65, 96), (1.05, 150)]), 0.1),
                       at(crate(r, 1.0), 0.75) * 1.1, at(strike(r, "steel", 1250, 0.12, 0.8, 0.1), 0.86) * 0.4), "deck")


@sound("champions/capcom_w")
def comms_burst(r):
    # Shouted into the mic at 0.1 s: a blast of overdriven radio down the line.
    d = 0.55
    voice = drive(tone(line(d, (0, 210), (0.06, 330), (0.3, 260), (d, 180)), shape="saw") * (0.6 + 0.4 * tone(np.full(n_of(d), 27.0))), 4)
    voice = (bp(voice, 550, 1100) + bp(voice, 1500, 2900) * 0.8) * line(d, (0, 0), (0.03, 1), (0.3, 0.7), (d, 0))
    return room(r, mix(static(r, 0.09) * 0.5, blip(r, 1760, 0.04), at(mix(voice * 1.2, static(r, d, [(0, 1), (d, 0)]) * 0.8, thump(0.3, 160, 60, 0.08), whoosh(r, 0.4, 400, 2000, 0.2) * 0.6), 0.09)), "deck")


@sound("champions/capcom_w_impact", "hit", 2)
def comms_hit(r):
    # The target's own radio squeals and dies.
    d = 0.35
    return room(r, mix(bp(tone(glide(d, 2600, 900)), 600, 3400) * decay(d, 0.09) * 0.7, static(r, d, [(0, 1), (d, 0)]) * 0.9, thump(0.2, 150, 70, 0.05)), "tight")


@sound("champions/capcom_e")
def homing_beacon(r):
    # The tablet up like a window, a sweep across it, then three sonar pings home in.
    sweep = tone(glide(0.35, 500, 1500)) * bell(0.35, 0.6, 1.2) * 0.35
    ping = lambda f, a: mix(tone(np.full(n_of(0.6), f)) * decay(0.6, 0.15, 0.002), tone(np.full(n_of(0.6), f * 2.01)) * decay(0.6, 0.05, 0.002) * 0.4) * a
    return room(r, mix(static(r, 0.3, [(0, 0.2), (0.3, 0.6)]) * 0.4, sweep, at(ping(1175.0, 0.6), 0.3), at(ping(1175.0, 0.75), 0.52), at(ping(1568.0, 0.9), 0.7), at(thump(0.2, 150, 80, 0.05), 0.7) * 0.6), "cave", 0.18)


@sound("champions/capcom_r", "ult")
def resupply(r):
    # The drone thrown up, a call to the ship, and crates down for everyone at 0.4 s and on.
    call = mix(*[at(blip(r, f, 0.06), 0.02 + 0.075 * i) for i, f in enumerate([784, 988, 1175, 1568])])
    down = mix(*[at(crate(r, r.uniform(0.85, 1.15), 0.4), t) * a for t, a in ((0.4, 1.1), (0.5, 0.8), (0.63, 0.75), (0.74, 0.6))])
    return room(r, mix(call * 1.4, rotors(r, 1.7, [(0, 0), (0.3, 1), (0.8, 0.7), (1.7, 0)], 100, [(0, 100), (0.35, 210), (1.7, 130)]) * 1.4, whoosh(r, 0.5, 400, 1900, 0.75) * 0.8, down * 0.8, at(gas(r, 0.6, 2400, 0.8, [(0, 1), (0.6, 0)]), 0.42) * 0.5,
                       at(swell(r, 1.0, [392, 587, 784], None, 1700), 0.45) * 0.4), "hangar", 0.16)


@sound("champions/capcom_pickup", "soft")
def crate_open(r):
    return room(r, mix(strike(r, "steel", 960, 0.1, 0.9, 0.12) * 0.6, at(crate(r, 0.8, 0.25), 0.04) * 0.8, at(gas(r, 0.25, 1900, 0.8), 0.05) * 0.6, at(blip(r, 1568, 0.09, 0.8), 0.12)), "tight")


@sound("champions/capcom_fall", "land")
def fall(r):
    # Signal lost: tone wavers off, the drone drops its crate at 0.68 s and Capcom lands beside it at 0.97 s.
    d = 0.7
    lost = bp(tone(line(d, (0, 1040), (0.3, 1040), (d, 420))), 500, 3400) * slow(r, d, 24, 0, 1) * line(d, (0, 0.6), (d, 0.2)) * 0.6
    return room(r, mix(lost, static(r, 1.0, [(0, 0.3), (0.7, 1), (1.0, 0)]) * 0.5, rotors(r, 0.75, [(0, 0.4), (0.75, 0)], 100, [(0, 150), (0.75, 45)]), at(crate(r, 1.0, 0.45), 0.68) * 0.9,
                       at(mix(thump(0.35, 118, 48, 0.09), cloth(r, 0.3, 1.3), strike(r, "plate", 340, 0.2, 0.6, 0.3) * 0.5) * 1.3, 0.96), at(crate(r, 0.8, 0.2), 1.03) * 0.4), "deck")
