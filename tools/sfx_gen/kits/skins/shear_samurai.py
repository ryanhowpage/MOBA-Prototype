"""Samurai (Shear's Deep Space skin): a slow draw, one cut, and one clean ring.
Leaves and silk everywhere else, and no engine at all."""
from build import sound
from studio import *
from studio import cut as trim

ID = "skins/shear_samurai_"
## The blade's note, a temple bell's fifth above its octave.
RING = 1174.7


def ring(r, d=1.2, f=RING, a=1.0):
    """One clean ring: almost a single note, slow to die."""
    n = np.full(n_of(d), f)
    pure = tone(n) * decay(d, 0.42 * a, 0.002) + tone(n * 1.0035) * decay(d, 0.36 * a, 0.002) * 0.5 + tone(n * 2.76) * decay(d, 0.13 * a, 0.001) * 0.30 + tone(n * 5.4) * decay(d, 0.05 * a, 0.0005) * 0.15
    return ease_out(pure)


def draw(r, d=0.4):
    """The slow draw: steel sliding out of lacquered wood, opening as it comes."""
    slide = sweep_filter(white(r, d), glide(d, 1300, 4600, 1.4), 3.0) * line(d, (0, 0.2), (d * 0.8, 1), (d, 0)) * 1.2
    note = tone(glide(d, RING * 0.94, RING, 0.6)) * line(d, (0, 0), (d, 0.22))
    return mix(slide, note, strike(r, "wood", 640, 0.08, 0.7, 0.6) * 0.5)


def edge(r, d=0.2, big=1.0):
    """The cut: air parted by something very thin."""
    return mix(sweep_filter(white(r, d), np.concatenate([np.geomspace(1500, 6800, n_of(d * 0.45)), np.geomspace(6800, 1900, n_of(d) - n_of(d * 0.45))]), 1.7) * bell(d, 0.45, 1.8) * 2.3, whoosh(r, d, 160 / big, 700, 0.5, 1.0, 0.6) * 0.7 * big)


def through(r, size=1.0):
    """And what it goes through."""
    return mix(smack(r, 0.05, 600, 7000, 0.008), strike(r, "plate", 380 / size, 0.2, 0.9, 0.2) * 0.45, thud(0.28, 165 / size, 54, 0.07))


def leaves(r, d, amp=None, rate=55):
    """Dry maple leaves turning over each other."""
    return scatter(r, d, rate, lambda q: bp(white(q, 0.05), q.uniform(1500, 3000), q.uniform(4500, 8000)) * bell(0.05, 0.3, 1.5) * 1.4, amp or [(0, 1), (d, 0.1)], 0.5) * 0.5


def screen(r, d=0.35):
    """A paper screen on its wooden rail, and its stop."""
    run = bp(pink(r, d), 250, 1500) * bell(d, 0.6, 1.0) * (0.7 + 0.3 * np.sin(2 * math.pi * 46 * tt(d))) * 1.8
    return mix(run, at(mix(strike(r, "wood", 300, 0.2, 0.7, 1.1), strike(r, "wood", 520, 0.12, 0.7, 0.8) * 0.5, thud(0.12, 170, 80, 0.03) * 0.6), d - 0.01))


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = RING * float(r.choice([0.891, 1.0, 1.122]))
    return trim(room(r, mix(edge(r, 0.15), at(through(r, 0.9), 0.045) * 0.8, at(ring(r, 0.45, f, 0.35), 0.05) * 0.45), "tight"), 0.41, 0.2)


@sound(ID + "q")
def spin_cut(r):
    # Low, blade out flat, and one whole turn.
    d = 0.42
    return trim(room(r, mix(edge(r, d, 1.4) * 1.1, whoosh(r, d, 240, 1700, 0.42, 0.9, 0.6) * 0.8, cloth(r, 0.3, 0.7) * 0.5, at(leaves(r, 0.35, [(0, 0.2), (0.35, 1)]), 0.05) * 0.7), "deck"), 0.6, 0.25)


@sound(ID + "q_land", "land")
def spin_cut_land(r):
    return trim(room(r, mix(through(r, 1.15) * 1.1, edge(r, 0.14) * 0.7, at(ring(r, 0.9, RING * 0.75, 0.7), 0.01) * 0.55, at(leaves(r, 0.7), 0.05) * 0.9), "deck"), 0.72, 0.2)


@sound(ID + "w")
def finishing_cut(r):
    # The slow draw. Then it is up, and it rings.
    return trim(room(r, mix(draw(r, 0.36) * 1.1, at(ring(r, 1.1), 0.35) * 0.8, at(leaves(r, 0.5, [(0, 0.3), (0.5, 0)], 30), 0.4) * 0.4), "deck", 0.22), 1.1, 0.25)


@sound(ID + "w_stun", "soft")
def finishing_hit(r):
    # One long cut from over the head, and one clean ring.
    return trim(room(r, mix(edge(r, 0.16, 1.6), at(mix(through(r, 1.4) * 1.2, ring(r, 1.3, RING, 1.1) * 0.8), 0.05), at(leaves(r, 0.5), 0.2) * 0.4), "hangar", 0.16), 0.95, 0.25)


