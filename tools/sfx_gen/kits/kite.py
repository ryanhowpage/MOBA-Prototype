"""Kite: three patched-up survey drones and a jet pack. Little rotors, little jets, and each drone has something to say."""
from build import sound
from studio import *


def rotor(r, d, f, amp=None, thrust=0.4):
    """One drone: a nasal four-blade buzz and the air it moves. `f` a number or a curve."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, 9, 0.98, 1.03)
    x = tone(f, shape="square") + 0.6 * tone(f * 1.021, shape="saw", ph=2.0) + 0.3 * tone(f * 4.01)
    x = bp(x, 240, 4200, 1) * (0.75 + 0.25 * np.sin(2 * math.pi * 27 * tt(d)))
    return mix(x * 0.42, bp(pink(r, d), 700, 3600) * thrust) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def flyby(r, d, f=330, peak=0.45, away=0.72):
    """A drone tearing past: louder, then lower."""
    k = 1 / (1 + np.exp(-(tt(d) / d - peak) * 14))
    return rotor(r, d, f * (1 + (away - 1) * k), None, 0.7) * bell(d, peak, 2.2) * 1.5


def chirp(r, up=True, f=1500, n=2):
    """A drone answering its name: a quick servo warble. In most of Kite's sounds."""
    x = []
    for i in range(n):
        d = 0.05
        g = f * 1.18 ** (i if up else -i)
        x.append(at((tone(glide(d, g, g * (1.5 if up else 0.7))) + 0.3 * tone(glide(d, g * 2, g * 3 if up else g * 1.4))) * bell(d, 0.3, 0.8), 0.055 * i))
    return mix(*x) * 0.45


def jet(r, d, amp=None, f=1500):
    """The pack's burners: a tight, bright rush over a soft roar."""
    x = sweep_filter(white(r, d), f * slow(r, d, 12, 0.85, 1.15), 0.8) * 1.4 + bp(pink(r, d), 140, 520) * 1.5
    return x * slow(r, d, 32, 0.7, 1.0) * line(d, *(amp or [(0, 1), (d, 0)]))


def shot(r, f=1.0):
    """A drone's little gun."""
    return mix(smack(r, 0.05, 900 * f, 7000, 0.008), thump(0.07, 330 * f, 140 * f, 0.02) * 0.9, strike(r, "steel", 1250 * f, 0.06, 0.9, 0.06) * 0.4)


@sound("attacks/kite", "attack", 3)
def attack(r):
    # A drone dips in and fires a pair.
    f = r.uniform(300, 370)
    return room(r, mix(flyby(r, 0.26, f, 0.35) * 0.8, shot(r, 1.0), at(shot(r, 0.9), 0.055) * 0.75), "tight")


@sound("attacks/hit_kite", "hit", 2)
def attack_hit(r):
    return room(r, mix(strike(r, "plate", 620, 0.14, 0.9, 0.2), smack(r, 0.03, 1200, 8000, 0.005), at(strike(r, "plate", 760, 0.12, 0.9, 0.2), 0.05) * 0.7, thump(0.1, 210, 95, 0.03)), "tight")


@sound("champions/kite_q")
def drone_volley(r):
    # Arm down, three drones fall into line and leave together, burners lit.
    wedge = mix(*[at(rotor(r, 0.6, glide(0.6, f, f * 1.9, 0.5), [(0, 0), (0.05, 1), (0.2, 0.7), (0.6, 0)], 0.6), 0.05 + 0.028 * i) for i, f in enumerate((262, 311, 370))])
    return room(r, mix(chirp(r, True, 1300, 2) * 0.8, wedge * 0.9, at(jet(r, 0.5, [(0, 1), (0.12, 0.6), (0.5, 0)], 2000), 0.06) * 0.8, at(thump(0.18, 210, 75, 0.05), 0.06) * 0.8), "deck")


@sound("champions/kite_q_impact", "hit", 2)
def volley_hit(r):
    # The wedge breaks on them and peels off for home.
    knocks = mix(*[at(mix(strike(r, "plate", 480 + 90 * i, 0.2, 0.9, 0.3), smack(r, 0.03, 900, 7000, 0.006)), 0.03 * i) for i in range(3)])
    return room(r, mix(knocks, thump(0.2, 180, 65, 0.05), at(rotor(r, 0.4, glide(0.4, 420, 620), [(0, 0.8), (0.4, 0)]), 0.06) * 0.5), "deck")


@sound("champions/kite_recall")
def drone_called_home(r):
    # Two notes down: "come here". The drone drops its hover, turns and tears back.
    turn = rotor(r, 0.5, line(0.5, (0, 330), (0.12, 250), (0.5, 560)), [(0, 0.5), (0.12, 0.4), (0.3, 1), (0.5, 0)], 0.6)
    return room(r, mix(chirp(r, False, 1760, 2), at(turn, 0.06), at(jet(r, 0.35, [(0, 0), (0.05, 1), (0.35, 0)], 1900), 0.16) * 0.7), "deck")


