"""Snow Leopard: soft paws, a rope and a low rasp."""
from build import sound
from kits._creatures import throat
from kits.skins._ice import *
from studio import *


def rasp(r, d=0.6, f=64, amp=None):
    """A big cat clearing its throat: more breath than note, in short beats."""
    x = throat(r, d, glide(d, f * 1.1, f * 0.85), [(420, 340, 1.0), (980, 760, 0.6), (2300, 1900, 0.3)], 0.95, 0.8, amp or [(0, 0), (d * 0.2, 1), (d, 0)])
    beats = 0.35 + 0.65 * np.maximum(0, tone(glide(d, 27, 19))) ** 0.6
    return x * beats


def chuff(r):
    """The friendly one: two short puffs through the nose."""
    return mix(*[at(rasp(r, 0.16, 90, [(0, 0), (0.03, 1), (0.16, 0)]), 0.13 * i) * (1 - 0.2 * i) for i in range(2)])


def claw(r, d=0.16, n=4):
    """Claws of ice down a rock face: a few close scratches, not one sweep."""
    return mix(*[at(sweep_filter(white(r, d), glide(d, r.uniform(4200, 5600), r.uniform(1700, 2300)), 6.0) * line(d, (0, 0), (0.02, 1), (d, 0)), 0.013 * i) for i in range(n)]) * 1.5


def rope_run(r, d):
    """Rope running through a glove, fiber by fiber."""
    return mix(scatter(r, d, [(0, 60), (d, 130)], lambda q: strike(q, "wood", q.uniform(520, 900), 0.03, 0.5, 0.4), [(0, 0.5), (d, 1)], 0.25) * 0.35, sweep_filter(pink(r, d), glide(d, 900, 1700), 1.8) * bell(d, 0.6, 1.0) * 0.7)


@sound("skins/summit_snow_leopard_attack", "attack", 3)
@lasts(0.30)
def attack(r):
    # A swipe: soft air, four claws, and the paw behind them.
    return room(r, mix(whoosh(r, 0.13, 260, 1100, 0.8) * 0.6, at(mix(claw(r), thump(0.2, 150, 58, 0.06) * 1.1, ice_crack(r, 0.04, 1800, 0.8, 3) * 0.5), 0.035)), "tight", 0.16)


@sound("skins/summit_snow_leopard_q")
@lasts(0.75)
def drift_throw(r):
    # A growl under a loaded snow ledge until it lets go at 0.5 s.
    d = 0.52
    ledge = mix(creak(r, d, 60, 150) * 0.7, scatter(r, d, [(0, 10), (d, 120)], lambda q: bp(white(q, 0.014), 900, 4200) * decay(0.014, 0.004, 0.0006) * 2.0, [(0, 0.3), (d, 1)], 0.5) * 0.7)
    return room(r, mix(snow_step(r) * 0.8, whoosh(r, 0.24, 240, 900, 0.4) * 0.6, at(rasp(r, 0.45, 70, [(0, 0), (0.35, 1), (0.45, 0)]), 0.05), ledge), "deck", 0.18)


@sound("skins/summit_snow_leopard_q_land", "land")
@lasts(1.25)
def drift_land(r):
    # The ledge comes down: blocks inside a lot of soft snow.
    blocks = scatter(r, 0.6, [(0, 26), (0.6, 5)], lambda q: slab(q, q.uniform(240, 460), 0.6), [(0, 1), (0.6, 0.2)], 0.4) * 0.55
    return room(r, mix(burst(r, 0.8, 112, 38, 0.18), snow_fall(r, 1.1, 1.2) * 1.3, blocks), "cave", 0.22)


@sound("skins/summit_snow_leopard_w")
def pounce_claw(r):
    # Both paws lift, the breath catches, and the claws come down at 0.25 s and open the ice.
    rip = mix(claw(r, 0.3, 6) * 1.2, ice_crack(r, 0.14, 900, 1.4, 9), thump(0.4, 140, 46, 0.11) * 1.2)
    split = mix(*[at(ice_crack(r, 0.04, 1500 * 0.9 ** i, 1.0, 4), 0.05 * i) * (0.7 - 0.08 * i) for i in range(6)])
    return room(r, mix(rasp(r, 0.28, 82, [(0, 0), (0.22, 1), (0.28, 0)]) * 0.9, at(whoosh(r, 0.12, 400, 1900, 0.85) * 0.8, 0.15), at(rip, 0.25), at(split, 0.28)), "deck", 0.2)


@sound("skins/summit_snow_leopard_e")
@lasts(0.95)
def bound(r):
    # Paws leave the snow, rope runs out behind, four soft feet land at 0.48 s.
    paws = mix(*[at(snow_step(r, 1.3), 0.028 * i) * (1 - 0.12 * i) for i in range(4)])
    land = mix(paws, thump(0.35, 125, 48, 0.1) * 1.2, claw(r, 0.22, 3) * 0.5)
    return room(r, mix(snow_step(r, 1.2), at(whoosh(r, 0.42, 220, 900, 0.7, 1.0, 0.7) * 0.8, 0.07), at(rope_run(r, 0.36), 0.1), at(land, 0.48), at(rasp(r, 0.3, 66), 0.5) * 0.35), "deck")


