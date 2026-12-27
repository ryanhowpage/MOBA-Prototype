"""Nautilus (Infall): the sea in a shell, a low brass pump, creaking brass and
a pearl dropped on it."""
from kits.skins._sea import bubbles, splash, under, wash
from studio import *
from build import sound

ID = "skins/infall_nautilus_"
PEARL = 1046.5


def shell_sea(r, d, amp=None, f=620):
    """The sea you hear in a shell: soft air going round a hollow, never still."""
    turn = 0.6 + 0.4 * np.sin(2 * math.pi * 1.1 * tt(d) - 1.2)
    x = sweep_filter(pink(r, d), f * (0.75 + 0.5 * turn), 2.2) * 1.8 + sweep_filter(pink(r, d), f * 2.4 * (0.8 + 0.4 * turn), 3.0) * 0.6
    return x * (0.55 + 0.45 * turn) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def pump(r, a=1.0, d=0.32):
    """One stroke of a big old brass pump: the piston, the valve, a gulp of water."""
    return mix(thud(d, 150, 62, 0.07) * 1.1, strike(r, "iron", 176, d, 0.35, 0.18) * 0.5, at(strike(r, "plate", 640, 0.12, 0.7, 0.08) * 0.35, 0.05), at(under(bubbles(r, 0.18, 30, 420), 1500) * 0.6, 0.06)) * a


def creak(r, d=0.4, f=95, up=1.35, a=1.0):
    """A riveted brass hatch leaning on its hinge."""
    return groan(r, d, glide(d, f, f * up), 0.5, None, (410, 880, 1720)) * a


def pearl(r, f=PEARL, hops=3, gap=0.13):
    """A pearl let fall on brass: it hops, each hop shorter."""
    out, t = [], 0.0
    for i in range(hops):
        out.append(at(mix(strike(r, "glass", f * (1 + 0.02 * i), 0.4, 0.45, 0.22, 0.004), strike(r, "steel", f * 0.5, 0.2, 0.3, 0.05) * 0.3) * 0.62 ** i, t))
        t += gap * 0.68 ** i
    return mix(*out)


@sound(ID + "attack", "attack", 2)
def attack(r):
    # A brass glove through water, and one small knock of the pump.
    return room(r, mix(whoosh(r, 0.24, 220, 1100, 0.3, 1.0, 0.7) * 0.9, at(mix(pump(r, 0.8, 0.22), strike(r, "plate", 420 * r.uniform(0.95, 1.05), 0.2, 0.6, 0.12) * 0.5), 0.06), at(bubbles(r, 0.18, 34, 900) * 0.6, 0.08)), "tight")


@sound(ID + "q")
def current(r):
    # The current is let out of the shell and sweeps across her.
    return room(r, mix(creak(r, 0.18, 130, 1.5, 0.6), at(wash(r, 0.72, None, 300, 2300, 0.32) * 1.1, 0.06), at(shell_sea(r, 0.7, [(0, 0), (0.1, 1), (0.7, 0)], 520), 0.08) * 0.7, at(thud(0.3, 150, 58, 0.08), 0.15) * 0.8), "deck", 0.14)


@sound(ID + "q_impact", "hit", 2)
def current_hit(r):
    return room(r, mix(splash(r, 0.4, 0.9), pearl(r, PEARL * r.uniform(0.97, 1.03), 2, 0.09) * 0.4), "tight")


@sound(ID + "w")
def slack_water(r):
    # The pump runs down: each stroke further from the last, and a pearl falls at the end.
    strokes = mix(*[at(pump(r, 1.0 - 0.13 * i), t) for i, t in enumerate((0.0, 0.17, 0.42, 0.78))])
    return cut(room(r, mix(strokes, shell_sea(r, 1.15, [(0, 0.5), (0.4, 1), (1.15, 0)], 440) * 0.9, at(creak(r, 0.5, 120, 0.7, 0.45), 0.1), at(pearl(r, PEARL * 0.75, 3), 0.80) * 0.7), "cave", 0.2), 1.35, 0.35)


