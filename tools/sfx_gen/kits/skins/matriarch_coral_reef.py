"""Coral Reef, Matriarch's Deep Space skin: a whale's song for a trumpet,
bubbles, shells that rattle, and a deep undertow under everything."""
from build import sound
from kits.skins._desert import short
from kits.skins._sea import bubbles, splash, wash
from studio import *

NAME = "skins/matriarch_coral_reef_"


def whale(r, d, pts, amp=None, low=0.5):
    """A whale's note: round and close to a voice, sliding, with a second one an
    octave and a bit under it, and the creak at its edges."""
    f = line(d, *pts) * (1 + 0.012 * np.sin(2 * np.pi * 4.6 * tt(d))) * slow(r, d, 5, 0.985, 1.015)
    x = sum(tone(f * k, ph=r.uniform(0, 6)) * w for k, w in ((1, 1.0), (2, 0.55), (3, 0.30), (4, 0.12), (5, 0.07)))
    x = x + tone(f * 0.5) * low + bp(tone(f * 0.25, shape="saw"), 300, 1500) * 0.22 * slow(r, d, 12, 0.2, 1.0)
    return drive(x * 0.6, 1.3) * line(d, *(amp or [(0, 0), (d * 0.15, 1), (d * 0.7, 0.8), (d, 0)]))


def rattle(r, d=0.3, rate=42, f=1500.0, amp=None):
    """Shells on a string, knocking together."""
    return scatter(r, d, rate, lambda q: mix(strike(q, "wood", f * q.uniform(0.6, 1.7), 0.05, 0.95, 0.35), strike(q, "stone", f * q.uniform(1.3, 2.4), 0.05, 0.9, 0.3) * 0.7), amp or [(0, 1), (d, 0.2)], 0.45) * 0.7


def undertow(r, d, amp=None):
    """Deep water dragged back over gravel."""
    amp = amp or [(0, 0), (d * 0.35, 1), (d, 0)]
    return mix(sweep_filter(pink(r, d), bell(d, 0.4, 1.0) * 520 + 170, 0.9) * line(d, *amp) * 2.2, tone(glide(d, 74, 48)) * line(d, *amp) * 0.4)


def foot(r, size=1.0):
    """Four tons wading: the weight, and the water it moves."""
    return mix(thud(0.35, 118 / size, 42, 0.09) * 1.1, splash(r, 0.35, 1.2 * size) * 0.6)


@sound(NAME + "attack", "attack", 2)
def attack(r):
    return short(room(r, mix(whoosh(r, 0.28, 130, 720, 0.45) * 0.7, at(mix(thud(0.26, 135, 48, 0.08), splash(r, 0.25, 0.8) * 0.5, rattle(r, 0.14, 60), strike(r, "stone", 420, 0.12, 0.8, 0.8) * 0.5), 0.1)), "deck"), 0.46)


@sound(NAME + "passive", "soft", 1)
def passive(r):
    return short(room(r, mix(bubbles(r, 0.5, 26, 520), wash(r, 0.6, None, 300, 1700, 0.3) * 0.5, at(rattle(r, 0.2, 40), 0.05) * 0.5), "deck"), 0.6)


@sound(NAME + "ram", "hit")
def ram(r):
    return short(room(r, mix(rattle(r, 0.16, 70, 1300), thud(0.22, 160, 62, 0.055), splash(r, 0.25, 0.7) * 0.5), "tight"), 0.32)


@sound(NAME + "q")
def q(r):
    # Both back feet at 0.1 s, and a school of small fish gets out of the way.
    dart = mix(*[at(tone(glide(0.05, f, f * 1.5)) * bell(0.05, 0.4, 1.2), 0.16 + 0.03 * i) * 0.25 for i, f in enumerate(r.uniform(700, 1300, 8))])
    return short(room(r, mix(whoosh(r, 0.28, 120, 900, 0.35) * 0.7, at(foot(r, 1.05), 0.1), at(foot(r, 0.95), 0.125) * 0.8, at(rattle(r, 0.35, 48, 1200), 0.11) * 0.8, dart, at(wash(r, 0.7, None, 260, 1900, 0.25), 0.12) * 0.7), "deck"), 0.95)


@sound(NAME + "q_impact", "hit")
def q_impact(r):
    return short(room(r, mix(foot(r, 0.85), smack(r, 0.08, 300, 3200, 0.016) * 0.7, rattle(r, 0.12, 50) * 0.5), "deck"), 0.42)


@sound(NAME + "w")
def w(r):
    # The tide draws back while she rears up.
    d = 0.52
    draw = sweep_filter(pink(r, d), glide(d, 260, 1300), 1.2) * line(d, (0, 0), (0.06, 0.6), (0.44, 1), (d, 0)) * 1.8
    return short(room(r, mix(draw, bubbles(r, d, line(d, (0, 14), (d, 44))[0] + 20, 420) * 0.7, whale(r, d, [(0, 150), (d, 235)], [(0, 0), (0.3, 0.8), (d, 0)]) * 0.5), "deck"), 0.55)


