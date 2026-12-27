"""North Star (Lodestar): a match being struck, a small bell and a high clear
choir. Each form lights more candles, and more of the choir answers."""
from kits.skins._midnight import *

ID = "skins/lodestar_north_star_"
## D major with its ninth, from the choir's lowest note to the star itself.
CHOIR = [587.3, 880.0, 1174.7, 1318.5]
STAR = 2349.3


def star(r, f=STAR, d=0.6, ring=0.10):
    """The small bell."""
    return mix(strike(r, "bell", f, d, 0.7, ring, 0.002), strike(r, "bell", f * 1.5, d * 0.7, 0.7, ring * 0.6, 0.002) * 0.25)


def peal(r, n, gap=0.055, d=0.6):
    notes = [1174.7, 1480.0, 1760.0, 2349.3, 2637.0, 2960.0]
    return mix(*[at(star(r, f, d), gap * i) * (1 - 0.07 * i) for i, f in enumerate(notes[:n])])


@by_form(ID + "attack", "attack", (1, 3), 2)
def attack(r, f):
    n = float(r.choice([1760.0, 1975.5, 2349.3]))
    more = sung(r, 0.34, [n / 2], [(0, 0), (0.03, 1), (0.34, 0)]) * 0.6 if f == 3 else np.zeros(1)
    return room(r, mix(match(r, 0.2, 0.5) * 0.9, at(star(r, n, 0.36, 0.08), 0.03) * 0.8, thud(0.13, 190, 90, 0.035) * 0.6, at(more, 0.03)), "tight")


@sound(ID + "q")
def starline(r):
    # A match, the star is away at 0.045 s, and one held voice follows it.
    return room(r, mix(match(r, 0.4) * 1.0, at(star(r, STAR, 0.7), 0.045), at(whoosh(r, 0.35, 600, 2900, 0.3, 1.5, 0.3), 0.03) * 0.7, at(sung(r, 0.8, [880.0, 1318.5], [(0, 0), (0.06, 1), (0.35, 0.6), (0.8, 0)]), 0.05) * 0.8), "hangar", 0.18)[:n_of(1.15)] * line(1.15, (0, 1), (0.8, 1), (1.15, 0))


@sound(ID + "q_impact", "hit", 2)
def starline_hit(r):
    return room(r, mix(smack(r, 0.05, 500, 6000, 0.01), thud(0.2, 170, 66, 0.055), star(r, 1760.0 * r.uniform(0.99, 1.01), 0.45, 0.08) * 0.9, match(r, 0.25, 0.6) * 0.7), "tight")


@sound(ID + "w")
def tether(r):
    # One candle lit from another: two matches, two bells a fifth apart.
    return room(r, mix(match(r, 0.4), star(r, 1174.7, 0.8, 0.14), at(match(r, 0.35, 0.8), 0.32) * 0.8, at(star(r, 1760.0, 0.75, 0.14), 0.36) * 0.9, sung(r, 1.0, [587.3, 880.0], [(0, 0), (0.12, 0.8), (0.5, 1), (1.0, 0)]) * 0.6), "deck", 0.2)


@sound(ID + "e")
def guide(r):
    # The star comes down and lands at 0.22 s, and eight wicks take light round it.
    down = tone(glide(0.22, 3520, 2349)) * line(0.22, (0, 0), (0.05, 0.25), (0.22, 0.8)) * 0.16
    wicks = mix(*[at(match(r, 0.16, 0.35) * 0.5, 0.24 + 0.055 * i) for i in range(8)])
    return room(r, mix(down, at(mix(star(r, STAR, 0.9, 0.14), thud(0.22, 155, 68, 0.06) * 0.9), 0.215), wicks, at(sung(r, 0.95, [587.3, 880.0, 1174.7], [(0, 0), (0.08, 1), (0.5, 0.7), (0.95, 0)]), 0.21) * 0.9), "deck", 0.2)


@by_form(ID + "r", "ult", (1, 2, 3))
def beacon(r, f):
    # Every candle at once, eight rays, and the choir above them: two voices, then three, then all four.
    d = 1.35 + 0.15 * f
    lit = mix(*[at(match(r, 0.3, 0.8), 0.03 * i) * 0.7 for i in range(2 + f)])
    hall = sung(r, d, CHOIR[:1 + f], [(0, 0), (0.14, 1), (d * 0.6, 0.75), (d, 0)], late=0.09)
    return cut(room(r, mix(thud(0.4, 125, 48, 0.11) * 1.1, lit, whoosh(r, 0.6, 260, 2000, 0.5, 1.1, 0.5) * 0.7, at(peal(r, 3 + f, 0.06, 0.8), 0.10) * 0.8, at(hall, 0.08) * 1.2), "hangar", 0.24), d + 0.3, 0.45)


@sound(ID + "r_stun", "land")
def star_lands(r):
    # The rays close, the bell is struck hard, and every candle goes out.
    out = mix(*[at(snuff(r, 0.25), 0.16 + 0.05 * i) * 0.5 for i in range(6)])
    return cut(room(r, mix(burst(r, 0.7, 130, 44, 0.17) * 1.1, smack(r, 0.07, 400, 6500, 0.015), star(r, 1174.7, 1.0, 0.22), star(r, STAR, 0.8, 0.15) * 0.7, sung(r, 0.5, [880.0, 1174.7, 1318.5], [(0, 0), (0.015, 1), (0.2, 0.7), (0.5, 0)]) * 0.9, out), "hangar", 0.18), 1.2, 0.4)


@sound(ID + "fall", "land")
def fall(r):
    # Her lights go out one after another from 0.35 s, the last at 1.42 s; she sits at 0.58 s and lies down at 1.34 s.
    ring = mix(*[at(snuff(r, 0.2), 0.35 + 0.125 * i if i < 7 else 1.44) * (0.8 - 0.04 * i) for i in range(8)])
    voice = mix(sung(r, 0.9, [880.0, 1174.7], [(0, 0), (0.08, 1), (0.9, 0)]), at(sung(r, 0.8, [587.3], [(0, 0), (0.15, 0.8), (0.8, 0)]), 0.65))
    return room(r, mix(ring, voice * 0.5, at(mix(thud(0.22, 150, 66, 0.055), cloth(r, 0.3, 0.9)), 0.57) * 0.8, at(mix(thud(0.36, 120, 48, 0.1) * 1.5, cloth(r, 0.32, 1.1), star(r, 1174.7, 0.5, 0.12) * 0.4), 1.33) * 1.1), "deck", 0.2)
