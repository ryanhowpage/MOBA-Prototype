"""Elephant Caravan, Ballast's Deep Space skin: heavy steps, brass bells on the
howdah, and a trumpet that is never far away."""
from build import sound
from kits.skins._desert import *
from studio import *

NAME = "skins/ballast_elephant_caravan_"


def howdah(r, d=0.5, amp=None):
    """The canopy swaying: bells, straps and a wooden frame."""
    return mix(jingle(r, d, 18, 1500, amp, 0.12) * 0.9, scatter(r, d, 14, lambda q: strike(q, "wood", q.uniform(210, 420), 0.1, 0.5, 1.2), amp, 0.5) * 0.4)


@sound(NAME + "attack", "attack", 3)
def attack(r):
    # The trunk swings and lands.
    return room(r, mix(whoosh(r, 0.18, 120, 620, 0.75, 0.9, 0.8) * 0.8, at(mix(thud(0.3, 140, 48, 0.09) * 1.2, bp(pink(r, 0.12), 250, 2600) * decay(0.12, 0.022, 0.001) * 2.0), 0.035), at(howdah(r, 0.22, [(0, 1), (0.22, 0)]), 0.06) * 0.6), "deck")


@sound(NAME + "q")
def q(r):
    # Three running steps, bells flying.
    run = mix(*[at(step(r, 0.9), t) * a for t, a in ((0.05, 0.8), (0.2, 0.9), (0.33, 1.0))])
    cry = trumpet(r, 0.3, [(0, 420), (0.1, 560), (0.3, 500)], 0.5)
    return short(room(r, mix(run, howdah(r, 0.55, [(0, 0.4), (0.3, 1), (0.55, 0.2)]) * 0.9, at(cry, 0.04) * 0.45, whoosh(r, 0.46, 110, 560, 0.75, 0.8, 0.8) * 0.8), "deck"), 0.8)


@sound(NAME + "q_land", "land")
def q_land(r):
    return short(room(r, mix(burst(r, 0.8, 112, 34, 0.2) * 1.1, at(step(r, 1.4), 0.03), at(rubble(r, 0.5, 380), 0.04) * 0.5, gong(r, 196, 0.9, 0.3) * 0.4, at(howdah(r, 0.6, [(0, 1), (0.6, 0.1)]), 0.05) * 0.8), "deck", 0.2), 0.95)


@sound(NAME + "w")
def w(r):
    # The cloths come down round him and the lanterns are lit.
    lit = swell(r, 1.0, [116.5, 174.6, 233.1, 293.7], [(0, 0), (0.12, 1), (1.0, 0)], 900) * 0.7
    bells = mix(*[at(strike(r, "bell", f, 0.7, 0.6, 0.25, 0.006), 0.1 + 0.08 * i) * 0.5 for i, f in enumerate((466, 587, 698, 932))])
    return short(room(r, mix(cloth(r, 0.35, 1.0) * 1.5, step(r, 1.2), at(lit, 0.08), bells, at(howdah(r, 0.5, [(0, 1), (0.5, 0)]), 0.05) * 0.5), "deck"), 1.0)


@sound(NAME + "e")
def e(r):
    # He stamps; six bells come down on the rim from 0.1 s; the light presses.
    drop = mix(*[at(mix(gong(r, f, 0.9, 0.28), step(r, 0.6) * 0.5), 0.10 + 0.025 * i) * 0.5 for i, f in enumerate((147, 165, 196, 220, 247, 262))])
    press = mix(*[at(mix(tone(glide(0.4, 140, 60)), 0.4 * tone(glide(0.4, 282, 122))) * bell(0.4, 0.3, 1.2), 0.35 + 0.42 * i) * (0.55 - 0.12 * i) for i in range(4)])
    return short(room(r, mix(step(r, 1.6) * 1.1, drop, press, howdah(r, 0.4) * 0.4), "deck"), 1.75)