@sound("skins/summit_snow_leopard_e_stun", "hit", 2)
@lasts(0.45)
def bound_hit(r):
    return room(r, mix(thump(0.3, 160, 52, 0.09) * 1.2, claw(r, 0.14, 4) * 0.8, rasp(r, 0.22, 95, [(0, 1), (0.22, 0)]) * 0.7, smack(r, 0.05, 400, 4200, 0.012) * 0.7), "deck")


@sound("skins/summit_snow_leopard_r", "ult")
@lasts(1.45)
def peak_drop(r):
    # The roar at the bottom of the leap; gone by 0.3 s, with only wind left.
    roar = throat(r, 0.85, line(0.85, (0, 90), (0.18, 150), (0.85, 62)), [(380, 620, 1.0), (900, 1300, 0.8), (2600, 2100, 0.4)], 0.9, 0.7, [(0, 0), (0.08, 1), (0.4, 0.7), (0.85, 0)])
    leap = mix(thump(0.4, 135, 45, 0.12) * 1.2, snow_fall(r, 0.5, 0.8) * 0.8, claw(r, 0.18, 4) * 0.4)
    return room(r, mix(leap, roar * 1.1, at(rope_run(r, 0.5), 0.08) * 0.8, at(whoosh(r, 0.7, 260, 1700, 0.35) * 0.9, 0.08), at(north_wind(r, 1.2, 380, 900), 0.35) * 0.9), "hangar", 0.2)


@sound("skins/summit_snow_leopard_r_land", "ult_land")
@lasts(2.00)
def peak_drop_land(r):
    # Starts 0.75 s early: wind and a growl coming down, then a whole snowfield lets go at 0.75 s.
    d = 0.76
    coming = mix(sweep_filter(pink(r, d), glide(d, 280, 1200), 1.0) * line(d, (0, 0.08), (0.7, 1.1), (d, 0.3)) * 1.4, rasp(r, d, 58, [(0, 0), (0.68, 1), (d, 0.3)]) * 0.8)
    hit = mix(burst(r, 1.4, 118, 30, 0.34) * 1.3, slab(r, 190, 1.6), claw(r, 0.3, 6) * 0.7, ice_crack(r, 0.2, 700, 1.5, 14) * 0.8)
    slide = snow_fall(r, 1.4, 1.5, [(0, 0.4), (0.12, 1), (0.6, 0.6), (1.4, 0)]) * 1.4
    return room(r, mix(coming, at(hit, 0.75), at(slide, 0.78)), "hangar", 0.2)


@sound("skins/summit_snow_leopard_passive", "soft")
@lasts(0.95)
def second_wind(r):
    # Shakes off the loose snow at 0.3 s and answers with a chuff.
    shake = scatter(r, 0.35, [(0, 90), (0.35, 20)], lambda q: bp(white(q, 0.02), 700, 3200) * decay(0.02, 0.006, 0.001) * 1.6, [(0, 1), (0.35, 0)], 0.4) * 0.8
    return room(r, mix(cloth(r, 0.25, 0.9) * 0.6, at(shake, 0.18), at(snow_step(r, 1.0), 0.3), at(chuff(r), 0.46) * 1.1), "deck")


@sound("skins/summit_snow_leopard_fall", "land")
@lasts(2.00)
def fall(r):
    # Round once on the spot, paws treading the snow, down in a curl at 0.95 s, and the snow settles over from 1.1 s.
    tread = mix(*[at(snow_step(r, 0.8), 0.1 + 0.13 * i) * (0.4 + 0.05 * i) for i in range(5)])
    down = mix(thump(0.4, 105, 42, 0.12) * 1.1, snow_step(r, 1.5), cloth(r, 0.25, 0.8) * 0.5)
    cover = snow_fall(r, 0.75, 1.2, [(0, 0), (0.22, 1), (0.75, 0)])
    return room(r, mix(tread, at(down, 0.95), at(cover, 1.08) * 0.8, at(rasp(r, 0.7, 52, [(0, 0), (0.25, 0.8), (0.7, 0)]), 1.1) * 0.45), "deck", 0.16)


@sound("skins/summit_snow_leopard_death", "land")
@lasts(1.20)
def death(r):
    # A growl that runs out of breath.
    d = 1.3
    return room(r, mix(rasp(r, d, 74, [(0, 0), (0.12, 1), (0.6, 0.6), (d, 0)]) * 1.2, at(air_out(r, 0.8, 1000), 0.5) * 0.5), "deck", 0.2)
