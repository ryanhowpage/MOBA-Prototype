"""Bank Vault (Bulkhead's Deep Space skin): a round steel door a foot thick.
Tumblers click over, a long bolt slides home, and coins get loose."""
from build import sound
from studio import *

ID = "skins/bulkhead_bank_vault_"


def tumbler(r, f=1500, a=1.0):
    """One tumbler dropping into its gate: small, dry and very exact."""
    return mix(strike(r, "steel", f * r.uniform(0.98, 1.02), 0.05, 0.95, 0.06), strike(r, "iron", f * 0.31, 0.07, 0.8, 0.14) * 0.9, thud(0.05, 260, 150, 0.012) * 0.5) * a


def dial(r, d, rate=(30, 14)):
    """The combination dial spun under a finger."""
    out, t = [np.zeros(n_of(d))], 0.0
    while t < d - 0.02:
        out.append(at(tumbler(r, 2300, 0.45), t))
        t += 1.0 / (rate[0] + (rate[1] - rate[0]) * t / d)
    return mix(*out)


def bolt(r, d=0.24, size=1.0):
    """A long oiled bolt sliding through its bore and stopping dead."""
    slide = sweep_filter(pink(r, d), glide(d, 500, 1500) / size, 1.8) * line(d, (0, 0.2), (d * 0.8, 1), (d, 0.6)) * 0.9
    ring = tone(glide(d, 210, 330) / size, shape="saw") * line(d, (0, 0.1), (d, 1)) * 0.12
    stop = mix(strike(r, "iron", 205 / size, 0.4, 0.85, 0.3), strike(r, "steel", 690 / size, 0.25, 0.9, 0.14) * 0.5, thud(0.2, 160 / size, 62, 0.05), smack(r, 0.03, 500, 5000, 0.006) * 0.6)
    return mix(slide + ring, at(stop, d))


def door(r, size=1.0, d=1.1):
    """Tons of it meeting the frame: air squeezed out, then the slab, then its ring."""
    return mix(thud(0.6, 112 / size, 34, 0.15, 1.9) * 1.2, strike(r, "iron", 84 / size, d, 0.75, 0.6), strike(r, "plate", 151 / size, d * 0.8, 0.7, 0.5) * 0.6, strike(r, "bell", 233 / size, d, 0.6, 0.25) * 0.35, smack(r, 0.06, 300, 4200, 0.011) * 0.9)


def coins(r, d, rate=None):
    """Gold on steel: soft, round little rings."""
    return scatter(r, d, rate or [(0, 30), (d, 5)], lambda q: mix(strike(q, "bell", q.uniform(2100, 3600), 0.16, 0.8, 0.07), strike(q, "steel", q.uniform(4200, 5600), 0.08, 0.8, 0.08) * 0.35), [(0, 1), (d, 0.4)], 0.4) * 0.6


def wheel(r, d, a=1.0):
    """The spoked wheel spun: bearings and a steady soft clack."""
    f = line(d, (0, 20), (d, 9))
    clacks, t = [np.zeros(n_of(d))], 0.0
    while t < d - 0.04:
        clacks.append(at(strike(r, "iron", 540, 0.07, 0.8, 0.12), t))
        t += 1.0 / np.interp(t, [0, d], [20, 9])
    return mix(mix(*clacks) * 0.7, bp(pink(r, d), 500, 2400) * (0.5 + 0.5 * tone(f)) * bell(d, 0.25, 1.0) * 0.7) * a


@sound(ID + "attack", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.12, 110, 500, 0.8, 1.0, 0.8) * 0.5, at(door(r, 0.72 * r.uniform(0.96, 1.04), 0.4), 0.03), at(tumbler(r), 0.0) * 0.5, at(coins(r, 0.14, 22), 0.06) * 0.35), "deck")


@sound(ID + "q")
def blast_door(r):
    # Two tumblers, and the whole door comes over at 0.13 s.
    return room(r, mix(tumbler(r, 1500), at(tumbler(r, 1260), 0.06), whoosh(r, 0.24, 100, 480, 0.7, 0.9, 0.9), at(door(r, 1.0, 1.2), 0.13) * 1.25, at(bolt(r, 0.14, 0.9), 0.32) * 0.5, at(coins(r, 0.5), 0.18) * 0.5), "deck")


