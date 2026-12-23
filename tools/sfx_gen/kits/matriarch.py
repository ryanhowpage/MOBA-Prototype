"""Matriarch: four tons of old elephant, a brass voice, glass tusks and a wooden seat."""
from build import sound
from studio import *


def call(r, d, f, amp, rough=0.5, air=0.35):
    """An elephant's trumpet: lips buzzing down two meters of trunk. `f` is
    the pitch over time, `rough` how much it tears."""
    f = f * (1 + 0.012 * np.sin(2 * np.pi * 6.2 * tt(d)) + 0.02 * slow(r, d, 18, -1, 1))
    buzz = tone(f, shape="saw") * 0.75 + tone(f * 1.006, shape="saw", ph=1.3) * 0.45
    # The tear: the buzz drops out unevenly, faster than the ear can count.
    tear = 1 - rough * slow(r, d, 75, 0, 1) ** 2
    x = drive(buzz * tear + pink(r, d) * air * 0.6, 2.4)
    y = bp(x, 380, 820, 1) + bp(x, 1050, 1750, 1) * 1.15 + bp(x, 2300, 3400, 1) * 0.75
    return y * line(d, *amp)


def foot(r, size=1.0, d=0.6):
    """One round foot coming down on deck plate."""
    return mix(thump(0.45, 118 / size, 36, 0.11, 1.8) * 1.1, strike(r, "plate", 150 / size, d, 0.55, 0.7) * 0.8, strike(r, "stone", 190 / size, 0.3, 0.7, 1.0) * 0.6,
               smack(r, 0.06, 300, 2600, 0.014) * 0.6)


def dust(r, d, amp=None):
    """Vael's dust: a hiss with small glass in it."""
    amp = amp or [(0, 0), (d * 0.2, 1), (d, 0)]
    return mix(gas(r, d, 2100, 0.6, amp, 0.6) * 0.6, shimmer(r, d, (1480, 1976, 2637), amp, 16) * 0.5)


def creak(r, d=0.35, f=95):
    """The old seat taking weight."""
    return mix(groan(r, d, glide(d, f, f * 1.5), 0.8, [(0, 0), (0.05, 1), (d, 0)], (420, 980, 1850)) * 0.8, strike(r, "wood", 310, 0.25, 0.7, 1.4) * 0.7)


def snort(r, d=0.4):
    return bp(pink(r, d), 260, 1900, 1) * slow(r, d, 34, 0.3, 1.0) * line(d, (0, 0), (0.05, 1), (d * 0.5, 0.6), (d, 0)) * 1.6


@sound("attacks/matriarch", "attack", 3)
def attack(r):
    # A swing of the head, then glass tusks.
    return cut(room(r, mix(whoosh(r, 0.3, 130, 760, 0.45) * 0.7, snort(r, 0.25) * 0.4,
                           at(mix(thump(0.3, 135, 48, 0.08, 1.6) * 0.9, strike(r, "glass", r.uniform(560, 660), 0.4, 0.7, 0.25) * 0.42, smack(r, 0.06, 400, 3600, 0.014) * 0.7), 0.1)), "deck"), 0.66, 0.15)


@sound("champions/matriarch_attack", "attack")
def ram_light(r):
    # The swing alone, for anything that asks for her attack by name.
    return cut(room(r, mix(snort(r, 0.3) * 0.7, whoosh(r, 0.32, 120, 640, 0.4), at(mix(thump(0.28, 128, 46, 0.08, 1.6), strike(r, "glass", 540, 0.35, 0.7, 0.25) * 0.4), 0.11)), "deck"), 0.64, 0.15)


@sound("champions/matriarch_passive", "soft", 2)
def passive(r):
    # She has seen someone run: a snort, and the dust lifts off her ears.
    return room(r, mix(snort(r, 0.45), groan(r, 0.5, glide(0.5, 38, 62), 0.5, [(0, 0), (0.12, 1), (0.5, 0)], (150, 340, 700)) * 0.6, at(dust(r, 0.6), 0.08) * 0.8), "deck")


@sound("champions/matriarch_ram", "hit", 2)
def ram(r):
    return room(r, mix(strike(r, "glass", 740, 0.35, 0.8, 0.4) * 0.6, thump(0.25, 160, 60, 0.06) * 0.8, dust(r, 0.3, [(0, 1), (0.3, 0)]) * 0.7), "tight")


