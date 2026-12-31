"""Flyby: a probe going past close and fast. Plasma thrusters, thin air torn open, and the singing steel ring of her orbit wheels, whose note bends down as it goes by."""
from build import sound
from studio import *

WHEEL = 740.0  # the note of her two rings, in every ability


def bend(d, f, peak=0.4, drop=0.62, tight=0.07):
    """A note going past: high while it comes, low once it has gone."""
    return f * (drop + (1 - drop) / (1 + np.exp((tt(d) - d * peak) / tight)))


def wheel(r, d, f=WHEEL, peak=0.4, drop=0.62, tight=0.07, sharp=1.6):
    """Her rings going past, bright steel spun until it sings."""
    n = bend(d, f, peak, drop, tight)
    x = tone(n * slow(r, d, 7, 0.996, 1.004)) + 0.55 * tone(n * 2.76, ph=0.6) * slow(r, d, 16, 0.3, 1.0) + 0.28 * tone(n * 5.4, ph=1.9) * slow(r, d, 21, 0.1, 1.0)
    return x * bell(d, peak, sharp) * 0.42


def jet(r, d, size=1.0, amp=None, f=150):
    """One of her thrusters: a hard rushing roar with plasma tearing in it."""
    amp = amp or [(0, 0), (0.025, 1), (d * 0.5, 0.6), (d, 0)]
    rush = sweep_filter(pink(r, d), 1150 / size ** 0.4 * slow(r, d, 17, 0.75, 1.3), 0.7) * 2.6
    low = lp(pink(r, d), 260 / size ** 0.3) * 1.9 * size ** 0.4
    return mix(rush, low, plasma(r, d, f / size ** 0.4, 0.35) * 0.4, gas(r, d, 4200, 0.8) * 0.3) * line(d, *amp)


def boot(r, f=230, d=0.35):
    """Silver boots landing a kick: plate over a dull body."""
    return mix(thump(0.3, 165, 56, 0.075) * 1.1, smack(r, 0.05, 500, 6500, 0.009), strike(r, "plate", f, d, 0.8, 0.4) * 0.6)


@sound("attacks/flyby", "attack", 3)
def attack(r):
    # A snap kick: the leg is already out when it lands.
    swing = whoosh(r, 0.14, 380, 2100, 0.8, 1.4, 0.3) * 0.7
    return room(r, mix(swing, at(boot(r, 240 * r.uniform(0.94, 1.07), 0.25), 0.035), at(wheel(r, 0.22, WHEEL * 1.5, 0.1, 0.8), 0.04) * 0.25), "tight")


@sound("champions/flyby_q")
def close_pass(r):
    # Gone at once; she goes through them at about 0.2 s and is past at 0.33 s.
    go = mix(smack(r, 0.05, 600, 7000, 0.008) * 0.6, jet(r, 0.42, 0.8, [(0, 0), (0.015, 1), (0.2, 0.75), (0.42, 0)]))
    past = mix(whoosh(r, 0.5, 420, 3000, 0.42, 1.5, 0.4) * 1.1, wheel(r, 0.62, WHEEL * 1.35, 0.33, 0.5, 0.035) * 1.1)
    return room(r, mix(go * 0.8, past), "deck")


@sound("champions/flyby_q_impact", "hit", 2)
def close_pass_hit(r):
    # What she takes from them: the light bends, the note is pulled down hard.
    pull = tone(glide(0.4, 1250, 190, 0.5)) * decay(0.4, 0.1, 0.004) * 0.5
    return room(r, mix(boot(r, 300, 0.2) * 0.8, pull, whoosh(r, 0.3, 900, 3400, 0.15, 1.8, 0.2) * 0.8, shimmer(r, 0.5, [WHEEL * 2, WHEEL * 3], [(0, 1), (0.5, 0)], 40) * 0.4), "tight")


