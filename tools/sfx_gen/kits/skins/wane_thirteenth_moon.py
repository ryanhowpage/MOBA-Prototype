"""Thirteenth Moon (Wane): a clock at sea, a tide and a soft low hum. The clock
keeps time under everything she does; with each form it strikes once more."""
from kits.skins._midnight import *

ID = "skins/wane_thirteenth_moon_"
HUM = 138.6


def bell_(r, f=415.3, d=1.0, ring=0.16):
    """The clock's own bell, small and a little dull."""
    return strike(r, "bell", f, d, 0.55, ring, 0.004)


def silver(r, d, amp=None):
    return shimmer(r, d, [1108.7, 1480.0, 1661.2, 2217.5], amp, 16)


@by_form(ID + "attack", "attack", (1, 3), 2)
def attack(r, f):
    k = r.uniform(0.94, 1.07)
    more = strike(r, "glass", 1480 * k, 0.35, 0.7, 0.2) * 0.6 if f == 3 else np.zeros(1)
    return room(r, mix(clock(r, 640 * k) * 1.0, whoosh(r, 0.17, 480, 2200, 0.35, 1.4, 0.3) * 0.8, tide(r, 0.24, None, 500, 2200, 0.3) * 0.7, thud(0.14, 185, 82, 0.036) * 0.7, more), "tight")


@sound(ID + "q")
def dark_wave(r):
    # Tick, and a wave goes out with the new moon on it.
    return room(r, mix(clocks(r, (0.0, 0.17, 0.34), 620) * 0.8, tide(r, 0.8, None, 300, 2100, 0.28) * 1.4, hum(r, 0.8, HUM * 1.5, [(0, 0), (0.06, 1), (0.8, 0)]) * 0.9, thud(0.26, 150, 58, 0.07) * 0.8), "deck", 0.2)


@sound(ID + "q_impact", "hit", 2)
def dark_wave_hit(r):
    return room(r, mix(thud(0.26, 170, 56, 0.07), smack(r, 0.05, 420, 4200, 0.011), tide(r, 0.32, [(0, 0.4), (0.03, 1), (0.32, 0)], 400, 2300, 0.2) * 1.1, bell_(r, 830.6 * r.uniform(0.99, 1.01), 0.35, 0.05) * 0.5), "deck")


@sound(ID + "w")
def pool(r):
    # The clock's bell; at 0.25 s the floor is night water, and it laps.
    laps = mix(at(tide(r, 0.75, None, 260, 1500, 0.3), 0.2), at(tide(r, 0.7, None, 240, 1100, 0.4), 0.75) * 0.6)
    return room(r, mix(clock(r, 600), at(bell_(r, 415.3, 1.1), 0.24) * 0.8, laps * 1.4, at(thud(0.35, 125, 48, 0.1), 0.24), at(hum(r, 1.0, HUM, [(0, 0), (0.15, 1), (1.0, 0)]), 0.24) * 0.9), "deck", 0.2)


@sound(ID + "e")
def gate(r):
    # She steps out through the moon. Behind her the clock runs faster and faster to the end.
    ts = [0.0]
    while ts[-1] < 0.86:
        ts.append(ts[-1] + 0.17 - 0.13 * ts[-1])
    rise = hum(r, 1.0, HUM, [(0, 0.3), (0.9, 1), (1.0, 0)])
    return room(r, mix(clocks(r, ts, 640) * 0.9, tide(r, 0.45, None, 400, 2400, 0.25) * 1.2, at(suck(r, 0.7, 180, 1700, 2.0), 0.25) * 0.5, rise * 0.7, bell_(r, 554.4, 0.6, 0.08) * 0.5), "deck")


@sound(ID + "e_land", "land")
def moon_falls(r):
    # Thirteen, and it comes down on the water.
    return cut(room(r, mix(burst(r, 0.6, 135, 45, 0.15), bell_(r, 277.2, 1.2, 0.22) * 1.0, tide(r, 0.8, [(0, 0.5), (0.04, 1), (0.8, 0)], 320, 2700, 0.15) * 1.5, shards(r, 0.45, [(0, 90), (0.45, 6)], 1700, None, 0.45, "glass") * 0.6), "hangar", 0.18), 1.35, 0.4)


@by_form(ID + "r", "ult", (1, 2, 3))
def no_moon(r, f):
    # The hum comes up, the clock strikes one, two or three, and then it stops.
    d = 1.4 + 0.15 * f
    bells = mix(*[at(bell_(r, (277.2, 369.99, 415.3)[i], 1.1, 0.2), 0.06 + 0.24 * i) for i in range(f)])
    out = tide(r, d, [(0, 0), (0.12, 1), (d * 0.6, 0.6), (d, 0)], 200, 1900, 0.3)
    low = hum(r, d, HUM, [(0, 0), (0.2, 1), (d * 0.7, 0.8), (d, 0)])
    return cut(room(r, mix(burst(r, 0.7, 115, 42, 0.18) * 0.9, clocks(r, [0.12 * i for i in range(5 + f)], 560) * 0.6, bells, out * 1.3, low * 1.1, silver(r, d * 0.8, [(0, 0.2), (0.3, 1), (d * 0.8, 0)]) * 0.25 * f), "hangar", 0.22), d + 0.25, 0.4)


@sound(ID + "passive", "soft")
def eyes_adjust(r):
    return room(r, mix(clocks(r, (0.0, 0.11), 700) * 0.7, hum(r, 0.55, HUM * 2, [(0, 0), (0.05, 1), (0.55, 0)]) * 0.8, tide(r, 0.45, None, 500, 1700, 0.35) * 0.8), "deck")


@sound(ID + "fall", "land")
def fall(r):
    # The clock runs down, each tick later than the last. She looks up, kneels at 0.86 s,
    # draws the cloak over at 1.14 s and is down at 1.5 s as the tide goes out.
    slow_ = clocks(r, (0.0, 0.14, 0.32, 0.56, 0.88, 1.28), 580)
    return room(r, mix(slow_ * 0.6, hum(r, 1.4, HUM, [(0, 0.7), (0.5, 1), (1.4, 0)]) * 0.6, at(mix(thud(0.24, 145, 62, 0.06), cloth(r, 0.25, 0.8)), 0.85) * 0.7, at(cloth(r, 0.35, 1.3), 1.0) * 0.9, at(mix(thud(0.34, 118, 48, 0.09) * 1.5, cloth(r, 0.3, 1.1), bell_(r, 277.2, 0.6, 0.10) * 0.5), 1.49) * 1.15, at(tide(r, 0.7, [(0, 0.3), (0.2, 1), (0.7, 0)], 260, 1300, 0.2), 1.35) * 0.8), "deck", 0.2)
