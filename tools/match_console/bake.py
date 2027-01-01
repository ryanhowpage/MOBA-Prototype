"""Sculpts the metal of the match HUD's console (ui/match_console.gd) in the shared ship
panel style (sculpt.py) and saves it to art/match_console/ at twice its size on screen.

    pip install numpy pillow scipy
    python3 tools/match_console/bake.py            # every piece, about a minute and 1 GB
    python3 tools/match_console/bake.py body rail  # only these

Pieces: `body` (items, stats, level, abilities and bars, drawn as it is), `map_*` and
`strip_*` (the minimap's frame on either side, square and The Spire's strip; stretched
in the middle), `rail` and `rail_lit` (the low link between the two, stretched across),
`bridge` (fills the gap when there is no room for a rail). The numbers must match
MatchConsole's constants; tests/match_console_smoke checks the sizes.
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as edt, gaussian_filter
import sculpt
from sculpt import (SS, Canvas, hexc, STEEL, STEEL_HI, STEEL_DK, GUN, WELL, VIOLET, LINE)

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'art', 'match_console')
M = 12            # room for the shadow on the open sides (MatchConsole.SHADOW)
TOP = 129         # height of the body at the items
CORE, STATS = 122, 115   # height at the abilities and at the stats
blur = lambda a, r: gaussian_filter(a, (max(r * SS, .01),) * 2 + (0,) * (a.ndim - 2), mode='nearest')
sculpt.blur = blur


class Piece:
    """A plate cut from polygons, with a steel lip along every edge inside the canvas.
    A polygon that leaves the canvas runs on: no lip there."""
    def __init__(self, w, h, polys, circles=(), base=0.):
        self.c = c = Canvas(w, h); self.lamps = []
        pad = 14 * SS
        im = Image.new('1', (w * SS + 2 * pad, h * SS + 2 * pad)); d = ImageDraw.Draw(im)
        for p in polys: d.polygon([(a * SS + pad, b * SS + pad) for a, b in p], fill=1)
        for a, b, r in circles: d.ellipse([(a - r) * SS + pad, (b - r) * SS + pad, (a + r) * SS + pad, (b + r) * SS + pad], fill=1)
        self.o = o = (edt(np.array(im)) / SS)[pad:-pad, pad:-pad] - .01
        c.solid(o, LINE, -3, .1, .1, 0)
        c.solid(o - .8, STEEL, 0, 3.6, 2.4)
        c.solid(o - 3.4, LINE, 3.5, .05, .05, 0)
        plate = o - 4.0; c.hgt = np.where(o - 3.4 > 0, 1.0, c.hgt)
        top, bot = hexc('34415F'), hexc('1A2338')
        c.solid(plate, top, 1.0, 2.0, 1.6, 1.)
        t = np.clip((c.y - (h - CORE)) / 120, 0, 1)[..., None]
        c.alb = np.where((plate > 0)[..., None], top * (1 - t) + bot * t, c.alb)
        br = gaussian_filter(np.random.default_rng(3).normal(size=c.x.shape), (1.0, 46)); br /= br.std()
        c.alb = np.where((plate > 0)[..., None], c.alb * (1 + .035 * br[..., None]), c.alb)

    def groove(self, p, q, w=1.4):
        c = self.c; (ax, ay), (bx, by) = p, q
        L = np.hypot(bx - ax, by - ay); ux, uy = (bx - ax) / L, (by - ay) / L
        s = (c.x - ax) * ux + (c.y - ay) * uy; n = np.abs((c.x - ax) * uy - (c.y - ay) * ux)
        c.cut(np.minimum.reduce([w - n, s, L - s]), LINE, 1.8, .8, 0)

    def well(self, a, b, w, h, ch=5, col=WELL):
        d = self.c.cbox(a, b, a + w, b + h, ch)
        self.c.cut(d + 1.4, LINE, .6, .5, 0); self.c.cut(d, col, 2.6, 1.6, 0)

    def lamp(self, a, b, w, h, k=.9):
        self.lamps.append((self.c.cbox(a, b, a + w, b + h, min(w, h) * .5), k))

    def shoe(self, a, b, sx, ln=26, w=9):
        """A steel plate hugging the cut corner at (a, b); sx is -1 for a right corner."""
        c = self.c; X = (c.x - a) * sx; Y = c.y - b
        c.solid(np.minimum.reduce([self.o - .9, w - self.o, ln - X - .5 * np.minimum(Y, 10), ln - Y - .5 * np.minimum(X, 10), X + 1, Y + 1]),
                STEEL_HI, 1.6, 3.4, 2.0)

    def save(self, name):
        c = self.c
        if self.lamps:
            em = np.zeros_like(c.x)
            for d, k in self.lamps: em = np.maximum(em, np.clip(d * SS + .5, 0, 1) * k)
            c.emit = np.maximum(c.emit, em[..., None] * (VIOLET * .6 + .4))
            c.halo += (blur(em, 2.2) * .55 + blur(em, 6) * .55)[..., None] * VIOLET * 1.3
        rgb, _ = c.image()
        solid = (self.o > 0).astype(float)
        # A soft shadow, a little above the metal: the console stands off the ground.
        shade = np.roll(blur(solid, 3.5), -2 * SS, 0) * .55
        edge = np.minimum.reduce([c.x, c.y, (c.w - c.x)]) / 6  # fades out before the picture ends
        shade *= np.clip(np.where(solid > 0, 1, edge), 0, 1)
        a = solid + (1 - solid) * shade; rgb = rgb * solid[..., None]
        n = SS // 2; h, w = a.shape
        A = a.reshape(h // n, n, w // n, n).mean((1, 3))
        C = rgb.reshape(h // n, n, w // n, n, 3).mean((1, 3)) / np.maximum(A, 1e-4)[..., None]
        os.makedirs(OUT, exist_ok=True)
        Image.fromarray((np.clip(np.dstack([C, A]), 0, 1) * 255 + .5).astype('uint8'), 'RGBA').save(os.path.join(OUT, name + '.png'), optimize=True)
        print(name, w // n, h // n)


def body():
    w, h = 901 + 2 * M, TOP + M; B = h + 12
    y = lambda up: h - up
    x0 = M; ix = x0 + 7; e = ix + 207; sx = x0 + 219; lc = x0 + 387; cx = x0 + 434; x1 = cx + 467
    p = Piece(w, h, [
        [(x0, B), (x0, y(TOP) + 9), (x0 + 9, y(TOP)), (e - 8, y(TOP)), (e + 10, y(STATS)), (e + 10, B)],
        [(e, B), (e, y(STATS)), (lc - 40, y(STATS)), (lc - 30, y(CORE)), (x1 - 9, y(CORE)), (x1, y(CORE) + 9), (x1, B)]],
        [(lc, y(CORE) + 47, 43)])
    c = p.c
    p.well(sx, y(STATS) + 6, 122, 104)
    p.well(cx - 1, y(CORE) + 79, 460, 41, 3)
    for i in range(2): p.well(ix - 1, y(TOP) + 4 + i * 62, 203, 61, 5, hexc('0C1220'))
    p.groove((cx + 46 + 4 * 68 - 3, y(CORE) + 5), (cx + 46 + 4 * 68 - 3, y(CORE) + 76), 1.0)
    p.groove((e, y(STATS) + 5), (e, h), 1.4)
    by = y(CORE) + 47
    c.solid(c.circle(lc, by, 42.2), STEEL, 1.6, 4.2, 3.0); c.solid(c.circle(lc, by, 38.2), LINE, 20, 0, .05, 0)
    c.hgt = np.where(c.circle(lc, by, 38.2) > 0, .5, c.hgt)
    p.shoe(x0, y(TOP), 1); p.shoe(x1, y(CORE), -1)
    p.lamp(cx + 46, y(CORE) + 1.2, 4 * 68 - 8, 1.5); p.lamp(ix + 32, y(TOP) + 1.2, 141, 1.5)
    p.save('body')


def frame(name, mw, mh, left):
    """The minimap's frame: 5 px of metal on the two open sides, 3 px to the screen's edges."""
    w, h = M + 5 + mw + 3, M + 5 + mh + 3; B = 12
    if left:
        r = w - M; poly = [(-B, h + B), (-B, M), (r - 12, M), (r, M + 12), (r, h + B)]; mx = 3
    else:
        poly = [(M, h + B), (M, M + 12), (M + 12, M), (w + B, M), (w + B, h + B)]; mx = M + 5
    p = Piece(w, h, [poly])
    p.well(mx - 1, M + 4, mw + 2, mh + 2, 3)
    p.shoe(r if left else M, M, -1 if left else 1, 34, 10)
    p.lamp(30 if left else M + 46, M + 1.3, mw - 70, 1.5)
    if mh >= 130: p.lamp(r - 2.8 if left else M + 1.3, M + 46, 1.5, mh - 90)
    p.save(name)


def rail(name, lit):
    """Low link along the screen's edge. Both ends tuck 4 px behind what they join."""
    w, h = 150, 14 + M; B = h + 12
    p = Piece(w, h, [[(-12, B), (-12, h - 14), (4, h - 14), (13, h - 5), (w - 13, h - 5), (w - 4, h - 14), (w + 12, h - 14), (w + 12, B)]])
    if lit: p.lamp(26, h - 2.6, w - 52, 2.0, 1.)
    p.save(name)


def bridge():
    w, h = 40, CORE + M
    Piece(w, h, [[(-12, h + 12), (-12, M), (w + 12, M), (w + 12, h + 12)]]).save('bridge')


PIECES = {'body': body, 'map_right': lambda: frame('map_right', 230, 230, False), 'map_left': lambda: frame('map_left', 230, 230, True),
          'strip_right': lambda: frame('strip_right', 270, 96, False), 'strip_left': lambda: frame('strip_left', 270, 96, True),
          'rail': lambda: rail('rail', False), 'rail_lit': lambda: rail('rail_lit', True), 'bridge': bridge}
for name in sys.argv[1:] or PIECES: PIECES[name]()
