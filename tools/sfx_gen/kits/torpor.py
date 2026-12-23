"""Torpor: a moth the size of a person. Soft wings, silk, and a glass bell heard through snow."""
from build import sound
from studio import *

# Her own sound: three falling glass notes, like a lullaby played on icicles.
LULL = (1318.5, 1108.7, 880.0)


def flap(r, d=0.24, lo=110, hi=620, peak=0.4):
    """One beat of a big furred wing: a deep soft push of air, no edge on it."""
    return mix(whoosh(r, d, lo, hi, peak, 0.8, 0.9, 1.4), at(cloth(r, d * 0.7, 0.85), d * 0.12) * 0.9, at(thud(0.26, 118, 58, 0.07, 1.1), d * peak * 0.7) * 0.7)


def flutter(r, d, rate=15, amp=None):
    """Quick shallow beats, one after another."""
    x = scatter_beats(r, d, rate)
    return x[:n_of(d)] * line(d, *(amp or [(0, 0), (d * 0.2, 1), (d, 0)]))


def scatter_beats(r, d, rate):
    n = int(d * rate)
    return mix(np.zeros(n_of(d)), *[at(bp(pink(r, 0.07), 170, 1500) * bell(0.07, 0.35, 1.4) * r.uniform(0.7, 1.1) * 2.6, i / rate + r.uniform(0, 0.008)) for i in range(n)])


def dust(r, d, amp=None, density=30):
    """Scales falling: very small, very high, very soft."""
    return scatter(r, d, density, lambda q: strike(q, "glass", q.uniform(2100, 4600), 0.12, 0.3, 0.12), amp or [(0, 1), (d, 0.15)], 0.4) * 0.30


def lull(r, gap=0.13, notes=LULL, soft=0.25, ring=0.28):
    return mix(*[at(mix(strike(r, "glass", f, 1.1, soft, ring, 0.003), strike(r, "glass", f / 2, 1.0, 0.1, 0.2, 0.003) * 0.5) * (1 - 0.14 * i), gap * i) for i, f in enumerate(notes)])


def silk(r, d, f=130, amp=None):
    """Thread drawn tight: a dry rising creak over a hiss of fibers."""
    pull = groan(r, d, glide(d, f, f * 2.3, 1.3), 0.35, amp or [(0, 0.2), (d * 0.8, 1), (d, 0)], (620, 1430, 2700)) * 0.55
    hiss = sweep_filter(white(r, d), glide(d, 1500, 4300, 1.2), 1.8) * slow(r, d, 16, 0.4, 1.0) * line(d, *(amp or [(0, 0.2), (d * 0.8, 1), (d, 0)])) * 0.9
    return mix(pull, hiss)


@sound("attacks/torpor", "attack", 3)
def attack(r):
    # A claw flicks dust off the wing.
    return room(r, mix(whoosh(r, 0.16, 380, 1900, 0.4, 1.3, 0.5) * 0.9, flutter(r, 0.22, 22, [(0, 1), (0.22, 0)]) * 0.6, at(dust(r, 0.3, None, 60), 0.02) * 1.2,
                       at(strike(r, "glass", 1318.5 * r.uniform(0.98, 1.02), 0.35, 0.25, 0.10), 0.03) * 0.4), "tight")


@sound("champions/torpor_attack", "attack")
def attack_plain(r):
    # Played where a Voyager's attack has no unit to follow (previews).
    return attack(r)


@sound("attacks/hit_torpor", "hit", 2)
def attack_hit(r):
    return room(r, mix(bp(pink(r, 0.14), 260, 1900) * decay(0.14, 0.035, 0.002) * 2.6, thud(0.18, 170, 85, 0.045, 1.2) * 0.8, dust(r, 0.3, None, 70) * 1.3), "tight")


@sound("champions/torpor_q")
def wingbeat(r):
    # Wings drawn back until 0.05 s, clapped forward by 0.12 s.
    clap = mix(whoosh(r, 0.5, 130, 980, 0.18, 0.8, 1.0, 1.3) * 1.3, thud(0.42, 125, 48, 0.12, 1.4) * 1.1, bp(pink(r, 0.09), 220, 1500) * decay(0.09, 0.03, 0.004) * 2.4)
    gust = sweep_filter(pink(r, 0.75), line(0.75, (0, 1500), (0.75, 420)), 1.0) * bell(0.75, 0.2, 1.4) * 1.5
    return room(r, mix(cloth(r, 0.12, 0.6) * 0.6, at(clap, 0.045), at(gust, 0.09), at(dust(r, 0.6, None, 55), 0.12)), "deck")


