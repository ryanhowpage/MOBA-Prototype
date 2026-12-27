"""Torque: a big diesel in a walking frame, with a spanner and a flywheel."""
from build import sound
from studio import *


def engine(r, d, f, amp=None, load=0.6):
    """A diesel: every firing is a thud in the block and a bark in the pipe.
    `f` is firings a second (a number or a curve)."""
    f = np.full(n_of(d), float(f)) if np.isscalar(f) else f
    ph = np.cumsum(f * slow(r, d, 8, 0.97, 1.03)) / SR
    k = np.nonzero(np.diff(np.floor(ph)) > 0)[0]
    x = np.zeros(n_of(d))
    # Four cylinders, never quite alike.
    x[k] = np.array([1.0, 0.72, 0.9, 0.63])[np.arange(len(k)) % 4] * r.uniform(0.85, 1.0, len(k))
    bark = fftconvolve(x, bp(white(r, 0.05), 220, 2600) * decay(0.05, 0.010, 0.0005) * 2.4)[:len(x)]
    block = fftconvolve(x, tone(glide(0.09, 150, 68)) * decay(0.09, 0.025, 0.001))[:len(x)]
    pipe = bp(bark, 150, 330, 1) * 1.3 + bp(bark, 620, 1000, 1) * 0.8
    clatter = fftconvolve(x, bp(white(r, 0.02), 2200, 6000) * decay(0.02, 0.003, 0.0002))[:len(x)] * 0.5
    # Fast firings run into one low note a laptop can't play: the bark carries it.
    y = drive(block * np.clip(38.0 / f, 0.12, 0.8) + pipe * 0.7 + bark * (0.4 + load) + clatter * load, 1.3)
    y = mix(y, hp(drive(y, 3.0), 300) * 0.5)
    return y * (line(d, *amp) if amp else 1.0)


def gears(r, d, rate, f=520, amp=None):
    """Teeth meshing: hard, quick and regular."""
    pts = rate if isinstance(rate, list) else [(0, rate), (d, rate)]
    vol = amp or [(0, 1), (d, 1)]
    out, t = np.zeros(n_of(d + 0.08)), 0.0
    while t < d:
        g = strike(r, "steel", f * r.uniform(0.97, 1.03), 0.05, 0.9, 0.05) * float(np.interp(t, [p[0] for p in vol], [p[1] for p in vol])) * r.uniform(0.7, 1.0)
        i = n_of(t)
        g = g[:len(out) - i]
        out[i:i + len(g)] += g
        t += 1.0 / float(np.interp(t, [p[0] for p in pts], [p[1] for p in pts]))
    return out * 0.7


def spanner(r, f=245, ring=1.0):
    """A two-meter drop-forged spanner on something solid."""
    return mix(strike(r, "steel", f, 1.0, 0.9, 0.28 * ring, 0.008), strike(r, "iron", f * 0.62, 0.7, 0.8, 0.35 * ring) * 0.8, thump(0.3, 150, 48, 0.09) * 1.1, smack(r, 0.05, 600, 7500, 0.009) * 0.8)


def nuts(r, d=0.6):
    """Nuts and washers all over the deck."""
    return scatter(r, d, [(0, 40), (d, 7)], lambda q: strike(q, "steel", q.uniform(1300, 2700), 0.14, 0.8, 0.13), [(0, 0.9), (d, 0.3)], 0.5) * 0.4


@sound("attacks/torque", "attack", 3)
def attack(r):
    # Both fists over the cab, then the jaw comes down.
    return room(r, mix(whoosh(r, 0.18, 130, 640, 0.8, 1.0, 0.8) * 0.8, at(cut(spanner(r, 262 * r.uniform(0.94, 1.06), 0.4), 0.42, 0.2), 0.035), at(engine(r, 0.25, 34, [(0, 0.8), (0.25, 0)]), 0.02) * 0.4), "deck")


