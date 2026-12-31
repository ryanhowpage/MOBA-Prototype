"""Parsec: a jump drive on cargo webbing, coil springs in his boots and a
ship's hatch for a shield. The hatch clangs in everything he does, and the
drive folds space with a deep, tightening hum."""
from build import sound
from studio import *
from kits._pilots import *


def hatch(r, size=1.0, d=0.7):
    """The hatch shield struck: thick, hollow iron with its hinge rattling."""
    return mix(strike(r, "iron", 172 / size, d, 0.75, 0.55), strike(r, "plate", 305 / size, d * 0.6, 0.75, 0.45) * 0.7, thud(0.22, 150 / size, 58, 0.05), at(strike(r, "steel", 1250, 0.12, 0.7, 0.1), 0.03) * 0.25, smack(r, 0.04, 400, 4500, 0.008) * 0.7)


def spring(r, f=300, d=0.35):
    """A coil spring letting go."""
    f = f * (1 + 0.9 * np.exp(-tt(d) / 0.05)) * (1 + 0.05 * tone(np.full(n_of(d), 31.0)))
    return (tone(f) * 0.7 + tone(f * 2.71) * 0.3 + tone(f * 4.9) * 0.12) * decay(d, 0.1, 0.002) * 0.55


def fold(r, d, a=52, b=210, amp=None):
    """The drive folding space: a saw hum that tightens, two notes that don't quite agree."""
    f = glide(d, a, b, 1.4)
    x = lp(tone(f, shape="saw") + tone(f * 1.03, shape="saw"), 1500) * 0.4 + tone(f * 3.0) * 0.2 + bp(pink(r, d), 250, 1300) * np.abs(tone(f * 0.25)) * 0.7
    return x * line(d, *(amp or [(0, 0.2), (d * 0.92, 1), (d, 0)]))


def jets(r, d, amp, size=0.8):
    return mix(fire(r, d, size, amp, 0.3), gas(r, d, 1700, 0.8, amp, 0.25) * 0.5)


@sound("attacks/parsec", "attack", 3)
def attack(r):
    # A right hook with the hatch behind it.
    return room(r, mix(whoosh(r, 0.12, 200, 900, 0.7) * 0.6, at(mix(hatch(r, 0.8 * r.uniform(0.94, 1.06), 0.3), thud(0.2, 170, 56, 0.05)), 0.03)), "tight")


@sound("champions/parsec_q")
def ram(r):
    # Springs, then both jets, 6 m in a quarter second behind the hatch.
    d = 0.6
    return room(r, mix(spring(r, 260, 0.25), hatch(r, 0.8, 0.25) * 0.5, thud(0.3, 140, 48, 0.08), at(jets(r, d, [(0, 0), (0.03, 1), (0.28, 0.9), (d, 0)], 1.0), 0.02) * 1.3,
                       fold(r, 0.36, 90, 260, [(0, 0.4), (0.28, 1), (0.36, 0)]) * 0.7, whoosh(r, 0.45, 220, 1300, 0.6) * 0.8), "deck")


@sound("champions/parsec_q_impact", "hit", 2)
def ram_hit(r):
    return room(r, mix(hatch(r, 0.8, 0.3) * 0.7, smack(r, 0.08, 300, 5500, 0.014) * 0.7, thud(0.3, 150, 50, 0.07), at(spring(r, 260 * r.uniform(0.95, 1.05), 0.6), 0.03) * 2.6), "deck")


@sound("champions/parsec_w")
def provoke(r):
    # The fist hammers the hatch at 0.03 s and again at 0.16 s. "Look at me."
    first = mix(hatch(r, 1.15, 0.9), thud(0.2, 160, 60, 0.05))
    second = mix(hatch(r, 1.02, 1.1) * 1.15, blast(r, 0.6, 115, 42, 0.13) * 0.8)
    return room(r, mix(at(first, 0.02), at(second, 0.155), at(fold(r, 0.5, 130, 60, [(0, 0.7), (0.5, 0)]), 0.16) * 0.5, at(gas(r, 0.5, 2100, 0.8, [(0, 0.8), (0.5, 0)]), 0.18) * 0.25), "hangar", 0.18)


@sound("champions/parsec_e")
def hop(r):
    d = 0.42
    down = mix(thud(0.2, 140, 56, 0.05), strike(r, "plate", 260, 0.2, 0.6, 0.3) * 0.6)
    return room(r, mix(spring(r, 380, 0.35) * 1.3, smack(r, 0.03, 500, 4000, 0.006) * 0.6, at(jets(r, d, [(0, 0), (0.02, 1), (0.16, 0.7), (d, 0)], 0.6), 0.02), at(whoosh(r, 0.3, 350, 1500, 0.4), 0.02) * 0.7, at(down, 0.26) * 0.8, at(spring(r, 300, 0.2), 0.27) * 0.35), "deck")


