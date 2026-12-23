"""Maser: a beam you hear before you see it. A cracked crystal between two steel prongs, always in tune."""
from build import sound
from studio import *

# The fork's own note and the five it climbs as a beam stays on one target.
FORK = 440.0
CLIMB = [440.0, 523.3, 587.3, 659.3, 784.0]


def prongs(r, f=FORK, d=1.2, soft=0.004, beat=2.5):
    """A big steel fork set ringing: nearly one pure note, two prongs a hair apart."""
    t = tt(d)
    pure = np.sin(2 * np.pi * f * t) + 0.8 * np.sin(2 * np.pi * (f + beat) * t)
    clang = np.sin(2 * np.pi * f * 6.27 * t) * np.exp(-t / 0.05) * 0.5
    return (pure * decay(d, d * 0.33, soft) * 0.45 + clang * 0.5) * 0.8


def beam(r, d, f=FORK, amp=None, grit=0.5):
    """Microwaves in air: a tight electric whine an octave or two over the fork, with a thin sizzle on it."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, 9, 0.997, 1.003)
    body = lp(tone(f, shape="saw"), 2600) * 0.45 + tone(f * 2.0) * 0.3 + tone(f * 3.01) * 0.12
    flutter = 0.75 + 0.25 * tone(np.full(n_of(d), 31.0))
    sizzle = bp(white(r, d), 3000, 9000) * slow(r, d, 70, 0.1, 1.0) * grit
    return (body * flutter + sizzle) * line(d, *(amp or [(0, 1), (d * 0.3, 0.5), (d, 0)]))


def crystal(r, f=1760.0, d=0.5):
    """The cracked rod answering: bright, with a rattle in it where it broke."""
    return mix(strike(r, "glass", f, d, 0.7, 0.3) * 0.7, at(strike(r, "glass", f * 1.06, d * 0.5, 0.9, 0.12), 0.012) * 0.35)


def crack(r, size=1.0):
    """Air split by a wide beam."""
    return mix(bp(white(r, 0.06), 900, 12000) * decay(0.06, 0.006 * size, 0.0002) * 3.0, smack(r, 0.1, 220, 2600, 0.018 * size), thump(0.3 * size, 210, 55, 0.07 * size) * 1.1)


@sound("attacks/maser", "attack", 3)
def attack(r):
    # A plucked zap: the note is the passive's to sing, so this one stays short and dry.
    return room(r, mix(beam(r, 0.15, glide(0.15, FORK * 2.2, FORK * r.uniform(0.97, 1.03), 0.6), [(0, 1), (0.05, 0.7), (0.15, 0)], 0.8), smack(r, 0.05, 900, 7000, 0.006) * 0.8, thump(0.1, 240, 110, 0.03) * 0.6), "tight")


@sound("attacks/hit_maser", "hit", 2)
def hit(r):
    # Heat soaking into plate: a tick and a short fry.
    fry = bp(white(r, 0.16), 1500, 7500) * slow(r, 0.16, 90, 0.0, 1.0) * decay(0.16, 0.045) * 2.0
    return room(r, mix(strike(r, "plate", 520, 0.16, 0.8, 0.2) * 0.7, fry, thump(0.1, 200, 95, 0.03) * 0.7), "tight")


def _climb(i):
    @sound("champions/maser_passive_phase_%d" % (i + 1), "soft")
    def note(r):
        # One step up the scale per hit; the last one rings with its octave and a fifth.
        f = CLIMB[i]
        top = mix(at(prongs(r, f * 1.5, 0.7), 0.03) * 0.5, at(crystal(r, f * 2, 0.6), 0.02) * 0.7) if i == 4 else crystal(r, f * 4, 0.12) * 0.15
        return room(r, mix(prongs(r, f, 0.35 + 0.1 * i, 0.003), top), "tight")
    return note


for _i in range(5):
    _climb(_i)


@sound("champions/maser_q_charge", -17.0)
def gather(r):
    # 1.25 s: a hum climbing an octave and a half as the prongs fill, then it hangs there, straining.
    d = 1.6
    f = np.concatenate([glide(1.25, FORK * 0.5, FORK * 1.5, 1.2), np.full(n_of(d) - n_of(1.25), FORK * 1.5)])
    hum = beam(r, d, f, [(0, 0.15), (1.25, 1.0), (1.5, 0.9), (d, 0)], 0.35)
    shake = strike(r, "steel", 900, 0.06, 0.6, 0.1)
    rattle = scatter(r, d, [(0, 4), (1.2, 34), (d, 34)], lambda q: strike(q, "steel", q.uniform(1700, 2900), 0.05, 0.9, 0.08), [(0, 0.1), (d, 0.7)], 0.4) * 0.35
    return room(r, mix(shake * 0.5, hum, rattle, at(prongs(r, FORK * 1.5, 0.5), 1.22) * 0.5), "deck")


@sound("champions/maser_q")
def long_pulse(r):
    # Everything in the prongs leaves at once: a crack, a wide falling beam, the fork still ringing behind it.
    wide = beam(r, 0.42, glide(0.42, FORK * 3, FORK * 0.75, 0.7), [(0, 1), (0.1, 0.8), (0.42, 0)], 1.1)
    return room(r, mix(crack(r, 1.3), wide * 1.1, at(prongs(r, FORK * 0.75, 1.0), 0.03) * 0.6, at(crystal(r, 1318, 0.5), 0.05) * 0.4), "hangar", 0.14)


@sound("champions/maser_q_impact", "hit", 2)
def scorched(r):
    fry = bp(white(r, 0.35), 1200, 8000) * slow(r, 0.35, 80, 0.0, 1.0) * decay(0.35, 0.09) * 1.8
    return room(r, mix(crack(r, 0.7) * 0.8, strike(r, "plate", 340, 0.35, 0.8, 0.35) * 0.8, fry), "deck")


@sound("champions/maser_w")
def hold_the_note(r):
    # The grip twists (a detent), the fork is struck, and a chord opens on it and holds.
    twist = mix(strike(r, "steel", 1500, 0.05, 0.9, 0.08), at(strike(r, "steel", 2000, 0.05, 0.9, 0.08), 0.05), cloth(r, 0.18, 0.4) * 0.5)
    chord = swell(r, 1.3, [FORK, FORK * 1.25, FORK * 1.5, FORK * 2], [(0, 0), (0.12, 1), (0.8, 0.7), (1.3, 0)], 2200)
    rings = mix(*[at(prongs(r, FORK * m, 1.0), 0.07 * i) for i, m in enumerate((1, 1.25, 1.5, 2))])
    return room(r, mix(twist * 0.7, at(chord, 0.09) * 1.1, at(rings, 0.1) * 0.55), "deck")


@sound("champions/maser_e")
def kick_pulse(r):
    # Prongs to the floor: a hard bass knock, the deck plates jump, boots leave and land.
    ripple = sweep_filter(pink(r, 0.4), glide(0.4, 1500, 180), 1.4) * decay(0.4, 0.12, 0.004) * 2.2
    leap = whoosh(r, 0.3, 260, 1300, 0.35) * 0.7
    boots = mix(strike(r, "plate", 230, 0.2, 0.4, 0.3), thump(0.16, 130, 60, 0.05)) * 0.55
    return room(r, mix(thump(0.45, 190, 46, 0.12, 2.4) * 1.5, smack(r, 0.06, 400, 5000, 0.009), strike(r, "plate", 150, 0.4, 0.8, 0.5) * 0.7, beam(r, 0.12, FORK * 0.5, None, 0.6) * 0.5, ripple, at(leap, 0.04), at(boots, 0.36)), "deck")


@sound("champions/maser_r", "ult")
def standing_wave(r):
    # Two notes hunt for each other and lock: when they meet, the wave stands still.
    hunt = mix(beam(r, 0.55, glide(0.55, FORK * 0.6, FORK, 0.8), [(0, 0), (0.4, 0.9), (0.55, 0.6)], 0.3), beam(r, 0.55, glide(0.55, FORK * 1.7, FORK * 1.004, 0.8), [(0, 0), (0.4, 0.9), (0.55, 0.6)], 0.3) * 0.8)
    lock = mix(crack(r, 1.0) * 0.8, prongs(r, FORK, 1.6), prongs(r, FORK * 1.5, 1.4) * 0.6, prongs(r, FORK * 0.5, 1.6, 0.01, 1.4) * 0.8, crystal(r, 1760, 0.9) * 0.6)
    return room(r, mix(hunt, at(lock, 0.5), at(thump(0.5, 120, 45, 0.16), 0.5)), "hangar", 0.18)


@sound("champions/maser_r_hum", -18.0)
def held(r):
    # Four seconds on one target: the same note, thicker every second, with a slow stand-still beat in it.
    d = 4.2
    env = [(0, 0), (0.15, 0.35), (1, 0.5), (2, 0.68), (3, 0.85), (4.0, 1.0), (d, 0)]
    low = beam(r, d, FORK * 0.5, env, 0.18)
    mid = beam(r, d, FORK, [(0, 0), (1, 0.3), (4.0, 0.9), (d, 0)], 0.25)
    high = tone(np.full(n_of(d), FORK * 1.5)) * line(d, (0, 0), (2, 0), (4.0, 0.35), (d, 0))
    nodes = 0.7 + 0.3 * tone(np.full(n_of(d), 4.0))
    return room(r, (low + mid * 0.8 + high) * nodes, "deck")


@sound("champions/maser_r_break", "soft")
def lost(r):
    # The lock lets go: the note slides off and the fork is left buzzing.
    return room(r, mix(beam(r, 0.35, glide(0.35, FORK, FORK * 0.42), [(0, 0.9), (0.35, 0)], 0.5), strike(r, "steel", 760, 0.3, 0.7, 0.15) * 0.4), "deck")


@sound("champions/maser_fall", "land")
def fall(r):
    # The note sags and stops, they go over at 0.7 s, and the fork rings once more on the deck at 0.95 s.
    sag = beam(r, 0.7, glide(0.7, FORK, FORK * 0.35, 1.5), [(0, 0.7), (0.5, 0.4), (0.7, 0)], 0.2)
    body = mix(strike(r, "plate", 190, 0.4, 0.5, 0.4), thump(0.35, 125, 48, 0.1), cloth(r, 0.3, 0.6))
    ring = mix(strike(r, "steel", FORK, 1.0, 0.9, 0.5), at(strike(r, "steel", FORK, 0.6, 0.9, 0.3), 0.16) * 0.5, at(strike(r, "steel", FORK, 0.4, 0.9, 0.2), 0.27) * 0.3, crystal(r, 1240, 0.4) * 0.4)
    return room(r, mix(sag, at(body, 0.7), at(ring, 0.95)), "deck")


@sound("champions/maser_attack")
def shot(r):
    # One plain pulse: the snap of the prongs and a short falling beam.
    return room(r, mix(crack(r, 0.45), beam(r, 0.22, glide(0.22, FORK * 2, FORK, 0.7), [(0, 1), (0.05, 0.7), (0.22, 0)], 0.5), at(prongs(r, FORK, 0.4), 0.02) * 0.45), "deck")


@sound("champions/maser_death", "land")
def silence(r):
    # The note breaks into its two halves, which drift apart and go out one after the other.
    d = 1.1
    low = beam(r, d, glide(d, FORK, FORK * 0.4, 1.4), [(0, 0.9), (0.4, 0.5), (d, 0)], 0.35)
    high = beam(r, 0.6, glide(0.6, FORK * 1.5, FORK * 1.7), [(0, 0.7), (0.25, 0.4), (0.6, 0)], 0.15)
    return room(r, mix(crack(r, 0.5) * 0.6, low, high * 0.5, at(crystal(r, 988, 0.5), 0.55) * 0.35), "deck")
