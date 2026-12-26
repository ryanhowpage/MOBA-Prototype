"""Spiral Arm (Quasar's Deep Space skin): a slow choir a very long way off, and
stars like struck glass. Each charge of Feed sings one step higher."""
from build import sound
from kits.quasar import jet
from studio import *

ID = "skins/quasar_spiral_arm_"
## Where a voice rings, for three vowels.
VOWEL = {"ah": ((720, 1.0), (1180, 0.75), (2650, 0.35), (3400, 0.18)),
         "oh": ((480, 1.0), (850, 0.55), (2500, 0.18), (3200, 0.08)),
         "oo": ((330, 1.0), (720, 0.32), (2300, 0.08), (3100, 0.04))}
STARS = [1174.7, 1318.5, 1760.0, 2349.3, 2637.0]


def choir(r, notes, d, vowel="ah", amp=None, bend=None, voices=5):
    """`voices` singers on each note, none quite together or in tune. `bend`
    is a curve of ratios that all of them follow."""
    n = n_of(d)
    x = np.zeros(n)
    for f in notes:
        f = min(float(f), 1400.0)
        for _ in range(voices):
            vib = 1 + 0.006 * np.sin(2 * math.pi * r.uniform(4.6, 5.8) * tt(d) + r.uniform(0, 6)) * np.clip(tt(d) / 0.35, 0, 1)
            g = np.full(n, f * r.uniform(0.994, 1.006)) * vib * slow(r, d, 3, 0.996, 1.004)
            x += tone(g if bend is None else g * bend, shape="saw", ph=r.uniform(0, 6)) * slow(r, d, 4, 0.6, 1.0) * r.uniform(0.7, 1.0)
    x = x / (len(notes) * voices) ** 0.5 + white(r, d) * 0.18
    y = sum(bp(x, c * 0.86, c * 1.16, 1) * a for c, a in VOWEL[vowel])
    return y * (line(d, *amp) if amp else bell(d, 0.4, 1.0)) * 1.3


def star(r, f, d=0.7, ring=0.35):
    """One star: a clean struck note with a glint on top."""
    return mix(strike(r, "glass", f, d, 0.35, ring, 0.003), ease_out(tone(np.full(n_of(d), f)) * decay(d, 0.16, 0.003)) * 0.4)


def river(r, d, rate=46, amp=None):
    """A great many small stars going by."""
    def one(q):
        f = float(q.choice(STARS)) * float(q.choice([1, 1, 2]))
        w = 0.16
        return tone(np.full(n_of(w), f)) * decay(w, 0.03, 0.002) * 0.7
    return mix(scatter(r, d, rate, one, amp, 0.5) * 0.6, bp(white(r, d), 3500, 9500) * slow(r, d, 24, 0.2, 1.0) * line(d, *(amp or [(0, 1), (d, 0)])) * 0.28)


def turn(r, d, amp=None):
    """The galaxy wheeling round: one slow heavy breath to each arm."""
    t = tt(d)
    return sweep_filter(pink(r, d), 300 + 420 * (0.5 + 0.5 * np.sin(2 * math.pi * 1.9 * t)), 1.3) * (line(d, *amp) if amp else bell(d, 0.4, 1.0)) * 1.5


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = float(r.choice([880.0, 987.8, 1174.7]))
    return room(r, mix(star(r, f, 0.35, 0.16), jet(r, 0.16, glide(0.16, 540, 300), [(0, 0.8), (0.05, 0.5), (0.16, 0)], 0.7) * 0.6, choir(r, [f / 2], 0.3, "ah", [(0, 0), (0.03, 1), (0.3, 0)]) * 0.5, thud(0.13, 190, 85, 0.035) * 0.8), "tight")


