"""Breach: a boarding ram with three charge rings. The rings wind up, then something breaks."""
from build import sound
from studio import *


def rings(r, f=130, gap=0.045, d=0.16):
    """The three charge rings lighting one after the other, each a step higher."""
    def one(k):
        x = tone(glide(d, f * k, f * k * 1.25), shape="saw")
        return sweep_filter(x, glide(d, 500, 2600), 2.2, "lp") * decay(d, d * 0.35, 0.012) * 0.6
    return mix(*[at(one(k), gap * i) * (0.7 + 0.15 * i) for i, k in enumerate((1.0, 1.335, 1.782))])


def door(r, f=74, d=1.5, ring=1.0):
    """The ram's face on a bulkhead door."""
    return mix(strike(r, "iron", f, d, 0.7, 0.55 * ring), strike(r, "plate", f * 2.6, d * 0.6, 0.8, 0.8 * ring) * 0.6, thump(0.45, 135, 42, 0.12) * 1.1, smack(r, 0.08, 350, 6000, 0.013) * 0.8)


def tear(r, d=0.5, top=1.0):
    """Hull plate ripping: it screams because it slips and catches."""
    f = glide(d, 210 * top, 70 * top) * slow(r, d, 12, 0.7, 1.3)
    return mix(groan(r, d, f, 1.0, [(0, 1), (d * 0.6, 0.6), (d, 0)], (520, 1240, 2300)), scatter(r, d, 90, lambda q: strike(q, "plate", q.uniform(700, 2400), 0.05, 0.9, 0.15), [(0, 1), (d, 0.2)], 0.5) * 0.4)


@sound("attacks/breach", "attack", 3)
def attack(r):
    # The three rings whip up a step each, and the ram stops in somebody.
    f = r.uniform(0.94, 1.07)
    return room(r, mix(rings(r, 230 * f, 0.022, 0.12) * 1.1, at(door(r, 150 * f, 0.22, 0.25), 0.045) * 0.85, at(tone(glide(0.2, 620 * f, 150 * f), shape="tri") * decay(0.2, 0.06), 0.045) * 0.5), "deck")


@sound("champions/breach_q")
def breaching_charge(r):
    # The ram slams forward off his arm by 0.085 s, the rings ripple, and the jets take him.
    d = 0.6
    jets = fire(r, d, 0.9, [(0, 0), (0.08, 1), (0.42, 0.8), (d, 0)], 0.4) * 1.1
    out = mix(strike(r, "iron", 190, 0.4, 0.9, 0.35) * 0.8, thump(0.25, 150, 60, 0.07))
    return room(r, mix(rings(r, 147, 0.05, 0.2) * 1.1, at(out, 0.07), at(jets, 0.03), whoosh(r, 0.5, 140, 800, 0.8, 0.9, 0.8) * 0.8), "deck")


@sound("champions/breach_q_land", "land")
def breaching_charge_land(r):
    # The shaped charge goes off against the door: a crack first, the blast behind it.
    blast = mix(smack(r, 0.1, 500, 9000, 0.016) * 1.3, boom(r, 0.9, 125, 36, 0.22) * 1.1, at(ignite(r, 0.45, 1.2), 0.01), door(r, 92, 1.1, 0.8) * 0.8)
    return room(r, mix(blast, at(rubble(r, 0.8, 380, None, "plate"), 0.05) * 0.7, at(fire(r, 0.6, 1.0, [(0, 0.8), (0.6, 0)], 1.2), 0.04) * 0.7), "deck", 0.2)


@sound("champions/breach_w")
def shockwave(r):
    # The ram goes up (0.035 s) and the vent dumps everything behind the blow.
    blow = gas(r, 0.75, glide(0.75, 3200, 900), 0.7, [(0, 0), (0.08, 1), (0.3, 0.5), (0.75, 0)]) * 0.55
    air = whoosh(r, 0.7, 700, 1000, 0.12, 0.8, 1.0, 1.4) * line(0.7, (0, 1), (0.7, 0.3))
    return room(r, mix(rings(r, 220, 0.02, 0.14) * 1.6, whoosh(r, 0.09, 200, 900, 0.7) * 0.6, at(blow, 0.05) * 0.6, at(air, 0.07) * 0.6, at(pound(r), 0.02) * 1.3), "deck", 0.05)


