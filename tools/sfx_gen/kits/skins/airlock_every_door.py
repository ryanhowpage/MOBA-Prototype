"""Every Door (Airlock): a latch, a dry hinge and a slam, over and over. From
form 2 there is a forest at night behind the doors, and in form 3 a choir a
long way off. Slots and timing are Airlock's own (kits/airlock.py)."""
from build import sound
from studio import *
from kits.skins._burning import fit
from kits.skins._myths import grows
from kits.skins._midnight import hinge, slam, latch, sung

ID = "skins/airlock_every_door_"


def click(r, f=1.0):
    """A key turned and the bolt with it: two small metal steps."""
    return mix(strike(r, "steel", 1900 * f, 0.05, 1.0, 0.05), at(mix(strike(r, "steel", 1350 * f, 0.06, 1.0, 0.06), strike(r, "wood", 620 * f, 0.06, 0.9, 0.8) * 0.8), 0.04))


def forest(r, d, amp=None):
    """Night outside: crickets, wind in leaves, and an owl if there is time."""
    t = tt(d)
    chirp = tone(np.full(n_of(d), 4100.0)) * (np.sin(2 * math.pi * 34 * t) > 0.2) * (np.sin(2 * math.pi * 3.1 * t + r.uniform(0, 6)) > -0.1) * 0.05
    leaves = bp(pink(r, d), 600, 3600) * slow(r, d, 3, 0.2, 1.0) * 0.5
    out = [lp(chirp, 6000) + leaves]
    if d > 0.75:
        def hoo(n, f):
            return tone(f * (1 + 0.02 * np.sin(2 * math.pi * 6 * tt(n)))) * bell(n, 0.4, 1.0) * 0.4
        out += [at(hoo(0.13, 392.0), d * 0.3), at(hoo(0.28, 370.0), d * 0.3 + 0.2)]
    return mix(*out)[:n_of(d)] * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def choir(r, d, amp=None):
    """Behind the last door, far away."""
    return lp(sung(r, d, [392.0, 493.9, 587.3], amp), 3200)


def behind(r, d, k, amp=None):
    """What you hear through the door while it stands open."""
    out = np.zeros(n_of(d))
    if k > 1:
        out = mix(out, forest(r, d, amp) * 0.8)
    if k > 2:
        out = mix(out, choir(r, d, amp) * 1.1)
    return out


@grows(ID + "attack", "attack", 2, (1,))
def attack(r, k):
    f = r.uniform(0.95, 1.06)
    return fit(room(r, mix(hinge(r, 0.06, 330) * 0.3, whoosh(r, 0.14, 400, 1900, 0.6, 1.2, 0.5) * 0.7, at(mix(slam(r, 0.62 / f), strike(r, "steel", 1150 * f, 0.18, 0.9, 0.1) * 0.35), 0.045)), "tight"), 0.31)


@grows(ID + "q", "cast", 1, (1, 3))
def pressure_cut(r, k):
    # A door opens and shuts ahead of it: click at once, slam at 0.05 s, and the draft.
    air = gas(r, 0.45, line(0.45, (0, 3200), (0.45, 1500)), 0.8, [(0, 0.9), (0.12, 0.45), (0.45, 0)], 0.5)
    return fit(room(r, mix(click(r) * 0.8, at(mix(slam(r, 0.8), strike(r, "steel", 1480, 0.35, 0.95, 0.14) * 0.35), 0.05), at(air, 0.09) * 0.5, at(behind(r, 0.5, k, [(0, 1), (0.5, 0)]), 0.08)), "deck"), 0.6)


@sound(ID + "q_impact", "hit", 2)
def cut_hit(r):
    return fit(room(r, mix(slam(r, 0.7), smack(r, 0.06, 600, 7000, 0.011) * 0.8, at(latch(r), 0.05) * 0.6), "tight"), 0.29)


