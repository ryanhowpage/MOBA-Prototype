"""Recalls: the 12 ways a Voyager channels one and the 8 ways it leaves
(visuals/voyager_moments.gd CHANNELS and DEPARTS).

A channel outlasts the whole recall (8 s; 6 s in The Spire) and grows with the
effect, so you can hear how far along it is; the game stops it on a cancel or a
departure. The extra half second is for Voyagers pitched a little higher. The relay
pad under everyone is the same machine, with the Voyager's own way on top."""
from build import sound
from studio import *

D = 8.6
UP = [(0, 0.0), (0.12, 0.35), (4.0, 0.55), (7.8, 1.0), (D, 0.0)]


def pad(r, x):
    """The relay pad charging: a transformer, its fan, and the deck humming."""
    f = line(D, (0, 50), (D, 66))
    hum = lp(tone(f, shape="saw"), 420) * 0.45 + tone(f * 2) * 0.25
    fan = motor(r, D, line(D, (0, 12), (1.0, 24), (D, 44)), 4, 0.2, [(0, 0), (0.6, 1), (D, 1)]) * 0.16
    click = mix(strike(r, "plate", 310, 0.2, 0.6, 0.3), thump(0.15, 140, 70, 0.04)) * 0.3
    y = mix((hum + fan) * line(D, *UP) * 0.55, x[:n_of(D)] * line(D, (0, 1), (D - 0.35, 1), (D, 0)), click)
    return room(r, y, "deck", 0.1)


def beats(first, last, end=D - 0.4):
    """Times that come closer together, as the channel's effect speeds up."""
    t = 0.12
    while t < end:
        yield t, t / D
        t += first + (last - first) * t / D


@sound("moments/chan_beam", -13.0)
def beam(r):  # a column of light bearing down
    f = line(D, (0, 98), (D, 147))
    x = plasma(r, D, f, 0.12, UP, 3) * 0.8
    return pad(r, mix(x, swell(r, D, (196, 294, 392), UP, 1300) * 0.8, shimmer(r, D - 0.6, (1175, 1568), UP, 9, "bell") * 0.4))


@sound("moments/chan_helix", -13.0)
def helix(r):  # two strands winding up the body, faster and faster
    notes = (294, 349, 440, 523, 587, 698)
    out = [at(strike(r, "wood" if i % 2 else "glass", notes[i % 6] * (2 if i % 2 else 1), 0.35, 0.4, 0.5), t) * (0.3 + 0.5 * p) for i, (t, p) in enumerate(beats(0.34, 0.13))]
    return pad(r, mix(*out, whoosh(r, D, 240, 700, 0.9, 1.2, 0.5, 1.0) * 0.35))


@sound("moments/chan_orbit", -13.0)
def orbit(r):  # something heavy circling the chest, drawing in
    turn = np.sin(np.cumsum(line(D, (0, 0.9), (D, 3.6))) / SR * 2 * np.pi)
    air = sweep_filter(pink(r, D), 420 + 260 * turn, 1.6) * (0.35 + 0.65 * (0.5 + 0.5 * turn) ** 2) * line(D, *UP) * 2.4
    return pad(r, mix(air, tone(line(D, (0, 110), (D, 147))) * (0.6 + 0.4 * turn) * line(D, *UP) * 0.3))


@sound("moments/chan_rain", -13.0)
def rain(r):  # small bright things falling on the pad
    drops = scatter(r, D - 0.7, [(0, 9), (D, 34)], lambda q: strike(q, q.choice(["glass", "steel", "plate"]), q.uniform(500, 1900), 0.16, 0.6, 0.18), UP, 0.5)
    return pad(r, mix(drops * 0.9, bp(pink(r, D), 700, 3200) * line(D, *UP) * 0.25))


