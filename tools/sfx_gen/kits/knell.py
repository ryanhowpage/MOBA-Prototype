"""Knell: a bronze hand bell on a staff, a lantern, wax and wool.

Her bell is the sound that comes back: small on an attack, deep in Toll, and
five strokes of it for Call Back, each lower and louder than the one before.
"""
from build import sound
from studio import *

BRONZE = 164.8   # the staff bell's hum note
CHIME = 1318.5   # what a light answers with: the same bell, three octaves up


def bronze(r, f=BRONZE, d=2.0, hard=0.45, ring=1.2):
    """The bell struck: the casting, its hum an octave down, the clapper's knock."""
    # Faded out over its last half, or the end of it would click.
    hum = tone(np.full(n_of(d), f / 2)) * decay(d, 0.5 * ring, 0.02) * line(d, (0, 1), (d * 0.5, 1), (d, 0)) * 0.4
    return mix(strike(r, "bell", f, d, hard, ring, 0.002), hum, strike(r, "iron", f * 2.3, 0.12, 0.8, 0.12) * 0.25,
               smack(r, 0.04, 600, 5200, 0.007) * 0.35)


def chime(r, f=CHIME, d=1.1):
    """One of her small bells, touched rather than struck."""
    return strike(r, "bell", f, d, 0.12, 0.9, 0.002)


def breath(r, d, lo=500, hi=2600, peak=0.45):
    """Somebody breathing in: soft air, no voice in it."""
    return bp(pink(r, d), lo, hi) * bell(d, peak, 1.4) * slow(r, d, 9, 0.75, 1.0) * 1.8


def flame(r, d, amp):
    return fire(r, d, 0.22, amp, 0.7)


@sound("attacks/knell", "attack", 3)
def attack(r):
    # A tip of the staff, one bright note, and a spark of lantern light leaving.
    note = mix(strike(r, "bell", BRONZE * 4 * r.uniform(0.985, 1.015), 0.55, 0.6, 0.35, 0.002), smack(r, 0.03, 900, 6500, 0.006) * 0.4)
    return room(r, mix(whoosh(r, 0.16, 260, 1100, 0.6, 1.0) * 0.45, at(note, 0.03), at(whoosh(r, 0.24, 700, 2600, 0.3, 0.9, 0.3), 0.05) * 0.4), "tight")


@sound("attacks/hit_knell", "hit", 2)
def hit(r):
    # The note lands: a dull knock with the bell's ghost in it.
    return room(r, mix(thump(0.2, 190, 80, 0.05) * 0.9, smack(r, 0.07, 500, 4600, 0.012) * 0.7, strike(r, "bell", BRONZE * 6, 0.35, 0.3, 0.25, 0.003) * 0.45), "tight")


@sound("champions/knell_q")
def toll(r):
    # The bell rolls over (0.12 s) and the ring runs out across the floor.
    turn = mix(whoosh(r, 0.24, 120, 560, 0.7) * 0.6, chain(r, 0.14, 26, 1500, 1.3) * 0.25)
    out = whoosh(r, 0.95, 640, 150, 0.22, 1.3, 0.7) * 0.4
    return room(r, mix(turn, at(bronze(r, BRONZE, 1.4, 0.5, 0.9), 0.1), at(thump(0.6, 96, 44, 0.18), 0.1) * 0.6, at(out, 0.12)), "hangar", 0.2)


@sound("champions/knell_echo", "soft")
def second_toll(r):
    # Second Toll: the same bell heard from the next room.
    return room(r, lp(mix(bronze(r, BRONZE, 1.2, 0.35, 0.7), bronze(r, BRONZE * 2, 0.9, 0.2, 0.6) * 0.45, whoosh(r, 0.8, 620, 200, 0.25) * 0.5), 2200, 2), "cave", 0.45)


