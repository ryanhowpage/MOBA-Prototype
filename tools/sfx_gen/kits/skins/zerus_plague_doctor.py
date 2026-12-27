"""Plague Doctor (Zerus's Deep Space skin): bottles clinking on a belt, breath
slow and close inside the mask, and whatever is in the bottles getting out.
Shrouded he is stoppered and quiet; Condensed, the bottles boil."""
from build import sound
from studio import *

ID = "skins/zerus_plague_doctor_"


def bottle(r, f=1050, d=0.35, full=0.5):
    """A thick little bottle knocked: glass, damped by what is in it."""
    return mix(strike(r, "glass", f, d, 0.8, 0.30 - 0.18 * full, 0.01), strike(r, "glass", f * 1.49, d * 0.7, 0.8, 0.14, 0.02) * 0.45, strike(r, "stone", f * 0.5, 0.06, 0.8, 0.9) * 0.25)


def clinks(r, fs, gap=0.07, d=0.35):
    return mix(*[at(bottle(r, f, d, r.uniform(0.2, 0.7)), gap * i) * (1 - 0.1 * i) for i, f in enumerate(fs)])


def breath(r, d, out=True, amp=None):
    """Air through a leather beak: a hollow tube with a slight whistle. In is
    thinner and higher, out is wider and darker."""
    f = glide(d, 620, 420) if out else glide(d, 640, 900)
    air = sweep_filter(pink(r, d), f * slow(r, d, 5, 0.92, 1.08), 3.0) * 1.8 + sweep_filter(pink(r, d), f * 2.6, 4.0) * 0.8 + bp(white(r, d), 2500, 6500) * (0.10 if out else 0.22)
    return air * (line(d, *amp) if amp else bell(d, 0.35 if out else 0.6, 1.2))


def bubbles(r, d, rate=38, f=420, amp=None):
    """Something at a boil: each bubble a short note that slides up as it bursts."""
    def one(q):
        g = f * q.uniform(0.6, 2.4)
        w = q.uniform(0.03, 0.07)
        return tone(glide(w, g, g * q.uniform(1.4, 2.1))) * bell(w, 0.35, 1.2)
    return scatter(r, d, rate, one, amp, 0.6) * 0.8


def cork(r, f=430):
    """Pulled: a squeak too short to hear, and the pop."""
    d = 0.12
    return mix(tone(glide(d, f, f * 1.8, 0.5)) * decay(d, 0.022, 0.0008) * 1.3, smack(r, 0.03, 500, 4500, 0.005) * 0.8, bp(pink(r, d), f, f * 4) * decay(d, 0.03) * 0.8)


def smash(r, f=900, d=0.6):
    return mix(smack(r, 0.05, 900, 9000, 0.008), strike(r, "glass", f, 0.3, 1.0, 0.22), strike(r, "glass", f * 1.61, 0.2, 1.0, 0.16) * 0.6, shards(r, d, [(0, 130), (d, 5)], 2300, None, 0.55, "glass"), thud(0.2, 180, 75, 0.05) * 0.8)


def fumes(r, d, f=900, amp=None):
    """A thick cloud rolling out over the floor."""
    x = sweep_filter(pink(r, d), f * slow(r, d, 3, 0.55, 1.4), 1.0) * 1.5 + bp(white(r, d), 3000, 8000) * slow(r, d, 7, 0.1, 0.5) * 0.35
    return x * (line(d, *amp) if amp else line(d, (0, 0), (0.06, 1), (d * 0.4, 0.55), (d, 0)))


def coat(r, d=0.3):
    """Waxed leather: heavier than cloth, and it creaks."""
    return mix(cloth(r, d, 1.1) * 1.2, groan(r, d, 130, 0.6, None, (360, 820, 1700)) * 0.16)


def sizzle(r, d, amp=None):
    x = bp(white(r, d), 2600, 9000) * slow(r, d, 38, 0.1, 1.0) ** 2 + scatter(r, d, 60, lambda q: bp(white(q, 0.012), 2000, 8000) * decay(0.012, 0.002, 0.0002))[:n_of(d)] * 0.7
    return x * (line(d, *amp) if amp else line(d, (0, 1), (d, 0)))


