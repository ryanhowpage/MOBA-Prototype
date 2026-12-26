"""World Anchor, Hawser's Flagship skin: a dock hand's hook on its chain, then
chains that rise by themselves out of deep water, then the anchor that holds
the stars. Everything she throws runs through a winch."""
from kits.skins._harbor import *
from studio import *

NAME = "skins/hawser_world_anchor_"
each = forms_of(NAME)
SIZE = {1: 0.75, 2: 1.05, 3: 1.4}
NOTES = {1: [], 2: [1046.5, 1318.5], 3: [784.0, 987.8, 1174.7, 1568.0]}


def iron(r, form, d=0.4):
    """A hook, an anchor, the anchor."""
    s = SIZE[form]
    return mix(strike(r, "iron", 285 / s, d, 0.9, 0.4), strike(r, "iron", 640 / s, d, 0.9, 0.25) * 0.5, thump(0.3, 155 / s, 48, 0.08), smack(r, 0.05, 600, 5500, 0.008) * 0.7)


def sky(r, form, gap=0.05, d=0.6):
    return stars(r, NOTES[form], gap, d) if NOTES[form] else np.zeros(10)


def run(r, form, d, amp=None):
    """Chain leaving the winch: quick and light, then slow and very heavy."""
    s = SIZE[form]
    return mix(winch(r, d, 62 / s, 1700 / s, 1.2 * s, amp), under(wash(r, d, None, 120, 600, 0.4), 700) * (0, 0, 0.5, 0.7)[form])


@each("attack", "attack", 3)
def attack(r, form):
    swing = mix(whoosh(r, 0.13, 220 / SIZE[form], 1100 / SIZE[form], 0.85, 1.6) * 0.7, chain(r, 0.14, 70, 1900 / SIZE[form], SIZE[form]) * 0.6)
    return cut(room(r, mix(swing, at(iron(r, form, 0.28), 0.05), at(sky(r, form, 0.02, 0.25), 0.06) * 0.3), "deck"), 0.42, 0.1)


@each("q")
def round_turn(r, form):
    # The whole chain comes round and its end snaps straight at 0.16 s.
    snap = mix(iron(r, form, 0.35), smack(r, 0.08, 500, 6500, 0.014) * 1.2, thump(0.35, 170 / SIZE[form], 46, 0.09))
    return cut(room(r, mix(whoosh(r, 0.24, 190 / SIZE[form], 1300 / SIZE[form], 0.75, 1.5) * 1.1, run(r, form, 0.3, [(0, 0.5), (0.16, 1), (0.3, 0.2)]), at(snap, 0.16), at(run(r, form, 0.3, [(0, 0.8), (0.3, 0)]), 0.24) * 0.5, at(sky(r, form), 0.17) * 0.5), "hangar", 0.14), 0.85, 0.22)


@each("w")
def pays_out(r, form):
    # The hook goes over the side and the chain follows it.
    return cut(room(r, mix(iron(r, form, 0.18) * 0.5, whoosh(r, 0.45, 260 / SIZE[form], 1200 / SIZE[form], 0.3, 1.5, 0.6), at(run(r, form, 0.5, [(0, 0.4), (0.15, 1), (0.5, 0)]), 0.03) * 1.2, at(sky(r, form, 0.08, 0.5), 0.08) * 0.35), "deck"), 0.75, 0.18)


@each("w_impact", "hit", 2)
def bites(r, form):
    # It bites, and the chain comes up taut.
    taut = mix(hull(r, 0.35, 90, 190, [(0, 1), (0.35, 0)], 1 / SIZE[form]), strike(r, "steel", 230 / SIZE[form], 0.4, 0.8, 0.3) * 0.5)
    return cut(room(r, mix(iron(r, form, 0.4), at(taut, 0.05) * 0.8, at(chain(r, 0.2, 60, 1600, 1.4, [(0, 1), (0.2, 0)]), 0.04) * 0.5), "deck"), 0.55, 0.15)


