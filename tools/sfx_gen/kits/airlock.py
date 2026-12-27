"""Airlock: a station's outer door on legs. Hard seals, sliding steel and air that wants out."""
from build import sound
from studio import *


def latch(r, f=1.0):
    """Two bolts thrown home, clack-clack: its own sound, in every ability."""
    one = lambda g: mix(strike(r, "steel", 420 * f * g, 0.2, 0.92, 0.12), strike(r, "plate", 210 * f * g, 0.16, 0.8, 0.25) * 0.7,
                        thump(0.12, 190, 85, 0.03) * 0.8, smack(r, 0.03, 900, 7000, 0.005) * 0.6)
    return mix(one(1.0), at(one(0.82), 0.075) * 1.1)


def panel(r, size=1.0, d=1.0):
    """A thick door panel meeting the deck."""
    return mix(thump(0.5, 125 / size, 38, 0.12, 1.9), strike(r, "plate", 104 / size, d, 0.8, 0.7), strike(r, "iron", 156 / size, d * 0.8, 0.75, 0.35) * 0.7,
               smack(r, 0.05, 450, 5500, 0.009) * 0.9)


def slide(r, d, up=True):
    """Steel running in its track."""
    f = glide(d, 70, 190) if up else glide(d, 180, 60)
    return mix(groan(r, d, f, 0.5, [(0, 0.5), (d * 0.7, 1), (d, 0.2)], (320, 860, 1900)) * 0.6, sweep_filter(white(r, d), f * 14, 1.4) * bell(d, 0.6, 1.0) * 0.8)


def razor(r, d=0.24):
    """Air through a slit too thin for it: a whistle that tears."""
    f = glide(d, 2300, 5200, 0.7)
    return mix(sweep_filter(white(r, d), f, 9.0) * 1.3, sweep_filter(white(r, d), f * 0.5, 3.0) * 0.8, hp(white(r, d), 5500) * 0.35) * line(d, (0, 0), (0.012, 1), (d * 0.45, 0.6), (d, 0))


@sound("attacks/airlock", "attack", 3)
def attack(r):
    # One long thin forearm blade, and a breath of air off its edge.
    v = r.uniform(0.95, 1.06)
    return room(r, mix(whoosh(r, 0.15, 480, 2300, 0.6, 1.3, 0.4) * 0.9, at(strike(r, "steel", 1150 * v, 0.24, 0.9, 0.12), 0.05) * 0.5,
                       at(smack(r, 0.05, 600, 6000, 0.01), 0.05), at(thump(0.16, 170, 75, 0.04), 0.05) * 0.8, at(gas(r, 0.16, 4200, 0.8, [(0, 1), (0.16, 0)]), 0.06) * 0.3), "tight")


@sound("champions/airlock_q")
def pressure_cut(r):
    # Both blades cross at 0.05 s and the air goes out ahead of them, cutting.
    cross = mix(whoosh(r, 0.14, 420, 2100, 0.5, 1.2, 0.5) * 0.8, at(strike(r, "steel", 1480, 0.5, 0.95, 0.16), 0.045) * 0.45, at(strike(r, "steel", 1190, 0.45, 0.95, 0.14), 0.075) * 0.4)
    crack = mix(smack(r, 0.05, 1200, 9000, 0.007), thump(0.26, 210, 70, 0.06) * 0.9)
    leak = gas(r, 0.55, line(0.55, (0, 3800), (0.55, 2000)), 0.8, [(0, 0.9), (0.15, 0.45), (0.55, 0)], 0.5)
    return room(r, mix(cross, at(crack, 0.05), at(razor(r), 0.05) * 1.1, at(leak, 0.12) * 0.55), "deck")


@sound("champions/airlock_q_impact", "hit", 2)
def cut_hit(r):
    # A suit opened along a seam.
    return room(r, mix(smack(r, 0.07, 500, 7000, 0.012), thump(0.2, 160, 65, 0.05), strike(r, "plate", 640, 0.16, 0.9, 0.2) * 0.4,
                       at(gas(r, 0.34, 3300, 0.9, [(0, 1), (0.34, 0)], 0.6), 0.015) * 0.6), "tight")