@sound(ID + "q")
def pulse(r):
    # The voices rise together for 0.3 s and the river of stars is let go.
    d = 0.85
    rise = choir(r, [293.7, 440.0], 0.34, "ah", [(0, 0.15), (0.3, 1), (0.34, 0)], glide(0.34, 0.75, 1.0))
    shot = mix(jet(r, 0.5, glide(0.5, 392, 160, 0.6), [(0, 1), (0.12, 0.7), (0.5, 0)], 0.7) * 0.9, burst(r, 0.55, 150, 48, 0.13) * 0.9, smack(r, 0.05, 900, 8000, 0.009) * 0.8,
               choir(r, [587.3, 880.0], d, "ah", [(0, 1), (0.2, 0.7), (d, 0)]) * 0.8, river(r, d, [(0, 90), (d, 12)], [(0, 1), (d, 0.1)]))
    return room(r, mix(rise, suck(r, 0.3, 300, 3400, 2.0) * 0.6, at(shot, 0.29)), "deck", 0.22)


@sound(ID + "q_impact", "hit", 2)
def pulse_hit(r):
    return room(r, mix(smack(r, 0.05, 700, 8000, 0.009), thud(0.25, 170, 56, 0.07) * 1.1, star(r, float(r.choice([1174.7, 1318.5])), 0.5, 0.25) * 0.7, at(river(r, 0.35, [(0, 90), (0.35, 10)]), 0.01) * 1.1), "deck")


@sound(ID + "w")
def lensing(r):
    # The choir is heard through the ring, and the ring bends it.
    d = 1.35
    t = tt(d)
    bend = 2 ** (0.30 * np.sin(2 * math.pi * 1.35 * t) * np.exp(-t / 0.75))
    held = choir(r, [293.7, 440.0, 587.3], d, "oh", [(0, 0), (0.07, 1), (0.6, 0.6), (d, 0)], bend)
    ring = mix(*[at(star(r, f, 1.0, 0.55), 0.06 * i) * 0.8 for i, f in enumerate((587.3, 880.0, 1174.7))])
    return room(r, mix(held * 1.1, ring * 0.7, turn(r, d, [(0, 0), (0.12, 1), (0.6, 0.4), (d, 0)]) * 0.7), "cave", 0.22)


@sound(ID + "e")
def recoil(r):
    # A fold in the sky: the voices run backward into it and stop, and she is somewhere else.
    d = 0.17
    fold = choir(r, [440.0, 659.3], d, "ah", [(0, 0.35), (0.15, 1), (d, 0)], glide(d, 0.8, 1.5))
    out = mix(choir(r, [659.3, 880.0], 0.7, "oh", [(0, 0), (0.04, 1), (0.7, 0)]) * 0.7, river(r, 0.5, 50) * 0.9, whoosh(r, 0.35, 400, 2300, 0.15, 1.1, 0.5) * 0.8)
    return room(r, mix(fold * 1.2, suck(r, d, 300, 5000, 1.2) * 0.8, at(out, 0.16)), "deck", 0.2)


@sound(ID + "e_land", "land")
def recoil_burst(r):
    # The old spot shuts to a point.
    return room(r, mix(smack(r, 0.07, 500, 8000, 0.012), burst(r, 0.75, 145, 42, 0.17), star(r, 440.0, 0.8, 0.5) * 0.6, tone(glide(0.3, 1800, 160, 0.6)) * decay(0.3, 0.07, 0.001) * 0.6, at(river(r, 0.6, [(0, 110), (0.6, 8)]), 0.01) * 1.1), "deck")