@grows(ID + "w", "cast", 1, (1, 3))
def overpressure(r, k):
    # A door swings shut on them with a rising creak, and knocks to get out. It goes off at 0.25 s.
    d = 0.25
    knocks = mix(*[at(strike(r, "wood", 300, 0.08, 0.9, 1.4), 0.075 * i) for i in range(3)])
    return fit(room(r, mix(hinge(r, d, 210, 2.2) * 0.9, suck(r, d, 200, 2200, 2.0) * 0.8, knocks * 0.9, at(click(r, 1.1), 0.02) * 0.6, at(behind(r, 0.35, k, [(0, 1), (0.35, 0)]), 0.1)), "deck"), 0.5)


@sound(ID + "passive_vent_blast", "land", 2)
def vent_blast(r):
    # The door is blown clean off.
    planks = mix(*[at(strike(r, "wood", r.uniform(240, 520), 0.18, 0.8, 1.3), 0.12 + 0.07 * i + r.uniform(0, 0.03)) * (0.5 - 0.09 * i) for i in range(5)])
    air = sweep_filter(pink(r, 0.7), glide(0.7, 1900, 300), 0.8) * line(0.7, (0, 0), (0.03, 1), (0.25, 0.5), (0.7, 0)) * 1.6
    return fit(room(r, mix(slam(r, 1.4) * 1.3, burst(r, 0.7, 130, 38, 0.15), smack(r, 0.08, 350, 6500, 0.014) * 0.9, air, planks, at(strike(r, "steel", 1250, 0.2, 0.9, 0.12), 0.16) * 0.3), "hangar", 0.12), 0.88)


@sound(ID + "w_impact", "hit")
def thrown(r):
    return fit(room(r, mix(whoosh(r, 0.28, 200, 900, 0.3, 0.8, 0.9) * 0.9, thud(0.22, 140, 55, 0.065), strike(r, "wood", 340, 0.14, 0.8, 1.3) * 0.6), "tight"), 0.31)


@grows(ID + "e", "cast", 1, (1, 3))
def vent_drag(r, k):
    # In at one door and out of another.
    d = 0.3
    return fit(room(r, mix(click(r) * 0.7, hinge(r, 0.14, 300, 1.5) * 0.6, whoosh(r, d, 260, 1500, 0.55, 1.0, 0.7) * 0.9, suck(r, d, 160, 1800, 1.2) * 1.0, behind(r, d, k, [(0, 0.4), (0.2, 1), (d, 0)]) * 1.2, at(slam(r, 0.9), d) * 0.8), "deck"), 0.58)


@sound(ID + "passive_vent_drag", "land")
def dragged(r):
    return fit(room(r, mix(cloth(r, 0.18, 1.1) * 0.7, hinge(r, 0.12, 380, 0.6) * 0.6, at(mix(slam(r, 1.05), click(r, 0.85) * 0.8), 0.13), at(gas(r, 0.3, 1900, 0.8, [(0, 1), (0.3, 0)], 0.5), 0.16) * 0.35), "deck"), 0.55)


@grows(ID + "r", "ult")
def outer_door(r, k):
    # The big door on its back is thrown open at 0.22 s, and shut: everything after it is hall.
    hall = groan(r, 0.9, glide(0.9, 58, 40), 0.7, [(0, 1), (0.4, 0.5), (0.9, 0)], (150, 340, 780))
    far = 1.1 if k > 1 else 0.9
    return fit(room(r, mix(click(r, 0.8) * 0.8, hinge(r, 0.2, 130, 2.2) * 0.9, at(mix(slam(r, 1.7) * 1.5, burst(r, 0.9, 100, 32, 0.24) * 0.9), 0.215), at(hall, 0.3) * 0.4, at(behind(r, far, k, [(0, 0.3), (0.15, 1), (far, 0)]), 0.22) * 1.3), "hangar", 0.16), 1.2 if k == 1 else 1.35)


