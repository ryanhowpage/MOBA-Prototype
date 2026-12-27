"""Sapper: a long hammer, taped charges with a chirping lamp, det cord and hard black-powder blasts."""
from build import sound
from studio import *

LAMP = 1480.0  # the chirp of a live charge, in every ability that sets one


def lamp(r, n=2, gap=0.09, f=LAMP):
    """A cheap piezo in a tin box: it clicks as it chirps."""
    one = lambda: mix(drive(tone(f, 0.045, "square"), 0.7) * decay(0.045, 0.02) * 0.4, bp(white(r, 0.012), 2500, 8000) * decay(0.012, 0.002, 0.0002) * 1.2)
    return mix(*[at(one(), i * gap) for i in range(n)])


def iron(r, f=170, d=0.5):
    """The hammer head on steel."""
    return mix(strike(r, "iron", f, d, 0.85, 0.5), strike(r, "plate", f * 2.9, d * 0.5, 0.9, 0.35) * 0.5,
               smack(r, 0.06, 600, 7500, 0.01), thump(0.28, 150, 52, 0.08) * 0.9)


def fuse(r, d, amp=None):
    """Det cord spitting as it burns."""
    spit = scatter(r, d, 130, lambda q: bp(white(q, 0.014), 2200, 9500) * decay(0.014, 0.003, 0.0002) * 2, None, 0.5)[:n_of(d)]
    return (spit * 0.55 + gas(r, d, 3800, 0.8) * 0.4) * line(d, *(amp or [(0, 1), (d * 0.6, 0.7), (d, 0)]))


def powder(r, size=1.0, d=1.2):
    """Black powder: a hard crack, a body that kicks, flame, then deck coming down."""
    crack = mix(smack(r, 0.1, 350, 8000, 0.016) * 1.1, smack(r, 0.05, 1500, 9500, 0.006) * 0.7)
    body = boom(r, d, 125 / size ** 0.4, 38 / size ** 0.4, 0.17 * size)
    return mix(crack, body * 1.1, at(ignite(r, 0.5 * size, 1.2 * size), 0.01) * 0.9,
               at(rubble(r, 0.7 * size + 0.2, 380, None, "plate") * 0.35, 0.09), at(rubble(r, 0.6 * size + 0.2, 300), 0.12) * 0.5)


@sound("attacks/sapper", "attack", 3)
def attack(r):
    swing = whoosh(r, 0.17, 160, 780, 0.8, 1.0) * 0.8
    return room(r, mix(swing, at(iron(r, 168 * r.uniform(0.96, 1.04), 0.4), 0.035)), "tight")


@sound("champions/sapper_q")
def shaped_charge(r):
    # The hammer comes down at 0.18 s and drives the charge into the deck; the lamp wakes.
    swing = whoosh(r, 0.2, 140, 720, 0.85, 1.0) * 0.7
    drive_in = mix(iron(r, 142, 0.6), rubble(r, 0.35, 500, None, "plate") * 0.35)
    return room(r, mix(swing, at(drive_in, 0.17), at(lamp(r, 3, 0.13), 0.42) * 0.8, at(fuse(r, 0.45), 0.38) * 0.35), "deck")


@sound("champions/sapper_passive_cone_blow", "land", 2)
def cone_blow(r):
    # A dish throws it all one way: the crack, then the fire tearing out ahead.
    out = mix(whoosh(r, 0.5, 260, 1900, 0.22, 0.7, 0.9) * 0.9, fire(r, 0.7, 1.4, [(0, 0), (0.04, 1), (0.25, 0.7), (0.7, 0)], 1.4))
    return room(r, mix(powder(r, 1.0), at(out, 0.02)), "deck")


@sound("champions/sapper_w")
def blast_jump(r):
    # A charge under his own boots, and he rides it (he lands at 0.35 s, its own sound).
    fly = mix(whoosh(r, 0.42, 320, 1300, 0.4) * 0.7, fire(r, 0.4, 0.8, [(0, 1), (0.4, 0)], 0.7) * 0.7, cloth(r, 0.35, 1.0) * 0.5)
    kick = mix(smack(r, 0.08, 450, 7000, 0.012), boom(r, 0.55, 165, 58, 0.09), ignite(r, 0.35, 0.8) * 0.9)
    return room(r, mix(kick, at(fly, 0.03)), "deck")


