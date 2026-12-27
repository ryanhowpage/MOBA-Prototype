"""What Lily Of The Valley and Thousand Lanterns share: small glass bells,
bells over water, a temple bell, rain, leaves and paper. Helpers only: it
makes no files of its own."""
from kits.skins._sea import bloop, wash
from studio import *


def glass_bell(r, f=2093.0, d=0.55, ring=0.16):
    """A flower's bell: thin glass touched by a drop."""
    return mix(strike(r, "glass", f, d, 0.3, ring, 0.003), ease_out(tone(np.full(n_of(d), f)) * decay(d, d * 0.22, 0.002), 0.3) * 0.3)


def tinkle(r, notes, gap=0.05, d=0.5, fade=0.08):
    return mix(*[at(glass_bell(r, f, d), gap * i + r.uniform(0, 0.006)) * (1 - fade * i) for i, f in enumerate(notes)])


def deep_flower(r, f=261.6, d=1.4, ring=0.5):
    """The great blossom rung once: round and soft, all petal and no metal."""
    # Struck glass with no edge on it, over a warm pair of low notes.
    warm = (tone(np.full(n_of(d), f)) + 0.55 * tone(np.full(n_of(d), f * 2.005), ph=1.0) + 0.22 * tone(np.full(n_of(d), f * 3.01))) * decay(d, d * 0.26 * (0.7 + 0.6 * ring), 0.006)
    return mix(ease_out(warm, 0.4) * 0.75, strike(r, "glass", f * 2, d, 0.1, ring, 0.003) * 0.5, thud(0.2, f * 0.6, f * 0.3, 0.05) * 0.4)


def rain(r, d, rate=60, amp=None):
    """Rain on broad leaves: soft pats, a few round drops."""
    def pat(q):
        k = 0.03
        return bp(white(q, k), q.uniform(500, 1100), q.uniform(2200, 5200)) * decay(k, 0.006, 0.0006) * 1.5
    few = [(t, v * 0.14) for t, v in rate] if isinstance(rate, list) else rate * 0.14
    drops = scatter(r, d, few, lambda q: bloop(q, q.uniform(800, 1500), 0.05, 0.6) * 0.5, amp, 0.5)
    return mix(scatter(r, d, rate, pat, amp, 0.6), drops, bp(pink(r, d), 900, 3600) * 0.22 * (line(d, *amp) if amp else bell(d, 0.4, 1.0)))


def leaf(r, d=0.35, a=1.0):
    """Broad leaves unfolding or folding: a dry slide with a give in it."""
    return mix(bp(pink(r, d), 320, 1700) * slow(r, d, 24, 0.3, 1.0) * bell(d, 0.4, 1.2) * 2.0, cloth(r, d * 0.8, 0.5) * 0.4) * a


def water_bell(r, f=523.3, d=1.1, ring=0.45):
    """A bell heard across a river: the stroke is soft and the note leans as it comes over."""
    lean = 1 + 0.006 * np.sin(2 * math.pi * 3.2 * tt(d))
    return mix(lp(strike(r, "bell", f, d, 0.2, ring, 0.002), 3600), ease_out(tone(f * lean) * decay(d, d * 0.26, 0.004), 0.3) * 0.35)


def temple(r, f=98.0, d=2.0, a=1.0):
    """A temple bell as tall as a person, struck with a hanging log."""
    beat = 0.8 + 0.2 * np.sin(2 * math.pi * 2.1 * tt(d))
    ring = strike(r, "bell", f * 2, d, 0.28, 0.9, 0.002) * beat
    return mix(ring, strike(r, "bell", f * 3, d * 0.7, 0.2, 0.4, 0.002) * 0.35, strike(r, "wood", 170, 0.14, 0.4, 0.9) * 0.5, thud(0.4, 120, f / 2, 0.12) * 0.7) * a


def paper(r, d=0.25, rate=26, a=1.0):
    """Lantern paper: a dry flutter as it fills."""
    def flap(q):
        k = 0.03
        return bp(pink(q, k), 500, 4200) * bell(k, 0.3, 1.5) * 2.4
    return mix(scatter(r, d, rate, flap, None, 0.4), bp(pink(r, d), 450, 2000) * bell(d, 0.4, 1.4) * 0.7) * a


def ripple(r, d=0.5, a=1.0):
    """Still water touched once."""
    return mix(bloop(r, 520, 0.14, 0.5), at(bloop(r, 760, 0.09, 0.6) * 0.5, 0.09), wash(r, d, None, 380, 1200, 0.3) * 0.35) * a
