"""Instruments of the Sun And Dance skins: reed flute, hand drums, festival
drum, little bells, paper, firecrackers, brass and a lion."""
import studio
from studio import *


def room(r, x, kind="deck", wet=None):
    """studio.room, ended where the tail can no longer be heard in a fight, so
    a skin's whole set stays small."""
    y = studio.room(r, x, kind, wet)
    w = n_of(0.03)
    loud = np.sqrt(np.convolve(y ** 2, np.ones(w) / w, "same"))
    heard = np.nonzero(loud > np.max(loud) * 0.045)[0]
    y = y[:min(len(y), heard[-1] + n_of(0.05))].copy()
    f = min(len(y), n_of(0.16))
    y[-f:] *= (1 + np.cos(np.linspace(0, math.pi, f))) / 2
    return y


def fade(x, share=0.25):
    return ease_out(x, share)


def flute(r, d, notes, breath=0.5, vib=0.012):
    """One breath through a reed flute. `notes` are (seconds, Hz): it slides
    from one to the next, and the wind in it is as loud as the note."""
    ts = [n[0] for n in notes]
    lf = np.interp(tt(d), sum([[t, max(t + 0.05, t)] for t in ts], [])[1:-1] if len(ts) > 1 else [0.0],
                   sum([[math.log(a[1]), math.log(b[1])] for a, b in zip(notes, notes[1:])], []) if len(ts) > 1 else [math.log(notes[0][1])])
    f = np.exp(lf) * (1 + vib * np.sin(2 * math.pi * 5.4 * tt(d) + r.uniform(0, 6)) * np.clip(tt(d) * 4, 0, 1))
    body = tone(f) + tone(f * 2) * 0.42 + tone(f * 3) * 0.2 + tone(f * 4) * 0.07
    mid = float(np.exp(np.mean(lf)))
    wind = bp(white(r, d), mid * 0.9, min(mid * 4.5, 9000)) * (0.8 + 0.4 * slow(r, d, 9))
    wind = wind[:len(body)]
    env = np.clip(tt(d) / 0.035, 0, 1)
    chiff = bp(white(r, 0.05), 1500, 6500) * decay(0.05, 0.012, 0.003) * 0.5
    return fade(mix((body * 0.55 + wind * breath) * env, chiff), 0.3)


def dum(r, f=92, d=0.4):
    """The deep stroke of a frame drum: skin, and the air in it."""
    return mix(thud(d, f * 1.9, f, 0.11), strike(r, "wood", f * 3.1, 0.12, 0.35, 0.9) * 0.35, bp(white(r, 0.04), 300, 2600) * decay(0.04, 0.009, 0.001) * 0.7)


def tek(r, f=620):
    """The sharp stroke on its rim."""
    return mix(strike(r, "wood", f * r.uniform(0.97, 1.03), 0.08, 0.95, 0.8), bp(white(r, 0.05), 1800, 7500) * decay(0.05, 0.010, 0.0004) * 0.8)


def cymbals(r, f=2300, d=0.5):
    """Small brass zills touched together."""
    return mix(strike(r, "steel", f, d, 0.9, 0.35), strike(r, "steel", f * 1.013, d, 0.9, 0.3) * 0.8, strike(r, "bell", f * 0.92, d, 0.8, 0.12) * 0.4)


def jingle(r, f=2600, d=0.35, ring=0.14):
    """One small round bell with its pea inside."""
    f = f * r.uniform(0.96, 1.04)
    pea = mix(*[at(strike(r, "steel", f * r.uniform(0.98, 1.02), d, 0.85, ring), 0.016 * i * r.uniform(0.7, 1.4)) * 0.75 ** i for i in range(4)])
    return mix(pea, strike(r, "bell", f * 0.5, d, 0.6, ring * 0.7) * 0.4)


def jingles(r, d, rate=16, f=2600, amp=None):
    return scatter(r, d, rate, lambda q: jingle(q, f * q.uniform(0.8, 1.3), 0.22, 0.09), amp, 0.5)


def big_drum(r, f=74, d=0.7):
    """A barrel drum as wide as a table."""
    return mix(thud(d, f * 2.1, f, 0.17), thud(d * 0.6, f * 3.6, f * 2.3, 0.07) * 0.5, strike(r, "wood", 330, 0.10, 0.8, 1.0) * 0.5, bp(white(r, 0.05), 400, 4000) * decay(0.05, 0.010, 0.0006) * 0.9)


def silk(r, d=0.35, lo=500, hi=4200, peak=0.4):
    """Cloth flying through the air."""
    return bp(pink(r, d), lo, hi) * bell(d, peak, 1.3) * 1.9


def twirl(r, d, a=3.0, b=9.0, lo=420, hi=2400, amp=None):
    """Cloth going round and round, `a` turns a second at first and `b` at the end."""
    turn = np.cumsum(glide(d, a, b)) / SR
    gust = 0.25 + 0.75 * (0.5 + 0.5 * np.sin(2 * math.pi * turn)) ** 1.6
    x = sweep_filter(pink(r, d), lo + (hi - lo) * gust, 0.9)
    return x * gust * (line(d, *amp) if amp else bell(d, 0.5, 1.0)) * 2.2


