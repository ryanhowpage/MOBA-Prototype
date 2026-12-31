"""Tardigrade: 400 kg of water bear. Wet folded hide, twelve hooked claws, a
belly that slaps the deck, and a water tank he drinks from. No voice: the
grunts are air pushed out of a big chest."""
from build import sound
from studio import *
from kits._creatures import throat, bubble, bubbles, splash


def click(r, f=2100, k=1.0):
    """One hooked claw closing on plate."""
    return mix(strike(r, "steel", f * r.uniform(0.9, 1.12), 0.07, 0.95, 0.09), smack(r, 0.02, 1200, 7000, 0.004) * 0.6) * k


def claws(r, n=3, gap=0.022, f=1700):
    """A foot of them raking across something hard."""
    return mix(*[at(mix(click(r, f * (1 + 0.12 * i)), sweep_filter(white(r, 0.09), glide(0.09, 3800, 1700), 1.6) * decay(0.09, 0.03, 0.004) * 0.7), gap * i) for i in range(n)])


def grunt(r, d=0.22, f=74, k=1.0):
    return throat(r, d, glide(d, f * 1.25, f * 0.8), [(420, 300, 0.9), (900, 640, 0.5)], 0.75, 0.6, [(0, 0), (0.02, 1), (d, 0)]) * k


def flesh(r, size=1.0, d=0.3):
    """His weight coming down: soft, wide and wet."""
    return mix(thud(d, 125 / size, 44 / size, 0.08 * size), cloth(r, d * 0.7, 1.0) * 0.8, bp(white(r, 0.1), 260, 2200) * decay(0.1, 0.022, 0.001) * 1.3)


def leather(r, d=0.6, a=210, b=120, amp=None):
    """Hide drying and tightening: a creak in many small slips."""
    rate = line(d, (0, 26), (d * 0.6, 46), (d, 90))
    slip = np.maximum(0.0, tone(rate, shape="saw")) ** 3
    body = tone(glide(d, a, b) * slow(r, d, 9, 0.9, 1.12), shape="saw")
    x = bp(body * slip + pink(r, d) * slip * 0.8, 240, 2600)
    return x * line(d, *(amp or [(0, 0), (0.05, 1), (d * 0.8, 0.8), (d, 0)])) * 1.5


def heartbeat(r, k=1.0):
    """Two slow, padded knocks."""
    one = lambda f: lp(thud(0.3, f, f * 0.55, 0.07, 1.1), 240)
    return mix(one(82), at(one(64) * 0.75, 0.23)) * k


def glug(r, f=300):
    """Water swallowed: a bubble that drops, then one that rises."""
    return mix(tone(glide(0.12, f * 1.5, f * 0.8)) * decay(0.12, 0.05, 0.006), at(bubble(r, f * 1.1, 0.12), 0.07), bp(pink(r, 0.12), 200, 1100) * bell(0.12, 0.3) * 0.5)


def tumble(r, d, rate, k=1.0):
    """A heavy ball going round: a low beat each turn, grit under it."""
    beat = 0.45 + 0.55 * np.maximum(0.0, tone(rate)) ** 2
    low = mix(lp(pink(r, d), 190, 2) * 2.6, tone(rate * 9.0 + 34.0) * 0.35)
    grit = bp(pink(r, d), 420, 2100) * slow(r, d, 24, 0.2, 1.0) * 0.55
    return mix(low * beat, grit * beat) * k


@sound("attacks/tardigrade", "attack", 3)
def attack(r):
    # One side's claws come down and across.
    swing = whoosh(r, 0.2, 240, 1300, 0.55, 1.0, 0.6) * 0.8
    return room(r, mix(swing, grunt(r, 0.14, 84, 0.35), at(mix(claws(r, 3), flesh(r, 0.8, 0.2) * 0.8), 0.07)), "tight")


@sound("champions/tardigrade_attack", "attack")
def attack_plain(r):
    return attack(r)


@sound("attacks/hit_tardigrade", "hit", 2)
def attack_hit(r):
    return room(r, mix(claws(r, 3, 0.014, 1450), thud(0.14, 160, 66, 0.035) * 0.8, cloth(r, 0.12, 0.8) * 0.5), "tight")