@sound("champions/torpor_q_impact", "hit", 2)
def wingbeat_hit(r):
    return room(r, mix(bp(pink(r, 0.2), 200, 1300) * decay(0.2, 0.05, 0.003) * 2.8, thud(0.26, 140, 62, 0.07, 1.2), dust(r, 0.45, None, 80) * 1.2), "tight")


@sound("champions/torpor_w")
def cocoon(r):
    # Two and a half turns of thread in 0.5 s, pulled tight at the end.
    turns = mix(*[at(mix(whoosh(r, 0.15, 500 + 160 * i, 1700 + 330 * i, 0.5, 2.0, 0.2) * 0.6, silk(r, 0.15, 150 + 34 * i) * 0.7), 0.02 + 0.105 * i) for i in range(4)])
    tight = mix(silk(r, 0.16, 260, [(0, 0.5), (0.14, 1), (0.16, 0)]), at(strike(r, "wood", 240, 0.25, 0.4, 1.3) * 0.7, 0.13), at(cloth(r, 0.16, 0.9), 0.12))
    warm = swell(r, 0.95, [220, 277.2, 329.6], [(0, 0), (0.25, 1), (0.95, 0)], 700) * 0.4
    return room(r, mix(turns, at(tight, 0.42), at(warm, 0.38), at(strike(r, "glass", 880, 0.9, 0.2, 0.25, 0.003), 0.55) * 0.3), "deck")


@sound("champions/torpor_w_mend", "soft")
def cocoon_opens(r):
    # What is left of the silk turns into health: it parts, and warmth comes up from under it.
    part = scatter(r, 0.35, [(0, 60), (0.35, 12)], lambda q: bp(white(q, 0.05), 1200, 5200) * decay(0.05, 0.008, 0.001) * 1.5, None, 0.4) * 0.6
    warm = swell(r, 1.0, [277.2, 329.6, 440], [(0, 0), (0.3, 1), (1.0, 0)], 900) * 0.6
    return room(r, mix(part, warm, at(lull(r, 0.11, (880.0, 1108.7, 1318.5), 0.2, 0.22), 0.08) * 0.5), "deck")


@sound("champions/torpor_e")
def drift(r):
    # Up at 0.05 s, a slow flutter while she crosses, down at 0.5 s.
    glide_ = whoosh(r, 0.62, 220, 900, 0.45, 1.0, 0.8, 1.3) * 0.7
    beats = mix(*[at(flap(r, 0.17, 140, 760) * a, t) for t, a in ((0.02, 1.0), (0.17, 0.75), (0.31, 0.65), (0.44, 0.6))])
    down = mix(thud(0.2, 120, 62, 0.05, 1.1) * 0.5, cloth(r, 0.25, 0.7) * 0.7)
    return room(r, mix(beats, glide_, dust(r, 0.8, [(0, 0.3), (0.35, 1), (0.8, 0.1)], 45), at(down, 0.5)), "deck")


@sound("champions/torpor_r", "ult")
def long_winter(r):
    # She rises on spread wings for 0.2 s; the wind climbs and thins until her head goes down (0.7 s).
    d = 0.82
    lift = flap(r, 0.34, 90, 560, 0.45) * 1.1
    wind_ = (sweep_filter(white(r, d), line(d, (0, 420), (0.55, 1900), (d, 900)), 3.2) + 0.5 * sweep_filter(white(r, d), line(d, (0, 640), (0.55, 2900), (d, 1400)), 4.5)) * line(d, (0, 0.1), (0.5, 1), (d, 0.25)) * 1.7
    frost = scatter(r, d, [(0, 15), (0.6, 80), (d, 40)], lambda q: strike(q, "ice", q.uniform(1700, 4600), 0.08, 0.7, 0.35), [(0, 0.2), (0.7, 1), (d, 0.6)], 0.4) * 0.35
    return room(r, mix(lift, wind_, frost, at(lull(r, 0.16, LULL, 0.2, 0.25), 0.18) * 0.45), "cave", 0.2)


