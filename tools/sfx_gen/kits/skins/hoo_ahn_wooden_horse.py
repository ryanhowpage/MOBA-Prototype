"""The Wooden Horse (Hoo-Ahn): creaking timber, a bronze gate bolt, rope pulled
tight, and a low war drum under both ultimates."""
from kits.skins._engines import *
from kits.skins._myths import gong, hinge, wood
from kits.skins._harbor import rope


def own(slot, kind="cast", takes=1):
    def add(fn):
        one = lambda r: tail_off(fn(r), 0.15)
        one.__module__ = fn.__module__
        sound("skins/hoo_ahn_wooden_horse_" + slot, kind, takes)(one)
        return fn
    return add


def plank(r, f=240, k=1.0, d=0.2):
    """A board knocked or snapped back."""
    return mix(strike(r, "wood", f * r.uniform(0.96, 1.04), d, 0.8, 0.5), thud(0.12, 170, 80, 0.03) * 0.6, smack(r, 0.025, 500, 4200, 0.006) * 0.6) * k


def drum(r, k=1.0, f=88):
    """A war drum as wide as a cart: a skin, and a long way down."""
    return mix(thud(0.7, f * 1.7, f * 0.55, 0.17) * 1.3, tone(glide(0.6, f * 1.25, f), 0.6) * decay(0.6, 0.17, 0.002) * 0.7, smack(r, 0.05, 160, 1400, 0.012) * 0.7, strike(r, "wood", f * 3.1, 0.12, 0.5, 0.3) * 0.25) * k


def bolt(r, f=262, k=1.0, d=0.5):
    """A bronze bar thrown across a gate: it slides, and it is home."""
    slide = bp(white(r, 0.13), 700, 2600) * bell(0.13, 0.8, 1.3) * 0.35
    return mix(slide, at(mix(strike(r, "bell", f, d, 0.8, 0.22, 0.02), strike(r, "iron", f * 0.62, 0.3, 0.9, 0.3), thud(0.24, 140, 56, 0.05), smack(r, 0.03, 500, 4600, 0.007) * 0.7), 0.11)) * k


def creak(r, d, a=70, b=130, k=1.0):
    return mix(hinge(r, d, a, b), groan(r, d, glide(d, a * 1.3, b * 1.2), 0.75, [(0, 0), (d * 0.3, 1), (d, 0)], (320, 760, 1450)) * 0.7) * k


def shot(r, big=1.0):
    """A bronze throat: a round boom with wood shaking all round it."""
    return mix(thud(0.42 * big, 175, 50, 0.085 * big) * 1.2, burst(r, 0.5 * big, 115, 40, 0.09 * big) * 0.7, strike(r, "bell", 196 / big, 0.45 * big, 0.7, 0.18, 0.02) * 0.5,
               smack(r, 0.05, 300, 4800, 0.012) * 1.2, at(plank(r, 300, 0.6), 0.03), at(plank(r, 390, 0.4), 0.11))


def splinters(r, d=0.35, k=1.0):
    return scatter(r, d, 46, lambda q: strike(q, "wood", q.uniform(620, 1700), 0.07, 0.9, 0.35), [(0, 1), (d, 0)]) * 0.6 * k


@own("attack", "attack", 2)
def attack(r):
    return room(r, mix(shot(r, 0.66), at(splinters(r, 0.15, 0.7), 0.02)), "tight")


@own("attack_second", "attack", 2)
def attack_cannon(r):
    # A nail as long as a forearm leaves: the string, then the hum of it going.
    hum = whoosh(r, 0.32, 500, 2100, 0.2, 1.6, 0.3, 1.4)
    return room(r, mix(shot(r, 0.85), strike(r, "wood", 150, 0.3, 0.9, 0.5) * 0.6, at(hum, 0.03) * 0.6), "deck")


@own("reload", "soft", 1)
def reload(r):
    # Three jars set in their slot, each a little higher.
    return room(r, mix(creak(r, 0.2, 90, 130, 0.4), *[at(mix(strike(r, "stone", 520 * 1.12 ** i, 0.16, 0.6, 0.6), plank(r, 330 * 1.1 ** i, 0.5)), 0.16 + 0.24 * i) for i in range(3)]), "deck", 0.1)


@own("loaded", "soft", 1)
def loaded(r):
    return room(r, bolt(r, 294, 0.9), "tight")


