"""Music Box Ballerina (Orrery's Deep Space skin): one waltz on a steel comb,
split across her abilities. Set Orbit asks, Align answers on a drum, Spin turns
it home: cast in order they play the tune in full. Grand Orrery plays all of it."""
from build import sound
from kits.orrery import gears
from studio import *

ID = "skins/orrery_music_box_"
BEAT = 0.115
D5, E5, FS5, G5, A5, B5, CS6, D6, E6, FS6 = 587.3, 659.3, 740.0, 784.0, 880.0, 987.8, 1108.7, 1174.7, 1318.5, 1480.0
## The waltz, as (beat, note, bass) rows.
ASK = [(0, D5, 293.7), (1, FS5, None), (2, A5, None), (3, D6, 220.0), (5, CS6, None)]
ANSWER = [(0, B5, 196.0), (1, D6, None), (2, B5, None), (3, A5, 220.0), (4, G5, None), (5, FS5, None)]
HOME = [(0, E5, 220.0), (1, G5, None), (2, CS6, None), (3, D6, 293.7), (4, FS6, None), (5, D6, 146.8)]


def comb(r, f, d=0.9, ring=0.36):
    """One tooth of the comb: a pin lifts it with a tick, and it sings pure."""
    body = tone(np.full(n_of(d), f)) * decay(d, 0.34 * (600 / f) ** 0.5 * ring / 0.36, 0.0008)
    over = tone(np.full(n_of(d), f * 6.27)) * decay(d, 0.035, 0.0005) * 0.30 + tone(np.full(n_of(d), f * 2.003)) * decay(d, 0.16, 0.001) * 0.22
    pin = mix(strike(r, "steel", 3900 * r.uniform(0.97, 1.03), 0.03, 0.9, 0.05) * 0.22, strike(r, "wood", 760, 0.04, 0.7, 0.4) * 0.30)
    return ease_out(mix(body + over, pin))


def play(r, rows, beat=BEAT, ring=0.36, harm=0.0):
    """Rows of the waltz, each bass note a little softer under its tune note."""
    out = []
    for b, f, low in rows:
        out.append(at(comb(r, f, 1.0, ring) * r.uniform(0.92, 1.0), b * beat))
        if harm:
            out.append(at(comb(r, f * 2, 0.6, ring) * harm, b * beat + 0.004))
        if low:
            out.append(at(comb(r, low, 1.1, ring * 1.1) * 0.65, b * beat))
    return mix(*out)


def pearl(r, f=1250, size=1.0):
    """A pearl knocking on porcelain."""
    return mix(strike(r, "stone", f, 0.10, 0.9, 1.6), strike(r, "glass", f * 1.9, 0.18, 0.6, 0.12) * 0.45, thud(0.10, 230, 120, 0.025) * 0.5 * size)


def drum(r, f=172):
    """A toy drum: a tight skin and a rattle of wire under it."""
    skin = mix(thud(0.24, f * 1.7, f, 0.06, 1.8) * 1.1, tone(np.full(n_of(0.2), f * 1.59)) * decay(0.2, 0.045, 0.001) * 0.45)
    return mix(skin, smack(r, 0.03, 700, 6000, 0.006) * 0.7, bp(white(r, 0.18), 1700, 6500) * decay(0.18, 0.05, 0.002) * 0.9)


def ribbon(r, d=0.4, peak=0.4):
    """Satin drawn through the air."""
    return whoosh(r, d, 700, 3300, peak, 1.5, 0.2) * 0.5 + np.pad(cloth(r, d - 0.1, 0.1), (0, n_of(d)))[:n_of(d)] * 0.3


def crank(r, d=0.4, rate=18):
    """The key turning: ratchet teeth on a small spring."""
    return gears(r, d, rate, 1150, [(0, 0.8), (d, 1)])


def twirl(r, d=0.9):
    """She spins on one foot: skirts brushing round and round, slower and slower."""
    t = tt(d)
    ph = np.cumsum(line(d, (0, 7.5), (d, 3.5))) / SR
    turn = np.maximum(0, np.sin(2 * math.pi * ph)) ** 1.5
    return bp(pink(r, d), 900, 4600) * (0.2 + turn) * bell(d, 0.3, 1.0) * 1.5


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = float(r.choice([A5, D6, FS5]))
    return room(r, mix(ribbon(r, 0.2, 0.25) * 0.7, at(comb(r, f, 0.4, 0.2), 0.01), at(pearl(r, 1300), 0.012) * 0.55), "tight")


@sound(ID + "q")
def set_orbit(r):
    # The first line of the waltz, and a pearl on its ribbon swings round the ally.
    return room(r, mix(play(r, ASK), crank(r, 0.10, 34) * 0.35, at(ribbon(r, 0.55, 0.45), 0.05), at(pearl(r, 1500), 0.30) * 0.35), "deck", 0.20)