def fan(r, up=True, leaves=11, d=0.09):
    """A hand fan flicked open (or shut): its ribs one after another, and the paper."""
    out = [at(mix(strike(r, "wood", (1500 + 90 * i) if up else (2500 - 90 * i), 0.03, 0.95, 0.7), bp(white(r, 0.02), 1500, 7000) * decay(0.02, 0.004, 0.0003) * 0.7), d * i / leaves) * (0.5 + 0.5 * i / leaves) for i in range(leaves)]
    return mix(*out, at(bp(white(r, 0.09), 900, 5200) * decay(0.09, 0.022, 0.001) * 1.1, d * 0.85))


def paper(r, d=0.3, rate=34, amp=None):
    """Paper wings shaking: dry flaps, `rate` a second."""
    beat = np.clip(np.sin(2 * math.pi * rate * tt(d) + 2 * slow(r, d, 5)), 0, 1) ** 2
    return bp(white(r, d), 700, 5600) * (0.15 + beat) * (line(d, *amp) if amp else bell(d, 0.35, 1.0)) * 1.4


def cracker(r, size=1.0):
    """One firecracker."""
    return mix(bp(white(r, 0.10), 500 / size, 8000) * decay(0.10, 0.012 * size, 0.0003) * 1.8, thud(0.12, 260 / size, 120 / size, 0.025 * size) * 0.9)


def string_of(r, d, rate=30, amp=None):
    """A whole string of them."""
    return scatter(r, d, rate, lambda q: cracker(q, q.uniform(0.7, 1.1)), amp, 0.45)


def brass(r, d, notes, bright=1500, amp=None):
    """Low horns: a chord that opens as it is blown."""
    x = np.zeros(n_of(d))
    for f in notes:
        for c in (-0.003, 0.004):
            x += tone(np.full(n_of(d), f * (1 + c)) * (1 - 0.03 * np.exp(-tt(d) * 30)), shape="saw", ph=r.uniform(0, 6))
    env = line(d, *amp) if amp else np.clip(tt(d) / 0.05, 0, 1) * (1 - 0.5 * tt(d) / d)
    return fade(lp(x / len(notes), bright, 2) * env, 0.3)


def roar(r, d=0.9, f=92, size=1.0, amp=None):
    """A lion: a torn, rattling throat that opens and closes over deep breath."""
    curve = f * np.interp(tt(d) / d, [0, 0.18, 0.5, 1], [0.8, 1.25, 1.1, 0.62]) * (1 + 0.05 * (slow(r, d, 22) - 0.5))
    throat = tone(curve, shape="saw") * (0.55 + 0.45 * np.sign(np.sin(2 * math.pi * np.cumsum(curve * 0.27) / SR)) * slow(r, d, 14, 0.4, 1.0))
    breath = pink(r, d) * (0.5 + 0.5 * np.clip(throat, -1, 1))
    x = drive(throat * 0.9 + breath * 1.2, 2.2)
    open_ = np.interp(tt(d) / d, [0, 0.22, 0.6, 1], [420, 980, 820, 380]) / size
    x = mix(sweep_filter(x, open_, 1.3) * 1.0, sweep_filter(x, open_ * 2.3, 1.6) * 0.6, lp(x, 260, 2) * 0.35, bp(x, 2400, 5200) * 0.22)
    env = line(d, *amp) if amp else np.interp(tt(d) / d, [0, 0.1, 0.55, 1], [0, 1, 0.8, 0])
    return x * env * 1.4


def mallet(r, f=310, big=1.0):
    """Wood on wood with dough between: a round knock and a soft wet slap."""
    return mix(strike(r, "wood", f, 0.22, 0.75, 2.2), strike(r, "wood", f * 1.52, 0.14, 0.6, 1.4) * 0.5, thud(0.2 * big, 210, 92 / big, 0.05 * big) * 0.9, lp(bp(white(r, 0.07), 350, 3000), 2600) * decay(0.07, 0.016, 0.002) * 0.7)


def scrape(r, d, a=1800, b=3400, amp=None):
    """Glass drawn over glass: it catches, slips and sings."""
    f = glide(d, a, b) * (1 + 0.02 * (slow(r, d, 30) - 0.5))
    stick = 0.35 + 0.65 * (np.sin(2 * math.pi * 47 * tt(d) + 5 * slow(r, d, 7)) > -0.2)
    x = sweep_filter(white(r, d), f, 7.0) * 1.4 + sweep_filter(white(r, d), f * 1.63, 9.0) * 0.8 + tone(f, shape="sine") * 0.12
    return x * stick * (line(d, *amp) if amp else bell(d, 0.4, 1.1))


def hum(r, d, f=74, amp=None):
    """A strong magnet nearby: mains hum with its upper notes, so a laptop plays it too."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    x = sum(tone(f * k, ph=r.uniform(0, 6)) * a for k, a in ((1, 0.8), (2, 0.9), (3, 0.6), (4, 0.55), (6, 0.35), (8, 0.18)))
    return x * (0.8 + 0.2 * np.sin(2 * math.pi * 6.1 * tt(d))) * (line(d, *amp) if amp else bell(d, 0.4, 1.0)) * 0.42


def glass(r, f=1500, d=0.35, ring=0.16):
    return strike(r, "glass", f * r.uniform(0.95, 1.05), d, 0.95, ring)


def splinter(r, d, rate=70, f=2600, amp=None):
    return scatter(r, d, rate, lambda q: strike(q, "glass", f * q.uniform(0.6, 1.7), 0.10, 0.95, 0.07), amp, 0.5)