@sound(NAME + "call", "land")
def call(r):
    # The whale's song: up, over, and a long way down. The reef hears it twice.
    d = 1.1
    song = whale(r, d, [(0, 260), (0.14, 470), (0.45, 540), (0.75, 390), (d, 210)], [(0, 0), (0.05, 1), (0.7, 0.9), (d, 0)])
    far = lp(song, 1100, 1)
    return short(room(r, mix(foot(r, 1.15), song * 1.3, at(far, 0.30) * 0.35, at(far, 0.55) * 0.16, undertow(r, 1.0, [(0, 0.6), (0.2, 1), (1.0, 0)]) * 0.45, at(bubbles(r, 0.8, 18, 600), 0.1) * 0.4), "hangar", 0.26), 1.5)


@sound(NAME + "w_impact", "hit")
def w_impact(r):
    return short(room(r, mix(bubbles(r, 0.35, 38, 480), tone(glide(0.3, 620, 210)) * decay(0.3, 0.08) * 0.35, thud(0.2, 120, 60, 0.05) * 0.6), "deck"), 0.42)


@sound(NAME + "e")
def e(r):
    # Wading at a run.
    roll = mix(*[at(foot(r, 0.95 + 0.05 * (i % 2)), t) * (0.55 + 0.07 * i) for i, t in enumerate((0.0, 0.13, 0.25, 0.36, 0.46, 0.55))])
    return short(room(r, mix(roll * 0.9, undertow(r, 0.8, [(0, 0.5), (0.35, 1), (0.8, 0)]) * 0.6, rattle(r, 0.7, 24, 1300, [(0, 0.5), (0.4, 1), (0.7, 0.2)]) * 0.6), "deck"), 0.85)


@sound(NAME + "e_impact", "hit")
def e_impact(r):
    return short(room(r, mix(foot(r, 0.9), rattle(r, 0.14, 60, 1100) * 0.7), "deck"), 0.38)


@sound(NAME + "lift", "soft")
def lift(r):
    # A seat made of a giant clam, and shells for lamps.
    return short(room(r, mix(strike(r, "stone", 230, 0.25, 0.7, 1.2), at(strike(r, "wood", 330, 0.15, 0.7, 0.8), 0.06), at(rattle(r, 0.2, 40, 1700), 0.07), bubbles(r, 0.3, 20, 700) * 0.4), "tight"), 0.45)


@sound(NAME + "r", "ult")
def ultimate(r):
    # A stamp at 0.22 s and the song; the sea comes through from 0.55 s and pulls back again.
    song = whale(r, 0.95, [(0, 240), (0.12, 420), (0.4, 500), (0.95, 260)], [(0, 0), (0.05, 1), (0.6, 0.85), (0.95, 0)])
    herd = scatter(r, 1.5, [(0, 9), (0.45, 22), (1.0, 20), (1.5, 5)], lambda q: foot(q, q.uniform(0.85, 1.25)) * q.uniform(0.5, 1.0), [(0, 0.25), (0.4, 1), (0.95, 0.9), (1.5, 0.15)], 0.5)
    answer = lp(whale(r, 0.8, [(0, 330), (0.25, 610), (0.8, 380)], None, 0.3), 1300, 1)
    return short(room(r, mix(undertow(r, 0.35, [(0, 0.4), (0.2, 1), (0.35, 0)]) * 0.7, at(foot(r, 1.25), 0.22), at(song, 0.27) * 1.0, at(herd, 0.55) * 0.75, at(wash(r, 1.5, None, 240, 1900, 0.4), 0.5) * 1.0, at(undertow(r, 1.6), 0.6) * 0.8, at(answer, 0.95) * 0.4, at(rattle(r, 1.1, 22, 1300), 0.7) * 0.4), "hangar", 0.18), 2.35)


@sound(NAME + "r_impact", "hit")
def r_impact(r):
    return short(room(r, mix(foot(r, 1.1), at(foot(r, 0.95), 0.07) * 0.7, wash(r, 0.4, None, 300, 2200, 0.2) * 0.7), "deck"), 0.46)


@sound(NAME + "death", "land")
def death(r):
    # One long falling song.
    d = 1.3
    song = whale(r, d, [(0, 400), (0.15, 450), (0.55, 330), (1.0, 190), (d, 130)], [(0, 0), (0.06, 1), (0.6, 0.75), (d, 0)])
    return short(room(r, mix(song, at(bubbles(r, 0.9, 16, 520), 0.4) * 0.5), "hangar", 0.26), 1.5)


KNEES, DOWN = 0.50, 1.10


@sound(NAME + "fall", "land")
def fall(r):
    # She kneels, then lies down; the shells settle, the tide goes out over her, and something small starts to grow.
    down = mix(thud(0.6, 98, 34, 0.18) * 1.2, splash(r, 0.7, 2.0) * 0.9, strike(r, "stone", 140, 0.4, 0.8, 1.4) * 0.6, rattle(r, 0.4, 50, 1200))
    return short(room(r, mix(at(foot(r, 1.0), KNEES) * 0.4, at(foot(r, 1.05), KNEES + 0.05) * 0.28, at(down, DOWN) * 1.7, at(bubbles(r, 0.35, 16, 900), 1.35) * 0.4, at(undertow(r, 0.9, [(0, 0.3), (0.3, 1), (0.9, 0)]), DOWN - 0.05) * 0.6), "deck"), 1.8)
