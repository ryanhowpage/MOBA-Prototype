"""Kessler: dead satellites. Thin tin, cracked solar glass, re-entry roar, and a transmitter that hasn't noticed it is dead."""
from build import sound
from studio import *


def tin(r, f=520, d=0.3):
    """Satellite skin: thin sheet that buckles more than it rings."""
    wob = 1 + 0.25 * np.sin(2 * math.pi * r.uniform(17, 26) * tt(d))
    return mix(strike(r, "plate", f, d, 0.95, 0.5) * wob, bp(white(r, d), 1500, 7000) * decay(d, 0.03) * 0.8)


def panel(r, d=0.4, amt=1.0):
    """A solar panel giving way: small dry glass over tin."""
    return shards(r, d, [(0, 110 * amt), (d, 12)], 2300, None, 0.5, "glass")


def blip(r, f=1480, n=3, gap=0.055, sag=0.94):
    """A dead satellite's telemetry, still sending, a little flatter each time. In most of what she does."""
    # Keep short bursts unchanged. Longer trains reach the sixth beep's
    # original 10% level on their last beep without reversing polarity.
    step = min(0.18, 0.9 / max(1, n - 1))
    x = []
    for i in range(n):
        d = 0.038
        g = tone(np.full(n_of(d), f * sag ** i)) + 0.35 * tone(np.full(n_of(d), f * sag ** i * 2.0))
        x.append(at(drive(g, 2.2) * bell(d, 0.3, 0.7), i * gap) * (1 - step * i))
    y = mix(*x)
    return bp(y + white(r, len(y) / SR)[:len(y)] * 0.25 * (np.abs(y) > 0.01), 700, 3600) * 0.6


def junk(r, d, rate=40, amp=None):
    """A cloud of scrap knocking together."""
    return scatter(r, d, rate, lambda q: tin(q, q.uniform(420, 1900), 0.13), amp or [(0, 1), (d, 0.1)], 0.6) * 0.55


def burn(r, d, amp=None, f0=300, f1=1500):
    """Re-entry: a tearing roar that drops as it goes by."""
    x = sweep_filter(pink(r, d), glide(d, f1, f0), 0.7) * 2.0 + bp(white(r, d), 2200, 8000) * 0.35
    return x * slow(r, d, 26, 0.45, 1.0) * line(d, *(amp or [(0, 0.2), (d * 0.9, 1), (d, 0)]))


@sound("attacks/kessler", "attack", 3)
def attack(r):
    # The glove flicks a piece off the ring.
    return room(r, mix(tin(r, r.uniform(640, 780), 0.2), whoosh(r, 0.22, 700, 2900, 0.25, 1.6, 0.3) * 1.1, thump(0.1, 230, 110, 0.025) * 0.6), "tight")


@sound("attacks/hit_kessler", "hit", 2)
def attack_hit(r):
    return room(r, mix(tin(r, 560, 0.2), panel(r, 0.15) * 0.7, thump(0.12, 190, 85, 0.035)), "tight")


@sound("champions/kessler_q")
def shrapnel(r):
    # The ring blasts wide and a satellite comes down burning; it hits at 0.4 s.
    return room(r, mix(junk(r, 0.25, 70) * 0.8, tin(r, 430, 0.3) * 0.6, burn(r, 0.42, [(0, 0.1), (0.38, 1.2), (0.42, 0)], 380, 2600) * 1.3, at(blip(r, 1760, 5, 0.06, 0.93), 0.05) * 1.0), "deck")


@sound("champions/kessler_q_land", "land")
def shrapnel_land(r):
    return room(r, mix(smack(r, 0.08, 500, 9000, 0.014), boom(r, 0.8, 140, 42, 0.17) * 1.1, tin(r, 240, 0.7) * 1.0, tin(r, 370, 0.5) * 0.7, at(panel(r, 0.8, 1.2), 0.02) * 1.3, at(junk(r, 0.8, [(0, 60), (0.8, 6)]), 0.05) * 0.8), "deck", 0.2)


@sound("champions/kessler_w")
def scrap_field(r):
    # The ring drops to the floor and a belt of wreckage starts to turn, coming round and round.
    d = 1.5
    t = tt(d)
    belt = junk(r, d, [(0, 20), (0.35, 48), (d, 22)], [(0, 0.4), (0.4, 1), (d, 0.15)])
    belt = belt[:n_of(d)] * (0.35 + 0.65 * np.sin(2 * math.pi * 1.9 * t) ** 2)
    swirl = bp(pink(r, d), 260, 1200) * (0.4 + 0.6 * np.sin(2 * math.pi * 1.9 * t + 0.5) ** 2) * line(d, (0, 0), (0.3, 1), (d, 0))
    return room(r, mix(tin(r, 330, 0.4) * 0.8, thump(0.25, 150, 58, 0.07) * 0.8, belt * 1.4, swirl * 1.2, groan(r, 0.7, 75, 0.8, [(0, 0), (0.15, 1), (0.7, 0)], (260, 620, 1400)) * 0.5, at(blip(r, 1245, 2, 0.09), 0.5) * 0.4), "deck")