@sound("champions/flyby_w")
def delta_v_swing(r):
    # Off, caught, and once round them in 0.6 s: the rings dip into the turn
    # and climb all the way round it, under the pull that holds her there.
    d = 0.66
    go = mix(smack(r, 0.05, 600, 7000, 0.008) * 0.5, jet(r, 0.24, 0.7, [(0, 0), (0.015, 1), (0.24, 0)]))
    f = line(d, (0, WHEEL * 1.2), (0.15, WHEEL * 0.8), (0.4, WHEEL * 1.25), (0.6, WHEEL * 1.75), (d, WHEEL * 1.8))
    ring = mix(tone(f), 0.45 * tone(f * 2.76, ph=0.5)) * line(d, (0, 0.2), (0.15, 0.7), (0.56, 1), (d, 0)) * 0.4
    catch = at(strike(r, "steel", WHEEL * 1.335, 0.45, 0.6, 0.8), 0.13) * 0.4
    air = mix(at(whoosh(r, 0.3, 420, 1700, 0.5, 1.5, 0.4), 0.08), at(whoosh(r, 0.32, 600, 2900, 0.6, 1.5, 0.4), 0.32))
    hold = gravity(r, d, 62, [(0, 0), (0.15, 0.8), (0.55, 1), (d, 0)]) * 0.45
    return room(r, mix(go * 0.7, ring, catch, air * 0.9, hold), "deck", 0.1)


@sound("champions/flyby_fling")
def delta_v(r):
    # Three stages light at 0, 0.24 and 0.48 s, each harder than the last,
    # and the spent casings ring off the deck.
    out = []
    for i in range(3):
        size = 0.6 + 0.35 * i
        long = [0.3, 0.32, 0.8][i]
        light = mix(smack(r, 0.05, 500, 6500, 0.01), thump(0.25, 150 + 25 * i, 58, 0.06), jet(r, long, size, [(0, 0), (0.015, 1), (long * 0.6, 0.6), (long, 0)], 120 + 45 * i))
        clunk = strike(r, "iron", 520 + 130 * i, 0.12, 0.8, 0.3) * 0.5
        out += [at(light * (0.6 + 0.2 * i), 0.24 * i), at(clunk, 0.24 * i)]
    # The rings spin up with each burn.
    d = 1.3
    spin = tone(line(d, (0, WHEEL * 0.6), (0.24, WHEEL * 0.75), (0.48, WHEEL), (0.75, WHEEL * 1.5), (d, WHEEL * 1.55)))
    spin = spin * line(d, (0, 0.1), (0.7, 1), (d, 0)) * slow(r, d, 14, 0.6, 1.0) * 0.22
    tin = mix(*[at(strike(r, "steel", 1500 + 260 * k, 0.12, 0.8, 0.5), 0.62 + 0.085 * k) * 0.22 * 0.75 ** k for k in range(5)])
    return room(r, mix(*out, spin, tin), "deck")


@sound("champions/flyby_e")
def retroburn(r):
    # The burn goes off in front of her, flames splash along the deck, and
    # three rings lock round her as she lands the flip.
    burn = mix(smack(r, 0.08, 400, 7500, 0.014), thump(0.4, 145, 46, 0.11), jet(r, 0.55, 1.5, [(0, 0), (0.012, 1), (0.25, 0.8), (0.55, 0)], 100) * 1.2)
    splash = fire(r, 0.7, 0.9, [(0, 0), (0.08, 1), (0.3, 0.5), (0.7, 0)], 0.8) * 0.7
    back = whoosh(r, 0.4, 1500, 330, 0.3, 1.1, 0.5) * 0.6
    rings = mix(*[at(mix(strike(r, "steel", WHEEL * m, 0.9, 0.5, 1.4), smack(r, 0.03, 1800, 8000, 0.004) * 0.4), 0.26 + 0.06 * i) for i, m in enumerate([1.0, 1.335, 2.0])]) * 0.5
    return room(r, mix(burn, at(splash, 0.05), at(back, 0.04), rings), "deck")


