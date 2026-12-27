"""Zerus: violet dust. Shroud Form is grain and breath; Condensed Form is the same dust set hard as glass."""
from build import sound
from studio import *


def dust(r, d, f=700, amp=None, grain=1.0):
    """Fine grit carried on a slow breath."""
    grit = scatter(r, d, 260, lambda q: bp(white(q, 0.008), q.uniform(1500, 3500), 9000) * decay(0.008, 0.002) * 1.2, None, 0.8)[:n_of(d)] * 0.4 * grain
    air = sweep_filter(pink(r, d), f * slow(r, d, 4, 0.6, 1.5), 1.3) * 1.5
    return (grit + air) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def hollow(r, d, f=110, amp=None):
    """What is under the dust: a low, breathy chord with no edges."""
    x = tone(np.full(n_of(d), float(f)) * slow(r, d, 2, 0.985, 1.015)) + 0.6 * tone(np.full(n_of(d), f * 1.498)) + 0.3 * tone(np.full(n_of(d), f * 2.38))
    return x * 0.4 * slow(r, d, 5, 0.6, 1.0) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def crystal(r, f=1300, d=0.6, hard=0.9):
    """The dust set solid: a dense, short ring."""
    return mix(strike(r, "glass", f, d, hard, 0.45), strike(r, "stone", f * 0.44, d * 0.5, hard, 0.8) * 0.6, thump(0.12, 210, 95, 0.03) * 0.6)


def gather(r, d):
    """Grains closing up on one another, faster and faster."""
    return scatter(r, d, [(0, 30), (d, 330)], lambda q: strike(q, "glass", q.uniform(1800, 5200), 0.035, 0.9, 0.1), [(0, 0.2), (d, 1)], 0.4) * 0.45


def breakup(r, d=0.7):
    return mix(strike(r, "glass", 900, 0.4, 1.0, 0.4), smack(r, 0.05, 900, 9000, 0.008), shards(r, d, [(0, 150), (d, 6)], 2200, None, 0.7, "glass"), thump(0.25, 170, 60, 0.07))


@sound("champions/zerus_attack", "attack", 3)
def attack(r):
    return room(r, mix(dust(r, 0.26, 1100, [(0, 1), (0.08, 0.6), (0.26, 0)]) * 1.1, thump(0.14, 190, 90, 0.04) * 0.8, tone(glide(0.2, 420, 210)) * decay(0.2, 0.06, 0.003) * 0.4), "tight")


@sound("champions/zerus_attack_condensed", "attack", 3)
def attack_condensed(r):
    return room(r, mix(whoosh(r, 0.13, 600, 3600, 0.5, 1.6, 0.2) * 0.8, at(crystal(r, r.uniform(1150, 1450), 0.25), 0.03), at(shards(r, 0.18, None, 2800, None, 0.5, "glass"), 0.035) * 0.6), "tight")


@sound("champions/zerus_q")
def dust_bank(r):
    # Lobbed underhand; it opens at 0.5 s and hangs there.
    d = 1.9
    return room(r, mix(whoosh(r, 0.35, 200, 900, 0.4) * 0.6, dust(r, 0.5, 900, [(0, 0.8), (0.5, 0.2)]) * 0.7, at(mix(thump(0.4, 110, 46, 0.11), dust(r, d, 520, [(0, 0), (0.08, 1), (0.8, 0.5), (d, 0)]) * 1.2, hollow(r, d, 98, [(0, 0), (0.2, 1), (d, 0)])), 0.48)), "deck")


@sound("champions/zerus_w")
def veil_ring(r):
    # Both arms swept wide: the ring goes round once and closes.
    d = 1.2
    turn = 0.55 + 0.45 * np.sin(2 * math.pi * 2.2 * tt(d))
    return room(r, mix(whoosh(r, 0.4, 220, 1300, 0.45, 1.1, 0.4) * 0.8, dust(r, d, 1000, [(0, 0), (0.2, 1), (0.7, 0.6), (d, 0)]) * turn * 1.3, hollow(r, d, 147, [(0, 0), (0.25, 1), (d, 0)]) * 0.9, at(shimmer(r, 0.8, [587, 880, 1175], None, 20), 0.2) * 0.4), "cave", 0.18)


@sound("champions/zerus_e")
def inversion(r):
    # A fist yanked to the chest and the dust turns inside out.
    return room(r, mix(dust(r, 0.4, 800)[::-1] * 0.9, suck(r, 0.26, 180, 2600, 1.6) * 1.3, tone(glide(0.26, 90, 300)) * line(0.26, (0, 0), (0.24, 0.6), (0.26, 0)), at(mix(thump(0.4, 150, 40, 0.11) * 1.2, smack(r, 0.08, 300, 3500, 0.02), hollow(r, 0.7, 73, [(0, 1), (0.7, 0)]), dust(r, 0.6, 600, [(0, 1), (0.6, 0)])), 0.25)), "deck")


