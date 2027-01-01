"""Draws every part of the ship panel style (metal frames, buttons, fields) into
one picture, and writes where each part sits in it.

    python3 tools/ship_style/build.py      from the repo root, about a minute

Out: art/ui/ship/ship_ui.png (2 px per design px) and core/ship_parts.gd.
core/ship_box.gd stretches the parts as nine slices. To change the look, change
the shapes here; never paint on the PNG. Violet is the ship's own light and is
never clickable, cyan is clickable, hovered or chosen."""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from sculpt import *
from concurrent.futures import ProcessPoolExecutor
from PIL import Image

WHITE = np.ones(3)
J = {}   # name -> (function, args, slice (l, t, r, b) in design px)
def job(name, sl, f, *a, **k): J[name] = (f, a, k, (sl,) * 4 if np.isscalar(sl) else sl)

def bolt(c, x, y, r=2.6):
    c.cut(c.circle(x, y, r + 1), GUN*.6, 1.4, .8, 0)
    c.solid(c.circle(x, y, r), STEEL_HI, 5.2, 1.5, 1.5)
    c.cut(np.minimum(c.cbox(x - r, y - .5, x + r, y + .5), c.circle(x, y, r - .6)), GUN, .8, .3, 0)

def frame(c, W, H, t, cham, rail=STEEL_DK, rise=3.2, k=.55, lamp=False):
    """Steel rail around dark glass. The light inside it is its own part, so a
    window can be lit in any color."""
    o = c.cbox(1, 1, W-1, H-1, cham); inn = o - t
    if lamp: c.light(np.minimum(inn, 1.1 - inn), WHITE, k, 3.2, .55); return o, inn
    c.solid(o, LINE, -3, .1, .1, 0); c.solid(o - 1, rail, 0, rise, t*.42)
    c.solid(inn + 1.4, LINE, 20, 0, .1, 0); c.hgt = np.where(inn + 1.4 > 0, -1.5, c.hgt)
    c.a = np.where(inn > 0, 0, c.a)    # the glass is drawn by the game, in the color a screen asks for
    return o, inn

def panel(lamp):
    c = Canvas(96, 96); o, _ = frame(c, 96, 96, 7, 15, k=.62, lamp=lamp)
    if not lamp:
        for s in (0, 1):
            x = c.x if s == 0 else 96 - c.x; y = c.y if s == 0 else 96 - c.y
            c.solid(np.minimum.reduce([o - .9, 9.2 - o, 29 - x - .5*np.minimum(y, 10), 29 - y - .5*np.minimum(x, 10)]), STEEL, 1.2, 3.2, 2.2)
    return c.lamps() if lamp else c.pixels()

def window(lamp):
    W = 160; c = Canvas(W, W); o, _ = frame(c, W, W, 12, 26, rise=4.4, k=.66, lamp=lamp)
    if not lamp: c.cut(np.minimum(o - 5.4, 6.9 - o), GUN*.55, 1.4, .6, 0)
    for sx in (0, 1):
        for sy in (0, 1):
            x = W - c.x if sx else c.x; y = W - c.y if sy else c.y; big = sx == sy; L = 60 if big else 40
            slit = np.minimum.reduce([o - 7.2, 9.6 - o, 21 - np.abs(x - y), 60 - x, 60 - y])
            if lamp:
                if big: c.light(slit, WHITE, 1., 5, .9)
                continue
            c.solid(np.minimum.reduce([o - .9, (17 if big else 14) - o, L - x - .55*np.minimum(y, 20), L - y - .55*np.minimum(x, 20)]), STEEL, 1.6, 4.2, 2.6)
            if big:
                c.cut(slit + 1.3, LINE, 1.6, .8, 0)
                for bx, by in ((40, 9), (9, 40)): bolt(c, W - bx if sx else bx, W - by if sy else by)
            else: bolt(c, W - 15.5 if sx else 15.5, W - 15.5 if sy else 15.5, 2.3)
    return c.lamps() if lamp else c.pixels()

