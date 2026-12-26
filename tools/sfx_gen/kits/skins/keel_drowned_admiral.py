"""Drowned Admiral (Keel): a creaking hull, deep water, and a ship's bell on the ultimate."""
from build import sound
from kits.keel import anchor
from kits.skins._sea import *
from studio import *

BELL = 311.1  # The drowned ship's own bell, lower than the Steadfast's, and only on the ultimate.


def creak(r, d, a=42, b=70, amp=None):
    """Wet timber taking a load."""
    return groan(r, d, glide(d, a, b), 0.8, amp or [(0, 0), (d * 0.3, 1), (d, 0)], (210, 470, 980))


def sucker(r, f=420.0):
    """One sucker letting go."""
    return mix(bloop(r, f, 0.05, 1.8), smack(r, 0.025, 500, 3500, 0.004) * 0.5)


def slither(r, d, amp=None):
    """Wet rope over wood."""
    return bp(pink(r, d), 250, 1700) * slow(r, d, 22, 0.15, 1.0) * (line(d, *amp) if amp else bell(d, 0.5, 1.0)) * 1.8


@sound("skins/keel_drowned_admiral_attack", "attack", 3)
def attack(r):
    swing = whoosh(r, 0.2, 130, 560, 0.8, 1.0) * 0.7
    hit = mix(under(anchor(r, 0.72, 0.4, 0.2), 1800) * 0.7, thump(0.35, 145, 48, 0.1) * 1.1, splash(r, 0.32, 0.9) * 0.55)
    return room(r, mix(swing, at(hit, 0.035)), "deck")


@sound("skins/keel_drowned_admiral_q")
def tentacle(r):
    # It shoots out wet (0 to 0.4 s, the pull's delay), slaps round them, and hauls twice with the hull creaking.
    fly = mix(whoosh(r, 0.42, 220, 1100, 0.35) * 0.7, slither(r, 0.4, [(0, 0.5), (0.3, 1), (0.4, 0.3)]) * 0.8)
    grab = mix(smack(r, 0.09, 300, 3000, 0.02), thump(0.28, 130, 55, 0.08) * 1.1, splash(r, 0.35, 0.8) * 0.5, *[at(sucker(r, r.uniform(300, 620)), 0.03 + 0.035 * i) * 0.6 for i in range(5)])
    haul = lambda: mix(creak(r, 0.3, 46, 86, [(0, 0), (0.05, 1), (0.3, 0)]) * 0.9, slither(r, 0.28) * 0.4)
    return room(r, mix(splash(r, 0.3, 0.7) * 0.5, fly, at(grab, 0.39), at(haul(), 0.47), at(haul(), 0.76)), "deck")


@sound("skins/keel_drowned_admiral_w")
def shell(r):
    # A leap through water, then the two halves of the shell grind shut at 0.24 s.
    halves = mix(strike(r, "stone", 210, 0.3, 0.7, 2.4), strike(r, "wood", 160, 0.4, 0.7, 3.0) * 0.9, thump(0.3, 150, 58, 0.08), smack(r, 0.05, 500, 4500, 0.01) * 0.7)
    ribs = scatter(r, 0.2, 46, lambda q: strike(q, "stone", q.uniform(500, 1100), 0.05, 0.8, 1.2), [(0, 0.4), (0.2, 1)])[:n_of(0.24)]
    after = mix(under(wash(r, 0.7, None, 160, 700, 0.25), 600) * 0.9, bubbles(r, 0.6, 14, 420, [(0, 1), (0.6, 0.2)]) * 0.7)
    return room(r, mix(splash(r, 0.4, 0.9) * 0.6, whoosh(r, 0.3, 150, 700, 0.6) * 0.6, at(ribs, 0.06) * 0.7, at(halves, 0.23) * 1.2, at(after, 0.27)), "deck")


@sound("skins/keel_drowned_admiral_e")
def cast_anchor(r):
    # The swing, the old hull groaning, and the anchor coming down through the air.
    sweep = whoosh(r, 0.32, 110, 600, 0.5, 0.9, 0.8)
    fall = whoosh(r, 0.6, 200, 720, 0.93, 1.6, 0.7) * line(0.6, (0, 0), (0.35, 0.2), (0.6, 1))
    return room(r, mix(sweep, creak(r, 0.6, 38, 92, [(0, 0.2), (0.4, 1), (0.6, 0.3)]) * 0.9, slither(r, 0.4) * 0.4, at(fall, 0.05) * 0.8), "deck")


