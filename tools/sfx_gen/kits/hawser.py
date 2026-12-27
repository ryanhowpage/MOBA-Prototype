"""Hawser: laid rope, a winch and a weighted grapnel. It creaks when it is loaded and cracks when it is thrown."""
from build import sound
from studio import *


def creak(r, d, a=70, b=130, amp=None):
    """Rope taking a load: its strands slip past each other."""
    fibers = scatter(r, d, 130, lambda q: bp(white(q, 0.008), q.uniform(900, 2200), 5500) * decay(0.008, 0.002) * 1.3, None, 0.7)[:n_of(d)] * 0.25
    return mix(groan(r, d, glide(d, a, b), 1.1, [(0, 1), (d, 1)], (430, 960, 1850)), fibers) * line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)]))


def whipcrack(r, size=1.0):
    """The tip breaking the sound barrier: nothing, then all of it at once."""
    return mix(hp(white(r, 0.04), 900) * decay(0.04, 0.0035 * size, 0.0001) * 4.0, bp(pink(r, 0.12), 300, 2400) * decay(0.12, 0.014 * size, 0.0005) * 2.6, thump(0.14 * size, 260, 85, 0.03 * size) * 0.9)


def lash(r, d, lo=350, hi=2600, peak=0.8):
    """The line whistling round."""
    return mix(whoosh(r, d, lo, hi, peak, 2.6, 0.3, 1.8), whoosh(r, d, lo * 0.5, hi * 0.4, peak, 1.0, 0.6) * 0.5)


def pawl(r, d, rate=30, f=900):
    """The winch's ratchet."""
    return scatter(r, d, rate, lambda q: mix(strike(q, "iron", f * q.uniform(0.96, 1.04), 0.05, 0.9, 0.12), strike(q, "wood", f * 0.4, 0.04, 0.8, 0.7) * 0.6), None, 0.3) * 0.6


def grapnel(r, size=1.0, d=0.5):
    """A fist of steel on the end of it."""
    return mix(strike(r, "iron", 330 / size, d, 0.9, 0.35), strike(r, "steel", 610 / size, d, 0.9, 0.2) * 0.6, thump(0.22, 165 / size, 58, 0.055) * 0.9, smack(r, 0.04, 700, 6000, 0.007) * 0.7)


@sound("attacks/hawser", "attack", 3)
def attack(r):
    return room(r, mix(lash(r, 0.1, 500, 2400, 0.85) * 0.7, at(mix(whipcrack(r, 0.8) * 0.8, grapnel(r, 0.8, 0.22) * 0.8), 0.05)), "deck")


@sound("champions/hawser_q")
def whipcrack_q(r):
    # Overhand; the line sweeps the whole arc and cracks at its end, 0.16 s in, then is snatched back.
    return room(r, mix(creak(r, 0.12, 90, 150) * 0.4, lash(r, 0.2, 260, 3000, 0.82) * 1.2, at(mix(whipcrack(r, 1.6) * 1.3, grapnel(r, 0.9, 0.35) * 0.4), 0.16), at(lash(r, 0.22, 500, 1500, 0.4), 0.22) * 0.4, at(pawl(r, 0.18, 50), 0.26) * 0.4), "hangar", 0.14)


@sound("champions/hawser_w")
def snag(r):
    # Underhand, straight down the line: the grapnel spins off the reel.
    run = mix(pawl(r, 0.5, [(0, 40), (0.15, 95), (0.5, 25)], 1150) * 0.9, bp(pink(r, 0.5), 500, 2400) * line(0.5, (0, 0.3), (0.12, 1), (0.5, 0)) * 0.7)
    spin = whoosh(r, 0.45, 320, 1500, 0.3, 1.8, 0.5) * (0.6 + 0.4 * tone(np.full(n_of(0.45), 13.0)))
    return room(r, mix(grapnel(r, 0.7, 0.2) * 0.5, creak(r, 0.1, 110, 160) * 0.4, at(spin, 0.03) * 1.2, at(run, 0.04), thump(0.16, 170, 75, 0.05) * 0.5), "deck")


