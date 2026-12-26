"""Severed Thread (Shear): a spinning wheel, a plucked string and scissors. Each
form has one more of the three sisters' voices in it."""
from kits.skins._myths import *

ID = "skins/shear_severed_thread_"

## The thread's notes, low to high.
NOTES = (220.0, 261.6, 329.6, 392.0, 493.9, 659.3)


def plucks(r, notes, gap=0.05, d=0.7, sag=0.0):
    return mix(*[at(lyre(r, f, d, 0.62, sag), gap * i) * (1 - 0.06 * i) for i, f in enumerate(notes)])


def severed(r, f=329.6, d=0.5):
    """A tight thread cut: the snip, and the note falling slack."""
    return mix(shears(r, 1.0, 1.0, 0.03), at(lyre(r, f, d, 0.7, 0.45), 0.032) * 0.8)


@grows(ID + "attack", "attack", 3, (1, 3))
def attack(r, k):
    f = r.uniform(0.94, 1.07)
    n = float(r.choice(NOTES[2:5]))
    return room(r, mix(whoosh(r, 0.12, 700, 3400, 0.5, 1.4, 0.2) * 0.6, shears(r, f, 1.0, 0.035), at(thud(0.14, 200, 84, 0.035), 0.036) * 0.8, at(lyre(r, n, 0.38, 0.6), 0.04) * (0, 0.0, 0.0, 0.7)[k]), "tight")


@grows(ID + "q")
def spin(r, k):
    # The wheel goes round once with the blades out.
    return room(r, mix(wheel(r, 0.46, 14, 26, 392, [(0, 0.4), (0.15, 1), (0.46, 0)]) * 1.1, whoosh(r, 0.36, 380, 2500, 0.4, 1.1, 0.4) * 0.9, at(shears(r, 1.1, 1.0, 0.05), 0.08) * 0.7, at(plucks(r, NOTES[2:2 + k], 0.045, 0.5), 0.1) * (0, 0.45, 0.55, 0.65)[k]), "deck")


@sound(ID + "q_land", "land")
def spin_land(r):
    return room(r, mix(severed(r, 293.7), thud(0.24, 170, 60, 0.06), at(plucks(r, (440, 329.6), 0.05, 0.4, 0.3), 0.06) * 0.4), "deck")


@grows(ID + "w", "cast", 1, (1, 3))
def measure(r, k):
    # A thread is drawn out, tighter and higher, and the shears open over it.
    d = 0.5
    pull = bp(tone(glide(d, 220, 440), shape="saw") * slow(r, d, 30, 0.5, 1.0) + white(r, d) * 0.5, 420, 2600) * line(d, (0, 0.1), (0.35, 1), (d, 0)) * 0.8
    return room(r, mix(pull, sweep_filter(white(r, 0.3), glide(0.3, 1800, 5600), 5.0) * bell(0.3, 0.8, 1.5) * 0.9, at(plucks(r, NOTES[2:3 + k], 0.06, 0.6), 0.06) * 0.7, at(strike(r, "steel", 1050, 0.45, 0.8, 0.3), 0.33) * 0.5), "deck")


@sound(ID + "w_stun", "soft")
def cut_short(r):
    return room(r, mix(severed(r, 220, 0.6), thud(0.26, 160, 55, 0.065)), "deck")


@grows(ID + "e", "cast", 1, (1, 3))
def drawn(r, k):
    # Pulled along by the thread.
    return room(r, mix(lyre(r, 196, 0.5, 0.7) * 0.9, whoosh(r, 0.45, 320, 2300, 0.3, 1.0, 0.5), wheel(r, 0.4, 22, 34, 494, [(0, 1), (0.4, 0)]) * 0.6, at(plucks(r, NOTES[3:3 + k], 0.05, 0.4), 0.08) * 0.5), "deck")


