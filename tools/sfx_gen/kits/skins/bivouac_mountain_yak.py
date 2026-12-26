"""Mountain Yak (Bivouac): a low horn, a boiling kettle, wool, wooden mallet and snow. A small brass bell on everything they do."""
from build import sound
from kits.skins._hills import *
from studio import *

HORN = 65.4  # C, and the bell is the same note four octaves up.


def brass(r, f=1046.5, d=0.5):
    """The bell at the throat."""
    return mix(strike(r, "bell", f, d, 0.5, 0.35, 0.004), strike(r, "iron", f * 0.62, 0.08, 0.6, 0.2) * 0.3)


def wool(r, d=0.4, size=1.0):
    """Something very heavy and very soft."""
    return mix(thump(d, 150 / size, 56, 0.09) * 1.1, bp(pink(r, d), 160, 1100) * decay(d, 0.06, 0.004) * 1.3, cloth(r, min(d, 0.3), 1.6) * 0.5)


def flags(r, d, amp=None):
    """Prayer flags snapping in the wind."""
    snaps = scatter(r, d, 17, lambda q: cloth(q, 0.08, 0.7) + 0.0, None, 0.4)[:n_of(d)]
    return snaps * 1.1 * (line(d, *amp) if amp else bell(d, 0.4, 0.8))


@sound("skins/bivouac_mountain_yak_attack", "attack", 3)
def attack(r):
    f = r.uniform(0.94, 1.07)
    hit = mix(strike(r, "wood", 215 * f, 0.3, 0.7, 1.6), wool(r, 0.3) * 1.0, thump(0.2, 180, 80, 0.045) * 0.6)
    return room(r, mix(whoosh(r, 0.12, 150, 650, 0.75) * 0.5, at(hit, 0.03), at(brass(r, 1046.5 * f, 0.3) * 0.22, 0.07)), "tight")


@sound("skins/bivouac_mountain_yak_q")
def pour(r):
    # The kettle tips: a gush of boiling tea and steam that turns to snow as it lands.
    d = 0.8
    gush = kettle(r, d, [(0, 0), (0.05, 1), (0.4, 0.8), (d, 0)], 0.8)
    rush = bp(white(r, d), 500, 3800) * slow(r, d, 34, 0.3, 1.0) * line(d, (0, 0), (0.04, 1), (0.35, 0.6), (d, 0)) * 0.9
    return cut(room(r, mix(strike(r, "iron", 620, 0.2, 0.7, 0.4) * 0.6, brass(r) * 0.4, at(gush, 0.02) * 1.2, at(rush, 0.03), at(snow(r, 0.4, [(0, 0), (0.1, 1), (0.4, 0)], 200, 1100), 0.32) * 0.7), "deck"), 0.95, 0.24)


@sound("skins/bivouac_mountain_yak_q_impact", "hit", 2)
def pour_hit(r):
    return room(r, mix(wool(r, 0.3) * 0.7, snow(r, 0.4, None, 260, 1100) * 1.2, gas(r, 0.3, 1800, 0.6) * 0.5, thump(0.2, 170, 75, 0.05) * 0.6), "tight")


@sound("skins/bivouac_mountain_yak_w")
def blanket(r):
    # A woven blanket thrown round them at 0.17 s, and a cup of something hot.
    throw = mix(whoosh(r, 0.3, 160, 780, 0.55, 0.9, 0.8) * 0.8, cloth(r, 0.3, 1.5) * 0.8)
    warm = swell(r, 0.9, [261.6, 392.0, 523.3], None, 1100)
    return cut(room(r, mix(throw, at(wool(r, 0.35), 0.17) * 0.9, at(brass(r, 1046.5, 0.6), 0.19) * 0.4, at(warm, 0.2) * 0.6, at(kettle(r, 0.6, None, 0.3), 0.25) * 0.5), "tight"), 0.95, 0.24)


@sound("skins/bivouac_mountain_yak_e")
def leap(r):
    # Hooves dig in, everything on the pack jingles, and they sit down on you at 0.62 s.
    jingle = mix(*[at(brass(r, f, 0.3), t) for f, t in ((1046.5, 0.1), (1318.5, 0.2), (1174.7, 0.31), (988, 0.42))]) * 0.35
    land = mix(wool(r, 0.6, 1.4) * 1.5, snow(r, 0.4, None, 260) * 0.9, boom(r, 0.5, 120, 46, 0.12) * 0.7, strike(r, "wood", 150, 0.3, 0.6, 1.6) * 0.5)
    return cut(room(r, mix(snow(r, 0.2, None, 220) * 0.9, thump(0.2, 150, 62, 0.06) * 0.8, at(flags(r, 0.5), 0.08) * 0.8, at(whoosh(r, 0.5, 130, 700, 0.6), 0.1) * 0.8, jingle, at(land, 0.62), at(brass(r), 0.64) * 0.3), "deck"), 1.05, 0.26)