@sound(ID + "r", "ult")
def quasar(r):
    # The galaxy tips over for 0.4 s; then the whole choir, three seconds, on one open chord.
    d = 3.0
    lead = mix(turn(r, 0.5, [(0, 0.4), (0.4, 1), (0.5, 0)]), choir(r, [146.8, 220.0], 0.44, "oo", [(0, 0.3), (0.4, 1), (0.44, 0)], glide(0.44, 0.67, 1.0)) * 1.0, suck(r, 0.4, 150, 3000, 2.0) * 1.0)
    amp = [(0, 0), (0.05, 1), (2.3, 0.85), (2.75, 0.55), (d, 0)]
    voices = mix(choir(r, [146.8, 293.7, 440.0], d, "ah", amp) * 1.1, choir(r, [587.3, 740.0, 880.0], d, "ah", [(0, 0), (0.5, 0.3), (1.6, 1), (2.6, 0.7), (d, 0)]) * 0.7)
    beam = jet(r, d, line(d, (0, 147), (2.6, 147), (d, 74)), amp, 0.7) * 0.42
    lit = mix(burst(r, 1.0, 120, 34, 0.26) * 1.2, smack(r, 0.07, 500, 8500, 0.013), star(r, 587.3, 1.2, 0.6) * 0.6)
    return room(r, mix(lead, at(mix(lit, voices, beam, river(r, d, 60, amp) * 0.9), 0.38)), "hangar", 0.2)


@sound(ID + "passive_feed_core", "soft")
def feed(r):
    # One charge: a low voice and a star. The game plays the second a fourth higher.
    return room(r, mix(choir(r, [220.0, 440.0], 0.75, "oo", [(0, 0), (0.06, 1), (0.3, 0.7), (0.75, 0)]), star(r, 880.0, 0.6, 0.25) * 0.45), "cave", 0.18)


@sound(ID + "passive_core_full", "soft")
def core_full(r):
    # The third charge: the voices open into the chord above.
    return room(r, mix(choir(r, [392.0, 587.3, 784.0], 1.15, "ah", [(0, 0), (0.06, 1), (0.5, 0.7), (1.15, 0)]), *[at(star(r, f, 0.7, 0.3), 0.06 * i) * 0.5 for i, f in enumerate((1174.7, 1568.0, 2349.3))]), "cave", 0.2)


@sound(ID + "passive_core_spent", "soft")
def core_spent(r):
    return room(r, mix(choir(r, [587.3, 784.0], 0.5, "ah", [(0, 1), (0.12, 0.7), (0.5, 0)], glide(0.5, 1.0, 0.5)) * 0.9, thud(0.2, 180, 70, 0.05), river(r, 0.35, 60) * 0.8), "deck")


@sound(ID + "loop", "loop", 1, True)
def far_choir(r):
    # Two notes held by people who never seem to breathe, and the galaxy going round.
    d = 6.6
    a = 0.5 - 0.5 * np.cos(2 * math.pi * tt(d) / 6.0)
    hold = [(0, 1), (d, 1)]
    return mix(choir(r, [146.8, 220.0], d, "oo", hold) * (0.6 + 0.4 * a), choir(r, [293.7], d, "oo", hold) * (1 - a) * 0.6, sweep_filter(pink(r, d), 420 + 160 * np.sin(2 * math.pi * tt(d) / 3.0), 1.4) * 0.25)


@sound(ID + "fall", "land")
def fall(r):
    # Her stars go out one at a time, each taking a voice with it. She kneels at 0.5 s and folds at 1.1 s; the crown goes last.
    out = []
    for i, (f, end) in enumerate(((880.0, 0.25), (587.3, 0.55), (440.0, 0.85), (293.7, 1.25))):
        d = end + 0.12
        out.append(choir(r, [f], d, "oh", [(0, 0.8), (end, 0.8), (d, 0)]) * 0.55)
        out.append(at(star(r, f * 2, 0.5, 0.2), end) * 0.4)
    knee = mix(thud(0.25, 125, 55, 0.07), cloth(r, 0.3))
    fold = mix(thud(0.4, 120, 42, 0.1) * 1.3, cloth(r, 0.35, 1.4), strike(r, "steel", 660, 0.4, 0.6, 0.2) * 0.4)
    crown = mix(star(r, 1174.7, 1.0, 0.5), strike(r, "bell", 1174.7, 0.9, 0.5, 0.3) * 0.5)
    return room(r, mix(*out, at(knee, 0.5) * 0.8, at(fold, 1.1), at(crown, 1.5) * 0.7), "cave", 0.22)
