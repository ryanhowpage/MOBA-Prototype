"""Ansible: two entangled particles. Whatever one says the other says too: every note is answered by its twin."""
from build import sound
from studio import *

## Her two particles, violet and pink, a fifth apart.
VIOLET, PINK = 523.3, 784.0


def bead(r, f, d=0.6, bright=1.0):
    """One particle struck: a round, watery ping that shivers as it fades."""
    t = tt(d)
    f = f * r.uniform(0.997, 1.003)
    shiver = 1 + 0.004 * np.sin(2 * math.pi * 11 * t)
    x = tone(np.full(len(t), f) * shiver) + 0.35 * bright * tone(np.full(len(t), f * 2.76)) * np.exp(-t / 0.05) + 0.3 * tone(np.full(len(t), f * 1.004))
    return cut(x * decay(d, d * 0.28, 0.003), d, d / 3) * 0.6


def twin(r, f, d=0.5, gap=0.09, other=None):
    """A bead, and its partner answering from the other side of the room, running backwards into it."""
    g = bead(r, other or f, d * 0.6)[::-1]
    return mix(bead(r, f, d), at(bead(r, other or f, d), gap + d * 0.6) * 0.8, at(g, gap) * 0.55)


def braid(r, d, f=VIOLET, amp=None, turn=7.0):
    """The two strands wound round each other: two tones passing the lead back and forth."""
    t = tt(d)
    s = np.sin(2 * math.pi * turn * t)
    x = tone(f / 2 * (1 + 0.02 * s)) * (0.5 + 0.5 * s) + tone(f * 0.75 * (1 - 0.02 * s)) * (0.5 - 0.5 * s)
    x = x + 0.25 * tone(f * 1.5 * (1 + 0.015 * s)) * (0.5 + 0.5 * s)
    return mix(x * 0.6, bp(white(r, d), 2500, 7500) * (0.5 + 0.5 * s) * 0.12) * (line(d, *amp) if amp else bell(d, 0.35, 1.0))


def relay(r, n=2):
    """The old buoy relays in her chest clicking over."""
    return mix(*[at(mix(strike(r, "plate", 1500 * r.uniform(0.9, 1.1), 0.05, 0.9, 0.1), smack(r, 0.015, 1500, 8000, 0.002) * 0.6), 0.028 * i) for i in range(n)]) * 0.5


@sound("attacks/ansible", "attack", 3)
def attack(r):
    f = r.choice([VIOLET, PINK, 659.3])
    return room(r, mix(relay(r, 1), bead(r, f, 0.35), at(bead(r, f, 0.25), 0.07) * 0.5, thump(0.12, 240, 110, 0.03) * 0.6, whoosh(r, 0.15, 600, 2200, 0.3) * 0.4), "tight")


@sound("attacks/hit_ansible", "hit", 2)
def attack_hit(r):
    return room(r, mix(bead(r, 392, 0.22), thump(0.14, 200, 80, 0.04), smack(r, 0.04, 700, 5000, 0.008) * 0.6), "tight")


@sound("champions/ansible_q")
def ping(r):
    # The dish snaps forward: one clear sonar ping, and its rings opening out behind.
    d = 1.1
    t = tt(d)
    long = (tone(np.full(n_of(d), 1046.5)) + 0.5 * tone(np.full(n_of(d), 1049.5)) + 0.3 * tone(np.full(n_of(d), 523.3))) * np.exp(-t / 0.28) * np.minimum(1, t / 0.004) * 0.6
    return cut(room(r, mix(relay(r), long, whoosh(r, 0.3, 500, 2800, 0.25, 1.6, 0.3) * 0.6, thump(0.14, 260, 120, 0.035) * 0.7), "cave", 0.42), 1.35, 0.6)


@sound("champions/ansible_q_impact", "hit", 2)
def ping_found(r):
    # Found: the ping comes back higher, twice, and locks on.
    return cut(room(r, mix(thump(0.15, 200, 80, 0.04) * 0.9, bead(r, 1046.5, 0.3), at(bead(r, 1396.9, 0.45), 0.09), relay(r, 3) * 0.7), "cave", 0.24), 0.75, 0.35)