@sound(ID + "e")
def dive(r):
    # The hatch bangs to and she drops through the water in her shell.
    return room(r, mix(strike(r, "plate", 300, 0.2, 0.7, 0.2) * 0.6, whoosh(r, 0.5, 900, 180, 0.7, 1.1, 0.8), under(bubbles(r, 0.48, [(0, 20), (0.48, 60)], 760), 2400) * 0.9, shell_sea(r, 0.5, [(0, 0.2), (0.42, 1), (0.5, 0)], 700) * 0.6), "deck")


@sound(ID + "e_land", "land")
def dive_land(r):
    return cut(room(r, mix(thud(0.5, 125, 40, 0.14) * 1.3, splash(r, 0.6, 1.5), strike(r, "plate", 175, 0.45, 0.5, 0.3) * 0.6, at(creak(r, 0.3, 80, 1.2, 0.5), 0.12)), "deck"), 0.85, 0.2)


@sound(ID + "r", "ult")
def great_shell(r):
    # The great shell opens on the floor: a groan of brass, the sea pulled in, and the pump under it all.
    d = 1.75
    sea = wash(r, 1.5, [(0, 0), (0.3, 1), (1.0, 0.6), (1.5, 0)], 180, 1500, 0.5)
    low = drive(tone(glide(d, 98, 55)) + 0.6 * tone(glide(d, 147, 83), ph=1.0) + 0.3 * tone(glide(d, 294, 165)), 1.4) * line(d, (0, 0), (0.3, 0.9), (1.1, 0.5), (d, 0)) * 0.5
    beats = mix(*[at(pump(r, 0.9), t) for t in (0.3, 0.72, 1.14)])
    return cut(room(r, mix(suck(r, 0.32, 120, 1700, 2.0) * 0.9, creak(r, 0.7, 62, 1.5, 1.1), at(sea, 0.18) * 1.1, at(low, 0.05), beats, at(burst(r, 0.8, 115, 40, 0.2), 0.3), at(pearl(r, PEARL * 0.5, 4, 0.18), 1.05) * 0.5), "cave", 0.22), 2.0, 0.5)


@sound(ID + "r_cross", "land")
def crossed(r):
    # Someone swam out of the ring: the shell's lip snaps and the water slaps after them.
    return cut(room(r, mix(strike(r, "plate", 230, 0.3, 0.9, 0.3), smack(r, 0.07, 400, 5200, 0.014), splash(r, 0.55, 1.3), burst(r, 0.6, 130, 42, 0.15), at(pearl(r, PEARL, 3, 0.1), 0.08) * 0.55), "cave", 0.12), 0.9, 0.25)


@sound(ID + "fall", "land")
def fall(r):
    # Lamps flicker (0 and 0.26 s), she rolls onto the shell's side by 1.0 s, feelers let go, the hatch falls half shut at 1.41 s.
    flicker = mix(strike(r, "glass", 1900, 0.12, 0.6, 0.05), at(strike(r, "glass", 1700, 0.12, 0.6, 0.05), 0.26)) * 0.4
    down = mix(thud(0.45, 120, 42, 0.12) * 1.2, strike(r, "plate", 190, 0.5, 0.45, 0.4) * 0.7, splash(r, 0.4, 1.4) * 0.4)
    feelers = mix(*[at(under(bubbles(r, 0.08, 40, 500), 1800), 0.93 + 0.13 * i) * (0.6 - 0.07 * i) for i in range(5)])
    hatch = mix(strike(r, "plate", 310, 0.3, 0.6, 0.2), thud(0.2, 170, 74, 0.05) * 0.8)
    return cut(room(r, mix(flicker, shell_sea(r, 1.3, [(0, 0.8), (0.5, 0.6), (1.3, 0)], 480) * 0.7, at(creak(r, 0.6, 105, 0.65, 0.8), 0.34), at(down, 0.99), feelers, at(hatch, 1.40) * 0.6), "cave", 0.14), 1.8, 0.25)
