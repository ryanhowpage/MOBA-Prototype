"""Moon Hunter (Vesper's Flagship skin): a bowstring under every shot, arrows
that whistle, a flower that opens, two hounds, and one far-off horn on the
ultimate. The cannon is still in there, so a shot reads as Vesper's."""
from build import sound
from kits.vesper import coils, crack
from studio import *

ID = "skins/vesper_moon_hunter_"
## The moon's notes: D minor without its third, so it stays open and cold.
MOON = [587.3, 880.0, 1174.7, 1318.5]


def string(r, f=98.0, d=0.55, hard=0.7):
    """A heavy bowstring let go: it slaps the limbs, then hums. The note bends
    down a little as the string loses its stretch."""
    bend = 1 + 0.10 * np.exp(-tt(d) / 0.03)
    hum = np.zeros(n_of(d))
    for i in range(1, 11):
        # Plucked near the middle, so the even partials are weak.
        a = (1.0 if i % 2 else 0.35) / i ** (1.35 - 0.5 * hard)
        hum += tone(f * i * (1 + 0.0004 * i * i) * bend, ph=r.uniform(0, 1)) * decay(d, 0.20 / i ** 0.55, 0.0015) * a
    slap = mix(smack(r, 0.03, 900, 6500, 0.005) * 0.9, strike(r, "wood", 310 * r.uniform(0.95, 1.05), 0.12, 0.8, 1.0) * 0.8)
    buzz = bp(drive(hum, 4.0), 700, 4200) * decay(d, 0.05, 0.001) * 0.35
    return ease_out(mix(hum * 1.2, buzz, slap))


def draw(r, d=0.2, f=150):
    """The bow bending: limbs creak as the string comes back."""
    return groan(r, d, glide(d, f, f * 1.7), 0.4, [(0, 0.2), (d * 0.8, 1), (d, 0)], (320, 760, 1500)) * 0.6


def arrow(r, d=0.4, top=3000, end=900):
    """An arrow away: feathers in the air and a thin whistle."""
    air = sweep_filter(white(r, d), glide(d, top * 1.6, end * 1.5), 1.6) * line(d, (0, 0), (0.015, 1), (d, 0))
    note = tone(glide(d, top * 0.62, end * 0.9) * slow(r, d, 30, 0.985, 1.015)) * line(d, (0, 0), (0.02, 0.22), (d, 0))
    return mix(air, note)


def horn(r, notes, d, bright=1.0):
    """A hunting horn far away. `notes` are (seconds, Hz): it slurs from one to
    the next. The louder it is blown the brighter it gets."""
    f = np.full(n_of(d), float(notes[0][1]))
    for t, hz in notes[1:]:
        x = np.clip((tt(d) - t) / 0.07, 0, 1)
        f = f * (hz / f[-1]) ** (x * x * (3 - 2 * x))
    f = f * (1 + 0.004 * np.sin(2 * np.pi * 5.1 * tt(d)) * np.clip(tt(d) - 0.5, 0, 1))
    breath = np.clip(tt(d) / 0.09, 0, 1) * np.clip((d - tt(d)) / (d * 0.45), 0, 1) ** 1.3
    x = np.zeros(n_of(d))
    for i in range(1, 12):
        x += tone(f * i, ph=0.3 * i) * breath ** (1 + 0.35 * i) / i ** (1.0 if i < 4 else 1.5) * bright ** (i - 1)
    air = bp(pink(r, d), 500, 1800) * breath * 0.10
    return lp(mix(x, air), 2600, 1)


def chimes(r, notes, gap, ring=0.8):
    """Moonlight: struck glass, one note after another."""
    return mix(*[at(strike(r, "glass", f, 0.9, 0.35, ring, 0.004), gap * i) * (1 - 0.12 * i) for i, f in enumerate(notes)])


def petals(r, d, amp=None):
    """Something soft and thin unfolding."""
    return scatter(r, d, 42, lambda q: bp(white(q, 0.05), 1500, 7000) * bell(0.05, 0.3, 2.0), amp or [(0, 0.5), (d, 1)], 0.6) * 0.6


