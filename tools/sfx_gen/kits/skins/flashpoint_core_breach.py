"""Core Breach (Flashpoint): a steady hum, a counter that clicks faster, and a
deep drop. The hum is clean while the suit is whole and gets a second, sour
voice once the core is open. Slots and timing are Flashpoint's own
(kits/flashpoint.py)."""
from build import sound
from studio import *
from kits.skins._burning import *

ID = "skins/flashpoint_core_breach"


def hum(d, f=120.0, amp=None, sour=0.0):
    """The core running: a transformer's clean chord. `sour` puts a voice beside it that beats."""
    x = np.zeros(n_of(d))
    for q, a in ((1, 0.5), (2, 0.5), (3, 0.22), (4, 0.2), (6, 0.1)):
        x += tone(f * q if np.isscalar(f) else f * q, d) * a
        x += tone(f * q * (1.045 if q < 4 else 0.97), d) * a * 0.6 * sour
    return x * 0.6 * (line(d, *amp) if amp else 1.0)


def click(r, f=2600, a=1.0):
    """The counter: one dry tick."""
    return mix(bp(white(r, 0.012), 1700, 8000) * decay(0.012, 0.0012, 0.0002) * 3.2, strike(r, "wood", f, 0.03, 1.0, 0.25) * 0.6) * a


def counter(r, d, first=8.0, last=60.0, power=1.6):
    """Clicks that come faster and faster, never quite even."""
    out, t = [np.zeros(n_of(d))], 0.0
    while t < d - 0.02:
        k = (t / d) ** power
        out.append(at(click(r, 2600 * r.uniform(0.95, 1.05), 0.6 + 0.4 * k), t))
        t += r.uniform(0.7, 1.3) / (first * (last / first) ** k)
    return mix(*out)


def shield(r, f=520, d=0.5, ring=0.5):
    """A ring shield closing: a round, smooth metal note."""
    return mix(strike(r, "steel", f, d, 0.7, ring), strike(r, "steel", f * 1.5, d, 0.6, ring * 0.7) * 0.5, thud(0.14, 220, 110, 0.03) * 0.5)


@sound(ID + "_attack", "attack", 3)
def attack(r):
    f = 240 * r.uniform(0.95, 1.06)
    return fit(room(r, mix(click(r) * 0.8, at(hum(0.2, glide(0.2, f, f * 0.55), [(0, 0), (0.01, 1), (0.2, 0)]), 0.01) * 1.1, at(thud(0.15, 210, 80, 0.04), 0.012), at(click(r, 2100, 0.5), 0.09)), "tight"), 0.27)


# Open Core: the shot is a piece of the core, and the counter hears it.
@sound(ID + "_attack_3", "attack", 2)
def attack_open(r):
    f = 205 * r.uniform(0.96, 1.05)
    return fit(room(r, mix(hum(0.3, glide(0.3, f * 1.4, f * 0.4), [(0, 0), (0.008, 1), (0.3, 0)], 0.8) * 1.2, thud(0.26, 180, 50, 0.07) * 1.1, smack(r, 0.05, 900, 8000, 0.009) * 0.7, counter(r, 0.24, 60, 22, 1.0) * 0.8), "tight"), 0.36)


@sound(ID + "_q")
def vent_flare(r):
    # The counter runs up until the flare at 0.7 s.
    d = 0.74
    return fit(room(r, mix(shield(r, 420, 0.3, 0.2) * 0.8, counter(r, 0.7, 9, 55), hum(d, glide(d, 120, 185, 2.0), [(0, 0.1), (0.68, 1), (d, 0)]) * 0.9, gas(r, d, 2600, 0.8, [(0, 0), (0.05, 0.5), (0.7, 1), (d, 0)]) * 0.3), "deck"), 0.86)


@sound(ID + "_q_land", "land")
def vent_flare_land(r):
    return fit(room(r, mix(smack(r, 0.08, 400, 6000, 0.014), drop(0.8, 170, 44, 0.2), gas(r, 0.7, 2100, 0.7, [(0, 1), (0.7, 0)]) * 0.5, shield(r, 330, 0.7, 0.5) * 0.7, hum(0.6, glide(0.6, 240, 120), [(0, 1), (0.6, 0)], 0.4) * 0.6), "deck"), 0.98)


@sound(ID + "_w")
def plasma_bolt(r):
    # A two-handed shove at 0.03 s sends a piece of the core off, humming lower as it goes.
    d = 0.55
    return fit(room(r, mix(click(r), at(mix(thud(0.3, 180, 56, 0.09), smack(r, 0.05, 600, 6500, 0.01) * 0.6, hum(d, glide(d, 300, 110, 0.7), [(0, 1), (0.15, 0.7), (d, 0)], 0.5) * 1.1, whoosh(r, 0.35, 350, 1600, 0.25) * 0.5), 0.025)), "deck"), 0.64)