def chalk(r, d, turns=1.6):
    """Chalk dragged round on stone: dry grit that squeaks where it catches."""
    t = tt(d)
    push = 0.45 + 0.55 * np.abs(np.sin(math.pi * turns * t / d * 2))
    grit = bp(white(r, d), 1500, 5600) * slow(r, d, 60, 0.2, 1.0) * 0.9 + bp(pink(r, d), 350, 1100) * 0.7
    squeak = tone(np.full(n_of(d), 2050.0) * slow(r, d, 14, 0.93, 1.07), shape="saw") * slow(r, d, 9, 0.0, 1.0) ** 5 * 0.16
    return (grit + lp(squeak, 5000)) * push


def toll(r, f=196.0, d=1.6, ring=0.35):
    """The bell of a cart nobody wants to hear in their street."""
    return strike(r, "bell", f, d, 0.55, ring, 0.006)


@sound(ID + "attack", "attack", 3)
def attack(r):
    # A vial flicked off the belt.
    f = r.uniform(0.93, 1.08)
    return room(r, mix(bottle(r, 1350 * f, 0.2) * 0.8, whoosh(r, 0.16, 500, 1900, 0.3, 1.4, 0.3) * 0.7, at(fumes(r, 0.24, 1100, [(0, 0), (0.02, 1), (0.24, 0)]), 0.03) * 0.8, thud(0.12, 190, 90, 0.03) * 0.7), "tight")


@sound(ID + "attack_condensed", "attack", 3)
def attack_condensed(r):
    # The cane cuts the air and what is on it burns.
    f = r.uniform(0.94, 1.07)
    return room(r, mix(whoosh(r, 0.14, 700, 3400, 0.45, 1.6, 0.2) * 0.9, at(strike(r, "wood", 520 * f, 0.15, 0.9, 1.2), 0.04), at(sizzle(r, 0.2), 0.045) * 0.9, at(bottle(r, 1700 * f, 0.15, 0.2), 0.05) * 0.4, at(thud(0.14, 200, 80, 0.035), 0.04) * 0.8), "tight")


@sound(ID + "q")
def dust_bank(r):
    # Bottle off the belt, thrown; it smashes at 0.5 s and the cloud rolls out, still bubbling.
    d = 1.5
    return room(r, mix(clinks(r, [1050, 1320], 0.05) * 0.7, at(whoosh(r, 0.36, 300, 1200, 0.5, 1.2, 0.3), 0.08) * 0.7, at(mix(smash(r, 860, 0.5) * 1.1, fumes(r, d) * 1.2, bubbles(r, 1.0, [(0, 45), (1.0, 8)], 330, [(0, 1), (1.0, 0.2)]) * 0.7), 0.48)), "deck")


@sound(ID + "w")
def veil_ring(r):
    # A chalk circle, drawn in one turn, and it starts to smoke.
    d = 0.75
    return room(r, mix(coat(r, 0.2) * 0.4, chalk(r, d) * line(d, (0, 0.6), (0.04, 1), (0.6, 0.9), (d, 0)) * 1.1, at(strike(r, "stone", 900, 0.1, 0.9, 1.0), 0.0) * 0.5, at(strike(r, "stone", 760, 0.1, 0.9, 1.2), 0.70) * 0.6, at(fumes(r, 0.9, 620, [(0, 0), (0.3, 1), (0.9, 0)]), 0.35) * 1.1, at(toll(r, 293.7, 0.8, 0.12), 0.70) * 0.35), "deck", 0.18)


@sound(ID + "e")
def inversion(r):
    # The jar is uncorked, everything rushes into it for a quarter second, and the lid slams.
    pull = mix(suck(r, 0.24, 220, 3000, 1.5) * 1.4, fumes(r, 0.24, 800, [(0, 0.5), (0.24, 1)]) * 0.6, tone(glide(0.24, 210, 620)) * line(0.24, (0, 0), (0.22, 0.45), (0.24, 0)))
    lid = mix(cork(r, 260) * 0.7, strike(r, "glass", 520, 0.5, 0.8, 0.30), strike(r, "wood", 330, 0.12, 0.8, 1.0) * 0.8, thud(0.35, 150, 45, 0.1) * 1.3, smack(r, 0.05, 400, 4500, 0.012))
    return room(r, mix(cork(r, 470), at(pull, 0.02), at(lid, 0.26) * 1.1, at(bubbles(r, 0.5, 30, 300, [(0, 1), (0.5, 0.1)]), 0.32) * 0.5), "deck")


