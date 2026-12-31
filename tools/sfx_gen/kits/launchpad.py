"""Launchpad: a walking launch site. Rocket exhaust, venting steam, hydraulics, clamps and a count."""
from build import sound
from studio import *

COUNT = 880.0  # the control room's tone: one per third of a countdown


def rocket(r, d, size=1.0, amp=None, tear=1.0):
    """An engine burning: a low roar that never settles, and the ragged crackle of exhaust tearing air."""
    roar = lp(pink(r, d), 260 / size ** 0.4, 2) * 2.8 * slow(r, d, 16, 0.55, 1.0)
    body = sweep_filter(pink(r, d), 620 / size ** 0.4 * slow(r, d, 12, 0.7, 1.5), 0.7) * 1.7
    rip = bp(white(r, d), 900, 5200) * slow(r, d, 48, 0.0, 1.0) ** 3 * 1.5 * tear
    return drive(roar + body + rip, 1.3) * line(d, *(amp or [(0, 0), (0.03, 1), (d * 0.5, 0.7), (d, 0)]))


def steam(r, d, amp=None, f=2300):
    """A valve opened: wide and soft, no whistle."""
    return (gas(r, d, f, 0.6, None, 0.25) * 0.6 + bp(pink(r, d), 350, 1500) * 0.8) * line(d, *(amp or [(0, 0), (0.03, 1), (d * 0.4, 0.45), (d, 0)]))


def clamp(r, f=310, big=1.0):
    """A hold-down arm locking or letting go."""
    return mix(strike(r, "iron", f, 0.3 * big + 0.1, 0.8, 0.3), strike(r, "plate", f * 2.3, 0.18, 0.9, 0.3) * 0.5,
               smack(r, 0.05, 700, 6500, 0.007), thud(0.18, 170, 75, 0.05) * 0.8)


def tick(f=COUNT, d=0.11):
    """One tone of the count, as a headset plays it."""
    return tone(f, d) * line(d, (0, 0), (0.004, 1), (d - 0.03, 0.8), (d, 0)) + tone(f * 2, d) * decay(d, 0.03) * 0.25


def deck(r, f=150, size=1.0):
    """Tons of launch deck coming down on its four jacks."""
    return mix(thud(0.5 * size, 118, 36, 0.13 * size) * 1.3, strike(r, "plate", f, 0.5 * size, 0.7, 0.45) * 0.8,
               strike(r, "iron", f * 1.7, 0.4 * size, 0.75, 0.35) * 0.45, smack(r, 0.08, 350, 5000, 0.013))


def touchdown_blast(r, size=1.0):
    """Exhaust and weight reaching the floor together: slam, flame thrown flat, dust and grit coming down."""
    d = 0.75 * size + 0.35
    return mix(deck(r, 150 / size ** 0.5, 0.8 + 0.4 * size), burst(r, d, 100 / size ** 0.3, 31, 0.24 * size) * 0.9,
               at(rocket(r, d * 0.8, size * 1.2, [(0, 1), (0.12, 0.8), (d * 0.8, 0)]), 0.01) * 0.6,
               at(rubble(r, d * 0.8, 360), 0.09) * 0.45, at(steam(r, d, None, 1500), 0.05) * 0.4)


@sound("attacks/launchpad", "attack", 3)
def attack(r):
    # A jack lets its pressure go and the foot comes down.
    p = r.uniform(0.95, 1.05)
    return room(r, mix(steam(r, 0.14, [(0, 0.4), (0.03, 1), (0.14, 0)], 3000) * 0.4, at(mix(thud(0.3, 135 * p, 46, 0.08) * 1.2, clamp(r, 205 * p, 0.6) * 0.8, rubble(r, 0.18, 520) * 0.25), 0.035)), "tight")


@sound("champions/launchpad_attack", "attack")
def attack_own(r):
    return attack(r)


@sound("champions/launchpad_q")
def flame_trench(r):
    # The trench opens and the exhaust rolls out along the floor: loud at once, then it runs away from him.
    roll = whoosh(r, 0.8, 190, 1150, 0.18, 0.7, 0.9) * 0.7
    lick = fire(r, 1.0, 1.7, [(0, 0), (0.1, 1), (0.45, 0.6), (1.0, 0)], 1.2) * 0.7
    return room(r, mix(ignite(r, 0.4, 1.1), at(rocket(r, 0.85, 1.2, [(0, 0.5), (0.04, 1), (0.3, 0.75), (0.85, 0)]), 0.0), at(roll, 0.03), at(lick, 0.05)), "deck")


