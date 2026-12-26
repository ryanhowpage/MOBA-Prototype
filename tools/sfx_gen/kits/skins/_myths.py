"""What the Myths share: great chains, a temple gong, old wooden doors, dragons,
a stadium, wings, wax, a plucked thread and shears. A Flagship's sounds grow
with its form, so most take the form (1 to 3) as their last argument."""
from build import sound
from studio import *


def grows(name, kind="cast", takes=1, forms=(1, 2, 3)):
    """One recipe, a file for each of `forms`. The recipe gets the form."""
    def add(fn):
        for k in forms:
            def made(r, k=k):
                return fn(r, k)
            made.__module__ = fn.__module__
            sound(name + ("" if k == 1 else "_%d" % k), kind, takes)(made)
        return fn
    return add


def link(r, f=300, d=0.3, k=1.0):
    """One link as thick as an arm, knocked against the next."""
    return mix(strike(r, "iron", f, d, 0.85, 0.28), strike(r, "plate", f * 1.9, d * 0.6, 0.9, 0.25) * 0.5, thud(0.1, 190, 85, 0.025) * 0.6) * k


def drag(r, d, amp=None, f=300, rate=17):
    """The chain hauled over stone: links falling over an edge, and the scrape."""
    a = amp or [(0, 0.4), (d * 0.5, 1), (d, 0.3)]
    scrape = bp(pink(r, d), 260, 2300) * slow(r, d, 26, 0.1, 1.0) * line(d, *a) * 1.4
    return mix(scatter(r, d, rate, lambda q: link(q, f * q.uniform(0.8, 1.35), 0.18), a, 0.3)[:n_of(d)] * 0.75, scrape)


def snap(r, k=1.0, f=420):
    """A link gives: a crack, a high ring, and the loose ends flying."""
    return mix(smack(r, 0.06, 900, 9500, 0.009) * 1.3, strike(r, "steel", f * 2.1, 0.5, 1.0, 0.18) * 0.7, strike(r, "iron", f, 0.4, 1.0, 0.3), thud(0.16, 200, 70, 0.04)) * k


def gong(r, f=110, d=1.5, bright=0.5, crash=0.0):
    """A bronze gong, struck with a padded beater: the low note first, then the
    shimmer blooms. `crash` 0..1 is how much of it breaks into a roar."""
    x = np.zeros(n_of(d))
    for q, a, t, up in ((1, 1.0, 0.75, 0.004), (1.51, 0.55, 0.6, 0.01), (2.02, 0.6, 0.5, 0.02), (2.74, 0.5, 0.42, 0.04), (3.43, 0.42, 0.36, 0.06), (4.6, 0.32, 0.3, 0.08), (6.1, 0.24, 0.24, 0.1), (8.3, 0.15, 0.2, 0.12)):
        for det in (0.997, 1.004):
            x += tone(np.full(n_of(d), f * q * det * r.uniform(0.996, 1.004)), ph=r.uniform(0, 6)) * decay(d, d * t * 0.55, up) * a * (bright if q > 2.5 else 1) * 0.3
    wash = bp(white(r, d), 1400, 7000) * line(d, (0, 0), (0.09, 1), (d * 0.5, 0.3), (d, 0)) * slow(r, d, 14, 0.5, 1.0) * crash
    return mix(ease_out(x, 0.3), ease_out(wash, 0.3), thud(0.18, 150, 70, 0.045) * 0.7)


def wood(r, size=1.0, d=0.5):
    """A gate leaf as thick as a tree, thrown to."""
    return mix(strike(r, "wood", 104 / size, d, 0.8, 2.4), strike(r, "wood", 173 / size, d * 0.7, 0.9, 1.7) * 0.7, thud(0.34, 150 / size, 46, 0.09) * 1.2, smack(r, 0.05, 350, 4600, 0.01) * 0.9)


def hinge(r, d, a=70, b=120, amp=None):
    """Old hinges taking the weight."""
    return groan(r, d, glide(d, a, b), 0.8, amp or [(0, 0.3), (d * 0.6, 1), (d, 0.4)], (240, 620, 1350)) * 0.8


def growl(r, d, f=58, k=1.0, amp=None):
    """A dragon, low in its throat."""
    f = f if not np.isscalar(f) else line(d, (0, f * 0.85), (d * 0.35, f * 1.12), (d, f * 0.8))
    f = f * slow(r, d, 9, 0.93, 1.07)
    flap = np.maximum(0, tone(f)) ** 4
    x = tone(f, shape="saw") * 0.8 + white(r, d) * flap * 3.0 + pink(r, d) * 0.3
    out = bp(x, 90, 300) + bp(x, 380, 620) * 1.5 + bp(x, 900, 1500) * 1.1 + bp(x, 2100, 3000) * 0.4
    return drive(out * line(d, *(amp or [(0, 0), (d * 0.25, 1), (d * 0.6, 0.8), (d, 0)])), 2.0) * k