def pound(r):
    # The ram pounds the deck 0.05 s in and the plates roll outward in three rings.
    roll = mix(*[at(mix(strike(r, "plate", 230 - 38 * i, 0.45, 0.7, 0.5), thump(0.2, 130, 55, 0.05), rubble(r, 0.25, 500 - 90 * i, None, "plate") * 0.7), 0.05 + 0.08 * i) * (0.75 - 0.17 * i) for i in range(1, 4)])
    wave_ = lp(pink(r, 0.7), 420, 2) * decay(0.7, 0.18, 0.01) * 2.2
    return room(r, mix(at(door(r, 82, 1.0, 0.7), 0.05) * 1.1, at(boom(r, 0.7, 120, 34, 0.17), 0.05), roll, at(wave_, 0.06)), "deck", 0.2)


@sound("champions/breach_e")
def assault_plating(r):
    # The door swings up in 0.12 s, its foot bites the deck and three bolts go home.
    bolts = mix(*[at(mix(strike(r, "iron", 240 * 1.12 ** i, 0.3, 0.9, 0.25), smack(r, 0.03, 700, 6000, 0.005) * 0.6), 0.2 + 0.05 * i) * 0.6 for i in range(3)])
    seal = gas(r, 0.4, glide(0.4, 1400, 4200), 0.9, [(0, 0.3), (0.3, 1), (0.4, 0)], 0.15) * 0.3
    return room(r, mix(whoosh(r, 0.2, 150, 620, 0.8) * 0.8, at(door(r, 80, 1.1, 0.7), 0.12) * 1.1, bolts, at(seal, 0.32), at(rings(r, 110, 0.07, 0.25), 0.2) * 0.5), "deck", 0.2)


@sound("champions/breach_block", "soft", 3)
def block(r):
    # A shot stops dead on plate.
    return room(r, mix(strike(r, "plate", 250 * r.uniform(0.92, 1.1), 0.3, 0.8, 0.35), smack(r, 0.04, 600, 7000, 0.007) * 0.8, thump(0.14, 170, 80, 0.035) * 0.6), "tight")


@sound("champions/breach_broken", "land")
def broken(r):
    # The door has had enough: it folds and the pieces drop.
    return room(r, mix(tear(r, 0.45, 1.3) * 0.9, door(r, 112, 0.8, 0.8) * 0.8, at(rubble(r, 0.7, 420, None, "plate"), 0.08) * 0.7), "deck", 0.18)


@sound("champions/breach_shove")
def shove(r):
    # He puts his shoulder in: the door scrapes 2 m of deck and hits.
    scrape = groan(r, 0.2, glide(0.2, 120, 240), 1.0, [(0, 0.5), (0.13, 1), (0.2, 0)], (420, 1100, 2100)) * 0.6
    return room(r, mix(whoosh(r, 0.22, 160, 900, 0.7) * 0.9, scrape, at(door(r, 96, 0.9, 0.9), 0.12) * 1.1, at(smack(r, 0.07, 400, 7000, 0.012), 0.12)), "deck", 0.15)