@sound("champions/launchpad_q_impact", "hit", 2)
def flame_hit(r):
    return room(r, mix(ignite(r, 0.26, 0.5), fire(r, 0.32, 0.6, [(0, 1), (0.32, 0)], 1.6) * 0.8, smack(r, 0.05, 500, 4000, 0.012) * 0.5), "tight")


@sound("champions/launchpad_burst", "land", 2)
def trench_burst(r):
    # A landing with the trench's fire on it: one soft thump and the flames jump out sideways.
    return room(r, mix(thud(0.26, 120, 48, 0.07) * 0.8, ignite(r, 0.4, 1.0), at(fire(r, 0.6, 1.3, [(0, 1), (0.2, 0.6), (0.6, 0)], 1.4), 0.03) * 0.8), "deck")


@sound("champions/launchpad_w")
def pad_down(r):
    # The crane lets go of a plate, it slams at 0.2 s, and four clamps lock round it.
    winch = motor(r, 0.2, glide(0.2, 34, 62), 4.0, 0.5, [(0, 0.5), (0.05, 1), (0.2, 0)]) * 0.5
    locks = mix(*[at(clamp(r, 330 + 22 * i, 0.5), 0.36 + 0.035 * i) * (0.55 if i else 0.7) for i in range(4)])
    vent = steam(r, 0.6, [(0, 0), (0.04, 1), (0.25, 0.5), (0.6, 0)])
    return room(r, mix(clamp(r, 420, 0.4) * 0.35, winch, at(deck(r, 185, 0.7), 0.19), locks, at(vent, 0.42) * 0.5), "deck")


@sound("champions/launchpad_passive_pad_launch", "land", 2)
def pad_launch(r):
    # Clamps off, and one short burn throws an ally up.
    go = rocket(r, 0.7, 0.8, [(0, 0), (0.03, 1), (0.18, 0.8), (0.7, 0)])
    climb = whoosh(r, 0.6, 320, 1500, 0.35, 0.8) * 0.6
    return room(r, mix(clamp(r, 280, 0.6) * 0.8, at(ignite(r, 0.35, 0.9), 0.02), at(go, 0.03), at(climb, 0.06), at(steam(r, 0.5), 0.05) * 0.3), "deck")


@sound("champions/launchpad_e")
def ignition(r):
    # He leaves the floor on all four burners; the landing has its own sound.
    burn = rocket(r, 0.62, 1.1, [(0, 0.4), (0.03, 1), (0.3, 0.7), (0.62, 0)])
    return room(r, mix(ignite(r, 0.35, 1.2) * 1.1, smack(r, 0.07, 400, 6000, 0.012) * 0.6, at(burn, 0.01), at(whoosh(r, 0.5, 260, 1300, 0.45, 0.8), 0.04) * 0.6), "deck")


@sound("champions/launchpad_passive_ignition_land", "land", 2)
def ignition_land(r):
    return room(r, touchdown_blast(r, 0.75), "deck")


@sound("champions/launchpad_r", "ult")
def go_for_launch(r):
    # Hold-downs on, tanks to pressure, pumps winding up. Kept under the count that runs with it.
    pumps = motor(r, 1.15, glide(1.15, 18, 88, 1.2), 5.0, 0.45, [(0, 0), (0.15, 0.5), (1.0, 1), (1.15, 0)]) * 0.45
    holds = mix(*[at(clamp(r, 180 + 18 * i, 1.0), 0.06 * i) * (1.0 if i == 0 else 0.6) for i in range(3)])
    strain = groan(r, 0.9, glide(0.9, 44, 66), 0.5, [(0, 0), (0.3, 0.5), (0.8, 1), (0.9, 0)]) * 0.35
    return room(r, mix(thud(0.5, 95, 38, 0.15), holds, pumps, at(strain, 0.2), at(steam(r, 1.0, [(0, 0), (0.05, 1), (0.3, 0.35), (1.0, 0)]), 0.1) * 0.5), "hangar", 0.14)


@sound("champions/launchpad_passive_countdown", "land")
def countdown(r):
    # Three tones, one per third of the second, over steam that builds; the igniters catch on the last.
    tones = mix(*[at(tick(), i / 3.0) * 0.8 for i in range(3)])
    build = steam(r, 1.0, [(0, 0.1), (0.33, 0.3), (0.66, 0.55), (0.96, 1), (1.0, 0.2)], 1900) * 0.5
    sparks = arc(r, 0.3, 0.4, [(0, 0), (0.05, 1), (0.3, 0.3)]) * 0.25
    lit = rocket(r, 0.36, 0.9, [(0, 0), (0.3, 1), (0.36, 0)]) * 0.55
    return room(r, mix(tones, build, at(sparks, 0.6), at(lit, 0.64)), "tight")


