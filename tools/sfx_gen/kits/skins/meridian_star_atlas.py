"""Star Atlas (Meridian): turning pages, a brass click and soft bells. The
page is opened, the catch clicks, and a bell rings for every star marked."""
from build import sound
from kits.skins._sky import *

ID = "skins/meridian_star_atlas_"
## The bells: a pentatonic run, so any constellation is a tune.
BELLS = [784.0, 880.0, 1046.5, 1174.7, 1318.5, 1568.0, 1760.0, 2093.0]


def mark(r, f, d=0.6, soft=0.4):
    """A star marked on the page: the catch, and its bell."""
    return mix(click(r, 2300 * r.uniform(0.94, 1.06)) * 0.35, tinkle(r, f, d, soft))


def draw(r, tune, step, d=0.6, fade=0.04):
    """A constellation, star by star."""
    return mix(*[at(mark(r, BELLS[k], d) * (1 - fade * i), step * i) for i, k in enumerate(tune)])


def gears(r, d, rate=30, amp=None):
    """The little globes going round on their pins."""
    return scatter(r, d, rate, lambda q: click(q, float(q.uniform(2600, 3900))), amp, 0.4) * 0.3


def staff(r, size=1.0):
    return mix(strike(r, "wood", 210 / size, 0.3, 0.8, 1.6), strike(r, "steel", 690 / size, 0.35, 0.8, 0.16) * 0.4, thump(0.2, 160 / size, 62, 0.05), smack(r, 0.03, 700, 5000, 0.005) * 0.4)


@sound(ID + "attack", "attack", 3)
def attack(r):
    k = int(r.integers(1, 5))
    return room(r, mix(whoosh(r, 0.13, 220, 1200, 0.7) * 0.6, at(staff(r, 0.85), 0.03), at(mark(r, BELLS[k], 0.35), 0.04) * 0.6, at(tinkle(r, BELLS[k + 2], 0.3), 0.10) * 0.35, page(r, 0.12) * 0.35), "deck")


@sound(ID + "q")
def route(r):
    # The page turns, and the road is marked from one end to the other.
    return room(r, mix(page(r, 0.24) * 1.0, at(draw(r, [0, 2, 1, 3, 4, 6], 0.065, 0.55), 0.10), at(mix(staff(r, 1.0) * 0.8, click(r) * 0.7), 0.34)), "deck", 0.2)


@sound(ID + "passive_route_toll", "soft", 2)
def toll(r):
    return room(r, mix(click(r, 1900) * 0.8, tinkle(r, BELLS[int(r.integers(0, 3))], 0.45, 0.5), page(r, 0.1) * 0.3), "tight")


@sound(ID + "w")
def waypoint(r):
    # The staff goes down on the page, a globe is set spinning, and the far star answers.
    return room(r, mix(at(staff(r, 1.2), 0.025), at(draw(r, [1, 3, 5], 0.07, 0.5), 0.07), gears(r, 0.6, 30, [(0, 1), (0.6, 0.1)]), at(page(r, 0.26), 0.12) * 0.8, at(tinkle(r, 2093.0, 0.7), 0.42) * 0.45), "deck", 0.2)


@sound(ID + "w_land", "land")
def arrive(r):
    # Out of the open book: the covers bang back and the pages come after.
    pages = mix(*[at(page(r, 0.2, 1.0 + 0.2 * i), 0.08 + 0.11 * i) * (0.9 - 0.16 * i) for i in range(4)])
    return room(r, mix(boom(r, 0.6, 115, 44, 0.15), strike(r, "wood", 140, 0.35, 0.9, 1.6), staff(r, 1.4), pages, at(draw(r, [4, 2, 5], 0.05, 0.6), 0.04) * 0.7), "hangar", 0.15)


@sound(ID + "e")
def boundary(r):
    # The staff is shoved out; at 0.25 s the posts light one after another and the catches lock.
    posts = mix(*[at(mark(r, BELLS[k], 0.6), 0.25 + 0.04 * i) for i, k in enumerate((0, 2, 4, 5, 7))])
    return room(r, mix(whoosh(r, 0.16, 180, 800, 0.6) * 0.8, at(staff(r, 1.1), 0.04) * 0.8, page(r, 0.24) * 0.8, posts, at(mix(click(r, 1500), at(click(r, 1300), 0.05)), 0.46) * 0.8), "deck", 0.2)


@sound(ID + "r", "ult")
def meridian(r):
    # The big page, the globes set turning, and the line struck at 0.5 s: every bell on it at once, then one by one.
    wind = gears(r, 0.5, 60, [(0, 0.3), (0.5, 1)])
    hit = mix(boom(r, 0.9, 110, 40, 0.22), staff(r, 1.6), *[tinkle(r, f, 1.3, 0.7) * 0.5 for f in (784.0, 1174.7, 1568.0)], smack(r, 0.07, 400, 5000, 0.015) * 0.7)
    after = draw(r, [7, 5, 6, 4, 5, 3, 2], 0.13, 0.7, 0.09)
    planets = swell(r, 1.5, [196.0, 293.7, 392.0], [(0, 0), (0.15, 1), (1.5, 0)], 900)
    return cut(room(r, mix(page(r, 0.36, 1.6) * 1.1, wind, at(whoosh(r, 0.44, 200, 1700, 0.85, 1.2, 0.5), 0.05) * 0.8, at(hit, 0.5) * 1.2, at(planets, 0.5) * 0.7, at(after, 0.72) * 0.7, at(gears(r, 1.0, 18, [(0, 1), (1.0, 0.1)]), 0.6)), "hangar", 0.2, longest=3), 2.45, 0.5)


@sound(ID + "fall", "land")
def fall(r):
    # They sit down hard at 0.6 s; the globe hits the deck at 1.23, hops, and rolls until 1.5; the hat slides over the face.
    globe = mix(strike(r, "wood", 420, 0.16, 0.9, 1.4), strike(r, "steel", 1250, 0.2, 0.8, 0.12) * 0.4, thump(0.14, 210, 95, 0.035) * 0.7)
    roll = mix(*[at(strike(r, "wood", 400 * r.uniform(0.95, 1.05), 0.06, 0.6, 0.8), t) * a for t, a in ((0.0, 0.5), (0.06, 0.35), (0.12, 0.25), (0.17, 0.17), (0.21, 0.1))])
    return room(r, mix(at(staff(r, 1.1), 0.42) * 0.45, at(mix(thump(0.38, 128, 48, 0.1) * 1.6, cloth(r, 0.3, 1.0) * 0.8, strike(r, "wood", 160, 0.25, 0.6, 0.9) * 0.4), 0.58), at(cloth(r, 0.25, 0.4), 1.02) * 0.4, at(globe, 1.22) * 0.75, at(roll, 1.40) * 0.6), "deck", 0.2, longest=1.75)


@sound(ID + "death")
def lines_out(r):
    # The five gold lines on the coat go out, one every 0.18 s from 0.64, each a little lower. Then the pages blow over.
    out = mix(*[at(mix(tinkle(r, f, 0.4, 0.3), click(r, 2600) * 0.25), 0.64 + 0.176 * i) * (0.95 - 0.08 * i) for i, f in enumerate((1760.0, 1568.0, 1318.5, 1174.7, 1046.5))])
    return room(r, mix(mark(r, 2093.0, 0.5) * 0.6, gears(r, 0.55, 26, [(0, 1), (0.55, 0.1)]), out, at(mix(page(r, 0.22), at(page(r, 0.2), 0.12) * 0.6, tinkle(r, 784.0, 0.45, 0.3) * 0.6), 1.56) * 0.8), "deck", 0.22, longest=2.0)