@sound("champions/tardigrade_q")
def lunge(r):
    # Four arms thrown wide and 400 kg leaving the deck.
    return room(r, mix(grunt(r, 0.26, 78, 0.9), whoosh(r, 0.34, 190, 980, 0.45, 1.0, 0.8), claws(r, 2, 0.03, 1250) * 0.35, thud(0.2, 120, 52, 0.05) * 0.7), "deck")


@sound("champions/tardigrade_grab", "land")
def grab(r):
    # Four quick claw clicks, one foot after another, and a grunt; then the scratching.
    clamp = mix(*[at(mix(click(r, 1500 + 260 * i, 1.25), thud(0.09, 190, 90, 0.02) * 0.6), 0.055 * i) for i in range(4)])
    scratch = mix(*[at(claws(r, 3, 0.017, 1500 + 200 * (i % 3)), 0.42 + 0.23 * i) * 0.5 for i in range(4)])
    return room(r, mix(clamp, at(grunt(r, 0.24, 70, 1.0), 0.2), scratch), "deck")


@sound("champions/tardigrade_w")
def soak(r):
    # Three gulps from the hose and the tank glugging behind him.
    gulps = mix(*[at(mix(glug(r, 290 - 25 * i) * 1.2, grunt(r, 0.09, 96, 0.22)), 0.12 + 0.3 * i) for i in range(4)])
    tank = bubbles(r, 1.4, 16, 170, 620, [(0, 0.2), (0.2, 1), (1.4, 0)]) * 0.9
    hose = bp(pink(r, 1.3), 500, 1500) * slow(r, 1.3, 7, 0.2, 1.0) * line(1.3, (0, 0), (0.1, 0.6), (1.3, 0)) * 0.5
    return room(r, mix(click(r, 900, 0.4), gulps, tank, hose), "tight")


@sound("champions/tardigrade_e")
def hop(r):
    return room(r, mix(grunt(r, 0.2, 88, 0.8), cloth(r, 0.24, 1.0), whoosh(r, 0.42, 160, 720, 0.6, 1.0, 0.9) * 0.9, thud(0.16, 130, 60, 0.04) * 0.7), "deck")


@sound("champions/tardigrade_e_land", "land")
def flop(r):
    # A wet slap, every fold of him arriving a little later than the last.
    slap = mix(flesh(r, 1.35, 0.5) * 1.2, splash(r, 0.4, 1.3) * 0.75, bp(white(r, 0.07), 500, 3600) * decay(0.07, 0.012, 0.0006) * 2.0)
    folds = mix(*[at(flesh(r, 0.8, 0.16) * (0.4 - 0.08 * i), 0.07 + 0.06 * i) for i in range(3)])
    return room(r, mix(slap, folds, at(rubble(r, 0.4, 330, [(0, 22), (0.4, 4)]), 0.03) * 0.5, at(grunt(r, 0.2, 66, 0.5), 0.05)), "deck")


@sound("champions/tardigrade_slick", "land")
def slick(r):
    # The ball goes through his own puddle: one long sheet of water thrown up.
    return room(r, mix(splash(r, 0.7, 1.5), whoosh(r, 0.5, 420, 1500, 0.35, 0.7) * 0.5, at(glug(r, 240), 0.05) * 0.5), "deck")


@sound("champions/tardigrade_lap", "soft")
def lap(r):
    # A handful of the puddle scooped up.
    return room(r, mix(splash(r, 0.35, 0.9), at(glug(r, 330), 0.08) * 0.7), "tight")


@sound("champions/tardigrade_r", "ult")
def curl(r):
    # He tucks in leg by leg and starts to turn, faster and faster.
    d = 1.0
    tuck = mix(leather(r, 0.3, 190, 260, [(0, 0), (0.06, 1), (0.3, 0)]) * 0.7, *[at(flesh(r, 0.7, 0.14) * 0.6, 0.05 * i) for i in range(4)])
    spin = tumble(r, d, line(d, (0, 3), (d, 15))) * line(d, (0, 0.2), (0.7, 1), (d, 0))
    return room(r, mix(tuck, grunt(r, 0.25, 62, 0.8), at(spin * 1.3, 0.16), at(whoosh(r, 0.8, 120, 900, 0.85, 1.0, 1.0) * 0.7, 0.3)), "deck")


