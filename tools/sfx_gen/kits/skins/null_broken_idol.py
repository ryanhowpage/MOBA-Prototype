"""Broken Idol (Null): a marble statue, struck, cracked and put back together.
A chisel on stone is its signature; the night under the stone answers in clear
glass. The slots and their timing are Null's own (kits/null.py)."""
from build import sound
from studio import *

ID = "skins/null_broken_idol"


def chisel(r, f=1.0, hard=1.0):
    """The signature: a steel point driven into marble, and the block's short answer."""
    tip = mix(strike(r, "steel", 1480 * f, 0.22, 1.0, 0.10), strike(r, "steel", 2650 * f, 0.12, 1.0, 0.06) * 0.6)
    block = mix(strike(r, "stone", 330 * f, 0.22, 0.95, 2.2), strike(r, "stone", 520 * f, 0.18, 0.95, 1.6) * 0.8)
    return mix(smack(r, 0.05, 900, 9000, 0.006) * hard, tip * 0.75, at(block * 1.2, 0.002))


def split(r, d=0.3, f=900, size=1.0, snaps=12):
    """A crack running through a slab: snaps of stone, biggest first."""
    out = []
    t = 0.0
    for i in range(snaps):
        a = (1.0 if i == 0 else r.uniform(0.2, 0.75)) * (1 - 0.55 * i / snaps)
        out.append(at(mix(strike(r, "stone", f * r.uniform(0.5, 2.0) / size, 0.12, 1.0, 1.3), bp(white(r, 0.03), 900, 9000) * decay(0.03, 0.004, 0.0002) * 2.2) * a, t))
        t += float(r.exponential(d / snaps)) + 0.002
    return mix(*out)


def grind(r, d, lo=160, hi=1500, amp=None):
    """Slab dragged on slab."""
    grit = bp(pink(r, d), lo, hi) * slow(r, d, 38, 0.15, 1.0) * 2.2
    return mix(grit, groan(r, d, 62, 0.8, body=(210, 520, 980)) * 0.35) * (line(d, *amp) if amp else bell(d, 0.45, 1.0))


def grit(r, d=0.5, f=620):
    """Chips coming down on stone."""
    return rubble(r, d, f) * 1.1


def sky(r, d=0.8, f=1174.7, amp=None):
    """The night behind the stone: glass, struck softly and very clear."""
    notes = [f, f * 1.5, f * 2.0, f * 2.25]
    return mix(shimmer(r, d, notes, amp, 20) * 0.9, *[strike(r, "glass", n, d, 0.55, 0.35, 0.002) * a for n, a in ((f, 0.5), (f * 1.5, 0.28))])


def hollow(r, d=0.5, f=62, amp=None):
    """The low, empty note inside the statue."""
    x = mix(tone(np.full(n_of(d), float(f))), tone(np.full(n_of(d), f * 1.5)) * 0.5, tone(np.full(n_of(d), f * 3.02)) * 0.5 * slow(r, d, 6, 0.3, 1.0), bp(pink(r, d), 140, 520) * 0.8)
    return drive(x * 0.6, 1.4) * (line(d, *amp) if amp else bell(d, 0.3, 1.0))


@sound(ID + "_attack", "attack", 3)
def attack(r):
    f = r.uniform(0.94, 1.07)
    return room(r, mix(whoosh(r, 0.09, 500 * f, 3000 * f, 0.6, 1.5, 0.3) * 0.6, at(mix(chisel(r, f), thud(0.16, 190, 74, 0.035) * 0.7, at(grit(r, 0.18, 900) * 0.45, 0.02)), 0.025)), "tight")


# Open Sky, the last form: the same stroke, and the glass under it rings.
@sound(ID + "_attack_3", "attack", 3)
def attack_open(r):
    f = r.uniform(0.98, 1.03)
    n = float(r.choice([1174.7, 1318.5, 1568.0]))
    return room(r, mix(whoosh(r, 0.09, 700 * f, 3800 * f, 0.6, 1.5, 0.2) * 0.5, at(mix(chisel(r, 1.2 * f) * 0.55, strike(r, "glass", n, 0.6, 0.95, 0.42, 0.002), strike(r, "glass", n * 1.5, 0.5, 0.95, 0.3, 0.002) * 0.45, thud(0.14, 210, 84, 0.03) * 0.5), 0.025)), "tight")