@sound("champions/hawser_w_impact", "hit", 2)
def snagged(r):
    # The flukes bite and the rope comes taut.
    return room(r, mix(grapnel(r, 0.95, 0.4), at(grapnel(r, 0.7, 0.2), 0.035) * 0.5, at(creak(r, 0.4, 80, 210, [(0, 1), (0.4, 0)]), 0.05) * 0.9), "deck")


@sound("champions/hawser_e")
def belay(r):
    # A steel bitt driven into the deck at 0.08 s, three turns of rope thrown round it, and she leans on the line.
    turns = mix(*[at(mix(creak(r, 0.13, 100, 160 + 25 * i), lash(r, 0.1, 300, 1100, 0.6) * 0.5), 0.14 + 0.1 * i) for i in range(3)])
    return room(r, mix(whoosh(r, 0.09, 180, 700, 0.85) * 0.6, at(mix(strike(r, "iron", 118, 1.0, 0.8, 0.6), grapnel(r, 1.4, 0.5) * 0.6, thump(0.36, 130, 44, 0.1), rubble(r, 0.3, 420) * 0.5), 0.075), turns * 0.9, at(creak(r, 0.6, 46, 74), 0.45) * 0.9, at(pawl(r, 0.25, 24, 700), 0.42) * 0.6), "deck")


@sound("champions/hawser_r", "ult")
def hard_over(r):
    # Three lines whirled round her head, faster and faster; at 0.5 s she throws her weight over and they all go.
    whirl = mix(*[at(lash(r, w, 240 + 50 * i, 1100 + 330 * i, 0.55), t) * (0.6 + 0.12 * i) for i, (t, w) in enumerate(((0.0, 0.22), (0.14, 0.19), (0.26, 0.16), (0.36, 0.14)))])
    heave = mix(lash(r, 0.5, 180, 1700, 0.3) * 1.4, creak(r, 0.5, 52, 130, [(0, 1), (0.35, 0.8), (0.5, 0)]) * 1.1, thump(0.4, 125, 44, 0.12))
    cracks = mix(*[at(whipcrack(r, 1.5) * (1.0 - 0.15 * i), 0.045 * i) for i in range(3)])
    return room(r, mix(creak(r, 0.45, 60, 120) * 0.5, whirl, at(heave, 0.48), at(cracks, 0.56) * 0.9, at(pawl(r, 0.6, [(0, 60), (0.6, 14)], 760), 0.75) * 0.6), "hangar", 0.17)


@sound("champions/hawser_r_impact", "hit", 2)
def flung(r):
    # They come down hard, the slack line after them.
    return room(r, mix(thump(0.4, 140, 44, 0.11) * 1.2, strike(r, "plate", 170, 0.5, 0.6, 0.5), smack(r, 0.07, 300, 3500, 0.016), at(creak(r, 0.25, 120, 60), 0.05) * 0.5), "deck")


@sound("champions/hawser_passive_tip", "soft", 2)
def tip_weight(r):
    # The weighted tip finding its mark: one dense knock.
    return room(r, mix(grapnel(r, 1.15, 0.35), strike(r, "steel", 1220, 0.25, 0.9, 0.2) * 0.35), "tight")


@sound("champions/hawser_fall", "land")
def fall(r):
    # The rope goes slack coil by coil, the grapnel hits the deck at 0.85 s, and she folds over at 1.3 s.
    coils = mix(*[at(mix(cloth(r, 0.12, 0.9), creak(r, 0.1, 120, 70) * 0.4), 0.15 + 0.13 * i) * 0.6 for i in range(5)])
    head = mix(grapnel(r, 1.1, 0.7), at(grapnel(r, 1.0, 0.4), 0.14) * 0.45, at(grapnel(r, 0.95, 0.3), 0.22) * 0.25)
    down = mix(strike(r, "plate", 185, 0.5, 0.5, 0.4), thump(0.4, 125, 46, 0.11), cloth(r, 0.3, 1.0))
    return room(r, mix(creak(r, 0.5, 110, 40, [(0, 0.8), (0.5, 0)]) * 0.7, coils, at(head, 0.85), at(down, 1.3)), "deck")
