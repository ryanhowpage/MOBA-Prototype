"""Longest Day (Solstice): a dawn drum, a held hush and two choirs. The high
choir is the day, the low one the night. Form 2 holds its breath for an eclipse,
and form 3 has both choirs at once."""
from build import sound
from kits.skins._sea import voice
from kits.skins._weather import done
from studio import *

ID = "skins/solstice_longest_day_"
## Day sings in D major, up high; night in D minor, down low.
DAY = [587.3, 740.0, 880.0]
NIGHT = [293.7, 349.2, 440.0]


def drum(r, f=1.0, d=0.45, hard=1.0):
    """The dawn drum: a wide skin on a wooden shell, struck with the hand."""
    skin = mix(*[tone(np.full(n_of(d), 98.0 * f * q) * (1 + 0.25 * np.exp(-tt(d) / 0.03))) * decay(d, t, 0.001) * a for q, t, a in ((1, 0.13, 1.0), (1.59, 0.08, 0.55), (2.14, 0.06, 0.45), (2.65, 0.04, 0.3))])
    return ease_out(mix(skin * 1.1, smack(r, 0.05, 300, 3500, 0.012) * 0.8 * hard, strike(r, "wood", 330 * f, 0.15, 0.7, 1.4) * 0.45))


def day(r, d, amp=None):
    """The high choir, opening like a window."""
    return mix(voice(r, d, DAY, "oo", "ah", amp), voice(r, d, [DAY[0] * 2], "oo", "ah", amp) * 0.3)


def night(r, d, amp=None):
    """The low choir, mouths nearly shut."""
    return mix(voice(r, d, NIGHT, "oo", None, amp), voice(r, d, [NIGHT[0] / 2], "oo", None, amp) * 0.5)


def hush(r, d, amp=None):
    """A crowd holding its breath: air going in, and nothing after it."""
    return bp(pink(r, d), 900, 4200) * line(d, *(amp or [(0, 0), (d * 0.85, 1), (d, 0)])) * slow(r, d, 7, 0.7, 1.0) * 1.3


def star(r, f=1174.7, d=0.4):
    """One star coming out."""
    return strike(r, "glass", f, d, 0.4, 0.3, 0.003)


FAST = [(0, 0), (0.03, 1), (0.3, 0.6), (0.65, 0)]


@sound(ID + "attack", "attack", 2)
def attack(r):
    # A tap on the drum, a spark of sun and a star.
    return done(r, mix(drum(r, 1.7 * r.uniform(0.96, 1.05), 0.2) * 0.8, ignite(r, 0.16, 0.35) * 0.7, whoosh(r, 0.18, 700, 2800, 0.3, 1.4, 0.2) * 0.6, at(star(r, float(r.choice([1174.7, 1480.0, 1760.0])), 0.25), 0.01) * 0.5), 0.34, "tight")


@sound(ID + "attack_3", "attack", 2)
def attack_sky(r):
    d = 0.32
    return done(r, mix(drum(r, 1.5 * r.uniform(0.96, 1.05), 0.24), ignite(r, 0.18, 0.5) * 0.7, whoosh(r, 0.2, 700, 2800, 0.3, 1.4, 0.2) * 0.5, voice(r, d, [float(r.choice(DAY))], "ah", None, [(0, 0), (0.02, 1), (d, 0)]) * 0.6), 0.42, "tight")


@sound(ID + "q")
def sunbolt(r):
    return done(r, mix(drum(r, 1.2), ignite(r, 0.35, 0.8) * 0.8, whoosh(r, 0.4, 400, 2200, 0.2, 1.0, 0.4) * 0.6, day(r, 0.65, FAST) * 0.8), 0.75)


@sound(ID + "q_night")
def moonbolt(r):
    return done(r, mix(drum(r, 0.95), whoosh(r, 0.4, 600, 2600, 0.18, 2.0, 0.2) * 0.8, night(r, 0.65, FAST) * 0.9, star(r, 880.0, 0.5) * 0.45), 0.8)


@sound(ID + "q_impact", "hit")
def sunbolt_hit(r):
    return done(r, mix(drum(r, 1.35, 0.3), ignite(r, 0.3, 0.9), smack(r, 0.05, 600, 6000, 0.01) * 0.8), 0.42)


@sound(ID + "q_night_impact", "hit")
def moonbolt_hit(r):
    return done(r, mix(drum(r, 1.05, 0.35), star(r, 739.99, 0.4) * 0.6, ice_crack(r, 0.14, 1000, 1.0, 7) * 0.5), 0.45)


@sound(ID + "q_dual_impact", "hit")
def both_hit(r):
    return done(r, mix(drum(r, 1.2, 0.3), ignite(r, 0.3, 0.8) * 0.8, star(r, 880.0, 0.4) * 0.6), 0.45)


@sound(ID + "w")
def noon(r):
    # Everyone holds their breath for half a second, and then it is noon.
    return done(r, mix(drum(r, 1.0, 0.35) * 0.6, hush(r, 0.5) * 0.9, at(mix(drum(r, 1.1) * 0.9, ignite(r, 0.4, 1.2), day(r, 0.75, [(0, 0), (0.04, 1), (0.35, 0.7), (0.75, 0)]) * 1.0), 0.5)), 1.25)


@sound(ID + "w_night")
def moonrise(r):
    return done(r, mix(drum(r, 0.85, 0.4) * 0.8, hush(r, 0.55) * 0.5, night(r, 0.75, [(0, 0.1), (0.55, 1), (0.75, 0)])), 0.8)


