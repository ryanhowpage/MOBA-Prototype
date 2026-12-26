"""War Rhino (Breach): hooves on stone, a snort, falling masonry, and one iron
boom when the horn meets the gate."""
from build import sound
from studio import *
from kits.skins._fire_rock import *

ID = "skins/breach_war_rhino_"


def hoof(r, k=1.0):
    """One great foot on flagstones."""
    return mix(thud(0.16, 165, 62, 0.04), strike(r, "stone", 310 * k, 0.1, 0.7, 1.4) * 0.8, bp(white(r, 0.06), 300, 1800) * decay(0.06, 0.015) * 0.8)


def gallop(r, times, amp=None):
    """Hooves at the given times, two and two."""
    a = amp or [1.0] * len(times)
    return mix(*[at(hoof(r, r.uniform(0.85, 1.2)) * a[i], t) for i, t in enumerate(times)])


def snort(r, d=0.3, k=1.0):
    """Air through a very big nose."""
    env = line(d, (0, 0), (0.03, 1), (d * 0.5, 0.6), (d, 0))
    air = bp(white(r, d), 380 * k, 1500 * k) * 2.2 + bp(white(r, d), 1800, 5200) * 0.6
    flutter = 0.6 + 0.4 * tone(glide(d, 46, 30))
    return mix(air * flutter * env, throat(r, d, glide(d, 80 * k, 52 * k), (260, 560, 1200), 0.6, [(0, 0.6), (d * 0.4, 0.8), (d, 0)]) * 0.5)


def gate(r, d=1.0, f=118):
    """The iron boom: a gate as tall as a house, struck once."""
    return mix(*[strike(r, "iron", f * q, d, 0.9, 0.5) * k for q, k in ((1, 1.0), (1.48, 0.7), (2.13, 0.55), (3.2, 0.35))], burst(r, min(d, 0.8), 112, 40, 0.17) * 0.9, smack(r, 0.07, 300, 5000, 0.013))


@sound(ID + "attack", "attack", 3)
def attack(r):
    k = r.uniform(0.93, 1.08)
    return room(r, mix(snort(r, 0.14, 1.2) * 0.4, whoosh(r, 0.14, 120, 520, 0.7) * 0.7, at(mix(strike(r, "iron", 235 * k, 0.35, 0.85, 0.28), thud(0.24, 160, 52, 0.06) * 1.1, stone(r, 260 * k, 0.5), smack(r, 0.04, 500, 4800, 0.008)), 0.045)), "deck")


@sound(ID + "q")
def charge(r):
    # Head down, one snort, and he is away by 0.085 s with the floor shaking.
    times = (0.085, 0.13, 0.215, 0.255, 0.335, 0.375, 0.455, 0.49)
    return room(r, mix(snort(r, 0.2), gallop(r, times, [1.1, 0.9, 1.0, 0.8, 0.9, 0.7, 0.7, 0.5]) * 1.1, at(whoosh(r, 0.5, 130, 760, 0.35, 0.9, 1.0), 0.06) * 0.9, at(rubble(r, 0.45, 520), 0.1) * 0.5), "deck")


@sound(ID + "q_land", "land")
def horn_home(r):
    # The horn goes in and stones come out of the wall.
    return room(r, mix(gate(r, 0.7, 150) * 0.8, stone(r, 170, 1.2), at(tumble(r, 0.6, 14, 270), 0.03) * 0.8, at(rubble(r, 0.6, 420), 0.05) * 0.5), "deck", 0.16)


@sound(ID + "w")
def stamp(r):
    # Up on the hind legs, and both feet hit the floor at 0.05 s; the flagstones jump outward in rings.
    rings = mix(*[at(mix(*[at(stone(r, 240 * r.uniform(0.85, 1.4)), r.uniform(0, 0.03)) for _ in range(4)]), 0.09 + 0.09 * i) * (0.7 - 0.17 * i) for i in range(3)])
    return room(r, mix(snort(r, 0.12, 1.1) * 0.4, at(mix(burst(r, 0.8, 120, 38, 0.18) * 1.2, hoof(r) * 1.2, at(hoof(r, 1.2), 0.018), smack(r, 0.06, 250, 3500, 0.013)), 0.05), rings, at(rubble(r, 0.6, 360), 0.1) * 0.5), "deck")