@sound("champions/flyby_r", "ult")
def escape_velocity(r):
    # The way in, up to 0.3 s of flight. The orbit, the kick and the crash
    # have their own sounds.
    d = 0.95
    lit = mix(smack(r, 0.07, 450, 7000, 0.012), boom(r, 0.6, 135, 46, 0.13) * 0.8)
    run = jet(r, d, 1.4, [(0, 0), (0.02, 1), (0.35, 0.85), (d, 0)], 95)
    climb = mix(tone(line(d, (0, WHEEL * 0.5), (0.35, WHEEL * 1.2), (d, WHEEL * 1.3))), 0.5 * tone(line(d, (0, WHEEL * 0.75), (0.35, WHEEL * 1.8), (d, WHEEL * 1.95)))) * bell(d, 0.38, 1.4) * 0.35
    return room(r, mix(lit, run, climb, whoosh(r, 0.6, 300, 2300, 0.5, 1.3) * 0.8), "hangar", 0.15)


@sound("champions/flyby_r_impact", "hit", 2)
def escape_velocity_hit(r):
    # Both boots in the chest.
    return room(r, mix(boot(r, 170, 0.4) * 1.1, at(boot(r, 205, 0.3), 0.018) * 0.6, strike(r, "steel", WHEEL * 1.5, 0.3, 0.9, 0.5) * 0.5, whoosh(r, 0.16, 900, 3600, 0.1, 1.4, 0.3) * 0.7), "tight")


@sound("champions/flyby_passive_orbit_loop", "land")
def orbit_loop(r):
    # 0.4 s round them: the note swings by twice, faster and higher, over the
    # pull that holds her there, and stops dead for the kick.
    d = 0.42
    around = mix(at(wheel(r, 0.24, WHEEL * 1.2, 0.5, 0.7, 0.03), 0.0), at(wheel(r, 0.22, WHEEL * 1.7, 0.5, 0.7, 0.025), 0.2) * 1.1)
    air = mix(whoosh(r, 0.24, 500, 2200, 0.5, 1.6, 0.4), at(whoosh(r, 0.22, 700, 3300, 0.55, 1.6, 0.4), 0.2))
    hold = gravity(r, d, 58, [(0, 0.3), (0.36, 1), (d, 0)]) * 0.5
    return room(r, mix(around, air, hold, suck(r, 0.4, 200, 1900, 2.0) * 0.8), "deck", 0.1)


@sound("champions/flyby_passive_kick", "ult_land", 2)
def kick(r):
    # The orbit lets go: one hard crack and a comet tearing away for 0.4 s.
    crack = mix(boot(r, 150, 0.5) * 1.1, boom(r, 0.8, 130, 40, 0.18), smack(r, 0.09, 350, 8000, 0.015))
    d = 0.75
    away = mix(jet(r, d, 1.1, [(0, 0.4), (0.05, 1), (0.4, 0.55), (d, 0)], 130), tone(bend(d, WHEEL * 1.7, 0.12, 0.35, 0.09)) * decay(d, 0.24, 0.01) * 0.4)
    snap = strike(r, "steel", WHEEL * 0.5, 0.7, 0.9, 0.9) * 0.45
    return room(r, mix(crack, snap, at(away, 0.02) * 0.9), "hangar", 0.18)


@sound("champions/flyby_passive_kick_land", "ult_land", 2)
def kick_land(r):
    # Coming down hard: a body, buckled plate and what it knocks loose.
    down = mix(boom(r, 0.9, 115, 36, 0.2), smack(r, 0.1, 280, 5500, 0.018), strike(r, "plate", 128 * r.uniform(0.95, 1.05), 0.7, 0.8, 0.7) * 0.8)
    bent = groan(r, 0.4, glide(0.4, 105, 50), 0.8, [(0, 0.8), (0.05, 1), (0.4, 0)], (330, 720, 1500)) * 0.4
    return room(r, mix(down, at(bent, 0.02), at(rubble(r, 0.8, 380, None, "plate"), 0.05) * 0.5, at(rubble(r, 0.6, 340), 0.06) * 0.5), "hangar", 0.16)


@sound("champions/flyby_passive_kick_hit", "hit", 2)
def kick_hit(r):
    # Bowled over in passing: a duller body, and the comet rushing by.
    return room(r, mix(thump(0.35, 150, 50, 0.09) * 1.1, lp(smack(r, 0.09, 250, 3500, 0.02), 3000), cloth(r, 0.25, 1.1) * 0.6, whoosh(r, 0.35, 1800, 500, 0.12, 1.2, 0.5) * 0.7, strike(r, "plate", 340, 0.25, 0.6, 0.35) * 0.4), "tight")


