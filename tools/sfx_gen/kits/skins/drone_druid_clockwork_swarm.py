"""Clockwork Swarm (Drone Druid's Deep Space skin): a wind-up beekeeper. Every
hive is a brass egg, every brood is wound with its own key: the first ticks and
flutters, the second whines thin and fast, the third clanks."""
from build import sound
from kits.skins._clockwork import *

ID = "skins/drone_druid_clockwork_swarm_"


def staff(r, size=1.0):
    """The gear-headed staff planted: brass on deck, its gear jingling."""
    return mix(strike(r, "iron", 235 / size, 0.35, 0.75, 0.3), thud(0.22, 150 / size, 62, 0.055), at(cog(r, 1250 / size ** 0.5, 0.25), 0.012) * 0.35)


def brood1(r, d, amp=None):
    return mix(wings(r, d, 125, 5, amp) * 0.8, ticks(r, beats(0.03, d - 0.05, 0.075, 0.075), 3000, 0.30))


def brood2(r, d, amp=None):
    return mix(wings(r, d, 265, 7, amp) * 0.8, ticks(r, beats(0.02, d - 0.05, 0.04, 0.04), 4200, 0.20))


def brood3(r, d, amp=None):
    clank = scatter(r, d, 15, lambda q: strike(q, "iron", q.uniform(260, 520), 0.09, 0.9, 0.16), amp, 0.4)
    return mix(wings(r, d, 74, 4, amp) * 0.9, clank * 0.8, whirr(r, d, 38, amp) * 0.4)


def egg(r, f=480):
    """A brass egg splitting along its seam."""
    return mix(strike(r, "bell", f, 0.6, 0.8, 0.18), strike(r, "plate", f * 0.6, 0.35, 0.8, 0.4) * 0.8, smack(r, 0.05, 700, 5500, 0.008) * 0.7)


def both(names, kind="cast"):
    """A sound for each brood key. In a match he always plays r1 to e3, never the plain keys."""
    def add(fn):
        for n in names:
            sound(ID + n, kind)(fn)
        return fn
    return add


@sound(ID + "attack", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.13, 260, 1300, 0.6) * 0.45, at(staff(r, 0.8), 0.015), at(wings(r, 0.26, 190 * r.uniform(0.9, 1.1), 3, [(0, 1), (0.26, 0)]), 0.03) * 0.7, at(tick(r, 3000), 0.13) * 0.5), "tight")


@sound(ID + "q")
def brood_shift(r):
    # One brood runs down as the next is wound up.
    d = 0.95
    return room(r, mix(staff(r) * 0.6, brood1(r, 0.55, [(0, 1), (0.3, 0.5), (0.55, 0)]), at(wind(r, 0.36, (18, 44), 1700), 0.12) * 0.8, at(mix(tick(r, 1800), cog(r, 980, 0.3) * 0.6), 0.5), at(brood2(r, d - 0.48, [(0, 0), (0.12, 1), (d - 0.48, 0)]), 0.48) * 0.9), "tight", 0.2)


@both(["r1"])
def sprout(r):
    # Staff planted at 0.2 s; the egg splits and its springs jump out.
    return room(r, mix(whoosh(r, 0.2, 180, 900, 0.7) * 0.5, at(staff(r, 1.3), 0.19) * 1.1, at(egg(r, 460), 0.24) * 0.8, at(sproing(r, 200, 0.5, True), 0.25) * 0.55, at(sproing(r, 270, 0.4, True), 0.34) * 0.4, at(brood1(r, 0.65, [(0, 0), (0.2, 1), (0.65, 0)]), 0.3)), "tight", 0.2)


@both(["r2"])
def hornet_nest(r):
    keys = mix(*[at(wind(r, 0.16, (40, 60), 2300 + 260 * i), 0.22 + 0.11 * i) for i in range(4)])
    return room(r, mix(whoosh(r, 0.2, 250, 1300, 0.7) * 0.5, at(staff(r, 1.0), 0.19), at(egg(r, 690), 0.21) * 0.6, keys * 0.7, at(brood2(r, 0.68, [(0, 0), (0.2, 1), (0.68, 0)]), 0.27) * 1.1), "tight", 0.2)


@both(["r3"])
def carapace_hatch(r):
    plates = mix(*[at(mix(strike(r, "iron", 300 - 34 * i, 0.3, 0.95, 0.3), thud(0.14, 160, 70, 0.04)) * (0.5 + 0.14 * i), 0.2 + 0.12 * i) for i in range(4)])
    return room(r, mix(whoosh(r, 0.2, 130, 700, 0.7) * 0.5, at(staff(r, 1.5), 0.19) * 0.9, plates, at(wind(r, 0.4, (12, 24), 900), 0.2) * 0.6, at(brood3(r, 0.74, [(0, 0), (0.25, 1), (0.74, 0)]), 0.35) * 1.1), "tight", 0.2)