@sound("champions/sapper_passive_blast_jump_land", "land", 2)
def blast_jump_land(r):
    boots = mix(thump(0.35, 130, 44, 0.1), strike(r, "plate", 210, 0.35, 0.7, 0.4) * 0.6)
    return room(r, mix(boots, at(powder(r, 0.65, 0.8), 0.01) * 0.9), "deck")


@sound("champions/sapper_e")
def blast_mat(r):
    # Five panels of tire strip slap up one after the other, then the cable takes the load.
    slap = lambda i: mix(thump(0.16, 190 - 14 * i, 84, 0.04), lp(white(r, 0.09), 1700) * decay(0.09, 0.022) * 1.4, strike(r, "steel", 640 + 70 * i, 0.12, 0.6, 0.3) * 0.25)
    panels = mix(*[at(slap(i), 0.03 + 0.045 * i) for i in range(5)])
    load = mix(chain(r, 0.3, 40, 1500, 1.1) * 0.5, groan(r, 0.4, glide(0.4, 62, 48), 0.4, [(0, 0), (0.06, 1), (0.4, 0)]) * 0.45)
    return room(r, mix(cloth(r, 0.28, 1.2) * 0.9, panels, at(load, 0.24), at(lamp(r, 2), 0.42) * 0.6), "deck")


@sound("champions/sapper_passive_mat_blow", "land", 2)
def mat_blow(r):
    # Muffled by the mat for an instant, then it gives and the panels flap away.
    held = lp(boom(r, 0.5, 100, 45, 0.1), 500) * 0.9
    flaps = scatter(r, 0.6, 15, lambda q: lp(white(q, 0.05), 1500) * decay(0.05, 0.014) * 2.2, [(0, 1), (0.6, 0.2)], 0.3) * 0.5
    return room(r, mix(held, at(powder(r, 0.85, 1.0), 0.035), at(flaps, 0.12)), "deck")


@sound("champions/sapper_r", "ult")
def controlled_demolition(r):
    # Slapped on at 0.14 s, then the plunger rams down (0.29 to 0.48 s) over its ratchet.
    slap = mix(thump(0.25, 140, 55, 0.07), strike(r, "plate", 230, 0.35, 0.8, 0.45) * 0.8, smack(r, 0.05, 700, 6000, 0.009))
    ratchet = mix(*[at(strike(r, "steel", 900 + 60 * i, 0.09, 0.8, 0.25), 0.024 * i) * (0.5 + 0.06 * i) for i in range(8)])
    home = mix(iron(r, 118, 0.7), smack(r, 0.06, 500, 5000, 0.012))
    return room(r, mix(whoosh(r, 0.2, 180, 700, 0.6) * 0.6, at(slap, 0.13), at(ratchet, 0.28) * 0.7, at(home, 0.47), at(lamp(r, 3, 0.11), 0.6), at(fuse(r, 0.9), 0.52) * 0.7), "hangar", 0.16)


@sound("champions/sapper_passive_demo_plant", "soft")
def demo_plant(r):
    # Straps pulled tight, the cord catching.
    return room(r, mix(chain(r, 0.18, 50, 2100, 0.7) * 0.5, at(fuse(r, 0.7), 0.05), at(lamp(r, 2), 0.12) * 0.8), "tight")


@sound("champions/sapper_passive_demo_tick", "soft", 2)
def demo_tick(r):
    # A length of cord flares off at once.
    return room(r, mix(fuse(r, 0.32, [(0, 1), (0.1, 0.8), (0.32, 0)]) * 1.2, ignite(r, 0.16, 0.35) * 0.4, at(lamp(r, 2, 0.06, LAMP * 1.12), 0.02)), "tight")