@own("passive", "soft", 1)
def passive(r):
    return room(r, bolt(r, 330, 0.7), "tight")


@own("q", "cast", 1)
def scattershot(r):
    nails = scatter(r, 0.35, 60, lambda q: strike(q, "bell", q.uniform(1100, 2500), 0.08, 0.9, 0.1, 0.03) * 0.5, [(0, 1), (0.35, 0)])
    return room(r, mix(shot(r, 1.05), at(nails, 0.03) * 0.6, at(splinters(r, 0.4), 0.05), at(cloth(r, 0.2, 0.8), 0.04) * 0.4), "deck")


@own("q_impact", "hit", 2)
def nailed(r):
    return room(r, mix(*[at(plank(r, r.uniform(260, 460), 0.8, 0.12), t) for t in (0, 0.02, 0.045)], strike(r, "bell", 900, 0.12, 0.9, 0.1, 0.03) * 0.3, thud(0.16, 170, 80, 0.035) * 0.7), "tight")


@own("e")
def shields(r):
    # Shields lock one after another, and the timber starts to move.
    locks = [at(mix(strike(r, "bell", 330 + 26 * i, 0.3, 0.8, 0.2, 0.02), strike(r, "iron", 240 + 20 * i, 0.14, 0.9, 0.25), smack(r, 0.02, 500, 4200, 0.005) * 0.5) * 0.7, 0.055 * i) for i in range(5)]
    return room(r, mix(*locks, at(creak(r, 0.4, 60, 105, 0.7), 0.1), at(plank(r, 150, 1.0), 0.32), at(plank(r, 135, 1.0), 0.47)), "deck")


@own("walk_shot", "hit", 1)
def walk_shot(r):
    return room(r, mix(shot(r, 0.44), at(plank(r, 420, 0.4), 0.06)), "tight")


@own("r", "ult")
def leap(r):
    # Two beats of the drum, a shot into the floor, and every joint complains.
    up = whoosh(r, 0.5, 240, 1100, 0.6, 1.1, 0.6, 1.4)
    return room(r, mix(drum(r, 0.9), at(shot(r, 1.15), 0.02), at(drum(r, 1.1), 0.21), at(up, 0.08) * 0.7, at(creak(r, 0.45, 80, 170), 0.1), at(splinters(r, 0.3), 0.05)), "hangar", 0.12)


@own("slam", "ult_land", 1)
def slam(r):
    # The drum, once, as loud as it goes; then boards going in three rings.
    rings = [at(mix(burst(r, 0.5, 100 - 12 * i, 36, 0.12) * (0.8 - 0.2 * i), *[at(plank(r, r.uniform(150, 330), 0.9), float(t)) for t in r.random(5) * 0.12]), 0.075 * i) for i in range(3)]
    return room(r, mix(drum(r, 1.7, 74), wood(r, 1.3) * 0.9, boom(r, 0.8, 90, 30, 0.24) * 0.8, smack(r, 0.08, 220, 4600, 0.018), *rings, at(splinters(r, 0.45, 1.2), 0.1)), "hangar", 0.14)


@own("w")
def let_go(r):
    return room(r, mix(bolt(r, 247, 0.8), at(rope(r, 0.25, 110, 180), 0.08) * 0.7), "deck", 0.1)


@own("unfold")
def unfold(r):
    # 0.75 s: the chest opens, the barrel is run out on its ropes, and it stops.
    pulls = [at(rope(r, 0.16, 100 + 14 * i, 170 + 14 * i) * 0.6, 0.12 + 0.17 * i) for i in range(3)]
    return room(r, mix(creak(r, 0.55, 62, 128, 0.9), *pulls, at(plank(r, 210, 0.8), 0.3), at(wood(r, 0.8, 0.35), 0.66), at(bolt(r, 220, 1.0, 0.25), 0.6)), "tight")


@own("fold")
def fold(r):
    return room(r, mix(creak(r, 0.5, 125, 60, 0.9), at(rope(r, 0.3, 170, 100) * 0.6, 0.1), at(wood(r, 0.9, 0.35), 0.58), at(wood(r, 1.0, 0.35), 0.69), at(bolt(r, 262, 0.7, 0.25), 0.62)), "tight")