@sound("champions/kite_w")
def boost_pack(r):
    # Into a skater's crouch, the pack lights, and two drones lap her with the engines open.
    d = 1.15
    laps = mix(*[at(flyby(r, 0.4, f, 0.5, 0.82), t) for t, f in ((0.12, 392), (0.38, 440), (0.64, 415))])
    return room(r, mix(ignite(r, 0.4, 0.6) * 1.0, jet(r, d, [(0, 0), (0.03, 1), (0.35, 0.6), (d, 0)], 1300) * 0.9, tone(glide(0.5, 220, 660, 0.6)) * bell(0.5, 0.4, 1) * 0.25, laps * 0.6, at(chirp(r, True, 1760, 3), 0.1) * 0.5), "deck")


@sound("champions/kite_e")
def recoil_blast(r):
    # Palm out, every jet fires at the deck at once; the drones are thrown back and climb away.
    scattered = mix(*[at(rotor(r, 0.6, line(0.6, (0, f), (0.15, f * 0.6), (0.6, f * 1.5)), [(0, 1), (0.2, 0.5), (0.6, 0)]), 0.06 + 0.03 * i) for i, f in enumerate((330, 392, 466))])
    return room(r, mix(smack(r, 0.08, 400, 8000, 0.015) * 1.1, boom(r, 0.6, 165, 50, 0.13) * 1.1, jet(r, 0.55, [(0, 1.3), (0.1, 0.8), (0.55, 0)], 950) * 1.2, scattered * 0.5, at(rubble(r, 0.4, 700), 0.04) * 0.4, at(chirp(r, False, 1500, 2), 0.24) * 0.5), "deck", 0.18)


@sound("champions/kite_r", "ult")
def swarm_barrage(r):
    # The swarm lifts off her back, and from 0.3 s they peel off in turns: dive, burst, climb.
    lift = mix(*[at(rotor(r, 0.45, glide(0.45, f, f * 2.0), [(0, 0), (0.08, 1), (0.45, 0)], 0.6), 0.02 * i) for i, f in enumerate((220, 262, 311, 349))])
    runs = []
    for i in range(7):
        t = 0.3 + 0.33 * i
        a = 1.0 - 0.07 * i
        runs.append(at(flyby(r, 0.5, r.uniform(330, 470), 0.5, 0.66), t) * a)
        runs += [at(shot(r, r.uniform(0.8, 1.1)), t + 0.19 + 0.045 * k) * a * 0.85 for k in range(4)]
    circle = swarm(r, 2.75, 300, 6, [(0, 0), (0.4, 1), (2.0, 0.8), (2.75, 0)], 0.2, 3200)
    return room(r, mix(chirp(r, True, 1175, 4) * 0.8, lift * 0.8, jet(r, 0.4, [(0, 1), (0.4, 0)], 1700) * 0.6, circle * 0.5, *runs), "deck", 0.2)


@sound("champions/kite_fall", "land")
def fall(r):
    # The burners cough, she goes down on her side at 1.05 s, and her drones follow, one by one.
    down = mix(*[at(rotor(r, d, glide(d, f, f * 0.3), [(0, 0.8), (d * 0.8, 0.6), (d, 0)]), 0.05 * i) for i, (f, d) in enumerate(((392, 0.85), (349, 1.05), (311, 1.25)))])
    drops = mix(*[at(mix(strike(r, "plate", 520 + 110 * i, 0.22, 0.85, 0.3), thump(0.12, 180, 90, 0.03) * 0.6), 0.88 + 0.23 * i) for i in range(3)])
    cough = jet(r, 0.5, [(0, 1), (0.5, 0)], 1100) * (slow(r, 0.5, 15, 0, 1) > 0.4)
    return room(r, mix(cough * 0.7, down * 0.55, drops * 0.6, at(mix(thump(0.4, 130, 46, 0.11) * 2.0, strike(r, "plate", 290, 0.35, 0.7, 0.4), cloth(r, 0.25)), 1.05), at(chirp(r, False, 1046, 3), 1.32) * 0.5), "deck")


@sound("bodies/kite_loop", "loop", 1, True)
def escort(r):
    d = 6.6
    return sum(rotor(r, d, np.full(n_of(d), f) * slow(r, d, 0.8, 0.96, 1.05), [(0, 1), (d, 1)], 0.25) * slow(r, d, 0.6 + 0.2 * i, 0.15, 1.0) for i, f in enumerate((196.0, 220.0, 262.0)))
