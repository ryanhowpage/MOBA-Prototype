"""Iron Tide, Ferrite's Flagship skin: a harbor statue whose rust creaks, then
black filings that climb it hissing, then a sea lord of liquid iron with the
harbor's foghorn in his chest."""
from kits.skins._harbor import *
from studio import *

NAME = "skins/ferrite_iron_tide_"
each = forms_of(NAME)


def body(r, form, d=0.45):
    """What he hits with: hollow bronze and rust, bronze full of sand, a wave of iron."""
    if form == 1:
        return mix(strike(r, "bell", 128, d, 0.6, 0.10, 0.01), strike(r, "plate", 205, d, 0.8, 0.45) * 0.8, thump(0.3, 140, 50, 0.08), smack(r, 0.04, 400, 4000, 0.008) * 0.6)
    if form == 2:
        return mix(strike(r, "iron", 150, d, 0.75, 0.3), thump(0.34, 125, 45, 0.1) * 1.1, filings(r, min(d, 0.3), [(0, 1), (min(d, 0.3), 0)]) * 0.7)
    return mix(strike(r, "iron", 92, d, 0.75, 0.5), thump(0.42, 108, 36, 0.13) * 1.3, under(splash(r, d, 1.5), 1500) * 0.8, filings(r, min(d, 0.3), [(0, 0.8), (min(d, 0.3), 0)], 90, 3600) * 0.5)


def rust(r, d, amp=None):
    """Old joints that have not moved in a hundred years."""
    return groan(r, d, glide(d, 95, 150), 1.3, amp or [(0, 0), (d * 0.3, 1), (d, 0)], (520, 1180, 2300))


def flow(r, form, d, amp=None):
    """What moves under the skin: rust, sand, then liquid metal."""
    amp = amp or [(0, 0), (d * 0.35, 1), (d, 0)]
    if form == 1:
        return mix(rust(r, d, amp), filings(r, d, amp, 40, 4200) * 0.3)
    if form == 2:
        return mix(filings(r, d, amp) * 1.2, rust(r, d, amp) * 0.35)
    return mix(wash(r, d, amp, 130, 900, 0.5) * 1.1, filings(r, d, amp, 90, 3600) * 0.6)


@each("attack", "attack", 3)
def attack(r, form):
    # The trident's butt or its tines: a dull ring under the blow.
    return cut(room(r, mix(whoosh(r, 0.15, 110, 520, 0.8) * 0.6, at(body(r, form, 0.32), 0.035), at(strike(r, "steel", 520 - 90 * form, 0.25, 0.8, 0.12), 0.035) * 0.3), "deck"), 0.43, 0.1)


@each("q")
def cast_iron(r, form):
    # Torn off his own chest and gone at 0.1 s.
    fly = whoosh(r, 0.5, 170 - 25 * form, 950 - 130 * form, 0.25, 1.2, 0.7)
    return cut(room(r, mix(rust(r, 0.12) * 0.6, body(r, form, 0.25) * 0.6, at(fly, 0.09) * 1.1, at(flow(r, form, 0.5, [(0, 1), (0.5, 0)]), 0.08) * 0.7), "deck"), 0.72, 0.18)


@each("q_impact", "hit", 2)
def cast_iron_hit(r, form):
    return cut(room(r, mix(body(r, form, 0.45), at(filings(r, 0.35, [(0, 1), (0.35, 0)]), 0.03) * 0.4 * form ** 0.5), "deck"), 0.55, 0.15)


@each("w")
def tide_climbs(r, form):
    # It climbs him from the feet and sets with a knock at 0.35 s.
    lock = mix(body(r, form, 0.5) * 0.8, strike(r, "iron", 260 / form ** 0.5, 0.5, 0.6, 0.6) * 0.5)
    horn = foghorn(r, 0.75, 98) * 0.8 if form == 3 else np.zeros(10)
    return cut(room(r, mix(flow(r, form, 0.5, [(0, 0.2), (0.35, 1), (0.5, 0)]) * 1.2, at(lock, 0.34), at(flow(r, form, 0.6, [(0, 0.5), (0.6, 0)]), 0.4) * 0.5, at(horn, 0.15)), "deck"), 1.0, 0.25)