@sound("skins/keel_drowned_admiral_e_land", "land")
def lands(r):
    # A splash as big as a depth charge; then barnacles crackle over the floor.
    hit = mix(boom(r, 1.0, 105, 34, 0.24) * 1.1, under(anchor(r, 1.15, 1.6, 0.6), 1500) * 0.6, splash(r, 1.0, 1.7) * 1.1)
    crust = scatter(r, 0.55, [(0, 95), (0.55, 14)], lambda q: strike(q, "stone", q.uniform(700, 2300), 0.045, 0.9, 1.0), [(0, 1), (0.55, 0.3)])
    return room(r, mix(hit, at(crust, 0.07) * 0.45, at(wash(r, 0.9, None, 260, 1500, 0.2), 0.05) * 0.5), "hangar", 0.18)


@sound("skins/keel_drowned_admiral_r", "ult")
def ghost_ship(r):
    # The bell at 0.17 s; the ship heaves up out of the water under them, creaks along its whole length, and the bell answers.
    toll = mix(strike(r, "bell", BELL, 2.6, 0.4, 0.9, 0.002), strike(r, "bell", BELL / 2, 2.6, 0.3, 0.9, 0.002) * 0.7)
    rise = mix(wash(r, 1.1, [(0, 0), (0.35, 1), (1.1, 0)], 150, 1700, 0.4), at(splash(r, 0.9, 1.6), 0.3) * 0.6, boom(r, 1.2, 80, 36, 0.35) * 0.6)
    timber = mix(creak(r, 0.8, 34, 60), at(creak(r, 0.6, 58, 40), 0.55) * 0.8, at(creak(r, 0.7, 30, 48), 1.05) * 0.6)
    crew = under(voice(r, 1.9, (155.6, 233.1), "oo", None, [(0, 0), (0.5, 1), (1.2, 0.7), (1.9, 0)]), 1400)
    return cut(room(r, mix(at(toll, 0.15) * 0.95, at(rise, 0.1) * 0.9, at(timber, 0.25) * 0.9, at(crew, 0.35) * 0.6, at(strike(r, "bell", BELL, 1.6, 0.35, 0.8, 0.002), 1.05) * 0.5), "hangar", 0.24), 2.95, 0.6)


@sound("skins/keel_drowned_admiral_passive_escort_aura", "soft")
def escort(r):
    return room(r, mix(slither(r, 0.35, [(0, 1), (0.35, 0)]) * 0.7, bubbles(r, 0.5, 18, 480, [(0, 1), (0.5, 0.2)]), creak(r, 0.4, 60, 88) * 0.5, thump(0.2, 160, 75, 0.05) * 0.6), "deck")


@sound("skins/keel_drowned_admiral_fall", "land")
def fall(r):
    # The water leaves the coat; what is left of the anchor lands at 1.04 s in it.
    down = mix(under(anchor(r, 1.0, 1.4, 0.6), 2200), thump(0.5, 120, 44, 0.13), splash(r, 0.8, 1.5) * 0.8)
    return room(r, mix(pour(r, 1.05, [(0, 0.2), (0.4, 1), (1.05, 0.5)], 430) * 0.6, at(creak(r, 0.6, 70, 34), 0.3) * 0.6, at(down, 1.04) * 1.1, at(pour(r, 0.6, [(0, 1), (0.6, 0)], 520), 1.15) * 0.4), "deck")


@sound("skins/keel_drowned_admiral_death")
def ends(r):
    # A long breath bubbling out, and then a few small quick feet: the crab.
    d = 1.0
    breath = under(voice(r, d, (glide(d, 155.6, 98), glide(d, 116.5, 73.4)), "oh", "oo", [(0, 0), (0.05, 1), (0.6, 0.6), (d, 0)]), 1300)
    feet = mix(*[at(strike(r, "wood", r.uniform(1100, 1500), 0.04, 0.8, 0.8), 1.02 + 0.055 * i) * (0.5 - 0.04 * i) for i in range(8)])
    return room(r, mix(breath, bubbles(r, 0.95, [(0, 26), (0.95, 6)], 420) * 0.9, feet * 0.7), "deck", 0.2)


@sound("skins/keel_drowned_admiral_loop", "loop", 1, True)
def drips(r):
    # Water that never stops dripping, and the hull he no longer has.
    d = 7.2
    drop = scatter(r, d, 2.4, lambda q: bloop(q, q.uniform(700, 1500), 0.07, 1.2), None, 0.3)[:n_of(d)]
    return drop * 0.7 + lp(pink(r, d), 260) * slow(r, d, 0.8, 0.3, 0.9) * 0.9 + groan(r, d, np.full(n_of(d), 24.0), 0.8, [(0, 1), (d, 1)], (170, 380, 800)) * slow(r, d, 0.6, 0.0, 0.35)