@sound("champions/sapper_passive_demo_drop", "soft")
def demo_drop(r):
    tumble = mix(*[at(strike(r, "plate", 260 + 40 * i, 0.2, 0.7, 0.4), t) * g for i, (t, g) in enumerate([(0, 1), (0.13, 0.6), (0.21, 0.35)])])
    return room(r, mix(tumble, at(lamp(r, 4, 0.08), 0.1)), "tight")


@sound("champions/sapper_passive_demo_blow", "ult_land")
def demo_blow(r):
    blast = mix(powder(r, 1.7, 2.0) * 1.2, at(boom(r, 1.7, 80, 26, 0.45), 0.05) * 0.9)
    tear = groan(r, 0.7, glide(0.7, 88, 36), 0.9, [(0, 0.6), (0.06, 1), (0.7, 0)], (290, 640, 1400)) * 0.45
    burn = fire(r, 1.8, 1.9, [(0, 0), (0.06, 1), (0.5, 0.7), (1.8, 0)], 1.5)
    scrap = rubble(r, 1.3, 430, [(0, 10), (0.4, 38), (1.3, 5)], "plate") * 0.5
    return room(r, mix(blast, at(tear, 0.03), at(burn, 0.03), at(scrap, 0.35)), "hangar", 0.22)


@sound("champions/sapper_passive_hammer_ready", "soft", 2)
def hammer_ready(r):
    # The head catches: a small whoomp, and it goes on burning.
    return room(r, mix(ignite(r, 0.22, 0.4) * 0.8, fire(r, 0.5, 0.35, [(0, 0.8), (0.5, 0)]) * 0.7), "tight")


@sound("champions/sapper_passive_hammer", "hit", 2)
def hammer(r):
    return room(r, mix(iron(r, 122, 0.8) * 1.1, at(powder(r, 0.45, 0.45), 0.012) * 0.6, at(fire(r, 0.35, 0.7, [(0, 1), (0.35, 0)]), 0.02) * 0.6), "deck")


@sound("champions/sapper_passive_charge_stuck", "soft")
def charge_stuck(r):
    # A magnet clacks on, and the lamp runs faster and faster over the two-second fuse.
    clack = mix(strike(r, "plate", 420, 0.2, 0.8, 0.4), thump(0.12, 210, 90, 0.03), smack(r, 0.03, 900, 7000, 0.006))
    t, gap, beeps = 0.2, 0.36, []
    while t < 1.9:
        beeps.append(at(lamp(r, 1), t) * 0.5)
        t += gap
        gap = max(gap * 0.84, 0.07)
    return room(r, mix(clack, *beeps), "tight")


@sound("champions/sapper_passive_charge_blow", "hit", 2)
def charge_blow(r):
    return room(r, powder(r, 0.6, 0.7), "deck")


@sound("champions/sapper_passive", "soft")
def passive(r):
    return hammer_ready(r)


@sound("champions/sapper_fall", "land")
def fall(r):
    # The lamps fizzle, his knees buckle, then he goes flat with the hammer still in his fist.
    fizz = mix(fuse(r, 0.5, [(0, 1), (0.5, 0)]) * 0.6, *[at(lamp(r, 1, f=LAMP * (1 - 0.12 * i)), 0.11 * i) * (0.6 - 0.12 * i) for i in range(4)])
    knees = mix(thump(0.2, 130, 60, 0.05), cloth(r, 0.3, 1.2))
    body = mix(thump(0.45, 105, 40, 0.12) * 1.2, cloth(r, 0.35, 1.4), strike(r, "plate", 190, 0.3, 0.5, 0.35) * 0.5)
    down = mix(iron(r, 150, 0.8) * 0.8, *[at(strike(r, "iron", 300 + 30 * i, 0.3, 0.6, 0.4), 0.14 + 0.09 * i) * 0.45 * 0.6 ** i for i in range(3)])
    return room(r, mix(fizz, at(knees, 0.45), at(body, BODY_DOWN), at(down, BODY_DOWN + 0.05), at(rubble(r, 0.4, 500, None, "plate") * 0.25, BODY_DOWN + 0.1)), "deck")


BODY_DOWN = 1.0  # when the death animation puts him on the deck (page-tools/timing)
