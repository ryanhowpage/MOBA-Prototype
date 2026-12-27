"""What the Worlds Flagships share (World Builder, Sleeping Giant, City That
Walks, Top Of The World, Master Builder): the ground, the weather, and the small
things people do on top of them. Helpers only: it makes no files of its own."""
from kits.skins._fire_rock import stone, throat, tumble
from kits.skins._ice import creak, ice_slide, lasts, north_wind, snow_fall, snow_step
from studio import *

__all__ = ["lasts", "creak", "north_wind", "snow_fall", "snow_step", "ice_slide", "stone", "throat", "tumble", "planet", "surf", "bird", "birdsong",
           "flutter", "leaves", "turf", "sheep_bell", "yawn", "knock", "latch", "brick", "bricks", "street", "train", "horn", "pick", "rope", "scribble",
           "ruler", "hammer", "paper", "chime"]


def planet(r, d, f=52, amp=None):
    """A world turning: a rumble with enough above it for a small speaker."""
    env = line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)]))
    grit = bp(pink(r, d), 110, 520) * slow(r, d, 13, 0.35, 1.0) * 1.5
    return mix(tone(np.full(n_of(d), float(f))) * 0.6, tone(f * 2.01 * slow(r, d, 2, 0.98, 1.02)) * 0.55, tone(f * 3.98 * slow(r, d, 3, 0.98, 1.02)) * 0.2, grit) * env


def surf(r, d, size=1.0, amp=None):
    """One wave: it gathers, breaks into foam and runs back."""
    env = line(d, *(amp or [(0, 0), (d * 0.3, 1), (d * 0.55, 0.6), (d, 0)]))
    body = sweep_filter(pink(r, d), line(d, (0, 260), (d * 0.32, 1500 / size), (d, 420)), 0.7) * 1.7
    foam = hp(white(r, d), 2600) * slow(r, d, 60, 0.2, 1.0) * line(d, (0, 0), (d * 0.3, 0.5), (d, 0.15))
    drops = scatter(r, d, 30, lambda q: tone(glide(0.04, q.uniform(700, 1500), q.uniform(1600, 2600))) * decay(0.04, 0.010) * 0.3, [(0, 0), (d * 0.35, 1), (d, 0.1)])[:n_of(d)]
    return mix(body, foam, drops) * env


def bird(r, f=3200, d=0.13):
    """One small bird, one syllable."""
    up = r.uniform(0.75, 1.35)
    bend = f * line(d, (0, 1.0), (d * 0.45, up), (d, r.uniform(0.8, 1.15))) * (1 + 0.035 * tone(np.full(n_of(d), r.uniform(28, 46))))
    return (tone(bend) + 0.18 * tone(bend * 2)) * bell(d, 0.35, 0.8)


def birdsong(r, d, count=5, lo=2300, hi=3900):
    """A few birds that answer each other."""
    out = []
    for i in range(count):
        f = r.uniform(lo, hi)
        t = d * (i + 0.6 * r.random()) / count
        for k in range(int(r.integers(1, 4))):
            out.append(at(bird(r, f * (1 + 0.06 * k), r.uniform(0.06, 0.13)), t + 0.10 * k) * r.uniform(0.4, 1.0))
    return mix(*out)


def flutter(r, d=0.5, amp=None):
    """Startled birds going up: wings, not voices."""
    beats = np.maximum(0, tone(glide(d, 17, 24))) ** 1.5 + np.maximum(0, tone(glide(d, 21, 27), ph=1.7)) ** 1.5 * 0.7
    return bp(white(r, d), 500, 4200) * beats * line(d, *(amp or [(0, 0), (0.05, 1), (d, 0)])) * 1.6


def leaves(r, d, amp=None):
    """A whole tree shaken."""
    return bp(white(r, d), 1800, 7500) * slow(r, d, 24, 0.05, 1.0) ** 1.6 * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d, 0)])) * 1.5


def turf(r, big=1.0):
    """Sod and earth coming down: soft, heavy and a bit wet."""
    d = 0.32 * big
    crumbs = scatter(r, d, [(0, 90), (d, 15)], lambda q: bp(white(q, 0.022), 300, 2200) * decay(0.022, 0.006, 0.001) * 2.0, [(0, 1), (d, 0.2)], 0.5)
    return mix(thud(0.34 * big, 128 / big ** 0.5, 46, 0.09 * big) * 1.2, lp(pink(r, d), 900) * decay(d, 0.05 * big, 0.003) * 2.4, crumbs * 0.8)


