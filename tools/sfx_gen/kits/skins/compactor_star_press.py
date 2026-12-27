"""Star Press (Compactor): stars go in, diamonds come out. A heavy press beat.
The second form has the hum of space behind it, and the third answers every
star it presses with a glass bell."""
from kits.skins._engines import *

each = forms_of("skins/compactor_star_press")

SIZE = {1: 0.85, 2: 1.05, 3: 1.35}
# The bell of the last form, and the notes above it.
GLASS = [784.0, 1175.0, 1568.0]


def beat(r, form, d=0.5):
    """The press: a plate as heavy as a vault door meets its bed."""
    s = SIZE[form]
    return mix(thud(d, 135 / s, 40, 0.11 * s) * 1.3, strike(r, "iron", 128 / s, d, 0.85, 0.45), strike(r, "plate", 236 / s, d * 0.6, 0.9, 0.3) * 0.5, smack(r, 0.05, 420, 5000, 0.011) * 0.8)


def space(r, form, d, amp=None):
    """The hum of a long way down. The first form has none."""
    if form == 1:
        return np.zeros(1)
    amp = amp or [(0, 0), (d * 0.3, 1), (d, 0)]
    x = tone(np.full(n_of(d), 74.0)) + 0.7 * tone(np.full(n_of(d), 111.3)) + 0.5 * tone(np.full(n_of(d), 148.6)) + 0.3 * tone(np.full(n_of(d), 223.0))
    return (x * slow(r, d, 5, 0.6, 1.0) * 0.4 + bp(pink(r, d), 160, 520) * 0.5) * line(d, *amp) * (0.8 if form == 2 else 1.0)


def bell_(r, form, d=0.8, k=1.0):
    """A star pressed: grit for the early forms, a clean glass bell for the last."""
    if form == 3:
        return mix(strike(r, "glass", GLASS[0] * k, d, 0.6, 0.6, 0.002), strike(r, "glass", GLASS[1] * k, d * 0.7, 0.6, 0.5, 0.002) * 0.5, strike(r, "bell", GLASS[0] * 0.5 * k, d, 0.5, 0.35, 0.002) * 0.35) * 0.8
    return shards(r, 0.25, 40, 1700 * k, [(0, 1), (0.25, 0)], 0.4, "glass") * 0.6


def ram(r, d=0.2, up=True):
    """Oil going into the cylinders."""
    return mix(lp(tone(glide(d, 82, 150) if up else glide(d, 150, 78), shape="saw"), 700) * bell(d, 0.5, 1.0) * 0.45, gas(r, d, 1400, 0.8, [(0, 0.2), (d * 0.5, 1), (d, 0)]) * 0.45)


@each("attack", "attack", 2, (1, 3))
def attack(r, form):
    return room(r, mix(ram(r, 0.1, False) * 0.7, at(beat(r, form, 0.3), 0.04), at(bell_(r, form, 0.35, 1.5), 0.05) * 0.3), "tight")


@each("passive", "soft", 1, (1, 3))
def fed(r, form):
    # Two small strokes and something shining at the end.
    return room(r, mix(beat(r, 1, 0.22) * 0.7, at(beat(r, 1, 0.22), 0.17) * 0.6, at(bell_(r, form, 0.45), 0.2) * 0.6), "deck")


@each("q")
def gem_out(r, form):
    # The ram kicks at 0.045 s and a gem the size of a crate leaves, ringing.
    return room(r, mix(ram(r, 0.1), at(beat(r, form, 0.35), 0.045) * 1.1, at(whoosh(r, 0.42, 260, 1000, 0.25, 1.0, 0.7), 0.06) * 0.6, at(chime(r, [880, 1175] if form < 3 else GLASS, 0.05, 0.4), 0.09) * (0.22 + 0.06 * form), at(space(r, form, 0.6), 0.02) * 0.6), "deck")


@each("q_impact", "hit", 1, (1, 3))
def gem_hit(r, form):
    return room(r, mix(thud(0.3, 140, 46, 0.09) * 1.2, strike(r, "stone", 300, 0.25, 0.9, 1.0) * 0.8, shards(r, 0.35, 50, 1500, [(0, 1), (0.35, 0)], 0.4, "glass") * 0.6, bell_(r, form, 0.4, 1.25) * 0.3), "deck")


@each("q_eat", "cast", 1, (1,))
def gem_back(r, form):
    return room(r, mix(suck(r, 0.16, 200, 1100, 2.0) * 0.5, at(beat(r, 2, 0.45), 0.13), at(chime(r, [784, 988, 1175], 0.05, 0.4), 0.22) * 0.25), "deck")


@each("w", "cast", 1, (1,))
def vault(r, form):
    # The plates part, a soft bed takes them, and it closes like a safe.
    close = mix(thud(0.28, 108, 48, 0.08), strike(r, "iron", 150, 0.35, 0.5, 0.3) * 0.7)
    return room(r, mix(ram(r, 0.26), at(cloth(r, 0.18, 0.7), 0.16) * 0.4, at(close, 0.33) * 1.1, at(strike(r, "steel", 540, 0.15, 0.7, 0.15), 0.41) * 0.35, at(swell(r, 0.55, [147, 220, 294], None, 900), 0.2) * 0.4), "deck")


