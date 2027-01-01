"""Eye Of The Storm (Gyre): a shepherd's flute, rising wind and a sudden calm.
The flute calls the flock in every ability. Form 2 has weather in it, and form 3
is a real storm that stops dead for one clear note."""
from build import sound
from kits.skins._weather import *

ID = "skins/gyre_eye_of_the_storm_"
## The shepherd's tune: D, F, G, A, C and home.
D, F, G, A, C, HI = 587.3, 698.5, 784.0, 880.0, 1046.5, 1174.7


def calm(r, d=0.6, f=HI):
    """The eye: no wind at all, one clear note and its fifth."""
    return mix(flute(r, d, f, None, 0.15) * 0.7, strike(r, "glass", f, d, 0.3, 0.4, 0.004) * 0.35, tone(np.full(n_of(d), f / 2)) * bell(d, 0.2, 1.0) * 0.25)


@sound(ID + "attack", "attack", 2)
def attack(r):
    # One small cloud sent off with a chirp of the flute.
    f = float(r.choice([D, G, A]))
    return done(r, mix(gale(r, 0.24, 600, 1800, [(0, 0.4), (0.04, 1), (0.24, 0)]) * 0.9, cloud(r, 0.16, 700) * 0.8, flute(r, 0.16, f, None, 0.4, 3.0) * 0.7, thud(0.13, 175, 84, 0.04) * 0.6), 0.36, "tight")


@sound(ID + "attack_3", "attack", 2)
def attack_storm(r):
    f = float(r.choice([D, G, A]))
    return done(r, mix(gale(r, 0.28, 420, 1900, [(0, 0.6), (0.03, 1), (0.28, 0)], glide(0.28, 24, 10)) * 1.2, cloud(r, 0.18, 520), roll(r, 0.32, 0.7) * 0.8, flute(r, 0.2, f, None, 0.4, 4.0) * 0.6), 0.42, "tight")


def _squall(r, fronts, storm):
    d = 0.95
    flock = mix(*[at(cloud(r, 0.35, 420 + 140 * i), 0.015 + 0.05 * i) * (0.75 + 0.12 * i) for i in range(fronts)])
    return mix(gale(r, d, 420, 2000, [(0, 0.3), (0.07, 1), (0.4, 0.6), (d, 0)]) * 1.2, flock, tune(r, [D, A], 0.09, 0.14, 0.4, bend=1.0) * 0.6, *([at(near(r, 0.7), 0.05) * 0.7] if storm else []))


@sound(ID + "q")
def squall(r):
    # Two notes, and the flock runs out in rows.
    return done(r, _squall(r, 3, False), 1.0)


@sound(ID + "q_3")
def squall_storm(r):
    return done(r, _squall(r, 5, True), 1.1)


def _wall(r, storm):
    d = 1.15
    spin = gale(r, d, 300, 1150, [(0, 0), (0.16, 1), (0.6, 0.7), (d, 0)], glide(d, 3.0, 7.0)) * (1.0 + 0.3 * storm)
    drops = rain(r, 0.9, [(0, 0), (0.2, 1), (0.9, 0)], 60 + 50 * storm) * (0.5 + 0.4 * storm)
    return mix(whoosh(r, 0.2, 200, 1000, 0.6, 1.0, 0.8) * 0.7, spin, at(cloud(r, 0.35, 400), 0.07) * 0.9, at(tune(r, [G, A, D], 0.1, 0.16, 0.45), 0.08) * 0.65, at(drops, 0.15))


@sound(ID + "w")
def storm_wall(r):
    # The clouds fold round an ally like sheep round a gate.
    return done(r, _wall(r, 0), 1.2)


@sound(ID + "w_2")
def storm_wall_rain(r):
    return done(r, mix(_wall(r, 1), at(far(r, 0.8), 0.2) * 0.7), 1.25)


@sound(ID + "e")
def eye(r):
    # Wind rising all the way across, cut off at 0.3 s: inside the eye there is only the flute.
    ride = gale(r, 0.31, 500, 2600, [(0, 0.25), (0.28, 1), (0.31, 0)], q=5.0) * 1.8
    return done(r, mix(ride, flute(r, 0.28, D, [(0, 0), (0.05, 0.6), (0.28, 0.9)], 0.5, 5.0) * 0.4, at(mix(cloud(r, 0.14, 380) * 0.8, thud(0.2, 140, 62, 0.06) * 0.7), 0.29), at(calm(r, 0.7), 0.33) * 0.95), 1.1, "cave", 0.16)