@sound(ID + "cq")
def wick(r):
    # Hooked and held: the draw of a syringe, long and thin, over the boil.
    d = 1.4
    draw = sweep_filter(pink(r, d), line(d, (0, 700), (d, 2300)), 5.0) * line(d, (0, 0), (0.08, 1), (1.0, 0.7), (d, 0)) * 2.0
    return room(r, mix(strike(r, "steel", 1500, 0.25, 0.9, 0.12) * 0.8, whoosh(r, 0.2, 600, 3000, 0.25, 1.8, 0.2) * 0.8, at(draw, 0.05) * 0.8, at(bubbles(r, 1.2, 34, 520, [(0, 0.5), (0.8, 1), (1.2, 0.2)]), 0.08) * 0.9, at(groan(r, 0.9, glide(0.9, 60, 130), 0.4, None, (500, 1100, 2300)), 0.1) * 0.35, sizzle(r, 0.5) * 0.35), "deck")


@sound(ID + "cw")
def seep(r):
    # Poured away through the floor and up again at 0.35 s.
    d = 0.42
    glug = mix(*[at(tone(glide(0.07, f, f * 0.6)) * bell(0.07, 0.3, 1.0), t) for f, t in ((520, 0.0), (430, 0.06), (350, 0.12))])
    rise = mix(*[at(tone(glide(0.06, f, f * 1.7)) * bell(0.06, 0.4, 1.0), t) for f, t in ((300, 0.22), (380, 0.27), (480, 0.32))])
    return room(r, mix(glug * 0.9, rise * 0.8, fumes(r, d, 700, [(0, 1), (0.2, 0.5), (0.35, 1), (d, 0)]) * 1.1, sizzle(r, d, [(0, 0.8), (0.2, 0.2), (0.35, 0.9), (d, 0)]) * 0.7, at(mix(coat(r, 0.2) * 0.7, clinks(r, [1180, 1480], 0.045, 0.25) * 0.6, thud(0.18, 170, 70, 0.045)), 0.35)), "deck")


@sound(ID + "ce")
def crystallize(r):
    # The brew races, sets, and rings: he is a bottle now.
    rush = bubbles(r, 0.27, [(0, 40), (0.27, 220)], 700, [(0, 0.4), (0.27, 1)])
    return room(r, mix(rush * 1.0, suck(r, 0.25, 500, 4200, 1.8) * 0.5, sizzle(r, 0.25, [(0, 0.2), (0.25, 1)]) * 0.5, at(mix(strike(r, "glass", 392, 1.0, 0.9, 0.40), strike(r, "glass", 988, 0.6, 0.8, 0.25) * 0.6, ice_crack(r, 0.18, 1700, 1.0, 8) * 0.4, thud(0.3, 160, 58, 0.08)), 0.25)), "deck")


@sound(ID + "r_condense", "ult")
def condense(r):
    # A long pull of breath, the coat thrown open at 0.26 s, a bell, and every bottle comes to the boil.
    boil = mix(bubbles(r, 1.3, [(0, 20), (0.4, 70), (1.3, 12)], 420, [(0, 0.6), (0.4, 1), (1.3, 0.2)]), sizzle(r, 1.2, [(0, 1), (1.2, 0)]) * 0.5)
    open_ = mix(coat(r, 0.4) * 1.4, toll(r, 146.8, 1.7, 0.30) * 0.9, burst(r, 0.8, 125, 40, 0.18) * 1.1, clinks(r, [880, 1175, 1480, 1175], 0.055) * 0.6)
    return room(r, mix(breath(r, 0.30, False) * 1.6, suck(r, 0.27, 160, 2600, 1.6) * 0.7, at(open_, 0.26), at(boil, 0.30) * 1.0), "hangar", 0.15)


