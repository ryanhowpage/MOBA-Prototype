"""The place each map is. One quiet bed per map, looping under the whole match
(visuals/map_atmosphere.gd), built from what can be seen there:

  atmo_prime  Relay Prime: a station deck in a nebula. The hull hums and
              creaks, the violet river runs past, a crystal rings now and then.
  atmo_delta  The Delta: an old furnace deck. Draft through the fire channels,
              slow melt, steam vents, roof machinery turning over.
  atmo_spire  The Spire: a frozen comms mast above the clouds. Wind in the
              cables, icicles, one winch, and a sky whale a long way off.

Nothing in a bed may sound like something a player must react to, so events
are far away, soft and rare. The beds are 25 s, so the repeats are hard to
hear."""
from build import sound
from studio import *
from kits._creatures import *

D = 26.0  # 0.6 s of it is the join


def layer(x, db):
    """A layer at a set strength, so the balance of a bed can be read off its
    last line. Short events are measured where they are loudest."""
    e = np.sqrt(np.maximum(lp(x * x, 2, 1), 0))
    return x / (np.max(e) + 1e-9) * 10 ** (db / 20)


def bed(d, *layers):
    return cut(mix(*[layer(x, db) for x, db in layers]), d, 0.01)


def far(r, x, dark=1400, wet=0.7):
    """Something a long way off: dull and mostly echo."""
    return room(r, lp(x, dark, 1), "cave", wet)


def sprinkle(r, times, make):
    """One-off events at `times`, clear of the join at both ends."""
    return mix(*[at(make(i), t) for i, t in enumerate(times)])


@sound("world/atmo_prime", -17, loop=True)
def atmo_prime(r):
    d = D
    breath = 0.7 + 0.3 * np.sin(2 * math.pi * tt(d) / 12.0)
    hull = (tone(np.full(n_of(d), 73.4)) * 0.4 + tone(np.full(n_of(d), 110.1)) * 0.25 + tone(np.full(n_of(d), 147.3)) * 0.12) * breath
    air = lp(pink(r, d), 480) * slow(r, d, 0.3, 0.5, 1.0) * 1.0
    river = (bp(pink(r, d), 420, 1700) * slow(r, d, 1.4, 0.35, 1.0) * 0.55 + bubbles(r, d, 5, 320, 900)[:n_of(d)] * 0.16)
    creak = sprinkle(r, (3.1, 10.4, 19.2), lambda i: far(r, groan(r, 1.6, line(1.6, (0, 46 + 6 * i), (0.8, 62), (1.6, 44)), 0.6), 900) * 0.28)
    crystal = sprinkle(r, (6.6, 14.8, 21.9), lambda i: far(r, strike(r, "glass", (587.3, 440.0, 659.3)[i], 2.2, 0.25, 1.2, 0.002), 2600) * 0.10)
    return bed(d, (hull, -8), (air, -7), (river, -12), (creak, -7), (crystal, -15))


@sound("world/atmo_delta", -17, loop=True)
def atmo_delta(r):
    d = D
    draft = lp(pink(r, d), 340, 3) * slow(r, d, 0.7, 0.45, 1.0) * 2.2
    flames = fire(r, d, 1.6, [(0, 1), (d, 1)], 0.5)[:n_of(d)] * slow(r, d, 0.5, 0.4, 1.0) * 0.45
    melt = scatter(r, d, 1.6, lambda q: lp(bubble(q, q.uniform(90, 190), 0.22), 700), None, 0.6)[:n_of(d)] * 0.5
    roof = motor(r, d, 9.0 * slow(r, d, 0.2, 0.97, 1.03), 3.0, 0.3, [(0, 1), (d, 1)]) * 0.28
    vents = sprinkle(r, (4.4, 12.7, 20.3), lambda i: far(r, gas(r, 1.7, 2300 - 250 * i, 0.6, [(0, 0), (0.12, 1), (0.9, 0.5), (1.7, 0)]), 2600, 0.55) * 0.20)
    clank = sprinkle(r, (8.3, 16.9), lambda i: far(r, mix(strike(r, "iron", 128 + 30 * i, 1.2, 0.5, 0.6), at(strike(r, "iron", 120 + 30 * i, 1.0, 0.4, 0.6), 0.42) * 0.6), 900) * 0.16)
    return bed(d, (draft, -7), (flames, -11), (melt, -13), (roof, -12), (vents, -14), (clank, -11))


@sound("world/atmo_spire", -17, loop=True)
def atmo_spire(r):
    d = D
    gust = slow(r, d, 0.25, 0.0, 1.0)
    wind = sweep_filter(pink(r, d), 330 + 520 * gust, 0.8) * (0.4 + 0.6 * gust) * 1.9
    low = lp(pink(r, d), 230) * (0.5 + 0.5 * gust) * 1.1
    # The cables only sing when it blows.
    cables = (tone(294 + 5 * gust) + 0.6 * tone(441.5 + 8 * gust) + 0.3 * tone(662 + 9 * gust)) * gust ** 3 * 0.09
    ice = scatter(r, d, 0.8, lambda q: strike(q, "ice", q.uniform(1500, 3200), 0.4, 0.4, 0.8), None, 0.6)[:n_of(d)] * 0.07
    winch = at(far(r, mix(motor(r, 2.4, line(2.4, (0, 5), (0.6, 14), (2.0, 13), (2.4, 5)), 3.0, 0.4), chain(r, 2.2, 6, 1100, 1.3) * 0.25), 1500, 0.5), 5.2) * 0.13
    song = lambda i: throat(r, 3.2, line(3.2, (0, 92), (1.2, 148 - 20 * i), (3.2, 84)) * (1 + 0.01 * np.sin(2 * math.pi * 4.5 * tt(3.2))), [(260, 380, 1.0), (640, 760, 0.3)], 0.1, 0.1, [(0, 0), (0.7, 1), (2.2, 0.8), (3.2, 0)], 3.0)
    whale = mix(at(far(r, song(0), 900, 0.85), 11.6), at(far(r, song(1), 900, 0.85), 16.4)) * 0.22
    return bed(d, (wind, -7), (low, -10), (cables, -17), (ice, -24), (winch, -14), (whale, -9))