@sound(ID + "w")
def seal(r):
    # The door shuts round the ally, the wheel spins, and four bolts go home.
    home = mix(*[at(bolt(r, 0.05, 0.9 + 0.05 * i), 0.055 * i) for i in range(4)])
    return room(r, mix(whoosh(r, 0.22, 140, 600, 0.75, 0.9, 0.7) * 0.7, at(door(r, 0.86, 0.6), 0.18) * 0.9, at(wheel(r, 0.42), 0.26) * 0.9, at(home, 0.62) * 0.85), "deck")


@sound(ID + "e")
def leak(r):
    # The door strains, a rivet goes at 0.48 s, and the vault leaks: air, and money with it.
    d = 2.5
    strain = groan(r, 0.5, glide(0.5, 46, 112), 0.7, [(0, 0.2), (0.5, 1)], (200, 470, 1080)) * 0.7
    jet = gas(r, d, line(d, (0, 2100), (0.3, 1600), (d, 1000)), 0.8, [(0, 1), (0.25, 0.6), (1.6, 0.35), (d, 0)], 0.5)
    pour = coins(r, d, [(0, 60), (0.6, 28), (d, 5)])
    return room(r, mix(dial(r, 0.3) * 0.7, strain, at(mix(smack(r, 0.09, 500, 6000, 0.02), strike(r, "iron", 240, 0.5, 0.9, 0.4) * 0.8, thud(0.3, 130, 55, 0.08)), 0.48), at(jet, 0.48) * 0.7, at(pour, 0.52) * 0.9), "deck")


@sound(ID + "r", "ult")
def decompression(r):
    # The last tumbler falls, the long bolt draws back, and the door swings open on everything inside.
    d = 2.4
    wind = mix(sweep_filter(pink(r, d), slow(r, d, 2, 320, 850), 1.2) * 1.3, bp(pink(r, d), 60, 200) * 1.0) * line(d, (0, 0), (0.12, 1), (1.3, 0.7), (d, 0))
    open_ = mix(door(r, 1.25, 1.5), burst(r, 1.1, 92, 30, 0.3), strike(r, "bell", 146.8, 1.8, 0.6, 0.6) * 0.5)
    hinge = groan(r, 1.2, glide(1.2, 60, 32), 0.7, None, (150, 350, 820)) * 0.55
    return room(r, mix(tumbler(r, 1500) * 0.6, at(tumbler(r, 1260), 0.05) * 0.6, bolt(r, 0.15, 1.1) * 0.5, at(open_, 0.2) * 1.5, at(wind, 0.22) * 0.8, at(hinge, 0.35), at(coins(r, 1.9, [(0, 70), (0.8, 34), (1.9, 4)]), 0.3) * 0.7), "deck", 0.2)


@sound(ID + "fall", "land")
def fall(r):
    # The bolts let go one by one, the door swings open, and one ingot drops out (1.0 s),
    # and the safe lands on its side at 1.35 s with nothing in it but one coin.
    lets = mix(*[at(bolt(r, 0.06, 1.0 + 0.1 * i), 0.13 * i) * 0.26 for i in range(4)])
    swing = groan(r, 0.6, glide(0.6, 70, 38), 0.7, [(0, 0.3), (0.6, 1)], (160, 380, 880)) * 0.7
    tip = groan(r, 0.4, glide(0.4, 38, 80), 0.7, [(0, 0.2), (0.4, 1)], (160, 380, 880)) * 0.5
    ingot = mix(strike(r, "bell", 640, 0.3, 0.8, 0.06), strike(r, "iron", 420, 0.2, 0.8, 0.2) * 0.8, thud(0.15, 190, 90, 0.035))
    roll = mix(*[at(mix(strike(r, "bell", 2650, 0.2, 0.8, 0.08), strike(r, "steel", 4700, 0.1, 0.8, 0.08) * 0.3), 0.55 * (1 - 0.74 ** i)) * 0.9 ** i for i in range(10)])
    return room(r, mix(lets, at(swing, 0.15), at(ingot, 1.0) * 0.5, at(tip, 0.95), at(mix(door(r, 1.35, 1.6), burst(r, 0.8, 95, 34, 0.2) * 0.8), 1.35) * 1.5, at(roll, 1.5) * 0.4), "deck", 0.2)
