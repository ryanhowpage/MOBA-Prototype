"""Thousand Cuts, Glass's Flagship: a waltz played on wine glasses, one low
note and two high, that ends every time in one clean break."""
from kits.skins._glass_and_mirrors import *
from studio import *

ID = "skins/glass_thousand_cuts"
BASS = (311.1, 415.3, 466.2)
HIGH = ((622.3, 784.0), (622.3, 830.6), (587.3, 830.6))
BEAT = 0.13


def bar(r, n=0, beat=BEAT, d=0.5, full=1.0):
    """One bar of the waltz: oom, pah, pah."""
    pah = mix(*[mix(note(r, f, d * 0.7, 0.2, 0.5) * 0.45, rim(r, f, d * 0.6) * 0.3) for f in HIGH[n % 3]])
    return mix(mix(note(r, BASS[n % 3], d, 0.3, 0.4), rim(r, BASS[n % 3], d) * 0.5 * full), at(pah, beat), at(pah * 0.85, beat * 2))


def cut_(r, f=2400, d=0.14):
    """One thin edge through the air."""
    return mix(whoosh(r, d, 1300, 5600, 0.5, 2.2, 0.15), strike(r, "glass", f, d, 0.95, 0.07) * 0.35)


def snap(r, size=1.0, d=0.5):
    """The one clean break."""
    return mix(smack(r, 0.04, 900, 9000, 0.007) * 0.9, pane(r, d, 1500 / size, size), thud(0.2, 170, 65, 0.05) * 0.8)


def tick(r, a=1.0):
    """The palace clock."""
    return mix(strike(r, "wood", 900, 0.06, 0.9, 0.5), strike(r, "steel", 1900, 0.08, 0.8, 0.05) * 0.4) * a


@forms(ID + "_attack", "attack", 0.33, 3, (1, 2, 3))
def attack(r, form):
    f = float(r.choice([1244.5, 1568.0, 1661.2]))
    more = [at(mix(cut_(r, f * 1.3, 0.08), note(r, f * (1.26 if i else 1.12), 0.2, 0.1)) * 0.4, 0.045 * (i + 1)) for i in range(form - 1)]
    return room(r, mix(cut_(r, f * 1.5, 0.1), at(mix(note(r, f, 0.25, 0.12, 0.9), thud(0.12, 190, 90, 0.03) * 0.8, smack(r, 0.03, 900, 8000, 0.006) * 0.6), 0.025), *more), "tight")


@forms(ID + "_q", "cast", 0.75)
def phase_knife(r, form):
    # A slipper heel's worth of glass, thrown on the first beat of a bar.
    return room(r, mix(cut_(r, 2637, 0.3) * 1.2, bar(r, 0, 0.09, 0.45, form / 3) * 0.7, thud(0.1, 200, 110, 0.025) * 0.5), "deck", 0.2)


@forms(ID + "_q_impact", "hit", 0.33, 2)
def phase_knife_hit(r, form):
    return room(r, mix(snap(r, 0.8 + 0.1 * form, 0.35), note(r, float(r.choice([1244.5, 1568.0])), 0.3, 0.15) * 0.5), "tight")


@forms(ID + "_w", "cast", 0.85)
def slipstream(r, form):
    # Three quick steps of the dance; a pane is left standing at each.
    steps = [at(mix(note(r, f, 0.4, 0.2, 0.7) * 0.6, strike(r, "glass", 2100 + 200 * i, 0.06, 0.95, 0.06) * 0.5, thud(0.06, 260, 150, 0.015) * 0.4), 0.09 * i) for i, f in enumerate((830.6, 1046.5, 1244.5, 1568.0, 1661.2)[:2 + form])]
    skirt = whoosh(r, 0.45, 400, 2600, 0.35, 0.9, 0.5) * 1.1
    return room(r, mix(skirt, *steps), "deck", 0.2)


@forms(ID + "_e", "cast", 0.26, 1, (1,))
def shatter(r, form):
    # The glass is filled to singing for 0.2 s.
    sing = tone(glide(0.21, 780, 1560 + 90 * form)) * line(0.21, (0, 0.1), (0.2, 1), (0.21, 0)) * 0.5
    return room(r, mix(sing, ice_crack(r, 0.18, 1900, 0.8, 7) * 0.6, thud(0.08, 180, 100, 0.03) * 0.5), "tight")