@sound(NAME + "r", "ult")
def ultimate(r):
    # The long trumpet: he goes, and the whole load goes with him.
    cry = trumpet(r, 1.25, [(0, 330), (0.12, 520), (0.5, 640), (0.85, 610), (1.25, 420)], 0.7, [(0, 0), (0.05, 1), (0.8, 0.9), (1.25, 0)])
    run = mix(*[at(step(r, 1.1), t) for t in (0.08, 0.25, 0.4, 0.53)])
    return short(room(r, mix(cry * 1.0, run * 0.9, howdah(r, 0.9, [(0, 0.5), (0.4, 1), (0.9, 0.2)]) * 0.8, at(whoosh(r, 0.6, 130, 900, 0.6, 0.9, 0.7), 0.1)), "hangar", 0.2), 1.7)


@sound(NAME + "r_land", "ult_land")
def ultimate_land(r):
    # The load bursts: jars, brass, coins, and a rolled carpet thumping last.
    jar = lambda: mix(strike(r, "stone", r.uniform(330, 520), 0.16, 0.9, 3.0), shards(r, 0.25, 40, 1300, [(0, 1), (0.25, 0.1)], 0.15, "glass") * 0.5)
    goods = mix(*[at(jar(), 0.12 + 0.11 * i) * (0.9 - 0.1 * i) for i in range(5)], *[at(gong(r, f, 0.7, 0.2), 0.2 + 0.17 * i) * 0.5 for i, f in enumerate((330, 262, 392, 294))])
    return short(room(r, mix(burst(r, 1.4, 112, 27, 0.36) * 1.3, smack(r, 0.1, 250, 4500, 0.022), gong(r, 73.4, 1.8, 0.6) * 0.6, goods, at(coins(r, 1.3, [(0, 42), (1.3, 6)], [(0, 1), (1.3, 0.2)]), 0.12) * 0.9, at(step(r, 1.0), 0.62) * 0.6, at(step(r, 0.8), 0.86) * 0.4), "hangar", 0.22), 2.1)


@sound(NAME + "passive_cleave_heal", "soft")
def second_haul(r):
    warm = swell(r, 0.8, [174.6, 233.1, 293.7], [(0, 0), (0.15, 1), (0.8, 0)], 1100) * 0.5
    return room(r, mix(whoosh(r, 0.34, 130, 820, 0.35, 0.9, 0.9) * 1.1, at(mix(gong(r, 175, 0.7, 0.25) * 0.8, thud(0.3, 135, 48, 0.09)), 0.07), at(trumpet(r, 0.28, [(0, 440), (0.28, 520)], 0.3), 0.1) * 0.25, at(warm, 0.14)), "deck")


@sound(NAME + "fall", "land")
def fall(r):
    # A falling cry, his knees land at 0.5 s, the howdah slides off and crashes at 1.04 s, and the lanterns go out one by one from 0.95 s.
    cry = trumpet(r, 0.9, [(0, 480), (0.25, 430), (0.9, 210)], 0.6, [(0, 0), (0.06, 0.8), (0.5, 0.5), (0.9, 0)])
    slide = groan(r, 0.6, glide(0.6, 60, 100), 0.7, [(0, 0.2), (0.5, 1), (0.6, 0)], (230, 520, 1100)) * 0.6
    puff = lambda f: mix(gas(r, 0.12, 1900, 0.8, [(0, 0.8), (0.12, 0)]) * 0.5, strike(r, "bell", f, 0.4, 0.4, 0.14, 0.006) * 0.5)
    return short(room(r, mix(cry * 0.55, at(slide, 0.35), at(mix(burst(r, 0.8, 110, 34, 0.2), strike(r, "wood", 130, 0.4, 0.8, 2.4), howdah(r, 0.6, [(0, 1), (0.6, 0.1)]) * 0.9, coins(r, 0.6, 24, [(0, 1), (0.6, 0.1)]) * 0.4), 1.04), at(step(r, 1.8), 0.5) * 0.45, at(strike(r, "wood", 150, 0.3, 0.7, 2.4), 1.29) * 0.4,
                       *[at(puff(f), 0.95 + 0.16 * i) * 0.6 for i, f in enumerate((880, 784, 659, 523))]), "deck", 0.2), 2.0)