@sound("champions/torque_q")
def spanner_swing(r):
    # The sweep runs from 0.02 to 0.18 s with the engine leaning into it; the deck tears up under the jaw.
    rev = engine(r, 0.62, line(0.62, (0, 34), (0.16, 78), (0.62, 30)), [(0, 0.6), (0.14, 1), (0.62, 0)]) * 0.7
    scrape = scatter(r, 0.2, 190, lambda q: strike(q, "plate", q.uniform(500, 1900), 0.05, 0.9, 0.2), [(0, 0.2), (0.12, 1), (0.2, 0.5)], 0.5) * 0.5
    return room(r, mix(rev, whoosh(r, 0.28, 130, 900, 0.5, 0.9, 1.0) * 1.3, at(scrape, 0.03), at(spanner(r, 205, 0.7), 0.13) * 0.75, at(rubble(r, 0.4, 420), 0.1) * 0.5, at(nuts(r, 0.6), 0.18)), "deck")


@sound("champions/torque_q_impact", "hit", 2)
def spanner_swing_hit(r):
    return room(r, mix(spanner(r, 290, 0.9), strike(r, "plate", 210, 0.4, 0.8, 0.5) * 0.6, at(nuts(r, 0.4), 0.04) * 0.8), "deck")


@sound("champions/torque_w")
def clutch(r):
    # The lever goes over at 0.085 s, the plates bite, and two ring gears grind against each other and hold.
    lever = mix(strike(r, "plate", 310, 0.35, 0.8, 0.4), strike(r, "iron", 200, 0.4, 0.8, 0.25) * 0.7, thump(0.2, 145, 60, 0.05))
    bite = groan(r, 0.4, glide(0.4, 190, 62), 0.6, [(0, 1), (0.4, 0)], (280, 640, 1400)) * 0.8
    d = 1.3
    hold = mix(gears(r, d, [(0, 40), (d, 15)], 430, [(0, 1), (0.5, 0.7), (d, 0.15)]) * 0.75, engine(r, d, line(d, (0, 44), (0.25, 21), (d, 17)), [(0, 0.9), (d, 0.0)]) * 0.55)
    return room(r, mix(scatter(r, 0.07, 60, lambda q: strike(q, "steel", 900, 0.05, 0.7, 0.05)) * 0.4, at(lever, 0.075), at(bite, 0.09), at(hold, 0.1)), "deck")


@sound("champions/torque_e")
def lug_wrench(r):
    # The jaw closes on them at 0.09 s, he hauls them over his shoulder, and they come down at 0.5 s.
    grab = mix(strike(r, "steel", 340, 0.4, 0.9, 0.2), strike(r, "plate", 270, 0.3, 0.8, 0.35) * 0.7, smack(r, 0.04, 700, 6000, 0.008))
    ratchet = gears(r, 0.36, [(0, 22), (0.36, 48)], 610, [(0, 0.6), (0.36, 1)])
    haul = engine(r, 0.45, line(0.45, (0, 26), (0.4, 62), (0.45, 50)), [(0, 0.4), (0.38, 1), (0.45, 0)]) * 0.75
    down = mix(boom(r, 0.6, 128, 40, 0.15), strike(r, "plate", 165, 0.5, 0.7, 0.5) * 0.8, smack(r, 0.06, 300, 4500, 0.013), at(nuts(r, 0.4), 0.05) * 0.5)
    return room(r, mix(whoosh(r, 0.1, 200, 900, 0.5) * 1.1, at(grab, 0.075), at(ratchet, 0.11) * 0.8, at(haul, 0.08), at(whoosh(r, 0.36, 130, 760, 0.65, 0.9, 0.9), 0.14), at(down, 0.5) * 1.1), "deck")


