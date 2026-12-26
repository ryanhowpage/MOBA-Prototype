"""Storm Drummer (Coil's Deep Space skin): seven festival drums in a ring, each
with its own note, and the storm that answers them. Every ability is a phrase
that grows louder to its last hit."""
from build import sound
from studio import *
from studio import cut as trim

ID = "skins/coil_storm_drummer_"
## The seven drums, big to small.
DRUMS = [73.4, 87.3, 98.0, 110.0, 130.8, 146.8, 174.6]


def taiko(r, f, d=0.7, hard=0.6):
    """A thick skin over a hollow log: the note drops as the skin slackens, the
    log hums under it and the stick claps on top."""
    n = n_of(d)
    f_ = f * (1 + 0.55 * np.exp(-tt(d) / 0.018))
    skin = tone(f_) * decay(d, 0.16 * (110 / f) ** 0.5, 0.0015) + tone(f_ * 1.59) * decay(d, 0.08, 0.001) * 0.6 + tone(f_ * 2.14) * decay(d, 0.06, 0.001) * 0.5 + tone(f_ * 3.5) * decay(d, 0.045, 0.001) * 0.4
    clap = mix(smack(r, 0.05, 350, 3800, 0.009) * (0.8 + hard), strike(r, "wood", f * 4.1, 0.14, hard, 1.0) * 0.6)
    return ease_out(mix(drive(skin * 1.2, 1.3), clap))[:n]


def rim(r, f=820):
    """Stick on the wooden rim."""
    return mix(strike(r, "wood", f * r.uniform(0.96, 1.05), 0.1, 0.9, 0.7), smack(r, 0.02, 900, 7000, 0.003) * 0.4)


def roll(r, d, f, a=9, b=24, amp=None):
    """One long roll: strokes left and right, faster and louder."""
    out, t, i = [], 0.0, 0
    amp = amp or [(0, 0.25), (d, 1)]
    while t < d - 0.02:
        k = float(np.interp(t, [p[0] for p in amp], [p[1] for p in amp]))
        out.append(at(taiko(r, f * (1 if i % 2 else 1.03), 0.3, 0.4 + 0.4 * k) * k, t))
        t += 1 / float(np.interp(t, [0, d], [a, b])) * r.uniform(0.95, 1.05)
        i += 1
    return mix(*out)


def lightning(r, d=0.3, size=1.0):
    """The bolt itself: a few tearing cracks."""
    return mix(*[at(bp(white(r, 0.09), 700 / size, 10000 - 1300 * i, 1) * decay(0.09, 0.018 * size, 0.0002) * 3.0, d * 0.22 * i * r.uniform(0.7, 1.2)) * (1 - 0.18 * i) for i in range(4)])


def thunder(r, d=1.2, size=1.0):
    return drive(lp(pink(r, d), 420 / size, 2) * slow(r, d, 8, 0.15, 1.0) * 3.2 + bp(pink(r, d), 280, 1200) * slow(r, d, 15, 0, 1) * 0.6, 1.5) * decay(d, d * 0.3, 0.02)


@sound(ID + "attack", "attack", 3)
def attack(r):
    f = float(r.choice(DRUMS[3:6]))
    return trim(room(r, mix(whoosh(r, 0.12, 200, 900, 0.7) * 0.4, at(taiko(r, f, 0.45, 0.8), 0.03), at(lightning(r, 0.12, 0.7), 0.035) * 0.4), "deck"), 0.5, 0.25)


@sound(ID + "q")
def spin(r):
    # One whirl with both sticks out: four drums down the ring, the last the loudest.
    run = mix(*[at(taiko(r, f, 0.5, 0.7) * a, t) for f, t, a in ((174.6, 0.0, 0.5), (146.8, 0.08, 0.62), (130.8, 0.15, 0.78), (87.3, 0.22, 1.2))])
    return trim(room(r, mix(run, whoosh(r, 0.42, 160, 1100, 0.45, 0.9, 0.6) * 0.8, at(lightning(r, 0.25), 0.22) * 0.55, at(thunder(r, 0.6), 0.24) * 0.4), "deck"), 0.8, 0.25)


