"""Aurora (Lodestar): a slow choir a long way north, and snow under boots.
The lights make no sound, so what you hear is the people watching them."""
from build import sound
from kits.skins._sky import *

ID = "skins/lodestar_aurora_"
## Open fifths and a ninth: cold and wide.
LOW = [164.8, 246.9, 370.0]
MID = [329.6, 493.9, 740.0]
TOP = [659.3, 987.8, 1480.0]


def choir(r, d, notes, amp=None, a="oo", b="ah"):
    """Many people, far away, coming in one after the other."""
    parts = [at(voice(r, d - 0.03 * i, (f, f * 1.006), a, b, amp and [(min(t, d - 0.03 * i), v) for t, v in amp]), 0.03 * i) * (1.0 - 0.18 * i) for i, f in enumerate(notes)]
    return lp(mix(*parts), 4200) * 0.8


def ice(r, f=1975.5, d=0.5):
    """The one star: a small cold bell."""
    return mix(tinkle(r, f, d, 0.35), strike(r, "ice", f * 0.75, 0.08, 0.5, 0.4) * 0.25)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.choice([987.8, 1108.7, 1318.5])
    return room(r, mix(snow(r, 0.9) * 0.9, whoosh(r, 0.15, 420, 2100, 0.35, 1.4, 0.3) * 0.6, ice(r, f, 0.4) * 0.8, choir(r, 0.35, [f / 2], [(0, 0), (0.03, 1), (0.35, 0)]) * 0.35, thump(0.12, 190, 95, 0.035) * 0.5), "deck")


@sound(ID + "hit", "hit", 2)
def attack_hit(r):
    return room(r, mix(ice(r, r.choice([1318.5, 1480.0]), 0.3), strike(r, "ice", 900, 0.1, 0.9, 0.5) * 0.5, smack(r, 0.04, 600, 5000, 0.007) * 0.6, thump(0.11, 200, 95, 0.03) * 0.7), "tight")


@sound(ID + "q")
def starline(r):
    # A boot set in the snow, the star is away, and the choir is drawn out behind it.
    trail = choir(r, 0.75, MID, [(0, 0), (0.06, 1), (0.35, 0.7), (0.75, 0)])
    return room(r, mix(snow(r, 1.1) * 0.9, at(ice(r, 1975.5, 0.5), 0.045), at(whoosh(r, 0.4, 500, 2800, 0.3, 1.5, 0.3), 0.03) * 0.8, at(trail, 0.05) * 0.8, at(drift(r, 0.5), 0.08) * 0.6), "hangar", 0.2, longest=1.1)


@sound(ID + "q_impact", "hit", 2)
def starline_hit(r):
    return room(r, mix(strike(r, "ice", 760, 0.18, 0.9, 0.6) * 0.8, ice(r, 1318.5, 0.5), smack(r, 0.05, 500, 6000, 0.01), thump(0.2, 165, 66, 0.055), at(choir(r, 0.4, [659.3], [(0, 0), (0.04, 1), (0.4, 0)]), 0.02) * 0.5, at(drift(r, 0.3), 0.03) * 0.5), "tight", 0.16, longest=0.6)


@sound(ID + "w")
def link(r):
    # One voice calls and another, farther off, sings it back.
    call = choir(r, 0.55, [493.9, 740.0], [(0, 0), (0.05, 1), (0.3, 0.7), (0.55, 0)])
    back = choir(r, 0.8, [493.9, 740.0], [(0, 0), (0.1, 1), (0.4, 0.7), (0.8, 0)])
    return room(r, mix(ice(r, 987.8, 0.7) * 0.8, call, at(lp(back, 1600), 0.36) * 0.8, at(ice(r, 1480.0, 0.7), 0.36) * 0.5, drift(r, 0.7) * 0.5), "hangar", 0.24, longest=1.25)