@own("cq")
def aim(r):
    # A windlass wound to its last notch: rope tighter and tighter.
    d = 0.5
    tight = groan(r, d, glide(d, 90, 330, 1.4), 0.8, [(0, 0.2), (0.45, 1), (d, 0)], (420, 980, 1900))
    notes = tone(glide(d, 147, 392, 1.5), d, "saw")
    return room(r, mix(tight, lp(notes, 1300) * line(d, (0, 0), (0.46, 0.35), (d, 0)), *[at(plank(r, 420 + 50 * i, 0.5, 0.08), 0.09 * i) for i in range(5)]), "tight", 0.08)


@own("fire", "ult")
def bolt_away(r):
    # Both gates burst, and something very heavy has already left.
    gates = [at(mix(wood(r, 0.8, 0.3) * 0.7, strike(r, "bell", 392 + 98 * i, 0.4, 0.8, 0.2, 0.02) * 0.5), 0.03 + 0.05 * i) for i in range(2)]
    twang = tone(glide(0.4, 150, 92), 0.4, "saw")
    away = whoosh(r, 0.6, 300, 2000, 0.12, 1.4, 0.5, 1.2)
    return room(r, mix(smack(r, 0.06, 700, 6500, 0.01) * 1.5, shot(r, 1.35), lp(twang, 900) * decay(0.4, 0.1, 0.002) * 0.5, *gates, at(away, 0.02) * 0.8), "hangar", 0.14)


@own("cq_impact", "hit", 1)
def struck(r):
    return room(r, mix(wood(r, 1.0, 0.4), strike(r, "bell", 220, 0.5, 0.95, 0.25, 0.02) * 0.8, thud(0.34, 165, 46, 0.085) * 1.2, at(splinters(r, 0.3), 0.02)), "deck")


@own("execute", "land")
def execute(r):
    # The city's gate shuts, and the big gong says so.
    return room(r, mix(wood(r, 1.2), at(bolt(r, 196), 0.12), at(gong(r, 98, 1.1, 0.5), 0.28) * 0.8), "hangar", 0.14)


@own("ce")
def sights(r):
    wheel = [at(strike(r, "wood", 540 + 45 * i, 0.06, 0.8, 0.3) * 0.7, 0.045 * i) for i in range(7)]
    return room(r, mix(rope(r, 0.34, 120, 230) * 0.6, *wheel, at(strike(r, "bell", 784, 0.5, 0.6, 0.3, 0.01), 0.36) * 0.6, at(plank(r, 480, 0.5), 0.35)), "deck")


@own("cr", "ult")
def anchors(r):
    # Four anchors, four ropes, and the drum that says nobody is leaving.
    bites = [at(mix(strike(r, "bell", 165 - 8 * i, 0.4, 0.9, 0.2, 0.02) * 0.7, rubble(r, 0.25, 420) * 0.5, thud(0.25, 130, 50, 0.06)), t) for i, t in enumerate((0.09, 0.16, 0.23, 0.31))]
    return room(r, mix(drum(r, 1.0), *bites, at(rope(r, 0.45, 90, 210), 0.25), at(drum(r, 1.3), 0.42), at(drum(r, 0.6, 80), 0.66)), "hangar", 0.12)


@own("pull_up", "soft")
def pull_up(r):
    return room(r, mix(rope(r, 0.3, 190, 90) * 0.8, rubble(r, 0.3, 440) * 0.5, at(plank(r, 180, 0.9), 0.28)), "deck")


@own("death", "land")
def death(r):
    # Something holding it up is not any more.
    return room(r, mix(wood(r, 0.8, 0.35), at(creak(r, 0.7, 120, 48), 0.03), at(splinters(r, 0.5, 0.8), 0.05), at(cloth(r, 0.25, 1.0), 0.3) * 0.4), "deck")


@own("fall", "land")
def fall(r):
    # It kneels at 0.6 s, the hatch falls open at 1.0 and swings, and a rope runs out.
    run = [at(cloth(r, 0.07, 0.8) * 0.5, 1.16 + 0.045 * i) for i in range(3)]
    return room(r, mix(at(creak(r, 0.55, 95, 45, 0.8), 0.05), at(mix(wood(r, 1.1, 0.4), thud(0.3, 110, 42, 0.08)), 0.6), at(plank(r, 175, 1.0, 0.3), 1.0), at(creak(r, 0.2, 130, 100, 0.4), 1.06), *run), "deck", 0.1)