def button(body_t, body_b, edge, lamp, k, glow=0., press=0., hot=0., W=72, H=64, lampw=3.2):
    """Raised plate in a steel collar, with a lamp down the left side."""
    c = Canvas(W, H); o = c.cbox(1, 1, W-1, H-1, (12, 5, 12, 5))
    c.solid(o, LINE, -4, .1, .1, 0); c.solid(o - 1, edge, -1, 2.6, 1.9); c.solid(o - 4.2, LINE, 1.7, .05, .05, 0)
    b = o - 5.2; c.hgt = np.where(o - 4.2 > 0, -1.2, c.hgt); c.solid(b, body_t, -1 - press*2, 3.2 - press*1.4, 2.4)
    t = np.clip((c.y - 6)/(H - 12), 0, 1)[..., None]; c.alb = np.where((b > 0)[..., None], body_t*(1-t) + body_b*t, c.alb)
    if k:
        l = np.minimum.reduce([c.x - 10.5, 10.5 + lampw - c.x, c.y - 15, H - 15 - c.y])
        c.cut(l + 1.2, LINE, 1.2, .6, 0); c.light(l, lamp, k, 5, .75 + hot*.5)
    if glow: c.light(np.minimum(o - 3.0, 4.6 - o), lamp, glow, 3.4, .9)
    return c.pixels()

def small(body_t, body_b, edge, lamp, glow=0., press=0.):
    """The same plate for buttons under 46 px: thinner collar, no lamp."""
    W, H = 48, 40; c = Canvas(W, H); o = c.cbox(.5, .5, W-.5, H-.5, (7.5, 3.5, 7.5, 3.5))
    c.solid(o, LINE, -3, .1, .1, 0); c.solid(o - .8, edge, -1, 1.8, 1.3); c.solid(o - 2.5, LINE, 1, .05, .05, 0)
    b = o - 3.1; c.hgt = np.where(o - 2.5 > 0, -1, c.hgt); c.solid(b, body_t, -1 - press, 2 - press*.9, 1.5)
    t = np.clip((c.y - 4)/(H - 8), 0, 1)[..., None]; c.alb = np.where((b > 0)[..., None], body_t*(1-t) + body_b*t, c.alb)
    if glow: c.light(np.minimum(o - 1.7, 2.9 - o), lamp, glow, 2.2, .7)
    return c.pixels()

def primary(t, b, g, p, W=104, H=88):
    """The one main action on a screen: lit cyan core in a steel collar."""
    c = Canvas(W, H); o = c.cbox(1, 1, W-1, H-1, (20, 8, 20, 8))
    c.solid(o, LINE, -4, .1, .1, 0); c.solid(o - 1, STEEL if not g or p else STEEL_HI, 0, 3.8, 3)
    for s in (0, 1):
        x = W - c.x if s else c.x; y = H - c.y if s else c.y
        c.solid(np.minimum.reduce([o - .9, 9.5 - o, 38 - x, 38 - y]), STEEL_HI, 1.4, 3.4, 2.2)
    c.solid(o - 6.6, LINE, 20, 0, .05, 0); c.hgt = np.where(o - 6.6 > 0, -2, c.hgt)
    core = o - 7.8; c.solid(core, hexc(t), -2, 2.6 - p, 2.2, .45)
    k = np.clip((c.y - 8)/(H - 16), 0, 1)[..., None]; c.alb = np.where((core > 0)[..., None], hexc(t)*(1-k) + hexc(b)*k, c.alb)
    c.halo += blur((np.minimum(o - 5.6, 8.4 - o) > 0)*1., 2.4)[..., None]*CYAN*(.55 + g*.6)
    return c.pixels()

def primary_small(t, b, g, p):
    W, H = 48, 40; c = Canvas(W, H); o = c.cbox(.5, .5, W-.5, H-.5, (8.5, 3.5, 8.5, 3.5))
    c.solid(o, LINE, -3, .1, .1, 0); c.solid(o - .8, STEEL_HI if g else STEEL, 0, 2.2, 1.6); c.solid(o - 3.1, LINE, 20, 0, .05, 0)
    c.hgt = np.where(o - 3.1 > 0, -1.5, c.hgt); core = o - 3.9; c.solid(core, hexc(t), -1.5, 1.8 - p*.8, 1.5, .45)
    k = np.clip((c.y - 4)/(H - 8), 0, 1)[..., None]; c.alb = np.where((core > 0)[..., None], hexc(t)*(1-k) + hexc(b)*k, c.alb)
    c.halo += blur((np.minimum(o - 2.6, 4.4 - o) > 0)*1., 1.6)[..., None]*CYAN*(.4 + g*.5)
    return c.pixels()

