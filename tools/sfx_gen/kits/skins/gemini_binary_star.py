"""Binary Star, Gemini's Flagship skin: two pure tones a hair apart that beat
against each other. The embers hardly glow, the first light brightens them,
and the bright pair falls into step: two notes, one still chord."""
from kits.skins._duo import pair
from kits.skins._harbor import forms_of
from studio import *

NAME = "skins/gemini_binary_star_"
each = forms_of(NAME)
GOLD, VIOLET = 392.0, 587.33
# How often the two notes beat in each form (3: never, they have locked).
BEAT = (0, 9.0, 5.5, 0.0)


def duet(r, form, d, f=GOLD, amp=None, up=1.0):
    """The two stars sounding together: rough, then slow and wide, then a chord."""
    amp = amp or [(0, 0), (0.012, 1), (d * 0.4, 0.6), (d, 0)]
    if form == 3:
        x = mix(pair(d, f, 0.0, amp), pair(d, f * 1.5, 0.0, amp) * 0.7, pair(d, f * 2.0, 0.0, amp) * 0.45, pair(d, f * 2.5, 0.0, amp) * 0.25)
    elif form == 2:
        x = mix(pair(d, f, BEAT[2], amp), pair(d, f * 2.0, BEAT[2] * 2, amp) * 0.4)
    else:
        x = lp(pair(d, f * 0.5, BEAT[1], amp), 900) * 1.2
    return x * up * 0.8


def flare(r, d, form, lo=300, hi=1600, peak=0.35):
    """Hot gas rushing past; the embers only breathe."""
    size = (0, 0.6, 0.85, 1.0)[form]
    return mix(whoosh(r, d, lo, hi * (0.7 + 0.15 * form), peak) * size, lp(pink(r, d), 420) * bell(d, peak, 1.4) * size * 0.8)


def strike_(r, form, f=GOLD, d=0.4):
    """A star's light landing: a soft hammer on a tone."""
    return mix(thud(0.3, 165 - 12 * form, 60 - 6 * form, 0.07), smack(r, 0.05, 450, 4200 + 900 * form, 0.010) * 0.8, duet(r, form, d, f))


@each("attack", "attack")
def attack(r, form):
    return cut(room(r, mix(flare(r, 0.18, form, 500, 1900, 0.3) * 0.8, thud(0.18, 175, 72, 0.045) * 0.7, at(duet(r, form, 0.34, GOLD * 2), 0.01) * 0.7), "tight"), 0.42, 0.14)


@each("q")
def splitter(r, form):
    # The two notes start as one and are thrown apart.
    d = 0.6
    apart = mix(tone(glide(d, GOLD * 1.25, GOLD)) * decay(d, 0.2, 0.004), tone(glide(d, GOLD * 1.25, VIOLET)) * decay(d, 0.2, 0.004)) * 0.35
    return cut(room(r, mix(flare(r, 0.36, form), apart, strike_(r, form, GOLD, 0.6) * 0.8), "deck"), 0.66, 0.25)


@each("q_impact", "hit", 1, (1, 3))
def splitter_impact(r, form):
    return cut(room(r, mix(strike_(r, form, VIOLET, 0.4), at(shimmer(r, 0.3, [GOLD * 4, VIOLET * 4], [(0, 1), (0.3, 0)], 34), 0.02) * 0.15 * form), "deck"), 0.5, 0.18)


@each("w")
def rendezvous(r, form):
    # They fall in close: the beating slows and the notes nearly meet.
    d = 0.85
    close = pair(d, GOLD, 12.0, [(0, 0), (0.06, 1), (0.5, 0.7), (d, 0)], 0.9 if form < 3 else 1.0)
    return cut(room(r, mix(flare(r, 0.4, form, 220, 1100, 0.3), close * 0.5, at(duet(r, form, 0.65, GOLD), 0.18) * 0.6, thud(0.22, 145, 62, 0.06) * 0.6), "deck"), 0.76, 0.3)


@each("e", "cast", 1, (1, 3))
def crossover(r, form):
    # One note rises as the other falls; they pass through each other and hold.
    d = 0.42
    rise = tone(glide(d, GOLD, VIOLET)) * bell(d, 0.6, 1.1)
    fall = tone(glide(d, VIOLET, GOLD)) * bell(d, 0.5, 1.1)
    return cut(room(r, mix(rise * 0.4, fall * 0.4, flare(r, 0.4, form, 380, 1500, 0.5) * 0.8, at(duet(r, form, 0.55, GOLD), 0.3) * 0.7, at(thud(0.18, 150, 70, 0.05), 0.3) * 0.5), "deck"), 0.76, 0.3)


