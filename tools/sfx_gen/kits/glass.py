"""Glass: crystal knives half out of phase. Every cut is heard twice, a hair
apart, and each pane hangs in the air for a moment before it breaks."""
from build import sound
from studio import *


def phased(x, gap=0.017, n=3, fall=0.55, bend=1.03):
    """Her signature: the same thing again where it might have been instead,
    each time a little sharper."""
    out = [x]
    for i in range(1, n):
        k = bend ** i
        y = np.interp(np.arange(0, len(x), k), np.arange(len(x)), x)
        out.append(at(y, gap * i * (1 + 0.35 * i)) * fall ** i)
    return mix(*out)


def knife(r, f=2093, d=0.4, ring=0.2):
    return mix(strike(r, "glass", f, d, 0.95, ring, 0.01), strike(r, "steel", f * 0.75, d * 0.6, 0.9, ring * 0.4, 0.01) * 0.4)


def pane(r, d=0.6, f=1500, big=1.0):
    """A sheet of crystal breaking."""
    return mix(smack(r, 0.05, 1200, 11000, 0.007) * 1.0, strike(r, "glass", f * 0.5 / big, 0.35, 1.0, 0.25) * 0.8, shards(r, d, [(0, 170 * big), (d * 0.3, 60), (d, 5)], f * 1.4, None, 0.7, "glass") * 1.2)


def grow(r, d, rate=120):
    """Crystal running through itself."""
    return scatter(r, d, [(0, 30), (d, rate)], lambda q: strike(q, "glass", q.uniform(1700, 4300), 0.05, 0.9, 0.12), [(0, 0.3), (d, 1)], 0.4) * 0.5


@sound("attacks/glass", "attack", 3)
def attack(r):
    f = r.uniform(0.92, 1.1)
    return room(r, mix(whoosh(r, 0.09, 1200, 5200, 0.55, 2.0, 0.15) * 0.8, at(mix(phased(knife(r, 1976 * f, 0.2, 0.09), 0.014), thud(0.14, 190, 85, 0.035) * 0.9, smack(r, 0.03, 900, 8000, 0.006) * 0.8), 0.025)), "tight")


@sound("champions/glass_q")
def phase_knife(r):
    # One knife off the fan, sidearm, with its echoes behind it.
    fly = mix(whoosh(r, 0.35, 1400, 5200, 0.18, 3.0, 0.1), strike(r, "glass", 1318.5, 0.35, 0.6, 0.2) * 0.8)
    return room(r, mix(knife(r, 1174.7, 0.4, 0.25) * 1.0, thud(0.1, 200, 110, 0.025) * 0.6, at(phased(fly, 0.03, 3, 0.6, 1.08), 0.02) * 1.4), "deck")


@sound("champions/glass_q_impact", "hit", 2)
def phase_knife_hit(r):
    return room(r, mix(thud(0.2, 180, 66, 0.05), phased(mix(smack(r, 0.04, 900, 9000, 0.007), knife(r, 1760, 0.3, 0.14)), 0.022, 3), shards(r, 0.35, None, 2800, None, 0.5, "glass") * 0.8), "tight")


@sound("champions/glass_pull")
def knife_pulled(r):
    # Drawn out of the crystal it stuck in, and the hole breaks behind it.
    draw = mix(whoosh(r, 0.22, 900, 6400, 0.7, 3.0, 0.1), strike(r, "steel", 1568, 0.3, 0.7, 0.15) * 0.3)
    return room(r, mix(draw * 0.9, at(phased(knife(r, 2794, 0.32, 0.16), 0.02), 0.1) * 0.8, at(pane(r, 0.45, 1750, 0.7), 0.14) * 0.7), "deck")


@sound("champions/glass_w")
def slipstream(r):
    # The fan shuts, and a pane is left standing at every step.
    fan = mix(*[at(knife(r, 1760 + 190 * i, 0.12, 0.05), 0.012 * i) for i in range(4)])
    return room(r, mix(fan * 0.5, whoosh(r, 0.42, 500, 3400, 0.28, 1.3, 0.4) * 1.1, thud(0.14, 170, 85, 0.035) * 0.7, *[at(pane(r, 0.28, 1900 + 260 * i, 0.6), 0.14 + 0.085 * i) * (0.5 - 0.07 * i) for i in range(4)]), "deck")


@sound("champions/glass_e")
def shatter(r):
    # A tight crouch while the cracks run out under her feet.
    return room(r, mix(grow(r, 0.21, 230) * 1.3, ice_crack(r, 0.16, 1700, 1.0, 9) * 0.6, suck(r, 0.2, 500, 4800, 1.5) * 0.6, thud(0.1, 170, 90, 0.03) * 0.5), "tight")


@sound("champions/glass_e_land", "land")
def shatter_land(r):
    return room(r, mix(burst(r, 0.45, 160, 52, 0.1), phased(pane(r, 0.75, 1350, 1.3), 0.03, 3, 0.5), strike(r, "glass", 740, 0.7, 0.9, 0.4) * 0.5), "deck")


@sound("champions/glass_r", "ult")
def thousand_edges(r):
    # Every blade in the air at once, then the chop at 0.1 s and the whole wall goes.
    d = 1.3
    up = mix(*[at(knife(r, 1480 * 1.09 ** i, 0.4, 0.15), 0.008 * i) for i in range(9)])
    storm = scatter(r, d, [(0, 190), (0.5, 120), (d, 12)], lambda q: mix(strike(q, "glass", q.uniform(1500, 3900), 0.12, 0.95, 0.12), whoosh(q, 0.07, 1500, 5000, 0.5, 2.4, 0.1) * 0.7), [(0, 1), (0.5, 0.7), (d, 0.1)], 0.5) * 0.7
    return room(r, mix(up * 0.45, at(mix(smack(r, 0.06, 700, 9000, 0.012), burst(r, 0.7, 145, 44, 0.15), storm, whoosh(r, 1.0, 320, 3000, 0.22, 1.0, 0.6) * 1.2, strike(r, "glass", 587, 1.0, 0.8, 0.5) * 0.5), 0.09)), "hangar", 0.14)


@sound("champions/glass_r_impact", "hit", 2)
def thousand_edges_hit(r):
    cuts = mix(*[at(mix(smack(r, 0.03, 900, 9000, 0.006), knife(r, r.uniform(1600, 2600), 0.2, 0.08)), 0.038 * i) * (1.0 - 0.13 * i) for i in range(5)])
    return room(r, mix(thud(0.28, 170, 56, 0.07), cuts, at(pane(r, 0.4, 1900, 0.7), 0.12) * 0.6), "tight")


@sound("champions/glass_passive", "soft")
def refraction(r):
    # One white ray split into three.
    return room(r, mix(*[at(strike(r, "glass", f, 0.5, 0.4, 0.2, 0.003), 0.045 * i) * 0.7 for i, f in enumerate((1480, 1864.7, 2217.5))]), "tight", 0.16)


@sound("champions/glass_fall", "land")
def fall(r):
    # The knives drop off the air one by one, she folds at 0.55 s, and the shoulder plate cracks through.
    drops = mix(*[at(phased(knife(r, 1500 + 170 * i, 0.3, 0.12), 0.02, 2, 0.4), 0.42 + t) * 0.5 for i, t in enumerate((0, 0.21, 0.33, 0.52, 0.6, 0.78))])
    return room(r, mix(drops, at(mix(thud(0.3, 132, 56, 0.08), cloth(r, 0.3, 0.6)), 0.55), at(mix(thud(0.2, 140, 70, 0.05), pane(r, 0.9, 1200, 1.1)), 0.98) * 0.9), "cave", 0.18)