def sheep_bell(r, f=640, d=0.42):
    """A hammered iron bell on a collar: two dull notes that don't agree."""
    return mix(strike(r, "plate", f, d, 0.55, 0.5), strike(r, "iron", f * 1.48, d * 0.8, 0.5, 0.35) * 0.7, strike(r, "wood", 900, 0.04, 0.8, 0.6) * 0.3)


def yawn(r, d=1.6, f=78):
    """The biggest yawn there is: in, open wide, and all the way down."""
    into = sweep_filter(pink(r, d * 0.3), glide(d * 0.3, 300, 900), 1.2) * line(d * 0.3, (0, 0), (d * 0.25, 1), (d * 0.3, 0)) * 0.8
    k = d * 0.76
    fold = line(k, (0, f * 1.1), (k * 0.25, f * 1.75), (k * 0.6, f * 1.2), (k, f * 0.72))
    open_ = throat(r, k, fold, (430, 780, 2100), 0.35, [(0, 0), (k * 0.22, 1), (k * 0.6, 0.75), (k, 0)])
    air = sweep_filter(pink(r, k), line(k, (0, 420), (k * 0.35, 980), (k, 330)), 1.5) * bell(k, 0.45, 1.0)
    return mix(into, at(mix(open_, air * 0.9), d * 0.24))


def knock(r, f=520):
    """A brass knocker on a front door."""
    return mix(strike(r, "steel", f * 1.9, 0.16, 0.8, 0.12) * 0.5, strike(r, "wood", 190, 0.20, 0.75, 2.4), strike(r, "wood", 330, 0.12, 0.8, 1.6) * 0.6, thud(0.14, 170, 80, 0.03) * 0.7)


def latch(r):
    """A key in a lock."""
    return mix(strike(r, "steel", 1650, 0.05, 1.0, 0.06), at(strike(r, "steel", 1180, 0.08, 0.9, 0.08), 0.045), at(strike(r, "wood", 420, 0.06, 0.6, 1.0), 0.047) * 0.5)


def brick(r, f=620):
    """One brick on another: a dry clink with grit in it."""
    return mix(strike(r, "stone", f, 0.10, 0.95, 1.8), strike(r, "stone", f * 2.3, 0.06, 1.0, 1.2) * 0.5, bp(white(r, 0.05), 900, 5200) * decay(0.05, 0.009) * 0.9)


def bricks(r, d, rate, amp=None, f=560):
    return scatter(r, d, rate, lambda q: brick(q, f * q.uniform(0.7, 1.5)), amp, 0.5)


def horn(r, d=0.22, f=392, far=0.5):
    """A car somewhere down the street."""
    x = tone(np.full(n_of(d), float(f)), shape="saw") + tone(np.full(n_of(d), f * 1.26), shape="saw")
    return lp(bp(x, 300, 2600), 2600 - 1600 * far) * line(d, (0, 0), (0.012, 1), (d - 0.03, 0.9), (d, 0)) * 0.35


def street(r, d, amp=None, cars=2):
    """A street from an upstairs window: tires, a murmur, horns."""
    hum = bp(pink(r, d), 140, 700) * slow(r, d, 2.2, 0.5, 1.0) * 1.3
    people = sum(bp(pink(r, d), f * 0.85, f * 1.2) * np.maximum(0, slow(r, d, 6.5, -0.5, 1.0)) for f in (480, 720, 1150)) * 0.9
    x = mix(hum, people, *[at(horn(r, r.uniform(0.09, 0.2), r.choice([349.2, 392.0, 440.0])), d * r.uniform(0.15, 0.75)) for _ in range(cars)])
    return x[:n_of(d)] * line(d, *(amp or [(0, 0), (d * 0.3, 1), (d, 0)]))


