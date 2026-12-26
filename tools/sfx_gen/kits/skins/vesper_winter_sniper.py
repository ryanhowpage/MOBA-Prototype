"""Winter Sniper: wind, one breath and one shot."""
from build import sound
from kits.skins._ice import *
from studio import *


def shot(r, big=1.0, f=190):
    """The rifle in cold air: a dry crack, and the hills handing it back."""
    dry = mix(smack(r, 0.04, 1500, 11000, 0.005) * 1.3, smack(r, 0.1 * big, 240, 2800, 0.02 * big), thump(0.32 * big, f / big, 48 / big, 0.075 * big) * 1.1)
    back = mix(*[at(lp(smack(r, 0.14, 220, 1600, 0.035), 1500 / (1 + 0.5 * i)), t) * a for i, (t, a) in enumerate(((0.16, 0.30), (0.31, 0.18), (0.52, 0.10)))])
    return mix(dry, back * big)


def bolt(r, f=880):
    """A wooden rifle's bolt: up, back, home, down."""
    return mix(*[at(mix(strike(r, "steel", f * k, 0.09, 0.85, 0.12), strike(r, "wood", f * 0.45 * k, 0.06, 0.8, 0.5) * 0.7), t) * a for k, t, a in ((1.0, 0, 0.7), (0.86, 0.07, 0.8), (1.12, 0.16, 1.0), (0.95, 0.21, 0.6))])


@sound("skins/vesper_winter_sniper_attack", "attack", 3)
@lasts(0.38)
def attack(r):
    return room(r, mix(at(shot(r, 0.7, 200 * r.uniform(0.94, 1.07)), 0.03), at(north_wind(r, 0.4, 700, 1400, 4.0, [(0, 1), (0.4, 0)]), 0.05) * 0.25), "deck", 0.16)