@each("e")
def drops_anchor(r, form):
    # Driven into the deck at 0.08 s; the chain is thrown round it and she leans back.
    set_ = mix(iron(r, form, 0.7) * 1.1, strike(r, "iron", 105 / SIZE[form] ** 0.5, 0.8, 0.8, 0.6) * 0.7, rubble(r, 0.3, 420) * 0.4, splash(r, 0.5, 1.2) * (0, 0, 0.4, 0.6)[form])
    turns = mix(*[at(run(r, form, 0.12), 0.18 + 0.12 * i) * 0.8 for i in range(3)])
    return cut(room(r, mix(whoosh(r, 0.09, 180, 700, 0.85) * 0.6, at(set_, 0.075), turns, at(hull(r, 0.55, 44, 72, None, SIZE[form]), 0.4) * 0.8, at(sky(r, form, 0.07), 0.3) * 0.4), "deck"), 1.1, 0.25)


@each("r", "ult", 1, (2, 3))
def the_world_turns(r, form):
    # Chains wheel round her faster and faster; at 0.5 s she throws her weight over and the sea floor comes with it.
    wheel = mix(*[at(mix(whoosh(r, w, 150, 800 + 160 * i, 0.55, 1.4), chain(r, w, 55, 1500, 1.5) * 0.6), t) * (0.6 + 0.12 * i) for i, (t, w) in enumerate(((0.0, 0.22), (0.14, 0.19), (0.26, 0.16), (0.36, 0.14)))])
    heave = mix(burst(r, 0.9, 95, 31, 0.26), iron(r, form, 0.9), whoosh(r, 0.55, 90, 800, 0.3) * 1.2, run(r, form, 0.7, [(0, 1), (0.7, 0)]), hull(r, 0.6, 42, 110, [(0, 1), (0.4, 0.8), (0.6, 0)], 1.4))
    return cut(room(r, mix(wheel, at(heave, 0.48), at(under(wash(r, 1.0, None, 90, 700, 0.3), 800), 0.5) * 0.9, at(stars(r, NOTES[form] + [2093.0], 0.09, 0.9), 0.62) * (0.4 if form == 2 else 0.7)), "hangar", 0.18), 1.75, 0.4)


@each("r_impact", "hit", 2, (2, 3))
def flung(r, form):
    return cut(room(r, mix(thump(0.42, 135 / SIZE[form], 40, 0.12) * 1.2, iron(r, form, 0.4) * 0.7, strike(r, "plate", 165, 0.4, 0.6, 0.5) * 0.7, at(chain(r, 0.25, 50, 1500, 1.6, [(0, 1), (0.25, 0)]), 0.05) * 0.6), "deck"), 0.55, 0.15)


@each("passive_tip", "soft", 2)
def tip(r, form):
    return cut(room(r, mix(iron(r, form, 0.3), at(sky(r, form, 0.02, 0.3), 0.01) * 0.5, strike(r, "steel", 980 / SIZE[form], 0.2, 0.9, 0.15) * 0.3), "tight"), 0.38, 0.1)


@each("fall", "land")
def slack(r, form):
    # Knees at 0.43 s, dragged from 0.54 to 0.85 s, the chain drops slack from 0.91 to 1.2 s, and she lies down at 1.57 s.
    s = SIZE[form]
    knees = mix(strike(r, "plate", 230, 0.3, 0.6, 0.4), thump(0.3, 135, 50, 0.08))
    drag = mix(whoosh(r, 0.34, 200, 700, 0.4) * 0.7, bp(pink(r, 0.34), 500, 2600) * slow(r, 0.34, 34, 0.3, 1.0) * bell(0.34, 0.4, 1.0), iron(r, form, 0.25) * 0.3)
    down = mix(strike(r, "plate", 185, 0.4, 0.5, 0.4), thump(0.4, 125, 44, 0.11), cloth(r, 0.3, 1.0))
    drop = mix(chain(r, 0.36, [(0, 80 / s), (0.36, 25)], 1600 / s, 1.4 * s, [(0, 0.6), (0.15, 1), (0.36, 0.4)]), at(iron(r, form, 0.6), 0.27) * 0.7)
    return cut(room(r, mix(hull(r, 0.8, 90, 45, None, s) * 0.5, at(knees, 0.43) * 0.8, at(drag, 0.53) * 0.8, at(drop, 0.91) * 1.1, at(down, 1.55), at(sky(r, form, 0.1, 0.45), 1.6) * 0.35), "deck"), 2.1, 0.4)