@sound(ID + "_q")
def blink(r):
    # The statue goes to dust, and the pieces slam together on the other side.
    away = mix(split(r, 0.10, 1000, 1.0, 8) * 0.9, grit(r, 0.28, 700) * 0.8, gas(r, 0.22, 2400, 0.8, [(0, 0.2), (0.05, 1), (0.22, 0)]) * 0.6)
    back = mix(suck(r, 0.09, 200, 2600, 1.6) * 0.8, at(mix(chisel(r, 0.72) * 0.9, thud(0.3, 170, 50, 0.07) * 1.1, strike(r, "stone", 210, 0.25, 0.9, 3.0)), 0.09), at(grit(r, 0.3, 900) * 0.4, 0.12))
    return room(r, mix(away, at(back, 0.12)), "deck")


@sound(ID + "_w")
def void_edge(r):
    # Stone is stripped off the blade, and what is left of it sings.
    return room(r, mix(grind(r, 0.26, 400, 3600, [(0, 0.5), (0.2, 1), (0.26, 0)]) * 1.1, at(split(r, 0.12, 1300, 1.0, 8) * 0.8, 0.18), at(sky(r, 0.85, 880, [(0, 1), (0.85, 0.1)]) * 1.1, 0.2), at(grit(r, 0.35, 1100) * 0.45, 0.24)), "deck")


@sound(ID + "_w_impact", "hit", 2)
def void_edge_hit(r):
    # Through stone, with a clear note left in the wound.
    return room(r, mix(chisel(r, 0.85) * 1.1, thud(0.3, 165, 50, 0.08) * 1.1, at(split(r, 0.12, 700, 1.1, 8) * 0.8, 0.02), at(strike(r, "glass", 1318.5, 0.6, 0.9, 0.35, 0.002) * 0.5, 0.03), at(grit(r, 0.3, 700) * 0.6, 0.08)), "deck")


@sound(ID + "_e")
def void_cut(r):
    # One sheet of thin stone torn from end to end, glass behind it, then shut.
    d = 0.3
    rip = bp(white(r, d), 900, 6200) * (0.25 + 0.75 * (slow(r, d, 95, 0.0, 1.0) > 0.45)) * line(d, (0, 0.2), (0.05, 1), (0.24, 0.8), (d, 0)) * 1.7
    return room(r, mix(whoosh(r, 0.22, 300, 2300, 0.3, 1.3, 0.5) * 0.7, at(rip, 0.03), at(split(r, 0.2, 1100, 1.0, 12) * 0.8, 0.04), at(thud(0.26, 150, 50, 0.06) * 0.9, 0.05), at(sky(r, 0.5, 1318.5, [(0, 1), (0.5, 0)]) * 0.6, 0.12), at(mix(strike(r, "stone", 260, 0.2, 0.9, 2.6), thud(0.14, 180, 70, 0.03)) * 0.8, 0.55)), "deck")


@sound(ID + "_e_band", "hit")
def void_cut_band(r):
    return room(r, mix(chisel(r, 1.25) * 1.1, split(r, 0.08, 1500, 1.0, 6) * 0.8, thud(0.2, 195, 64, 0.05), strike(r, "glass", 1760, 0.35, 0.95, 0.22, 0.002) * 0.4), "tight")


@sound(ID + "_r", "ult")
def event_void(r):
    # The floor breaks open in a line behind one long thrust.
    run = mix(*[at(mix(chisel(r, 0.62 + 0.05 * i, 1.0), thud(0.2, 150, 52, 0.05)) * (1 - 0.09 * i), 0.055 * i) for i in range(6)])
    return room(r, mix(burst(r, 0.7, 130, 40, 0.16) * 0.9, run, at(split(r, 0.34, 640, 1.2, 18), 0.02), grind(r, 0.4, 180, 1700, [(0, 0.6), (0.1, 1), (0.4, 0)]) * 0.9, at(grit(r, 0.6, 560) * 0.8, 0.2), hollow(r, 0.9, 58, [(0, 0), (0.08, 1), (0.9, 0)]) * 0.7), "hangar", 0.12)


