"""Thrum (file id drone_druid): a beekeeper monk. Wings, honeycomb, a wooden staff, and three broods:
Bramble (bees, deep and furry), Hornet (thin and angry), Carapace (beetles, copper shells)."""
from build import sound
from studio import *


def bees(r, d, amp=None, n=9):
    return swarm(r, d, 165, n, amp, 0.12, 1700) * 1.1


def hornets(r, d, amp=None, n=8):
    return swarm(r, d, 330, n, amp, 0.16, 5200) * 1.0


def beetles(r, d, amp=None, n=6):
    shell = scatter(r, d, 34, lambda q: strike(q, "plate", q.uniform(480, 1100), 0.05, 0.9, 0.12), None, 0.5)[:n_of(d)] * 0.5
    return mix(swarm(r, d, 88, n, None, 0.1, 1200) * 1.2, shell) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def staff(r, size=1.0):
    return mix(strike(r, "wood", 196 / size, 0.35, 0.8, 1.2), thump(0.22, 150 / size, 62, 0.055), strike(r, "steel", 1320, 0.25, 0.4, 0.3) * 0.12)


def hum(r, f, d=0.9):
    """The hive answering: a hummed note."""
    return lp(tone(np.full(n_of(d), float(f)), shape="saw"), f * 4) * bell(d, 0.4, 1.2) * 0.4


def comb(r, d=0.4):
    """Wax cells cracking open."""
    return scatter(r, d, 60, lambda q: strike(q, "wood", q.uniform(700, 1900), 0.05, 0.8, 0.5), [(0, 0.4), (d * 0.6, 1), (d, 0.2)], 0.5) * 0.6


@sound("attacks/drone_druid", "attack", 3)
def attack(r):
    return room(r, mix(whoosh(r, 0.14, 250, 1300, 0.6) * 0.5, at(staff(r, 0.75), 0.02) * 0.8, at(swarm(r, 0.3, 260, 3, [(0, 1), (0.3, 0)], 0.1, 3600), 0.03) * 1.2), "tight")


@sound("champions/drone_druid_q")
def brood_shift(r):
    # He turns and beckons; one swarm leaves, another arrives.
    d = 0.95
    return room(r, mix(staff(r) * 0.6, whoosh(r, 0.35, 200, 1000, 0.5) * 0.5, bees(r, d, [(0, 1), (0.4, 0.4), (0.6, 0), (d, 0)]), hornets(r, d, [(0, 0), (0.3, 0), (0.6, 1), (d, 0)]) * 0.8, at(comb(r, 0.35), 0.2) * 0.6, at(hum(r, 220, 0.7), 0.2), at(hum(r, 330, 0.6), 0.3) * 0.7), "deck")


def both(names, kind="cast"):
    """The same sound under more than one file name (the plain key is what menus play)."""
    def add(fn):
        for n in names:
            sound("champions/drone_druid_" + n, kind)(fn)
        return fn
    return add


@both(["r", "r1"])
def sprout(r):  # staff up at 0.05 s, planted at 0.2 s: melee brood
    return room(r, mix(whoosh(r, 0.2, 180, 900, 0.7) * 0.6, at(staff(r, 1.3) * 1.1, 0.19), at(rubble(r, 0.4, 520) * 0.5, 0.2), at(comb(r, 0.5), 0.24), at(groan(r, 0.5, 50, 1.0, None, (300, 690, 1400)), 0.22) * 0.5, at(bees(r, 0.95, [(0, 0), (0.25, 1), (0.95, 0)]), 0.3) * 1.2), "deck")


@both(["r2"])
def hornet_nest(r):
    paper = scatter(r, 0.5, 150, lambda q: bp(white(q, 0.012), 1200, 6500) * decay(0.012, 0.003) * 1.4, [(0, 0.2), (0.3, 1), (0.5, 0)], 0.5)[:n_of(0.5)] * 0.7
    return room(r, mix(whoosh(r, 0.2, 250, 1300, 0.7) * 0.6, at(staff(r, 1.0), 0.19), at(paper, 0.2), at(hornets(r, 1.05, [(0, 0), (0.2, 1), (1.05, 0)]), 0.25) * 1.3), "deck")


@both(["r3"])
def carapace_hatch(r):
    cracks = mix(*[at(mix(strike(r, "plate", 360 - 40 * i, 0.25, 1.0, 0.4), thump(0.14, 160, 70, 0.04)) * (0.5 + 0.14 * i), 0.2 + 0.12 * i) for i in range(4)])
    return room(r, mix(whoosh(r, 0.2, 130, 700, 0.7) * 0.6, at(staff(r, 1.5), 0.19) * 0.9, cracks, at(beetles(r, 1.0, [(0, 0), (0.3, 1), (1.0, 0)]), 0.35) * 1.3), "deck")