@sound("champions/matriarch_q")
def kick(r):
    # Weight forward, then both back feet through hollow metal at 0.1 s.
    ring = mix(strike(r, "iron", 104, 1.0, 0.75, 0.9), strike(r, "plate", 163, 0.8, 0.8, 0.9) * 0.7)
    return room(r, mix(whoosh(r, 0.28, 120, 900, 0.35) * 0.7, at(foot(r, 1.05), 0.1) * 1.1, at(foot(r, 0.95), 0.125) * 0.8, at(ring, 0.1) * 0.8,
                       at(rubble(r, 0.6, 480), 0.14) * 0.5, at(dust(r, 0.6, [(0, 1), (0.6, 0)]), 0.12) * 0.6), "hangar", 0.18)


@sound("champions/matriarch_q_impact", "hit", 2)
def kick_hit(r):
    return room(r, mix(foot(r, 0.85, 0.35), smack(r, 0.1, 300, 3200, 0.02) * 0.8), "deck")


@sound("champions/matriarch_w")
def rear(r):
    # Half a second of breath going in while the front feet leave the deck.
    d = 0.52
    breath = sweep_filter(pink(r, d), glide(d, 320, 1500), 1.4) * line(d, (0, 0), (0.06, 0.7), (0.42, 1), (d, 0)) * 1.6
    return room(r, mix(breath, groan(r, d, glide(d, 46, 84), 0.7, [(0, 0.3), (0.35, 1), (d, 0)], (170, 380, 860)) * 0.8, creak(r, 0.3, 80) * 0.45, at(cloth(r, 0.25, 0.9), 0.05) * 0.5), "deck")


@sound("champions/matriarch_call", "land")
def trumpet(r):
    # The stamp and the call together, then the hall gives it back.
    d = 1.25
    f = line(d, (0, 330), (0.07, 520), (0.3, 610), (0.75, 560), (1.05, 430), (d, 300))
    voice = call(r, d, f, [(0, 0), (0.03, 1), (0.8, 0.9), (1.1, 0.35), (d, 0)], 0.55)
    echo = lp(voice, 1500, 1)
    return room(r, mix(foot(r, 1.15) * 1.0, boom(r, 0.7, 92, 36, 0.2) * 0.6, voice * 1.25, at(echo, 0.33) * 0.32, at(echo, 0.62) * 0.15, at(dust(r, 0.8), 0.02) * 0.4), "hangar", 0.24)


@sound("champions/matriarch_w_impact", "hit", 2)
def call_hit(r):
    # The scare: a shiver of glass, dropping away.
    return room(r, mix(dust(r, 0.4, [(0, 1), (0.4, 0)]), tone(glide(0.35, 900, 280)) * decay(0.35, 0.09) * 0.3, thump(0.2, 120, 60, 0.05) * 0.5), "deck")


@sound("champions/matriarch_e")
def ride(r):
    # The run: rolling weight that picks up, wood working, dust off both sides.
    d = 0.75
    roll = mix(*[at(foot(r, 0.95 + 0.05 * (i % 2), 0.25), t) * (0.6 + 0.08 * i) for i, t in enumerate((0.0, 0.12, 0.22, 0.31, 0.39, 0.46, 0.53))])
    return room(r, mix(roll * 0.85, whoosh(r, d, 110, 620, 0.55) * 0.8, creak(r, 0.4, 88) * 0.6, at(creak(r, 0.3, 118), 0.27) * 0.5,
                       dust(r, d, [(0, 0.4), (0.3, 1), (d, 0)]) * 0.6), "deck")


@sound("champions/matriarch_e_impact", "hit", 2)
def ride_hit(r):
    return room(r, mix(foot(r, 0.9, 0.3) * 0.9, strike(r, "glass", 610, 0.25, 0.6, 0.35) * 0.4, whoosh(r, 0.2, 200, 900, 0.3) * 0.5), "deck")