@sound(ID + "_r_land", "land")
def event_void_land(r):
    # The floor drops away and a ring of slabs jumps up around the hole.
    return room(r, mix(smack(r, 0.08, 300, 5200, 0.014), burst(r, 0.8, 125, 38, 0.2) * 1.1, split(r, 0.2, 520, 1.3, 14), at(sky(r, 0.8, 880, [(0, 1), (0.8, 0)]) * 0.6, 0.05), at(grit(r, 0.6, 480) * 1.0, 0.12), hollow(r, 0.7, 49, [(0, 1), (0.7, 0)]) * 0.7), "deck")


@sound(ID + "_r_recast", "ult")
def event_void_again(r):
    run = mix(*[at(mix(chisel(r, 0.8 + 0.07 * i), thud(0.16, 170, 60, 0.04)) * (1 - 0.12 * i), 0.045 * i) for i in range(4)])
    return room(r, mix(burst(r, 0.5, 155, 48, 0.12) * 0.9, run, split(r, 0.22, 800, 1.1, 14), at(grit(r, 0.4, 700) * 0.7, 0.12), hollow(r, 0.5, 66, [(0, 1), (0.5, 0)]) * 0.6), "deck")


@sound(ID + "_r_quick", "ult")
def quick_collapse(r):
    # The free recast: gold leaf and glass, over before it starts.
    return room(r, mix(chisel(r, 1.35), strike(r, "bell", 1174.7, 0.6, 0.95, 0.14) * 0.7, strike(r, "glass", 1760, 0.5, 1.0, 0.3, 0.002) * 0.6, burst(r, 0.4, 175, 58, 0.09) * 0.9, split(r, 0.12, 1500, 0.9, 10) * 0.8, at(grit(r, 0.3, 1200) * 0.6, 0.06)), "deck")


@sound(ID + "_r_final", "ult_land")
def horizon_shuts(r):
    # Every piece flies back, and the whole statue is one block again.
    back = mix(suck(r, 0.5, 120, 4200, 2.0) * 0.6, *[at(strike(r, "stone", 300 + 60 * i, 0.12, 0.95, 1.8) * (0.16 + 0.05 * i), 0.5 - 0.5 * 0.72 ** i) for i in range(9)], grind(r, 0.5, 200, 1800, [(0, 0.05), (0.48, 0.5), (0.5, 0)]))
    return room(r, mix(back, at(mix(burst(r, 1.3, 120, 31, 0.36) * 1.4, smack(r, 0.1, 250, 7000, 0.018), chisel(r, 0.5) * 0.9, strike(r, "stone", 130, 0.5, 0.9, 4.0), at(sky(r, 1.2, 587.3, [(0, 1), (1.2, 0)]) * 0.6, 0.03), at(grit(r, 0.6, 500) * 0.5, 0.1)), 0.51)), "hangar", 0.2)


@sound(ID + "_passive", "soft")
def reset(r):
    # Piece on piece, each a step higher, and the last one fits.
    steps = mix(*[at(mix(strike(r, "stone", 330 * 1.22 ** i, 0.16, 0.95, 2.0), strike(r, "steel", 1200 * 1.22 ** i, 0.1, 0.9, 0.05) * 0.3) * (0.5 + 0.12 * i), 0.085 * i) for i in range(5)])
    return room(r, mix(steps, grind(r, 0.4, 300, 2200) * 0.5, at(sky(r, 0.6, 1174.7, [(0, 1), (0.6, 0)]) * 0.7, 0.36)), "deck")


@sound(ID + "_fall", "land")
def fall(r):
    # The body empties and drops at 1.0 s; the mask lands last, and rocks to a stop.
    settle = mix(*[at(strike(r, "stone", 640 + 25 * i, 0.12, 0.9, 1.8) * (0.7 * 0.72 ** i), t) for i, t in enumerate((0.0, 0.13, 0.22, 0.285, 0.33))])
    return room(r, mix(grind(r, 0.6, 180, 1300) * 0.5, at(split(r, 0.35, 700, 1.1, 16) * 0.3, 0.25), hollow(r, 1.3, 55, [(0, 0.3), (0.8, 1), (1.3, 0)]) * 0.5, at(mix(thud(0.4, 130, 46, 0.1) * 1.3, strike(r, "stone", 170, 0.3, 0.9, 3.4) * 1.2, smack(r, 0.05, 400, 5000, 0.012) * 0.8, grit(r, 0.6, 520)), 1.0), at(mix(chisel(r, 0.8) * 0.5, settle), 1.42)), "cave", 0.16)