@sound(ID + "e")
def rampart(r):
    # Shields slam up round him by 0.2 s, one after another, and a bar drops across the back.
    ups = mix(*[at(mix(strike(r, "iron", 290 * 1.05 ** i, 0.3, 0.8, 0.2), strike(r, "wood", 170 * 1.04 ** i, 0.16, 0.8, 1.5) * 0.8), 0.03 + 0.03 * i) * (0.6 + 0.05 * i) for i in range(6)])
    bar = mix(strike(r, "wood", 105, 0.4, 0.8, 2.0), strike(r, "iron", 175, 0.6, 0.8, 0.35) * 0.8, thud(0.26, 145, 52, 0.07))
    return room(r, mix(whoosh(r, 0.16, 140, 600, 0.6) * 0.5, ups, at(bar, 0.24) * 1.2, at(snort(r, 0.35, 0.9), 0.42) * 0.45), "deck")


@sound(ID + "r", "ult")
def siege(r):
    # He bellows and goes at 0.04 s; four strides, harder and harder, all the way to the gate.
    d = 1.0
    roar = throat(r, d, line(d, (0, 70), (0.1, 118), (0.5, 96), (d, 56)), (360, 820, 1700), 0.8, [(0, 0.5), (0.06, 1), (0.5, 0.8), (d, 0)])
    times = [0.04 + 0.095 * i + (0.0 if i % 2 == 0 else -0.045) for i in range(1, 11)]
    return room(r, mix(roar * 0.9, gallop(r, times, [0.7 + 0.05 * i for i in range(10)]) * 1.3, whoosh(r, 0.9, 110, 700, 0.6, 0.8, 1.2), at(rubble(r, 0.8, 420), 0.1) * 0.5, at(strike(r, "iron", 196, 1.1, 0.6, 0.4), 0.03) * 0.5), "deck", 0.17)


@sound(ID + "r_land", "ult_land")
def gate_falls(r):
    # One iron boom; the gate breaks, and the gatehouse comes down after it.
    towers = mix(tumble(r, 1.1, 30, 210, 1.0, 0.45), at(rubble(r, 1.0, 330), 0.05) * 0.7)
    beam = mix(strike(r, "wood", 82, 0.7, 0.8, 2.2), groan(r, 0.35, glide(0.35, 150, 60), 0.8, [(0, 1), (0.35, 0)], (180, 420, 900)) * 0.6)
    return room(r, mix(gate(r, 1.25, 104) * 1.5, at(towers, 0.09), at(beam, 0.16) * 0.8, at(burst(r, 0.7, 100, 38, 0.17), 0.45) * 0.6), "hangar", 0.2)


@sound(ID + "passive", "soft", 2)
def one_more_stone(r):
    # Two stones set themselves on the wall he carries.
    k = r.uniform(0.95, 1.06)
    return room(r, mix(stone(r, 260 * k), at(stone(r, 330 * k), 0.075) * 0.8, at(strike(r, "iron", 420 * k, 0.4, 0.5, 0.3), 0.08) * 0.4), "deck")


@sound(ID + "fall", "land")
def fall(r):
    # One knee at 0.3 s; he pushes up once more, falls on his face at 1.18 s, and the two towers land at 1.34 and 1.4 s and bounce.
    knee = mix(thud(0.24, 150, 55, 0.06), stone(r, 210, 0.9), strike(r, "plate", 260, 0.3, 0.7, 0.4) * 0.5)
    down = mix(burst(r, 0.7, 112, 38, 0.17) * 1.1, gate(r, 0.7, 132) * 0.6, tumble(r, 0.3, 9, 230) * 0.8)
    towers = mix(*[at(mix(stone(r, f), strike(r, "wood", f * 0.6, 0.15, 0.7, 1.4) * 0.5), t) * k for f, t, k in ((230, 1.34, 0.8), (260, 1.40, 0.7), (330, 1.53, 0.4), (350, 1.57, 0.35))])
    return room(r, mix(snort(r, 0.28, 0.85) * 0.5, at(knee, 0.3) * 0.45, at(snort(r, 0.45, 0.75), 0.5) * 0.55, at(down, 1.18) * 1.6, towers), "deck")
