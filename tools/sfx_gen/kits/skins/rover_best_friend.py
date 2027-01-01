"""Best Friend, Rover's Flagship skin: a happy beep, then a bark out of a steel
chest, then a howl that comes back from the hills."""
from kits.skins._small_heroes import *

each = grows("skins/rover_best_friend_")


def speak(r, form, mood=1.0, d=0.24):
    """What it has to say: glad above 1, sorry below."""
    if form == 1:
        a = 760 * mood
        return mix(beep(r, a, a * 1.25, 0.09), at(beep(r, a * 1.25, a * 1.9, 0.12), 0.1)) * 0.9
    if form == 2:
        return bark(r, 235 * mood, d, 1.1, 0.35) * 1.3
    b = bark(r, 185 * mood, d * 1.15, 1.35, 0.0) * 1.3
    return mix(b, at(lp(b, 1600), 0.13) * 0.4, strike(r, "glass", 1320 * mood, 0.35, 0.5, 0.3) * 0.25)


def wheels(r, d, a=20, b=44, amp=None):
    """Six small wheels and a willing motor."""
    return motor(r, d, glide(d, a, b), 5.0, 0.5, amp or [(0, 0.3), (d * 0.5, 1), (d, 0)])


def feet(r, form, n=4, gap=0.06):
    """Claws, or paws, on the deck."""
    one = (lambda f: mix(strike(r, "plate", f, 0.12, 0.9, 0.2), thud(0.1, 200, 90, 0.025))) if form == 2 else (lambda f: mix(thud(0.12, 170, 80, 0.03), bp(pink(r, 0.05), 350, 2400) * decay(0.05, 0.01, 0.001)))
    return tune(one, [r.uniform(420, 560) for _ in range(n)], gap)


def go(r, form, d):
    return wheels(r, d) * 0.8 if form == 1 else mix(feet(r, form, max(2, int(d / 0.07)), 0.07), wheels(r, d) * (0.45 if form == 2 else 0.12))


@each("attack", (0.36, 0.36, 0.42), "attack", (3, 2, 1))
def attack(r, form):
    # A bump with the nose, or a bite.
    hit = mix(strike(r, "plate", 480 * r.uniform(0.92, 1.1), 0.25, 0.8, 0.3) * 0.7, thud(0.18, 180, 80, 0.045)) if form < 3 else mix(thud(0.2, 160, 66, 0.05), smack(r, 0.04, 600, 5000, 0.008))
    return room(r, mix(hit, at(speak(r, form, r.uniform(0.92, 1.14), 0.18), 0.04) * 0.8), "tight")


@each("q", (0.75, 0.8, 0.9))
def charge(r, form):
    # Off it goes, telling everybody.
    return room(r, mix(go(r, form, 0.6), speak(r, form, 1.1), at(speak(r, form, 1.22), 0.27) * 0.8, whoosh(r, 0.55, 180, 1000, 0.5) * 0.7), "deck")


@each("q_impact", (0.42, 0.46), "hit", (2, 1), (1, 3))
def charge_hit(r, form):
    return room(r, mix(thud(0.3, 150, 58, 0.07), strike(r, "plate", 330, 0.35, 0.85, 0.4) * (0.8 if form == 1 else 0.3), speak(r, form, 0.9, 0.2) * 0.5), "tight")


@each("w", (0.85, 1.0), "cast", 1, (1, 3))
def dust(r, form):
    # It digs, very pleased, and the dust goes everywhere.
    dig = scatter(r, 0.5, 18, lambda q: bp(white(q, 0.06), 500, 4200) * bell(0.06, 0.3, 1.5) * 1.6, [(0, 1), (0.5, 0.6)])
    cloud = bp(pink(r, 0.7), 300, 2600) * line(0.7, (0, 0), (0.15, 1), (0.7, 0)) * 1.8
    return room(r, mix(dig, at(cloud, 0.08), go(r, form, 0.45) * 0.7, at(speak(r, form, 1.0), 0.12) * 0.8), "deck")


