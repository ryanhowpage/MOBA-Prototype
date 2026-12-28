"""Salvor: a salvage tug on legs. A winch and its pawl, wire rope that sings when it goes tight, and a magnet."""
from build import sound
from studio import *


def winch(r, d=0.5, rate=40, f=720, amp=None):
    """The drum turning past its pawl: clack after clack, a little uneven. `rate` is
    clacks a second, a number or a curve of (seconds, value) points."""
    pts = rate if isinstance(rate, list) else [(0, rate), (d, rate)]
    vol = amp or [(0, 1), (d, 1)]
    out, t = np.zeros(n_of(d + 0.1)), 0.0
    while t < d:
        g = mix(strike(r, "steel", f * r.uniform(0.96, 1.04), 0.07, 0.85, 0.07), strike(r, "plate", f * 0.45, 0.07, 0.6, 0.15) * 0.8)
        g = g * float(np.interp(t, [p[0] for p in vol], [p[1] for p in vol])) * r.uniform(0.8, 1.0)
        i = n_of(t)
        g = g[:len(out) - i]
        out[i:i + len(g)] += g
        t += 1.0 / float(np.interp(t, [p[0] for p in pts], [p[1] for p in pts])) * r.uniform(0.93, 1.07)
    return out


def motor(r, d, a=70, b=140, amp=None):
    """The winch's gearmotor under load."""
    f = glide(d, a, b) * slow(r, d, 6, 0.98, 1.02)
    x = tone(f, shape="saw") + 0.5 * tone(f * 5.02, shape="square") * 0.5
    return lp(x, 1500) * (line(d, *amp) if amp else bell(d, 0.4, 0.8)) * 0.55


def twang(r, d=0.6, f=150, tau=0.16):
    """Wire rope snapping tight: high notes run down the cable first."""
    t = tt(d)
    fall_ = f + 2600 / (1 + t / 0.010) ** 1.4
    return mix((tone(fall_) + 0.5 * tone(fall_ * 1.51)) * decay(d, tau, 0.001) * 0.6, strike(r, "steel", f * 1.5, d, 0.8, 0.45) * 0.6)


def hook(r, f=330, ring=1.0):
    """A forged tow hook hitting something."""
    return mix(strike(r, "iron", f, 0.6, 0.9, 0.5 * ring), strike(r, "steel", f * 2.1, 0.4, 0.9, 0.2 * ring) * 0.4, thump(0.2, 160, 60, 0.055) * 0.9, smack(r, 0.04, 800, 7000, 0.008) * 0.7)


def magnet(r, d=0.6, f=100):
    """A lifting magnet's hum, thick with odd harmonics."""
    return lp(tone(np.full(n_of(d), f) * slow(r, d, 5, 0.99, 1.01), shape="square"), 1300) * bell(d, 0.25, 0.9) * 0.5


@sound("attacks/salvor", "attack", 3)
def attack(r):
    # The hook swings round on its short line and bites.
    return room(r, mix(whoosh(r, 0.17, 220, 980, 0.8, 1.3, 0.5) * 0.7, chain(r, 0.12, 40, 2300, 0.8) * 0.4, at(hook(r, 300 * r.uniform(0.93, 1.07), 0.5), 0.035), at(chain(r, 0.2, 30, 2100, 0.9, [(0, 1), (0.2, 0.2)]), 0.06) * 0.35), "deck")


@sound("champions/salvor_q")
def tow_line(r):
    # An underarm whip, the hook leaves at 0.05 s and the drum screams as it pays out; two tugs from 0.2 s.
    out = winch(r, 0.42, [(0, 95), (0.42, 45)], 860, [(0, 0.5), (0.1, 1), (0.42, 0.3)])
    whirr = motor(r, 0.42, 260, 150, [(0, 0), (0.06, 1), (0.42, 0)]) * 0.6
    return room(r, mix(whoosh(r, 0.3, 260, 1500, 0.3, 1.2) * 1.0, at(hook(r, 420, 0.4), 0.02) * 0.4, at(out, 0.05) * 0.8, at(whirr, 0.05), at(twang(r, 0.5, 170, 0.1), 0.40) * 0.45, at(winch(r, 0.24, 26, 640), 0.46) * 0.5), "deck")