@sound("champions/airlock_w")
def overpressure(r):
    # The ring on its back spins up, seals clap shut round the target and the
    # pressure climbs. It goes off at 0.25 s, which is its own sound.
    d = 0.27
    ring = scatter(r, d, [(0, 22), (d, 70)], lambda q: strike(q, "steel", 940 * q.uniform(0.96, 1.05), 0.05, 0.8, 0.07), None, 0.3) * 0.5
    climb = mix(suck(r, d, 200, 2400, 2.0) * 1.3, tone(glide(d, 95, 260), shape="saw") * line(d, (0, 0.1), (d, 0.3)) * 0.35)
    return room(r, mix(latch(r, 1.15) * 0.7, ring, at(climb, 0.02), at(gas(r, 0.5, 2300, 0.7, [(0, 0.8), (0.5, 0)]), 0.14) * 0.45), "deck")


@sound("champions/airlock_passive_vent_blast", "land", 2)
def vent_blast(r):
    # The hull goes: one flat bang, then all the air in the room leaving past you.
    d = 1.1
    out = mix(sweep_filter(pink(r, d), glide(d, 1900, 260), 0.8) * 1.8, bp(pink(r, d), 60, 220) * 1.2, sweep_filter(white(r, d), glide(d, 5200, 1500), 2.0) * 0.5)
    return room(r, mix(smack(r, 0.09, 300, 7000, 0.016) * 1.1, boom(r, 0.9, 135, 36, 0.17) * 1.1, strike(r, "plate", 165, 0.7, 0.95, 0.6) * 0.55,
                       at(out * line(d, (0, 0), (0.03, 1), (0.3, 0.5), (d, 0)), 0.01), at(rubble(r, 0.5, 520, None, "plate"), 0.12) * 0.3), "hangar", 0.14)


@sound("champions/airlock_w_impact", "hit", 2)
def thrown(r):
    # Shoved off your feet by air.
    return room(r, mix(whoosh(r, 0.3, 200, 900, 0.3, 0.8, 0.9) * 0.9, thump(0.24, 140, 55, 0.07), cloth(r, 0.24, 1.0) * 0.8), "tight")


@sound("champions/airlock_e")
def vent_drag(r):
    # It steps through the hatch and the vacuum comes with it.
    d = 0.34
    pull = mix(suck(r, d, 160, 1900, 1.2) * 1.4, sweep_filter(white(r, d), glide(d, 900, 3600), 5.0) * line(d, (0, 0.3), (d * 0.8, 1), (d, 0)) * 0.7)
    return room(r, mix(strike(r, "plate", 230, 0.25, 0.85, 0.3) * 0.5, thump(0.18, 170, 70, 0.045) * 0.8, whoosh(r, 0.3, 260, 1300, 0.55, 1.0, 0.7) * 0.9, pull), "deck")


@sound("champions/airlock_passive_vent_drag", "land")
def dragged(r):
    # The target is hauled along and stops dead at 0.13 s with the bolts.
    haul = mix(cloth(r, 0.2, 1.1) * 0.8, slide(r, 0.16) * 0.7)
    return room(r, mix(smack(r, 0.05, 500, 5000, 0.01) * 0.7, haul, at(mix(thump(0.35, 135, 46, 0.09), latch(r, 0.85)), 0.13), at(gas(r, 0.5, 1900, 0.8, [(0, 1), (0.5, 0)], 0.5), 0.16) * 0.4), "deck")


@sound("champions/airlock_r", "ult")
def outer_door(r):
    # Both forearms go up, then slam the deck at 0.22 s: the order to seal.
    lift = mix(gas(r, 0.22, 1500, 0.9, [(0, 0.4), (0.16, 1), (0.22, 0)]) * 0.5, whoosh(r, 0.23, 130, 620, 0.85, 1.0, 0.8) * 0.8)
    slam = mix(panel(r, 1.1, 1.3), boom(r, 1.3, 100, 30, 0.3) * 0.9)
    hall = groan(r, 1.5, glide(1.5, 58, 40), 0.7, [(0, 1), (0.4, 0.6), (1.5, 0)], (150, 340, 780))
    return room(r, mix(lift * 0.4, at(slam, 0.215) * 1.3, at(hall, 0.3) * 0.45, at(gas(r, 1.1, 2100, 0.7, [(0, 0.9), (1.1, 0)]), 0.3) * 0.3), "hangar", 0.18)


