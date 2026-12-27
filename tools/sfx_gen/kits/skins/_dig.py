"""Old bones and frogs, for Bone Shark, Bone Digger and Swamp Thing. Helpers
only: it makes no files of its own."""
from kits.cadence import string
from kits._creatures import throat
from studio import *

__all__ = ["bone", "rattle", "clack", "creak", "dust", "roar", "croak", "peep", "banjo", "mud"]


def bone(r, f=900.0, d=0.12, hollow=1.0):
    """One dry bone knocked: a woody click with a hollow note inside it."""
    f = f * r.uniform(0.95, 1.06)
    tube = ease_out(tone(np.full(n_of(d), f)) * decay(d, 0.022 * hollow, 0.0008), 0.3) * 0.7
    return mix(strike(r, "wood", f * 1.48, d, 0.85, 1.0), tube, smack(r, 0.02, 1200, 7000, 0.003) * 0.35)


def rattle(r, d, rate=26, f=950.0, amp=None):
    """Many of them against each other."""
    return scatter(r, d, rate, lambda q: bone(q, f * q.uniform(0.55, 1.9), 0.08, 0.8), amp or [(0, 1), (d, 0.35)], 0.5) * 0.75


def clack(r, size=1.0, d=0.35):
    """A big old jaw shutting: bone on bone, and the teeth just behind."""
    teeth = mix(*[at(bone(r, r.uniform(1300, 2300) / size ** 0.4, 0.07, 0.6), r.uniform(0.0, 0.022)) for _ in range(6)]) * 0.4
    return mix(bone(r, 430 / size, d, 2.0) * 1.1, bone(r, 690 / size, d * 0.7, 1.6) * 0.8, teeth, thud(0.2, 175 / size, 60, 0.05) * 0.9, smack(r, 0.04, 500, 5000, 0.008) * 0.6)


def creak(r, d, a=60, b=95, amp=None):
    """Dry joints taking weight."""
    return groan(r, d, glide(d, a, b), 0.9, amp or [(0, 0), (d * 0.3, 1), (d, 0)], (420, 860, 1500))


def dust(r, d, amp=None, f=1500):
    """Sand running off something."""
    x = bp(pink(r, d), f * 0.5, f * 2.6) * slow(r, d, 24, 0.35, 1.0) * 1.3
    return x * (line(d, *amp) if amp else bell(d, 0.25, 1.0))


def roar(r, d, f=70.0, amp=None, far=0.0):
    """Something that died a very long time ago. `far` 0 to 1 puts it away."""
    amp = amp or [(0, 0), (d * 0.12, 1), (d * 0.55, 0.8), (d, 0)]
    g = line(d, (0, f * 0.75), (d * 0.25, f * 1.35), (d * 0.6, f * 1.15), (d, f * 0.7))
    x = mix(throat(r, d, g, [(330, 760, 1.0), (900, 1450, 0.7), (2100, 2500, 0.25)], 0.95, 0.8, amp), throat(r, d, g * 1.51, [(420, 900, 1.0), (1200, 1700, 0.5)], 0.9, 0.5, amp) * 0.5)
    return lp(x, 2600 - 1900 * far) * (1 + far * 0.5)


def croak(r, f=105.0, d=0.24, up=1.25):
    """A bullfrog: a slack string of pulses through a full throat pouch."""
    pulses = np.maximum(0, tone(np.full(n_of(d), 41.0) * slow(r, d, 8, 0.94, 1.06))) ** 1.5
    note = tone(glide(d, f, f * up), shape="saw")
    x = bp(note, 260, 640, 1) * 1.4 + bp(note, 900, 1500, 1) * 0.8
    return drive(x * (0.35 + 0.65 * pulses), 1.8) * bell(d, 0.4, 0.7) * 0.8


def peep(r, f=2300.0, d=0.06):
    """A small frog, somewhere in the reeds."""
    return tone(glide(d, f, f * 1.18)) * bell(d, 0.5, 1.2) * 0.35


def banjo(r, notes, gap=0.085, d=0.5):
    """A few notes on a banjo: a bright string on a skin drum that dies fast."""
    def pluck(f):
        head = strike(r, "wood", f * 0.98, 0.09, 0.8, 1.4) * 0.4
        return mix(string(r, f, d, 0.95) * decay(d, 0.16, 0.001), hp(string(r, f * 2.0, d * 0.6, 0.95) * decay(d * 0.6, 0.07, 0.001), 700) * 0.4, head, smack(r, 0.012, 1500, 7000, 0.002) * 0.25)
    return mix(*[at(pluck(f) * (1.0 if i % 2 == 0 else 0.8), gap * i) for i, f in enumerate(notes)])


def mud(r, d=0.3, size=1.0):
    """A boot out of mud: a wet pull that lets go."""
    pull = sweep_filter(pink(r, d), glide(d, 260 / size, 1500 / size, 1.4), 2.6) * line(d, (0, 0.2), (d * 0.7, 1), (d, 0)) * slow(r, d, 30, 0.3, 1.0) * 2.6
    pop = tone(glide(0.07, 190 / size, 520 / size)) * decay(0.07, 0.022, 0.003)
    return mix(pull, at(pop, d * 0.72) * 0.9, thud(0.2, 130 / size, 58, 0.05) * 0.5)