@sound("champions/salvor_q_impact", "hit", 2)
def tow_line_hit(r):
    # The hook takes, the cable goes tight and sings.
    return room(r, mix(hook(r, 280, 0.9), at(twang(r, 0.6, 140, 0.17), 0.02) * 0.9, at(magnet(r, 0.3, 120), 0.02) * 0.4, at(winch(r, 0.3, 34, 700), 0.09) * 0.45), "deck")


@sound("champions/salvor_w")
def hull_patch(r):
    # Slaps the plate to his chest at 0.07 s and runs a bead round it.
    slap = mix(strike(r, "plate", 198, 0.7, 0.6, 0.7), thump(0.28, 145, 58, 0.08), smack(r, 0.05, 400, 5000, 0.01) * 0.8)
    d = 0.62
    torch = (np.abs(tone(60.0, d)) ** 0.5 * bp(white(r, d), 1300, 6800) * slow(r, d, 30, 0.2, 1.0) * 1.5 + gas(r, d, 3800, 0.9) * 0.25) * line(d, (0, 0), (0.03, 1), (0.45, 0.8), (d, 0))
    taps = mix(at(strike(r, "plate", 262, 0.4, 0.8, 0.4), 0.22) * 0.6, at(strike(r, "plate", 311, 0.4, 0.8, 0.4), 0.38) * 0.55, at(strike(r, "plate", 233, 0.5, 0.8, 0.5), 0.6) * 0.5)
    return room(r, mix(whoosh(r, 0.08, 300, 900, 0.8) * 0.4, at(slap, 0.06), at(torch, 0.1) * 0.75, taps), "deck")


@sound("champions/salvor_e")
def magclamp(r):
    # Drops into a squat, fists on the deck at 0.075 s, and the coils load until the jaws close at 0.25 s.
    fists = mix(thump(0.3, 140, 48, 0.09), strike(r, "plate", 160, 0.4, 0.6, 0.4) * 0.8)
    d = 0.27
    load = mix(tone(glide(d, 60, 240, 1.4), shape="square") * 0.3, tone(glide(d, 180, 720, 1.4), shape="saw") * 0.16) * line(d, (0, 0.2), (0.24, 1), (d, 0))
    open_ = scatter(r, 0.22, 50, lambda q: strike(q, "steel", q.uniform(600, 1100), 0.07, 0.8, 0.12), [(0, 1), (0.22, 0.4)], 0.4) * 0.5
    return room(r, mix(at(fists, 0.06), lp(load, 2600), open_, chain(r, 0.25, 40, 1700, 1.2) * 0.4), "deck")


@sound("champions/salvor_e_land", "land")
def magclamp_land(r):
    # Eight jaws bite at once, and the magnet holds on for half a second.
    bite = mix(*[at(strike(r, "iron", 250 * r.uniform(0.85, 1.2), 0.5, 0.95, 0.4), 0.004 * i) * 0.42 for i in range(8)])
    return room(r, mix(bite, thump(0.45, 145, 42, 0.12) * 1.2, smack(r, 0.06, 700, 7000, 0.011), at(magnet(r, 0.7, 100), 0.01) * 0.9, at(chain(r, 0.5, [(0, 60), (0.5, 8)], 1600, 1.2, [(0, 1), (0.5, 0.2)]), 0.04) * 0.5), "deck", 0.2)


@sound("champions/salvor_r_charge")
def reel_in_charge(r):
    # The full 1.5 s of holding it: hooks pay out over the deck, the drum turning faster and the motor climbing.
    d = 1.5
    drum = winch(r, d, [(0, 12), (0.8, 30), (d, 58)], 660, [(0, 0.6), (d, 1.0)])
    pull = motor(r, d, 52, 176, [(0, 0.3), (1.2, 1), (1.48, 1), (d, 0.6)])
    drag = scatter(r, d, [(0, 20), (d, 60)], lambda q: strike(q, "plate", q.uniform(500, 1500), 0.07, 0.6, 0.2), [(0, 0.3), (d, 0.8)], 0.5) * 0.3
    rope = groan(r, d, glide(d, 30, 90), 0.5, [(0, 0), (0.6, 0.4), (d, 1)], (300, 700, 1500)) * 0.5
    return room(r, mix(hook(r, 360, 0.3) * 0.4, drum * 0.8, pull, drag, rope, magnet(r, d, 50) * 0.3), "deck")


