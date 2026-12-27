"""Edge Of The Map, Meridian's Flagship skin: pen on paper, pages turning, and
a sea monster's call. A sketch, then a chart, then the thing past its edge.

A plain name is the first form's, _2 and _3 the later ones; Prime Meridian
comes at level 6, so its plain name is the second form's."""
from kits.skins._signals import *

each = forms("meridian_edge_of_the_map")
DEEP = {1: 190.0, 2: 125.0, 3: 88.0}


def post(r, size=1.0):
    """The staff put down on a table covered in paper."""
    return mix(strike(r, "wood", 180 / size, 0.3, 0.8, 2.0), thump(0.22, 155 / size, 60, 0.055), bp(white(r, 0.06), 500, 3800) * decay(0.06, 0.014, 0.001) * 1.2)


def waves(r, d, amp=None):
    """Drawn water, moving."""
    x = sweep_filter(pink(r, d), 500 + 500 * slow(r, d, 3, 0.0, 1.0), 0.8) * 1.4
    return x * (line(d, *amp) if amp else bell(d, 0.5, 1.2))


@each("attack", "attack", 2)
def attack(r, form):
    # One stroke of the pen, driven in like a stamp.
    return cut(room(r, mix(quill(r, 0.13, 1) * 1.6, at(post(r, 0.75 + 0.12 * form), 0.03), at(page(r, 0.16, 0.8), 0.05) * 0.5, at(drip(r, r.uniform(500, 800)), 0.12) * 0.25 * form), "tight"), 0.4, 0.12)


@each("q", "cast", 1, (1, 3))
def draw_route(r, form):
    # A dashed line written across the deck, signed at 0.34 s.
    dash = quill(r, 0.34, 7) * 1.3
    under = monster(r, 0.6, DEEP[form], [(0, 0), (0.2, 0.8), (0.6, 0)]) * (0.15 + 0.2 * form)
    return cut(room(r, mix(dash, whoosh(r, 0.3, 250, 1100, 0.6) * 0.5, at(post(r, 0.9 + 0.1 * form), 0.34), at(quill(r, 0.16, 2), 0.4) * 0.6, at(under, 0.2), at(page(r, 0.28), 0.42) * 0.6), "deck"), 0.95, 0.25)


@each("passive_route_toll", "soft", 2, (1,))
def toll(r, form):
    # A small X where they crossed the line.
    return room(r, mix(quill(r, 0.14, 2), at(post(r, 0.6), 0.12) * 0.6, at(drip(r, r.uniform(500, 700)), 0.18) * 0.5), "tight")


@each("w", "cast", 1, (1, 3))
def waypoint(r, form):
    # The staff goes down at 0.03 s and the page turns to where they are going.
    marks = mix(*[at(mix(drip(r, 460 * 1.12 ** i), strike(r, "wood", 700, 0.03, 0.7, 0.4) * 0.4), 0.27 + 0.09 * i) * 0.6 for i in range(2 + form)])
    return cut(room(r, mix(at(post(r, 1.05), 0.025) * 1.1, at(page(r, 0.34, 1.2), 0.05) * 1.2, marks, at(waves(r, 0.7), 0.15) * 0.25 * form), "deck"), 0.9, 0.25)


@each("w_land", "land", 1, (1, 3))
def waypoint_land(r, form):
    # The page slams open under them.
    leaves = mix(*[at(page(r, 0.22, 1.4), 0.02 + 0.07 * i) * (0.9 - 0.2 * i) for i in range(form + 1)])
    return cut(room(r, mix(boom(r, 0.7, 118, 42, 0.17), post(r, 1.4) * 1.1, leaves, at(waves(r, 0.6, [(0, 1), (0.6, 0)]), 0.02) * 0.35 * form), "hangar", 0.15), 0.8 + 0.06 * form, 0.3)


@each("e", "cast", 1, (1, 3))
def fence(r, form):
    # A border ruled across the page; at 0.25 s it stands up, and something leans on the far side.
    rule = quill(r, 0.25, 2) * 1.2
    posts = mix(*[at(post(r, 1.0 + 0.08 * i), 0.24 + 0.035 * i) * 0.6 for i in range(4)])
    call = monster(r, 0.75, DEEP[form] * 0.9, [(0, 0), (0.1, 1), (0.75, 0)]) * (0.3 + 0.25 * form)
    return cut(room(r, mix(whoosh(r, 0.18, 200, 800, 0.6) * 0.7, rule, posts, at(page(r, 0.26, 1.3), 0.22), at(call, 0.27), at(groan(r, 0.4, 85, 0.4, None, (330, 740, 1500)), 0.27) * 0.3), "deck"), 1.05, 0.3)


@each("r", "ult", 1, (2, 3))
def prime_meridian(r, form):
    # The great line is inked faster and faster, strikes at 0.5 s, and what lives past the edge calls back.
    ink = quill(r, 0.48, 11, [(0, 0.5), (0.48, 1.3)])
    d = 1.5 if form == 2 else 1.75
    call = mix(monster(r, d, DEEP[form], [(0, 0), (0.12, 1), (0.7, 0.8), (d, 0)]) * 1.2, at(monster(r, d * 0.7, DEEP[form] * 1.5), 0.25) * (0.3 if form == 2 else 0.6))
    hit = mix(boom(r, 1.0, 112, 36, 0.24) * 1.1, post(r, 1.6), page(r, 0.4, 1.8) * 1.1, call, waves(r, d, [(0, 1), (d, 0)]) * 0.5)
    leaves = mix(*[at(page(r, 0.2, 1.0), 0.09 * i) * 0.5 for i in range(4)])
    return cut(room(r, mix(at(post(r, 1.0), 0.05) * 0.4, ink, leaves, at(hit, 0.5) * 1.2), "hangar", 0.18), d + 0.5, 0.6)


@each("fall", "land", 1, (1,))
def fall(r, form):
    # The pen snaps (0.2 s) and its ink runs; knees by 1.0 s, flat at 1.17 s, and one blank page
    # flutters down and settles at 1.5 s.
    snap = mix(strike(r, "wood", 420, 0.12, 1.0, 1.2), smack(r, 0.03, 900, 7000, 0.005), strike(r, "steel", 1500, 0.15, 0.8, 0.1) * 0.4)
    drops = mix(*[at(drip(r, r.uniform(380, 900)), 0.26 + t) * 0.5 for t in np.cumsum(0.07 * 1.09 ** np.arange(12))])
    call = monster(r, 0.9, DEEP[form], [(0, 0.6), (0.35, 0.8), (0.9, 0)]) * 0.45
    knees = mix(thump(0.25, 135, 60, 0.06), cloth(r, 0.2, 1.0) * 0.6)
    body = mix(thump(0.42, 122, 46, 0.12) * 1.3, strike(r, "plate", 165, 0.5, 0.6, 0.5) * 0.8, cloth(r, 0.25, 1.0) * 0.5)
    flutter = scatter(r, 0.6, 9, lambda q: page(q, 0.13, 0.9), [(0, 0.3), (0.6, 0.6)], 0.5)[:n_of(0.6)] * 0.45
    return cut(room(r, mix(at(snap, 0.18) * 0.9, drops, at(waves(r, 1.1, [(0, 0.2), (0.7, 1), (1.1, 0)]), 0.25) * 0.35, at(call, 0.1), at(knees, 0.95) * 0.7, at(body, 1.16) * 1.3, at(flutter, 0.88), at(page(r, 0.26, 1.2), 1.27) * 0.8), "deck"), 1.8, 0.2)
