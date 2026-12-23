"""Retrograde: time run backward. Sounds that swell up and stop dead, a ringing
bladed hoop, a tape running back, and one clock whose tock comes before its tick."""
from build import sound
from studio import *


def back(x, fade=0.012):
    """A sound played backward: it swells up and is cut off."""
    y = x[::-1].copy()
    n = n_of(fade)
    y[-n:] *= np.linspace(1, 0, n)
    y[:n] *= np.linspace(0, 1, n)
    return y


def tock(r, f=1500, a=1.0):
    """His clock: a dry wooden tock with a small brass edge."""
    return mix(strike(r, "wood", f * 0.42, 0.07, 0.9, 0.35), strike(r, "steel", f, 0.09, 1.0, 0.16) * 0.55, bp(white(r, 0.012), 1800, 7000) * decay(0.012, 0.0016)) * a


def hoop(r, d, a, b, amp, spin=(17, 26)):
    """The bladed ring in the air: a glassy hum on two notes that beat, chopped by its fins."""
    f = glide(d, a, b)
    turn = 0.62 + 0.38 * np.sin(2 * math.pi * np.cumsum(glide(d, *spin)) / SR)
    hum = tone(f) + tone(f * 1.507) * 0.5 + tone(f * 2.01) * 0.35 + tone(f * 1.012) * 0.6
    air = sweep_filter(pink(r, d), f * 3.2, 1.6) * 1.5
    return (hum * 0.32 + air) * turn * line(d, *amp)


def step(r, weight=1.0):
    """One boot on deck plating."""
    return mix(thump(0.1, 210, 95, 0.022), strike(r, "plate", 420 * r.uniform(0.95, 1.05), 0.12, 0.6, 0.2) * 0.5, bp(white(r, 0.05), 900, 5000) * decay(0.05, 0.011) * 0.5) * weight


@sound("champions/retrograde_attack", "attack")
@sound("attacks/retrograde", "attack", 3)
def attack(r):
    # The ring saws across in front of him: a short grind of fins.
    f = r.choice([610, 655, 700])
    saw = hoop(r, 0.26, f * 0.8, f * 1.25, ((0, 0), (0.06, 1), (0.26, 0)), (34, 52))
    return room(r, mix(saw * 1.2, whoosh(r, 0.22, 700, 3600, 0.3, 2.0, 0.2) * 0.7, at(mix(strike(r, "steel", f * 2.4, 0.22, 0.95, 0.3) * 0.5, thump(0.12, 230, 105, 0.03) * 0.8), 0.05)), "tight")


@sound("champions/retrograde_q")
def return_path(r):
    # Off his back at once, let go at 0.12 s, humming lower as it leaves.
    lift = back(strike(r, "steel", 1318, 0.16, 0.8, 0.5)) * 0.7
    go = mix(hoop(r, 0.62, 780, 520, ((0, 0.4), (0.05, 1), (0.62, 0))) * 1.3, strike(r, "steel", 988, 0.5, 0.9, 0.5) * 0.45, thump(0.14, 230, 105, 0.035), whoosh(r, 0.3, 600, 3400, 0.15, 1.8, 0.2) * 0.8)
    return room(r, mix(tock(r, 1500, 0.6), lift, at(go, 0.11)), "deck")


@sound("champions/retrograde_turn")
def ring_turns(r):
    # The hum stops, bends the other way and climbs until he has it back.
    bend = hoop(r, 0.62, 470, 1040, ((0, 0.1), (0.1, 0.8), (0.52, 1), (0.62, 0)), (20, 44))
    return room(r, mix(back(strike(r, "steel", 740, 0.2, 0.9, 0.6)) * 0.6, tock(r, 1250, 0.7), at(bend, 0.03) * 1.3), "deck")


@sound("champions/retrograde_q_impact", "hit", 2)
def ring_cuts(r):
    f = r.uniform(840, 960)
    fins = mix(*[at(strike(r, "steel", f * (1 + 0.07 * i), 0.16, 0.95, 0.25) * (0.8 - 0.15 * i), 0.024 * i) for i in range(4)])
    return room(r, mix(fins, smack(r, 0.09, 500, 5200, 0.016) * 0.8, thump(0.15, 215, 92, 0.038)), "tight")


