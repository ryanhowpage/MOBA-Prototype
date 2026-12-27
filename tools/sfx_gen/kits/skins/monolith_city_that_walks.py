"""City That Walks (Monolith): a brass door knocker and falling bricks. The
second form has a street outside, the third an elevated train going over. The
slots and their timing are Monolith's own (kits/monolith.py)."""
from build import sound
from kits.skins._worlds import *
from studio import *

ID = "skins/monolith_city_that_walks"


def house(r, f=130, k=1.0):
    """A whole house set down: beams, bricks and the cellar."""
    return mix(strike(r, "wood", f, 0.35, 0.8, 2.6), strike(r, "stone", f * 1.5, 0.25, 0.9, 2.2) * 0.8, thud(0.45, 118, 40, 0.13) * 1.2, bricks(r, 0.3, [(0, 40), (0.3, 8)], [(0, 1), (0.3, 0.2)]) * 0.6) * k


def life(r, form, d, start=0.0, loud=1.0):
    if form == 1:
        return np.zeros(8)
    if form == 2:
        return at(street(r, d, None, 1 if d < 0.6 else 2) * 0.9 * loud, start)
    return at(mix(train(r, d, 7.5) * 0.7, street(r, d, None, 0) * 0.4) * loud, start)


def swings(form):
    @sound(ID + "_attack" + ("" if form == 1 else "_%d" % form), "attack", 2)
    @lasts(0.46)
    def attack(r):
        f = r.uniform(0.93, 1.07)
        return room(r, mix(whoosh(r, 0.11, 200, 800, 0.8) * 0.5, at(mix(knock(r, 520 * f), brick(r, 540 * f) * 0.8, thud(0.25, 150, 54, 0.06)), 0.04), life(r, form, 0.38, 0.03, 0.75)), "tight")


@sound(ID + "_q_land", "land")
@lasts(0.78)
def well_shut(r):
    # The street folds up round them and lands.
    return room(r, mix(house(r, 120, 1.1), burst(r, 0.9, 98, 34, 0.22) * 0.8, at(bricks(r, 0.6, [(0, 45), (0.6, 5)], [(0, 1), (0.6, 0.2)]), 0.03) * 0.7), "hangar", 0.16)


def towers(form):
    @sound(ID + "_r_land" + ("" if form == 1 else "_%d" % form), "ult_land")
    @lasts(1.32)
    def singularity_land(r):
        # A building comes down floor by floor.
        floors = mix(*[at(house(r, 128 - 9 * i, 1.1 - 0.13 * i), 0.13 * i) for i in range(5)])
        return room(r, mix(floors, burst(r, 1.7, 88, 26, 0.45) * 1.2, at(bricks(r, 1.2, [(0, 60), (1.2, 6)], [(0, 1), (1.2, 0.15)]), 0.05) * 0.8, life(r, form, 1.5, 0.3, 1.3)), "hangar", 0.2)


for form in (1, 2, 3):
    swings(form)
    towers(form)


@sound(ID + "_q")
@lasts(0.75)
def well(r):
    # Three knocks, and the door opens on nothing: it closes at 0.4 s.
    raps = mix(*[at(knock(r), 0.10 * i) * (0.8 + 0.1 * i) for i in range(3)])
    return room(r, mix(raps, suck(r, 0.42, 90, 900, 2.0) * 1.1, at(creak(r, 0.3, 120, 220), 0.1) * 0.5), "deck")


@sound(ID + "_q_hum", "soft")
@lasts(0.74)
def well_hum(r):
    return room(r, mix(street(r, 0.9, [(0, 0), (0.3, 1), (0.9, 0)], 0), planet(r, 0.9, 58) * 0.5), "deck")


@sound(ID + "_w")
@lasts(0.72)
def shell(r):
    # Shutters and brick courses close round the house, and the key turns.
    courses = mix(*[at(mix(brick(r, 480 - 40 * i), strike(r, "wood", 260, 0.12, 0.8, 1.6) * 0.6, thud(0.18, 150, 66, 0.045) * 0.7), 0.1 + 0.11 * i) * (0.6 + 0.12 * i) for i in range(4)])
    return room(r, mix(bricks(r, 0.4, 28, [(0, 0.3), (0.4, 1)]) * 0.5, courses, at(latch(r), 0.62) * 0.8), "deck")


@sound(ID + "_w_burst", "land")
@lasts(0.6)
def shell_burst(r):
    return room(r, mix(house(r, 140), burst(r, 0.7, 104, 38, 0.18), bricks(r, 0.6, [(0, 80), (0.6, 8)], [(0, 1), (0.6, 0.2)]) * 0.9), "hangar", 0.15)


@sound(ID + "_w_speed", "soft")
@lasts(0.7)
def shell_speed(r):
    # He catches his own train.
    return room(r, mix(train(r, 0.7, 11, [(0, 0), (0.15, 1), (0.7, 0)]), whoosh(r, 0.6, 140, 800, 0.35) * 0.7), "deck")


