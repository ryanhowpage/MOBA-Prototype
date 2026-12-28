"""Shared by the Opus 5.6 NPC models: vertex paint that lands on a wanted
color, whatever the look's paint under it is (one surface, many colors)."""

from voyagers import o6kit as k

MINION = "A9B3C7"
STRUCTURE = "C1C8D4"


def _lin(c):
    return c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4


def _gam(c):
    return c * 12.92 if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055


def tone(want, base):
    """The vertex color that turns paint `base` into `want` (never brighter)."""
    return tuple(_gam(min(1.0, _lin(w) / _lin(b))) for w, b in zip(k.srgb(want), k.srgb(base)))


def flat_tone(want, base):
    c = tone(want, base)
    return lambda co: c


def stripes(a, b, base, slope=1.0, pitch=.12):
    """Slanted warning stripes in two colors, painted by position."""
    ca, cb = tone(a, base), tone(b, base)
    return lambda co: ca if ((co.x + slope * co.y) / pitch) % 1.0 < .5 else cb


def dark_trim(b, want, base):
    """Paints every trim piece added to `b` from here on in `want`, unless the
    piece brings its own color. `base` is the look's trim color."""
    add, dark = b.add, flat_tone(want, base)

    def painted(bm, role, weights, **kw):
        if role.startswith("trim") and kw.get("color") is None:
            kw["color"] = dark
        add(bm, role, weights, **kw)
    b.add = painted
