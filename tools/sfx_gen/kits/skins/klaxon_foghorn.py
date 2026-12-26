"""Foghorn (Klaxon): a harbor horn with no small setting, a bell buoy, and water in the pipes."""
from build import sound
from kits.skins._sea import *
from studio import *

NAME = "skins/klaxon_foghorn_"
LOW = 92.5
BUOY = 466.2


def horn(r, d, f=LOW, amp=None, wet=0.0):
    """A diaphone: compressed air through a slotted piston, a whole harbor wide."""
    f = np.full(n_of(d), float(f)) if np.isscalar(f) else f
    f = f * slow(r, d, 5, 0.99, 1.01)
    raw = tone(f, shape="saw") + 0.8 * tone(f * 1.5, shape="saw", ph=1.0) + 0.4 * tone(f * 2.008, shape="saw", ph=2.0)
    raw = drive(raw, 2.0)
    x = lp(raw, 420, 2) * 1.0 + bp(raw, 420, 980, 1) * 0.9 + bp(raw, 1200, 2100, 1) * 0.35 + bp(pink(r, d), 300, 1500) * 0.25
    if wet:
        x = x * (1 - wet + wet * slow(r, d, 17, 0.0, 1.3))
    return x * (line(d, *amp) if amp else line(d, (0, 0), (0.04, 1), (d * 0.75, 0.9), (d, 0))) * 0.85


def grunt(r, d=0.16, f=LOW):
    """The drop a foghorn ends on."""
    return horn(r, d, glide(d, f * 0.9, f * 0.55), [(0, 0.9), (d * 0.6, 0.8), (d, 0)])


def buoy(r, f=BUOY, d=0.7, hard=0.6):
    """A bell buoy: its clapper falls where the sea puts it."""
    return mix(strike(r, "bell", f, d, hard, 0.3, 0.002), smack(r, 0.02, 900, 5000, 0.004) * 0.2)


def boot(r, size=1.0):
    return mix(thump(0.3, 140 / size, 46, 0.09), strike(r, "plate", 205 / size, 0.3, 0.65, 0.35) * 0.7, smack(r, 0.05, 350, 4000, 0.011) * 0.6)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    toot = horn(r, 0.16, LOW * r.uniform(1.45, 1.55), [(0, 0.9), (0.1, 0.7), (0.16, 0)])
    return cut(room(r, mix(whoosh(r, 0.17, 130, 620, 0.8, 1.0, 0.7) * 0.6, at(boot(r), 0.035), at(toot, 0.05) * 0.5, at(splash(r, 0.25, 0.6), 0.04) * 0.35), "deck"), 0.42, 0.1)


@sound(NAME + "q")
def blast(r):
    # The whole harbor's horn, straight at them, for a quarter second; water leaves with it.
    push = horn(r, 0.42, line(0.42, (0, LOW * 1.1), (0.03, LOW * 1.5), (0.3, LOW * 1.48), (0.42, LOW)), [(0, 0), (0.012, 1), (0.28, 0.95), (0.42, 0)])
    away = mix(*[at(lp(horn(r, 0.16, LOW * 1.48), 1300 - 330 * i), 0.44 + 0.2 * i) * (0.3 - 0.1 * i) for i in range(2)])
    return cut(room(r, mix(push * 1.3, thump(0.3, 165, 52, 0.08), at(wash(r, 0.5, None, 350, 2600, 0.3), 0.02) * 0.6, away, at(bubbles(r, 0.3, 22, 520), 0.3) * 0.4), "hangar", 0.14), 1.15, 0.29)


@sound(NAME + "q_impact", "hit", 2)
def blast_hit(r):
    d = 0.34
    shake = np.maximum(0, tone(LOW * 1.5, d)) ** 5 * bp(white(r, d), 500, 3000) * decay(d, 0.1, 0.002) * 3.0
    return cut(room(r, mix(thump(0.3, 155, 52, 0.09), shake, splash(r, 0.35, 0.9) * 0.7), "tight"), 0.36, 0.09)


@sound(NAME + "w")
def lighthouse(r):
    # The lamp's shutter clanks open, and the beam's old motor turns it slowly over deep water; two bells on the tide.
    clank = mix(strike(r, "iron", 205, 0.5, 0.75, 0.35), at(strike(r, "plate", 330, 0.25, 0.7, 0.3), 0.07) * 0.6, thump(0.25, 135, 55, 0.07))
    turn = lp(tone(np.full(n_of(1.2), 58.3), shape="saw"), 620) * (0.55 + 0.45 * tone(np.full(n_of(1.2), 3.4))) * line(1.2, (0, 0), (0.2, 0.7), (1.2, 0)) * 0.7
    return cut(room(r, mix(clank, turn, wash(r, 1.1, None, 170, 1100, 0.35) * 0.8, at(horn(r, 0.5, LOW, [(0, 0), (0.05, 0.9), (0.4, 0.7), (0.5, 0)]), 0.1) * 0.6, at(buoy(r), 0.34) * 0.5, at(buoy(r, BUOY * 0.94), 0.8) * 0.35), "hangar", 0.14), 1.45, 0.3)