@each("e")
def rides_it(r, form):
    # Bronze feet dragged over the deck, then sand under them, then a wave that carries him.
    d = 0.75
    skid = (bp(white(r, d), 700, 3800) * 0.35 + bp(pink(r, d), 140, 620) * 1.2) * slow(r, d, 28, 0.3, 1.0) * line(d, (0, 0), (0.05, 1), (0.55, 0.7), (d, 0))
    return cut(room(r, mix(body(r, form, 0.25) * 0.6, skid * (1.0, 1.0, 0.6, 0.35)[form], flow(r, form, d) * 1.1, whoosh(r, 0.6, 110, 560, 0.4) * 0.6), "deck"), 0.85, 0.2)


@each("r", "ult", 1, (2, 3))
def low_tide(r, form):
    # Everything iron runs in toward him until 0.5 s.
    d = 0.6
    horn = foghorn(r, d, 74 if form == 3 else 98, [(0, 0), (0.45, 1), (d, 0)])
    return cut(room(r, mix(flow(r, form, d, [(0, 0.2), (0.5, 1.2), (d, 0)]) * 1.3, suck(r, 0.5, 110, 900, 1.6), hull(r, 0.5, 40, 95, [(0, 0.2), (0.45, 1), (0.5, 0)]) * 0.6, horn * (0.4 if form == 2 else 1.0)), "deck"), 0.75, 0.18)


@each("r_land", "ult_land", 1, (2, 3))
def high_tide(r, form):
    # And comes back out standing on end.
    spikes = mix(*[at(strike(r, "iron", 300 * 1.07 ** i * r.uniform(0.95, 1.05), 0.3, 0.9, 0.25), 0.015 * i) * (0.5 - 0.03 * i) for i in range(10)])
    horn = foghorn(r, 1.1, 73.4, [(0, 0), (0.12, 1), (0.6, 0.7), (1.1, 0)])
    return cut(room(r, mix(burst(r, 1.3, 90 - 8 * form, 28, 0.34) * 1.2, body(r, form, 1.0) * 1.1, spikes, at(flow(r, form, 1.0, [(0, 1), (1.0, 0)]), 0.05), at(horn, 0.04) * (0.0 if form == 2 else 0.9)), "hangar", 0.2), 1.6, 0.4)


@each("passive_repel", "soft")
def repel(r, form):
    return cut(room(r, mix(body(r, form, 0.2) * 0.5, filings(r, 0.25, [(0, 1), (0.25, 0)]) * 0.8, strike(r, "iron", 340 - 40 * form, 0.3, 0.6, 0.3) * 0.6), "deck"), 0.42, 0.12)


@each("fall", "land")
def melts(r, form):
    # He runs down into the pool from 0.21 to 1.09 s. What he carried rings as it stands clear at 0.85 s,
    # leans with a creak, and knocks once at 1.49 s.
    run = at(flow(r, form, 0.95, [(0, 0.3), (0.35, 1), (0.95, 0)]), 0.18)
    lumps = mix(*[at(body(r, form, 0.35), 0.25 + 0.2 * i) * (0.8 - 0.13 * i) for i in range(4)])
    fork = mix(strike(r, "steel", 294, 0.8, 0.6, 0.35), strike(r, "steel", 441, 0.7, 0.6, 0.3) * 0.5, strike(r, "iron", 180, 0.4, 0.8, 0.3) * 0.6)
    if form == 1:  # The statue's own arm, not a trident.
        fork = mix(body(r, 1, 0.5), strike(r, "bell", 392, 0.6, 0.6, 0.12, 0.01) * 0.6)
    horn = at(foghorn(r, 0.9, 82), 0.85) * 0.5 if form == 3 else np.zeros(10)
    knock = mix(body(r, form, 0.35), at(filings(r, 0.3, [(0, 1), (0.3, 0)]), 0.02) * 0.6)
    return cut(room(r, mix(rust(r, 0.4) * (1.1 if form == 1 else 0.6), run * (1.5 if form == 1 else 1.0), lumps * (0.7 if form == 1 else 1.0), at(fork, 0.85) * 0.7, at(rust(r, 0.4), 1.09) * 0.4, at(knock, 1.49) * 0.8, horn), "deck"), 2.0, 0.4)
