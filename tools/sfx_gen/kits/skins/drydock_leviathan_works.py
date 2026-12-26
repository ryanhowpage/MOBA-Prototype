"""Leviathan Works, Drydock's Flagship skin: a shipyard crane, a drowned hull
with the sea still in it, and the whale the yard was built around. Plates
groan, the yard's bell rings, and from the second form on something sings back."""
from kits.skins._harbor import *
from studio import *

NAME = "skins/drydock_leviathan_works_"
each = forms_of(NAME)
SIZE = {1: 0.8, 2: 1.05, 3: 1.4}


def song(r, form, d, notes, amp=None):
    """Nothing yet, then heard through the hull, then right here."""
    if form == 1:
        return np.zeros(n_of(d))
    x = whale(r, d, notes, amp, 0.6 if form == 2 else 1.2)
    return lp(x, 520) * 0.8 if form == 2 else x * 1.1


def seat(r, form, f=140):
    """A slab of ship set down."""
    return mix(clang(r, f / SIZE[form], 0.7, 0.7), splash(r, 0.5, SIZE[form]) * (0.0, 0.0, 0.5, 0.75)[form])


@each("attack", "attack", 3)
def attack(r, form):
    d = (0, 0.12, 0.13, 0.15)[form]
    return cut(room(r, mix(hull(r, d, 80, 140) * 0.4, whoosh(r, d, 120, 560, 0.8) * 0.6, at(clang(r, 190 / SIZE[form], 0.32, 0.3), 0.035), at(splash(r, 0.28, 0.9), 0.04) * (0, 0, 0.45, 0.6)[form],
                       at(song(r, form, 0.3, [180, 240, 150]), 0.03) * 0.35), "deck"), 0.44, 0.1)


@each("q")
def launch(r, form):
    # A rivet as long as an arm, then a harpoon with water behind it, then the whale's own breath.
    shot = mix(smack(r, 0.08, 300, 5200, 0.017), thump(0.35, 195 / SIZE[form], 48, 0.09) * 1.2, strike(r, "iron", 300 / SIZE[form], 0.4, 0.9, 0.35) * 0.7)
    out = mix(whoosh(r, 0.42, 320, 1500, 0.2) * 0.6, winch(r, 0.32, 60, 1900, 1.0, [(0, 1), (0.32, 0.2)]) * 0.5) if form < 3 else mix(gas(r, 0.45, 1300, 0.7, [(0, 1), (0.45, 0)]) * 0.9, wash(r, 0.45, None, 300, 1900, 0.2) * 0.6)
    return cut(room(r, mix(hull(r, 0.1, 90, 150) * 0.4, at(shot, 0.03), at(out, 0.05), at(splash(r, 0.4, 0.9), 0.05) * (0, 0, 0.5, 0.6)[form], at(song(r, form, 0.55, [150, 300, 220]), 0.04) * 0.6), "deck"), 0.85, 0.2)


@each("q_impact", "hit", 2)
def launch_hit(r, form):
    return cut(room(r, mix(clang(r, 230 / SIZE[form], 0.45, 0.45), strike(r, "plate", 330, 0.3, 0.9, 0.4) * 0.5, at(splash(r, 0.4, SIZE[form]), 0.01) * (0.1, 0.1, 0.55, 0.75)[form]), "deck"), 0.55, 0.15)


@each("w")
def ribs(r, form):
    # A ship's ribs stand up one after another and the plates close over them at 0.4 s.
    row = mix(*[at(strike(r, "wood" if form == 1 else "iron", (260 - 34 * form) * 1.1 ** i, 0.28, 0.8, 1.2 if form == 1 else 0.4), 0.06 * i) * (0.45 + 0.06 * i) for i in range(6)])
    return cut(room(r, mix(hull(r, 0.45, 48, 110, [(0, 0.3), (0.38, 1), (0.45, 0)], SIZE[form]) * 0.9, row, at(seat(r, form, 135), 0.4) * 1.1, at(pour(r, 0.5), 0.45) * (0, 0, 0.4, 0.5)[form], at(song(r, form, 0.6, [110, 165, 124]), 0.25) * 0.5), "deck", 0.18), 1.1, 0.25)