@sound("champions/airlock_passive_door_close", "land")
def door_close(r):
    # Eighteen segments come up out of the deck, a hair apart, and lock round you.
    up = slide(r, 0.17) * 0.9
    seats = mix(*[at(panel(r, 0.62 + 0.03 * i, 0.35), 0.14 + 0.017 * i) * (0.55 + 0.05 * (i % 3)) for i in range(6)])
    seal = suck(r, 0.3, 300, 1100, 1.5) * 0.5
    return room(r, mix(up, seats, at(latch(r, 0.8), 0.27) * 1.1, at(latch(r, 0.68), 0.45) * 0.8, at(seal, 0.3)), "hangar", 0.14)


@sound("champions/airlock_r_alarm", "soft")
def alarm(r):
    # The last second: four pulses of a station's door alarm, one to a flash.
    def pulse(f):
        n = 0.13
        horn = lp(mix(tone(f, n, "square"), tone(f * 1.26, n, "square") * 0.6), 2600)
        return drive(horn * line(n, (0, 0), (0.008, 1), (0.1, 0.8), (n, 0)), 1.2) * 0.5
    return room(r, mix(*[at(pulse(690), 0.25 * i) for i in range(4)], *[at(strike(r, "steel", 880, 0.06, 0.8, 0.08), 0.25 * i) * 0.3 for i in range(4)]), "deck")


@sound("champions/airlock_passive_door_open", "land")
def door_open(r):
    # Bolts back, the panels drop into the deck and the held air rolls out.
    d = 1.3
    out = mix(gas(r, d, line(d, (0, 3000), (0.3, 1700), (d, 800)), 0.7, [(0, 0), (0.05, 1), (0.35, 0.6), (d, 0)], 0.4), sweep_filter(pink(r, d), glide(d, 1100, 220), 0.9) * line(d, (0, 0), (0.08, 1), (d, 0)) * 1.3)
    drop = mix(*[at(panel(r, 0.85 + 0.05 * i, 0.4), 0.2 + 0.025 * i) * 0.6 for i in range(3)])
    return room(r, mix(latch(r, 1.0) * 0.9, at(slide(r, 0.22, False), 0.03), drop, at(out, 0.09) * 0.9), "hangar", 0.14)


@sound("champions/airlock_passive", "soft")
def cut_off(r):
    # Seals closing on someone with nobody near.
    return room(r, mix(latch(r, 1.3), at(gas(r, 0.3, 3600, 0.9, [(0, 0.7), (0.3, 0)]), 0.08) * 0.4), "deck")


@sound("champions/airlock_fall", "land")
def fall(r):
    # The door ring bursts open and vents, four circuits drop out one by one,
    # its knees hit at 0.6 s and the chest settles over the blades at 1.3 s.
    vent = gas(r, 1.3, line(1.3, (0, 2900), (1.3, 700)), 0.8, [(0, 0.2), (0.12, 1), (1.3, 0.05)], 0.5)
    servo = lp(tone(glide(1.1, 330, 55), shape="saw"), 900) * line(1.1, (0, 0.5), (1.1, 0)) * 0.35
    drops = mix(*[at(mix(strike(r, "steel", 700 - 90 * i, 0.1, 0.8, 0.1), thump(0.08, 150, 90, 0.02) * 0.5), 0.27 + 0.23 * i) for i in range(4)]) * 0.35
    knees = mix(panel(r, 0.75, 0.5), rubble(r, 0.3, 600, None, "plate") * 0.2)
    body = mix(panel(r, 1.15, 1.1), latch(r, 0.7) * 0.4)
    return room(r, mix(latch(r, 0.95) * 0.3, at(vent, 0.03) * 0.3, servo * 0.7, drops, at(knees, 0.6) * 0.28, at(body, 1.3) * 1.5), "hangar", 0.16)
