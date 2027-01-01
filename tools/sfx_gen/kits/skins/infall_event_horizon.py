"""Event Horizon (Infall): a slow deep pulse. The second form puts a lower
voice under it, and the third a lower one still with bells stretched thin."""
from kits.skins._midnight import by_form
from studio import *
from build import sound

ID = "skins/infall_event_horizon_"
PULSE = 110.0


def pulse(r, d=0.6, f=PULSE, a=1.0):
    """One slow beat of the dark: a soft low push with its upper notes, so a laptop plays it too."""
    env = bell(d, 0.22, 1.6)
    g = f * (1 + 0.05 * np.exp(-tt(d) / 0.08))
    x = tone(g) + 0.7 * tone(g * 2.0, ph=0.7) + 0.4 * tone(g * 3.0, ph=1.7) + 0.16 * tone(g * 5.0)
    return drive(x * 0.6, 1.3) * env * a


def under(r, d, form, amp=None):
    """The lower voices: none in the first form, one in the second, two in the third."""
    if form < 2:
        return np.zeros(1)
    out = np.zeros(n_of(d))
    for f, a in ((PULSE / 1.5, 0.8), (PULSE / 2.0, 0.9))[:form - 1]:
        g = np.full(n_of(d), f) * slow(r, d, 1.5, 0.985, 1.015)
        out += (tone(g) + 0.8 * tone(g * 2, ph=1.0) + 0.55 * tone(g * 3, ph=2.0) + 0.3 * tone(g * 4)) * a
    beat = 0.7 + 0.3 * np.sin(2 * math.pi * 2.4 * tt(d) - 1.0)
    return out * beat * 0.42 * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


def long_bell(r, d, f=880.0, down=0.72, amp=None):
    """A bell drawn out like the hand of a clock near the edge: no stroke, only the ring, sinking and slowing."""
    g = glide(d, f, f * down, 1.7)
    beat = 0.72 + 0.28 * np.sin(2 * math.pi * np.cumsum(line(d, (0, 7.0), (d, 1.4))) / SR)
    x = sum(tone(g * q * (1 + 0.0015 * i), ph=r.uniform(0, 6)) * a for i, (q, a) in enumerate(((1, 0.8), (1.19, 0.3), (1.5, 0.4), (2.0, 0.45), (2.66, 0.2), (0.5, 0.4))))
    return x * beat * 0.42 * (line(d, *amp) if amp else bell(d, 0.3, 0.9))


def bells(r, d, form, f=880.0, amp=None):
    return long_bell(r, d, f, 0.72, amp) if form == 3 else np.zeros(1)


def bend(r, d, lo=180, hi=1500, amp=None):
    """Light and air drawn past the edge: smooth and falling, no gas in it."""
    return sweep_filter(pink(r, d), glide(d, hi, lo, 0.8), 2.4) * 1.7 * (line(d, *amp) if amp else bell(d, 0.25, 1.1))


@by_form(ID + "attack", "attack", (1, 2, 3))
def attack(r, f):
    return room(r, mix(bend(r, 0.26, 300, 1900) * 1.3, at(pulse(r, 0.26, PULSE * 1.5), 0.03), at(thud(0.18, 185, 84, 0.04), 0.06) * 0.6, under(r, 0.32, f, [(0, 0), (0.06, 1), (0.32, 0)]) * 0.6, bells(r, 0.32, f, 1318.5, [(0, 0), (0.05, 1), (0.32, 0)]) * 0.35), "tight")


@by_form(ID + "q", "cast", (1, 2, 3))
def tear_off(r, f):
    # A strip of the ring's light leaves it, bends across, and is gone.
    strip = tone(glide(0.6, 990, 440, 0.7)) * line(0.6, (0, 0), (0.08, 0.6), (0.6, 0)) * 0.3
    return cut(room(r, mix(suck(r, 0.16, 260, 2000, 1.5) * 0.7, at(bend(r, 0.6, 160, 2300) * 1.2, 0.10), at(strip, 0.12), at(pulse(r, 0.5), 0.12) * 1.1, under(r, 0.8, f, [(0, 0), (0.18, 1), (0.8, 0)]), at(bells(r, 0.72, f, 880.0), 0.1) * 0.6), "deck", 0.16), 0.95, 0.25)


@sound(ID + "q_impact", "hit", 2)
def tear_hit(r):
    return cut(room(r, mix(smack(r, 0.04, 500, 4800, 0.008) * 0.8, thud(0.24, 160, 56, 0.06), pulse(r, 0.3, PULSE * r.uniform(1.4, 1.55)) * 0.8, bend(r, 0.25, 220, 1500) * 0.6), "tight"), 0.36, 0.1)


