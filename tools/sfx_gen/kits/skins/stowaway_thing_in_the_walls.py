"""Thing In The Walls (Stowaway): a scribbling crayon, a closet door and quiet
laughing. With each form there are more doors, and more of them laugh."""
from kits.skins._midnight import *

ID = "skins/stowaway_thing_in_the_walls_"


def rap(r, n=2, gap=0.09, f=420):
    """Knuckles on the inside of a panel."""
    return mix(*[at(mix(strike(r, "wood", f, 0.1, 0.8, 1.3), thud(0.08, 210, 110, 0.02) * 0.5), gap * i) for i in range(n)])


@by_form(ID + "attack", "attack", (1, 3), 2)
def attack(r, f):
    k = r.uniform(0.92, 1.1)
    more = at(giggle(r, 2, 1.25 * k, 0.07), 0.12) * 0.6 if f == 3 else np.zeros(1)
    return room(r, mix(whoosh(r, 0.12, 420, 1900, 0.4, 1.4, 0.3) * 0.7, crayon(r, 0.13, 2, 1500 * k) * 1.1, at(mix(thud(0.12, 200, 85, 0.032), strike(r, "wood", 470 * k, 0.08, 0.85, 1.0) * 0.6), 0.04), more), "tight")


@sound(ID + "q")
def scribble(r):
    return room(r, mix(whoosh(r, 0.18, 320, 1700, 0.4, 1.2, 0.4) * 0.8, crayon(r, 0.36, 6, 1350) * 1.3, thud(0.14, 175, 78, 0.035) * 0.7), "deck")


@sound(ID + "q_impact", "hit", 2)
def scribbled_on(r):
    k = r.uniform(0.93, 1.08)
    return room(r, mix(thud(0.16, 200, 74, 0.042), smack(r, 0.04, 500, 4600, 0.009), crayon(r, 0.16, 3, 1700 * k) * 0.9, strike(r, "wood", 360 * k, 0.1, 0.9, 1.1) * 0.6), "tight")


@sound(ID + "passive_second_stab", "hit", 2)
def crossed_out(r):
    # Back across it, harder, and the crayon snaps.
    k = r.uniform(0.94, 1.07)
    return room(r, mix(thud(0.17, 215, 74, 0.045), crayon(r, 0.2, 3, 2200 * k) * 1.1, smack(r, 0.04, 600, 5600, 0.008), at(strike(r, "wood", 1500 * k, 0.04, 1.0, 0.8), 0.15) * 0.7), "tight")


@sound(ID + "w")
def into_the_closet(r):
    # The door is open before she gets there; it shuts at 0.25 s, and something behind it laughs.
    return room(r, mix(latch(r), hinge(r, 0.2, 300, 1.5) * 0.4, whoosh(r, 0.2, 300, 1500, 0.6, 1.2, 0.4) * 0.6, at(slam(r), 0.25) * 1.1, at(lp(giggle(r, 3, 0.95), 2600), 0.45) * 0.8), "deck")


@sound(ID + "e")
def out_of_the_closet(r):
    # Banged open by 0.07 s.
    return room(r, mix(latch(r) * 0.8, at(slam(r, 0.85), 0.03), at(hinge(r, 0.24, 420, 0.75), 0.06) * 0.6, at(whoosh(r, 0.34, 320, 1900, 0.4, 1.3, 0.5), 0.04), at(crayon(r, 0.2, 4, 1500), 0.08) * 0.6), "deck")


@sound(ID + "e_impact", "hit", 2)
def door_in_the_face(r):
    return room(r, mix(slam(r, r.uniform(0.8, 0.9)), at(crayon(r, 0.16, 3, 1200), 0.03) * 0.6, at(giggle(r, 2, 1.1), 0.18) * 0.4), "tight")


