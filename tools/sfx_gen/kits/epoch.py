"""Epoch: a walking clock. Escapements, a mainspring, brass bells and one big hour bell."""
from build import sound
from studio import *


def tick(r, f=2300, a=1.0, low=False):
    """One beat of an escapement: two tiny metal knocks close together."""
    f = f * (0.78 if low else 1.0)
    k = lambda g: mix(strike(r, "steel", g, 0.06, 1.0, 0.12), strike(r, "wood", g * 0.36, 0.05, 0.9, 0.3) * 0.6, bp(white(r, 0.012), 2500, 9000) * decay(0.012, 0.0014) * 1.2)
    return mix(k(f) * 0.5, at(k(f * 1.13), 0.016)) * a


def toll(r, f=196, d=1.8, hard=0.55):
    """A struck clock bell, with the case humming under it."""
    return mix(strike(r, "bell", f, d, hard, 1.1), strike(r, "bell", f * 2.003, d * 0.5, hard, 0.6) * 0.35, thump(0.2, 170, f * 0.5, 0.05) * 0.6)


def wind(r, d, a=18, b=60, f=900, amp=None):
    """The key turning: ratchet teeth getting closer, the spring tightening."""
    teeth = scatter(r, d, [(0, a), (d, b)], lambda q: mix(strike(q, "steel", f * q.uniform(0.98, 1.02), 0.05, 0.9, 0.1), thump(0.03, 300, 160, 0.008) * 0.4), amp, 0.12) * 0.7
    return mix(teeth, groan(r, d, glide(d, 60, 170), 0.4, [(0, 0.2), (d, 1)], (520, 1130, 2400)) * 0.35)


@sound("attacks/epoch", "attack", 3)
def attack(r):
    f = r.choice([2100, 2300, 2550])
    return room(r, mix(tick(r, f) * 1.2, at(whoosh(r, 0.18, 900, 3600, 0.25, 2.2, 0.1), 0.01) * 0.6, at(strike(r, "bell", 1046, 0.35, 0.6, 0.3), 0.012) * 0.45, thump(0.13, 230, 110, 0.03) * 0.8), "tight")


@sound("champions/epoch_q")
def second_hand(r):
    # Plucked off the dial behind her shoulder and darted away at 0.12 s.
    fly = whoosh(r, 0.45, 700, 4200, 0.18, 2.6, 0.15) * (0.6 + 0.4 * np.sign(np.sin(2 * math.pi * 16 * tt(0.45))))
    return room(r, mix(strike(r, "steel", 1568, 0.5, 0.9, 0.6) * 0.6, tick(r, 2600), at(mix(fly * 1.2, strike(r, "bell", 784, 0.6, 0.7, 0.35) * 0.6, thump(0.14, 220, 100, 0.035)), 0.12), at(tick(r, 2600, 0.6), 0.28), at(tick(r, 2600, 0.35), 0.44)), "deck")


@sound("champions/epoch_q_impact", "hit", 2)
def second_hand_hit(r):
    return room(r, mix(tick(r, 1900, 1.2, True), strike(r, "steel", 1175, 0.4, 0.95, 0.4) * 0.7, thump(0.16, 210, 90, 0.04)), "tight")


@sound("champions/epoch_w")
def wind_up(r):
    # The key goes round for 0.6 s and stops against the spring.
    return room(r, mix(wind(r, 0.58, 16, 78, 820, [(0, 0.5), (0.58, 1)]) * 1.3, tone(glide(0.58, 196, 392)) * line(0.58, (0, 0), (0.5, 0.5), (0.58, 0)) * 0.5, at(tick(r, 1700, 0.8, True), 0.56)), "deck")


@sound("champions/epoch_w_land", -13.0)
def wind_up_land(r):
    # The spring lets go: a whirr running down and a short chime.
    run = scatter(r, 0.6, [(0, 130), (0.6, 12)], lambda q: strike(q, "steel", 1050 * q.uniform(0.97, 1.03), 0.04, 0.9, 0.1), [(0, 1), (0.6, 0.2)], 0.1) * 0.6
    return room(r, mix(thump(0.35, 160, 56, 0.09) * 1.1, strike(r, "plate", 392, 0.4, 0.8, 0.4) * 0.6, run, toll(r, 523, 1.0) * 0.6), "deck")