def crowd(r, d, amp=None, size=1.0):
    """A full stadium: thousands of open throats, a long way up."""
    x = np.zeros(n_of(d))
    for i in range(12):
        f = r.uniform(170, 420) * slow(r, d, 3, 0.86, 1.18)
        x += tone(f, shape="saw", ph=r.uniform(0, 6)) * slow(r, d, 5, 0.1, 1.0) * 0.16
    x = x + pink(r, d) * 1.5
    out = bp(x, 480, 1000) * 1.3 + bp(x, 1000, 1500) * 1.0 + bp(x, 2300, 3400) * 0.5 * size
    return out * slow(r, d, 7, 0.75, 1.0) * line(d, *(amp or [(0, 0), (d * 0.35, 1), (d, 0)]))


def lyre(r, f, d=0.7, hard=0.6, sag=0.0):
    """A string plucked: bright at first, then only its note. `sag` lets it go slack."""
    n = n_of(d)
    x = np.zeros(n)
    bend = 1 - sag * np.linspace(0, 1, n) ** 0.7
    for q in range(1, 9):
        if f * q > 9000:
            break
        x += tone(f * q * (1 + 0.0004 * q * q) * bend, ph=0.0) * decay(d, d * 0.42 / q ** 0.75, 0.0012) * (hard ** (q - 1)) / q ** 0.35 * math.sin(q * 0.62 + 0.4)
    return mix(ease_out(x * 0.55, 0.3), smack(r, 0.012, 1500, 8000, 0.003) * 0.35 * hard)


def wing(r, d=0.22, size=1.0, wax=0.0):
    """One beat of a big wing: a scoop of air, and the feathers' edges."""
    push = bp(pink(r, d), 140 / size, 950 / size) * bell(d, 0.42, 1.6) * 3.2
    edge = bp(white(r, d), 1200, 5200) * bell(d, 0.58, 2.2) * slow(r, d, 55, 0.2, 1.0) * 0.8
    return mix(push, edge, hiss(r, d, [(0, 0), (d * 0.5, 1), (d, 0)]) * wax)


def hiss(r, d, amp=None):
    """Hot wax: it seethes and spits."""
    seethe = bp(white(r, d), 2600, 8500) * slow(r, d, 45, 0.25, 1.0) * line(d, *(amp or [(0, 1), (d, 0)])) * 0.9
    spit = scatter(r, d, 45, lambda q: bp(white(q, 0.02), 1100, 5200) * decay(0.02, 0.004, 0.0003) * 2.2, amp or [(0, 1), (d, 0.1)], 0.6)[:n_of(d)] * 0.5
    return mix(seethe, spit)


def sun(r, d, f=82, amp=None, k=1.0):
    """The sun's own roar: fire with a great low chord inside it."""
    a = amp or [(0, 0), (d * 0.25, 1), (d, 0)]
    return mix(fire(r, d, 1.7, a, 0.5) * 1.1, swell(r, d, [f, f * 1.5, f * 2.0, f * 3.0], a, 1100) * 0.8, bp(pink(r, d), 90, 420) * slow(r, d, 13, 0.4, 1.0) * line(d, *a) * 1.4) * k


def wheel(r, d, a=9.0, b=16.0, f=392, amp=None):
    """A spinning wheel: the wooden rim ticking past, and the whirr of the flyer."""
    e = line(d, *(amp or [(0, 0.3), (d * 0.5, 1), (d, 0)]))
    turn = np.cumsum(np.linspace(a, b, n_of(d))) / SR
    whirr = (tone(f * np.linspace(0.75, 1.12, n_of(d)), shape="saw") * 0.35 + white(r, d) * 0.8) * (0.55 + 0.45 * np.cos(2 * np.pi * turn))
    whirr = (bp(whirr, 700, 2300) * 1.2 + bp(whirr, 240, 520)) * e
    ticks = [at(mix(strike(r, "wood", 760, 0.05, 0.9, 1.1), strike(r, "wood", 1350, 0.03, 0.9, 1.0) * 0.5) * float(np.interp(i, np.arange(len(e)), e)), i / SR) for i in np.nonzero(np.diff(np.floor(turn)) > 0)[0]]
    return mix(whirr, *ticks)


def shears(r, f=1.0, size=1.0, gap=0.045):
    """Two long blades close: the slide of steel on steel, and the snip."""
    slide = sweep_filter(white(r, gap + 0.03), glide(gap + 0.03, 2400 * f, 6200 * f), 4.0) * line(gap + 0.03, (0, 0.1), (gap, 1), (gap + 0.03, 0)) * 1.8
    shut = mix(strike(r, "steel", 1050 * f / size, 0.34 * size, 1.0, 0.2), strike(r, "steel", 1720 * f / size, 0.2 * size, 1.0, 0.13) * 0.7, smack(r, 0.03, 1500, 9500, 0.005) * 1.1, thud(0.07, 260, 130, 0.02) * 0.5 * size)
    return mix(slide, at(shut, gap))