@sound("champions/knell_w")
def candle(r):
    # A match drawn along the deck, catching, and the wick taking it.
    scrape = bp(white(r, 0.17), 1500, 8000) * line(0.17, (0, 0.2), (0.12, 0.8), (0.17, 1)) * slow(r, 0.17, 60, 0.3, 1.0) * 1.1
    flare = mix(ignite(r, 0.42, 0.45), gas(r, 0.32, 3400, 0.7, [(0, 1), (0.32, 0)]) * 0.55)
    burn = flame(r, 0.75, [(0, 1), (0.25, 0.7), (0.75, 0)])
    set_down = mix(thump(0.18, 210, 90, 0.04) * 0.6, strike(r, "stone", 330, 0.15, 0.3, 0.3) * 0.4)
    return room(r, mix(set_down * 0.7, scrape, at(flare, 0.16), at(burn, 0.22) * 0.7), "tight")


@sound("champions/knell_snuffed", "soft")
def snuffed(r):
    # Knocked over: wax cracks and the flame goes out with a hiss.
    return room(r, mix(strike(r, "wood", 260, 0.25, 0.8, 0.4) * 0.8, smack(r, 0.06, 700, 5200, 0.01) * 0.7, at(gas(r, 0.45, 2100, 0.7, [(0, 1), (0.1, 0.5), (0.45, 0)]), 0.03) * 0.6), "tight")


@sound("champions/knell_burnt_out", "soft")
def burnt_out(r):
    # The last of the wick: two flutters and a thread of smoke.
    return room(r, mix(flame(r, 0.45, [(0, 0.8), (0.12, 0.25), (0.22, 0.7), (0.45, 0)]), at(gas(r, 0.5, 1500, 0.6, [(0, 0), (0.1, 0.6), (0.5, 0)]), 0.28) * 0.5), "tight")


@sound("champions/knell_e")
def carry_them(r):
    # A breath in, then the small bells on her cord close around the ally.
    notes = [CHIME * k for k in (0.75, 1.0, 1.125, 1.5)]
    small = mix(*[at(chime(r, f, 0.9) * (0.9 - 0.1 * i), 0.10 + 0.075 * i) for i, f in enumerate(notes)])
    return room(r, mix(breath(r, 0.42), small * 0.75, at(shimmer(r, 0.5, notes, [(0, 0.6), (0.5, 0)], 16, "bell"), 0.3) * 0.5, at(cloth(r, 0.24, 0.7), 0.05) * 0.4), "deck")


@sound("champions/knell_r", "ult")
def call_back(r):
    # The staff goes up and the big bell starts to move. Its strokes are their own sounds.
    creak = groan(r, 0.7, glide(0.7, 62, 98), 0.35, [(0, 0), (0.12, 1), (0.45, 0.6), (0.7, 0)], (260, 610, 1240)) * 0.6
    hum = swell(r, 1.5, [BRONZE / 2, BRONZE, BRONZE * 1.5], [(0, 0), (0.35, 1), (0.9, 0.5), (1.5, 0)], 620) * 0.9
    return room(r, mix(whoosh(r, 0.5, 90, 430, 0.6, 1.0, 0.8), creak, at(chain(r, 0.4, 30, 1500, 1.4), 0.05) * 0.4, hum, at(breath(r, 0.6, 300, 1700), 0.1) * 0.4), "hangar")