@sound("champions/parsec_bend")
def bend_ram(r):
    # The boots kick off nothing and the jets swing round: space gives under them.
    d = 0.45
    return room(r, mix(fold(r, 0.3, 240, 95, [(0, 1), (0.3, 0)]) * 1.0, spring(r, 460, 0.25) * 1.1, at(jets(r, d, [(0, 0), (0.02, 1), (0.2, 0.8), (d, 0)], 0.9), 0.04) * 1.2, at(whoosh(r, 0.3, 500, 1900, 0.3), 0.03) * 0.8), "deck")


@sound("champions/parsec_drag", "hit")
def drag_along(r):
    # Whoever he was holding slides along: boots on plate, and the fold that pulls them.
    d = 0.4
    return room(r, mix(fold(r, d, 70, 190, [(0, 0.5), (0.2, 1), (d, 0)]) * 0.9, sweep_filter(pink(r, d), glide(d, 1500, 500), 0.8) * line(d, (0, 0), (0.05, 1), (d, 0)) * 1.2, strike(r, "plate", 230, 0.25, 0.7, 0.3) * 0.5), "deck")


@sound("champions/parsec_r", "ult")
def parsec_jump(r):
    # Crouched until 0.15 s, gone by 0.3 s, and the drive keeps folding until he lands at 1.5 s.
    crouch = mix(hatch(r, 0.9, 0.3) * 0.5, spring(r, 170, 0.2)[::-1] * 0.8, fold(r, 0.16, 60, 170) * 0.8)
    launch = mix(blast(r, 0.9, 120, 36, 0.22) * 1.2, spring(r, 240, 0.5) * 0.9, jets(r, 1.1, [(0, 0), (0.03, 1), (0.4, 0.6), (1.1, 0)], 1.6) * 1.4, whoosh(r, 0.7, 250, 2200, 0.35) * 0.8)
    away = fold(r, 1.28, 80, 420, [(0, 0.15), (0.4, 0.35), (1.2, 1.0), (1.28, 0)]) * 0.75
    fall_ = whoosh(r, 0.55, 2400, 500, 0.85, 1.0, 0.6) * 0.6
    return room(r, mix(crouch, at(launch, 0.15), at(away, 0.2), at(fall_, 0.93)), "hangar", 0.16)


@sound("champions/parsec_land", "ult_land")
def jump_land(r):
    hit = mix(smack(r, 0.12, 200, 6000, 0.022), blast(r, 1.6, 118, 28, 0.4) * 1.3, hatch(r, 1.4, 1.5) * 1.1)
    snap = fold(r, 0.45, 420, 45, [(0, 1), (0.45, 0)]) * 0.7
    return room(r, mix(hit, snap, at(rubble(r, 1.2, 380, [(0, 90), (0.5, 40), (1.2, 5)], "plate"), 0.06) * 0.6, at(rubble(r, 1.1, 480), 0.05) * 0.6, at(jets(r, 0.7, [(0, 1), (0.7, 0)], 1.2), 0.02) * 0.7), "hangar", 0.22)


@sound("champions/parsec_passive_dash_guard", "soft")
def dash_guard(r):
    # Hatch plates coming up around him: three dogs thrown in a row.
    dogs = mix(*[at(mix(strike(r, "plate", 360 + 50 * i, 0.18, 0.7, 0.3), strike(r, "steel", 1100 + 140 * i, 0.12, 0.8, 0.12) * 0.4), 0.06 * i) for i in range(3)])
    return room(r, mix(dogs, at(hatch(r, 0.85, 0.35), 0.19) * 0.6), "tight")


@sound("champions/parsec_fall", "land")
def fall(r):
    # The jets cough in bursts until 0.8 s, the hatch slides off his arm, he goes down at 1.1 s and it lands after him.
    d = 0.9
    cough = jets(r, d, [(0, 1), (0.8, 0.3), (d, 0)], 0.8) * (np.maximum(0, tone(np.full(n_of(d), 6.9))) ** 0.5)
    wind = fold(r, 1.0, 180, 34, [(0, 0.8), (1.0, 0)]) * 0.6
    drop = mix(hatch(r, 1.1, 0.9), smack(r, 0.05, 300, 4000, 0.01))
    spin = mix(*[at(strike(r, "iron", 176 * r.uniform(0.99, 1.01), 0.3, 0.6, 0.35), 0.5 * (1 - 0.76 ** i)) * 0.72 ** i for i in range(8)]) * 0.5
    return room(r, mix(cough, wind, at(mix(thud(0.4, 115, 42, 0.1), strike(r, "plate", 210, 0.3, 0.6, 0.35)), 1.05) * 1.2, at(drop, 1.16), at(spin, 1.3)), "deck")


@sound("bodies/parsec_loop", "loop", 1, True)
def drive_idle(r):
    d = 6.6
    hum = lp(tone(np.full(n_of(d), 62.0), shape="saw") + tone(np.full(n_of(d), 63.0), shape="saw"), 1300) * 0.6
    hum = hp(hum, 110)
    return mix(hum, bp(pink(r, d), 260, 900) * slow(r, d, 2.2, 0.1, 0.5), tone(np.full(n_of(d), 372.0)) * slow(r, d, 1.1, 0.05, 0.22))
