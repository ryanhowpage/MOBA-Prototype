"""Mimic (Compactor): a treasure chest that eats people. Old wood and hinges,
coins, a hungry growl and one very heavy lid."""
from build import sound
from studio import *
from kits.skins._deep_water import big_jaw, coins
from kits.skins._dig import creak
from kits.skins._engines import tail_off
from kits.skins._myths import growl, hinge, wood


def one(slot, kind="cast", takes=1):
    """A sound of this skin, its tail cut where only the room is left."""
    def add(fn):
        cut_ = lambda r: tail_off(fn(r), 0.05)
        cut_.__module__ = fn.__module__
        sound("skins/compactor_mimic_" + slot, kind, takes)(cut_)
        return fn
    return add


def lid(r, size=1.0):
    """The lid comes down: teeth, oak, and the iron bands ringing after it."""
    return mix(wood(r, size), big_jaw(r, size, 0.4) * 0.7, strike(r, "iron", 190 / size, 0.45, 0.8, 0.35) * 0.5, at(coins(r, 0.3, 26, [(0, 1), (0.3, 0)]), 0.03) * 0.35)


def shower(r, d, rate=60):
    """Gold thrown up and coming back down."""
    return coins(r, d, rate, [(0, 1), (d * 0.45, 0.7), (d, 0)])


@one("attack", "attack", 3)
def attack(r):
    # A clawed hand of planks, knuckles first.
    return room(r, mix(creak(r, 0.12, 80, 130) * 0.4, at(mix(strike(r, "wood", r.uniform(180, 215), 0.25, 0.85, 1.6), strike(r, "iron", 320, 0.16, 0.8, 0.15) * 0.4, thud(0.25, 150, 50, 0.07) * 1.1, smack(r, 0.05, 420, 4800, 0.01) * 0.8), 0.035), at(coins(r, 0.14, 22), 0.06) * 0.25), "tight")


@one("passive", "soft")
def chew(r):
    # Two bites and a satisfied rumble.
    return room(r, mix(big_jaw(r, 0.8, 0.25) * 0.8, at(big_jaw(r, 0.72, 0.22), 0.18) * 0.6, at(growl(r, 0.4, 66, 0.6), 0.16) * 0.6, at(coins(r, 0.25, 24), 0.1) * 0.4), "deck")


@one("q")
def spit(r):
    # The lid pops, and it coughs up a chest full of gold.
    cough = mix(growl(r, 0.28, 92, 1.0, [(0, 0.4), (0.05, 1), (0.28, 0)]), thud(0.35, 165, 46, 0.1) * 1.1)
    return room(r, mix(hinge(r, 0.1, 110, 190) * 0.6, at(cough, 0.045), at(strike(r, "wood", 150, 0.3, 0.85, 1.8), 0.045) * 0.8, at(whoosh(r, 0.42, 240, 900, 0.25, 1.0, 0.7), 0.06) * 0.6, at(shower(r, 0.45), 0.07) * 0.6), "deck")


@one("q_impact", "hit", 2)
def burst_open(r):
    # The little chest breaks on somebody and the gold goes everywhere.
    return room(r, mix(wood(r, 0.8, 0.35), strike(r, "iron", r.uniform(230, 270), 0.25, 0.85, 0.3) * 0.5, at(shower(r, 0.5, 80), 0.02) * 0.9), "deck")


@one("q_eat")
def gulp(r):
    return room(r, mix(suck(r, 0.15, 180, 1000, 2.0) * 0.5, at(lid(r, 0.9), 0.13), at(growl(r, 0.45, 60, 0.8), 0.24) * 0.7), "deck")


@one("w")
def climb_in(r):
    # The hinges sing, somebody is tucked into the velvet, and the lid is let down with care.
    shut = mix(strike(r, "wood", 118, 0.35, 0.45, 1.8), thud(0.25, 110, 48, 0.07) * 0.9)
    return room(r, mix(hinge(r, 0.32, 75, 150), at(cloth(r, 0.2, 0.8), 0.16) * 0.6, at(shut, 0.33) * 1.1, at(strike(r, "steel", 620, 0.12, 0.8, 0.12), 0.42) * 0.4, at(coins(r, 0.3, 18), 0.3) * 0.35), "deck")