@sound("champions/torque_r", "ult")
def redline(r):
    # Exhaust caps fly open, the stamp lands at 0.34 s, and the engine screams up to the redline and stays there.
    d = 2.2
    f = line(d, (0, 24), (0.12, 52), (0.3, 40), (0.95, 150), (1.05, 128), (1.2, 156), (1.35, 134), (1.6, 150), (d, 96))
    eng = engine(r, d, f, [(0, 0.7), (0.3, 0.8), (0.9, 1), (1.6, 0.8), (d, 0)], 1.0)
    pipes = fire(r, d, 1.2, [(0, 0.4), (0.1, 0.9), (0.3, 0.5), (0.9, 0.9), (1.6, 0.5), (d, 0)], 1.0) * 0.6
    wheel = tone(line(d, (0, 90), (1.0, 620), (d, 560))) * slow(r, d, 12, 0.6, 1.0) * line(d, (0, 0), (0.9, 0.16), (d, 0))
    stamp = mix(boom(r, 0.7, 118, 38, 0.17), strike(r, "plate", 140, 0.6, 0.7, 0.6) * 0.8)
    pops = mix(*[at(mix(ignite(r, 0.16, 0.6), smack(r, 0.05, 400, 5000, 0.01)), t) * 0.5 for t in (0.05, 0.12, 1.02, 1.32)])
    return room(r, mix(eng * 0.95, pipes, wheel, at(stamp, 0.33) * 0.9, pops), "hangar", 0.16)


@sound("champions/torque_r_impact", "hit", 2)
def redline_hit(r):
    # Every blow at the redline kicks the exhaust open.
    return room(r, mix(ignite(r, 0.3, 0.8) * 1.0, spanner(r, 330, 0.4) * 0.6, engine(r, 0.22, 95, [(0, 1), (0.22, 0)], 1.0) * 0.5, at(fire(r, 0.3, 0.6, [(0, 0.8), (0.3, 0)]), 0.02) * 0.6), "tight")


@sound("champions/torque_passive", "soft")
def flywheel(r):
    # The wheel lets its stored turns go.
    d = 0.5
    spin = tone(glide(d, 620, 190, 0.7)) * decay(d, 0.2, 0.01) * 0.35
    return room(r, mix(gears(r, d, [(0, 70), (d, 18)], 700, [(0, 1), (d, 0.2)]) * 0.8, spin, strike(r, "iron", 260, 0.3, 0.7, 0.2) * 0.5), "tight")


@sound("bodies/torque_loop", "loop", 1, True)
def idle(r):
    # Ticking over: a slow, loping diesel and the flywheel going round.
    d = 6.6
    return mix(hp(engine(r, d, 13.0, None, 0.35), 150) * slow(r, d, 1.2, 0.75, 1.0), bp(pink(r, d), 220, 700) * 0.3, bp(white(r, d), 900, 1800) * slow(r, d, 2.2, 0.0, 0.14))


@sound("champions/torque_fall", "land")
def fall(r):
    # His death: the engine stalls, the frame pitches down at 1.0 s, and the flywheel coasts until 1.3 s.
    stall = engine(r, 1.0, line(1.0, (0, 30), (0.4, 15), (0.7, 9), (1.0, 5)), [(0, 0.9), (0.8, 0.7), (1.0, 0.4)]) * 0.8
    coast = gears(r, 1.32, [(0, 34), (0.9, 16), (1.32, 4)], 520, [(0, 0.4), (1.32, 0.5)]) * 0.6
    down = mix(boom(r, 0.9, 112, 36, 0.22), strike(r, "plate", 128, 0.8, 0.7, 0.7), at(spanner(r, 215, 1.0), 0.05) * 0.8)
    return room(r, mix(stall, coast, at(down, 1.0), at(nuts(r, 0.7), 1.08), at(strike(r, "plate", 240, 0.3, 0.6, 0.4), 1.24) * 0.4, at(gas(r, 0.7, 1600, 0.8, [(0, 0.8), (0.7, 0)]), 1.1) * 0.3), "deck", 0.2)