def card(rail, k, glow):
    """Frame only: goes over art (Voyager cards, skins)."""
    W, H = 72, 72; c = Canvas(W, H); o = c.cbox(1, 1, W-1, H-1, (14, 6, 14, 6))
    c.solid(o, LINE, -3, .1, .1, 0); c.solid(o - 1, rail, 0, 2.6, 2)
    for s in (0, 1):
        x = W - c.x if s else c.x; y = H - c.y if s else c.y
        c.solid(np.minimum.reduce([o - .9, 7 - o, 24 - x, 24 - y]), STEEL if k == 0 else STEEL_HI, 1, 2.6, 1.8)
    hole = o - 5.2
    if k: c.light(np.minimum(hole + .2, 1.5 - hole), CYAN, k, glow, .9)
    c.a = np.where(hole > (1.5 if k else 0), 0, c.a)
    return c.pixels()

def mask(W, cham, in_by):
    """A cut-corner shape in white: the glass in a frame, the art on a card."""
    c = Canvas(W, W); A = np.clip((c.cbox(1, 1, W-1, W-1, cham) - in_by) * SS, 0, 1)
    A = A.reshape(W*2, 2, W*2, 2).mean((1, 3)); return np.ones(A.shape + (3,)), A

def inset():
    c = Canvas(36, 36); o = c.cbox(0, 0, 36, 36, 6); c.solid(o, hexc('2B3652'), 0, .1, .1, 0)
    c.solid(o - 1, WELL, .2, 0, .1, 0, 0, .9); c.tint(np.minimum(o - 1, 3 - o) * (c.y < 18), LINE, .7); return c.pixels()

def slot(e, l, k):
    c = Canvas(40, 40); o = c.cbox(1, 1, 39, 39, 8); c.solid(o, LINE, -3, .1, .1, 0); c.solid(o - 1, e, 0, 2.4, 1.8)
    c.solid(o - 4.4, WELL, 20, 0, .1, 0); c.hgt = np.where(o - 4.4 > 0, -2, c.hgt)
    if k: c.light(np.minimum(o - 3.6, 5 - o), l, k, 2.6, .8)
    return c.pixels()

def field(e, k):
    """Text boxes and dropdowns: a dark well with a thin steel lip."""
    c = Canvas(36, 36); o = c.cbox(.5, .5, 35.5, 35.5, 6); c.solid(o, LINE, -3, .1, .1, 0); c.solid(o - .8, e, 0, 1.6, 1.1)
    c.solid(o - 2.5, WELL, 20, 0, .1, 0); c.hgt = np.where(o - 2.5 > 0, -1.5, c.hgt)
    if k: c.light(np.minimum(o - 1.7, 2.9 - o), CYAN, k, 2, .6)
    return c.pixels()

def bar():
    c = Canvas(28, 18); o = c.cbox(0, 0, 28, 18, 5); c.solid(o, LINE, -2, .1, .1, 0); c.solid(o - 1, STEEL_DK, 0, 2, 1.4)
    c.solid(o - 3.4, WELL, 20, 0, .1, 0); c.hgt = np.where(o - 3.4 > 0, -1.5, c.hgt); return c.pixels()

def fill():
    """Bar filling in grays: the game colors it."""
    c = Canvas(8, 12); o = c.cbox(-9, 0, 17, 12, 0); c.solid(o, WHITE, 0, .1, .1, 0)
    c.shade_y(o, WHITE, WHITE*.66, 0, 12); c.tint(np.minimum(c.y - 1, 2.6 - c.y), WHITE, .7); return c.pixels()