@sound("champions/retrograde_w")
def take_it_back(r):
    # A breath drawn in backward, the last three seconds rushing by, and a stop.
    d = 0.42
    gasp = back(sweep_filter(white(r, d), glide(d, 900, 3400), 1.4) * decay(d, 0.13, 0.004)) * 1.6
    throat = back(sweep_filter(pink(r, d), glide(d, 420, 1300), 2.2) * decay(d, 0.16, 0.004)) * 1.4
    steps = mix(*[at(back(step(r, 0.35 + 0.13 * i)), t) for i, t in enumerate([0.0, 0.1, 0.19, 0.265, 0.32])])
    land = mix(tock(r, 1700, 1.2), thump(0.18, 200, 84, 0.045), strike(r, "bell", 659, 0.7, 0.5, 0.4) * 0.4)
    return room(r, mix(gasp, throat, steps, at(land, d)), "deck")


@sound("champions/retrograde_undo", -16.0)
def undo(r):
    # What stays behind at the place he left: the air closing.
    return room(r, mix(suck(r, 0.16, 500, 4200, 1.4), at(shards(r, 0.35, [(0, 60), (0.35, 6)], 2100, [(0, 1), (0.35, 0.1)], 0.5, "glass") * 0.5, 0.14), at(tock(r, 1300, 0.5), 0.15)), "tight")


@sound("champions/retrograde_e")
def cut_ahead(r):
    # Two quick ticks and one thin line drawn between them.
    cut_ = sweep_filter(white(r, 0.26), glide(0.26, 2600, 7200), 3.0) * line(0.26, (0, 0), (0.03, 1), (0.26, 0)) * 1.6
    edge = tone(glide(0.24, 1500, 2350)) * line(0.24, (0, 0), (0.03, 0.5), (0.24, 0)) * 0.5
    return room(r, mix(tock(r, 2100, 1.2), at(mix(cut_, edge, whoosh(r, 0.26, 500, 2600, 0.2, 1.6, 0.3) * 0.7), 0.02), at(mix(tock(r, 2500, 1.3), strike(r, "steel", 1975, 0.3, 0.9, 0.35) * 0.4, thump(0.12, 210, 100, 0.03)), 0.17)), "tight")


@sound("champions/retrograde_e_impact", "hit", 2)
def cut_through(r):
    return room(r, mix(smack(r, 0.08, 1200, 8000, 0.012), strike(r, "steel", 1720 * r.uniform(0.96, 1.04), 0.22, 1.0, 0.25) * 0.6, thump(0.13, 220, 100, 0.032), at(tock(r, 2300, 0.6), 0.07)), "tight")


@sound("champions/retrograde_r", "ult")
def walk_it_back(r):
    # A hand on the dial: it is dragged back tooth by tooth against its spring.
    d = 0.36
    teeth = scatter(r, d, [(0, 20), (d, 74)], lambda q: tock(q, 1250 * q.uniform(0.96, 1.04), 0.8), [(0, 0.6), (d, 1)], 0.1)
    pull = groan(r, d, glide(d, 170, 62), 0.45, [(0, 0.3), (d, 1)], (480, 1040, 2200)) * 0.6
    stop = mix(strike(r, "bell", 262, 1.5, 0.8, 0.9) * 0.8, strike(r, "plate", 330, 0.35, 0.9, 0.4) * 0.7, thump(0.35, 170, 56, 0.09) * 1.1, tock(r, 1100, 1.2))
    return room(r, mix(tock(r, 1500, 0.55), teeth * 0.8, pull, back(strike(r, "bell", 262, d, 0.7, 0.9)) * 0.7, at(stop * 1.4, d)), "deck")