@sound(ID + "w")
def slam_up(r):
    # Both sticks go up on a short roll that breaks off as they fall (0.25 s).
    return trim(room(r, mix(rim(r) * 0.6, roll(r, 0.25, 130.8, 16, 34, [(0, 0.3), (0.25, 1)]), whoosh(r, 0.27, 260, 1500, 0.85) * 0.5, arc(r, 0.25, 0.6, [(0, 0.1), (0.24, 1), (0.25, 0)]) * 0.4), "deck"), 0.5, 0.25)


@sound(ID + "w_land", "land")
def slam(r):
    # DON: the biggest drum, two sticks at once, and the bolts it calls.
    return trim(room(r, mix(taiko(r, 73.4, 1.1, 1.0) * 1.3, at(taiko(r, 110.0, 0.7, 0.9), 0.006) * 0.7, lightning(r, 0.3, 1.4) * 0.8, at(thunder(r, 1.1), 0.05) * 0.8), "hangar", 0.18), 1.35, 0.25)


@sound(ID + "e")
def charged_fist(r):
    # A roll climbs three drums, the rim calls twice, and the stick stays charged.
    climb = mix(*[at(roll(r, 0.15, f, 18, 26, [(0, a), (0.15, a + 0.15)]), t) for f, t, a in ((98.0, 0.0, 0.3), (130.8, 0.14, 0.5), (174.6, 0.28, 0.7))])
    done = mix(taiko(r, 146.8, 0.5, 1.0) * 1.1, lightning(r, 0.2, 0.8) * 0.45, arc(r, 0.45, 0.7) * 0.4)
    return trim(room(r, mix(climb, at(done, 0.45), at(rim(r), 0.60) * 0.5, at(rim(r, 980), 0.68) * 0.4), "deck"), 0.95, 0.25)


@sound(ID + "r", "ult")
def collapse(r):
    # A breath (0.12 s), then the whole ring of drums goes round and the sky falls in on the last.
    ring = mix(*[at(taiko(r, f, 0.6, 0.7) * (0.45 + 0.10 * i), 0.15 + 0.055 * i) for i, f in enumerate(reversed(DRUMS))])
    last = mix(taiko(r, 73.4, 1.4, 1.0) * 1.5, taiko(r, 55.0, 1.4, 0.6) * 0.8, lightning(r, 0.4, 1.6), thunder(r, 1.6, 1.2) * 1.2, at(lightning(r, 0.3, 1.0), 0.28) * 0.5)
    return trim(room(r, mix(taiko(r, 73.4, 0.6, 0.9) * 1.0, suck(r, 0.12, 200, 1500, 1.0) * 0.8, at(boom(r, 0.6, 98, 34, 0.16), 0.12) * 0.8, ring, at(last, 0.56)), "hangar", 0.2), 2.0, 0.25)


@sound(ID + "passive_chain_shock", "soft")
def shock(r):
    return trim(room(r, mix(taiko(r, 174.6, 0.3, 0.9), lightning(r, 0.14, 0.7) * 0.7, at(arc(r, 0.25, 0.6), 0.03) * 0.4), "deck"), 0.4, 0.25)


@sound(ID + "fall", "land")
def fall(r):
    # He sits down hard (0.5 s) and the drums drop one by one, each with its own note; the last rolls round him.
    sits = mix(thud(0.4, 125, 46, 0.11) * 1.3, cloth(r, 0.3, 0.8), smack(r, 0.05, 300, 3000, 0.012) * 0.5)
    drops, t = [], 0.55
    for i, f in enumerate((174.6, 146.8, 130.8, 110.0, 98.0, 87.3)):
        drops.append(at(mix(taiko(r, f, 0.55, 0.6), rim(r, 520 + 40 * i) * 0.4), t) * (0.75 - 0.03 * i))
        t += 0.115 + r.uniform(-0.012, 0.012)
    rolls = mix(*[at(taiko(r, 73.4, 0.4, 0.2) * (0.55 - 0.07 * i), t + 0.05 + 0.15 * i + 0.02 * i * i) for i in range(5)])
    return trim(room(r, mix(at(sits, 0.5), *drops, rolls, thunder(r, 0.9) * 0.35), "deck", 0.2), 2.1, 0.25)


@sound(ID + "death")
def ends(r):
    # One stroke with nobody holding the stick, and thunder walking away.
    return trim(room(r, mix(taiko(r, 73.4, 1.0, 0.4), at(taiko(r, 73.4, 0.8, 0.2), 0.42) * 0.4, at(thunder(r, 1.5, 1.4), 0.1) * 0.7), "hangar", 0.28), 1.4, 0.25)