@sound("champions/matriarch_lift", "soft")
def lift(r):
    # Someone lands in the seat: wood, straps, the two lamps knocking.
    return room(r, mix(creak(r, 0.4, 105), at(strike(r, "wood", 240, 0.3, 0.8, 1.6), 0.07), at(cloth(r, 0.2, 0.7), 0.05) * 0.6,
                       at(strike(r, "steel", 1320, 0.4, 0.4, 0.35), 0.1) * 0.35, at(strike(r, "steel", 1490, 0.4, 0.4, 0.35), 0.17) * 0.25), "tight")


@sound("champions/matriarch_r", "ult")
def stampede(r):
    # One stamp at 0.25 s and the call; thirteen come at 0.6 s, pass, and go.
    d = 2.6
    f = line(1.0, (0, 300), (0.08, 470), (0.35, 560), (0.8, 480), (1.0, 330))
    voice = call(r, 1.0, f, [(0, 0), (0.04, 1), (0.6, 0.85), (1.0, 0)], 0.6)
    far = lp(call(r, 0.8, line(0.8, (0, 380), (0.2, 640), (0.8, 420)), [(0, 0), (0.1, 1), (0.8, 0)], 0.4), 1300, 1)
    feet = scatter(r, 1.75, [(0, 9), (0.5, 26), (1.1, 24), (1.75, 5)], lambda q: foot(q, q.uniform(0.85, 1.25), 0.22) * q.uniform(0.5, 1.0),
                   [(0, 0.25), (0.45, 1), (1.05, 0.9), (1.75, 0.15)], 0.5)
    under = lp(pink(r, 1.9), 260, 2) * line(1.9, (0, 0), (0.6, 1), (1.1, 0.9), (1.9, 0)) * 2.2
    return cut(room(r, mix(snort(r, 0.3) * 0.7, at(foot(r, 1.2), 0.22) * 1.1, at(voice, 0.27) * 1.0, at(feet, 0.55) * 0.8, at(under, 0.5) * 0.7, at(rubble(r, 1.5, 360), 0.65) * 0.5,
                           at(far, 0.95) * 0.45, at(dust(r, 1.7, [(0, 0), (0.5, 1), (1.7, 0)]), 0.55) * 0.7), "hangar", 0.2), d + 0.35, 0.3)


@sound("champions/matriarch_r_impact", "hit", 2)
def herd_hit(r):
    return room(r, mix(foot(r, 1.1, 0.35), at(foot(r, 0.95, 0.3), 0.07) * 0.7, dust(r, 0.45, [(0, 1), (0.45, 0)]) * 0.7), "deck")


@sound("champions/matriarch_fall", "land")
def fall(r):
    # The front knees at 0.55 s, then all of her at 1.0 s, with the lamps and the seat.
    sigh = call(r, 0.8, line(0.8, (0, 380), (0.2, 330), (0.8, 170)), [(0, 0), (0.05, 0.8), (0.4, 0.5), (0.8, 0)], 0.8, 0.8)
    return room(r, mix(sigh * 0.55, at(foot(r, 1.0, 0.4), 0.55) * 0.42, at(foot(r, 1.05, 0.4), 0.6) * 0.3,
                       at(mix(thump(0.7, 98, 32, 0.2, 1.8) * 1.2, strike(r, "plate", 112, 0.9, 0.7, 0.9), boom(r, 0.7, 80, 32, 0.18) * 0.5, smack(r, 0.09, 260, 2800, 0.02) * 0.9), 1.0) * 1.7,
                       at(strike(r, "wood", 210, 0.35, 0.8, 1.6), 1.03) * 0.9, at(creak(r, 0.4, 76), 1.08) * 0.5, at(strike(r, "steel", 1180, 0.5, 0.5, 0.4), 1.07) * 0.35,
                       at(rubble(r, 0.5, 520), 1.04) * 0.4, at(dust(r, 0.9, [(0, 1), (0.9, 0)]), 1.05) * 0.5), "deck")


@sound("champions/matriarch_death", "land")
def last_call(r):
    # One long falling call, and nobody left to answer it.
    d = 1.5
    f = line(d, (0, 420), (0.15, 500), (0.6, 380), (1.1, 240), (d, 160))
    voice = call(r, d, f, [(0, 0), (0.05, 1), (0.6, 0.8), (1.1, 0.35), (d, 0)], 0.7, 0.55)
    return room(r, mix(voice, at(dust(r, 1.2, [(0, 0), (0.3, 1), (1.2, 0)]), 0.7) * 0.6), "hangar", 0.26)