@sound("champions/epoch_e")
def leap_second(r):
    # Tick... and the next tick comes from somewhere else, with the second missing.
    return room(r, mix(tick(r, 2300, 1.2), at(suck(r, 0.11, 700, 5200, 1.2) * 1.4, 0.01), at(mix(tick(r, 2300, 1.3, True), whoosh(r, 0.22, 700, 3800, 0.1, 1.6, 0.2), strike(r, "bell", 1319, 0.8, 0.5, 0.4) * 0.5, thump(0.16, 190, 84, 0.04)), 0.15)), "deck")


@sound("champions/epoch_r", "ult")
def midnight(r):
    # The dial tips flat over her head and turns for one second; then it is midnight.
    d = 1.0
    beats = mix(*[at(tick(r, 1800 + 60 * i, 0.5 + 0.06 * i, i % 2 == 1), t) for i, t in enumerate([0, 0.2, 0.37, 0.51, 0.63, 0.73, 0.81, 0.875, 0.93, 0.97])])
    turn = sweep_filter(pink(r, d), glide(d, 180, 900), 1.2) * line(d, (0, 0), (0.95, 1), (d, 0)) * 1.4
    bells = mix(*[at(toll(r, 147 if i else 98, 2.0), 1.0 + 0.42 * i) * (1.0 - 0.28 * i) for i in range(3)])
    return room(r, mix(beats, turn, wind(r, 0.95, 20, 90, 640) * 0.6, bells * 1.1, at(boom(r, 1.2, 98, 34, 0.3), 1.0) * 0.8), "cave", 0.2)


@sound("champions/epoch_r_strike", "land")
def midnight_strike(r):
    return room(r, mix(toll(r, 131, 2.2, 0.8) * 1.1, boom(r, 1.0, 110, 36, 0.24), strike(r, "steel", 1047, 0.5, 0.9, 0.5) * 0.4, tick(r, 1600, 0.9, True)), "cave", 0.2)


CHIMES = [392.0, 523.0, 659.0, 784.0]


def strike_hour(name, n):
    @sound(name, "hit")
    def hour(r):  # one chime a stack, the last one lowest and hardest
        c = mix(*[at(toll(r, CHIMES[i], 0.9 + 0.1 * n, 0.6), 0.075 * i) * 0.6 for i in range(n)])
        return room(r, mix(c, thump(0.25, 180, 60, 0.06), at(mix(strike(r, "bell", 262.0 - 20 * n, 1.1, 0.7, 0.8), thump(0.3, 140, 50, 0.08)), 0.075 * (n - 1)) * (0.4 + 0.12 * n)), "deck")


strike_hour("champions/epoch_passive_strike", 2)
for _n in range(1, 5):
    strike_hour("champions/epoch_passive_strike_%d" % _n, _n)


@sound("champions/epoch_passive_clock", -20.0)
def clock_set(r):
    return room(r, mix(tick(r, 2500), at(strike(r, "bell", 1568, 0.3, 0.5, 0.25), 0.03) * 0.5), "tight")


@sound("champions/epoch_tick", -25.0)
def clock_tick(r):
    return room(r, mix(tick(r, 2300), at(tick(r, 2300, 0.8, True), 0.25)), "tight")


@sound("champions/epoch_tick_fast", -23.5)
def clock_tick_fast(r):
    return room(r, mix(*[at(tick(r, 2300, 0.8 + 0.05 * i, i % 2 == 1), 0.125 * i) for i in range(5)]), "tight")


@sound("champions/epoch_fall", "land")
def fall(r):
    # The beat slows and misses, she kneels at 0.6 s, the ratchet catches once at 0.82 s, and she pitches over at 1.3 s with the dial ringing under her.
    beats = mix(*[at(tick(r, 2100 - 150 * i, 0.8 - 0.1 * i, i % 2 == 1), t) for i, t in enumerate([0, 0.18, 0.41, 0.82, 1.14])])
    spring = scatter(r, 0.8, [(0, 90), (0.8, 8)], lambda q: strike(q, "steel", 760 * q.uniform(0.9, 1.1), 0.05, 0.9, 0.12), [(0, 1), (0.8, 0.2)], 0.2) * 0.4
    return room(r, mix(beats, at(mix(thump(0.25, 125, 54, 0.07), strike(r, "plate", 360, 0.25, 0.6, 0.3) * 0.5), 0.58) * 0.8, at(mix(thump(0.4, 115, 44, 0.1) * 1.1, strike(r, "bell", 233, 1.4, 0.8, 0.9), strike(r, "plate", 300, 0.4, 0.8, 0.4) * 0.6), 1.28), at(spring, 1.36)), "deck")