@sound(ID + "w")
def align(r):
    # Everything stops on the drum; the second line runs down as the pearls fire.
    roll = mix(*[at(drum(r) * a, t) for t, a in ((0.0, 0.75), (3 * BEAT, 0.42), (5 * BEAT, 0.3))])
    return room(r, mix(roll, play(r, ANSWER) * 0.95, at(whoosh(r, 0.4, 500, 3200, 0.2, 1.4, 0.3), 0.02) * 0.7), "deck", 0.18)


@sound(ID + "w_impact", "hit", 2)
def align_hit(r):
    return room(r, mix(pearl(r, 980 * r.uniform(0.95, 1.05), 2.2), smack(r, 0.05, 700, 6000, 0.009) * 0.8, drum(r, 200) * 0.5, comb(r, float(r.choice([D5, A5])), 0.35, 0.16) * 0.55, at(pearl(r, 1600), 0.09) * 0.35, at(pearl(r, 1750), 0.15) * 0.2), "tight")


@sound(ID + "e")
def spin(r):
    # The last line, going home, while her skirts brush round.
    return room(r, mix(play(r, HOME, harm=0.18), twirl(r, 1.0) * 0.9, crank(r, 0.18, 46) * 0.4), "deck", 0.20)


@sound(ID + "e_impact", "hit", 2)
def spin_hit(r):
    return room(r, mix(pearl(r, 1250 * r.uniform(0.95, 1.06), 1.6), smack(r, 0.04, 900, 6500, 0.007) * 0.7, comb(r, float(r.choice([FS5, D6])), 0.3, 0.14) * 0.6, thud(0.14, 190, 85, 0.035) * 0.6), "tight")


@sound(ID + "r", "ult")
def grand_orrery(r):
    # The key turns, the lid swings up (0.35 s), and the whole waltz runs through with three pearls dropping in.
    beat = 0.080
    rows = [(b, f, low) for b, f, low in ASK] + [(b + 6, f, low) for b, f, low in ANSWER] + [(b + 12, f, low) for b, f, low in HOME]
    lid = mix(groan(r, 0.34, glide(0.34, 40, 85), 0.3, None, (420, 980, 1900)) * 0.35, at(mix(strike(r, "wood", 260, 0.3, 0.7, 1.6), strike(r, "bell", 587.3, 0.8, 0.6, 0.16) * 0.5, thud(0.3, 150, 62, 0.08) * 0.9), 0.33))
    pearls = mix(*[at(pearl(r, f, 1.6), t) for f, t in ((1500, 0.52), (1300, 0.68), (1120, 0.84))])
    pad = at(swell(r, 1.9, [146.8, 220.0, 370.0], [(0, 0), (0.4, 1), (1.4, 0.7), (1.9, 0)], 1300), 0.3) * 0.45
    end = at(mix(comb(r, D6, 1.1, 0.5), comb(r, 293.7, 1.1, 0.5), comb(r, FS6, 0.9, 0.45) * 0.6), 0.10 + 18 * beat)
    return room(r, mix(crank(r, 0.36, line(0.36, (0, 14), (0.36, 30))) * 0.9, lid, at(play(r, rows, beat, 0.42, 0.22), 0.10) * 1.05, pearls * 0.6, pad, drum(r) * 0.35, at(drum(r), 0.10 + 6 * beat) * 0.35, at(drum(r), 0.10 + 12 * beat) * 0.35, end), "deck", 0.20)


@sound(ID + "passive_planet_model", "soft")
def model(r):
    # A pearl threaded on her ribbon.
    return room(r, mix(pearl(r, 1650) * 0.7, at(comb(r, A5, 0.5, 0.22), 0.05), at(comb(r, D6, 0.6, 0.24), 0.05 + BEAT) * 0.8), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # The spring runs out: the waltz drags and sinks, she stops before its last note, tips over at 1.0 s, and the key clicks back once.
    out, t = [], 0.0
    for i, (f, gap) in enumerate(((D6, 0.13), (A5, 0.16), (G5, 0.21), (E5, 0.29), (CS6 / 2, 0.4))):
        sag = 2 ** (-0.07 * i)
        out.append(at(comb(r, f * sag, 0.9, 0.36) * (1 - 0.09 * i), t))
        t += gap
    down = gears(r, 1.0, line(1.0, (0, 26), (0.5, 11), (1.0, 2.0)), 1050, [(0, 1), (1.0, 0.6)])
    tip = mix(thud(0.35, 140, 55, 0.09), pearl(r, 700, 1.5), strike(r, "plate", 330, 0.35, 0.6, 0.3) * 0.4, cloth(r, 0.25, 0.2) * 0.5)
    rolls = mix(*[at(pearl(r, 1500 + 90 * i), 1.12 + 0.10 * i - 0.007 * i * i) * (0.45 - 0.07 * i) for i in range(5)])
    return room(r, mix(mix(*out), down * 0.6, at(tip, 1.0), rolls, at(crank(r, 0.10, 20), 1.62) * 0.4), "cave", 0.18)