def title():
    """Name plate on a window's top edge."""
    W, H = 104, 56; c = Canvas(W, H); o = c.poly([(1, 1), (W-1, 1), (W-25, H-1), (25, H-1)])
    c.solid(o, LINE, -3, .1, .1, 0); c.solid(o - 1, STEEL, 0, 4, 3); c.solid(o - 6, LINE, 20, 0, .1, 0)
    c.hgt = np.where(o - 6 > 0, -1.5, c.hgt); c.solid(o - 7, hexc('1E2842'), -1.5, 1.4, 1.6)
    c.light(np.minimum(np.minimum(c.y - (H - 5.2), H - 3 - c.y), np.minimum(c.x - 44, W - 44 - c.x)), VIOLET, .9, 4, .8); return c.pixels()

def divider():
    c = Canvas(160, 8); c.solid(np.minimum(c.y - 3, 5 - c.y), STEEL_DK, 0, 1, .6)
    c.solid(c.cbox(0, 1, 26, 7, (0, 0, 5, 0)), STEEL, 1, 1.6, 1.2); rgb, a = c.pixels()
    x = np.arange(a.shape[1]) / 2; return rgb, a * np.clip(1 - np.maximum(0, x - 26) / 134, 0, 1)

def badge():
    c = Canvas(28, 26); o = c.cbox(.5, .5, 27.5, 25.5, (7, 3, 7, 3)); c.solid(o, LINE, -2, .1, .1, 0); c.solid(o - 1, STEEL, 0, 1.8, 1.3)
    c.solid(o - 2.9, hexc('18213A'), 20, 0, .1, 0); c.hgt = np.where(o - 2.9 > 0, -.5, c.hgt); return c.pixels()

def knob(hot):
    c = Canvas(22, 30); o = c.cbox(1, 1, 21, 29, 5); c.solid(o, LINE, -2, .1, .1, 0); c.solid(o - 1.2, STEEL_HI if hot else STEEL, 0, 3, 3)
    c.cut(np.minimum(1.6 - np.abs(c.x - 11), 8 - np.abs(c.y - 15)), LINE, .8, .5, 0); c.light(np.minimum(.9 - np.abs(c.x - 11), 7.2 - np.abs(c.y - 15)), CYAN, .7 + .5*hot, 3, .6)
    return c.pixels()

def check(on, dim):
    c = Canvas(22, 22); o = c.cbox(.5, .5, 21.5, 21.5, 5); c.solid(o, LINE, -3, .1, .1, 0); c.solid(o - .8, STEEL_DK if dim else STEEL, 0, 1.8, 1.3)
    c.solid(o - 3, WELL, 20, 0, .1, 0); c.hgt = np.where(o - 3 > 0, -1.5, c.hgt)
    if on: c.light(o - 5.4, CYAN, .4 if dim else 1, 0 if dim else 2.4, .7)
    return c.pixels()

def soft(spread, size=96):
    """A blurred box in white: shadows behind windows, glow around buttons."""
    c = Canvas(size, size); A = blur((c.cbox(spread*2, spread*2, size - spread*2, size - spread*2, 8) > 0)*1., spread)
    A = A.reshape(size*2, 2, size*2, 2).mean((1, 3)); return np.ones(A.shape + (3,)), A

B = lambda *a, **k: (button, a, k)
job('panel', 32, panel, 0); job('panel_lamp', 32, panel, 1); job('window', 64, window, 0); job('window_lamp', 64, window, 1)
STATES = dict(button=(hexc('33405F'), hexc('1E2840'), STEEL, VIOLET, .55), button_hover=(hexc('3F567F'), hexc('24385A'), STEEL_HI, CYAN, 1., 1., 0, 1),
    button_down=(hexc('1E2C47'), hexc('1B2740'), STEEL, CYAN, .8, .6, 1), button_on=(hexc('1F4562'), hexc('14293F'), STEEL_HI, CYAN, 1., .75),
    button_off=(hexc('1C2436'), hexc('171E2E'), hexc('323C55'), VIOLET, 0))
