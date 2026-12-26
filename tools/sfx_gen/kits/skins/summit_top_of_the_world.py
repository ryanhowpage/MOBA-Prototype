"""Top Of The World (Summit): a rope and a pick. The second form stands in a
thin wind, the third brings a slow avalanche down with every big hit. The slots
and their timing are Summit's own (kits/summit.py)."""
from build import sound
from kits.skins._worlds import *
from studio import *

ID = "skins/summit_top_of_the_world"


def life(r, form, d, start=0.0, loud=1.0):
    if form == 1:
        return np.zeros(8)
    wind = north_wind(r, d, 560, 1300, 6.0) * 0.8
    if form == 2:
        return at(wind * loud, start)
    slide = mix(snow_fall(r, d, 1.3, [(0, 0), (d * 0.35, 1), (d, 0)]) * 1.1, planet(r, d, 48) * 0.5)
    return at(mix(wind * 0.5, slide) * loud, start)


def swings(form):
    @sound(ID + "_attack" + ("" if form == 1 else "_%d" % form), "attack", 2)
    @lasts(0.44)
    def attack(r):
        f = r.uniform(0.94, 1.06)
        return room(r, mix(whoosh(r, 0.12, 320, 1500, 0.8) * 0.6, at(mix(pick(r, 1400 * f), snow_step(r, 1.2) * 0.6), 0.04), life(r, form, 0.36, 0.04, 0.8)), "tight")


def rocks(form):
    @sound(ID + "_q_land" + ("" if form == 1 else "_%d" % form), "land")
    @lasts(1)
    def rockfall_land(r):
        # A cornice lands: blocks first, then the snow that was behind them.
        return room(r, mix(burst(r, 0.9, 112, 36, 0.2), tumble(r, 0.35, 7, 210, 1.0, 0.4), at(snow_fall(r, 1.0, 1.0), 0.03) * 1.1, life(r, form, 1.0, 0.12)), "hangar", 0.18)


def drops(form):
    @sound(ID + "_r_land" + ("" if form == 1 else "_%d" % form), "ult_land")
    @lasts(1.76)
    def peak_drop_land(r):
        # Starts 0.75 s early: the wind comes down with them, and at 0.75 s the mountain is there.
        d = 0.76
        coming = sweep_filter(pink(r, d), glide(d, 300, 1500), 1.2) * line(d, (0, 0.08), (0.7, 1.1), (d, 0.2)) * 1.4
        hit = mix(burst(r, 1.3, 108, 28, 0.34) * 1.3, stone(r, 130, 1.2), pick(r, 1100, 0.5) * 0.7, tumble(r, 0.5, 9, 230, 0.8, 0.2))
        return room(r, mix(coming, rope(r, d, False) * 0.4, at(hit, 0.75), at(snow_fall(r, 1.2, 1.4), 0.78) * 1.1, life(r, form, 1.35, 0.8, 1.2)), "hangar", 0.18)


for form in (1, 2, 3):
    swings(form)
    drops(form)
rocks(1)
rocks(3)


@sound(ID + "_q")
@lasts(0.72)
def rockfall_throw(r):
    # A snowball goes up at 0.1 s; the ledge creaks and lets go at 0.5 s.
    ledge = scatter(r, 0.5, [(0, 8), (0.5, 110)], lambda q: bp(white(q, 0.014), 900, 4200) * decay(0.014, 0.004, 0.0006) * 2.0, [(0, 0.2), (0.5, 1)], 0.5)
    return room(r, mix(snow_step(r), at(whoosh(r, 0.25, 260, 1200, 0.4), 0.08) * 0.9, at(creak(r, 0.42, 62, 140), 0.1) * 0.7, ledge * 0.7), "deck", 0.18)


@sound(ID + "_w")
@lasts(0.76)
def axe_drop(r):
    # Both hands lift the pick; it bites at 0.25 s and a crack runs out ahead of it.
    run = mix(*[at(ice_crack(r, 0.05, 1500 * 0.9 ** i, 1.0, 4), 0.05 * i) * (0.8 - 0.09 * i) for i in range(6)])
    return room(r, mix(cloth(r, 0.2, 0.7) * 0.5, at(whoosh(r, 0.16, 320, 1700, 0.85), 0.11) * 0.8, at(mix(pick(r, 1180, 0.5) * 1.2, thud(0.4, 135, 44, 0.11), stone(r, 200, 0.8)), 0.25), at(run, 0.28)), "deck", 0.2)