@sound("champions/retrograde_walk", "land")
def rewind(r):
    # One second of tape running back over the heads, their steps in it, then the clock stops.
    d = 0.94
    speed = np.interp(tt(d), [0, 0.12, 0.7, d], [0.4, 1.5, 1.25, 0.25])
    wow = 1 + 0.05 * np.sin(2 * math.pi * 11 * tt(d))
    chatter = tone(620 * speed * wow, shape="saw") * 0.10 + tone(930 * speed * wow) * 0.14
    tape = sweep_filter(pink(r, d), 2100 * speed * wow, 2.4) * 1.7
    flutter = 0.6 + 0.4 * np.sin(2 * math.pi * np.cumsum(30 * speed) / SR)
    run = (tape + chatter) * flutter * line(d, (0, 0), (0.05, 1), (0.8, 0.8), (d, 0))
    steps = mix(*[at(back(step(r, 0.9)), t) for t in (0.05, 0.27, 0.49, 0.71)])
    stop = mix(tock(r, 1000, 1.4), strike(r, "plate", 300, 0.3, 0.9, 0.4) * 0.6, thump(0.3, 160, 58, 0.075), at(strike(r, "steel", 1175, 0.6, 0.5, 0.5) * 0.3, 0.01))
    return room(r, mix(run * 0.7, steps * 0.6, at(stop * 1.4, 0.97)), "deck")


@sound("champions/retrograde_passive", "soft", 2)
def retraced(r):
    # Their own two footsteps, played backward, and a ring on top.
    f = r.choice([1175, 1318])
    return room(r, mix(back(step(r, 0.8)), at(back(step(r, 1.1)), 0.13), at(mix(strike(r, "steel", f, 0.35, 0.8, 0.4) * 0.5, tock(r, 1500, 0.7)), 0.25)), "tight")


@sound("champions/retrograde_fall", "land")
def fall(r):
    # Every clock on him stops. The ring drops on its edge, rolls away and
    # tips over as he goes down flat beside it.
    ticks = mix(tock(r, 1500, 0.8), at(tock(r, 1420, 0.6), 0.14))
    edge = lambda f, a: mix(strike(r, "steel", f, 0.4, 0.9, 0.6) * 0.6, thump(0.14, 230, 110, 0.035)) * a
    roll = scatter(r, 0.55, [(0, 26), (0.55, 13)], lambda q: strike(q, "steel", 640 * q.uniform(0.95, 1.05), 0.08, 0.8, 0.25), [(0, 0.8), (0.55, 0.5)], 0.2) * 0.5
    body = mix(thump(0.4, 125, 46, 0.1) * 1.2, strike(r, "plate", 310, 0.35, 0.7, 0.4) * 0.6, cloth(r, 0.3, 0.7) * 0.5)
    wobble = mix(*[at(strike(r, "steel", 700 + 18 * i, 0.3, 0.8, 0.5) * (0.7 - 0.09 * i), t) for i, t in enumerate([0, 0.11, 0.2, 0.27, 0.325, 0.37, 0.405])])
    return room(r, mix(ticks, at(edge(660, 1.0), 0.32), at(roll, 0.4), at(edge(690, 0.6), 0.51), at(body, 1.08), at(wobble, 1.12)), "deck")


@sound("champions/retrograde_death", "land")
def last_second(r):
    # His voice is breath and clockwork: one breath drawn backward that is never let out, and the beat under it running down.
    d = 0.62
    breath = back(mix(sweep_filter(white(r, d), glide(d, 700, 2600), 1.5) * 1.3, sweep_filter(pink(r, d), glide(d, 300, 900), 2.4) * 1.5) * decay(d, 0.2, 0.004))
    beats = mix(*[at(tock(r, 1500 - 130 * i, 1.0 - 0.13 * i), t) for i, t in enumerate([0, 0.16, 0.36, 0.62, 0.98])])
    return room(r, mix(breath, beats, at(strike(r, "bell", 220, 1.1, 0.6, 0.7) * 0.6, d), at(groan(r, 0.5, glide(0.5, 150, 58), 0.4, [(0, 0.8), (0.5, 0)], (420, 960, 2100)) * 0.5, 0.05)), "deck")