@sound(ID + "_w_impact", "hit", 2)
def plasma_bolt_hit(r):
    return fit(room(r, mix(smack(r, 0.07, 700, 8000, 0.012), drop(0.4, 260, 55, 0.11, 0.07), hum(0.3, glide(0.3, 420, 150), [(0, 1), (0.3, 0)], 1.0) * 0.6, at(counter(r, 0.32, 50, 10, 0.8), 0.04) * 0.8), "deck"), 0.5)


@sound(ID + "_e")
def heat_shield(r):
    # Three rings close round her, each a step higher, and hold on a hum.
    rings = mix(*[at(shield(r, f, 0.6, 0.5), t) for f, t in ((392, 0.03), (523, 0.13), (659, 0.22))])
    return fit(room(r, mix(rings, whoosh(r, 0.4, 200, 1200, 0.5, 0.9, 0.6) * 0.6, at(hum(1.0, 131, [(0, 0), (0.15, 1), (0.6, 0.5), (1.0, 0)]), 0.15) * 0.8), "deck"), 1.25)


def _meltdown(r, sour):
    d = 1.02
    vents = gas(r, d, 3000, 0.7, [(0, 0.2), (0.9, 1), (d, 0.2)], 0.6) * 0.35
    core = hum(d, glide(d, 82, 330, 1.8), [(0, 0.4), (0.95, 1), (d, 0)], sour)
    return mix(shield(r, 262, 0.4, 0.3), counter(r, 0.98, 7, 95 + 40 * sour, 1.4) * 1.1, core, vents, lp(pink(r, d), 150, 3) * line(d, (0, 0.3), (0.95, 2.0), (d, 0)))


@sound(ID + "_r", "ult")
def core_meltdown(r):
    # One second of counter, faster and faster, and then it stops counting.
    return fit(_meltdown(r, 0.3), 1.02, 0.04)


@sound(ID + "_r_3", "ult")
def core_meltdown_open(r):
    return fit(mix(_meltdown(r, 1.0), tone(glide(1.02, 520, 1560, 1.6)) * line(1.02, (0, 0), (0.95, 0.2), (1.02, 0))), 1.02, 0.04)


@sound(ID + "_r_land", "ult_land")
def core_meltdown_land(r):
    # The deep drop.
    return fit(room(r, mix(smack(r, 0.1, 220, 7000, 0.018), burst(r, 1.0, 120, 32, 0.25), drop(1.5, 170, 29, 0.5, 0.22) * 1.2, shield(r, 196, 1.0, 0.8) * 0.6, at(counter(r, 0.8, 45, 5, 0.7), 0.2) * 0.4), "hangar", 0.18), 1.7)


@sound(ID + "_r_land_3", "ult_land")
def core_meltdown_land_open(r):
    return fit(room(r, mix(smack(r, 0.12, 200, 7500, 0.022), burst(r, 1.2, 125, 28, 0.32) * 1.1, drop(2.0, 230, 27, 0.7, 0.34) * 1.4, hum(1.4, glide(1.4, 330, 82), [(0, 1), (1.4, 0)], 1.0) * 0.6, *[at(shield(r, f, 0.9, 0.7), 0.05 * i) * 0.5 for i, f in enumerate((262, 196, 147))], at(counter(r, 1.0, 60, 5, 0.7), 0.25) * 0.4), "hangar", 0.2), 2.1)


@sound(ID + "_passive", "soft", 2)
def residual_heat(r):
    return fit(room(r, mix(counter(r, 0.34, 40, 12, 0.7), hum(0.3, 175, [(0, 0), (0.03, 1), (0.3, 0)]) * 0.5), "tight"), 0.38)


@sound(ID + "_loop", "loop", 1, True)
def steady(r):
    # The hum that never changes, and a counter with nothing to say yet.
    d = 2.6
    return mix(hum(d, 120.0) * slow(r, d, 1.0, 0.8, 1.0), *[at(click(r, 2600, 0.35), t) for t in (0.8, 1.23, 1.9)])[:n_of(d)]


@sound(ID + "_fall", "land")
def fall(r):
    # The core runs down and is dark at 0.8 s; three rings land round her at 0.86, 1.01 and 1.16 s,
    # she is on her side at 1.17 s, and each ring rolls flat, faster and faster, like a coin.
    down = hum(0.82, glide(0.82, 175, 46, 1.4), [(0, 0.8), (0.4, 0.8), (0.8, 0.15), (0.82, 0)], 0.6)

    def coin(f):
        ts = [0.42 * (1 - 0.74 ** i) for i in range(9)]
        return mix(*[at(shield(r, f * (1 + 0.02 * i), 0.24, 0.3), t) * 0.84 ** i for i, t in enumerate(ts)])
    rings = mix(*[at(coin(f), t) for f, t in ((659, 0.86), (523, 1.01), (392, 1.16))])
    body = mix(thud(0.35, 112, 44, 0.09) * 1.2, plate(r, 230) * 0.5, cloth(r, 0.25, 1.0))
    return fit(room(r, mix(down, counter(r, 0.75, 34, 5, 0.6) * 0.8, at(mix(click(r), drop(0.5, 100, 36, 0.14) * 0.6), 0.8), at(body, 1.17), rings * 0.55), "deck"), 1.95)