@by_form(ID + "w", "cast", (1, 3))
def slow_clock(r, f):
    # A pocket watch heard from further and further down: each tick later and lower than the last.
    ticks, t, gap = [], 0.0, 0.10
    for i in range(6):
        k = 0.86 ** i
        ticks.append(at(mix(strike(r, "steel", 1500 * k, 0.2, 0.9, 0.08 + 0.03 * i), strike(r, "wood", 560 * k, 0.1, 0.9, 0.7)) * (1 - 0.1 * i), t))
        t, gap = t + gap, gap * 1.38
    return cut(room(r, mix(*ticks, pulse(r, 0.8) * 0.8, bend(r, 1.1, 120, 1100) * 0.6, under(r, 1.2, f) * 0.8, bells(r, 1.2, f, 659.3) * 0.7), "cave", 0.22), 1.3, 0.35)


@sound(ID + "e")
def drop(r):
    # She lets go: one long note going down with her.
    d = 0.5
    note = tone(glide(d, 740, 165, 1.3)) * line(d, (0, 0), (0.04, 0.8), (0.42, 1), (d, 0)) * 0.5
    return room(r, mix(note, bend(r, d, 140, 2200, [(0, 0), (0.05, 0.7), (0.42, 1), (d, 0)]), pulse(r, 0.4, PULSE * 0.75) * 0.7), "deck")


@sound(ID + "e_land", "land")
def drop_land(r):
    return cut(room(r, mix(thud(0.6, 125, 44, 0.13) * 1.1, smack(r, 0.07, 260, 3400, 0.016) * 1.1, pulse(r, 0.55) * 0.9, bend(r, 0.5, 110, 1100) * 0.7), "cave", 0.12), 0.8, 0.25)


@by_form(ID + "r", "ult", (1, 2, 3))
def no_return(r, f):
    # The floor gives way: three beats, each slower, and as many voices under them as she has forms.
    d = 1.55
    beats = mix(pulse(r, 0.6), at(pulse(r, 0.7, PULSE * 0.92), 0.36), at(pulse(r, 0.8, PULSE * 0.84), 0.86) * 0.9)
    sink = drive(tone(glide(d, 220, 62)) + 0.6 * tone(glide(d, 440, 124), ph=1.0), 1.3) * line(d, (0, 0), (0.25, 0.8), (d, 0)) * 0.4
    return cut(room(r, mix(suck(r, 0.32, 110, 1900, 2.0), at(burst(r, 0.8, 115, 38, 0.2), 0.3), at(beats, 0.28) * 1.1, sink, at(bend(r, 1.0, 90, 1500), 0.3) * 0.8, at(under(r, 1.4, f, [(0, 0), (0.3, 1), (1.4, 0)]), 0.2) * 1.2, at(bells(r, 1.45, f, 880.0), 0.2) * 1.1, at(bells(r, 1.2, f, 587.3), 0.42) * 0.8), "hangar", 0.2), 1.75, 0.45)


@sound(ID + "r_cross", "land")
def crossed(r):
    # Someone pulls free of the ring: the light snaps back like a string.
    snap = tone(glide(0.4, 330, 990, 0.35)) * decay(0.4, 0.09, 0.002) * 0.6
    return cut(room(r, mix(smack(r, 0.06, 500, 5600, 0.012), snap, burst(r, 0.6, 135, 40, 0.16), at(bend(r, 0.5, 130, 2100), 0.03), pulse(r, 0.45, PULSE * 1.2) * 0.8), "cave", 0.12), 0.8, 0.25)


@sound(ID + "fall", "land")
def fall(r):
    # The disc stutters until 0.67 s and goes dark by 0.93 s; each beat comes later and lower, and she shuts to a point at 1.58 s.
    d = 1.6
    stutter = bend(r, 0.75, 140, 1700, [(0, 1), (0.75, 0)]) * (0.4 + 0.6 * (np.sin(2 * math.pi * np.cumsum(line(0.75, (0, 14), (0.75, 5))) / SR) > 0))
    beats = mix(pulse(r, 0.45), at(pulse(r, 0.5, PULSE * 0.9), 0.36) * 0.95, at(pulse(r, 0.6, PULSE * 0.8), 0.88))
    shut = mix(at(suck(r, 0.46, 110, 1500, 1.8), 1.12) * 0.8, at(mix(thud(0.2, 150, 70, 0.05), strike(r, "glass", 1318.5, 0.2, 0.4, 0.08) * 0.4), 1.57))
    return cut(room(r, mix(lp(stutter, 3500), beats, tone(glide(d, 330, 82, 1.2)) * line(d, (0, 0), (0.1, 0.5), (1.3, 0.35), (d, 0)) * 0.4, shut), "cave", 0.18), 1.85, 0.25)