for n, a in STATES.items(): job(n, 24, button, *a)
for n, a in dict(small=(hexc('2F3B58'), hexc('1D273E'), STEEL, CYAN), small_hover=(hexc('3F567F'), hexc('24385A'), STEEL_HI, CYAN, .9),
    small_down=(hexc('1E2C47'), hexc('1B2740'), STEEL, CYAN, .5, 1), small_on=(hexc('1F4562'), hexc('14293F'), STEEL_HI, CYAN, .7),
    small_off=(hexc('1A2233'), hexc('161D2C'), hexc('323C55'), CYAN)).items(): job(n, 12, small, *a)
for n, a in dict(primary=('7AD8FF', '2F9FDB', 0, 0), primary_hover=('B5EAFF', '4FC3F7', 1, 0), primary_down=('3BA9E0', '2A86BC', .6, 1)).items(): job(n, 38, primary, *a)
for n, a in dict(psmall=('6CCFF9', '37A7E2', 0, 0), psmall_hover=('A9E5FF', '4FC3F7', 1, 0), psmall_down=('3BA9E0', '2A86BC', .5, 1)).items(): job(n, 13, primary_small, *a)
for n, a in dict(card=(STEEL_DK, 0, 0), card_hover=(STEEL, .9, 4), card_on=(STEEL_HI, 1.15, 5)).items(): job(n, 28, card, *a)
job('card_mask', 28, mask, 72, (14, 6, 14, 6), 2.5); job('panel_glass', 32, mask, 96, 15, 5); job('window_glass', 64, mask, 160, 26, 8); job('inset', 12, inset)
for n, a in dict(slot=(STEEL_DK, VIOLET, 0), slot_ready=(STEEL, CYAN, .9), slot_gold=(STEEL, GOLD, .9)).items(): job(n, 14, slot, *a)
job('field', 12, field, STEEL_DK, 0); job('field_hover', 12, field, STEEL, 0); job('field_on', 12, field, STEEL, .9)
job('bar', (8, 7, 8, 7), bar); job('fill', 0, fill); job('title', (44, 0, 44, 0), title); job('divider', (28, 0, 0, 0), divider); job('badge', 9, badge)
job('knob', 0, knob, 0); job('knob_hover', 0, knob, 1)
for n, a in dict(check=(0, 0), check_on=(1, 0), check_off=(0, 1), check_on_off=(1, 1)).items(): job(n, 0, check, *a)
job('soft', 40, soft, 10)

def run(n): f, a, k, _ = J[n]; return n, f(*a, **k)

if __name__ == '__main__':
    with ProcessPoolExecutor() as ex: pics = dict(ex.map(run, J))
    # shelf packing, tallest first, 4 px apart so neighbors never bleed in
    W = 1280; x = y = row = 4; at = {}
    for n in sorted(pics, key=lambda n: (-pics[n][1].shape[0], n)):
        h, w = pics[n][1].shape
        if x + w + 4 > W: x = 4; y += row + 4; row = 0
        at[n] = (x, y, w, h); x += w + 4; row = max(row, h)
    H = -(-(y + row + 4) // 4) * 4; sheet = np.zeros((H, W, 4))
    for n, (rgb, a) in pics.items(): x, y, w, h = at[n]; sheet[y:y+h, x:x+w] = np.dstack([rgb, a])
    os.makedirs('art/ui/ship', exist_ok=True)
    Image.fromarray((np.clip(sheet, 0, 1)*255 + .5).astype('uint8'), 'RGBA').save('art/ui/ship/ship_ui.png', optimize=True)
    out = ['class_name ShipParts', '## Where each part of the ship panel style sits in art/ui/ship/ship_ui.png.',
           '## Written by tools/ship_style/build.py: change the shapes there, not this file.', '',
           '## Part name: its place in the picture (px, 2 per design px), then how much of each', '## side never stretches: left, top, right, bottom (design px).', 'const PARTS := {']
    for n in J: out.append('\t&"%s": [Rect2(%d, %d, %d, %d), Vector4(%g, %g, %g, %g)],' % ((n,) + at[n] + J[n][3]))
    open('core/ship_parts.gd', 'w').write('\n'.join(out + ['}']) + '\n'); print(W, H, len(J), 'parts')
