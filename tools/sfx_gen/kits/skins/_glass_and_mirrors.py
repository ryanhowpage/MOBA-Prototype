"""Shared pieces of the Glass And Mirrors Flagships (Mirror Queen, Thousand
Cuts, Twin Blades, Oasis, Silent Film). Helpers only: it makes no files."""
import functools
from build import sound
from kits.skins._ice import lasts
from studio import *

__all__ = ["forms", "note", "rim", "pane", "piano", "chord"]


def forms(name, kind="cast", d=1.0, takes=1, own=(1, 3)):
    """Registers fn(r, form) once for every form in `own`: `name` for the
    first, `name`_2 and `name`_3 for the later ones, which have one take fewer
    (a skin's files stay under 1.5 MB together). Each ends within `d` seconds."""
    def add(fn):
        for form in own:
            @functools.wraps(fn)
            def one(r, form=form):
                return fn(r, form)
            sound(name + ("" if form == 1 else "_%d" % form), kind, takes if form == 1 else max(1, takes - 1))(lasts(d)(one))
        return fn
    return add


def note(r, f, d=0.9, ring=0.4, hard=0.45):
    """One clear glass note: the pure tone, and the thin tap that starts it."""
    f = float(f)
    return mix(strike(r, "glass", f, d, hard, ring, 0.002) * 0.7, ease_out(tone(np.full(n_of(d), f)) * decay(d, d * 0.3, 0.002), 0.3) * 0.4)


def rim(r, f, d=0.8, wet=4.0, amp=None):
    """A wet finger around a wine glass: a round, breathing note."""
    f = float(f)
    x = sum(tone(np.full(n_of(d), f * q), ph=r.uniform(0, 6)) * a for q, a in ((1, 1.0), (2.0, 0.2), (2.76, 0.08)) if f * q < 9000)
    x = x * (0.8 + 0.2 * np.sin(2 * math.pi * wet * tt(d)))
    return x * 0.5 * (line(d, *amp) if amp else line(d, (0, 0), (min(0.05, d * 0.2), 1), (d * 0.5, 0.6), (d, 0)))


def pane(r, d=0.5, f=1500, size=1.0):
    """A pane going at once: the crack, the ring of the sheet, the pieces."""
    return mix(ice_crack(r, min(0.2, d), f, size, 10) * 0.7, strike(r, "glass", f * 0.62, d, 0.9, 0.18) * 0.5, at(shards(r, d * 0.8, f0=f * 1.6, mat="glass"), 0.02) * 0.8)


def piano(r, f, d=0.7, hard=0.6, worn=0.004):
    """An old upright: a felt hammer, and three strings that no longer agree."""
    x = np.zeros(n_of(d))
    for c in (-worn, 0.0, worn * 0.8):
        for k in range(1, 9):
            g = f * k * (1 + c) * math.sqrt(1 + 0.0005 * k * k)
            if g < 8000:
                x += tone(np.full(n_of(d), g), ph=r.uniform(0, 6)) * decay(d, 0.55 / (1 + 0.4 * k) * (220 / f) ** 0.3, 0.001) / k ** (1.7 - 0.9 * hard)
    knock = mix(strike(r, "wood", 210, 0.08, 0.6, 1.2) * 0.3, bp(white(r, 0.015), 900, 4500) * decay(0.015, 0.003) * 0.4)
    return ease_out(mix(x * 0.3, knock), 0.25)


def chord(r, notes, d=0.7, hard=0.7, spread=0.0):
    """Several piano keys at once, or rolled over `spread` seconds each."""
    return mix(*[at(piano(r, f, d, hard), spread * i) for i, f in enumerate(notes)])