@each("r", "ult")
def undock(r, form):
    # A stream of light drawn out between them: the pair pulled wider and wider apart.
    d = 1.15
    low = tone(glide(d, GOLD * 0.5, GOLD * 0.375)) * line(d, (0, 0), (0.05, 1), (d, 0)) * 0.6
    high = tone(glide(d, GOLD * 0.5, VIOLET)) * line(d, (0, 0), (0.05, 1), (d, 0)) * 0.4
    late = duet(r, form, 0.9, GOLD, [(0, 0), (0.12, 1), (0.4, 0.7), (0.9, 0)])
    return cut(room(r, mix(burst(r, 0.9, 110, 36, 0.2 + 0.03 * form) * (0.6 + 0.13 * form), flare(r, 0.7, form, 160, 1300, 0.25), low, high, at(late, 0.42) * 0.8, at(shimmer(r, 0.7, [GOLD * 3, VIOLET * 3, GOLD * 4], [(0, 1), (0.7, 0)], 26), 0.4) * 0.12 * form), "hangar", 0.2), 1.2, 0.42)


@each("passive_undock", "land", 1, (1,))
def part(r, form):
    d = 0.6
    return cut(room(r, mix(thud(0.45, 125, 42, 0.12), whoosh(r, 0.4, 900, 240, 0.2) * 0.8, pair(d, GOLD * 0.5, 4.0, [(0, 1), (d, 0)], -3.0) * 0.6), "deck"), 0.65, 0.25)


@each("passive_rejoin", "land", 1, (1, 3))
def rejoin(r, form):
    # They fall back together and light up at once.
    d = 0.9
    return cut(room(r, mix(suck(r, 0.1, 200, 1400) * 0.4, at(mix(burst(r, 0.6, 120, 40, 0.15) * 0.7, smack(r, 0.08, 380, 5200, 0.014) * 1.1, flare(r, 0.4, form, 500, 1900, 0.15) * 0.8), 0.09), at(duet(r, form, d, GOLD, [(0, 0), (0.01, 1), (0.35, 0.6), (d, 0)]), 0.09)), "hangar", 0.16), 0.85, 0.35)


@each("passive_copilot", "soft", 1, (1, 3))
def copilot(r, form):
    return cut(room(r, mix(duet(r, form, 0.35, VIOLET) * 0.8, whoosh(r, 0.16, 900, 2600, 0.4) * 0.6, at(thud(0.15, 185, 85, 0.035), 0.05) * 0.6), "tight"), 0.42, 0.15)


@each("passive_handoff", "hit", 1, (1, 3))
def handoff(r, form):
    return cut(room(r, mix(strike_(r, form, GOLD, 0.55), at(duet(r, form, 0.5, VIOLET), 0.05) * 0.6, flare(r, 0.28, form, 700, 1900, 0.25) * 0.7), "deck"), 0.55, 0.22)


@each("passive_twin_shot", "soft", 1, (1,))
def twin_shot(r, form):
    # Violet, alone: one clean note.
    d = 0.26
    return cut(room(r, mix(tone(np.full(n_of(d), VIOLET)) * decay(d, 0.07, 0.003) * 0.5, thud(0.15, 180, 80, 0.035) * 0.6, whoosh(r, 0.14, 800, 2400, 0.3) * 0.5), "tight"), 0.32, 0.1)


@each("fall", "land", 1, (1,))
def fall(r, form):
    # The gold note goes out by 0.37 s, the violet one holds on until 0.93 s and sinks; they sit down on the deck at 1.4 s.
    gold = tone(np.full(n_of(0.4), GOLD)) * line(0.4, (0, 0), (0.02, 1), (0.2, 0.7), (0.4, 0))
    violet = tone(line(1.0, (0, VIOLET), (0.5, VIOLET), (1.0, VIOLET * 0.67))) * line(1.0, (0, 0), (0.02, 1), (0.5, 0.8), (1.0, 0))
    seat = mix(thud(0.3, 125, 48, 0.08), smack(r, 0.05, 350, 3200, 0.01) * 0.6)
    return cut(room(r, mix(gold * 0.45, violet * 0.35, at(whoosh(r, 0.9, 260, 700, 0.7), 0.46) * 0.4, at(seat, 1.38) * 0.9), "deck"), 1.53, 0.12)