@sound(ID + "r_release", "ult")
def release(r):
    # The coat closes, the corks go back in, and one long breath out turns to smoke.
    shut = mix(coat(r, 0.35) * 1.4, *[at(strike(r, "wood", f, 0.08, 0.8, 0.8) * 0.8, t) for f, t in ((620, 0.06), (560, 0.13), (500, 0.20))])
    smoke = mix(fumes(r, 1.4, 620, [(0, 0), (0.06, 1), (0.6, 0.6), (1.4, 0)]) * 1.0, breath(r, 1.2, True, [(0, 0), (0.12, 1), (0.6, 0.6), (1.2, 0)]) * 1.5)
    return room(r, mix(shut, at(mix(burst(r, 0.7, 105, 40, 0.18) * 0.9, smoke, toll(r, 220.0, 1.2, 0.22) * 0.4), 0.10), clinks(r, [1175, 880], 0.08) * 0.5), "hangar", 0.15)


@sound(ID + "r", "ult")
def phase_change(r):
    return release(r)


@sound(ID + "passive_residue", -26.0, 3)
def residue(r):
    return room(r, bottle(r, r.uniform(1900, 2500), 0.08, 0.6), "tight")


@sound(ID + "passive_residue_full", "soft")
def residue_full(r):
    return room(r, mix(clinks(r, [880, 1108, 1320], 0.06, 0.4), at(breath(r, 0.45, False), 0.02) * 0.9, at(bubbles(r, 0.3, 40, 500), 0.12) * 0.4), "deck")


@sound(ID + "passive_crystallize", "soft")
def shell_shatter(r):
    return room(r, mix(smash(r, 700, 0.5), at(sizzle(r, 0.4), 0.03) * 0.5), "deck")


@sound(ID + "passive_execute", "land")
def execute(r):
    # The bell, once.
    return room(r, mix(smash(r, 620, 0.8), toll(r, 130.8, 1.8, 0.32) * 1.2, burst(r, 0.8, 120, 38, 0.2), at(fumes(r, 0.9, 700), 0.06) * 0.7), "hangar", 0.18)


@sound(ID + "loop", "loop", 1, True)
def mask_breath(r):
    # In, a valve, out, a rest: two breaths to the loop, silent at the join.
    d, one = 6.6, 3.0
    out = [np.zeros(n_of(d))]
    for i in range(2):
        t = 0.62 + one * i
        valve = strike(r, "wood", 1150, 0.04, 0.4, 0.4) * 0.10
        out += [at(breath(r, 1.05, False), t) * 0.7, at(valve, t + 1.08), at(breath(r, 1.25, True), t + 1.12)]
    return mix(*out)[:n_of(d)]


@sound(ID + "fall", "land")
def fall(r):
    # The last breath leaves the mask, the coat falls flat at 0.6 s, the hat settles on it, and one bottle rolls away.
    flat = mix(coat(r, 0.45) * 1.6, thud(0.3, 125, 50, 0.08), clinks(r, [980, 1240, 820], 0.035) * 0.5, strike(r, "wood", 420, 0.2, 0.7, 1.6) * 0.5)
    hat = mix(cloth(r, 0.12, 0.3) * 0.6, *[at(bp(pink(r, 0.05), 300, 1800) * decay(0.05, 0.012), t) * a for t, a in ((0.02, 0.9), (0.14, 0.6), (0.23, 0.4), (0.29, 0.25))])
    d = 0.9
    ph = np.cumsum(line(d, (0, 13), (d, 4))) / SR
    roll = bp(pink(r, d), 900, 3800) * np.maximum(0, np.sin(2 * math.pi * ph)) ** 2 * line(d, (0, 0.8), (d, 0)) * 0.7
    return room(r, mix(breath(r, 1.1, True, [(0, 0.2), (0.15, 1), (0.7, 0.4), (1.1, 0)]) * 1.3, fumes(r, 1.8, 560, [(0, 0), (0.4, 0.7), (1.0, 0.5), (1.8, 0)]) * 0.7, at(flat, 0.6) * 1.1, at(roll, 0.78), at(bottle(r, 1150, 0.4, 0.2), 1.62) * 0.5, at(hat, 1.1) * 1.2), "cave", 0.18)