@sound("champions/breach_r", "ult")
def hull_breach(r):
    # The rings wind up for 0.4 s, then he flies flat with the ram hammering in and out every 0.19 s.
    d = 0.8
    go = 0.4
    wind = mix(rings(r, 98, 0.1, 0.3) * 1.2, sweep_filter(tone(glide(go, 62, 196), shape="saw"), glide(go, 300, 2400), 2.0, "lp") * line(go, (0, 0.1), (go, 1)) * 0.5)
    burn = mix(fire(r, d, 1.6, [(0, 0), (0.07, 1), (0.5, 0.8), (d, 0)], 0.6) * 1.2, at(boom(r, 0.6, 125, 40, 0.15), 0.02))
    hammer = mix(*[at(mix(strike(r, "iron", 165 + 12 * i, 0.3, 0.9, 0.25), thump(0.16, 150, 62, 0.04)), 0.08 + 0.19 * i) * (0.9 - 0.12 * i) for i in range(3)])
    howl = plasma(r, d, glide(d, 98, 262, 0.8), 0.25, [(0, 0.2), (0.4, 1), (d, 0)], 9) * 0.55
    return room(r, mix(wind, at(mix(burn, hammer, howl, whoosh(r, 0.7, 150, 950, 0.6, 0.8, 0.9) * 0.9), go)), "hangar", 0.18)


@sound("champions/breach_grab", "land")
def grab(r):
    # Somebody is on the ram now.
    return room(r, mix(thump(0.2, 160, 60, 0.05), strike(r, "plate", 180, 0.35, 0.6, 0.4), smack(r, 0.06, 350, 5000, 0.012), cloth(r, 0.2, 1.0) * 0.5), "deck")


@sound("champions/breach_crash", "land")
def crash(r):
    # Clean through a wall: one crack, and the wall comes down behind him.
    return room(r, mix(smack(r, 0.1, 450, 8000, 0.016) * 1.2, boom(r, 0.7, 120, 40, 0.16), tear(r, 0.4, 0.9) * 0.6, at(rubble(r, 1.0, 340, None, "plate"), 0.05)), "hangar", 0.18)


@sound("champions/breach_r_land", "ult_land")
def hull_breach_land(r):
    # The hull opens: the door, the blast, plate torn back like a tin lid, and the air going out through it.
    open_ = mix(smack(r, 0.12, 400, 8000, 0.02) * 1.2, boom(r, 1.5, 122, 28, 0.36) * 1.2, door(r, 62, 1.9, 1.1))
    out = sweep_filter(pink(r, 1.3), glide(1.3, 1500, 260, 0.7), 1.1) * line(1.3, (0, 0), (0.15, 1), (0.6, 0.5), (1.3, 0)) * 2.0
    return room(r, mix(open_, at(tear(r, 0.75), 0.03) * 0.95, at(out, 0.1), at(fire(r, 0.9, 1.6, [(0, 1), (0.9, 0)], 1.3), 0.03) * 0.8, at(rubble(r, 1.3, 320, [(0, 80), (0.5, 40), (1.3, 5)], "plate"), 0.12) * 0.8), "hangar", 0.22)


@sound("champions/breach_passive", "soft", 2)
def momentum(r):
    # Two shoulder plates snap to and the rings answer.
    return room(r, mix(strike(r, "plate", 230, 0.35, 0.6, 0.4) * 0.8, at(strike(r, "plate", 290, 0.3, 0.6, 0.35), 0.05) * 0.6, at(rings(r, 147, 0.035, 0.14), 0.04) * 0.6), "tight")


@sound("champions/breach_fall", "land")
def fall(r):
    # His death: the rings stutter out, the ram slips off his arm and lands at 1.14 s, bouncing once.
    die = mix(*[at(rings(r, 118 - 14 * i, 0.03, 0.12), 0.05 + 0.178 * i) * (0.5 - 0.1 * i) for i in range(4)])
    down = mix(door(r, 86, 1.4, 1.0), at(strike(r, "plate", 190, 0.6, 0.6, 0.6), 0.03) * 0.5)
    suit = mix(thump(0.4, 118, 45, 0.11), strike(r, "plate", 160, 0.5, 0.5, 0.4) * 0.6, cloth(r, 0.25, 1.0) * 0.5)
    return room(r, mix(die, at(suit, 1.02) * 0.45, at(down, 1.14) * 1.2, at(door(r, 104, 0.6, 0.4), 1.38) * 0.35, at(gas(r, 0.8, 1500, 0.7, [(0, 0.8), (0.8, 0)]), 1.16) * 0.3), "deck")
