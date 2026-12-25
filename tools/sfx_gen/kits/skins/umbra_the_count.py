"""The Count, Umbra's Deep Space skin: leather wings, small bats, and a pipe
organ somewhere under the castle."""
from build import sound
from studio import *

NAME = "skins/umbra_the_count_"
D2 = 73.42


def flap(r, d=0.16, size=1.0):
    """One beat of a leather wing: air pushed, then the skin snapping tight."""
    push = bp(pink(r, d), 110 / size, 850 / size) * bell(d, 0.45, 1.6) * 3.0
    snap = bp(white(r, 0.05), 700, 3800) * decay(0.05, 0.009, 0.0008) * 1.1
    return mix(push, at(snap, d * 0.55), at(thump(0.09, 150 / size, 80 / size, 0.02, 1.0), d * 0.5) * 0.7)


def bats(r, d, rate=16, amp=None):
    """A flock: many small wings and a few dry squeaks."""
    wings = scatter(r, d, [(0, rate * 1.6), (d, rate * 0.7)], lambda q: flap(q, q.uniform(0.05, 0.09), q.uniform(0.32, 0.5)), amp, 0.5) * 0.8

    def squeak(q):
        w = q.uniform(0.025, 0.05)
        return tone(glide(w, q.uniform(4200, 5600), q.uniform(3000, 3900))) * bell(w, 0.3, 1.2) * (0.6 + 0.4 * np.sin(2 * math.pi * 190 * tt(w)))
    return mix(wings, scatter(r, d, rate * 0.7, squeak, amp, 0.4) * 0.11)


def pipe(r, f, d, bright=0.6):
    """One organ pipe with its octave and fifth ranks, and the chiff as it speaks."""
    f = float(f)
    drift = slow(r, d, 2.5, 0.9985, 1.0015)
    x = sum(tone(np.full(n_of(d), f * q) * drift, ph=r.uniform(0, 6)) * a for q, a in ((1, 1.0), (2, 0.62), (3, 0.34 * bright), (4, 0.42 * bright), (6, 0.16 * bright), (8, 0.2 * bright)) if f * q < 9000)
    chiff = bp(white(r, d), f * 2, min(f * 9, 9000)) * decay(d, 0.035, 0.004) * 0.5
    wind = bp(pink(r, d), f * 1.5, min(f * 6, 8000)) * 0.10
    return (x * 0.4 + wind) * line(d, (0, 0), (0.045, 1), (d * 0.72, 0.9), (d, 0)) + chiff


def organ(r, notes, d, bright=0.6):
    return mix(*[at(pipe(r, f, d - 0.012 * i, bright), 0.012 * i) for i, f in enumerate(notes)]) / len(notes) ** 0.5


def blade(r, d=0.2, hi=3000):
    return whoosh(r, d, 420, hi, 0.4, 1.7, 0.35)


def dark(r, d, f=260, amp=None):
    x = sweep_filter(pink(r, d), f * slow(r, d, 5, 0.6, 1.6), 1.1) * 2.0
    return x * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


@sound(NAME + "attack", "attack", 3)
def attack(r):
    return room(r, mix(flap(r, 0.11, 0.9) * 0.6, at(mix(thump(0.24, 150, 54, 0.065), smack(r, 0.05, 400, 3600, 0.011), strike(r, "steel", 640 * r.uniform(0.94, 1.06), 0.2, 0.8, 0.12) * 0.35, dark(r, 0.22, 420) * 0.4), 0.035)), "deck")


@sound(NAME + "q")
def q(r):
    # One wing swept wide, and three claws in the air behind it.
    return room(r, mix(flap(r, 0.2, 1.4) * 1.3, *[at(blade(r, 0.26, 3400 + 500 * i), 0.07 + 0.045 * i) * (0.9 - 0.12 * i) for i in range(3)], thump(0.3, 150, 52, 0.08) * 0.8, at(organ(r, [D2 * 2, D2 * 3], 0.5, 0.5), 0.04) * 0.3), "deck")


@sound(NAME + "w")
def w(r):
    # The cape closes round him, and the bats go up out of it.
    d = 1.0
    return room(r, mix(cloth(r, 0.24, 1.2) * 1.1, flap(r, 0.16, 1.5), at(bats(r, d, 24, [(0, 1), (0.4, 0.7), (d, 0.05)]), 0.1) * 1.2, at(organ(r, [D2 * 2, D2 * 2.378, D2 * 3], 0.8, 0.4), 0.12) * 0.42), "deck")