@each("w_out", "cast", 1, (1,))
def vault_open(r, form):
    return room(r, mix(ram(r, 0.18, False), beat(r, 1, 0.35) * 0.8, at(whoosh(r, 0.32, 260, 1200, 0.35), 0.04) * 0.6, at(chime(r, [588, 784], 0.06, 0.35), 0.06) * 0.2), "deck")


@each("e")
def stroke(r, form):
    # Flung wide, then the plates meet at 0.13 s with a star between them.
    return room(r, mix(ram(r, 0.13) * 0.9, suck(r, 0.14, 160, 1500, 2.2) * 0.5, at(beat(r, form, 0.6), 0.125) * 1.35, at(ignite(r, 0.3, 0.8), 0.13) * 0.35, at(bell_(r, form, 0.75), 0.14) * 0.6, at(space(r, form, 0.6), 0.1) * 0.7), "deck")


@each("e_impact", "hit", 2, (1,))
def pressed(r, form):
    return room(r, mix(thud(0.24, 160, 55, 0.07) * 1.2, strike(r, "iron", r.uniform(280, 330), 0.2, 0.85, 0.2), smack(r, 0.05, 600, 5000, 0.012) * 0.7), "tight")


@each("r", "ult")
def star_in(r, form):
    # Three strokes, each lower, while the star is drawn in; at half a second the press comes down on it.
    strokes = mix(*[at(beat(r, 1, 0.16), 0.13 * i) * (0.45 + 0.1 * i) for i in range(3)])
    down = mix(suck(r, 0.22, 90, 900, 2.0) * 0.7, at(beat(r, form, 0.8), 0.2) * 1.4, at(burst(r, 0.8, 92, 32, 0.22), 0.2) * 0.6, at(star(r, 0.7, 392 if form < 3 else 523, 0.7), 0.21) * (0.35 + 0.1 * form))
    return room(r, mix(strokes, ram(r, 0.45) * 0.7, at(down, 0.3), at(bell_(r, form, 0.9, 0.75), 0.52) * 0.6, space(r, form, 1.2, [(0, 0.2), (0.45, 1), (1.2, 0)]) * 0.9), "hangar", 0.1)


@each("r_press", "ult_land", 1)
def press(r, form):
    return room(r, mix(ram(r, 0.15) * 0.8, at(beat(r, form, 0.5), 0.08) * 1.3, at(split(r, 0.2, 700, 0.7), 0.08) * 0.4, at(bell_(r, form, 0.55, 1.12), 0.09) * 0.6, space(r, form, 0.5) * 0.7), "deck")


@each("r_out", "ult", 1, (1, 3))
def diamond_out(r, form):
    return room(r, mix(gas(r, 0.35, 1800, 0.8, [(0, 1), (0.35, 0)]) * 0.6, beat(r, form, 0.5), at(whoosh(r, 0.42, 180, 900, 0.3), 0.04) * 0.7, at(chime(r, [588, 784, 988, 1175], 0.055, 0.5), 0.06) * (0.3 + 0.07 * form)), "deck")


@each("r_rescue", "ult_land", 1, (1,))
def let_go(r, form):
    # The plates are forced apart and the pressure goes all at once.
    return room(r, mix(groan(r, 0.26, glide(0.26, 60, 170), 0.8, [(0, 0.4), (0.26, 1)], (240, 620, 1500)) * 0.8, at(mix(beat(r, 2, 0.6), shards(r, 0.4, 60, 1500, [(0, 1), (0.4, 0)], 0.5, "glass") * 0.6), 0.12), at(gas(r, 0.5, 2300, 0.8, [(0, 1), (0.5, 0)]), 0.18) * 0.5), "deck")


@each("fall", "land", 1, (2,))
def fall(r, form):
    # Pressure goes, it sits down hard at 0.69 s, and one diamond lands at 1.26 and hops once.
    return room(r, mix(gas(r, 0.65, 1200, 0.8, [(0, 1), (0.65, 0.1)]) * 0.4, lp(tone(glide(0.68, 150, 45), shape="saw"), 620) * line(0.68, (0, 0.5), (0.68, 0.1)) * 0.4, at(beat(r, form, 0.6), 0.67) * 1.2, at(bell_(r, form, 0.3, 0.5), 1.24) * 0.5, at(bell_(r, form, 0.12, 0.5), 1.46) * 0.25), "tight")


@sound("skin_cues/compactor_star_press_kill", "soft")
def kill(r):
    # Two plates meet, and one diamond rings.
    return room(r, mix(ram(r, 0.1) * 0.6, at(beat(r, 2, 0.4), 0.09), at(bell_(r, 3, 0.7), 0.16) * 0.8), "deck", 0.12)
