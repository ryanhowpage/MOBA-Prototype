"""Moon Goddess (Roche): a harp, slow waves and one clear high note. The harp
is her hand, the wave is what answers it, and the note is the moon."""
from build import sound
from kits.skins._sky import *

ID = "skins/roche_moon_goddess_"
## A quiet minor with its ninth, and the moon's own note.
HARP = [174.6, 261.6, 311.1, 392.0, 466.2, 523.3, 587.3, 698.5, 784.0, 932.3]
MOON = 1568.0


def tide(r, d, amp=None, lo=170, hi=1300, peak=0.45):
    return wash(r, d, amp, lo, hi, peak)


@sound(ID + "attack", "attack", 3)
def attack(r):
    k = int(r.integers(4, 8))
    return room(r, mix(harp(r, HARP[k], 0.45, 0.8), at(harp(r, HARP[k + 2], 0.35, 0.8), 0.04) * 0.5, silk(r, 0.2, 0.3), glassy(r, MOON, 0.25, 0.1) * 0.3, thump(0.12, 185, 88, 0.035) * 0.7), "tight")


@sound(ID + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(strike(r, "glass", 1244.5, 0.2, 0.8, 0.2) * 0.6, harp(r, 784.0, 0.25, 1.0) * 0.6, thump(0.13, 195, 82, 0.035), smack(r, 0.04, 600, 5000, 0.008) * 0.6), "tight")


@sound(ID + "q")
def crescent(r):
    # The crescent is let go at 0.12 s and sings as it turns: the high note comes and goes with every spin.
    d = 0.8
    t = tt(d)
    turn = glassy(r, MOON, d, 0.2) * (0.55 + 0.45 * np.sin(2 * np.pi * 9.0 * t))
    return room(r, mix(gliss(r, [392.0, 523.3, 784.0], 0.03, 0.8, 0.8), whoosh(r, 0.15, 500, 3200, 0.75, 1.6, 0.2) * 0.8, at(mix(turn * 1.1, strike(r, "steel", 1568, 0.35, 0.9, 0.15) * 0.35, whoosh(r, 0.5, 700, 2600, 0.25, 1.6, 0.2) * 0.7, thump(0.16, 170, 75, 0.045) * 0.6), 0.11)), "deck", 0.22)


@sound(ID + "q_impact", "hit", 2)
def crescent_hit(r):
    return room(r, mix(strike(r, "glass", 1175, 0.35, 1.0, 0.3) * 0.8, smack(r, 0.04, 900, 8000, 0.007), thump(0.2, 170, 64, 0.055), harp(r, 466.2, 0.4, 0.9) * 0.6, at(shards(r, 0.25, 34, 2700, None, 0.4, "glass"), 0.03) * 0.35), "tight", 0.16, longest=0.6)


@sound(ID + "w")
def cradle(r):
    # A slow wave folds in, silk winds up out of it, and the harp climbs with it to the moon's note.
    return room(r, mix(tide(r, 1.1, [(0, 0), (0.05, 0.8), (0.35, 1), (1.1, 0)], 260, 2300, 0.3) * 0.9, gliss(r, HARP[2:9], 0.05, 0.9, 0.6), at(silk(r, 0.5), 0.1), at(glassy(r, MOON / 2, 0.9), 0.25) * 0.9, at(glassy(r, MOON, 0.7), 0.4) * 0.5), "cave", 0.2)


@sound(ID + "e")
def bind(r):
    # The wave runs backward to her hand, and the string is pulled tight at 0.30 s.
    back = tide(r, 0.45, [(0, 0.5), (0.05, 0.4), (0.38, 1), (0.45, 0)], 220, 2400, 0.8)
    taut = mix(harp(r, 261.6, 0.9, 1.0), harp(r, 392.0, 0.8, 1.0) * 0.8, thump(0.18, 165, 72, 0.05) * 0.8)
    return room(r, mix(gliss(r, [784.0, 587.3, 466.2, 392.0], 0.05, 0.5, 0.8) * 0.8, back * 1.1, silk(r, 0.4, 0.7), at(taut, 0.30), at(glassy(r, MOON, 0.6, 0.15), 0.3) * 0.5), "deck", 0.2)


@sound(ID + "r", "ult")
def high_moon(r):
    # The harp goes up as the moon does; at its top the clear note opens, and three slow waves run in under it.
    waves = mix(*[at(tide(r, 1.0, None, 150, 1500 - 200 * i, 0.4), t) * a for i, (t, a) in enumerate(((0.12, 1.2), (0.85, 0.85), (1.5, 0.6)))])
    note = mix(glassy(r, MOON, 1.8, 0.2), glassy(r, MOON / 2, 1.8, 0.25) * 0.8, glassy(r, 1175, 1.4, 0.35) * 0.4)
    return cut(room(r, mix(thump(0.5, 105, 42, 0.14), gliss(r, HARP, 0.042, 1.6, 0.6), waves, at(note, 0.38), swell(r, 2.2, [87.3, 130.8, 261.6], [(0, 0), (0.3, 1), (1.4, 0.6), (2.2, 0)], 600) * 0.8), "cave", 0.24, longest=3), 2.6, 0.6)


@sound(ID + "passive", -16.0)
def tithe(r):
    # Heard about twice a second in a fight, so it stays small.
    return room(r, mix(tide(r, 0.35, None, 260, 1400, 0.55) * 0.6, harp(r, float(r.choice([587.3, 698.5])), 0.35, 0.5) * 0.6, glassy(r, MOON, 0.3) * 0.25), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # No body falls here: her two small moons drop at 0.82 and 0.94 s, hop, and roll to a stop at 1.3.
    def pearl(f, a):
        return mix(strike(r, "stone", f, 0.14, 0.9, 1.4), strike(r, "glass", f * 1.7, 0.25, 0.7, 0.2) * 0.4, thump(0.2, 170, 72, 0.05) * 0.9) * a
    drops = mix(at(pearl(620, 1.0), 0.81), at(pearl(780, 0.85), 0.94), at(pearl(640, 0.35), 1.07), at(pearl(800, 0.3), 1.2), at(pearl(660, 0.12), 1.27))
    return room(r, mix(tide(r, 1.1, [(0, 0.3), (0.5, 1), (1.1, 0)], 160, 1100, 0.3) * 0.5, at(silk(r, 0.6, 0.4), 0.1) * 0.9, drops), "deck", 0.22, longest=1.6)


@sound(ID + "death")
def thin(r):
    # She narrows from 0.5 s and the clear note narrows with her, gone at 1.4. Then the ripples: three soft strings.
    d = 1.4
    note = glassy(r, MOON, d, 0.25) * line(d, (0, 1), (0.5, 1), (1.25, 0.25), (d, 0)) + glassy(r, MOON / 2, d, 0.2) * line(d, (0, 0.9), (0.5, 0.7), (1.0, 0), (d, 0))
    return room(r, mix(gliss(r, [698.5, 587.3, 466.2, 311.1], 0.09, 0.7, 0.6, -0.02) * 0.7, note, at(gliss(r, [587.3, 466.2, 311.1], 0.16, 0.45, 0.4, -0.08), 1.48) * 0.55), "cave", 0.2, longest=2.1)
