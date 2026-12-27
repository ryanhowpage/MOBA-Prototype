"""What the Fire And Rock skins share: throats, stone, volcanic glass and bronze bells."""
from studio import *


def throat(r, d, f, mouth=(420, 900, 2100), rasp=0.6, amp=None):
    """A big animal's voice. `f` is the pitch of the vocal folds in Hz (a
    number or a curve), `mouth` the hollows it sounds through, `rasp` 0..1 how
    much the folds tear."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    f = f * slow(r, d, 11, 0.93, 1.07)
    env = line(d, *(amp or [(0, 0), (d * 0.18, 1), (d * 0.6, 0.8), (d, 0)]))
    flap = np.maximum(0, tone(f)) ** 3
    x = tone(f, shape="saw") * 0.7 + white(r, d) * flap * 2.4 * rasp + tone(f * 0.5, shape="saw") * 0.5 * rasp
    out = bp(x, 90, 320) * 0.9
    for i, m in enumerate(mouth):
        out = out + bp(x, m * 0.8, m * 1.25) * (1.5, 1.1, 0.6)[min(i, 2)]
    return drive(out * env, 1.8)


def stone(r, f=240, k=1.0):
    """One dressed stone landing on another."""
    return mix(strike(r, "stone", f, 0.18, 0.8, 1.7), strike(r, "stone", f * 1.9, 0.1, 0.9, 1.2) * 0.5, thud(0.1, 200, 90, 0.025) * 0.8, bp(white(r, 0.07), 600, 3600) * decay(0.07, 0.014) * 0.5) * k


def tumble(r, d, n, f=230, first=1.0, last=0.4):
    """Stones coming down, big ones first."""
    ts = np.sort(r.random(n) ** 1.5) * d
    return mix(*[at(stone(r, f * r.uniform(0.75, 1.5)) * (first + (last - first) * t / d) * r.uniform(0.6, 1.0), float(t)) for t in ts])


def glass(r, f=900, d=0.3):
    """Volcanic glass knocked: hard, dark and short, with a splintering edge."""
    return mix(strike(r, "glass", f, d, 0.8, 0.22), strike(r, "stone", f * 0.55, 0.1, 0.9, 1.3) * 0.6, smack(r, 0.03, 1500, 8500, 0.005) * 0.6)


def claw(r, d=0.14, up=1.0):
    """Four glass claws dragged through something hard."""
    out = [at(sweep_filter(white(r, d), glide(d, 1500 * up * (1 + 0.16 * i), 3600 * up * (1 + 0.1 * i)), 3.0) * bell(d, 0.35, 1.5) * 1.6, 0.011 * i) for i in range(4)]
    chips = scatter(r, d, 150, lambda q: strike(q, "glass", q.uniform(1300, 3600), 0.06, 0.9, 0.1), [(0, 0.4), (d * 0.5, 1), (d, 0.3)], 0.5) * 0.4
    return mix(*out, chips)


def tick(r, d, rate=16, f=1700):
    """Lava skin cooling: small dry ticks and pings, fewer and fewer."""
    return scatter(r, d, [(0, rate), (d, rate * 0.2)], lambda q: mix(strike(q, "glass", f * q.uniform(0.6, 1.9), 0.09, 0.8, 0.12), strike(q, "stone", f * 0.4, 0.04, 0.9, 1.0) * 0.6), [(0, 1), (d, 0.5)], 0.5) * 0.5


## A church bell's partials: hum, prime, tierce, quint, nominal and up, with
## how loud each one is and how long it rings next to the hum.
PARTIALS = ((0.5, 0.5, 1.0), (1.0, 0.8, 0.72), (1.19, 0.75, 0.6), (1.5, 0.35, 0.42), (2.0, 1.0, 0.45), (2.67, 0.45, 0.25), (3.0, 0.35, 0.22), (4.2, 0.28, 0.13), (5.4, 0.18, 0.08))


def bronze(r, f, d=1.0, hard=0.7, ring=1.0, flat=0.0):
    """A cast bell on the note `f`, struck by an iron clapper. `flat` 0..1
    cracks it: the partials drift apart, buzz and die early."""
    x = np.zeros(n_of(d))
    for q, a, tau in PARTIALS:
        if f * q > 9000:
            continue
        t = d * 0.55 * tau * ring * (1 - 0.65 * flat)
        a = a * (hard if q > 2.5 else 1.0)
        q = q * (1 + flat * r.uniform(-0.045, 0.03))
        # Two modes a hair apart: a real bell beats slowly.
        for det in (0.9988, 1.0012):
            x += tone(np.full(n_of(d), f * q * det), ph=r.uniform(0, 6)) * decay(d, t, 0.0012) * a * 0.22
    if flat:
        x = x + bp(np.sign(x) * white(r, d), 700, 4200) * decay(d, 0.09) * 1.2 * flat
    hit = mix(strike(r, "iron", f * 1.7 + 180, 0.08, hard, 0.08) * 0.5, smack(r, 0.03, 900, 6500, 0.005) * 0.5 * hard)
    return mix(ease_out(x, 0.35), hit)


def clatter(r, d, rate, f, amp=None):
    """Bricks and tiles knocking together."""
    return scatter(r, d, rate, lambda q: mix(strike(q, "stone", f * q.uniform(0.7, 1.8), 0.08, 0.8, 0.9), thud(0.05, 260, 130, 0.012) * 0.4), amp or [(0, 1), (d, 0.3)], 0.5) * 0.7