@one("w_out")
def climb_out(r):
    return room(r, mix(hinge(r, 0.14, 110, 210), wood(r, 0.9, 0.35) * 0.8, at(whoosh(r, 0.32, 260, 1200, 0.35), 0.04) * 0.6, at(shower(r, 0.4), 0.04) * 0.6), "deck")


@one("e")
def bite(r):
    # It gapes with a snarl, and the lid slams at 0.13 s.
    return room(r, mix(hinge(r, 0.13, 90, 230) * 0.8, growl(r, 0.16, 96, 0.9, [(0, 0.3), (0.12, 1), (0.16, 0)]) * 0.7, at(lid(r, 1.05), 0.125) * 1.3, at(shower(r, 0.3, 36), 0.2) * 0.4), "deck")


@one("e_impact", "hit", 2)
def bitten(r):
    return room(r, mix(big_jaw(r, 0.85 * r.uniform(0.94, 1.06), 0.22), at(coins(r, 0.15, 24), 0.02) * 0.4), "deck")


@one("r", "ult")
def swallow(r):
    # Three knocks from inside the wood while the lid lifts, then the whole chest comes down over them.
    knocks = mix(*[at(strike(r, "wood", 250 + 40 * i, 0.12, 0.9, 1.3), 0.13 * i) * (0.6 + 0.15 * i) for i in range(3)])
    roar = growl(r, 0.55, 62, 1.0, [(0, 0.2), (0.4, 1), (0.55, 0)])
    down = mix(suck(r, 0.2, 90, 900, 2.0) * 0.7, at(lid(r, 1.35), 0.2) * 1.3, at(burst(r, 0.8, 95, 33, 0.2), 0.21) * 0.6)
    return room(r, mix(knocks, hinge(r, 0.45, 55, 130), roar * 0.8, at(down, 0.3), at(shower(r, 0.6), 0.56) * 0.5), "hangar", 0.12)


@one("r_press", "ult_land", 2)
def grind(r):
    # Teeth, and coins squeezed together.
    return room(r, mix(creak(r, 0.34, 55, 85) * 0.7, at(big_jaw(r, 1.25, 0.4), 0.08) * 1.2, at(growl(r, 0.35, 52, 0.8), 0.06) * 0.7, at(coins(r, 0.3, 50, [(0, 1), (0.3, 0)]), 0.09) * 0.6), "deck")


@one("r_out", "ult")
def cough_up(r):
    return room(r, mix(growl(r, 0.4, 84, 1.0, [(0, 0.5), (0.05, 1), (0.4, 0)]), wood(r, 1.15), at(whoosh(r, 0.4, 180, 900, 0.3), 0.04) * 0.7, at(shower(r, 0.7, 90), 0.05) * 0.9, at(wood(r, 1.1, 0.35), 0.42) * 0.5), "deck")


@one("r_rescue", "ult_land")
def pried_open(r):
    # Forced: hinges scream, planks crack, and it yelps.
    crack = mix(*[at(strike(r, "wood", r.uniform(260, 520), 0.12, 0.95, 1.0), float(t)) * 0.7 for t in (0.0, 0.03, 0.05, 0.09)])
    return room(r, mix(hinge(r, 0.24, 80, 260), at(mix(wood(r, 1.0), crack), 0.12), at(growl(r, 0.35, line(0.35, (0, 150), (0.35, 70)), 0.9), 0.14) * 0.7, at(shower(r, 0.5), 0.16) * 0.6), "deck")


@one("fall", "land")
def fall(r):
    # A last tired growl while the tongue rolls out. The lid falls open by 0.7 s and bounces to 1.0,
    # the coins run out from 0.42, and one late coin lands at 1.42 and tips flat at 1.58.
    late = mix(*[at(coins(r, 0.06, 1), t) * g for t, g in ((0.0, 1.0), (0.07, 0.6), (0.12, 0.5), (0.16, 0.7))])
    return room(r, mix(growl(r, 0.6, line(0.6, (0, 78), (0.6, 40)), 0.8, [(0, 1), (0.6, 0)]) * 0.7, hinge(r, 0.55, 130, 65) * 0.45,
                       at(mix(wood(r, 1.3), burst(r, 0.6, 95, 34, 0.15) * 0.5), 0.62) * 1.1, at(wood(r, 0.8, 0.3), 0.98) * 0.5,
                       at(shower(r, 0.75, 60), 0.42) * 0.55, at(late, 1.42) * 0.8), "deck")