def paws(r, d, bound=0.42, near=1.0):
    """Two hounds at a run: four soft beats to each bound."""
    out = [np.zeros(n_of(d))]
    for lag, f in ((0.0, 118), (0.37 * bound, 132)):
        t = lag
        while t < d - 0.1:
            for k, step in enumerate((0, 0.055, 0.17, 0.225)):
                pad = mix(thud(0.09, f * 1.4, f * 0.7, 0.022) * 0.8, bp(pink(r, 0.05), 350, 2600) * decay(0.05, 0.010, 0.001) * 1.1)
                out.append(at(pad * r.uniform(0.6, 1.0) * near, t + step))
            t += bound
    return mix(*out)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = r.uniform(0.95, 1.06)
    return room(r, mix(coils(r, 0.05, 5, 600 * f, 2400 * f) * 0.25, at(string(r, 104 * f, 0.4), 0.03), at(crack(r, 0.55), 0.03) * 0.45, at(arrow(r, 0.24, 3400 * f, 1300 * f), 0.035) * 0.5), "deck", 0.2)


@sound(ID + "passive", "soft", 2)
def steady_aim(r):
    # The third round: new moon, half moon, full moon, under a deeper string.
    return room(r, mix(string(r, 82.4, 0.6, 0.9), at(chimes(r, [880.0, 1174.7, 1760.0], 0.07), 0.02) * 0.55, at(arrow(r, 0.3, 3800, 1500), 0.02) * 0.4), "deck")


@sound(ID + "q")
def longshot(r):
    # Loosed at 0.05 s: the whole bow lets go, and the arrow whistles off down the lane.
    loose = mix(string(r, 73.4, 0.95, 1.0) * 1.2, string(r, 110.0, 0.6, 0.8) * 0.5, crack(r, 1.1) * 0.7)
    return room(r, mix(draw(r, 0.05) * 0.4, coils(r, 0.06, 6) * 0.2, at(loose, 0.05), at(arrow(r, 0.85, 4200, 1100), 0.06) * 0.9, at(chimes(r, [1760.0, 2349.3], 0.06, 0.6), 0.09) * 0.22), "hangar", 0.24)


@sound(ID + "q_impact", "hit", 2)
def longshot_hit(r):
    return room(r, mix(smack(r, 0.06, 900, 9000, 0.008), strike(r, "wood", 240, 0.2, 0.9, 1.0) * 0.9, thud(0.3, 170, 55, 0.08) * 1.1, strike(r, "glass", 1174.7 * r.uniform(0.98, 1.02), 0.6, 0.8, 0.5) * 0.45, at(shards(r, 0.35, mat="glass"), 0.02) * 0.4), "deck")


@sound(ID + "w")
def flower(r):
    # Tossed, it lands at 0.04 s; the petals unfold and the notes climb until it blooms (1.1 s).
    toss = mix(cloth(r, 0.12, 0.4) * 0.3, at(thud(0.10, 210, 110, 0.025), 0.04) * 0.2)
    open_ = petals(r, 0.95, [(0, 0.15), (0.3, 0.5), (0.95, 1.0)])
    notes, t, k = [], 0.16, 0
    while t < 1.06:
        f = [587.3, 659.3, 880.0, 987.8, 1174.7, 1318.5, 1760.0, 1975.5][min(k, 7)]
        notes.append(at(strike(r, "glass", f, 0.45, 0.4, 0.4, 0.004), t) * (0.4 + 0.07 * k))
        t += max(0.055, 0.21 * (1.1 - t))
        k += 1
    light = swell(r, 1.05, [293.7, 440.0], [(0, 0), (0.95, 0.8), (1.05, 0)], 1500) * 0.35
    return room(r, mix(toss, at(open_, 0.1) * 0.8, mix(*notes) * 0.8, light), "deck", 0.22)


