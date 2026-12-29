"""Castle Gate (Cordon): great timber, iron chain on a winch, stone blocks set
in courses, and a war horn when the towers go up."""
from build import sound
from studio import *
from kits.skins._court import *


def timber(r, f=92, d=0.5, k=1.0):
    """The gate itself: a hand of oak bound in iron."""
    return mix(strike(r, "wood", f, d, 0.7, 2.2), strike(r, "wood", f * 1.63, d * 0.7, 0.8, 1.8) * 0.6, strike(r, "iron", f * 2.6, d, 0.7, 0.18) * 0.4, thump(0.3, 135, 50, 0.08) * 0.9, smack(r, 0.05, 250, 2600, 0.010) * 0.7) * k


def block(r, f=260, k=1.0):
    """One dressed stone dropped on another."""
    return mix(strike(r, "stone", f, 0.16, 0.8, 1.7), strike(r, "stone", f * 1.9, 0.09, 0.9, 1.2) * 0.5, thump(0.09, 210, 100, 0.022) * 0.7, bp(white(r, 0.07), 700, 3800) * decay(0.07, 0.014) * 0.5) * k


def courses(r, n, gap, f=230, first=0.0):
    return mix(*[at(block(r, f * r.uniform(0.85, 1.25), 0.7 + 0.3 * i / n), first + gap * i + r.uniform(0, 0.008)) for i in range(n)])


def winch(r, d, a=22, b=12, amp=None):
    """A pawl dropping into an iron wheel, under load."""
    return mix(scatter(r, d, [(0, a), (d, b)], lambda q: mix(strike(q, "iron", 420 * q.uniform(0.96, 1.05), 0.12, 0.85, 0.12), strike(q, "wood", 190, 0.09, 0.7, 1.3) * 0.7), amp, 0.1) * 0.6,
               groan(r, d, glide(d, 46, 70), 0.6, amp or [(0, 0), (0.05, 1), (d, 0)], (160, 370, 820)) * 0.5)


@sound("skins/cordon_castle_gate_attack", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.12, 110, 430, 0.8) * 0.6, at(timber(r, r.uniform(96, 112), 0.35), 0.03), at(links(r, 0.18, 34, 1.4), 0.05) * 0.4), "deck")


@sound("skins/cordon_castle_gate_q")
def gate_chain(r):
    # The gate's chain is thrown at 0.05 s and the winch takes up from 0.17 s.
    return room(r, mix(strike(r, "iron", 300, 0.2, 0.8, 0.2) * 0.6, whoosh(r, 0.24, 260, 1300, 0.4, 1.3, 0.4) * 0.7, at(links(r, 0.26, 95, 2.2), 0.04) * 1.3, at(winch(r, 0.5, 26, 18), 0.18) * 1.1, at(links(r, 0.45, 26, 2.2), 0.2) * 0.6), "deck")


@sound("skins/cordon_castle_gate_q_impact", "hit", 2)
def irons_shut(r):
    shut = mix(strike(r, "iron", 215, 0.5, 0.95, 0.35), strike(r, "iron", 540, 0.3, 0.95, 0.2) * 0.5, thump(0.24, 160, 58, 0.06), smack(r, 0.05, 700, 5200, 0.008))
    return room(r, mix(links(r, 0.10, 90, 2.0) * 0.8, at(shut, 0.05), at(links(r, 0.22, 45, 2.0), 0.09) * 0.6), "tight")


@sound("skins/cordon_castle_gate_w")
def block_wall(r):
    # Three courses go up round them, bottom to top, and the last stone seats at 0.36 s.
    return room(r, mix(whoosh(r, 0.18, 120, 520, 0.6) * 0.5, courses(r, 13, 0.024, 205, 0.02) * 0.9, at(timber(r, 84, 0.6), 0.34) * 0.9, at(block(r, 150), 0.36) * 1.1, at(rubble(r, 0.4, 340), 0.3) * 0.35), "deck")