@grows(ID + "passive_door_close", "land", 1, (1, 3))
def door_close(r, k):
    # A ring of doors, one slam after another, and all their keys turn at 0.45 s.
    slams = mix(*[at(slam(r, 0.8 + 0.05 * i) * (0.6 + 0.07 * i), 0.05 + 0.045 * i) for i in range(7)])
    keys = mix(*[at(click(r, 1.1 - 0.08 * i), 0.44 + 0.03 * i) * 0.7 for i in range(3)])
    return fit(room(r, mix(hinge(r, 0.2, 260, 1.6) * 0.5, slams, keys, at(behind(r, 0.4, k, [(0, 1), (0.3, 0.6), (0.4, 0)]), 0.02)), "hangar", 0.12), 0.9)


@sound(ID + "r_alarm", "soft")
def alarm(r):
    # The last second: someone knocks four times, one to a flash.
    return fit(room(r, mix(*[at(mix(strike(r, "wood", 330, 0.14, 0.9, 1.6), strike(r, "wood", 880, 0.05, 0.95, 0.8) * 0.5, thud(0.1, 190, 95, 0.025) * 0.6), 0.25 * i) for i in range(4)]), "deck"), 0.98, 0.1)


@grows(ID + "passive_door_open", "land", 1, (1, 3))
def door_open(r, k):
    # The keys turn back, the doors swing out, and the held air goes.
    d = 0.8
    out = mix(gas(r, d, line(d, (0, 2600), (0.3, 1500), (d, 800)), 0.7, [(0, 0), (0.05, 1), (0.35, 0.5), (d, 0)], 0.4) * 0.7, sweep_filter(pink(r, d), glide(d, 1000, 240), 0.9) * line(d, (0, 0), (0.08, 1), (d, 0)))
    creaks = mix(*[at(hinge(r, 0.3 + 0.05 * i, 200 + 45 * i, 1.5), 0.06 * i) for i in range(3)])
    return fit(room(r, mix(click(r), at(click(r, 0.85), 0.05), at(creaks, 0.05) * 0.8, at(out, 0.09) * 0.8, at(behind(r, 0.8, k, [(0, 0.3), (0.2, 1), (0.8, 0)]), 0.1) * 1.2), "hangar", 0.12), 0.85)


@sound(ID + "passive", "soft")
def cut_off(r):
    # Alone, and a key turns.
    return fit(room(r, mix(hinge(r, 0.16, 420, 0.7) * 0.6, at(slam(r, 0.6), 0.14) * 0.6, at(click(r, 1.15), 0.2)), "deck"), 0.42)


@sound(ID + "fall", "land")
def fall(r):
    # Every door swings open and shut once, the big one falls shut, it slides down against it
    # and sits, and the letter slot flaps once.
    small = mix(*[at(mix(hinge(r, 0.12, 300 + 40 * i, 1.4) * 0.4, at(slam(r, 0.6 + 0.04 * i), 0.13) * 0.6), 0.08 * i) for i in range(4)])
    slide_ = bp(pink(r, 0.4), 300, 1500) * slow(r, 0.4, 26, 0.3, 1.0) * line(0.4, (0, 0), (0.1, 1), (0.4, 0.3)) * 1.1
    sit = mix(thud(0.3, 130, 50, 0.08) * 1.1, strike(r, "plate", 300, 0.25, 0.7, 0.35) * 0.5, cloth(r, 0.2, 0.8) * 0.4)
    flap = mix(strike(r, "steel", 1250, 0.09, 0.9, 0.1), at(strike(r, "steel", 1100, 0.08, 0.8, 0.09) * 0.6, 0.06))
    return fit(room(r, mix(small * 0.7, at(slam(r, 1.6), 0.65) * 1.1, at(slide_, 0.86) * 0.6, at(sit, 1.31), at(flap, 1.44) * 0.6), "hangar", 0.12), 1.85, 0.1)
