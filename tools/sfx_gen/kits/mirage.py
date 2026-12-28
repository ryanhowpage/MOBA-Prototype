"""Mirage: hot wind over sand, a brass lantern on its handle, and a note that
bends the way light does over a road."""
from build import sound
from studio import *

LAMP = 622.3  # the lantern's note


def haze(r, d, f=LAMP, amp=None, bend=0.02, wob=5.5):
    """The signature: a rubbed glass note seen through hot air. It wavers and
    never quite sits still."""
    w = 1 + bend * tone(slow(r, d, 1.5, wob * 0.6, wob * 1.4))
    x = sum(tone(f * m * w ** p, ph=r.uniform(0, 6)) * a for m, p, a in ((1, 1, 0.5), (1.004, -1, 0.45), (2.32, 1.6, 0.16), (4.25, -2, 0.05)))
    return x * slow(r, d, 7, 0.55, 1.0) * (line(d, *amp) if amp else bell(d, 0.35, 1.0)) * 0.6


def lantern(r, f=LAMP, d=1.1, hard=0.4):
    """The brass cage swinging on its handle: a small bell and a creak."""
    return mix(strike(r, "bell", f, d, hard, 0.35, 0.003), at(strike(r, "steel", f * 3.9, 0.15, 0.6, 0.08), 0.02) * 0.25)


def sand(r, d, amp=None, f=2600):
    """Grains skipping along the deck."""
    fine = scatter(r, d, 420, lambda q: bp(white(q, 0.008), 2400, 9000) * decay(0.008, 0.0016, 0.0003) * 1.8, amp, 0.4)[:n_of(d)]
    return fine * 0.45 + sweep_filter(white(r, d), f * slow(r, d, 5, 0.7, 1.3), 1.1) * (line(d, *amp) if amp else bell(d, 0.4, 1.2)) * 0.6


def hot_wind(r, d, lo=260, hi=760, peak=0.4):
    """A slow, warm gust with a hollow in it."""
    k = n_of(d * peak)
    f = np.concatenate([np.geomspace(lo, hi, k), np.geomspace(hi, lo, n_of(d) - k)]) * slow(r, d, 3, 0.85, 1.18)
    return (sweep_filter(pink(r, d), f, 2.0) * 1.5 + sweep_filter(pink(r, d), f * 2.1, 3.0) * 0.6) * bell(d, peak, 1.2) * 2.0


@sound("attacks/mirage", "attack", 3)
def attack(r):
    f = LAMP * r.uniform(0.96, 1.05)
    return room(r, mix(hot_wind(r, 0.2, 500, 1600, 0.3) * 0.7, ignite(r, 0.16, 0.35) * 0.7, lantern(r, f * 1.5, 0.35, 0.5) * 0.5, haze(r, 0.28, f * 2, [(0, 1), (0.28, 0)], 0.03, 11) * 0.6), "tight", 0.18)


@sound("attacks/hit_mirage", "hit", 2)
def attack_hit(r):
    return room(r, mix(smack(r, 0.06, 700, 5000, 0.013) * 0.8, sand(r, 0.2, [(0, 1), (0.2, 0)]), haze(r, 0.2, LAMP * 1.5, [(0, 1), (0.2, 0)], 0.04, 14) * 0.7, thud(0.12, 190, 95, 0.03) * 0.6), "tight")


@sound("champions/mirage_q")
def heat_haze(r):
    # The lantern comes up across her body (0.025 to 0.09 s) and warm air closes round the ally.
    d = 1.3
    wrap = mix(hot_wind(r, 0.9, 300, 1100, 0.3), sand(r, 0.7, [(0, 0), (0.15, 0.8), (0.7, 0)]) * 0.6)
    held = haze(r, d, LAMP, [(0, 0), (0.12, 1), (0.6, 0.6), (d, 0)]) + haze(r, d, LAMP * 1.5, [(0, 0), (0.25, 0.8), (d, 0)]) * 0.6
    return room(r, mix(whoosh(r, 0.2, 350, 1300, 0.5, 1.2) * 0.6, at(lantern(r, LAMP, 1.0, 0.6), 0.03) * 0.7, wrap * 0.9, at(held, 0.04)), "deck", 0.2)


@sound("champions/mirage_w")
def double(r):
    # One of them becomes two: the same note splits and slides apart.
    d = 0.95
    up = haze(r, d, LAMP * line(d, (0, 1), (0.1, 1), (0.45, 1.335), (d, 1.335)), [(0, 0), (0.03, 1), (0.6, 0.5), (d, 0)])
    dn = haze(r, d, LAMP * line(d, (0, 1), (0.1, 1), (0.45, 0.749), (d, 0.749)), [(0, 0), (0.03, 1), (0.6, 0.5), (d, 0)])
    peel = sweep_filter(white(r, 0.35), glide(0.35, 900, 4600), 1.5) * bell(0.35, 0.5, 1.2) * 1.0
    steps = mix(at(cloth(r, 0.18, 0.4), 0.02), at(cloth(r, 0.18, 0.4), 0.16))
    return room(r, mix(up, dn * 0.9, peel, steps * 0.9, at(sand(r, 0.6, [(0, 0.9), (0.6, 0)]), 0.08) * 0.7, lantern(r, LAMP * 1.12, 0.5, 0.5) * 0.5), "deck")