@each("e", (0.75, 0.9), "cast", 1, (1, 3))
def fetch(r, form):
    # The line flies, and comes back reeling.
    reel = chain(r, 0.4, 36, 1800) * 0.5
    return room(r, mix(whoosh(r, 0.25, 500, 2600, 0.3, 1.5, 0.3), smack(r, 0.03, 900, 5000, 0.006) * 0.7, at(reel, 0.2), at(wheels(r, 0.4, 24, 50), 0.2) * 0.6, at(speak(r, form, 1.15), 0.04) * 0.8), "deck")


@each("r", (0.95, 1.1), "ult", 1, (2, 3))
def leap(r, form):
    # Up it goes: a run of barks, or the howl.
    voice = mix(speak(r, 2, 1.0), at(speak(r, 2, 1.15), 0.2), at(speak(r, 2, 1.3, 0.32), 0.42)) if form == 2 else howl(r, 0.95, 340, None, 0.45) * 2.0
    return room(r, mix(feet(r, form, 3, 0.05), at(whoosh(r, 0.75, 160, 1500, 0.65) * 0.9, 0.05), voice), "deck")


@each("r_land", (1.1, 1.25), "ult_land", 1, (2, 3))
def leap_land(r, form):
    down = mix(burst(r, 1.0, 105, 34, 0.26), strike(r, "plate", 190, 0.7, 0.8, 0.7) * (0.8 if form == 2 else 0.25), rubble(r, 0.8, 460) * 0.6)
    more = at(bark(r, 220, 0.3, 1.2, 0.3), 0.2) * 1.0 if form == 2 else mix(at(howl(r, 1.0, 260, None, 0.6), 0.12) * 1.3, tune(lambda f: strike(r, "glass", f, 0.6, 0.6, 0.4), (1046.5, 1318.5, 1568.0), 0.05) * 0.4)
    return room(r, mix(down, more), "hangar", 0.18)


@each("fall", (1.7, 2.65), "land", 1, (1, 3))
def fall(r, form):
    # Front legs at 0.37 s, back legs at 0.69, head on its paws at 0.88, and the
    # tail taps twice, at 0.97 and 1.35. Then the hound's stars go out one by one, tail last.
    def leg(size):
        return mix(thud(0.25, 150 / size, 66 / size, 0.06), strike(r, "plate", 340 / size, 0.3, 0.6, 0.3) * (0.7 if form == 1 else 0.12), cloth(r, 0.18, 0.6) * 0.6)
    tap = strike(r, "plate", 760, 0.12, 0.7, 0.2) if form == 1 else mix(thud(0.1, 210, 110, 0.025), cloth(r, 0.1, 0.5))
    body = mix(at(leg(0.85), 0.37) * 0.8, at(leg(1.0), 0.69) * 1.2, at(leg(0.7), 0.88) * 0.5, at(tap, 0.97) * 0.6, at(tap, 1.35) * 0.45)
    if form == 1:
        return room(r, mix(motor(r, 0.75, glide(0.75, 34, 6), 5.0, 0.4, [(0, 0.8), (0.75, 0)]) * 0.6, body, at(beep(r, 560, 430, 0.2), 1.4) * 0.35), "deck")
    out = [1.90 + 0.065 * i for i in range(9)] + [2.58]
    stars = tune(lambda f: strike(r, "glass", f, 0.4, 0.4, 0.3), (2093, 1760, 1568, 1397, 1318.5, 1174.7, 1046.5, 932.3, 880, 784), out)
    return room(r, mix(body, stars * 0.5, at(howl(r, 0.7, 230, [(0, 0), (0.1, 0.7), (0.7, 0)], 0.4), 0.95) * 0.6), "deck")


@each("death", 0.7, "land", 1, (1,))
def sorry(r, form):
    # Two notes down.
    return room(r, mix(beep(r, 700, 640, 0.16), at(beep(r, 560, 370, 0.34), 0.2)), "deck")