@each("e")
def haul_out(r, form):
    # The hook goes out and the whole yard is dragged after it down the slip.
    drag = mix(hull(r, 0.4, 60, 135, [(0, 0.3), (0.3, 1), (0.4, 0)], SIZE[form]), winch(r, 0.4, 70 - 10 * form, 1500 / SIZE[form], 1.5) * 0.7)
    slip = whoosh(r, 0.45, 110, 620, 0.75, 0.9, 0.8) if form == 1 else mix(whoosh(r, 0.45, 90, 520, 0.75, 0.9, 0.8), wash(r, 0.5, None, 240, 1700, 0.7) * 0.7)
    return cut(room(r, mix(clang(r, 260 / SIZE[form], 0.2, 0.2) * 0.6, at(drag, 0.04), slip, at(song(r, form, 0.4, [130, 260]), 0.05) * 0.5), "deck"), 0.68, 0.15)


@each("e_land", "land")
def jaws(r, form):
    # The clamps, then the jaw, come shut round everyone.
    teeth = mix(*[at(strike(r, "iron", 230 / SIZE[form] * r.uniform(0.85, 1.25), 0.4, 0.95, 0.3), 0.007 * i) * 0.4 for i in range(6)])
    return cut(room(r, mix(teeth, thump(0.5, 135 / SIZE[form], 40, 0.13) * 1.2, smack(r, 0.07, 600, 6000, 0.012), at(clang(r, 330 / SIZE[form], 0.3, 0.25), 0.1) * 0.6, at(splash(r, 0.6, SIZE[form]), 0.02) * (0.1, 0.1, 0.7, 0.9)[form]), "deck", 0.2), 0.95, 0.25)


@each("r", "ult", 1, (2, 3))
def dock_floods(r, form):
    # The gates open, the basin fills, the ring stands at 0.5 s, and the bell and the whale answer each other.
    fill = mix(wash(r, 0.7, [(0, 0.3), (0.5, 1), (0.7, 0)], 200, 1800, 0.7), hull(r, 0.55, 40, 90, [(0, 0.2), (0.5, 1), (0.55, 0)], 1.3))
    up = mix(seat(r, form, 98), burst(r, 0.9, 98, 33, 0.24), splash(r, 0.8, 1.4) * 0.7)
    bell_ = mix(ship_bell(r, 294 if form == 2 else 220, 1.4), at(ship_bell(r, 294 if form == 2 else 220, 1.2), 0.42) * 0.7)
    sing = song(r, form, 1.25, [98, 196, 147, 220, 130] if form == 2 else [73, 147, 98, 196, 87])
    return cut(room(r, mix(clang(r, 150, 0.3, 0.3) * 0.5, fill, at(up, 0.5) * 1.1, at(bell_, 0.58) * 0.5, at(sing, 0.6) * (0.9 if form == 2 else 1.3)), "hangar", 0.2), 2.05, 0.45)


@each("fall", "land")
def settles(r, form):
    # The dock drains until 0.94 s. One knee goes down at 0.46 s, the other at 0.86 s, and the hull rests at 1.25 s
    # with the yard's bell swinging slower and slower. The big one sings once, going down.
    drain = pour(r, 0.95, [(0, 1), (0.6, 0.7), (0.95, 0)], 420) * (0.3, 0.3, 0.7, 0.9)[form]
    knee = lambda f: mix(clang(r, f / SIZE[form] ** 0.5, 0.35, 0.4), splash(r, 0.3, 0.9) * 0.5)
    down = mix(clang(r, 95 / SIZE[form] ** 0.5, 0.8, 0.9), thump(0.6, 118, 38, 0.15), at(rubble(r, 0.45, 400, None, "plate"), 0.04) * 0.5)
    swing = mix(*[at(ship_bell(r, 294, 0.5, 0.3), t) * g for t, g in ((0.5, 0.22), (0.78, 0.18), (1.12, 0.14), (1.54, 0.12))])
    sing = song(r, form, 1.0, [165, 123, 82])
    return cut(room(r, mix(hull(r, 1.25, 78, 38, [(0, 0), (0.3, 0.8), (1.15, 1), (1.25, 0)], SIZE[form]) * 0.7, drain, at(knee(170), 0.46) * 0.55, at(knee(140), 0.86) * 0.65, swing, at(sing, 0.25) * 0.7, at(down, 1.25) * 1.2), "deck", 0.2), 2.05, 0.4)