@sound("champions/mirage_e")
def heat_fade(r):
    # The hood comes down and she goes up like water off a hot road.
    hiss = sweep_filter(white(r, 0.6), glide(0.6, 1300, 6500, 0.7), 1.1) * line(0.6, (0, 0), (0.06, 1), (0.6, 0)) * 1.2
    dash = whoosh(r, 0.45, 280, 1500, 0.3, 0.9, 0.7)
    thin = haze(r, 0.7, LAMP * glide(0.7, 1.0, 2.0), [(0, 0.2), (0.1, 1), (0.7, 0)], 0.035, 13)
    return room(r, mix(cloth(r, 0.16, 0.3) * 1.2, hiss * 0.8, at(dash, 0.02), thin * 0.6, at(sand(r, 0.45, [(0, 1), (0.45, 0)], 3400), 0.05) * 0.8), "deck")


@sound("champions/mirage_r", "ult")
def oasis(r):
    # Hands sweep out (0.03 to 0.15 s), the wind drops, and there is water and shade that isn't there.
    d = 2.3
    gust = hot_wind(r, 1.1, 240, 1300, 0.16) * 1.3
    pool = swell(r, d, [155.6, 233.1, 311.1, 466.2], [(0, 0), (0.25, 1), (1.2, 0.6), (d, 0)], 1100) * 0.7
    def drop(q):  # a drip into a still pool: the bubble's note rises as it closes
        w, f = q.uniform(0.05, 0.1), q.uniform(700, 1900)
        return tone(f * (1 + 0.5 * tt(w) / w)) * decay(w, w * 0.3, 0.002) * 0.7
    water = scatter(r, 1.9, [(0, 5), (0.5, 16), (1.9, 6)], drop, [(0, 0.5), (0.5, 1), (1.9, 0.3)], 0.4)
    leaves = bp(white(r, d), 1500, 5200) * slow(r, d, 4, 0.1, 1.0) ** 2 * line(d, (0, 0), (0.5, 0.8), (d, 0)) * 0.8
    held = haze(r, d, LAMP / 2, [(0, 0), (0.15, 1), (d, 0)], 0.015, 3.5)
    return room(r, mix(thud(0.4, 120, 55, 0.1) * 0.8, gust, pool, at(water, 0.3) * 0.6, leaves * 0.6, held * 0.8, at(lantern(r, LAMP, 1.6, 0.6), 0.1) * 0.6), "cave", 0.2)


@sound("champions/mirage_passive_lethal_decoy", "soft")
def shimmer_saves(r):
    # A killing blow finds only hot air.
    miss = mix(whoosh(r, 0.2, 600, 2600, 0.4, 1.4) * 0.9, sand(r, 0.5, [(0, 1), (0.5, 0)]) * 0.8)
    gasp = hot_wind(r, 0.6, 400, 1500, 0.2)
    return room(r, mix(miss, gasp, haze(r, 0.9, LAMP * line(0.9, (0, 2), (0.3, 1), (0.9, 1)), [(0, 1), (0.9, 0)], 0.03, 9), at(lantern(r, LAMP * 1.5, 0.9, 0.7), 0.04) * 0.7), "deck")


@sound("champions/mirage_passive_decoy_feedback", "soft", 2)
def feedback(r):
    return room(r, mix(ignite(r, 0.18, 0.35), haze(r, 0.24, LAMP * 2.25, [(0, 1), (0.24, 0)], 0.06, 24) * 0.8, sand(r, 0.18, [(0, 1), (0.18, 0)]) * 0.7), "tight")


@sound("bodies/mirage_loop", "loop", 1, True)
def lantern_loop(r):
    # The lamp's low flame, warm air, and the wavering note under it.
    d = 6.6
    return mix(sweep_filter(pink(r, d), slow(r, d, 0.6, 320, 620), 1.6) * 1.0, fire(r, d, 0.22, None, 0.2) * 0.5,
               haze(r, d, LAMP / 2, [(0, 0.35), (d, 0.35)], 0.012, 2.0) * 0.8)


@sound("champions/mirage_fall", "land")
def fall(r):
    # The lantern hits at 0.59 s and rolls onto its rim by 0.8 s; the robe folds up under it.
    lamp = mix(strike(r, "bell", LAMP * 0.94, 1.4, 0.85, 0.5, 0.004), strike(r, "plate", 820, 0.3, 0.9, 0.3) * 0.6, strike(r, "glass", 2300, 0.4, 0.9, 0.12) * 0.5, thud(0.15, 170, 85, 0.04) * 0.8)
    roll = mix(*[at(lantern(r, LAMP * (0.97 + 0.02 * i), 0.4, 0.6), 0.16 * i) * (0.4 - 0.1 * i) for i in range(3)])
    body = mix(thud(0.35, 125, 56, 0.09) * 1.1, cloth(r, 0.4, 0.5) * 1.1)
    gutter = fire(r, 0.7, 0.35, [(0, 0.8), (0.4, 0.3), (0.7, 0)]) * slow(r, 0.7, 14, 0.2, 1.0)
    return room(r, mix(cloth(r, 0.35, 0.4) * 0.5, at(lamp, 0.59), at(roll, 0.8), at(gutter, 0.6) * 0.8, at(body, 0.68) * 0.9, at(hot_wind(r, 0.9, 260, 600, 0.3), 0.8) * 0.5, at(haze(r, 1.0, LAMP * glide(1.0, 1.0, 0.6), None, 0.03, 6), 0.75) * 0.35), "deck")