@sound(ID + "_e")
@lasts(0.6)
def hook(r):
    # The front door swings wide and a line of washing runs out.
    return room(r, mix(latch(r) * 0.8, creak(r, 0.3, 150, 90) * 0.7, whoosh(r, 0.45, 160, 900, 0.35, 1.2, 0.7), at(rope(r, 0.4), 0.06) * 0.8), "deck")


@sound(ID + "_e_hit", "hit")
@lasts(0.5)
def hook_hit(r):
    return room(r, mix(knock(r, 480) * 1.1, thud(0.3, 150, 50, 0.08), bricks(r, 0.25, 40, [(0, 1), (0.25, 0.1)]) * 0.6), "deck")


@sound(ID + "_e_lunge")
@lasts(0.86)
def hook_lunge(r):
    # The whole house runs down the street and arrives at 0.5 s.
    run = mix(*[at(mix(thud(0.12, 140, 62, 0.035), bricks(r, 0.06, 60) * 0.5, strike(r, "wood", 240, 0.08, 0.7, 1.2) * 0.4), t) * a for t, a in ((0.0, 0.4), (0.17, 0.55), (0.30, 0.7), (0.41, 0.85))])
    return room(r, mix(run, suck(r, 0.5, 110, 700, 1.6) * 0.8, at(house(r, 125, 1.1), 0.5)), "hangar", 0.12)


@sound(ID + "_r", "ult")
@lasts(0.92)
def singularity(r):
    # One second of a building leaning: windows rattle, then all of it goes.
    panes = scatter(r, 1.0, [(0, 6), (1.0, 60)], lambda q: strike(q, "glass", q.uniform(1300, 2600), 0.07, 0.6, 0.08), [(0, 0.2), (1.0, 1)], 0.4)[:n_of(1.05)] * 0.5
    return room(r, mix(groan(r, 1.0, glide(1.0, 34, 100), 0.9, [(0, 0.15), (1.0, 1)], (130, 290, 620)), suck(r, 1.0, 80, 1700, 2.6) * 1.8, panes, bricks(r, 1.0, [(0, 4), (1.0, 60)], [(0, 0.2), (1.0, 1)]) * 0.5), "deck")


def tick(i):
    @sound(ID + "_horizon_tick_%d" % i, -22.0 + i)
    @lasts(0.3)
    def horizon(r):  # the lights go out one floor lower each time
        return room(r, mix(knock(r, 560 - 45 * i) * 0.8, strike(r, "steel", 1700 - 150 * i, 0.05, 0.9, 0.05) * 0.4), "deck")


for i in range(1, 5):
    tick(i)


@sound(ID + "_fall", "land")
@lasts(1.68)
def fall(r):
    # Three floors knock down (0.2, 0.39, 0.59 s), the mailbox stands at 0.96 s, all of it falls flat at 1.17 s, and its flag drops at 1.52 s.
    floors = mix(*[at(house(r, 150 - 10 * i, 0.42 + 0.06 * i), 0.2 + 0.195 * i) for i in range(3)])
    lean = groan(r, 0.5, glide(0.5, 80, 44), 0.9, [(0, 0), (0.4, 1), (0.5, 0)], (130, 290, 620)) * 0.5
    box = mix(strike(r, "plate", 420, 0.16, 0.8, 0.3), strike(r, "wood", 300, 0.08, 0.8, 1.2) * 0.6)
    flag = mix(strike(r, "plate", 820, 0.14, 0.9, 0.2), strike(r, "steel", 1500, 0.08, 0.9, 0.06) * 0.5)
    return room(r, mix(floors, at(lean, 0.68), at(box, 0.94) * 0.4, at(mix(house(r, 118, 1.15), burst(r, 0.5, 96, 36, 0.15) * 0.8), 1.17), at(flag, 1.52) * 0.5), "hangar", 0.12)


@sound(ID + "_death", "hit")  # under the fall, which plays with it
@lasts(0.9)
def death(r):
    # The power goes: a hum that sinks, and a switch on every floor as it comes down.
    hum = bp(tone(glide(0.85, 240, 70), shape="saw"), 90, 900) * line(0.85, (0, 0.7), (0.85, 0)) * 0.7
    off = mix(*[at(mix(latch(r) * 0.4, strike(r, "wood", 520 - 50 * i, 0.05, 0.9, 1.0) * 0.6), 0.12 + 0.195 * i) for i in range(4)])
    return room(r, mix(hum, off, street(r, 0.8, [(0, 0.8), (0.8, 0)], 0)), "deck", 0.18)


@sound("skin_cues/monolith_city_that_walks_kill", "soft")
@lasts(0.92)
def kill(r):
    # The doorbell, with the train going home behind it.
    return room(r, mix(chime(r, 659.3, 0.9), at(chime(r, 523.3, 1.0), 0.32), train(r, 1.2, 7.5) * 0.45), "hangar", 0.14)