@sound("moments/chan_stack", -13.0)
def stack(r):  # four rings lock on, one at a time, each with a clank
    out = []
    for i, f in enumerate((147, 196, 247, 294)):
        t = 0.25 + 2.0 * i
        out += [at(mix(strike(r, "plate", f * 1.5, 0.45, 0.7, 0.5), thump(0.2, 130, 60, 0.05) * 0.7, strike(r, "steel", f * 6, 0.12, 0.8, 0.1) * 0.3), t) * (0.6 + 0.12 * i),
                at(lp(tone(f, D - t, "saw"), 700) * line(D - t, (0, 0), (0.1, 0.5), (D - t - 0.3, 0.7), (D - t, 0)), t) * 0.16]
    return pad(r, mix(*out))


@sound("moments/chan_vortex", -13.0)
def vortex(r):  # wind drawn in from a wide ring, tightening
    f = line(D, (0, 260), (D, 900)) * (1 + 0.45 * np.sin(np.cumsum(line(D, (0, 1.2), (D, 5.0))) / SR * 2 * np.pi))
    return pad(r, mix(sweep_filter(pink(r, D), f, 1.5) * line(D, *UP) * 2.4, bp(pink(r, D), 70, 210) * slow(r, D, 3, 0.4, 1.0) * line(D, *UP) * 1.3))


@sound("moments/chan_pulse", -13.0)
def pulse(r):  # sonar: a struck hull, closer and closer
    out = [at(mix(strike(r, "bell", 523, 0.8, 0.35, 0.22), thump(0.16, 120, 62, 0.04) * 0.6), t) * (0.45 + 0.4 * p) for t, p in beats(0.9, 0.3)]
    return pad(r, mix(*out))


@sound("moments/chan_cage", -13.0)
def cage(r):  # bars ratchet up around the body
    out = [at(mix(strike(r, "iron", 190 * (1 + 0.5 * p), 0.3, 0.8, 0.12), strike(r, "steel", 1250, 0.06, 0.9, 0.05) * 0.5), t) * (0.4 + 0.4 * p) for t, p in beats(0.5, 0.24)]
    return pad(r, mix(*out, groan(r, D, line(D, (0, 24), (D, 40)), 0.6, UP, (150, 340, 760)) * 0.25))


@sound("moments/chan_halo", -13.0)
def halo(r):  # a turning seal overhead: glass and a held chord
    return pad(r, mix(swell(r, D, (262, 330, 392, 523), UP, 1500) * 1.0, shimmer(r, D - 0.6, (1047, 1319, 1568), UP, 12) * 0.7))


@sound("moments/chan_shell", -13.0)
def shell(r):  # a heavy shell closing: a door that never stops sliding
    grind = drill(r, D, line(D, (0, 3), (D, 7)), 0.5, UP) * 0.4
    return pad(r, mix(lp(grind, 1500), groan(r, D, line(D, (0, 30), (D, 52)), 0.5, UP, (110, 260, 540)) * 0.6, lp(tone(line(D, (0, 73), (D, 98)), shape="saw"), 300) * line(D, *UP) * 0.4))


@sound("moments/chan_fountain", -13.0)
def fountain(r):  # a jet of steam and grit from the pad, pulsing taller
    throb = 0.7 + 0.3 * np.sin(2 * np.pi * 11 / (2 * np.pi) * tt(D))
    jet = gas(r, D, line(D, (0, 900), (D, 2100)), 0.7, UP, 0.5) * throb * 0.55
    return pad(r, mix(jet, bp(pink(r, D), 110, 420) * throb * line(D, *UP) * 1.3, scatter(r, D - 0.7, [(0, 8), (D, 28)], lambda q: strike(q, "stone", q.uniform(500, 1600), 0.08, 0.7, 0.7), UP) * 0.4))


@sound("moments/chan_arcs", -13.0)
def arcs(r):  # sparks jump from the pad's edge to the body, more and more
    gate = np.clip(slow(r, D, 7, -0.9, 1.0) + line(D, (0, 0.1), (D, 0.6)), 0, 1)
    return pad(r, mix(arc(r, D, 0.8, UP) * gate * 0.9, tone(line(D, (0, 100), (D, 120)), shape="saw") * lp(gate, 20) * line(D, *UP) * 0.08))


# ------------------------------------------------------------------ leaving