def stroke(n, lufs):
    """Call Back's stroke `n` of five: the bell opens up as it swings wider."""
    f = BRONZE * (1.0, 0.944, 0.891, 0.841, 0.75)[n - 1]

    def make(r):
        k = (n - 1) / 4.0
        # The light over the fallen ally answers, one note higher each time.
        answer = chime(r, 659.3 * (1.0, 1.125, 1.26, 1.5, 2.0)[n - 1], 0.8) * (0.12 + 0.2 * k)
        parts = [bronze(r, f, 0.9 + 0.3 * k, 0.4 + 0.25 * k, 0.6 + 0.4 * k), strike(r, "bell", f * 2, 0.8, 0.4, 0.5, 0.002) * (0.55 - 0.35 * k), at(answer, 0.09),
                 whoosh(r, 0.3, 110, 420 + 260 * k, 0.4) * 0.35 * (1 - 0.4 * k), thump(0.4, 90, 46, 0.1 + 0.08 * k) * (0.1 + 0.6 * k)]
        if n == 5:
            # They stand up: the bell rung full, a chord under it, a breath in.
            parts = [bronze(r, f, 2.6, 0.75, 1.5), bronze(r, f * 2, 2.0, 0.4, 0.9) * 0.4, boom(r, 1.0, 92, 40, 0.24) * 0.7, at(answer, 0.09),
                     at(swell(r, 1.9, [f, f * 1.5, f * 2, f * 2.5], [(0, 0), (0.3, 1), (1.0, 0.6), (1.9, 0)], 1500), 0.05) * 0.8,
                     at(breath(r, 0.6, 450, 2400, 0.35), 0.3) * 0.5]
        return room(r, mix(*parts), "hangar", 0.18 + 0.08 * k)
    sound("champions/knell_stroke%d" % n, lufs)(make)


for _n, _lufs in enumerate((-17.0, -15.5, -14.0, -12.5, -9.5), 1):
    stroke(_n, _lufs)


@sound("champions/knell_broken", "cast")
def broken(r):
    # The ringing is cut off: a hand on the bell, and it chokes.
    choke = mix(strike(r, "bell", BRONZE * 1.06, 0.4, 0.8, 0.16, 0.01), strike(r, "plate", 190, 0.3, 0.8, 0.25) * 0.7)
    return room(r, mix(choke, smack(r, 0.08, 400, 4200, 0.014), at(whoosh(r, 0.35, 900, 140, 0.15), 0.04) * 0.4, at(chain(r, 0.3, [(0, 40), (0.3, 8)], 1500, 1.3), 0.05) * 0.4), "deck")


@sound("champions/knell_touch", "soft", 2)
def touch(r):
    # She reaches a light: one soft chime.
    return room(r, mix(chime(r, CHIME * r.uniform(0.99, 1.01), 1.3), chime(r, CHIME / 2, 1.0) * 0.35, breath(r, 0.3, 700, 3000) * 0.12), "deck", 0.22)


@sound("champions/knell_fall", "land")
def fall(r):
    # She goes to her knees (0.6 s), then down (1.3 s); the staff bell rolls and stops.
    knees = mix(thump(0.3, 150, 62, 0.07), cloth(r, 0.3, 0.9) * 0.6)
    down = mix(thump(0.45, 125, 48, 0.11), cloth(r, 0.4, 1.0) * 0.7, strike(r, "iron", 240, 0.4, 0.6, 0.35) * 0.35)
    last = mix(bronze(r, BRONZE, 1.2, 0.35, 0.7), at(strike(r, "bell", BRONZE, 0.6, 0.15, 0.4, 0.002), 0.2) * 0.4)
    return room(r, mix(at(cloth(r, 0.4, 0.9), 0.2) * 0.4, at(knees, 0.6) * 0.75, at(down, 1.3), at(last, 1.34) * 0.45), "deck")


@sound("champions/knell_attack", "attack")
def staff(r):
    # The older name for a basic attack: the clapper against the rim, up close.
    return room(r, mix(strike(r, "bell", BRONZE * 3, 0.5, 0.7, 0.3, 0.002), smack(r, 0.04, 700, 6000, 0.008) * 0.5, cloth(r, 0.15, 0.6) * 0.4), "tight")


@sound("champions/knell_death", "land")
def death(r):
    # One last stroke with nobody left to answer it, and the lantern goes out.
    low = mix(bronze(r, BRONZE * 0.75, 1.5, 0.3, 1.0), strike(r, "bell", BRONZE * 1.5, 1.2, 0.3, 0.6, 0.002) * 0.4)
    return room(r, mix(low, at(gas(r, 0.6, 1700, 0.6, [(0, 0), (0.08, 0.7), (0.6, 0)]), 0.5) * 0.3), "hangar", 0.28)
