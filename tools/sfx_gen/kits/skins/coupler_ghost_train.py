"""Ghost Train (Coupler's Deep Space skin): a night express that was never on
the timetable. A whistle a long way off, slow iron wheels, and cold steam."""
from build import sound
from kits.coupler import chuff, knuckle
from studio import *

ID = "skins/coupler_ghost_train_"


def whistle(r, d, f=370.0, far=0.5, amp=None):
    """A steam whistle: three pipes, more breath than note, sagging at the end.
    `far` 0..1 is how much of it the distance has taken."""
    bend = line(d, (0, 0.9), (0.09, 1), (d * 0.7, 1), (d, 0.9)) * slow(r, d, 3, 0.994, 1.006)
    x = np.zeros(n_of(d))
    for k, a in ((1.0, 1.0), (1.19, 0.8), (1.498, 0.7)):
        g = f * k * bend
        x += (tone(g) + 0.35 * tone(g * 2.0, ph=1.0) + 0.12 * tone(g * 3.0)) * a
        x += sweep_filter(white(r, d), g * 2, 7.0) * a * 1.3
    x = lp(x, 5200 - 3300 * far, 2)
    return x * line(d, *(amp or [(0, 0), (0.07, 1), (d * 0.7, 0.85), (d, 0)])) * 0.4


def joint(r, size=1.0):
    """One bogie over a rail joint: ta-dum."""
    one = lambda f: mix(strike(r, "iron", f / size, 0.2, 0.8, 0.22), thud(0.16, 130 / size, 58, 0.04) * 0.9)
    return mix(one(290), at(one(325), 0.075) * 0.85)


def steam(r, d=0.5, f=1300):
    """Cold steam: softer and lower than a working engine's."""
    return gas(r, d, line(d, (0, f * 1.3), (d, f * 0.6)), 0.6, [(0, 0.2), (0.05, 1), (d * 0.5, 0.4), (d, 0)], 0.3) * 0.8


def rust(r, d, amp=None):
    """Dry iron turning on dry iron."""
    f = 640 * slow(r, d, 5, 0.85, 1.2)
    return bp(tone(f, shape="saw") * (0.5 + 0.5 * tone(np.full(n_of(d), 31.0))), 700, 4200) * slow(r, d, 14, 0.1, 1.0) * (line(d, *amp) if amp else bell(d, 0.5, 1.0)) * 0.28


@sound(ID + "attack", "attack", 3)
def attack(r):
    return room(r, mix(chuff(r, 0.8) * 0.5, at(joint(r, 0.85), 0.01), at(knuckle(r, 0.95, 0.3), 0.02) * 0.6, at(steam(r, 0.2), 0.08) * 0.4), "deck", 0.2)


@sound(ID + "q")
def hitch_chain(r):
    # The claw goes out on its chain, and a whistle answers from somewhere behind him.
    pay = chain(r, 0.55, [(0, 36), (0.2, 70), (0.55, 16)], 1350, 1.8, [(0, 0.4), (0.12, 1), (0.55, 0.2)])
    return room(r, mix(chuff(r, 1.1) * 0.8, whoosh(r, 0.45, 150, 800, 0.3, 1.0, 0.7) * 0.8, at(pay, 0.03) * 0.8, at(rust(r, 0.3), 0.04) * 0.6, at(whistle(r, 0.75, 440, 0.6), 0.06) * 0.6), "deck", 0.22)


@sound(ID + "q_impact", "hit", 2)
def hitched(r):
    return room(r, mix(knuckle(r, 1.05, 0.4), at(chain(r, 0.3, [(0, 60), (0.3, 8)], 1300, 1.8), 0.05) * 0.5, at(steam(r, 0.3), 0.04) * 0.5), "deck", 0.2)


@sound(ID + "w")
def buffer(r):
    # A wheel comes round, bites the rail, and steam closes over it.
    bite = mix(strike(r, "iron", 156, 0.9, 0.8, 0.5), strike(r, "plate", 268, 0.6, 0.8, 0.4) * 0.5, thud(0.35, 135, 46, 0.09))
    return room(r, mix(rust(r, 0.3) * 0.9, joint(r) * 0.7, at(bite, 0.13) * 1.1, at(joint(r, 1.1), 0.34) * 0.6, at(joint(r, 1.2), 0.6) * 0.4, steam(r, 0.65, 1100), at(whistle(r, 0.6, 330, 0.9), 0.2) * 0.25), "deck", 0.22)