@sound("moments/out_pillar", -11.5)
def pillar(r):  # a column of light goes straight up
    return room(r, mix(thump(0.5, 125, 44, 0.16), whoosh(r, 0.85, 300, 2200, 0.35, 1.0, 0.7, 1.3), plasma(r, 0.7, glide(0.7, 110, 220), 0.3, [(0, 1), (0.7, 0)]) * 0.45,
                       strike(r, "bell", 392, 0.9, 0.4, 0.3) * 0.35), "hangar")


@sound("moments/out_implode", -11.5)
def implode(r):  # drawn into the chest, then a pop at 0.33 s
    return room(r, mix(suck(r, 0.33, 150, 2000, 2.0) * 1.2, at(mix(thump(0.25, 180, 60, 0.06), smack(r, 0.05, 500, 6500, 0.01), strike(r, "glass", 700, 0.4, 0.6, 0.3) * 0.4), 0.325)), "deck")


@sound("moments/out_shatter", -11.5)
def shatter(r):  # the outline breaks into pieces and flies apart
    return room(r, mix(smack(r, 0.06, 500, 8000, 0.012) * 0.8, strike(r, "glass", 880, 0.6, 0.9, 0.45) * 0.7, at(shards(r, 0.65, [(0, 75), (0.65, 6)], 1900, None, 0.8, "glass"), 0.02) * 1.2, thump(0.2, 140, 70, 0.05) * 0.6), "deck")


@sound("moments/out_sink", -11.5)
def sink(r):  # down through a hatch in the deck, which shuts
    slide = whoosh(r, 0.45, 900, 220, 0.3, 1.1, 0.8)
    return room(r, mix(strike(r, "plate", 260, 0.25, 0.6, 0.3) * 0.5, slide, at(mix(strike(r, "iron", 118, 0.6, 0.7, 0.3), thump(0.35, 110, 42, 0.1)), 0.42)), "deck")


@sound("moments/out_launch", -11.5)
def launch(r):  # a rocket leaving, gone in half a second
    d = 0.75
    return room(r, mix(ignite(r, 0.4, 0.8), fire(r, d, 1.2, [(0, 1), (0.25, 0.8), (d, 0)], 0.8) * 0.8, gas(r, d, glide(d, 900, 3800), 0.7, [(0, 0.6), (0.3, 1), (d, 0)]) * 0.35), "hangar")


@sound("moments/out_bloom", -11.5)
def bloom(r):  # opens out flat across the deck like a flower
    notes = (294, 370, 440, 587, 740)
    return room(r, mix(*[at(strike(r, "bell", f, 0.8, 0.3, 0.3), 0.045 * i) * 0.45 for i, f in enumerate(notes)], whoosh(r, 0.7, 260, 1100, 0.3, 0.9, 0.7, 1.4) * 0.8, cloth(r, 0.35, 0.4) * 0.5), "deck")


@sound("moments/out_fold", -11.5)
def fold(r):  # the shell claps flat (0.3 s) and seals
    clap = mix(strike(r, "plate", 230, 0.4, 0.8, 0.4), smack(r, 0.05, 300, 4500, 0.012), thump(0.25, 140, 55, 0.07))
    return room(r, mix(groan(r, 0.3, glide(0.3, 40, 90), 0.5, [(0, 0.3), (0.28, 1), (0.3, 0)], (190, 430, 900)) * 0.5, whoosh(r, 0.32, 260, 1300, 0.85, 1.2, 0.5) * 0.6, at(clap, 0.29),
                       at(gas(r, 0.4, 2600, 0.8, [(0, 0.8), (0.4, 0)]), 0.33) * 0.2), "deck")


@sound("moments/out_blink", -12.0)
def blink(r):  # gone between two frames: a snap, and glass left ringing
    return room(r, mix(suck(r, 0.05, 400, 3000, 1.0) * 0.7, at(mix(smack(r, 0.04, 700, 9000, 0.007), thump(0.1, 210, 95, 0.025) * 0.8, strike(r, "glass", 1175, 0.6, 0.5, 0.3) * 0.5), 0.05)), "deck")