@sound("champions/tardigrade_roll", "soft", 3)
def rolling(r):
    # Played over and over while he rolls, a little higher every time.
    d = 0.5
    turn = tumble(r, d, np.full(n_of(d), 6.0)) * bell(d, 0.4, 1.0)
    return room(r, mix(turn * 1.4, at(flesh(r, 0.9, 0.2) * 0.45, 0.05), rubble(r, 0.3, 380, 22) * 0.3), "deck")


@sound("champions/tardigrade_r_land", "ult_land")
def uncurl(r):
    # The ball springs open and the deck jumps.
    ring = strike(r, "iron", 118, 0.9, 0.5, 0.5) * 0.6
    snap = mix(*[at(flesh(r, 0.75, 0.18) * 0.7, 0.03 * i) for i in range(4)])
    return room(r, mix(burst(r, 1.0, 108, 32, 0.3) * 1.2, flesh(r, 1.6, 0.5), snap, ring, at(whoosh(r, 0.5, 900, 180, 0.15, 1.0, 0.9) * 0.9, 0.02),
                       at(rubble(r, 0.8, 360, [(0, 34), (0.8, 4)]), 0.05) * 0.7, at(grunt(r, 0.4, 64, 0.9), 0.08)), "hangar", 0.14)


@sound("champions/tardigrade_passive", "land")
def dry(r):
    # Hide creaks tight, the ball drops, and one slow heartbeat goes on inside.
    return room(r, mix(leather(r, 0.62, 230, 105), at(mix(strike(r, "wood", 170, 0.25, 0.6, 0.4), flesh(r, 0.9, 0.25) * 0.8), 0.6), at(heartbeat(r, 1.5), 1.15)), "deck")


@sound("champions/tardigrade_uncurl", "land")
def wake(r):
    # Husk cracking off in flakes, water rushing back, one long breath in.
    flakes = scatter(r, 0.5, [(0, 40), (0.5, 10)], lambda q: strike(q, "wood", q.uniform(700, 1900), 0.05, 0.9, 0.1), [(0, 1), (0.5, 0.2)], 0.5) * 0.8
    breath = sweep_filter(pink(r, 0.8), glide(0.8, 320, 1300), 0.9) * bell(0.8, 0.7, 1.4) * 1.6
    return room(r, mix(flakes, leather(r, 0.35, 110, 250) * 0.7, at(bubbles(r, 0.7, 26, 240, 1000, [(0, 0.4), (0.4, 1), (0.7, 0)]), 0.1), at(breath, 0.12), at(grunt(r, 0.34, 80, 0.8), 0.72)), "deck")


@sound("champions/tardigrade_death", "cast")
def death(r):
    # One long breath out, and the legs draw in.
    out = throat(r, 1.1, glide(1.1, 82, 44), [(520, 260, 0.9), (1100, 520, 0.4)], 0.8, 1.0, [(0, 0), (0.06, 1), (0.5, 0.6), (1.1, 0)])
    legs = mix(*[at(claws(r, 2, 0.03, 1100) * (0.4 - 0.06 * i), 0.95 + 0.13 * i) for i in range(4)])
    return room(r, mix(out, legs, at(leather(r, 0.5, 170, 100) * 0.5, 0.9)), "deck")


@sound("champions/tardigrade_fall", "land")
def fall(r):
    # He keels over on his side at about half a second; the water tank knocks after him.
    body = mix(flesh(r, 1.6, 0.6) * 1.2, thud(0.5, 96, 36, 0.13))
    tank = mix(strike(r, "plate", 300, 0.35, 0.7, 0.45), bubbles(r, 0.6, 18, 160, 520) * 0.8)
    return room(r, mix(whoosh(r, 0.45, 160, 520, 0.8, 1.0, 0.9) * 0.5, at(body, 0.46), at(tank * 0.6, 0.55), at(flesh(r, 0.9, 0.2) * 0.5, 0.74)), "deck")