@sound("skins/bivouac_mountain_yak_e_impact", "hit", 2)
def leap_hit(r):
    return room(r, mix(wool(r, 0.45, 1.2) * 1.3, snow(r, 0.3, None, 240) * 0.8, brass(r, 1046.5, 0.3) * 0.25), "tight")


@sound("skins/bivouac_mountain_yak_r", "ult")
def camp(r):
    # The long horn over the pass; the hides snap up over their poles from 0.25 s and the snow slides off.
    d = 2.3
    low = mix(horn(r, d, HORN, [(0, 0), (0.12, 1), (1.4, 0.85), (d, 0)]), at(horn(r, 1.6, HORN * 1.5, [(0, 0), (0.4, 0.8), (1.6, 0)]), 0.5) * 0.45)
    hides = mix(*[at(mix(cloth(r, 0.18, 1.7), thump(0.16, 170, 75, 0.045), strike(r, "wood", 190 + 24 * i, 0.2, 0.7, 1.2) * 0.6), 0.27 + 0.1 * i) * (0.7 + 0.06 * i) for i in range(5)])
    return cut(room(r, mix(low * 1.0, at(mix(boom(r, 0.7, 120, 46, 0.16), whoosh(r, 0.5, 200, 900, 0.4, 0.9, 0.9) * 0.7), 0.25), hides * 1.1, at(snow(r, 0.9, [(0, 0), (0.15, 1), (0.9, 0)], 220, 800), 0.35) * 0.8, at(flags(r, 1.1), 0.7) * 0.6, at(brass(r, 1046.5, 0.8), 0.28) * 0.4), "hangar", 0.2), 2.2, 0.4)


@sound("skins/bivouac_mountain_yak_r_pop", "land")
def camp_breaks(r):
    # The ridge pole snaps and a roof's worth of snow comes down.
    return cut(room(r, mix(strike(r, "wood", 240, 0.4, 0.95, 1.2) * 1.2, smack(r, 0.08, 400, 6500, 0.014) * 1.1, boom(r, 0.6, 135, 48, 0.13), cloth(r, 0.4, 1.5), at(snow(r, 0.8, None, 260, 800), 0.05) * 1.2, at(brass(r), 0.12) * 0.3), "hangar", 0.14), 0.95, 0.24)


@sound("skins/bivouac_mountain_yak_r_deflate", "soft")
def camp_packs(r):
    # Its time is up: hides folded, kettle off the boil.
    d = 1.3
    return cut(room(r, mix(kettle(r, d, [(0, 0.7), (d, 0)], 0.2) * 0.6, cloth(r, 0.5, 1.6) * 0.9, at(cloth(r, 0.4, 1.4), 0.4) * 0.7, at(snow(r, 0.6, None, 160), 0.3) * 0.7, at(wool(r, 0.35), 0.95) * 0.6), "deck"), 1.05, 0.26)


@sound("skins/bivouac_mountain_yak_passive_off", "soft")
def cold(r):
    # The kettle goes off the boil: lid down, one sad bell.
    return room(r, mix(kettle(r, 0.5, [(0, 1), (0.5, 0)], 0.3) * 0.7, strike(r, "iron", 700, 0.25, 0.6, 0.4) * 0.6, at(brass(r, 880, 0.5), 0.12) * 0.5), "tight")


@sound("skins/bivouac_mountain_yak_fall", "land")
def fall(r):
    # Over sideways, jingling, and into deep snow at 1.02 s, one leg kicking at 1.17 s. The kettle rolls after them.
    jingle = mix(*[at(brass(r, f, 0.3), t) for f, t in ((1174.7, 0.12), (1046.5, 0.4), (932.3, 0.72))]) * 0.3
    down = mix(wool(r, 0.7, 1.5) * 1.5, snow(r, 0.7, None, 280, 850) * 1.2, boom(r, 0.5, 110, 44, 0.12) * 0.6)
    roll = mix(*[at(strike(r, "iron", 560 * r.uniform(0.96, 1.04), 0.2, 0.6, 0.4), 1.14 + 0.36 * (1 - 0.72 ** i)) * 0.75 ** i for i in range(6)]) * 0.45
    return cut(room(r, mix(at(flags(r, 0.7), 0.1) * 0.6, jingle, at(whoosh(r, 0.5, 130, 520, 0.85), 0.52) * 0.5, at(down, 1.02), at(wool(r, 0.2) * 0.5, 1.2), roll), "deck"), 1.55, 0.33)


@sound("skins/bivouac_mountain_yak_death")
def asleep(r):
    # Not a cry: a yawn as long as the horn, and a snore.
    yawn = horn(r, 0.95, 116.5, [(0, 0), (0.12, 1), (0.6, 0.6), (0.95, 0)], 0.62)
    snore = groan(r, 0.5, glide(0.5, 34, 26), 0.9, [(0, 0), (0.2, 1), (0.5, 0)], (150, 380, 820))
    return cut(room(r, mix(yawn, bp(pink(r, 0.9), 300, 1300) * bell(0.9, 0.3, 0.8) * 0.5, at(snore, 1.0) * 0.9), "deck", 0.2), 1.4, 0.35)