@sound("skins/vesper_winter_sniper_hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(smack(r, 0.05, 700, 7000, 0.009), strike(r, "ice", 760, 0.2, 0.95, 0.9) * 0.8, thump(0.14, 190, 80, 0.035) * 0.8), "tight")


@sound("skins/vesper_winter_sniper_passive", "soft", 2)
@lasts(0.50)
def steady_aim(r):
    # She holds her breath: a short draw of air, then one tick of ice.
    d = 0.3
    draw = sweep_filter(white(r, d), glide(d, 700, 2300), 1.8) * line(d, (0, 0), (0.24, 1), (d, 0)) * 1.4
    return room(r, mix(draw, at(strike(r, "ice", 1760, 0.4, 0.8, 0.8), 0.27) * 0.7), "tight", 0.2)


@sound("skins/vesper_winter_sniper_q")
@lasts(1.00)
def longshot(r):
    # One round at 0.05 s; it takes the wind with it, and the bolt is worked after.
    d = 0.8
    away = north_wind(r, d, 900, 2600, 3.0, [(0, 1), (d, 0)]) * 0.8
    return room(r, mix(at(shot(r, 1.35, 180), 0.05), at(away, 0.07), at(bolt(r), 0.5) * 0.4), "hangar", 0.22)


@sound("skins/vesper_winter_sniper_q_impact", "hit", 2)
@lasts(0.45)
def longshot_hit(r):
    return room(r, mix(smack(r, 0.07, 700, 9000, 0.01), slab(r, 380, 1.0), thump(0.35, 170, 48, 0.1), at(snow_fall(r, 0.5, 0.8), 0.02) * 0.6), "deck")


@sound("skins/vesper_winter_sniper_w")
@lasts(1.20)
def snare(r):
    # A trap slid over the snow, jaws opened (0.36 s), then the spring winding until it goes (1.1 s).
    d = 0.42
    slide = sweep_filter(white(r, d), glide(d, 2100, 900), 1.6) * line(d, (0, 0), (0.05, 1), (d, 0)) * slow(r, d, 30, 0.4, 1.0) * 1.2
    jaws = mix(strike(r, "iron", 420, 0.3, 0.8, 0.4), at(strike(r, "iron", 520, 0.25, 0.8, 0.3), 0.06), at(strike(r, "ice", 900, 0.2, 0.9, 0.8), 0.07) * 0.6)
    t, clicks, i = 0.55, [], 0
    while t < 1.08:
        clicks.append(at(mix(strike(r, "steel", 1250 * 1.04 ** i, 0.05, 0.9, 0.1), strike(r, "ice", 2300, 0.05, 0.9, 0.3) * 0.5), t))
        t += max(0.035, 0.15 * (1.1 - t) / 0.55)
        i += 1
    return room(r, mix(snow_step(r) * 0.8, at(slide, 0.04), at(jaws, 0.36) * 0.8, mix(*clicks) * 0.75, at(creak(r, 0.55, 70, 170), 0.55) * 0.6), "deck")


@sound("skins/vesper_winter_sniper_w_land", "land")
@lasts(0.90)
def snare_blast(r):
    # The snowdrift goes up and comes back down.
    up = mix(burst(r, 0.8, 130, 40, 0.17) * 1.1, smack(r, 0.08, 300, 5000, 0.015), ice_crack(r, 0.14, 1000, 1.3, 9) * 0.8, strike(r, "iron", 380, 0.4, 0.95, 0.5) * 0.5)
    return room(r, mix(up, at(snow_fall(r, 1.0, 1.0), 0.05) * 1.2), "deck", 0.2)


@sound("skins/vesper_winter_sniper_e")
@lasts(1.00)
def hair_trigger(r):
    # Up out of the snow, five rounds into the rifle as quick as fingers go, and the bolt home.
    rounds = mix(*[at(mix(strike(r, "steel", 1050 * 1.06 ** i, 0.08, 0.85, 0.12), strike(r, "wood", 420, 0.05, 0.7, 0.4) * 0.5), 0.14 + 0.085 * i) * (0.6 + 0.06 * i) for i in range(5)])
    gust = north_wind(r, 0.95, 600, 1700, 4.0, [(0, 0), (0.2, 1), (0.95, 0)])
    return room(r, mix(snow_step(r, 1.1), cloth(r, 0.2, 0.9) * 0.6, rounds, at(bolt(r, 960), 0.58) * 0.9, at(gust, 0.05) * 0.9), "deck")


@sound("skins/vesper_winter_sniper_r", "ult")
@lasts(1.80)
def orbital_lance(r):
    # The wind stops. One shot at 0.1 s. The whole valley answers.
    d = 1.9
    big = mix(shot(r, 1.9, 175) * 1.3, burst(r, 1.2, 120, 32, 0.3) * 1.1, strike(r, "iron", 131, 1.2, 0.9, 0.8) * 0.4)
    valley = mix(*[at(lp(burst(r, 0.7, 100 - 8 * i, 34, 0.16), 900 - 170 * i), 0.38 + 0.34 * i) * (0.42 - 0.1 * i) for i in range(4)])
    storm = north_wind(r, d, 420, 1500, 3.0, [(0, 0.2), (0.15, 1), (d, 0)]) * 1.0
    breath = sweep_filter(white(r, 0.1), glide(0.1, 800, 2000), 1.6) * line(0.1, (0, 0), (0.08, 0.7), (0.1, 0))
    return room(r, mix(breath, at(mix(big, valley, storm), 0.1)), "hangar", 0.26)


@sound("skins/vesper_winter_sniper_r_impact", "hit", 2)
@lasts(0.50)
def orbital_lance_hit(r):
    return room(r, mix(smack(r, 0.1, 450, 9000, 0.016) * 1.1, burst(r, 0.6, 150, 42, 0.14), slab(r, 230, 1.4), at(snow_fall(r, 0.6, 1.0), 0.03) * 0.8), "deck")


@sound("skins/vesper_winter_sniper_fall", "land")
@lasts(1.80)
def fall(r):
    # The rifle is laid down first (0.6 s), she rolls onto her side beside it (1.0 s), and the drift closes over both by 1.5 s.
    rifle = mix(strike(r, "wood", 260, 0.3, 0.7, 0.8), strike(r, "steel", 620, 0.5, 0.6, 0.25) * 0.4, snow_step(r, 0.8))
    down = mix(thump(0.4, 112, 48, 0.1), snow_step(r, 1.5), cloth(r, 0.3, 0.9) * 0.6)
    drift = snow_fall(r, 0.95, 1.1, [(0, 0), (0.45, 1), (0.95, 0)])
    return room(r, mix(north_wind(r, 1.0, 420, 900, 5.0, [(0, 0.8), (1.0, 0)]) * 0.6, at(rifle, 0.6) * 0.6, at(down, 1.0), at(drift, 0.8) * 0.7), "deck", 0.18)


@sound("skins/vesper_winter_sniper_death", "land")
@lasts(1.10)
def death(r):
    # One breath out, and only the wind keeps going.
    return room(r, mix(air_out(r, 0.9, 1700) * 1.1, at(north_wind(r, 1.4, 380, 760, 6.0, [(0, 0), (0.5, 0.9), (1.4, 0)]), 0.35) * 0.8), "cave", 0.24)