@by_form(ID + "r", "ult", (1, 2, 3))
def every_door(r, f):
    # Doors spring up at a run, all shut together at 0.41 s, and then it laughs: one of it, two, three.
    n = 5 + 2 * f
    d = 1.35 + 0.12 * f
    run = mix(*[at(mix(slam(r, 0.62), latch(r)), 0.02 + 0.34 * i / n) * (0.4 + 0.03 * i) for i in range(n)])
    laughs = mix(*[at(giggle(r, 5, (0.85, 1.1, 0.68)[i], 0.1), 0.62 + 0.07 * i) for i in range(f)])
    return cut(room(r, mix(crayon(r, 0.38, 8, 1500) * 0.8, run, at(mix(slam(r, 1.25), burst(r, 0.5, 130, 48, 0.12)), 0.41) * 1.3, at(hinge(r, 0.5, 210, 1.4), 0.55) * 0.5, laughs * 1.0), "deck", 0.2), d, 0.3)


@sound(ID + "r_impact", "hit", 2)
def from_the_walls(r):
    k = r.uniform(0.94, 1.07)
    return room(r, mix(burst(r, 0.36, 140, 50, 0.085), slam(r, 0.9 * k) * 0.9, crayon(r, 0.22, 4, 1500 * k) * 0.9), "deck")


@sound(ID + "passive", "soft")
def in_the_wall(r):
    return room(r, mix(lp(rap(r, 2, 0.11, 380), 2400), at(lp(giggle(r, 2, 0.9), 2200), 0.22) * 0.7), "tight")


@sound(ID + "passive_exit", "soft")
def looks_out(r):
    return room(r, mix(latch(r), hinge(r, 0.24, 340, 1.3) * 0.9, at(crayon(r, 0.14, 2, 1600), 0.12) * 0.6), "tight")


@sound(ID + "passive_hop", "soft")
def next_door(r):
    return room(r, mix(slam(r, 0.7) * 0.7, at(rap(r, 2, 0.05, 520), 0.1) * 0.6, at(mix(latch(r), hinge(r, 0.16, 400, 1.3) * 0.7), 0.22)), "tight")


@sound(ID + "passive_crit", "soft")
def pressed_hard(r):
    return room(r, mix(thud(0.18, 205, 64, 0.05) * 1.1, crayon(r, 0.24, 5, 2000) * 1.1, at(giggle(r, 2, 1.2, 0.07), 0.1) * 0.5), "tight")


@sound(ID + "passive_mark", "soft")
def drawn_on(r):
    # A cross on whoever is next.
    return room(r, mix(crayon(r, 0.13, 1, 1250), at(crayon(r, 0.13, 1, 1600), 0.17), at(giggle(r, 2, 1.0), 0.32) * 0.5), "tight")


@sound(ID + "passive_burst", "land")
def it_gets_out(r):
    return room(r, mix(burst(r, 0.55, 132, 45, 0.12), slam(r, 1.15) * 1.1, crayon(r, 0.3, 6, 1700) * 0.9, at(giggle(r, 3, 0.8), 0.2) * 0.6), "deck")


def crease(r, d=0.12, f=1.0):
    """Thick paper folded once and pressed flat."""
    return mix(bp(white(r, d), 900 * f, 5200 * f) * slow(r, d, 90, 0.1, 1.0) * bell(d, 0.6, 1.3) * 1.5, at(bp(white(r, 0.03), 600, 3600) * decay(0.03, 0.007, 0.0005) * 1.8, d * 0.8))


@sound(ID + "fall", "land")
def fall(r):
    # Folded at the waist 0.46 s, the knees 0.80 s, the neck 1.01 s; flat on the deck at 1.2 s, and a corner curls.
    # Then the closet door shuts by itself.
    flat = mix(smack(r, 0.05, 500, 4800, 0.012), thud(0.3, 135, 50, 0.08) * 1.4, crease(r, 0.08, 0.8))
    return cut(room(r, mix(crayon(r, 0.3, 4, 1200) * 0.3, at(crease(r, 0.16, 0.8), 0.33) * 0.55, at(crease(r, 0.14, 0.95), 0.69) * 0.55, at(crease(r, 0.12, 1.15), 0.91) * 0.6, at(flat, 1.19) * 1.7, at(crease(r, 0.2, 1.3), 1.36) * 0.35, at(giggle(r, 2, 0.8, 0.13), 1.55) * 0.35, at(hinge(r, 0.22, 260, 0.8), 1.92) * 0.4, at(slam(r, 1.0), 2.2) * 0.7), "deck"), 2.6, 0.2)
