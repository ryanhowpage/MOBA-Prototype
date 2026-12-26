"""What the two Iron Court skins share: horns, chain and banner cloth."""
from studio import *


def horn(r, d, f, bright=2600, amp=None, breath=0.25, growl=0.0):
    """One brass player. `f` in Hz (a number or a curve), `bright` how open the
    bell is. The tone opens up with the breath, as brass does."""
    f = f if not np.isscalar(f) else np.full(n_of(d), float(f))
    env = line(d, *(amp or [(0, 0), (0.035, 1), (d * 0.75, 0.8), (d, 0)]))
    x = np.zeros(n_of(d))
    for det in (0.9965, 1.0, 1.004):
        x += tone(f * det * slow(r, d, 5, 0.997, 1.003), shape="saw", ph=r.uniform(0, 6))
    x = sweep_filter(x, np.clip(f * 1.5 + bright * env ** 1.5, 60, 11000), 0.8, "lp")
    if growl:
        x = x * (1 + growl * tone(np.full(n_of(d), 27.0)))
    lip = bp(white(r, d), 700, 3600) * env * breath * line(d, (0, 1), (0.08, 0.25), (d, 0.2))
    return (x * 0.33 + lip) * env


def links(r, d, rate=40, weight=1.6, amp=None):
    """Heavy iron chain paying out."""
    def link(q):
        f = 980 * q.uniform(0.75, 1.4) / weight ** 0.5
        return mix(strike(q, "iron", f, 0.14, 0.75, 0.12), strike(q, "steel", f * 2.3, 0.07, 0.9, 0.06) * 0.5)
    return mix(scatter(r, d, rate, link, amp, 0.25) * 0.55)


def flag(r, d=0.35):
    """A banner snapping open."""
    return mix(cloth(r, d, 1.1), at(bp(white(r, 0.05), 500, 4200) * decay(0.05, 0.010) * 1.6, d * 0.35), bp(pink(r, d), 160, 900) * slow(r, d, 16, 0, 1) * bell(d, 0.4) * 1.2)


def plates(r, d=0.25, rate=26, f=640):
    """Plate armor shifting on the body inside it."""
    return mix(scatter(r, d, rate, lambda q: strike(q, "plate", f * q.uniform(0.7, 1.7), 0.09, 0.6, 0.16), [(0, 1), (d, 0.4)], 0.4) * 0.45)