def _spot(r, form):
    # The staff goes down at 0.1 s; the wind climbs, and at 1.3 s it stops, and the eye looks round.
    d = 1.35
    rise = gale(r, d, 260, 1500, [(0, 0), (0.2, 0.8), (d - 0.05, 1), (d, 0)], glide(d, 3.0, 8.0), 4.5) * (1.7 + 0.35 * form)
    hit = mix(thud(0.4, 130, 44, 0.12), strike(r, "wood", 260, 0.2, 0.9, 1.2) * 0.7, cloud(r, 0.45, 320))
    storm = [at(far(r, 1.0), 0.15) * 0.8] if form == 1 else [at(near(r, 1.0), 0.1) * (0.6 + 0.2 * form), at(roll(r, 0.8, 0.6), 0.7) * 0.7]
    drops = [at(rain(r, 1.0, [(0, 0), (0.3, 1), (1.0, 0.6)], 110), 0.3) * 0.7] if form > 1 else []
    return mix(whoosh(r, 0.11, 160, 800, 0.8) * 0.7, at(hit, 0.09), at(rise, 0.05), at(tune(r, [D, F, A, C], 0.13, 0.2, 0.4), 0.2) * 0.45, at(calm(r, 0.95, HI), 1.38) * (0.9 + 0.1 * form), *storm, *drops)


@sound(ID + "r", "ult")
def great_red_spot(r):
    return done(r, _spot(r, 1), 2.2, "hangar", 0.14, 0.4)


@sound(ID + "r_3", "ult")
def great_red_spot_eye(r):
    # The pale eye opens: two flutes, a fifth apart, in the hush.
    return done(r, mix(_spot(r, 3), at(flute(r, 0.9, A, [(0, 0), (0.1, 0.8), (0.9, 0)], 0.15), 1.42) * 0.45), 2.35, "hangar", 0.18, 0.45)


@sound(ID + "r_impact", "hit")
def spot_hit(r):
    return done(r, mix(gale(r, 0.35, 450, 1600, [(0, 0.5), (0.05, 1), (0.35, 0)], 14.0), roll(r, 0.4, 0.6) * 0.8, cloud(r, 0.22, 600) * 0.7), 0.5)


@sound(ID + "passive_slow_target", "soft")
def pressure_front(r):
    # A flat, falling note: come back here.
    return done(r, mix(gale(r, 0.45, 340, 950, [(0, 0.3), (0.08, 1), (0.45, 0)], glide(0.45, 18, 6)), cloud(r, 0.25, 380) * 0.7, flute(r, 0.35, F, None, 0.4, -4.0) * 0.6), 0.55)


@sound(ID + "fall", "land")
def fall(r):
    # The wind drops by 0.46 s, she sits at 0.83, the crook goes down at 1.15,
    # and at 1.39 one small cloud settles over her with its bell and rains.
    drop = gale(r, 0.6, 300, 1300, [(0, 1), (0.25, 0.7), (0.6, 0)], glide(0.6, 9, 1.5))
    sigh = mix(flute(r, 0.4, A, None, 0.5, 1.0), at(flute(r, 0.5, D, None, 0.6, -2.0), 0.36))
    sit = mix(thud(0.35, 135, 52, 0.1), cloth(r, 0.35, 0.9) * 0.8)
    crook = mix(strike(r, "wood", 290, 0.25, 0.9, 1.4), thud(0.15, 180, 80, 0.04) * 0.6, at(strike(r, "wood", 340, 0.15, 0.7, 1.0), 0.09) * 0.4)
    bell_ = mix(strike(r, "bell", HI * 2, 0.45, 0.5, 0.14, 0.003), at(strike(r, "bell", HI * 2, 0.35, 0.4, 0.12, 0.003), 0.19) * 0.6)
    return done(r, mix(drop * 0.6, sigh * 0.35, at(sit, 0.83) * 1.5, at(crook, 1.15) * 0.8, at(cloud(r, 0.3, 500), 1.32) * 0.35, at(bell_, 1.39) * 0.45, at(rain(r, 0.75, [(0, 0), (0.1, 1), (0.75, 0)], 70), 1.36) * 0.75), 2.1)