@sound("champions/torpor_r_land", "ult_land")
def long_winter_land(r):
    # Snow comes down like a curtain, then three seconds of wind fading to silence.
    d = 3.0
    drop_ = mix(burst(r, 1.0, 88, 36, 0.24) * 0.9, sweep_filter(pink(r, 0.8), line(0.8, (0, 2600), (0.8, 300)), 0.8, "lp") * decay(0.8, 0.22, 0.02) * 3.0)
    howl = (sweep_filter(white(r, d), slow(r, d, 1.1, 480, 1150), 4.0) + 0.6 * sweep_filter(white(r, d), slow(r, d, 1.4, 900, 1900), 5.0)) * line(d, (0, 0.5), (0.4, 1), (1.6, 0.55), (d, 0)) * 1.4
    hush = sweep_filter(pink(r, d), slow(r, d, 0.8, 300, 700), 0.7) * line(d, (0, 0.6), (0.5, 0.8), (d, 0)) * 0.9
    flakes = scatter(r, d, [(0, 46), (1.0, 26), (d, 4)], lambda q: strike(q, "ice", q.uniform(2000, 5200), 0.08, 0.5, 0.3), [(0, 0.8), (d, 0.1)], 0.4)[:n_of(d)] * 0.3
    return room(r, mix(drop_, howl, hush, flakes, at(lull(r, 0.42, LULL, 0.15, 0.3), 0.5) * 0.35), "cave", 0.22)


@sound("champions/torpor_passive", "soft", 2)
def wing_dust(r):
    # Somebody falls asleep: the lullaby, and one long breath out.
    breath = sweep_filter(pink(r, 0.9), line(0.9, (0, 900), (0.25, 1300), (0.9, 380)), 1.1) * bell(0.9, 0.3, 1.6) * 0.8
    return room(r, mix(lull(r, 0.14), dust(r, 0.6, None, 40), at(breath, 0.25)), "cave", 0.2)


@sound("champions/torpor_wake", "hit", 2)
def wake(r):
    # The blow that ends the dream: the bell breaks.
    return room(r, mix(ice_crack(r, 0.12, 1100, 1.1, 8), strike(r, "glass", 660, 0.5, 0.9, 0.35) * 0.7, thud(0.28, 165, 58, 0.075), shards(r, 0.5, [(0, 90), (0.5, 8)], 2300) * 0.7), "tight")


@sound("champions/torpor_death", "ult")
def death(r):
    # The moment she is beaten, before the body goes down: the bell in her sound cracks and slides out of tune.
    bend = lambda f: tone(line(0.9, (0, f), (0.15, f * 0.99), (0.9, f * 0.72))) * decay(0.9, 0.24, 0.003)
    return room(r, mix(ice_crack(r, 0.16, 820, 1.0, 9) * 0.8, bend(1108.7) * 0.5, at(bend(880.0), 0.10) * 0.45, at(flap(r, 0.4, 90, 480, 0.35), 0.05) * 0.9, at(dust(r, 0.7, None, 70), 0.08) * 1.1), "cave", 0.18)


@sound("champions/torpor_fall", "land")
def fall(r):
    # Her death: the knees go at 0.3 s, she tips onto the ruff at 0.85 s, and the wings sink open until 1.45 s.
    knees = mix(cloth(r, 0.3, 0.8), thud(0.2, 130, 62, 0.05, 1.1) * 0.5)
    body = mix(thud(0.4, 118, 45, 0.11, 1.5) * 1.1, bp(pink(r, 0.2), 200, 1500) * decay(0.2, 0.05, 0.004) * 1.8, strike(r, "iron", 520, 0.6, 0.6, 0.35) * 0.35)
    wings = mix(flap(r, 0.55, 110, 520, 0.4) * 0.6, dust(r, 0.8, None, 60) * 1.1)
    return room(r, mix(flutter(r, 0.5, 19, [(0, 0.8), (0.5, 0.1)]) * 0.6, at(knees, 0.28), at(body, 0.84), at(wings, 0.95), at(lull(r, 0.2, LULL, 0.15, 0.25), 0.9) * 0.3), "deck")