@sound(ID + "e")
def torch_dash(r):
    # A step nobody sees, and the line it leaves.
    return trim(room(r, mix(thud(0.16, 170, 70, 0.04) * 0.8, edge(r, 0.30, 1.2) * 1.1, whoosh(r, 0.5, 300, 2400, 0.3, 1.0, 0.6) * 0.8, cloth(r, 0.25, 0.8) * 0.5, at(ring(r, 0.6, RING * 1.5, 0.5), 0.16) * 0.3, at(leaves(r, 0.45), 0.15) * 0.8), "deck"), 0.62, 0.2)


@sound(ID + "e_heal", "soft")
def torch_heal(r):
    return trim(room(r, mix(ring(r, 0.6, RING * 0.75, 0.6) * 0.6, at(ring(r, 0.6, RING, 0.6), 0.08) * 0.6, swell(r, 0.5, [293.7, 440.0], None, 1200) * 0.6, leaves(r, 0.3) * 0.4), "tight"), 0.5, 0.2)


@sound(ID + "r", "ult")
def molten_rush(r):
    # A shout of drums and wind; the blade held low cuts the street in two.
    d = 1.3
    drums = mix(*[at(mix(thump(0.5, 120, 52, 0.13), smack(r, 0.05, 300, 2800, 0.01) * 0.5), t) * a for t, a in ((0.0, 1.1), (0.24, 0.6), (0.36, 0.7), (0.48, 0.9))])
    seam = sweep_filter(white(r, d), line(d, (0, 2200), (0.2, 4200), (0.9, 3600), (d, 1500)), 3.0) * line(d, (0, 0), (0.05, 1), (0.8, 0.8), (d, 0)) * 0.9
    return trim(room(r, mix(draw(r, 0.12) * 0.8, drums, seam, whoosh(r, 1.0, 180, 1300, 0.3, 0.8, 0.8), leaves(r, d, [(0, 0.3), (0.2, 1), (d, 0.2)], 130), at(ring(r, 1.0, RING * 0.75), 0.05) * 0.4), "hangar", 0.14), 1.4, 0.25)


@sound(ID + "r_charge", "soft")
def readies(r):
    # Hand on the hilt; the leaves begin to lift.
    d = 0.7
    return trim(room(r, mix(strike(r, "wood", 700, 0.1, 0.8, 0.6) * 0.6, leaves(r, d, [(0, 0.1), (d, 1)], 60), whoosh(r, d, 200, 900, 0.9, 0.9, 0.5) * 0.6, at(draw(r, 0.3), 0.36) * 0.6), "deck"), 0.7, 0.25)


@sound(ID + "r_impact", "hit", 2)
def molten_rush_hit(r):
    return trim(room(r, mix(edge(r, 0.12) * 0.8, through(r, 1.4) * 1.2, at(ring(r, 0.6, RING * r.uniform(0.98, 1.02), 0.5), 0.02) * 0.5, leaves(r, 0.3) * 0.5), "deck"), 0.5, 0.25)


@sound(ID + "r_trail", -17.0)
def seam(r):
    # The cut hums while the leaves settle on it.
    d = 2.0
    hum = (tone(np.full(n_of(d), RING * 0.5)) + tone(np.full(n_of(d), RING * 0.5 * 1.004)) + tone(np.full(n_of(d), RING * 0.75)) * 0.5) * line(d, (0, 0), (0.15, 0.5), (d, 0)) * 0.35
    return trim(room(r, mix(hum, leaves(r, d, [(0, 1), (0.7, 0.5), (d, 0)], 45), sweep_filter(pink(r, d), 900 + 700 * slow(r, d, 1.5), 1.2) * line(d, (0, 0.6), (d, 0)) * 0.5), "deck"), 1.2, 0.25)


@sound(ID + "r_breach_surge", "soft")
def refund(r):
    return trim(room(r, mix(draw(r, 0.28) * 0.8, at(ring(r, 0.7, RING * 1.122, 0.7), 0.28) * 0.7, leaves(r, 0.4) * 0.4), "deck"), 0.65, 0.25)


@sound(ID + "passive_molten_heal", -20.0)
def molten_heal(r):
    return room(r, mix(ring(r, 0.35, RING * 0.75, 0.3) * 0.5, leaves(r, 0.25) * 0.6), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # Knees at 0.55 s, armor plates settling; the crescent falls beside them at 1.05 s and rings once.
    knees = mix(thud(0.35, 130, 48, 0.09) * 1.3, cloth(r, 0.3, 1.0), scatter(r, 0.3, [(0, 60), (0.3, 8)], lambda q: strike(q, "wood", q.uniform(700, 1700), 0.05, 0.8, 0.5), [(0, 1), (0.3, 0.2)], 0.4) * 0.6)
    crescent = mix(strike(r, "steel", 1568, 0.9, 0.9, 0.5), ring(r, 0.9, RING, 0.8) * 0.7, strike(r, "plate", 700, 0.1, 0.8, 0.2) * 0.4)
    return trim(room(r, mix(draw(r, 0.25)[::-1] * 0.4, at(knees, 0.55), at(crescent, 1.05) * 0.75, at(strike(r, "steel", 1568, 0.3, 0.7, 0.2), 1.24) * 0.3, at(leaves(r, 0.8), 0.7) * 0.4), "deck", 0.2), 1.6, 0.25)


@sound(ID + "death")
def ends(r):
    # The screen slides shut.
    return trim(room(r, mix(screen(r, 0.42), at(leaves(r, 0.9, [(0, 0.6), (0.9, 0)], 30), 0.3) * 0.6, at(ring(r, 1.2, RING * 0.5, 1.0), 0.43) * 0.35), "hangar", 0.24), 1.1, 0.25)