@both(["w", "w1"])
def thornhide(r):
    thorns = mix(*[at(strike(r, "wood", 300 + 45 * i, 0.12, 1.0, 0.7), 0.1 + 0.035 * i) for i in range(9)]) * 0.7
    return room(r, mix(strike(r, "wood", 196, 0.3, 0.7, 1.0) * 0.5, thorns * 1.6, groan(r, 0.6, glide(0.6, 40, 95), 1.0, None, (520, 1150, 2300)) * 0.8, at(bees(r, 0.8), 0.15) * 0.35, at(hum(r, 147, 0.9), 0.2) * 0.8), "deck")


@both(["w2"])
def stinger_frenzy(r):
    d = 0.95
    wild = swarm(r, d, 360, 11, [(0, 0.3), (0.4, 1), (d, 0)], 0.25, 6500) * (0.6 + 0.4 * np.abs(np.sin(2 * math.pi * 7 * tt(d))))
    return room(r, mix(staff(r, 0.8) * 0.6, wild * 1.4, tone(glide(0.5, 330, 660)) * line(0.5, (0, 0), (0.45, 0.35), (0.5, 0))), "deck")


@both(["w3"])
def commandeer(r):
    # He takes over a cannon minion: shells latch on and it changes sides.
    latches = mix(*[at(strike(r, "plate", 520 - 50 * i, 0.18, 0.95, 0.25), 0.12 + 0.09 * i) for i in range(4)]) * 0.8
    return room(r, mix(staff(r, 1.1) * 0.7, beetles(r, 1.1) * 0.9, latches, at(mix(strike(r, "iron", 165, 0.8, 0.7, 0.8), thump(0.3, 130, 50, 0.08)), 0.5), at(hum(r, 110, 0.9), 0.45), at(hum(r, 165, 0.8), 0.5) * 0.8), "deck")


def order(names, voice, f):
    @both(names)
    def go(r):  # staff levelled at the target at 0.12 s, and the brood goes
        return room(r, mix(whoosh(r, 0.18, 260, 1500, 0.65, 1.3, 0.3) * 0.8, at(staff(r, 0.9), 0.11) * 0.7, at(hum(r, f, 0.35), 0.1), at(hum(r, f * 1.5, 0.45), 0.24), at(voice(r, 0.85, [(0, 0.4), (0.15, 1), (0.85, 0)]), 0.14) * 1.3), "deck")
    return go


order(["e", "e1"], bees, 196)
order(["e2"], hornets, 294)


@both(["e3"])
def bombard(r):
    # Beetles call the shot: a low horn, and a cannon answers.
    horn = lp(tone(line(0.6, (0, 98), (0.1, 110), (0.6, 110)), shape="saw"), 900) * line(0.6, (0, 0), (0.05, 1), (0.4, 0.8), (0.6, 0)) * 0.7
    return room(r, mix(at(staff(r, 1.2), 0.1) * 0.8, horn, beetles(r, 0.8) * 0.7, at(mix(boom(r, 0.7, 115, 38, 0.18), strike(r, "iron", 150, 0.5, 0.8, 0.5) * 0.5), 0.42)), "deck")


@sound("champions/drone_druid_passive", -17.0)
def tending(r):
    return room(r, mix(hum(r, 294, 0.5), at(hum(r, 440, 0.5), 0.1) * 0.7, bees(r, 0.5, None, 4) * 0.4, strike(r, "bell", 1175, 0.4, 0.4, 0.3) * 0.25), "tight")


@sound("champions/drone_druid_fall", "land")
def fall(r):
    # He kneels at 0.6 s and folds at 1.27 s; the staff clatters and the bees go up and away.
    away = swarm(r, 1.7, line(1.7, (0, 165), (0.6, 180), (1.7, 330)), 10, [(0, 0.3), (0.5, 1), (1.0, 0.8), (1.7, 0)], 0.2, 2600)
    clatter = mix(*[at(strike(r, "wood", 260 + 40 * i, 0.2, 0.9, 1.0), 1.18 + 0.5 * (1 - 0.7 ** i)) * 0.75 ** i for i in range(6)])
    return room(r, mix(away * 1.1, at(mix(thump(0.25, 125, 56, 0.07), cloth(r, 0.3, 1.2)), 0.6) * 0.8, at(mix(thump(0.4, 115, 45, 0.1) * 1.1, cloth(r, 0.35, 1.5), comb(r, 0.3) * 0.5), 1.27), clatter * 0.8), "deck")