@sound(NAME + "e")
def e(r):
    # He comes apart into bats and is over there.
    d = 0.6
    return room(r, mix(flap(r, 0.14, 1.3) * 0.9, bats(r, d, 40, [(0, 1), (0.3, 0.9), (d, 0.1)]) * 1.4, whoosh(r, 0.5, 220, 1500, 0.35, 1.0, 0.8) * 0.8, dark(r, 0.5, 340, [(0, 1), (0.5, 0)]) * 0.5), "deck")


@sound(NAME + "e_stun", "hit")
def e_stun(r):
    return room(r, mix(thump(0.4, 150, 46, 0.1), smack(r, 0.06, 400, 4200, 0.012), flap(r, 0.14, 1.2), at(bats(r, 0.35, 34, [(0, 1), (0.35, 0.1)]), 0.03) * 0.8, organ(r, [D2 * 2, D2 * 2.828], 0.5, 0.7) * 0.35), "deck")


@sound(NAME + "r", "ult")
def ultimate(r):
    # The organ: a low D, then the whole chord on top of it as the castle walls come up.
    d = 2.2
    walls = mix(*[at(mix(strike(r, "stone", f, 0.3, 0.9, 2.2), thump(0.2, 140, 60, 0.05) * 0.7), t) for f, t in ((230, 0.0), (260, 0.14), (290, 0.26), (330, 0.36), (380, 0.44))])
    chord = mix(at(pipe(r, D2, d - 0.05, 0.8), 0.02) * 0.9, at(organ(r, [D2 * 2, D2 * 2 * 1.189, D2 * 3, D2 * 4, D2 * 4 * 1.189], d - 0.35, 0.9), 0.30) * 1.25)
    return room(r, mix(burst(r, 0.7, 120, 38, 0.16) * 0.6, walls * 0.8, chord * 1.1, at(bats(r, 1.4, 18, [(0, 0.9), (1.4, 0.05)]), 0.25) * 0.55, flap(r, 0.22, 1.7) * 0.8), "hangar", 0.34)


@sound(NAME + "passive", "soft")
def passive(r):
    return room(r, mix(flap(r, 0.14, 1.0) * 0.7, organ(r, [D2 * 4, D2 * 4.757], 0.6, 0.35) * 0.6), "deck")


@sound(NAME + "fall", "land")
def fall(r):
    # On both knees at 0.55 s, the last pipe runs out of wind, and the cape settles over him at 1.35 s.
    sag = tone(line(1.3, (0, D2 * 4), (0.6, D2 * 3.97), (1.3, D2 * 3.1))) * 0.3 + tone(line(1.3, (0, D2 * 2), (0.6, D2 * 1.98), (1.3, D2 * 1.5))) * 0.4
    sag = sag * line(1.3, (0, 0), (0.06, 1), (0.7, 0.8), (1.3, 0))
    return room(r, mix(sag * 0.9, at(mix(burst(r, 0.5, 120, 42, 0.12), strike(r, "stone", 170, 0.3, 0.8, 1.6) * 0.8), 0.55), at(mix(thump(0.45, 100, 38, 0.13), cloth(r, 0.5, 1.4) * 1.3, flap(r, 0.2, 1.6) * 0.7), 1.33), at(bats(r, 0.9, 14, [(0, 0.8), (0.9, 0)]), 1.2) * 0.6), "cave", 0.22)


@sound("skin_cues/umbra_the_count_heart", "soft")
def heart(r):
    # Somebody's heart, heard through a wall. Only The Count hears it.
    lub = mix(thump(0.2, 120, 66, 0.045, 1.0) * 0.7, bp(pink(r, 0.12), 240, 700) * decay(0.12, 0.03, 0.006) * 3.4, bp(white(r, 0.05), 400, 1200) * decay(0.05, 0.014, 0.003) * 1.2)
    dub = mix(thump(0.16, 150, 90, 0.032, 1.0) * 0.7, bp(pink(r, 0.1), 300, 850) * decay(0.1, 0.022, 0.005) * 3.0, bp(white(r, 0.04), 500, 1400) * decay(0.04, 0.011, 0.002) * 1.0)
    return room(r, mix(lub, at(dub, 0.19) * 0.75), "tight", 0.1)
