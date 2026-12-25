"""Lagrange: a station keeper. A heavy gyroscope, marker buoys, mooring cable and docking hardware."""
from build import sound
from studio import *


def gyro(r, d, a=60, b=60, amp=None):
    """The ring spinning: a smooth whirr with a wobble in it."""
    f = glide(d, a, b) if a != b else np.full(n_of(d), float(a))
    x = tone(f * 4) * 0.5 + tone(f * 6.01) * 0.35 + lp(tone(f * 2, shape="saw"), 900) * 0.4 + bp(pink(r, d), 300, 1600) * (0.4 + 0.6 * np.maximum(0, tone(f * 0.5))) * 0.7
    return x * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def buoy(r, f=349, d=1.2):
    """A channel marker's bell."""
    return mix(strike(r, "bell", f, d, 0.55, 0.8), strike(r, "steel", f * 2.76, d * 0.4, 0.6, 0.3) * 0.3)


def dock(r, size=1.0, d=0.6):
    """Docking clamps: a tight, sealed clunk."""
    return mix(strike(r, "iron", 190 / size, d, 0.7, 0.3), strike(r, "steel", 470 / size, d * 0.6, 0.8, 0.15) * 0.4, thump(0.32, 135 / size, 46, 0.085), gas(r, 0.16, 1500, 0.8) * 0.4)


def cable(r, d, amp=None):
    """Wire rope running over a drum."""
    return mix(scatter(r, d, 95, lambda q: strike(q, "steel", q.uniform(700, 1500), 0.035, 0.9, 0.08), amp, 0.3) * 0.5, bp(pink(r, d), 400, 1800) * line(d, *(amp or [(0, 1), (d, 1)])) * 0.6)


@sound("attacks/lagrange", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.13, 130, 560, 0.78) * 0.6, at(dock(r, 0.85, 0.35), 0.03), gyro(r, 0.3, 70, 50) * 0.35), "deck")


@sound("champions/lagrange_q")
def lock_point(r):
    # The gauntlet comes down like a mallet on a stake; the gyro spins up around the point until 0.6 s.
    return room(r, mix(at(mix(strike(r, "steel", 330, 0.6, 0.9, 0.6), thump(0.25, 160, 58, 0.06)), 0.07), at(gyro(r, 0.55, 45, 170, [(0, 0.2), (0.5, 1), (0.55, 0)]), 0.08) * 1.3, at(suck(r, 0.52, 160, 1300, 1.8), 0.08) * 0.8,
                       *[at(buoy(r, 523, 0.3) * 0.5, 0.2 + 0.13 * i) for i in range(3)]), "deck")


@sound("champions/lagrange_q_land", "land")
def lock_point_land(r):
    return room(r, mix(dock(r, 1.3, 0.9) * 1.2, boom(r, 0.9, 98, 38, 0.2) * 0.9, buoy(r, 220, 1.4) * 0.6, gyro(r, 0.5, 150, 30, [(0, 1), (0.5, 0)]) * 0.5), "hangar", 0.16)


@sound("champions/lagrange_w")
def co_orbit(r):
    # An arm out to the ally wherever they are: a call, and the answer from far away.
    return room(r, mix(gyro(r, 0.8, 90, 180, [(0, 0), (0.2, 1), (0.8, 0)]) * 0.5, buoy(r, 784, 0.9) * 1.2, at(buoy(r, 1175, 1.2), 0.26) * 0.8, at(swell(r, 1.0, [392, 587, 784], None, 2400), 0.15) * 0.5), "cave", 0.22)


@sound("champions/lagrange_e")
def mooring_line(r):
    # The shoulder buoy goes out on its line at 0.08 s and the drum hauls her after it.
    return room(r, mix(dock(r, 0.7, 0.25) * 0.6, at(mix(whoosh(r, 0.3, 260, 1500, 0.2, 1.4, 0.4), gas(r, 0.25, 1800, 0.8) * 0.5), 0.07), at(cable(r, 0.6, [(0, 1), (0.25, 0.4), (0.35, 1), (0.6, 0.2)]), 0.08) * 1.2, at(buoy(r, 440, 0.7), 0.24) * 0.7, at(groan(r, 0.35, glide(0.35, 60, 130), 0.6, None, (260, 600, 1300)), 0.26) * 0.5), "deck")


@sound("champions/lagrange_e_impact", "hit", 2)
def mooring_hit(r):
    return room(r, mix(dock(r, 0.95, 0.5) * 1.1, buoy(r, 330, 0.6) * 0.5, smack(r, 0.06, 400, 4000, 0.015) * 0.7), "deck")


@sound("champions/lagrange_r", "ult")
def transfer_orbit(r):
    # Fins open, and two seconds of the gyro running up to launch.
    d = 2.0
    calls = mix(*[at(buoy(r, 392 * 2 ** (i / 12 * 2), 0.5) * (0.2 + 0.13 * i), t) for i, t in enumerate([0.25, 0.75, 1.15, 1.45, 1.67, 1.83])])
    fins = mix(*[at(dock(r, 0.6, 0.2) * 0.2, 0.02 + 0.07 * i) for i in range(3)])
    burn = sweep_filter(pink(r, d), glide(d, 120, 1100, 1.6), 0.9, "lp") * line(d, (0, 0.03), (1.0, 0.3), (1.9, 1), (d, 0.3)) * 1.8
    away = mix(boom(r, 1.0, 130, 34, 0.28), whoosh(r, 0.8, 300, 1700, 0.12, 0.9, 0.9))
    return room(r, mix(fins, gyro(r, d, 38, 210, [(0, 0.08), (0.8, 0.35), (1.9, 1), (d, 0)]) * 1.0, burn, calls, at(away, 1.97) * 0.9), "hangar", 0.16)


@sound("champions/lagrange_r_land", -14.0)
def transfer_ring(r):
    # The ring on the floor, under her own landing.
    return room(r, mix(boom(r, 1.2, 74, 30, 0.34), at(rubble(r, 0.6, 420, None, "plate"), 0.03) * 0.4), "hangar", 0.16)


@sound("champions/lagrange_land", "ult_land")
def transfer_land(r):
    return room(r, mix(dock(r, 1.6, 1.4) * 1.3, smack(r, 0.1, 250, 5000, 0.02), boom(r, 1.3, 105, 34, 0.3), buoy(r, 165, 2.0) * 0.6, gyro(r, 0.8, 190, 30, [(0, 1), (0.8, 0)]) * 0.5, at(gas(r, 0.8, 1300, 0.7), 0.15) * 0.4), "hangar", 0.2)


@sound("champions/lagrange_fall", "land")
def fall(r):
    # She sinks where she stands, the gyro winding down to a clatter; flat at 1.02 s.
    ring = mix(*[at(strike(r, "steel", 415 * r.uniform(0.98, 1.02), 0.4, 0.7, 0.4), 1.1 + 0.5 * (1 - 0.8 ** i)) * 0.78 ** i for i in range(9)]) * 0.7
    return room(r, mix(gyro(r, 1.15, 80, 12, [(0, 1), (1.15, 0)]) * 1.1, gas(r, 1.0, 1200, 0.7, [(0, 0.8), (1.0, 0)]) * 0.4, at(dock(r, 1.35, 0.9) * 1.2, 1.02), ring, at(buoy(r, 294, 1.0), 1.25) * 0.35), "deck")