def train(r, d, rate=7.0, amp=None):
    """An elevated train going over: wheels on joints, in pairs, and singing rails."""
    clicks = []
    t = 0.02
    while t < d - 0.05:
        for k in (0.0, 0.055):
            clicks.append(at(mix(strike(r, "iron", 300, 0.12, 0.85, 0.12), thud(0.09, 150, 75, 0.025) * 0.8), t + k) * r.uniform(0.7, 1.0))
        t += 1.0 / rate * r.uniform(0.97, 1.03)
    roll = bp(pink(r, d), 160, 900) * slow(r, d, 30, 0.5, 1.0) * 1.5
    sing = sweep_filter(white(r, d), slow(r, d, 1.5, 2300, 2900), 14.0) * 0.35
    env = line(d, *(amp or [(0, 0), (d * 0.45, 1), (d, 0)]))
    x = mix(roll, sing, *clicks)[:n_of(d)]
    return x * env[:len(x)]


def chime(r, f, d=0.9, hard=0.4):
    """One bar of a doorbell."""
    return mix(tone(f, d) * decay(d, d * 0.28, 0.002) * 0.5, tone(f * 2.76, d) * decay(d, d * 0.09, 0.001) * 0.18 * hard, tone(f * 5.4, d) * decay(d, d * 0.03, 0.001) * 0.12 * hard)


def pick(r, f=1480, d=0.34):
    """An ice axe biting: steel, and what it bites cracking a little."""
    return mix(strike(r, "steel", f, d, 1.0, 0.16), strike(r, "steel", f * 1.38, d * 0.7, 1.0, 0.10) * 0.5, ice_crack(r, 0.05, 1700, 0.9, 4) * 0.9, thud(0.13, 200, 84, 0.03) * 0.9, smack(r, 0.03, 1200, 9000, 0.005) * 0.6)


def rope(r, d, up=True):
    """Rope running through a glove."""
    a, b = (900, 1900) if up else (1700, 800)
    return mix(scatter(r, d, [(0, 60), (d, 130)], lambda q: strike(q, "wood", q.uniform(520, 900), 0.03, 0.5, 0.4), [(0, 0.5), (d, 1)], 0.25)[:n_of(d)] * 0.35, sweep_filter(pink(r, d), glide(d, a, b), 1.8) * bell(d, 0.6, 1.0) * 0.8)


def scribble(r, d, strokes=3, amp=None):
    """A pencil ruling lines on heavy paper, one stroke after another."""
    out = []
    k = d / strokes
    for i in range(strokes):
        e = k * 0.86
        f = glide(e, r.uniform(1700, 2300), r.uniform(3000, 4200))
        out.append(at(sweep_filter(white(r, e), f, 2.2) * slow(r, e, 90, 0.3, 1.0) * bell(e, 0.6, 0.9) * 1.9 + bp(white(r, e), 500, 1200) * bell(e, 0.6, 1.2) * 0.5, k * i))
    x = mix(*out)
    return x * line(len(x) / SR, *(amp or [(0, 1), (d, 1)]))[:len(x)]


def ruler(r):
    """A wooden ruler slapped flat on the table."""
    return mix(strike(r, "wood", 480, 0.10, 0.95, 1.6), strike(r, "wood", 760, 0.06, 1.0, 1.0) * 0.6, smack(r, 0.05, 700, 6500, 0.009) * 0.8, thud(0.10, 210, 110, 0.022) * 0.5)


def hammer(r, f=880):
    """A nail going into timber: the higher, the further in it is."""
    return mix(strike(r, "steel", f * 2.0, 0.12, 1.0, 0.07) * 0.5, strike(r, "wood", f * 0.45, 0.14, 1.0, 1.9), thud(0.11, 190, 90, 0.025) * 0.8, smack(r, 0.03, 900, 7000, 0.005) * 0.6)


def paper(r, d=0.32, heavy=1.0):
    """A big stiff sheet: it lifts, bends and snaps flat."""
    bend = scatter(r, d * 0.8, 150, lambda q: bp(white(q, 0.008), 1200, 7000) * decay(0.008, 0.002, 0.0003) * 2.2, [(0, 0.2), (d * 0.5, 1), (d * 0.8, 0.3)], 0.5)[:n_of(d)]
    air = sweep_filter(pink(r, d), line(d, (0, 500), (d * 0.6, 1500), (d, 700)), 1.0) * bell(d, 0.55, 1.4)
    return mix(bend * 0.7, air * heavy, at(smack(r, 0.05, 500, 4500, 0.010) * 0.6 * heavy, d * 0.7))