@sound("champions/ansible_w")
def split_shield(r):
    # The beads fly apart; two half shells slide in and lock at 0.2 s, one on each of them.
    slide = mix(whoosh(r, 0.24, 400, 1700, 0.85, 1.8, 0.2), whoosh(r, 0.24, 700, 2500, 0.85, 1.8, 0.2) * 0.6)
    lock = mix(strike(r, "glass", VIOLET, 1.0, 0.45, 0.5, 0.004), strike(r, "steel", 330, 0.4, 0.7, 0.35) * 0.4)
    twin_lock = mix(strike(r, "glass", PINK, 0.9, 0.45, 0.5, 0.004), strike(r, "steel", 494, 0.3, 0.7, 0.3) * 0.4)
    return cut(room(r, mix(twin(r, VIOLET, 0.25, 0.0, PINK) * 0.5, slide * 1.0, at(lock, 0.2), at(twin_lock, 0.29) * 0.9, at(braid(r, 0.8, VIOLET), 0.2) * 0.5), "cave", 0.18), 1.45, 0.5)


@sound("champions/ansible_e")
def swap(r):
    # She folds into a point here and unfolds over there: the same sound forwards and backwards.
    here = mix(whoosh(r, 0.3, 300, 3000, 0.9, 1.4, 0.4), tone(glide(0.3, 262, 1568, 1.6)) * line(0.3, (0, 0.1), (0.28, 0.6), (0.3, 0)), braid(r, 0.3, PINK, [(0, 0.2), (0.28, 0.8), (0.3, 0)], 16) * 0.8)
    pop = mix(smack(r, 0.05, 900, 8000, 0.008), thump(0.25, 190, 60, 0.06))
    return room(r, mix(relay(r) * 0.8, here, at(pop, 0.29), at(here[::-1], 0.33) * 0.85, at(bead(r, PINK, 0.5), 0.33) * 0.5), "deck", 0.22)


@sound("champions/ansible_r", "ult")
def quantum_pair(r):
    # Hands clasped overhead, both beads spinning tight until they are one note, then the braid holds.
    up = tone(glide(0.42, 262, VIOLET)) + tone(glide(0.42, 1568, PINK))
    spin = up * line(0.42, (0, 0), (0.4, 0.5), (0.42, 0)) * (0.5 + 0.5 * np.sin(2 * math.pi * np.cumsum(glide(0.42, 7, 34)) / SR))
    joined = mix(*[strike(r, "glass", f, 2.0, 0.4, 0.8, 0.003) * g for f, g in ((VIOLET / 2, 0.8), (VIOLET, 0.9), (PINK, 0.8), (VIOLET * 2, 0.4))])
    hit = mix(boom(r, 0.9, 130, 48, 0.2) * 0.8, joined, braid(r, 1.9, VIOLET, [(0, 0), (0.08, 1), (0.9, 0.7), (1.9, 0)], 4.5) * 1.1)
    return cut(room(r, mix(relay(r, 3), spin * 1.2, whoosh(r, 0.42, 250, 2600, 0.9, 1.3, 0.5) * 0.8, at(hit, 0.41)), "cave", 0.24), 2.9, 0.7)


@sound("champions/ansible_passive_paired", "soft")
def paired(r):
    return cut(room(r, mix(relay(r), twin(r, VIOLET, 0.4, 0.02, PINK)), "cave", 0.2), 0.9, 0.35)


@sound("champions/ansible_fall", "land")
def fall(r):
    # Spun round; the line between the beads goes at 0.45 s, she lands at 1.05 s, and the twin calls once with nobody left to answer.
    snap = mix(smack(r, 0.04, 1200, 9000, 0.006), arc(r, 0.3, 0.4) * 0.5) * 0.45
    return room(r, mix(braid(r, 0.5, VIOLET, [(0, 1), (0.45, 0.6), (0.5, 0)], 12) * 0.6, whoosh(r, 0.5, 200, 900, 0.5) * 0.5, at(snap, 0.45), at(tone(glide(0.6, PINK, 196)) * decay(0.6, 0.25, 0.01), 0.46) * 0.3,
                       at(mix(thump(0.4, 125, 46, 0.11) * 1.8, strike(r, "plate", 260, 0.5, 0.8, 0.5) * 0.9, relay(r, 4)), 1.05), at(bead(r, PINK, 0.6), 1.3) * 0.4), "deck", 0.22)