@sound("champions/zerus_cq")
def wick(r):
    # A thread of dust drawn out of the target and held.
    d = 1.6
    thread = tone(520 * 2 ** (0.08 * np.sin(2 * math.pi * 5 * tt(d))) * np.ones(n_of(d))) * line(d, (0, 0), (0.1, 0.35), (1.1, 0.2), (d, 0))
    return room(r, mix(crystal(r, 1000, 0.4) * 0.8, whoosh(r, 0.25, 500, 2800, 0.2, 1.8, 0.2) * 0.8, at(thread, 0.05), at(dust(r, d, 1500, [(0, 0), (0.1, 0.8), (1.1, 0.5), (d, 0)]) * 0.8, 0.05), at(groan(r, 0.9, glide(0.9, 70, 160), 0.5, None, (600, 1400, 2700)), 0.1) * 0.35), "deck")


@sound("champions/zerus_cw")
def seep(r):
    # Into the floor and out again in 0.35 s.
    d = 0.4
    return room(r, mix(gather(r, 0.12)[::-1][:n_of(0.12)] * 0.6, dust(r, d, line(d, (0, 1800), (0.2, 400), (d, 1500)), [(0, 1), (0.2, 0.6), (0.35, 1), (d, 0)]) * 1.5, tone(line(d, (0, 260), (0.2, 95), (d, 240))) * bell(d, 0.5, 1) * 0.5, at(crystal(r, 1500, 0.35), 0.35) * 0.8), "deck")


@sound("champions/zerus_ce")
def crystallize(r):
    # 0.25 s of grains racing together into a shell.
    return room(r, mix(gather(r, 0.27) * 1.3, suck(r, 0.25, 500, 4500, 1.8) * 0.6, at(mix(crystal(r, 740, 0.9), crystal(r, 1110, 0.7) * 0.6, thump(0.3, 160, 58, 0.08)), 0.25)), "deck")


@sound("champions/zerus_r_condense", "ult")
def condense(r):
    # The coat of haze pulled in through a ring: a man of dust, then one of glass.
    return room(r, mix(dust(r, 0.35, 700, [(0, 0.3), (0.3, 1), (0.35, 0)]), suck(r, 0.27, 160, 3800, 1.6) * 1.2, gather(r, 0.27), at(mix(crystal(r, 520, 1.3) * 1.1, crystal(r, 780, 1.0) * 0.6, boom(r, 0.8, 120, 40, 0.18), shards(r, 0.5, None, 2600, None, 0.6, "glass") * 0.4), 0.26)), "hangar", 0.14)


@sound("champions/zerus_r_release", "ult")
def release(r):
    # The glass lets go and he is weather again.
    d = 1.4
    return room(r, mix(breakup(r, 0.6) * 0.8, at(mix(boom(r, 0.8, 100, 38, 0.2) * 0.9, dust(r, d, 600, [(0, 0), (0.05, 1), (0.6, 0.6), (d, 0)]) * 1.4, hollow(r, d, 110, [(0, 0), (0.15, 1), (d, 0)])), 0.1)), "hangar", 0.14)


@sound("champions/zerus_r", "ult")
def phase_change(r):
    return release(r)


@sound("champions/zerus_passive_residue", -26.0, 3)
def residue(r):
    return room(r, mix(strike(r, "glass", r.uniform(2300, 2900), 0.06, 0.9, 0.15), dust(r, 0.06, 1500) * 0.6), "tight")


@sound("champions/zerus_passive_residue_full", "soft")
def residue_full(r):
    return room(r, mix(gather(r, 0.2) * 0.7, at(crystal(r, 1175, 0.6), 0.18) * 0.8, at(hollow(r, 0.5, 147), 0.1) * 0.6), "deck")


@sound("champions/zerus_passive_crystallize", "soft")
def shell_shatter(r):
    return room(r, breakup(r, 0.55), "deck")


@sound("champions/zerus_passive_execute", "land")
def execute(r):
    return room(r, mix(breakup(r, 1.0) * 1.2, boom(r, 0.8, 120, 36, 0.2), crystal(r, 620, 0.8) * 0.7, at(dust(r, 0.9, 700, [(0, 1), (0.9, 0)]), 0.08) * 0.8), "hangar", 0.16)


@sound("champions/zerus_fall", "land")
def fall(r):
    # The haze leaves the suit from 0.2 s and drifts off; what is left crumples at 0.6 s.
    d = 2.0
    return room(r, mix(gas(r, 0.8, 1500, 0.8, [(0, 0.4), (0.15, 1), (0.8, 0)], 0.6) * 0.5, dust(r, d, line(d, (0, 500), (d, 1500)), [(0, 0.2), (0.4, 1), (1.2, 0.5), (d, 0)]) * 1.0, hollow(r, 1.8, 98, [(0, 0.3), (0.4, 1), (1.8, 0)]) * 0.7,
                       at(mix(thump(0.3, 120, 50, 0.08), cloth(r, 0.4, 1.5), strike(r, "plate", 420, 0.2, 0.6, 0.3) * 0.4), 0.6)), "cave", 0.18)