@sound("champions/flyby_passive_assist", "soft", 2)
def assist(r):
    # The slingshot: the note dips round them and is flung out higher.
    d = 0.55
    f = line(d, (0, WHEEL), (0.13, WHEEL * 0.62), (0.3, WHEEL * 1.5), (d, WHEEL * 2.0))
    sling = mix(tone(f), 0.4 * tone(f * 2.76, ph=0.4)) * line(d, (0, 0.3), (0.13, 1), (0.3, 0.8), (d, 0)) * 0.45
    return room(r, mix(sling, whoosh(r, 0.42, 380, 3200, 0.5, 1.7, 0.3) * 0.9, at(strike(r, "steel", WHEEL * 2, 0.6, 0.4, 0.9), 0.3) * 0.35), "deck", 0.12)


@sound("champions/flyby_passive_assist_hit", "hit", 2)
def assist_hit(r):
    # All that speed in one boot.
    return room(r, mix(boot(r, 185, 0.45) * 1.2, boom(r, 0.45, 150, 52, 0.09) * 0.7, strike(r, "steel", WHEEL, 0.6, 0.9, 0.8) * 0.45, at(jet(r, 0.3, 0.7, [(0, 1), (0.3, 0)]), 0.01) * 0.6), "deck")


@sound("champions/flyby_passive", "soft")
def passive(r):
    return assist(r)


@sound("bodies/flyby_loop", "loop", 1, True)
def rings_loop(r):
    # Up close: two rings turning at crossed tilts, beating against each
    # other, and four small thrusters breathing.
    d = 6.0
    # Whole turns in the length, so the loop has no seam.
    beat = lambda k, ph: 0.55 + 0.45 * np.sin(2 * np.pi * k * tt(d) / d + ph)
    ring = tone(WHEEL / 2, d) * beat(7, 0) + 0.8 * tone(WHEEL / 2 * 1.0045, d) * beat(9, 1.4) + 0.3 * tone(WHEEL * 1.38, d) * beat(14, 0.5)
    burn = sweep_filter(pink(r, d), slow(r, d, 1.2, 600, 1100), 0.8) * slow(r, d, 2.5, 0.6, 1.0)
    return mix(ring * 0.10, burn * 0.9, lp(pink(r, d), 240) * 0.5, gas(r, d, 3800, 0.8, None, 0.2) * 0.08)


BODY_DOWN = 0.95  # when the death animation puts her chest on the deck


@sound("champions/flyby_fall", "land")
def fall(r):
    # The rings run down as she spins, she drops, and slides out on the deck.
    d = 1.2
    die = mix(tone(glide(d, WHEEL * 1.3, WHEEL * 0.28, 1.2)), 0.5 * tone(glide(d, WHEEL * 1.31 * 2.76, WHEEL * 0.8, 1.2))) * line(d, (0, 0.8), (0.8, 0.6), (d, 0)) * slow(r, d, 12, 0.4, 1.0) * 0.35
    out = jet(r, 0.55, 0.6, [(0, 0.8), (0.12, 0.2), (0.2, 0.7), (0.32, 0.1), (0.4, 0.4), (0.55, 0)]) * 0.5
    body = mix(thump(0.45, 110, 42, 0.12) * 1.3, smack(r, 0.08, 260, 4000, 0.016), cloth(r, 0.3, 1.0), strike(r, "plate", 215, 0.4, 0.7, 0.5) * 0.7)
    slide = mix(bp(pink(r, 0.45), 500, 2600) * line(0.45, (0, 1), (0.45, 0)) * 0.8, chain(r, 0.35, [(0, 45), (0.35, 8)], 2000, 0.8) * 0.4)
    last = mix(*[at(strike(r, "steel", WHEEL * 0.9 + 60 * i, 0.35, 0.6, 0.8), 0.16 + 0.11 * i) * 0.35 * 0.6 ** i for i in range(4)])
    return room(r, mix(die, out, at(body, BODY_DOWN), at(slide, BODY_DOWN + 0.04), at(last, BODY_DOWN + 0.05)), "deck")