@sound(ID + "e")
def drawbar(r):
    # A short blast, and every coupling behind him snatches tight in turn.
    run = mix(*[at(knuckle(r, 1.15 - 0.09 * i, 0.4), 0.11 + 0.085 * i) * (1.0 - 0.17 * i) for i in range(4)])
    return room(r, mix(chuff(r, 1.3), whistle(r, 0.3, 494, 0.3) * 0.7, whoosh(r, 0.32, 120, 620, 0.35, 0.9, 0.9) * 0.7, run, at(rust(r, 0.45), 0.12) * 0.7, at(steam(r, 0.4), 0.35) * 0.5), "deck", 0.22)


@sound(ID + "e_impact", "hit", 2)
def drawbar_hit(r):
    return room(r, mix(knuckle(r, 1.15, 0.4), joint(r, 1.2) * 0.6, thud(0.3, 135, 44, 0.085), at(rust(r, 0.2), 0.02) * 0.5), "deck", 0.2)


@sound(ID + "r", "ult")
def runaway_train(r):
    # The whistle blows across the whole run, and carriage after carriage goes by over the joints.
    d = 1.5
    t, going = 0.05, []
    while t < d - 0.2:
        going.append(at(joint(r, 1.0 + 0.05 * len(going)), t))
        t += max(0.15, 0.27 - 0.10 * t)
    t, puffs = 0.02, []
    while t < d - 0.2:
        puffs.append(at(chuff(r, 1.35), t) * 0.8)
        t += max(0.10, 0.2 - 0.09 * t)
    roll = bp(pink(r, d), 60, 520) * slow(r, d, 12, 0.5, 1.0) * 1.8
    run = mix(np.zeros(n_of(d)), *going, *puffs, roll, rust(r, d) * 0.5)[:n_of(d)] * line(d, (0, 0.6), (0.9, 1), (1.2, 0.75), (d, 0))
    return room(r, mix(whistle(r, 1.25, 349, 0.25, [(0, 0), (0.05, 1), (0.8, 0.9), (1.25, 0)]) * 1.3, at(whistle(r, 0.8, 311, 1.0), 0.9) * 0.4, run), "deck", 0.24)


@sound(ID + "r_stun", "land")
def end_of_the_line(r):
    # The brakes bite, the carriages run up behind one another, and the last of the steam sighs out.
    b = 0.7
    brake = sum(tone(np.full(n_of(b), f) * slow(r, b, 9, 0.98, 1.0), shape="saw") for f in (930, 1410, 1890)) * slow(r, b, 34, 0.3, 1.0) * line(b, (0, 0), (0.05, 1), (b, 0)) * 0.09
    cars = mix(*[at(knuckle(r, 1.35 - 0.1 * i, 0.8), 0.1 * i) * (1.0 - 0.22 * i) for i in range(4)])
    return room(r, mix(brake, burst(r, 0.9, 110, 36, 0.22), cars, at(steam(r, 0.65, 1000), 0.12) * 0.8), "deck", 0.22)


@sound(ID + "passive_slack", "soft", 2)
def slack(r):
    return room(r, mix(chain(r, 0.18, [(0, 60), (0.18, 26)], 1400, 1.6) * 0.7, at(joint(r, 0.8), 0.04) * 0.9, at(whistle(r, 0.4, 587, 0.9), 0.05) * 0.2), "tight", 0.2)


@sound(ID + "passive_ram", "hit", 2)
def ram(r):
    return room(r, mix(knuckle(r, 1.3, 0.6) * 1.1, at(joint(r, 1.2), 0.03) * 0.8, at(whistle(r, 0.45, 494, 0.8), 0.04) * 0.3, steam(r, 0.4) * 0.5), "deck", 0.2)


@sound(ID + "fall", "land")
def fall(r):
    # The wheels slow, joint by joint; his knees go at 0.75 s, the boiler comes down on
    # its buffers at 0.86 s, and the whistle dies with the lamp at 1.45 s.
    out, t = [], 0.0
    for i in range(4):
        out.append(at(mix(joint(r, 1.0 + 0.07 * i), chuff(r, 1.1) * 0.5), t) * (0.9 - 0.12 * i))
        t += 0.13 * 1.3 ** i
    down = mix(burst(r, 0.9, 105, 36, 0.2) * 0.7, strike(r, "plate", 92, 1.0, 0.7, 0.7), knuckle(r, 1.4, 0.9) * 0.8)
    moan = whistle(r, 1.5, line(1.5, (0, 349), (0.7, 340), (1.5, 208)), 0.7, [(0, 0), (0.15, 0.8), (1.0, 0.6), (1.5, 0)])
    return room(r, mix(mix(*out) * 0.35, moan * 0.4, at(knuckle(r, 1.2, 0.4), 0.75) * 0.6, at(down, 0.86) * 1.5, at(steam(r, 0.55, 900), 0.98) * 0.8), "deck", 0.2)