@sound("champions/salvor_r", "ult")
def reel_in(r):
    # Lets the brake go: everything he has comes home at once, hand over hand.
    d = 0.95
    drum = winch(r, d, [(0, 100), (0.4, 80), (d, 12)], 700, [(0, 1), (0.45, 0.9), (d, 0.2)])
    pull = motor(r, d, 240, 62, [(0, 0.9), (0.45, 0.8), (d, 0)])
    return room(r, mix(smack(r, 0.06, 500, 6000, 0.012), hook(r, 210, 0.6) * 0.8, drum * 1.7, pull * 1.1, twang(r, 0.7, 98, 0.2) * 1.6, at(twang(r, 0.5, 131, 0.15), 0.07) * 0.6, haul_home(r) * 1.1), "hangar", 0.08)


def haul_home(r):
    # Eleven hooks tear in over the deck and arrive together at 0.38 s.
    d = 0.42
    drag = mix(scatter(r, d, [(0, 90), (d, 150)], lambda q: strike(q, "plate", q.uniform(420, 1800), 0.07, 0.8, 0.2), [(0, 0.5), (d, 1)], 0.5) * 0.5, chain(r, d, 80, 1700, 1.2, [(0, 0.5), (d, 1)]) * 0.7)
    air = whoosh(r, 0.44, 180, 1100, 0.88, 0.9, 0.9) * 1.1
    crash = mix(boom(r, 1.0, 122, 36, 0.2) * 0.9, *[at(hook(r, 190 * r.uniform(0.8, 1.6), 0.8), 0.012 * i) * 0.36 for i in range(8)])
    heap = scatter(r, 0.9, [(0, 60), (0.9, 5)], lambda q: strike(q, "plate", q.uniform(300, 1300), 0.12, 0.7, 0.4), [(0, 1), (0.9, 0.2)], 0.6) * 0.5
    return room(r, mix(thump(0.4, 125, 40, 0.10) * 0.45, drag * 0.5, air * 0.55, at(crash, 0.37) * 1.7, at(heap, 0.42), at(chain(r, 0.8, [(0, 60), (0.8, 6)], 1500, 1.3, [(0, 1), (0.8, 0.2)]), 0.4) * 0.6, at(magnet(r, 0.7, 75), 0.36) * 0.6), "hangar", 0.22)


@sound("champions/salvor_passive_plate", "soft", 2)
def scrap_plating(r):
    # A crooked plate slaps on over the last one and two bolts are run home.
    f = r.uniform(0.94, 1.06)
    bolts = mix(*[at(strike(r, "steel", 880 * f + 90 * i, 0.09, 0.8, 0.09), 0.09 + 0.055 * i) * 0.5 for i in range(2)])
    return room(r, mix(strike(r, "plate", 224 * f, 0.4, 0.7, 0.3), thump(0.2, 135, 60, 0.05) * 0.8, smack(r, 0.04, 500, 5000, 0.008) * 0.6, bolts), "tight")


@sound("champions/salvor_fall", "land")
def fall(r):
    # His death: the drum runs free, the hook hits the deck at 0.96 s, he goes over on it at 1.1 s.
    free = winch(r, 1.25, [(0, 14), (0.4, 46), (1.25, 5)], 700, [(0, 0.5), (0.5, 0.8), (1.25, 0.3)])
    body = mix(thump(0.42, 120, 44, 0.11), strike(r, "plate", 165, 0.6, 0.6, 0.6), smack(r, 0.05, 300, 3000, 0.012) * 0.5)
    return room(r, mix(free * 0.55, at(hook(r, 240, 1.1), 0.96) * 0.9, at(body, 1.1), at(chain(r, 0.7, [(0, 50), (0.7, 5)], 1600, 1.2, [(0, 1), (0.7, 0.2)]), 1.0) * 0.6), "deck")
