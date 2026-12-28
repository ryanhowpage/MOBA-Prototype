"""Four Seasons, Bloom's Flagship skin: bees over the blossom, cicadas in high
summer, then dry leaves and one cold bell."""
from kits.skins._winter import *
from kits.skins._ice import glass_bell
from studio import *

each = forms_of("bloom_four_seasons")


def season(r, form, d, amp=None, k=1.0):
    """The air of each season."""
    if form == 1:
        return bees(r, d, amp) * 0.8 * k
    if form == 2:
        return cicadas(r, d, amp) * 0.7 * k
    return mix(dry_leaves(r, d, amp), at(glass_bell(r, 1318.5, 0.8, 0.3), 0.04) * 0.45) * k


def note(r, form, f, d=0.4):
    """One good thing grown: a bud, a fruit, a bell in the frost."""
    if form == 1:
        return petal(r, f, d)
    if form == 2:
        return mix(petal(r, f * 0.75, d), knock(r, f * 0.45, 0.16) * 0.6)
    return mix(glass_bell(r, f, d * 1.6, 0.35) * 0.9, strike(r, "wood", f * 0.5, 0.12, 0.4, 0.4) * 0.3)


def grows(r, form, notes, gap=0.09, d=0.4):
    return mix(*[at(note(r, form, f, d), gap * i) for i, f in enumerate(notes)])


@each("attack", 0.30, "attack", 2)
def attack(r, form):
    f = r.choice([587.3, 659.3, 784.0])
    return room(r, mix(whoosh(r, 0.2, 260, 1100, 0.4, 1.0, 0.5) * 0.8, at(note(r, form, f, 0.25), 0.02), season(r, form, 0.25) * 0.5, thud(0.12, 170, 80, 0.03) * 0.4), "deck")


@each("q", 0.82)
def graft(r, form):
    return room(r, mix(cloth(r, 0.25, 0.3) * 0.5, grows(r, form, (523.3, 659.3, 784.0), 0.1), season(r, form, 0.7) * 0.8), "deck", 0.16)


@each("w", 1.10)
def spore_cloud(r, form):
    # A shake of the branch, and at 0.4 s the season comes down.
    shake = mix(strike(r, "wood", 210, 0.2, 0.5, 0.6) * 0.7, dry_leaves(r, 0.25, None, 0.6) * pick(form, 0.3, 0.4, 0.9))
    puff = mix(sweep_filter(pink(r, 0.6), glide(0.6, 900, 300), 1.0) * bell(0.6, 0.2, 1.2) * 1.5, season(r, form, 0.7, [(0, 0), (0.15, 1), (0.7, 0)], 1.2), knock(r, 260) * pick(form, 0, 0.8, 0))
    return room(r, mix(shake, at(puff, 0.38)), "deck")


@each("e", 0.88)
def heartwood(r, form):
    # Bark closes in four slats, and the sap rings in it.
    slats = mix(*[at(mix(strike(r, "wood", 260 * 0.88 ** i, 0.25, 0.7, 0.8), groan(r, 0.2, 95, 0.6) * 0.3), 0.07 * i) * (0.7 + 0.1 * i) for i in range(4)])
    return room(r, mix(slats, thud(0.25, 130, 58, 0.06) * 0.7, at(grows(r, form, (392.0, 587.3), 0.08), 0.3) * 0.9, season(r, form, 0.6) * 0.4), "deck", 0.16)


@each("r", 1.55, "ult", 1, (2, 3))
def verdant(r, form):
    # The ground opens, everything grows at once, and the year goes over it.
    d = 1.4
    up = mix(groan(r, 0.5, glide(0.5, 55, 130), 0.6, None, (160, 380, 820)) * 0.7, burst(r, 0.8, 95, 36, 0.22) * 0.8, whoosh(r, 0.7, 120, 900, 0.5))
    tune = grows(r, form, (392.0, 523.3, 587.3, 784.0, 1046.5, 1174.7), 0.1, 0.6)
    air = season(r, form, d, [(0, 0), (0.4, 1), (d, 0)], 1.3)
    toll = at(church_bell(r, 261.6, 1.1, 0.3), 0.3) * 0.7 if form == 3 else at(mix(knock(r, 240), at(knock(r, 300), 0.13), at(knock(r, 210), 0.22)), 0.6) * 0.6
    return room(r, mix(up, at(tune, 0.12), air, toll), "hangar", 0.2)


@each("passive_heal_near_target", 0.32, "soft")
def pollinate(r, form):
    return room(r, mix(grows(r, form, (784.0, 987.8), 0.06, 0.25), season(r, form, 0.28) * 0.5), "tight")


@each("fall", 1.75, "land", 1, (1,))
def fall(r, form):
    # The leaves drop at once (to 0.37 s), it kneels at 0.85 s, the robe is folded down by 1.18 s, and
    # one bud comes up from 1.09 and is open at 1.52 s.
    leaves = dry_leaves(r, 0.75, [(0, 1), (0.37, 0.8), (0.75, 0)], 1.6) * 1.2
    return room(r, mix(leaves, at(groan(r, 0.4, 80, 0.5) * 0.4, 0.42), at(mix(thud(0.32, 115, 44, 0.09), cloth(r, 0.3, 0.9)), 0.83), at(mix(cloth(r, 0.2, 0.7) * 0.7, thud(0.2, 105, 50, 0.05) * 0.5), 1.12), at(petal(r, 740.0, 0.2) * 0.5, 1.26), at(petal(r, 987.8, 0.24), 1.46) * 0.9), "deck", 0.16)


@each("death", 1.20, "land", 1, (1,))
def death(r, form):
    # Bees, cicadas, leaves, the bell: a year by the time it kneels.
    return room(r, mix(bees(r, 0.35), at(cicadas(r, 0.4), 0.2) * 0.8, at(dry_leaves(r, 0.45), 0.42), at(glass_bell(r, 880.0, 0.9, 0.4), 0.85) * 0.9), "hangar", 0.2)