@sound(ID + "w_night_land", "land")
def moonrise_land(r):
    return done(r, mix(drum(r, 0.8, 0.5) * 1.1, ice_crack(r, 0.2, 800, 1.2, 9) * 0.6, night(r, 0.8, [(0, 0), (0.03, 1), (0.8, 0)]) * 0.8, *[at(star(r, f, 0.5), 0.05 + 0.06 * i) * 0.35 for i, f in enumerate((880.0, 1046.5, 1396.9))]), 0.95, "cave", 0.16)


@sound(ID + "e")
def twilight(r):
    # One sleeve folds over the other, and the hush goes with her.
    return done(r, mix(cloth(r, 0.25, 0.7) * 0.8, hush(r, 0.18) * 1.0, at(whoosh(r, 0.3, 500, 2600, 0.15, 1.3, 0.4), 0.1) * 0.8, at(voice(r, 0.45, [440.0, 587.3], "oo", "ah", [(0, 0), (0.05, 1), (0.45, 0)]), 0.08) * 0.6), 0.6)


@sound(ID + "e_land", "land")
def twilight_land(r):
    # Day on one side of the landing, night on the other.
    return done(r, mix(drum(r, 0.95, 0.45), ignite(r, 0.35, 1.0) * 0.8, at(day(r, 0.55, [(0, 0), (0.03, 1), (0.55, 0)]), 0.0) * 0.55, at(night(r, 0.65, [(0, 0), (0.05, 1), (0.65, 0)]), 0.1) * 0.7), 0.85)


def _sky(r, form):
    # Three strokes of the drum run in to a hush, and both choirs come in at 0.55 s.
    d = 1.35
    beat = mix(*[at(drum(r, 0.9 + 0.08 * i, 0.35), 0.14 * i) * (0.35 + 0.12 * i) for i in range(3)])
    open_ = mix(drum(r, 0.75, 0.6) * 1.2, burst(r, 0.7, 115, 40, 0.16) * 0.7, ignite(r, 0.5, 1.4) * 0.9)
    amp = [(0, 0), (0.05, 1), (0.7, 0.7), (d, 0)]
    return mix(beat, hush(r, 0.54) * (0.6 + 0.15 * form), at(open_, 0.55), at(day(r, d, amp), 0.55) * 0.8, at(night(r, d, amp), 0.72 if form == 1 else 0.55) * (0.7 + 0.1 * form))


@sound(ID + "r", "ult")
def longest_day(r):
    return done(r, _sky(r, 1), 1.95, "hangar", 0.16, 0.4)


@sound(ID + "r_3", "ult")
def longest_day_split(r):
    # The sky splits down the middle: a bell under the choirs, and all the stars.
    stars = mix(*[at(star(r, float(f), 0.6), 0.62 + 0.07 * i) * 0.35 for i, f in enumerate((1174.7, 1480.0, 1760.0, 2093.0, 2349.3, 1760.0))])
    return done(r, mix(_sky(r, 3), at(strike(r, "bell", 293.7, 1.5, 0.6, 0.6, 0.004), 0.55) * 0.7, stars), 2.2, "hangar", 0.2, 0.5)


@sound(ID + "passive_day", "soft")
def day_breaks(r):
    return done(r, mix(drum(r, 1.3, 0.3) * 0.7, voice(r, 0.55, [587.3, 880.0], "oo", "ah", [(0, 0), (0.05, 1), (0.55, 0)])), 0.6)


@sound(ID + "passive_night", "soft")
def night_falls(r):
    return done(r, mix(drum(r, 0.9, 0.35) * 0.7, voice(r, 0.6, [293.7, 440.0], "oo", None, [(0, 0), (0.05, 1), (0.6, 0)])), 0.65)


@sound(ID + "passive_dual", "soft")
def both(r):
    return done(r, mix(drum(r, 1.1, 0.35) * 0.6, voice(r, 0.6, [587.3], "oo", "ah", [(0, 0), (0.05, 1), (0.6, 0)]) * 0.8, at(voice(r, 0.5, [293.7], "oo", None, [(0, 0), (0.05, 1), (0.5, 0)]), 0.1) * 0.8, star(r) * 0.4), 0.65)


@sound(ID + "fall", "land")
def fall(r):
    # The day choir sinks with the bright hand (0.51 s), the night choir with the
    # dark one (0.72); she kneels at 1.12, folds the robe, and bows at 1.54.
    def sink(notes, d):
        x = mix(*[tone(np.full(n_of(d), f) * glide(d, 1.0, 0.8) * slow(r, d, 5, 0.99, 1.01), shape="saw") * 0.3 for f in notes])
        return bp(x, 300, 2200) * line(d, (0, 0), (0.04, 0.9), (d, 0))
    choirs = mix(day(r, 0.51, [(0, 0), (0.03, 0.8), (0.51, 0)]) * 0.6, sink(DAY, 0.55) * 0.5, at(night(r, 0.55, [(0, 0), (0.05, 0.9), (0.55, 0)]), 0.2) * 0.8, at(sink(NIGHT, 0.6), 0.2) * 0.7)
    kneel = mix(drum(r, 0.85, 0.5) * 1.2, thud(0.3, 130, 54, 0.09), cloth(r, 0.35, 1.0) * 0.8)
    shut = mix(drum(r, 0.65, 0.5), cloth(r, 0.25, 0.7) * 0.4)
    return done(r, mix(choirs * 0.8, at(kneel, 1.12) * 1.2, at(hush(r, 0.38), 1.16) * 0.7, at(shut, 1.54)), 2.0, "cave", 0.16)
