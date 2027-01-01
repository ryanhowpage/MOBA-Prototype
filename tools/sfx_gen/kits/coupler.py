"""Coupler: a freight tug. Knuckle couplings, chain, brake air, and an exhaust that beats faster as he pulls."""
from build import sound
from studio import *


def knuckle(r, size=1.0, d=0.8):
    """Two couplings meeting: the first touch, then the jaw dropping shut."""
    jaw = mix(strike(r, "iron", 142 / size, d, 0.8, 0.45), strike(r, "plate", 310 / size, d * 0.6, 0.9, 0.35) * 0.6, thump(0.34, 140 / size, 44, 0.09, 2.0) * 1.1, smack(r, 0.06, 500, 5000, 0.01) * 0.8)
    return mix(strike(r, "iron", 265 / size, 0.12, 0.8, 0.12) * 0.55, at(jaw, 0.045))


def air(r, d=0.4, f=2100):
    """Brakes letting go."""
    return gas(r, d, line(d, (0, f * 1.4), (d, f * 0.8)), 0.6, [(0, 0.2), (0.02, 1), (d * 0.5, 0.5), (d, 0)], 0.2) * 0.9


def chuff(r, size=1.0):
    """One beat of the exhaust: a hard, hollow cough of steam."""
    d = 0.16 * size
    return mix(bp(pink(r, d), 90, 900) * decay(d, 0.035 * size, 0.004) * 3.2, bp(white(r, d), 900, 4200) * decay(d, 0.022 * size, 0.004) * 0.8, thump(d, 125, 58, 0.04 * size) * 0.8)


def horn(r, d, amp=None):
    """A freight horn: five trumpets a little out of tune, blown hard."""
    x = np.zeros(n_of(d))
    for f in (233.1, 277.2, 349.2, 415.3, 466.2):
        g = f * (1 + r.uniform(-0.004, 0.004)) * line(d, (0, 0.95), (0.07, 1), (d, 0.985))
        x += tone(g, shape="saw", ph=r.uniform(0, 6))
    x = lp(drive(x * 0.35, 2.0), 2600, 2) + bp(pink(r, d), 600, 3000) * 0.25
    return x * line(d, *(amp or [(0, 0), (0.04, 1), (d * 0.75, 0.9), (d, 0)])) * 0.6


def spring(r, f=92, d=0.55):
    """A buffer spring taking the blow and shivering."""
    t = tt(d)
    return tone(f * (1 + 0.12 * np.exp(-t / 0.1) * np.sin(2 * np.pi * 21 * t)), shape="saw") * decay(d, 0.14, 0.002) * 0.4 + strike(r, "steel", f * 5, d, 0.7, 0.2) * 0.35


@sound("attacks/coupler", "attack", 3)
def attack(r):
    # The claw comes over and its jaws snap shut.
    return room(r, mix(whoosh(r, 0.13, 110, 480, 0.8, 1.0, 0.8) * 0.7, chuff(r, 0.8) * 0.4, at(knuckle(r, 0.7, 0.2), 0.005) * 0.7, at(chain(r, 0.34, 58, 2100, 1.4, [(0, 1), (0.34, 0.1)]), 0.05) * 1.1), "deck")


@sound("champions/coupler_q")
def hitch_chain(r):
    # The claw is wound back and flung at 0.04 s, its chain paying out behind it.
    pay = chain(r, 0.55, [(0, 40), (0.2, 85), (0.55, 20)], 1750, 1.3, [(0, 0.4), (0.12, 1), (0.55, 0.2)])
    return room(r, mix(chuff(r, 1.1) * 0.8, air(r, 0.25) * 0.4, at(mix(knuckle(r, 0.6, 0.3) * 0.7, whoosh(r, 0.45, 170, 900, 0.3, 1.0, 0.7)), 0.03), at(pay, 0.04) * 1.0), "deck")


@sound("champions/coupler_q_impact", "hit", 2)
def hitched(r):
    return room(r, mix(knuckle(r, 0.9, 0.6), at(chain(r, 0.3, [(0, 70), (0.3, 8)], 1700, 1.2), 0.05) * 0.6), "deck")


@sound("champions/coupler_w")
def buffer(r):
    # Steam out of the cylinders, then four sprung stops slam out one on the heels of the other.
    stops = mix(*[at(mix(strike(r, "iron", 170 + 22 * i, 0.5, 0.8, 0.35), thump(0.24, 145, 52, 0.07), smack(r, 0.04, 500, 4000, 0.008) * 0.6), 0.05 + 0.032 * i) * (1.0 - 0.1 * i) for i in range(4)])
    return room(r, mix(air(r, 0.7, 1700) * 1.0, stops, at(spring(r, 88, 0.6), 0.07) * 1.0, at(spring(r, 117, 0.5), 0.13) * 0.7, at(knuckle(r, 1.2, 0.8), 0.13) * 0.6), "deck")


@sound("champions/coupler_e")
def drawbar(r):
    # A lunge on two hard beats, then both claws yank back at 0.12 s and everything on the chain comes with them.
    haul = mix(chain(r, 0.4, [(0, 90), (0.4, 15)], 1500, 1.5, [(0, 1), (0.4, 0.2)]), groan(r, 0.35, glide(0.35, 44, 88), 0.6, None, (170, 390, 860)) * 0.8)
    return room(r, mix(chuff(r, 1.3) * 1.1, at(chuff(r, 1.2), 0.07) * 0.9, whoosh(r, 0.32, 120, 620, 0.35, 0.9, 0.9) * 0.8, at(mix(haul, knuckle(r, 1.1, 0.7)), 0.11), at(chuff(r, 1.1), 0.22) * 0.6, at(air(r, 0.35), 0.3) * 0.4), "deck")