@sound(ID + "e_heal", "soft")
def mended(r):
    return room(r, mix(plucks(r, (392, 587.3), 0.06, 0.45), bp(white(r, 0.2), 1500, 5000) * bell(0.2, 0.4, 2.0) * 0.4), "tight")


@grows(ID + "r", "ult")
def last_thread(r, k):
    # All three at once: the wheel runs away, the strings go up, and one great cut.
    d = 0.85
    chord = plucks(r, NOTES[:3 + k], 0.05, 1.0)
    cut_ = mix(shears(r, 0.62, 1.7, 0.06) * 1.3, at(burst(r, 0.55, 130, 42, 0.15), 0.055))
    low = swell(r, 1.2, [110, 164.8, 220], [(0, 0), (0.3, 1), (1.2, 0)], 900)
    return room(r, mix(cut_, wheel(r, d, 16, 40, 392, [(0, 0.5), (0.25, 1), (d, 0)]) * 0.9, whoosh(r, 0.8, 240, 1900, 0.35, 0.9, 0.7), at(chord, 0.06) * (0, 0.6, 0.75, 0.9)[k], at(low, 0.05) * (0, 0.0, 0.3, 0.8)[k]), "hangar", 0.13)


@grows(ID + "r_impact", "hit", 2, (1,))
def last_thread_hit(r, k):
    return room(r, mix(severed(r, float(r.choice([246.9, 293.7])), 0.45) * 1.1, thud(0.26, 165, 56, 0.065), at(shears(r, 0.8, 1.2, 0.03), 0.0) * 0.5), "deck")


@sound(ID + "r_trail", -17.0)
def loose_ends(r):
    # Threads left on the ground, still singing.
    d = 1.1
    hum = sum(tone(np.full(n_of(d), f) * slow(r, d, 5, 0.995, 1.005)) * slow(r, d, 6, 0.1, 1.0) for f in (220, 330.5, 441)) * 0.25
    return room(r, mix(hum * line(d, (0, 0), (0.1, 1), (d, 0)), scatter(r, d, 11, lambda q: lyre(q, float(q.choice(NOTES[2:])), 0.3, 0.6, 0.2), [(0, 1), (d, 0.2)], 0.4)[:n_of(d)] * 0.6), "deck")


@sound(ID + "r_breach_surge", "soft")
def rewound(r):
    return room(r, mix(wheel(r, 0.4, 12, 34, 330, [(0, 0.3), (0.32, 1), (0.4, 0)]), at(plucks(r, (329.6, 493.9, 659.3), 0.05, 0.45), 0.2) * 0.6), "deck")


@sound(ID + "passive_molten_heal", -20.0)
def stitch(r):
    return room(r, lyre(r, 523.3, 0.3, 0.5), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # One snip at 0.13 s and every string goes slack. The thread is on the floor by 1.14 s, Shear's
    # knees by 1.26 s, and all of them is a folded heap by 1.50 s.
    cut_ = mix(shears(r, 0.8, 1.4, 0.06) * 1.0, *[at(lyre(r, f, 0.8, 0.7, 0.5), 0.065 + 0.03 * i) * 0.5 for i, f in enumerate((440, 329.6, 220))])
    thread = mix(*[at(bp(white(r, 0.07), 900, 3600) * bell(0.07, 0.3, 2.0), 0.05 * i) * (0.5 - 0.1 * i) for i in range(3)])
    knees = mix(thud(0.3, 128, 50, 0.08) * 1.1, cloth(r, 0.25, 1.1) * 0.8)
    heap = mix(cloth(r, 0.35, 1.3) * 1.2, thud(0.22, 120, 52, 0.06) * 0.6)
    return room(r, mix(at(cut_, 0.07) * 0.75, at(wheel(r, 0.95, 14, 2, 330, [(0, 0.8), (0.95, 0.1)]), 0.13) * 0.4, at(thread, 1.05) * 0.6, at(knees, 1.26) * 1.2, at(heap, 1.42) * 0.9), "deck")