@sound("champions/kessler_e")
def clear_orbit(r):
    # Her scrap cinches in, spins hard and locks round them, plate by plate.
    locks = mix(*[at(mix(strike(r, "steel", 620 * 1.12 ** i, 0.3, 0.8, 0.25), tin(r, 700 + 90 * i, 0.12) * 0.6), 0.16 + 0.05 * i) * 0.6 for i in range(6)])
    spin = whoosh(r, 0.5, 420, 2300, 0.35, 1.5, 0.4) * (0.6 + 0.4 * np.sin(2 * math.pi * 15 * tt(0.5)))
    hum = tone(line(0.9, (0, 196), (0.4, 294), (0.9, 294))) * line(0.9, (0, 0), (0.35, 0.5), (0.9, 0))
    return room(r, mix(spin * 1.1, locks, hum * 0.7, at(blip(r, 1175, 3, 0.07, 1.12), 0.42) * 0.7), "deck", 0.2)


@sound("champions/kessler_r", "ult")
def syndrome(r):
    # The first collision: the ring swells overhead, tears, and one wreck goes tumbling off.
    torn = mix(tin(r, 210, 0.9), tin(r, 330, 0.7) * 0.8, groan(r, 0.6, glide(0.6, 160, 50), 1.0, [(0, 1), (0.6, 0)], (290, 700, 1500)) * 0.7)
    d = 1.2
    tumble = burn(r, d, [(0, 0), (0.12, 1), (d, 0)], 260, 1500) * (0.55 + 0.45 * np.sin(2 * math.pi * 5 * tt(d)))
    return room(r, mix(whoosh(r, 0.25, 260, 1900, 0.8) * 0.8, at(mix(boom(r, 1.2, 125, 34, 0.28) * 1.1, torn), 0.1), at(tumble, 0.2) * 1.0, at(junk(r, 1.3, [(0, 65), (1.3, 8)]), 0.12) * 1.0, at(panel(r, 0.9), 0.14) * 0.7, at(blip(r, 1865, 9, 0.075, 0.955), 0.3) * 0.9), "hangar", 0.18)


@sound("champions/kessler_r_impact", "hit", 2)
def collision(r):
    # Each one breaks up on them and throws the next.
    return room(r, mix(thump(0.3, 160, 50, 0.08, 1.9), tin(r, 290, 0.5), panel(r, 0.4) * 0.9, junk(r, 0.35, 60) * 0.7, burn(r, 0.3, [(0, 0.7), (0.3, 0)]) * 0.5), "deck", 0.18)


@sound("champions/kessler_passive", "soft")
def cascade(r):
    # A shard is caught and swings into orbit.
    return room(r, mix(whoosh(r, 0.22, 600, 2200, 0.5, 1.8, 0.2) * 0.9, at(mix(tin(r, 980, 0.2), strike(r, "steel", 880, 0.25, 0.7, 0.2) * 0.6), 0.1)), "tight")


@sound("champions/kessler_passive_cascade_spend", "soft")
def cascade_spend(r):
    # All of them go at once.
    shots = mix(*[at(mix(tin(r, 700 - 70 * i, 0.18), whoosh(r, 0.1, 900, 3200, 0.3, 1.6, 0.2) * 0.5), 0.035 * i) for i in range(4)])
    return room(r, mix(shots, at(panel(r, 0.3), 0.1) * 0.6, at(blip(r, 1480, 2, 0.05), 0.1) * 0.5), "deck")


@sound("champions/kessler_fall", "land")
def fall(r):
    # The glove cuts out, she goes down on her side at 1.05 s, and the ring rains down round her until 1.5 s.
    rain = junk(r, 1.15, [(0, 5), (0.6, 26), (1.0, 34), (1.15, 8)], [(0, 0.3), (0.7, 1), (1.15, 0.4)])
    return room(r, mix(tone(glide(0.45, 294, 60)) * decay(0.45, 0.2) * 0.4, blip(r, 1397, 8, 0.13, 0.9) * 0.4, at(rain, 0.35) * 0.9, at(cloth(r, 0.3), 0.5) * 0.4,
                       at(mix(thump(0.4, 125, 45, 0.11) * 1.4, strike(r, "plate", 230, 0.4, 0.7, 0.5) * 0.8) * 1.5, 1.05), at(mix(tin(r, 310, 0.6), panel(r, 0.3) * 0.5), 1.45) * 0.6), "deck")
