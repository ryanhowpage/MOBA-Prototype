"""Master Builder (Truss): a pencil and a ruler. The second form hammers timber,
the third sets the last stone. Each thing he makes is drawn first and then
turns solid. The slots and their timing are Truss's own (kits/truss.py)."""
from build import sound
from kits.skins._worlds import *
from studio import *

ID = "skins/truss_master_builder"


def solid(r, form, k=1.0):
    """The moment a drawing turns into a thing, in what the form builds with."""
    if form == 1:
        return mix(paper(r, 0.16, 0.8) * 0.8, ruler(r)) * k
    if form == 2:
        return mix(hammer(r, 820), strike(r, "wood", 170, 0.3, 0.8, 2.4), thud(0.25, 150, 56, 0.06) * 0.8) * k
    return mix(stone(r, 175, 1.1), thud(0.35, 130, 44, 0.10) * 1.1, at(chime(r, 1174.7, 0.5), 0.02) * 0.35) * k


def swings(form):
    @sound(ID + "_attack" + ("" if form == 1 else "_%d" % form), "attack", 2)
    @lasts(0.34)
    def attack(r):
        return room(r, mix(scribble(r, 0.13, 2) * 0.9, at(solid(r, form, r.uniform(0.9, 1.0)), 0.06)), "tight")


def turrets(form):
    @sound(ID + "_q" + ("" if form == 1 else "_%d" % form))
    @lasts(0.82)
    def arc_turret(r):
        # The first line at 0.075 s, half a second of drawing, and it stands at 0.5 s.
        work = scribble(r, 0.42, 5)
        if form > 1:
            work = mix(work * 0.6, *[at(hammer(r, 760 + 90 * i), 0.02 + 0.13 * i) * 0.6 for i in range(3)])
        return room(r, mix(ruler(r) * 0.7, at(work, 0.075), at(solid(r, form), 0.5)), "deck")


def keystones(form):
    @sound(ID + "_r" + ("" if form == 1 else "_%d" % form), "ult")
    @lasts(1.89)
    def keystone(r):
        # He rules the plan for a second while the courses come down, and the last piece lands at 1.0 s.
        drawing = mix(ruler(r) * 0.45, at(scribble(r, 0.85, 7, [(0, 0.6), (0.85, 1.1)]), 0.06))
        courses = mix(*[at(solid(r, form, 0.45 + 0.1 * i), 0.4 + 0.2 * i) for i in range(3)])
        lands = mix(solid(r, form, 1.2), burst(r, 1.0, 100, 32, 0.28) * 1.2, stone(r, 140, 0.9), at(rubble(r, 0.7, 420), 0.04) * 0.5)
        chord = swell(r, 1.0, [293.7, 440.0, 587.3], [(0, 0), (0.12, 1), (1.0, 0)]) * 0.5
        return room(r, mix(drawing * 0.9, courses, at(lands, 1.0), at(chord, 1.02)), "hangar", 0.16)


for form in (1, 2, 3):
    swings(form)
    keystones(form)
    turrets(form)


def walls(form):
    @sound(ID + "_w" + ("" if form == 1 else "_%d" % form))
    @lasts(0.95)
    def blast_wall(r):
        # One long line at 0.07 s, ticks along it, and the wall stands up at 0.4 s from end to end.
        up = mix(*[at(solid(r, form, 0.95 - 0.12 * i), 0.4 + 0.055 * i) for i in range(5)])
        return room(r, mix(ruler(r) * 0.7, at(scribble(r, 0.32, 1), 0.07) * 1.1, up, at(burst(r, 0.6, 104, 40, 0.14), 0.41) * 0.7), "deck")


walls(1)
walls(3)


@sound(ID + "_bolt", "attack", 3)
@lasts(0.22)
def turret_bolt(r):
    # A pencil leaves in a hurry.
    f = r.uniform(0.94, 1.06)
    return room(r, mix(strike(r, "wood", 560 * f, 0.08, 1.0, 1.2), whoosh(r, 0.14, 900 * f, 3600 * f, 0.3, 1.8, 0.2) * 0.9, thud(0.08, 230, 120, 0.02) * 0.5), "tight")


@sound(ID + "_e")
@lasts(0.7)
def tripwire(r):
    # A scrap of plan goes down at 0.07 s, the dividers walk round it in three steps, and it is quiet.
    steps = mix(*[at(mix(strike(r, "steel", 1500 + 260 * i, 0.10, 0.9, 0.07), strike(r, "wood", 620, 0.05, 0.8, 0.8) * 0.5), 0.2 + 0.12 * i) * 0.8 for i in range(3)])
    return room(r, mix(paper(r, 0.16), at(steps, 0.0)), "deck")


@sound(ID + "_mine", "land")
@lasts(0.75)
def tripwire_blast(r):
    return room(r, mix(burst(r, 0.65, 120, 42, 0.16), smack(r, 0.08, 500, 6000, 0.014), hammer(r, 700), at(paper(r, 0.4, 1.2), 0.03) * 0.9, at(bricks(r, 0.4, 25, [(0, 1), (0.4, 0.2)]), 0.05) * 0.5), "deck")


@sound(ID + "_passive", "soft")
@lasts(0.42)
def dug_in(r):
    return room(r, mix(scribble(r, 0.14, 1), at(ruler(r), 0.12) * 0.8, at(chime(r, 1568.0, 0.3), 0.14) * 0.3), "tight")


@sound(ID + "_fall", "land")
@lasts(1.55)
def fall(r):
    # He drops at 0.5 s and lies flat; the pencil rolls away from 1.2 s.
    d = 0.5
    roll = mix(*[at(strike(r, "wood", 820, 0.04, 0.7, 0.8), t) * a for t, a in ((0.0, 0.6), (0.09, 0.5), (0.19, 0.42), (0.30, 0.34), (0.43, 0.25))])
    drop = mix(strike(r, "plate", 190, 0.6, 0.7, 0.6), thud(0.4, 130, 44, 0.11) * 1.1, tumble(r, 0.3, 5, 320, 0.6, 0.2))
    return room(r, mix(paper(r, d, 0.8) * 0.6, at(drop, 0.5), at(paper(r, 0.3, 0.7), 0.85) * 0.5, at(roll, 1.2)), "deck")


@sound(ID + "_death", "land")
@lasts(0.99)
def death(r):
    # Every line he drew comes undone: the scratching runs backward and lets go.
    undone = scribble(r, 1.0, 8, [(0, 1.0), (1.0, 0.25)])[::-1]
    loose = mix(*[at(strike(r, "wood", 520 - 40 * i, 0.10, 0.8, 1.5), 0.1 + 0.15 * i) * (0.6 - 0.07 * i) for i in range(6)])
    return room(r, mix(undone * 0.8, loose, creak(r, 0.9, 90, 48) * 0.4), "deck", 0.18)


@sound("skin_cues/truss_master_builder_kill", "soft")
@lasts(0.95)
def kill(r):
    # Four lines round the edge of the sheet, and signed.
    return room(r, mix(scribble(r, 0.5, 4), at(ruler(r), 0.5) * 0.8, at(mix(chime(r, 587.3, 0.6), chime(r, 880.0, 0.6) * 0.7), 0.52)), "deck", 0.18)