@forms(ID + "_e_land", "land", 0.75)
def shatter_land(r, form):
    return room(r, mix(burst(r, 0.45, 160, 52, 0.1), snap(r, 1.2, 0.6), at(shards(r, 0.5, f0=1900, mat="glass"), 0.06) * (0.3 + 0.15 * form)), "deck")


@forms(ID + "_r", "ult", 1.8)
def thousand_edges(r, form):
    # The whole ballroom at double time, every glass in it, and then the break the dance was for.
    turns = mix(*[at(bar(r, i, 0.075, 0.4) * (0.6 + 0.15 * i), 0.225 * i) for i in range(4)])
    storm = scatter(r, 0.95, [(0, 60), (0.9, 60 + 25 * form)], lambda q: cut_(q, q.uniform(1700, 3300), 0.08), [(0, 0.8), (0.9, 1)], 0.5) * 0.4
    return room(r, mix(at(mix(smack(r, 0.06, 700, 9000, 0.012), burst(r, 0.5, 145, 48, 0.12)), 0.09) * 0.9, turns, at(storm, 0.09), at(mix(snap(r, 1.5, 0.7), note(r, 311.1, 0.8, 0.4)), 0.98)), "hangar", 0.18)


@forms(ID + "_r_impact", "hit", 0.33, 2)
def thousand_edges_hit(r, form):
    cuts = mix(*[at(mix(smack(r, 0.03, 900, 9000, 0.006), cut_(r, r.uniform(1700, 2800), 0.07)), 0.036 * i) * (1 - 0.12 * i) for i in range(3 + form)])
    return room(r, mix(thud(0.26, 170, 58, 0.06), cuts, at(pane(r, 0.3, 1900, 0.7), 0.11) * 0.6), "tight")


@forms(ID + "_passive", "soft", 0.55)
def refraction(r, form):
    # A toast: glasses touched together.
    clinks = [at(note(r, f, 0.4, 0.22, 0.8), 0.05 * i) * 0.6 for i, f in enumerate((1568.0, 1864.7, 2489.0)[:max(2, form)])]
    return room(r, mix(*clinks), "tight", 0.16)


@forms(ID + "_fall", "land", 2.05)
def fall(r, form):
    # The glass goes at 0.3 s, the arms, gown and wings drop off it to 0.98 s, the slipper lands at 1.09 s and rocks beside the last of them.
    drops = [at(mix(shards(r, 0.25, f0=f, mat="glass") * 0.6, strike(r, "glass", f * 0.5, 0.2, 0.7, 0.12) * 0.4), t) for t, f in ((0.72, 2300), (0.86, 1900), (0.97, 2600))]
    slipper = mix(*[at(strike(r, "glass", 1244.5 * (1 + 0.03 * i), 0.3, 0.7, 0.2) * (0.7 - 0.13 * i), t) for i, t in enumerate((1.09, 1.23, 1.36, 1.47, 1.55))])
    down = mix(thud(0.35, 130, 50, 0.09), burst(r, 0.4, 130, 48, 0.1) * (0.3 + 0.15 * form), cloth(r, 0.3, 0.7), at(shards(r, 0.4, f0=1800, mat="glass"), 0.02) * 0.4)
    return room(r, mix(mix(*[at(tick(r, 0.5), t) for t in (0.02, 0.16)]), strike(r, "bell", 311.1, 1.4, 0.6, 0.3, 0.003) * 0.5, at(snap(r, 1.7, 0.7), 0.3), *drops, at(down, 1.2), slipper), "hangar", 0.2)


@forms("skin_cues/glass_thousand_cuts_kill", "soft", 1.2, 1, (1,))
def kill(r, _form):
    # The last bar of the waltz, and the picture breaks.
    return room(r, mix(bar(r, 1, 0.11, 0.5), at(mix(snap(r, 1.4, 0.7), note(r, 311.1, 0.9, 0.4), note(r, 622.3, 0.8, 0.3) * 0.6), 0.36)), "hangar", 0.2)
