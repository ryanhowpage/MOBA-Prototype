"""Magnetar: a collapsed star in a field suit. Field lines twang like steel cable, and loose iron goes where they point."""
from build import sound
from studio import *


def twang(r, f, d=0.8, bend=0.35, bright=1.0):
    """A field line let go: a thick steel string whose note sags as it settles. In every one of her abilities."""
    t = tt(d)
    fc = f * (1 + bend * np.exp(-t / 0.06)) * (1 + 0.012 * np.sin(2 * math.pi * 6.5 * t))
    x = sum(tone(fc * h * (1 + 0.0009 * h * h), ph=r.uniform(0, 6)) * np.exp(-t * (2.6 + 1.7 * h) / d ** 0.5) * (0.75 / bright) ** (h - 1) / h ** 0.35 for h in range(1, 10))
    return mix(cut(x * np.minimum(1, t / 0.002), d, d / 3) * 0.45, bp(white(r, 0.03), 900, 6500) * decay(0.03, 0.006) * bright)


def iron(r, d, amp=None, rate=48):
    """Loose bolts and shards skating over the deck."""
    return scatter(r, d, rate, lambda q: mix(strike(q, "plate", q.uniform(800, 2400), 0.10, 0.85, 0.16), strike(q, "steel", q.uniform(1500, 3800), 0.05, 0.9, 0.05) * 0.5), amp or [(0, 1), (d, 0.1)], 0.5) * 0.55


