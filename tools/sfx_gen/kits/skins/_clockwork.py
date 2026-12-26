"""What the wind-up skins share: ticks, ratchets, keys, springs and loose gears."""
from studio import *


def tick(r, f=2600, a=1.0):
    """One beat of an escapement: a pallet dropping on a brass tooth."""
    return mix(strike(r, "steel", f * r.uniform(0.98, 1.02), 0.05, 0.95, 0.05), strike(r, "plate", f * 0.31, 0.05, 0.8, 0.1) * 0.5, smack(r, 0.012, 1500, 8000, 0.002) * 0.35) * a


def ticks(r, times, f=2600, a=1.0):
    """Tick and tock at the given moments, every other one a third lower."""
    return mix(*[at(tick(r, f * (1.0 if i % 2 == 0 else 0.79)), t) for i, t in enumerate(times)]) * a


def beats(start, end, first, last):
    """Moments from `start` to `end` whose gap goes from `first` to `last`."""
    out, t = [], start
    while t < end:
        out.append(t)
        t += first + (last - first) * (t - start) / (end - start)
    return out


def wind(r, d, rate=(14, 30), f=1500):
    """A key winding a mainspring: a pawl falling over ratchet teeth while the
    spring under it creaks tighter."""
    teeth = mix(np.zeros(n_of(d)), *[at(mix(strike(r, "steel", f * (1 + 0.25 * t / d), 0.05, 0.9, 0.07), strike(r, "iron", f * 0.36, 0.05, 0.8, 0.1) * 0.8), t) for t in beats(0.0, d - 0.03, 1.0 / rate[0], 1.0 / rate[1])])
    creak = groan(r, d, glide(d, 45, 110), 0.5, [(0, 0.2), (d, 1)], (520, 1130, 2100)) * 0.25
    return mix(teeth, creak)


def sproing(r, f=190, d=0.6, up=False):
    """A flat spring let go: it wobbles as it rings, and its coils chatter."""
    t = tt(d)
    slide = (0.8 + 0.5 * t / d) if up else (1.25 - 0.35 * t / d)
    shake = 1 + 0.16 * np.exp(-t / 0.22) * np.sin(2 * np.pi * (15 + 14 * t / d) * t)
    body = tone(f * slide * shake, shape="saw") * decay(d, d * 0.28, 0.002)
    over = tone(f * 5.4 * slide * shake) * decay(d, d * 0.22, 0.002) * 0.5
    return ease_out(mix(sweep_filter(body, f * 4 * slide * shake, 2.0) * 0.9, over * 0.5, strike(r, "steel", f * 7, 0.2, 0.9, 0.12) * 0.4))


def cog(r, f=900, d=0.35):
    """A loose brass gear landing on its edge."""
    return mix(strike(r, "bell", f, d, 0.8, 0.10), strike(r, "steel", f * 2.7, d * 0.5, 0.9, 0.12) * 0.4, smack(r, 0.02, 900, 6000, 0.004) * 0.4)


def spill(r, d, n=8, lo=620, hi=1900):
    """Gears bouncing over the deck, the bounces closing up."""
    return mix(np.zeros(n_of(d)), *[at(cog(r, r.uniform(lo, hi), 0.25), d * (1 - 0.72 ** i)) * r.uniform(0.35, 1.0) * 0.93 ** i for i in range(n)])


def whirr(r, d, f=70, amp=None):
    """A gear train running free: teeth meshing too fast to count."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, 8, 0.98, 1.02)
    teeth = bp(tone(f, shape="saw") + 0.7 * tone(f * 1.62, shape="saw"), 300, 4200)
    rattle = bp(white(r, d), 1500, 6500) * np.maximum(0, tone(f * 0.5)) ** 3
    return (teeth * 0.45 + rattle * 0.7) * (line(d, *amp) if amp else bell(d, 0.4, 1.0))


def wings(r, d, f=120, n=4, amp=None):
    """Thin brass wings: a flutter with a papery edge."""
    return swarm(r, d, f, n, amp, 0.12, 4200) + bp(white(r, d), 2500, 8000) * np.maximum(0, tone(np.full(n_of(d), f * 0.5))) ** 2 * 0.25 * (line(d, *amp) if amp else bell(d, 0.4, 1.0))
