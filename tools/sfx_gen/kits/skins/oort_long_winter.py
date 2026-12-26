"""Long Winter, Oort's Flagship skin: snowshoes and soft snow, then ice settling,
then a wind with a voice in it."""
from kits.skins._winter import *
from kits.skins._ice import creak, ice_slide, slab, snow_fall
from studio import *

each = forms_of("oort_long_winter")


def matter(r, form, d=0.3, k=1.0):
    """What she throws and stands in: snow, icicles, or a frozen comet."""
    if form == 1:
        return mix(snowshoe(r, k), snow_fall(r, d, 1.0) * 0.6)
    if form == 2:
        return mix(slab(r, 420, 0.8 * k) * 0.8, shards(r, d, None, 2300) * 0.5, ice_crack(r, 0.06, 1500, 0.9, 5) * 0.6)
    return mix(slab(r, 230, 1.2 * k), glass_star(r, 1174.7) * 0.4, whoosh(r, d, 120, 700, 0.4) * 0.5)


def glass_star(r, f):
    return strike(r, "glass", f, 0.45, 0.5, 0.9)


def breath(r, form, d, f=196.0, amp=None):
    """The wind behind her, with more voice in it every form."""
    return wind_voice(r, d, f, amp, pick(form, 0.0, 0.45, 1.1)) * pick(form, 0.6, 0.8, 1.1)


@each("attack", 0.32, "attack", 2)
def attack(r, form):
    return room(r, mix(whoosh(r, 0.2, 200, 1000, 0.4) * 0.8, at(matter(r, form, 0.2, 0.7), 0.04) * 0.8), "deck")


@each("q", 0.70)
def comet(r, form):
    return room(r, mix(whoosh(r, 0.55, 130, 950, 0.3), at(matter(r, form, 0.4, 1.0), 0.03), breath(r, form, 0.6, 220.0) * 0.6), "deck")


@each("q_impact", 0.45, "hit")
def comet_hit(r, form):
    return room(r, mix(matter(r, form, 0.35, 1.3), thud(0.3, 150, 48, 0.08), smack(r, 0.06, 400, 5000, 0.012) * 0.7), "deck")


@each("w", 0.78)
def tow(r, form):
    # Two steps toward them, and what she has goes over.
    walk = mix(snowshoe(r), at(snowshoe(r), 0.17) * 0.8) if form == 1 else mix(creak(r, 0.4, 90, 170) * 0.8, matter(r, form, 0.3, 0.7) * 0.6)
    ring = mix(*[at(glass_star(r, f), 0.08 * i) for i, f in enumerate((587.3, 784.0, 1174.7)[:form])])
    return room(r, mix(walk, breath(r, form, 0.7, 261.6), at(ring, 0.2) * 0.5), "deck", 0.18)


@each("e", 0.80)
def glide_(r, form):
    # A push off, and the deck freezes under her.
    d = 0.7
    return room(r, mix(snowshoe(r, 1.2), ice_slide(r, d, 600, 2100) * pick(form, 0.5, 0.75, 0.8), snow_fall(r, 0.5) * pick(form, 0.7, 0.3, 0.2), breath(r, form, d, 247.0) * 0.6, at(ice_crack(r, 0.25, 1200, 0.8, 7), 0.1) * 0.4), "deck")


@each("r", 1.40, "ult", 1, (2, 3))
def heliopause(r, form):
    # The wind stands up round her, the ice settles (0.25 s), and in the last form it sings.
    d = 1.5
    sung = wind_voice(r, d, 146.8, [(0, 0), (0.3, 1), (0.9, 0.9), (d, 0)], pick(form, 0, 0.6, 1.3))
    second = wind_voice(r, d, 220.0, [(0, 0), (0.5, 1), (d, 0)], 1.2) * 0.6 if form == 3 else np.zeros(1)
    settle = mix(slab(r, 170, 1.7), at(slab(r, 230, 1.2), 0.18) * 0.7, at(creak(r, 0.7, 48, 95), 0.2), at(shards(r, 0.9, [(0, 60), (0.9, 6)], 2100), 0.1) * 0.6)
    return room(r, mix(sung * 1.1, second, burst(r, 1.0, 92, 32, 0.28) * 0.9, at(settle, 0.22)), "cave", 0.22)


@each("passive_belt_break", 0.32, "soft")
def belt_break(r, form):
    return room(r, mix(matter(r, form, 0.25, 0.7), smack(r, 0.04, 700, 5000, 0.008) * 0.5), "deck")


@each("passive_belt_grow", 0.36, "soft")
def belt_grow(r, form):
    # Three pieces settle into place, each a little higher.
    one = lambda i: pick(form, snowshoe(r, 0.5), strike(r, "ice", 640 * 1.18 ** i, 0.2, 0.6, 0.8), mix(strike(r, "ice", 420 * 1.18 ** i, 0.2, 0.6, 0.8), glass_star(r, 880 * 1.18 ** i) * 0.5))
    return room(r, mix(*[at(one(i), 0.075 * i) * (0.7 + 0.12 * i) for i in range(3)]), "tight")


@each("passive_belt_lend", 0.36, "soft", 1, (1,))
def belt_lend(r, form):
    return room(r, mix(*[at(strike(r, "ice", f, 0.25, 0.4, 0.9), 0.08 * i) for i, f in enumerate((880, 740, 587))], whoosh(r, 0.3, 300, 900, 0.4) * 0.6), "tight")


@each("fall", 1.65, "land", 1, (1,))
def fall(r, form):
    # She freezes up to 0.42 s and goes over whole, on the floor at 1.14 s. The icicles break off her
    # from 1.07 to 1.5 s, and a shoot is up by the end.
    icicles = mix(*[at(strike(r, "ice", 1500 * 1.13 ** i, 0.16, 0.9, 0.5) * 0.5, 1.09 + 0.08 * i) for i in range(6)])
    tip = mix(creak(r, 0.5, 60, 170) * 0.7, whoosh(r, 0.52, 120, 620, 0.85) * 0.7)
    return room(r, mix(creak(r, 0.4, 90, 210), at(tip, 0.6), at(mix(slab(r, 180, 1.6), thud(0.42, 110, 38, 0.12)), 1.14) * 1.1, icicles, at(petal(r, 830, 0.16), 1.44) * 0.6), "cave", 0.2)


@each("death", 1.00, "land", 1, (1,))
def death(r, form):
    # The cracks run over her until 0.42 s, and the voice in the wind goes down and out.
    d = 1.0
    return room(r, mix(wind_voice(r, d, 185.0, [(0, 0), (0.2, 1), (d, 0)], 1.2), at(ice_crack(r, 0.36, 900, 1.0, 12), 0.03) * 0.6), "cave", 0.24)