def star(r, d, f, amp=None, hot=0.6):
    """The star in her collar: a packed, fast-throbbing drone. `f` a number or a curve."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    throb = 0.55 + 0.45 * np.sin(2 * math.pi * np.cumsum(np.clip(f / 9.0, 6, 40)) / SR)
    x = (tone(f) + 0.6 * tone(f * 2.01) + 0.4 * tone(f * 3.98) + 0.25 * tone(f * 5.99)) * throb
    return drive(x * 0.5 + bp(white(r, d), 1800, 7000) * hot * throb * 0.4, 1.4) * line(d, *(amp or [(0, 0), (0.03, 1), (d, 0)]))


@sound("attacks/magnetar", "attack", 3)
def attack(r):
    return room(r, mix(twang(r, r.uniform(205, 235), 0.42, 0.8) * 1.0, thump(0.12, 210, 90, 0.03) * 0.6, whoosh(r, 0.16, 400, 1900, 0.3) * 0.5), "tight")


@sound("attacks/hit_magnetar", "hit", 2)
def attack_hit(r):
    return room(r, mix(thump(0.16, 170, 66, 0.045), iron(r, 0.16, None, 80) * 0.9, twang(r, 310, 0.2, 0.5) * 0.3), "tight")


@sound("champions/magnetar_q")
def field_line(r):
    # The rings snap into line and the bolt draws a cable out behind it, arch by arch.
    arches = mix(*[at(twang(r, 165 * 1.19 ** i, 0.5, 0.25, 0.8), 0.13 + 0.085 * i) * (0.5 - 0.06 * i) for i in range(5)])
    return room(r, mix(strike(r, "steel", 690, 0.25, 0.9, 0.15) * 0.4, twang(r, 110, 1.1, 1.1, 1.2) * 1.2, whoosh(r, 0.42, 350, 2600, 0.25, 1.4, 0.4) * 0.9, arches, at(iron(r, 0.6), 0.1) * 0.5), "deck")


@sound("champions/magnetar_q_impact", "hit", 2)
def line_hit(r):
    return room(r, mix(twang(r, 147, 0.45, 0.6), thump(0.2, 180, 60, 0.06), iron(r, 0.25, None, 70) * 0.7), "deck")


@sound("champions/magnetar_w")
def repulse(r):
    # Both palms out: every ring blows wide at once and the deck's iron is thrown off.
    blow = mix(boom(r, 0.7, 150, 46, 0.15) * 1.1, *[twang(r, f, 0.9, 1.6, 1.1) * 0.55 for f in (98, 131, 196)])
    return room(r, mix(blow, whoosh(r, 0.55, 2400, 260, 0.08, 0.9, 0.7) * 1.3, at(iron(r, 0.7, [(0, 1.2), (0.7, 0.1)], 95), 0.03) * 1.0), "deck", 0.2)


@sound("champions/magnetar_e")
def attract(r):
    # Lines rise all round the rim and lean in, tighter and tighter, until they shut at 0.6 s.
    d = 0.6
    pull = mix(*[at(twang(r, 392 / 1.12 ** i, 0.3, -0.25, 0.9), 0.02 + 0.075 * i) * (0.3 + 0.05 * i) for i in range(7)])
    return cut(room(r, mix(suck(r, d, 200, 2400, 1.7) * 1.4, star(r, d, glide(d, 90, 300, 1.8), [(0, 0.2), (d - 0.03, 1), (d, 0)], 0.3) * 0.6, iron(r, d, [(0, 0.2), (d, 1.1)], 60), pull), "deck"), 0.72, 0.12)


@sound("champions/magnetar_e_land", "land")
def attract_shut(r):
    # Everything loose arrives at one point.
    pile = mix(*[at(strike(r, "plate", r.uniform(240, 620), 0.35, 0.9, 0.5), 0.012 * i) * 0.6 for i in range(7)])
    return room(r, mix(thump(0.5, 150, 44, 0.12, 2.0) * 1.2, pile, twang(r, 82, 0.9, 0.9) * 0.8, at(iron(r, 0.4), 0.05) * 0.5), "deck", 0.2)


@sound("champions/magnetar_r", "ult")
def neutron_core(r):
    # A star crushed smaller for three seconds: it climbs, throbs faster and drags iron up with it.
    d = 2.95
    f = glide(d, 55, 330, 2.2)
    waves = mix(*[at(iron(r, 0.7, [(0, 0.1), (0.6, 1), (0.7, 0)], 55), t) * a for t, a in ((0.3, 0.4), (1.2, 0.6), (2.1, 0.8))])
    lines = mix(*[at(twang(r, 98 * 1.26 ** i, 1.0, 0.5), 0.35 * i ** 1.0 + 0.25) * 0.35 for i in range(7)])
    x = mix(twang(r, 73, 1.4, 1.4, 1.2) * 1.0, thump(0.4, 140, 48, 0.12), star(r, d, f, [(0, 0.35), (1.5, 0.55), (d - 0.04, 1.1), (d, 0)], 0.7), suck(r, d, 120, 3800, 3.0) * 1.3, waves, lines)
    return cut(room(r, x, "hangar", 0.12), 3.05, 0.1)


@sound("champions/magnetar_r_land", "ult_land")
def neutron_burst(r):
    # The star lets go.
    torn = mix(*[twang(r, f, 1.8, 2.0, 1.3) * 0.5 for f in (65, 98, 147, 220)])
    return room(r, mix(smack(r, 0.1, 600, 10000, 0.018) * 1.2, boom(r, 1.9, 120, 27, 0.5) * 1.4, torn, whoosh(r, 1.1, 3600, 160, 0.05, 0.8, 0.8) * 1.0, at(iron(r, 1.5, [(0, 1.2), (1.5, 0.05)], 85), 0.06) * 0.9), "hangar", 0.24)


@sound("champions/magnetar_passive_charged_on", "soft")
def flux_full(r):
    # Four stacks: the field stands on end.
    return room(r, mix(star(r, 0.5, glide(0.5, 120, 240), [(0, 0), (0.3, 1), (0.5, 0)], 0.3) * 0.6, twang(r, 294, 0.6, -0.2), at(twang(r, 392, 0.6, -0.2), 0.09)), "deck")


@sound("champions/magnetar_passive_flux_pop", "soft")
def flux_pop(r):
    # A cable goes taut and yanks them toward her.
    return room(r, mix(twang(r, 131, 0.7, 1.8, 1.2), at(suck(r, 0.22, 300, 2200, 1.4), 0.0) * 0.9, at(mix(thump(0.25, 165, 52, 0.07), iron(r, 0.3, None, 80) * 0.8), 0.17)), "deck")


@sound("champions/magnetar_fall", "land")
def fall(r):
    # The star shrinks to a spark, she kneels at 0.6 s and slumps at 1.35 s; the last ring rattles flat.
    rings = scatter(r, 0.55, [(0, 14), (0.55, 45)], lambda q: strike(q, "steel", 620 * q.uniform(0.96, 1.04), 0.12, 0.7, 0.14), [(0, 1), (0.55, 0.1)], 0.3) * 0.7
    return room(r, mix(star(r, 1.0, glide(1.0, 240, 48), [(0, 1), (1.0, 0)]) * 0.45, twang(r, 123, 1.2, 0.8) * 0.3, at(mix(thump(0.3, 130, 52, 0.08), cloth(r, 0.25)), 0.6) * 0.9,
                       at(rings, 0.88), at(mix(thump(0.4, 115, 42, 0.11) * 1.8, strike(r, "plate", 210, 0.5, 0.6, 0.5) * 0.7, cloth(r, 0.3)), 1.35)), "deck")