@sound(ID + "_e")
@lasts(0.72)
def bound(r):
    # Off the snow, the rope runs, and crampons land at 0.48 s.
    crampons = mix(*[strike(r, "steel", 1900 * f, 0.12, 1.0, 0.07) * 0.35 for f in (1, 1.21)], snow_step(r, 1.5), thud(0.3, 135, 52, 0.09) * 1.1)
    return room(r, mix(snow_step(r, 1.3), at(rope(r, 0.38), 0.08) * 1.1, at(whoosh(r, 0.4, 240, 1000, 0.7), 0.08) * 0.8, at(crampons, 0.48)), "deck")


@sound(ID + "_e_stun", "hit")
@lasts(0.42)
def bound_hit(r):
    return room(r, mix(thud(0.3, 155, 52, 0.09) * 1.2, snow_step(r, 1.4), stone(r, 260 * r.uniform(0.9, 1.1), 0.7)), "deck")


@sound(ID + "_r", "ult")
@lasts(1.12)
def peak_drop(r):
    # The rope snaps taut at 0.1 s and they are gone by 0.3 s. Thin wind is left.
    taut = mix(strike(r, "steel", 660, 0.4, 0.9, 0.3) * 0.5, tone(glide(0.4, 150, 235)) * decay(0.4, 0.11, 0.002) * 0.6, smack(r, 0.05, 600, 5000, 0.01))
    return room(r, mix(rope(r, 0.12), at(taut, 0.1), at(whoosh(r, 0.6, 260, 2000, 0.3), 0.1) * 1.1, at(rope(r, 0.5), 0.12) * 0.7, snow_fall(r, 0.5, 0.8) * 0.7, at(north_wind(r, 1.1, 500, 1300, 6.0), 0.3) * 1.1), "hangar", 0.18)


@sound(ID + "_passive", "soft")
@lasts(0.8)
def second_wind(r):
    # The pack drops, the flag goes in, and it flaps.
    flap = bp(pink(r, 0.6), 300, 2600) * np.maximum(0, tone(glide(0.6, 13, 9))) ** 1.4 * line(0.6, (0, 0.8), (0.6, 0)) * 1.8
    return room(r, mix(snow_step(r, 1.3), at(pick(r, 1700, 0.25), 0.2) * 0.8, at(flap, 0.26), north_wind(r, 0.95, 560, 1200) * 0.6), "deck")


@sound(ID + "_fall", "land")
@lasts(1.72)
def fall(r):
    # One knee at 0.72 s, face down in the snow at 1.25 s, and the small flag waves once by 1.58 s.
    flap = bp(pink(r, 0.5), 300, 2600) * np.maximum(0, tone(glide(0.5, 11, 8))) ** 1.4 * line(0.5, (0, 0), (0.1, 0.8), (0.5, 0)) * 1.3
    return room(r, mix(rope(r, 0.4, False) * 0.3, at(mix(snow_step(r, 1.5), thud(0.25, 130, 56, 0.07) * 0.9, strike(r, "steel", 1250, 0.25, 0.9, 0.15) * 0.25), 0.72), at(mix(thud(0.4, 108, 42, 0.12) * 1.2, snow_fall(r, 0.42, 1.2)), 1.25), at(flap, 1.2) * 0.8), "deck", 0.14)


@sound(ID + "_death", "hit")  # under the fall, which plays with it
@lasts(1)
def death(r):
    # The snow lets go of them, slab after slab, and has slid off by 0.77 s.
    slabs = mix(*[at(mix(snow_step(r, 1.4), stone(r, 330, 0.4)), t) for t in (0.45, 0.58, 0.7)])
    return room(r, mix(snow_fall(r, 0.95, 1.1, [(0, 0.1), (0.4, 1), (0.77, 0.7), (0.95, 0)]) * 1.2, slabs * 0.8, planet(r, 0.9, 52, [(0, 0.6), (0.9, 0)]) * 0.6), "hangar", 0.14)


@sound("skin_cues/summit_top_of_the_world_kill", "soft")
@lasts(1.04)
def kill(r):
    # The view from the top: wind, and a chord as wide as it.
    return room(r, mix(swell(r, 1.3, [220.0, 329.6, 440.0], [(0, 0), (0.45, 1), (1.3, 0)]) * 0.8, north_wind(r, 1.25, 620, 1400, 7.0) * 0.8, pick(r, 1480, 0.3) * 0.4), "hangar", 0.18)
