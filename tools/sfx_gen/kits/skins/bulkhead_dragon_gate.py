"""Dragon Gate (Bulkhead): heavy wooden doors, a temple gong, and two dragons
growling low, one a little higher than the other."""
from kits.skins._myths import *

ID = "skins/bulkhead_dragon_gate_"


def pair(r, d, k, amp=None):
    """The two dragons. The left one always speaks first."""
    return mix(growl(r, d, 52, 1.0, amp), at(growl(r, d * 0.85, 71, 0.85, None), 0.07)) * (0.0, 0.45, 0.75, 1.0)[k]


def bar(r, f=150):
    """The great bar dropping into its irons."""
    return mix(strike(r, "wood", f, 0.3, 0.9, 2.0), strike(r, "iron", f * 2.1, 0.45, 0.85, 0.3) * 0.6, thud(0.18, 170, 70, 0.045))


@grows(ID + "attack", "attack", 3, (1, 3))
def attack(r, k):
    f = r.uniform(0.94, 1.06)
    return room(r, mix(hinge(r, 0.08, 90, 150) * 0.4, whoosh(r, 0.12, 120, 520, 0.8, 1.0, 0.8) * 0.6, at(wood(r, 0.8 * f, 0.34), 0.035), at(strike(r, "bell", 330 * f, 0.4, 0.6, 0.1), 0.04) * (0, 0.3, 0.3, 0.4)[k], at(growl(r, 0.28, 75 * f), 0.03) * (0, 0, 0, 0.7)[k]), "deck")


@grows(ID + "q")
def slam(r, k):
    # The whole gate tips forward and slams at 0.13 s.
    return room(r, mix(hinge(r, 0.16, 70, 130), whoosh(r, 0.24, 110, 520, 0.7, 0.9, 0.9), at(wood(r, 1.05, 0.7) * 1.3, 0.13), at(gong(r, 146.8, 0.85, 0.35 + 0.1 * k), 0.135) * (0, 0.45, 0.55, 0.7)[k], at(pair(r, 0.55, k), 0.16) * 0.8), "deck")


@grows(ID + "w", "cast", 1, (1, 3))
def seal(r, k):
    # Two leaves close round the ally at 0.2 s, one, two, and the bar drops.
    return room(r, mix(hinge(r, 0.22, 80, 140), at(wood(r, 0.75, 0.4), 0.19), at(wood(r, 0.68, 0.4), 0.25) * 0.9, at(bar(r, 170), 0.44) * 0.9, at(gong(r, 196, 0.8, 0.4), 0.26) * 0.5, at(pair(r, 0.5, k), 0.3) * 0.6), "deck")


@grows(ID + "e", "cast", 1, (1, 3))
def breath(r, k):
    # The leaves strain for half a second, then the dragons breathe through the gap.
    d = 1.5
    air = gas(r, d, line(d, (0, 1900), (0.3, 1400), (d, 800)), 0.7, [(0, 1), (0.3, 0.7), (1.0, 0.4), (d, 0)], 0.5) * 0.8
    return room(r, mix(hinge(r, 0.5, 48, 115, [(0, 0.2), (0.5, 1)]), growl(r, 0.5, 46, 0.6, [(0, 0), (0.45, 1), (0.5, 0.6)]), at(mix(wood(r, 0.85, 0.4), smack(r, 0.08, 500, 6000, 0.018)), 0.48), at(air, 0.48), at(pair(r, 1.0, k), 0.5) * 1.1), "deck")


@grows(ID + "r", "ult")
def open_gate(r, k):
    # Three knocks, the gate is thrown open at 0.2 s on a gong and a gale.
    d = 1.75
    wind = mix(sweep_filter(pink(r, d), slow(r, d, 2, 380, 950), 1.2) * 1.4, bp(pink(r, d), 70, 220))
    knocks = mix(*[at(strike(r, "wood", 210, 0.12, 0.9, 1.8), 0.06 * i) for i in range(3)])
    return room(r, mix(knocks * 0.7, at(mix(wood(r, 1.25, 0.8) * 1.2, burst(r, 0.8, 100, 32, 0.24) * 0.8), 0.2), at(wind * line(d, (0, 0), (0.12, 1), (1.0, 0.6), (d, 0)), 0.22) * 0.75, at(gong(r, 98 if k < 3 else 82.4, 1.7, 0.4 + 0.12 * k, 0.15 * k), 0.21) * (0, 0.8, 0.95, 1.15)[k], at(pair(r, 1.2, k), 0.4) * 1.2), "hangar", 0.14)


@grows(ID + "passive", "soft", 1, (1, 3))
def reinforced(r, k):
    return room(r, mix(bar(r, 190), at(strike(r, "bell", 392, 0.5, 0.5, 0.14), 0.03) * 0.5, at(growl(r, 0.35, 64), 0.05) * (0, 0, 0, 0.6)[k]), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # The bolts give at 0.26 s, the leaves fall flat at 0.91 s and 1.01 s, its knees go at 0.94 s,
    # it comes down whole at 1.30 s, and the dragons' chins follow at 1.38 s and 1.57 s.
    bolts = mix(strike(r, "iron", 420, 0.3, 0.9, 0.2), at(strike(r, "iron", 350, 0.3, 0.9, 0.2), 0.03), smack(r, 0.04, 900, 7000, 0.007))
    sigh = mix(growl(r, 0.42, glide(0.42, 60, 34), 0.6, [(0, 0), (0.08, 1), (0.42, 0)]), at(growl(r, 0.4, glide(0.4, 76, 42), 0.45, [(0, 0), (0.08, 1), (0.4, 0)]), 0.1))
    whole = mix(wood(r, 1.35, 0.7), burst(r, 0.6, 100, 36, 0.18), gong(r, 98, 0.9, 0.35) * 0.55)
    return room(r, mix(at(bolts, 0.26) * 0.6, at(hinge(r, 0.62, 40, 110, [(0, 0.2), (0.62, 1)]), 0.28) * 0.5, at(wood(r, 0.85, 0.4), 0.91) * 0.75, at(wood(r, 0.78, 0.4), 1.01) * 0.75, at(thud(0.2, 130, 50, 0.06), 0.94) * 0.5, at(whole, 1.30) * 1.3, at(sigh, 1.34) * 0.5, at(strike(r, "wood", 260, 0.12, 0.8, 1.6), 1.38) * 0.4, at(strike(r, "wood", 230, 0.12, 0.8, 1.6), 1.57) * 0.45), "hangar", 0.12)