@sound(ID + "w_land", "land")
def bloom(r):
    burst_ = mix(smack(r, 0.08, 500, 8000, 0.012), burst(r, 0.8, 150, 46, 0.16), whoosh(r, 0.45, 500, 2600, 0.15) * 0.8)
    return room(r, mix(burst_, chimes(r, [587.3, 880.0, 1174.7, 1760.0], 0.012, 0.9) * 0.6, at(petals(r, 0.8, [(0, 1), (0.8, 0)]), 0.04) * 1.0, at(shards(r, 0.6, f0=2200, mat="glass"), 0.03) * 0.4), "deck", 0.24)


@sound(ID + "e")
def hounds(r):
    # She plucks the string three times, and the two hounds answer and run.
    def bay(f, d):
        """A hound's far-off cry: a voice that leaps up and falls away."""
        n = n_of(d)
        curve = np.interp(np.arange(n) / n, [0, 0.14, 0.45, 1], [f * 0.72, f * 1.12, f, f * 0.70]) * (1 + 0.012 * np.sin(2 * np.pi * 6.3 * tt(d)))
        v = tone(curve, shape="saw")
        x = mix(bp(v, 420, 900), bp(v, 1050, 1700) * 0.7) + bp(white(r, d), 900, 2600) * 0.10
        return x * bell(d, 0.28, 1.3)
    plucks = mix(*[at(string(r, f, 0.35, 0.8), t) * a for t, f, a in ((0, 110.0, 0.9), (0.10, 130.8, 0.8), (0.20, 146.8, 0.9))])
    run = cut(paws(r, 1.05), 1.05) * line(1.05, (0, 0.2), (0.3, 1), (0.7, 0.8), (1.05, 0))
    return room(r, mix(cloth(r, 0.12, 0.6) * 0.4, plucks, at(run, 0.22) * 1.1, at(bay(466.2, 0.55), 0.14) * 0.55, at(bay(554.4, 0.6), 0.36) * 0.42), "hangar", 0.26)


@sound(ID + "r", "ult")
def moonshot(r):
    # The horn is already sounding far off as she lets go at 0.1 s: G, then up to D.
    call = room(r, horn(r, [(0, 196.0), (0.34, 293.7)], 1.9, 0.9), "cave", 0.75)
    loose = mix(string(r, 55.0, 1.4, 1.0) * 1.2, string(r, 82.4, 0.9, 0.9) * 0.6, crack(r, 1.7) * 0.8, burst(r, 1.1, 125, 36, 0.26) * 0.8)
    beam = mix(arrow(r, 1.3, 5200, 800) * 0.9, swell(r, 1.3, [293.7, 440.0, 587.3], [(0, 0), (0.05, 1), (1.3, 0)], 2400) * 0.45)
    return room(r, mix(draw(r, 0.1, 110) * 0.6, call * 0.17, at(loose, 0.1), at(beam, 0.1), at(chimes(r, MOON, 0.05, 1.0), 0.14) * 0.3), "hangar", 0.24)


@sound(ID + "r_impact", "hit", 2)
def moonshot_hit(r):
    return room(r, mix(smack(r, 0.09, 600, 9000, 0.014), burst(r, 0.6, 150, 44, 0.13), strike(r, "bell", 293.7, 0.9, 0.7, 0.35) * 0.55, chimes(r, [880.0, 1318.5], 0.02, 0.7) * 0.4, at(shards(r, 0.5, mat="glass"), 0.02) * 0.45), "deck")


@sound(ID + "fall", "land")
def moonset(r):
    # She goes to a knee, the bow comes to rest at 1.1 s, and the moon goes down behind her.
    knee = mix(cloth(r, 0.35, 0.8), thud(0.3, 120, 55, 0.08) * 0.8, strike(r, "plate", 360, 0.25, 0.4, 0.3) * 0.3)
    bow = mix(strike(r, "iron", 175, 0.8, 0.6, 0.5) * 0.6, string(r, 61.7, 0.8, 0.4) * 0.6)
    down = chimes(r, [1174.7, 880.0, 587.3, 440.0], 0.30, 1.1)
    last = room(r, horn(r, [(0, 220.0), (0.42, 146.8)], 1.5, 0.75), "cave", 0.75)
    return room(r, mix(down * 0.5, last * 0.45, at(knee, 0.55), at(bow, 1.1)), "hangar", 0.26)