@both(["w1"])
def thornhide(r):
    # Brass spines flick up one after the other and lock.
    spines = mix(*[at(mix(strike(r, "steel", 620 + 95 * i, 0.12, 0.95, 0.1), strike(r, "plate", 300 + 30 * i, 0.1, 0.9, 0.3) * 0.7), 0.08 + 0.038 * i) for i in range(9)])
    return room(r, mix(staff(r) * 0.6, wind(r, 0.42, (22, 34), 1300) * 0.5, spines, at(mix(strike(r, "iron", 190, 0.5, 0.7, 0.4), tick(r, 1500)), 0.45) * 0.8, at(brood1(r, 0.6), 0.3) * 0.5), "tight", 0.2)


@both(["w2"])
def stinger_frenzy(r):
    # Overwound: the ticking blurs into a whine.
    d = 0.95
    over = mix(whirr(r, d, glide(d, 60, 260, 0.7), [(0, 0.3), (0.6, 1), (d, 0)]) * 0.6, ticks(r, beats(0.02, 0.8, 0.09, 0.022), 3600, 0.6))
    return room(r, mix(staff(r, 0.8) * 0.6, over, wings(r, d, 300, 8, [(0, 0.2), (0.5, 1), (d, 0)]) * 1.0, at(sproing(r, 480, 0.3, True), 0.72) * 0.35), "tight", 0.2)


@both(["w3"])
def commandeer(r):
    # Beetles latch on, find the keyhole, and wind a cannon minion their way.
    latches = mix(*[at(strike(r, "plate", 520 - 50 * i, 0.18, 0.95, 0.2), 0.10 + 0.08 * i) for i in range(4)]) * 0.8
    return room(r, mix(staff(r, 1.1) * 0.7, brood3(r, 0.9) * 0.8, latches, at(wind(r, 0.34, (16, 26), 760), 0.42) * 1.0, at(mix(strike(r, "iron", 165, 0.7, 0.75, 0.5), thud(0.3, 130, 50, 0.08), tick(r, 1300)), 0.78)), "tight", 0.2)


def order(names, voice, f):
    @both(names)
    def go(r):  # staff levelled at the target at 0.12 s, two bright notes off its gear, and the brood goes
        call = mix(strike(r, "bell", f, 0.5, 0.6, 0.14), at(strike(r, "bell", f * 1.5, 0.5, 0.6, 0.14), 0.13))
        return room(r, mix(whoosh(r, 0.18, 260, 1500, 0.65, 1.3, 0.3) * 0.6, at(staff(r, 0.9), 0.11) * 0.7, at(call, 0.1) * 0.55, at(voice(r, 0.58, [(0, 0.4), (0.15, 1), (0.58, 0)]), 0.14) * 1.1), "tight", 0.2)
    return go


order(["e1"], brood1, 523)
order(["e2"], brood2, 784)


@both(["e3"])
def bombard(r):
    # A heavy hammer cocks, tooth by tooth, and the cannon answers.
    return room(r, mix(at(staff(r, 1.2), 0.1) * 0.8, wind(r, 0.38, (14, 24), 820) * 0.8, brood3(r, 0.8) * 0.6, at(mix(boom(r, 0.7, 115, 38, 0.18), strike(r, "iron", 150, 0.5, 0.8, 0.5) * 0.6), 0.42), at(spill(r, 0.5, 5), 0.5) * 0.3), "tight", 0.2)


@sound(ID + "passive", -17.0)
def tending(r):
    # A quarter turn of a small key, and something purrs.
    return room(r, mix(wind(r, 0.14, (26, 34), 2200) * 0.7, at(cog(r, 1175, 0.4), 0.15) * 0.5, at(wings(r, 0.35, 150, 3, [(0, 0), (0.1, 1), (0.35, 0)]), 0.12) * 0.4), "tight")


@sound(ID + "fall", "land")
def fall(r):
    # His key runs down; his knees give at 0.48 s, he slides down the staff to 1.04 s, his brow meets it
    # at 1.41 s, and the last beetle lands on him. At 1.55 s he comes apart and the rest fly off.
    down = mix(ticks(r, beats(0.02, 1.36, 0.07, 0.36), 2100, 0.8), whirr(r, 1.0, glide(1.0, 80, 14), [(0, 0.8), (1.0, 0.1)]) * 0.5)
    knees = mix(thud(0.25, 125, 56, 0.07), strike(r, "iron", 260, 0.25, 0.7, 0.25))
    slide = groan(r, 0.5, glide(0.5, 95, 45), 0.6, [(0, 0.3), (0.5, 1)], (420, 930, 1800))
    drop = mix(thud(0.4, 120, 46, 0.1) * 1.1, strike(r, "plate", 175, 0.5, 0.7, 0.4) * 0.8, cog(r, 610, 0.4) * 0.7)
    brow = mix(strike(r, "bell", 523, 0.4, 0.6, 0.1), strike(r, "iron", 330, 0.2, 0.7, 0.2))
    away = wings(r, 0.6, 140, 6, [(0, 0), (0.2, 1), (0.6, 0)])
    return room(r, mix(down * 0.6, at(knees, 0.48) * 0.6, at(slide, 0.54) * 0.3, at(drop, 1.04) * 1.5, at(brow, 1.41) * 0.45, at(tick(r, 3200), 1.47) * 0.4, at(spill(r, 0.45, 6), 1.57) * 0.5, at(away, 1.53) * 0.6), "tight", 0.2)