@sound(ID + "e")
def ward(r):
    # The star drops in at 0.22 s and the curtain comes round behind it: the choir from top to bottom.
    down = tone(glide(0.22, 2960, 1480)) * line(0.22, (0, 0), (0.05, 0.3), (0.22, 1)) * 0.18
    curtain = mix(*[at(choir(r, 0.95 - 0.07 * i, [f], [(0, 0), (0.08, 1), (0.5, 0.7), (0.95, 0)]), 0.07 * i) for i, f in enumerate((987.8, 740.0, 493.9, 329.6))])
    return room(r, mix(down, at(mix(ice(r, 1480.0, 0.9), snow(r, 1.4) * 0.8, thump(0.22, 150, 66, 0.07) * 0.8), 0.21), at(curtain, 0.2) * 0.9, at(drift(r, 0.8), 0.2) * 0.6), "hangar", 0.2)


@sound(ID + "r", "ult")
def sky(r):
    # The whole sky opens: low voices first, then higher ones over them, and the star hangs at the top.
    low = choir(r, 2.2, LOW, [(0, 0), (0.12, 1), (1.3, 0.8), (2.2, 0)], "oo", "ah")
    mid = choir(r, 1.8, MID, [(0, 0), (0.2, 1), (1.0, 0.8), (1.8, 0)], "oo", "ah")
    top = choir(r, 1.4, TOP, [(0, 0), (0.25, 1), (0.8, 0.7), (1.4, 0)], "oo", "ah")
    return cut(room(r, mix(thump(0.45, 110, 44, 0.13), snow(r, 1.6) * 0.8, whoosh(r, 0.7, 200, 1700, 0.6, 1.1, 0.5) * 0.7, low * 1.1, at(mid, 0.25), at(top, 0.6) * 0.8, at(ice(r, 1975.5, 1.0), 0.55) * 0.7, at(drift(r, 1.6), 0.4) * 0.5), "hangar", 0.26, longest=3), 2.25, 0.6)


@sound(ID + "r_stun", "land")
def sky_out(r):
    # It goes out: everyone stops at once, and the cold comes down.
    shout = choir(r, 0.55, [329.6, 493.9, 987.8], [(0, 0), (0.015, 1), (0.25, 0.7), (0.55, 0)], "ah", "oo")
    return room(r, mix(boom(r, 0.9, 120, 40, 0.22) * 1.1, smack(r, 0.08, 400, 6000, 0.018), shout, ice_crack(r, 0.4, 1200, 1.0) * 0.5, ice(r, 1480.0, 0.9) * 0.8, at(drift(r, 0.8, [(0, 1), (0.8, 0)]), 0.05) * 0.8), "hangar", 0.2, longest=1.4)


@sound(ID + "fall", "land")
def fall(r):
    # Two slow steps, she kneels in the snow at 0.6 s and lies down at 1.25 s while the choir thins to one voice.
    voices = mix(choir(r, 0.9, [493.9, 740.0], [(0, 0), (0.08, 1), (0.9, 0)]), at(choir(r, 1.0, [329.6], [(0, 0), (0.2, 0.8), (1.0, 0)]), 0.6))
    return room(r, mix(snow(r, 1.0) * 0.5, at(snow(r, 1.2), 0.28) * 0.5, at(mix(snow(r, 2.0), cloth(r, 0.3, 0.8) * 0.5), 0.58) * 0.8, voices * 0.45, at(mix(snow(r, 2.6) * 1.8, thump(0.38, 118, 46, 0.1) * 1.6, cloth(r, 0.3, 1.0) * 0.5), 1.23) * 1.1), "deck", 0.2, longest=1.75)


@sound(ID + "death")
def last_star(r):
    # The colors fade to one star, and then that.
    return room(r, mix(choir(r, 0.9, [329.6, 493.9], [(0, 0), (0.1, 1), (0.9, 0)]) * 0.7, at(ice(r, 1975.5, 0.6), 0.15) * 0.8, at(ice(r, 1975.5, 0.7), 0.75) * 0.5, drift(r, 1.1, [(0, 0.5), (0.4, 1), (1.1, 0)]) * 0.4), "hangar", 0.26)