@sound("champions/launchpad_passive_liftoff", "land", 2)
def liftoff(r):
    # Up to five people leave together, each with this: the engine tops out at once, then climbs away.
    burn = rocket(r, 1.3, 1.5, [(0, 0.3), (0.05, 1), (0.35, 0.75), (1.3, 0)], 1.3)
    away = whoosh(r, 1.1, 170, 900, 0.3, 0.7) * 0.5
    return room(r, mix(ignite(r, 0.5, 1.5), clamp(r, 240, 0.8) * 0.5, at(burn, 0.01), at(away, 0.1)), "hangar", 0.14)


@sound("champions/launchpad_passive_touchdown", "ult_land")
def touchdown(r):
    # The biggest landing of the five: engines, deck and floor at once, then flame, falling plate and steam.
    slam = mix(touchdown_blast(r, 1.7), burst(r, 1.7, 72, 25, 0.5) * 1.0, smack(r, 0.12, 250, 7000, 0.02))
    burn = fire(r, 1.8, 2.0, [(0, 0), (0.06, 1), (0.5, 0.6), (1.8, 0)], 1.3) * 0.7
    scrap = rubble(r, 1.2, 420, [(0, 34), (0.4, 24), (1.2, 4)], "plate") * 0.45
    bend = groan(r, 0.7, glide(0.7, 80, 38), 0.8, [(0, 0.4), (0.08, 1), (0.7, 0)]) * 0.35
    return room(r, mix(slam, at(burn, 0.03), at(bend, 0.06), at(scrap, 0.3), at(steam(r, 1.4, None, 1500), 0.25) * 0.4), "hangar", 0.2)


@sound("champions/launchpad_passive_pad_land", "soft", 2)
def pad_land(r):
    # Clear the Pad: barricades clack up in a ring round whoever landed.
    bars = mix(*[at(mix(strike(r, "plate", 480 + 45 * i, 0.16, 0.7, 0.3), thud(0.1, 210, 110, 0.03) * 0.6), 0.045 * i) * (1 - 0.1 * i) for i in range(5)])
    return room(r, mix(bars, at(tick(COUNT * 0.75, 0.09), 0.26) * 0.3, steam(r, 0.35) * 0.25), "tight")


@sound("champions/launchpad_passive", "soft")
def passive(r):
    return pad_land(r)


@sound("champions/launchpad_fall", "land")
def fall(r):
    # The jacks give way, the deck slams flat, and the crane arm swings down last.
    legs = mix(groan(r, 0.55, glide(0.55, 74, 46), 0.8, [(0, 0.3), (0.35, 1), (0.55, 0)]) * 0.55, steam(r, 0.6, [(0, 1), (0.2, 0.6), (0.6, 0)]) * 0.5)
    arm = mix(clamp(r, 165, 1.0), thud(0.35, 120, 44, 0.09) * 0.9, chain(r, 0.35, 34, 1500, 1.0) * 0.4)
    return room(r, mix(legs, at(mix(deck(r, 138, 1.1), burst(r, 0.7, 92, 32, 0.18) * 0.5) * 1.2, DECK_DOWN), at(deck(r, 190, 0.6), DECK_BOUNCE) * 0.35,
                       at(groan(r, 0.4, glide(0.4, 90, 130), 0.4) * 0.25, 0.9), at(arm, ARM_DOWN) * 0.75, at(rubble(r, 0.5, 480, None, "plate") * 0.3, DECK_DOWN + 0.08)), "deck")


DECK_DOWN = 0.7  # in the death animation, seconds (page-tools/timing)
DECK_BOUNCE = 0.98
ARM_DOWN = 1.3


@sound("champions/launchpad_death", "cast")
def death(r):
    # Launch scrubbed: the count falls away, the pumps wind down and the last pressure goes.
    scrub = mix(*[at(tick(COUNT * k, 0.13), 0.16 * i) * (0.6 - 0.14 * i) for i, k in enumerate([1, 0.75, 0.5])])
    down = motor(r, 1.1, glide(1.1, 74, 9, 0.7), 5.0, 0.5, [(0, 1), (0.5, 0.6), (1.1, 0)]) * 0.55
    return room(r, mix(scrub, down, steam(r, 1.1, [(0, 0.8), (0.3, 0.6), (1.1, 0)]) * 0.45), "deck")