@sound("skins/cordon_castle_gate_e")
def stand_firm(r):
    # He stamps the gate down at 0.09 s, and the portcullis is cranked up off the deck: iron on iron, faster and faster.
    crank = mix(scatter(r, 0.62, [(0, 13), (0.62, 38)], lambda q: strike(q, "iron", 510 * q.uniform(0.97, 1.04), 0.2, 0.9, 0.16), [(0, 1), (0.62, 0.8)], 0.08),
                groan(r, 0.62, glide(0.62, 58, 150), 0.7, [(0, 0), (0.1, 1), (0.62, 0.3)], (260, 640, 1500)) * 0.9)
    return room(r, mix(whoosh(r, 0.11, 130, 500, 0.8) * 0.5, at(timber(r, 78, 0.6), 0.09), at(crank, 0.13) * 0.9, at(links(r, 0.55, [(0, 25), (0.55, 60)], 1.6), 0.15) * 0.7), "deck")


@sound("skins/cordon_castle_gate_e_land", "land")
def portcullis(r):
    # Chain runs, and the portcullis hits the deck at 0.04 s with the flagstones jumping round it.
    bars = mix(*[at(strike(r, "iron", 128 * f, 0.9, 0.95, 0.45), 0.003 * i) * k for i, (f, k) in enumerate([(1, 1), (1.5, 0.6), (2.2, 0.5), (3.4, 0.3)])])
    flags = mix(*[at(block(r, 190 * r.uniform(0.8, 1.4)), 0.03 + 0.016 * i) * 0.6 for i in range(10)])
    return room(r, mix(links(r, 0.05, 120, 2.4) * 0.6, at(mix(bars, boom(r, 0.8, 112, 38, 0.18), smack(r, 0.08, 300, 5200, 0.014), timber(r, 70, 0.7) * 0.7), 0.03), at(flags, 0.04), at(rubble(r, 0.7, 330), 0.1) * 0.7), "hangar", 0.17)


@sound("skins/cordon_castle_gate_r", "ult")
def towers(r):
    # The horn, two notes; four towers thud up at 0.24 s and after, and a banner drops from each.
    low = horn(r, 0.55, 146.8, 1500, [(0, 0), (0.05, 1), (0.5, 0.8), (0.55, 0.2)], 0.2, 0.12)
    high = horn(r, 1.35, line(1.35, (0, 200), (0.05, 220.0), (1.35, 218.0)), 1900, [(0, 0.2), (0.06, 1), (0.8, 0.85), (1.35, 0)], 0.2, 0.12)
    octave = horn(r, 1.3, 440.0, 1700, [(0, 0), (0.1, 1), (0.7, 0.6), (1.3, 0)]) * 0.25
    up = mix(*[at(mix(timber(r, 74 + 6 * i, 0.5), courses(r, 7, 0.022, 170 + 20 * i) * 0.8, boom(r, 0.5, 100, 40, 0.12) * 0.6), 0.22 + 0.11 * i) for i in range(4)])
    flags = mix(*[at(flag(r, 0.35), 0.5 + 0.11 * i) for i in range(4)])
    return room(r, mix(low * 1.3, at(high, 0.5) * 1.3, at(octave, 0.5), up * 0.8, flags * 0.5, links(r, 0.4, 40, 2.4) * 0.4), "hangar", 0.18)


@sound("skins/cordon_castle_gate_passive", "soft")
def sworn_guard(r):
    return room(r, mix(courses(r, 6, 0.035, 330) * 0.9, at(strike(r, "iron", 392, 0.5, 0.6, 0.4), 0.2) * 0.4), "deck")


@sound("skins/cordon_castle_gate_fall", "land")
def fall(r):
    # The knees go at 0.55 s; the gate falls on its face at 1.0 s and he slumps after it at 1.3 s.
    creak = groan(r, 0.95, glide(0.95, 30, 64), 0.7, [(0, 0.2), (0.7, 1), (0.95, 0)], (140, 330, 760)) * 0.8
    slam = mix(timber(r, 62, 1.0) * 1.3, boom(r, 0.6, 105, 38, 0.14) * 0.7, strike(r, "iron", 196, 0.8, 0.8, 0.4) * 0.6, links(r, 0.4, [(0, 70), (0.4, 12)], 2.2) * 0.6)
    return room(r, mix(creak, at(mix(plates(r, 0.2, 30, 420), thump(0.2, 130, 55, 0.05) * 0.8), 0.55) * 0.8, at(slam, 1.0) * 1.4, at(mix(thump(0.35, 115, 45, 0.09), plates(r, 0.3, 26, 380)), 1.3) * 0.8), "deck")