@sound(NAME + "w_impact", "hit", 2)
def lighthouse_pulse(r):
    return cut(room(r, mix(horn(r, 0.24, glide(0.24, LOW * 1.9, LOW * 1.2), [(0, 1), (0.24, 0)]) * 0.9, thump(0.32, 150, 46, 0.1), splash(r, 0.4, 1.1) * 0.7, buoy(r, BUOY, 0.3) * 0.25), "deck"), 0.5, 0.12)


@sound(NAME + "e")
def shoulder(r):
    # Three wet boots and a bow wave, with a grunt of the horn on the way.
    run = mix(*[at(mix(boot(r, 1.05), splash(r, 0.25, 0.7) * 0.6), 0.04 + 0.09 * i) * 0.8 for i in range(3)])
    return cut(room(r, mix(run, wash(r, 0.55, None, 220, 1900, 0.5) * 1.1, horn(r, 0.38, glide(0.38, LOW, LOW * 1.35), [(0, 0.2), (0.3, 1), (0.38, 0)]) * 0.8, at(buoy(r, BUOY, 0.4), 0.05) * 0.4), "deck"), 0.8, 0.2)


@sound(NAME + "e_impact", "hit", 2)
def shoulder_hit(r):
    return cut(room(r, mix(thump(0.4, 145, 42, 0.12) * 1.2, strike(r, "iron", 176, 0.4, 0.8, 0.3) * 0.7, splash(r, 0.45, 1.2) * 0.7, at(grunt(r, 0.18, LOW * 1.6), 0.02) * 0.7), "deck"), 0.5, 0.12)


@sound(NAME + "r", "ult")
def every_ship(r):
    # The pipes fill for 0.75 s while bells ring round the rim one after another; then the horn, once, for everyone.
    fill = mix(suck(r, 0.74, 90, 700, 1.6) * 1.1, bubbles(r, 0.7, [(0, 10), (0.7, 40)], 360, [(0, 0.3), (0.7, 1)]) * 0.6)
    bells = mix(*[at(buoy(r, BUOY * (1.0 if i % 2 else 0.891), 0.35), 0.05 + 0.085 * i) * (0.35 + 0.04 * i) for i in range(8)])
    d = 1.05
    call = mix(horn(r, d, LOW, [(0, 0), (0.03, 1), (0.95, 0.95), (d, 0)]), horn(r, d, LOW * 1.498, [(0, 0), (0.05, 0.8), (0.9, 0.7), (d, 0)]) * 0.5, at(grunt(r, 0.22), d - 0.03))
    return cut(room(r, mix(fill, bells * 0.8, at(mix(call * 1.4, burst(r, 0.9, 100, 34, 0.25), splash(r, 0.9, 1.7) * 0.6), 0.75)), "hangar", 0.24), 2.4, 0.3)


@sound(NAME + "passive", "soft")
def all_hear(r):
    return cut(room(r, mix(buoy(r, BUOY, 0.6), at(buoy(r, BUOY, 0.5), 0.13) * 0.7, horn(r, 0.16, LOW * 1.5, [(0, 0.8), (0.16, 0)]) * 0.4, bubbles(r, 0.3, 14, 600) * 0.3), "deck"), 0.75, 0.19)


@sound(NAME + "death")
def gurgle(r):
    # The horn, under water before it is finished.
    d = 0.95
    note = horn(r, d, line(d, (0, LOW * 1.3), (0.2, LOW * 1.2), (d, LOW * 0.6)), [(0, 0.2), (0.05, 1), (0.6, 0.7), (d, 0)], 0.85)
    return room(r, mix(under(note, 1100), bubbles(r, d, [(0, 12), (0.3, 40), (d, 8)], 330) * 1.2, pour(r, 0.6, [(0, 0), (0.3, 0.7), (0.6, 0)], 380) * 0.4), "deck", 0.18)


@sound(NAME + "fall", "land")
def fall(r):
    # The lamp stutters out, and it goes over on its back at 1.22 s in its own water; the loose horn hits just before and rolls to rest by 1.58.
    fizz = mix(*[at(strike(r, "glass", 900 * r.uniform(0.9, 1.1), 0.12, 0.5, 0.15), t) * 0.3 for t in (0.12, 0.3, 0.46, 0.55)])
    down = mix(burst(r, 0.8, 112, 38, 0.2), strike(r, "iron", 138, 0.8, 0.7, 0.45) * 0.8, strike(r, "plate", 190, 0.4, 0.7, 0.35) * 0.5, splash(r, 0.7, 1.5) * 0.8)
    roll = mix(*[at(strike(r, "plate", 520 * 0.97 ** i, 0.12, 0.5, 0.35), 1.18 + (0.0, 0.2, 0.28, 0.34, 0.39)[i]) * (0.6 - 0.06 * i) for i in range(5)])
    return cut(room(r, mix(at(groan(r, 0.6, glide(0.6, 60, 34), 0.7, None, (170, 390, 820)), 0.62) * 0.5, pour(r, 1.0, [(0, 0), (0.5, 0.8), (1.0, 0.4)], 420) * 0.4, fizz, at(down, 1.21) * 1.2, roll), "deck", 0.2), 1.95, 0.3)