@sound("champions/coupler_e_impact", "hit", 2)
def drawbar_hit(r):
    return room(r, mix(knuckle(r, 1.05, 0.6) * 1.0, spring(r, 104, 0.35) * 0.6, thump(0.3, 140, 46, 0.085)), "deck")


@sound("champions/coupler_r", "ult")
def runaway_train(r):
    # The horn, and a train getting faster over its rail joints. It rolls on and away past the longest run
    # (1.25 s with Through Train); the stop is end_of_the_line's, whenever it comes.
    d = 1.5
    level = line(d, (0, 0.6), (0.9, 1), (1.1, 0.8), (d, 0))
    t, beats = 0.02, []
    while t < d - 0.15:
        beats.append(at(chuff(r, 1.25) * (0.8 + 0.4 * min(t, 1.0)), t))
        t += max(0.075, 0.15 - 0.075 * t)
    joints = mix(*[at(mix(strike(r, "iron", 330, 0.14, 0.9, 0.16), strike(r, "iron", 372, 0.14, 0.9, 0.16) * 0.8), t2) * 0.6 for t2 in (0.16, 0.22, 0.42, 0.475, 0.65, 0.7, 0.84, 0.885, 1.01, 1.05, 1.17, 1.21)])
    run = mix(np.zeros(n_of(d)), *beats, joints)[:n_of(d)]
    roll = bp(pink(r, d), 70, 700) * slow(r, d, 16, 0.5, 1.0) * 1.8
    return room(r, mix(horn(r, 0.95) * 1.1, (run + roll) * level), "hangar", 0.16)


@sound("champions/coupler_r_stun", "land")
def end_of_the_line(r):
    # The brakes bite and everyone he hauled runs up against the buffers.
    b = 0.6
    brake = sum(tone(np.full(n_of(b), f) * slow(r, b, 9, 0.99, 1.01), shape="saw") for f in (1180, 1760, 2330)) * slow(r, b, 40, 0.3, 1.0) * line(b, (0, 0), (0.05, 1), (b, 0)) * 0.10
    return room(r, mix(brake, at(air(r, 0.7, 1800), 0.08) * 0.6, at(chain(r, 0.5, [(0, 60), (0.5, 6)], 1500, 1.5), 0.03) * 0.5, boom(r, 0.9, 112, 36, 0.22) * 1.0, knuckle(r, 1.3, 1.1) * 1.1, at(knuckle(r, 1.1, 0.7), 0.1) * 0.6, at(spring(r, 78, 0.6), 0.05) * 0.8), "hangar", 0.17)


@sound("champions/coupler_passive_slack", "soft", 2)
def slack(r):
    # A link takes up its slack.
    return room(r, mix(chain(r, 0.18, [(0, 80), (0.18, 30)], 1800, 1.0) * 0.8, at(knuckle(r, 0.7, 0.3), 0.06) * 0.9), "tight")


@sound("champions/coupler_passive_ram_ready", "soft")
def head_of_steam(r):
    # He has a head of steam up: two quickening beats and the brakes let go.
    return room(r, mix(chuff(r, 0.8) * 0.7, at(chuff(r, 0.95), 0.13) * 0.9, at(air(r, 0.3, 2300), 0.2) * 0.6), "tight")


@sound("champions/coupler_passive_ram", "hit", 2)
def ram(r):
    # The whole engine's weight behind one blow, and the spring behind that.
    return room(r, mix(chuff(r, 1.3) * 0.8, knuckle(r, 1.25, 0.6) * 1.1, boom(r, 0.5, 118, 42, 0.12) * 0.7, at(spring(r, 98, 0.4), 0.04) * 0.6), "deck")


@sound("bodies/coupler_loop", "loop", 1, True)
def engine(r):
    # His engine ticking over: a slow, even beat with a breath of steam between.
    d = 6.6
    step = 0.3
    beats = mix(np.zeros(n_of(d)), *[at(chuff(r, 0.9) * r.uniform(0.75, 1.0) * (1.0 if i % 2 else 0.7), step * i) for i in range(int((d - 0.3) / step) + 1)])[:n_of(d)]
    return mix(beats, lp(tone(np.full(n_of(d), 46.7) * slow(r, d, 1, 0.99, 1.01), shape="saw"), 900) * 0.2, bp(pink(r, d), 450, 1400) * slow(r, d, 6, 0.4, 1.0) * 0.45, bp(white(r, d), 1500, 4500) * slow(r, d, 1.5, 0.1, 0.35) * 0.3)


@sound("champions/coupler_fall", "land")
def fall(r):
    # The engine coughs and stalls, the chains drop slack at 0.75 s, and the whole tug goes over at 1.05 s.
    t, beats = 0.0, []
    for i in range(6):
        beats.append(at(chuff(r, 1.1 + 0.1 * i) * (1.0 - 0.12 * i), t))
        t += 0.09 * 1.28 ** i
    down = mix(boom(r, 0.9, 105, 36, 0.2), strike(r, "plate", 96, 1.0, 0.7, 0.7), knuckle(r, 1.4, 0.9) * 0.8)
    return room(r, mix(mix(*beats) * 0.55, at(chain(r, 0.4, [(0, 90), (0.4, 10)], 1500, 1.6), 0.72) * 0.8, at(down, 1.03) * 1.3, at(air(r, 0.7, 1300), 1.15) * 0.7), "hangar", 0.13)
