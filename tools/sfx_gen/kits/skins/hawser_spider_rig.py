"""Spider Rig (Hawser's Deep Space skin): taut wire and quick light feet. Every line
she throws is a plucked note, and the feet always arrive a moment later."""
from build import sound
from kits.skins._wild import *
from studio import *

ID = "skins/hawser_spider_rig_"
LOW, MID, TOP, HIGH = 147.0, 220.0, 294.0, 440.0


def fling(r, d=0.2, hi=3200, peak=0.7):
    """Silk paid out fast: thin air and a zip up the wire."""
    return mix(whoosh(r, d, 500, hi, peak, 2.0, 0.2), bp(white(r, d), 3000, 8000) * bell(d, peak, 2.0) * 0.25)


def snap(r, f=TOP, big=1.0):
    """The line cracks tight."""
    return mix(wire(r, f, 0.4 * big, 1.06, 1.0), smack(r, 0.035, 1200, 9000, 0.005) * 0.9, thud(0.16 * big, 190 / big, 80, 0.035 * big) * 0.7)


def fang(r, f=720.0):
    """The hook on the end of the thread: small and very hard."""
    return mix(strike(r, "steel", f, 0.16, 0.95, 0.10), strike(r, "plate", f * 0.72, 0.1, 0.9, 0.2) * 0.7, smack(r, 0.03, 900, 7000, 0.005) * 0.6)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = float(r.choice([MID, TOP, 330.0]))
    return room(r, mix(fling(r, 0.07) * 0.6, at(mix(snap(r, f, 0.7), fang(r) * 0.5), 0.05)), "tight")


@sound(ID + "q")
def whipcrack(r):
    # The thread sweeps round and cracks at 0.16 s, and the feet reset.
    return room(r, mix(fling(r, 0.19, 4200, 0.82) * 1.2, wire(r, LOW, 0.17, 1.7, 0.4) * 0.5, at(mix(snap(r, HIGH, 1.3) * 1.2, wire(r, MID, 0.6, 0.98) * 0.6), 0.16), at(feet(r, 0.24, 28), 0.3) * 0.45), "deck")


@sound(ID + "w")
def snag(r):
    # The hooked line runs straight out, singing higher as it goes.
    run = wire(r, MID, 0.45, 2.0, 0.7)
    return room(r, mix(fang(r, 900) * 0.5, thud(0.12, 180, 90, 0.03) * 0.6, run * 0.8, fling(r, 0.4, 3600, 0.3), at(feet(r, 0.2, 34, 2100), 0.04) * 0.35), "tight")


@sound(ID + "w_impact", "hit", 2)
def snagged(r):
    # It bites and holds: the wire bends up under the weight.
    return room(r, mix(fang(r, 560), smack(r, 0.05, 500, 6000, 0.009) * 0.7, thud(0.16, 180, 70, 0.04) * 0.8, at(wire(r, LOW * r.uniform(1.0, 1.06), 0.4, 1.5, 0.8), 0.03) * 0.8), "tight")


@sound(ID + "e")
def belay(r):
    # Pinned at 0.08 s; then eight feet spin the web round it, ring by ring.
    spin = mix(*[at(wire(r, f, 0.35, 1.0, 0.6), 0.2 + 0.1 * i) * 0.6 for i, f in enumerate((MID, TOP, 330.0, HIGH))])
    return room(r, mix(fling(r, 0.09) * 0.5, at(mix(fang(r, 420) * 1.0, strike(r, "iron", 175, 0.4, 0.8, 0.3) * 0.6, thud(0.26, 145, 50, 0.07)), 0.075), at(feet(r, 0.42, 30), 0.16) * 0.55, spin), "deck")


@sound(ID + "r", "ult")
def hard_over(r):
    # Three threads whirl up in pitch; at 0.5 s she throws herself over and they all snap taut.
    whirl = mix(*[at(mix(fling(r, w, 2200 + 700 * i, 0.55), wire(r, LOW * (1.19 ** i), w, 1.25, 0.4) * 0.5), t) * (0.6 + 0.12 * i) for i, (t, w) in enumerate(((0.0, 0.22), (0.14, 0.19), (0.26, 0.16), (0.36, 0.14)))])
    chord = mix(*[at(snap(r, f, 1.6), 0.045 * i) for i, f in enumerate((LOW, MID, HIGH))])
    return room(r, mix(whirl, at(mix(whoosh(r, 0.4, 250, 2000, 0.25, 1.0, 0.8), thud(0.35, 130, 46, 0.1)), 0.48), at(chord, 0.54) * 1.1, at(feet(r, 0.35, 32, 1700, [(0, 1), (0.35, 0.3)]), 0.8) * 0.45), "deck", 0.2)


@sound(ID + "r_impact", "hit", 2)
def flung(r):
    return room(r, mix(thud(0.34, 148, 46, 0.09) * 1.2, strike(r, "plate", 200, 0.3, 0.7, 0.4), smack(r, 0.06, 350, 4500, 0.013), at(wire(r, MID, 0.35, 0.7, 0.7), 0.03) * 0.6), "tight")


@sound(ID + "passive_tip", "soft", 2)
def tip_weight(r):
    return room(r, mix(fang(r, 640 * r.uniform(0.95, 1.05)), thud(0.12, 190, 85, 0.03) * 0.8, at(wire(r, HIGH, 0.25, 1.03, 0.7), 0.01) * 0.6), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # She drops on her thread and it catches her at 0.55 s, creaks as she turns, lowers her to the deck at 1.4, and lets go at 1.5.
    down = mix(thud(0.36, 126, 46, 0.1) * 1.0, strike(r, "plate", 200, 0.3, 0.5, 0.35), cloth(r, 0.25, 0.8), feet(r, 0.1, 60, 1300) * 0.5)
    turn = groan(r, 0.7, glide(0.7, 95, 60), 0.6, [(0, 0.6), (0.3, 1), (0.7, 0.2)], (520, 1150, 2300))
    return room(r, mix(feet(r, 0.4, 26, 1500, [(0, 1), (0.4, 0.3)]) * 0.6, at(fling(r, 0.28, 2600, 0.8), 0.22) * 0.7, at(mix(snap(r, MID, 1.5), wire(r, LOW, 0.8, 0.9, 0.7) * 0.7), 0.53) * 0.8, at(turn, 0.68) * 0.4,
                       at(wire(r, MID, 0.45, 0.6, 0.4), 1.0) * 0.35, at(down, 1.4) * 1.2, at(wire(r, TOP, 0.5, 0.5, 0.7), 1.5) * 0.5), "deck")
