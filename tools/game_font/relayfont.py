"""Draws Relay Gate, the game's own font (art/fonts/RelayGate-*.ttf).

Every glyph is a list of centre-line strokes described here in numbers; nothing
is traced from or based on another font's outlines. Change a letter in draw(),
run this, copy the SemiBold and Bold files to art/fonts and look at a few
screens. Ring and Handoff are the two directions Ryan didn't pick (12/31).

  pip install fonttools skia-pathops
  python3 tools/game_font/relayfont.py <outdir> [gate ring handoff]
"""
import sys, os, math
import pathops
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString

H = 700          # cap and figure height
BIG = 4000


class Style:
    def __init__(self, **k): self.__dict__.update(k)


class G:
    """Collects strokes for one glyph. y is squeezed so horizontals come out thinner."""
    def __init__(g, st, w):
        g.st, g.w, g.s, g.t = st, w, st.s, st.t
        g.path = pathops.Path()
        g.L, g.R = g.s / 2, w - g.s / 2
        g.B, g.T = g.t / 2, H - g.t / 2
        g.X = st.x - g.t / 2           # x-height bar
        g.C = w / 2

    def _add(g, p, op=pathops.PathOp.UNION):
        g.path = pathops.op(g.path, p, op, fix_winding=True)

    def stroke(g, pts, closed=False, clip=None, s=None, t=None):
        s = s or g.s; t = t or g.t
        k = t / s
        p = pathops.Path(); pen = p.getPen()
        n = len(pts); out = []
        for i, q in enumerate(pts):
            x, y = q[0], q[1]
            c = q[2] if len(q) > 2 else 0
            if not c or (not closed and i in (0, n - 1)):
                out.append(('l', (x, y))); continue
            a, b = pts[i - 1], pts[(i + 1) % n]
            cx, cy = c if isinstance(c, tuple) else (c, c)
            def toward(o):
                dx, dy = o[0] - x, o[1] - y
                d = math.hypot(dx, dy) or 1
                r = cx if abs(dx) > abs(dy) else cy
                # leave room for the neighbour's own corner
                nb = len(o) > 2 and o[2] and not (not closed and (o is pts[0] or o is pts[-1]))
                r = min(r, d / 2 if nb else d)
                if not g.st.round and not closed and (o is pts[0] or o is pts[-1]): r = min(r, d * .62)  # keep a straight end
                return x + dx / d * r, y + dy / d * r
            p1, p2 = toward(a), toward(b)
            if g.st.round:
                q_ = g.st.k
                out.append(('l', p1))
                out.append(('c', (p1[0] + (x - p1[0]) * q_, p1[1] + (y - p1[1]) * q_),
                            (p2[0] + (x - p2[0]) * q_, p2[1] + (y - p2[1]) * q_), p2))
            else:
                out += [('l', p1), ('l', p2)]
        f = lambda z: (z[0], z[1] / k)
        last = None
        for i, o in enumerate(out):
            if i == 0:
                pen.moveTo(f(o[1])); last = o[1]
            elif o[0] == 'l':
                if math.hypot(o[1][0] - last[0], o[1][1] - last[1]) > .5: pen.lineTo(f(o[1]))
                last = o[1]
            else:
                pen.curveTo(*[f(z) for z in o[1:]]); last = o[-1]
        pen.closePath() if closed else pen.endPath()
        p.stroke(s, pathops.LineCap.BUTT_CAP, pathops.LineJoin.MITER_JOIN, 12)
        p.convertConicsToQuads()
        p = p.transform(1, 0, 0, k, 0, 0)
        p.simplify(fix_winding=True)
        if clip:
            p = pathops.op(p, box(*clip), pathops.PathOp.INTERSECTION, fix_winding=True)
        g._add(p); return g

    def cut(g, pts): g._add(poly(pts), pathops.PathOp.DIFFERENCE); return g
    def fill(g, pts): g._add(poly(pts)); return g
    def band(g, *strokes, y0=0, y1=H, x0=-BIG, x1=BIG, **k):
        for a in strokes: g.stroke(a, clip=(x0, y0, x1, y1), **k)
        return g
    def dot(g, cx, y, d=None):
        d = d or g.s * 1.16
        if g.st.round and g.st.dotround:
            r = d / 2; q = r * .5523; p = pathops.Path(); n = p.getPen(); cy = y + r
            n.moveTo((cx + r, cy)); n.curveTo((cx + r, cy + q), (cx + q, cy + r), (cx, cy + r))
            n.curveTo((cx - q, cy + r), (cx - r, cy + q), (cx - r, cy)); n.curveTo((cx - r, cy - q), (cx - q, cy - r), (cx, cy - r))
            n.curveTo((cx + q, cy - r), (cx + r, cy - q), (cx + r, cy)); n.closePath(); g._add(p)
        elif g.st.name == 'gate':
            n = d * .3
            g.fill([(cx - d/2, y), (cx + d/2, y), (cx + d/2, y + d - n), (cx + d/2 - n, y + d), (cx - d/2, y + d)])
        else: g._add(box(cx - d/2, y, cx + d/2, y + d))
        return g


def poly(pts):
    p = pathops.Path(); n = p.getPen(); n.moveTo(pts[0])
    for q in pts[1:]: n.lineTo(q)
    n.closePath(); return p
def box(a, b, c, d): return poly([(a, b), (c, b), (c, d), (a, d)])


def ext(a, b, d=300):
    """The line a-b made longer at both ends, to be clipped flat."""
    dx, dy = b[0] - a[0], b[1] - a[1]; m = math.hypot(dx, dy)
    return [(a[0] - dx / m * d, a[1] - dy / m * d), (b[0] + dx / m * d, b[1] + dy / m * d)]


def draw(st):
    """name -> (G, left side kind, right side kind). Side kinds: s straight, r round, o open, d diagonal."""
    out = {}
    W = lambda f: round(f * st.wf)
    ck = st.corner           # corner size by place: tl tr bl br
    o = st.over              # overshoot of round letters
    def put(ch, g, l='s', r='s'): out[ch] = (g, l, r); return g
    def cc(w, h, pos):       # corner for a bowl w wide and h high (centre line)
        return ck(w, h, pos)
    def bowl(g, x0, y0, x1, y1, sq=''):
        """A closed bowl; sq lists the corners that stay square."""
        w, h = x1 - x0, y1 - y0
        P = {'bl': (x0, y0), 'tl': (x0, y1), 'tr': (x1, y1), 'br': (x1, y0)}
        g.stroke([P[k] if k in sq.split() else (*P[k], cc(w, h, k)) for k in ('bl', 'tl', 'tr', 'br')], closed=True)
    def cap(f): return G(st, W(f))
    x = st.x
    a_ = st.ap               # how far the open ends of C S 2 3 come round

    # ---------------- capitals
    g = put('A', cap(620), 'd', 'd')
    if st.name == 'gate':
        c = g.w * .3
        out['A'] = (g, 's', 's')
        g.stroke([(g.L, 0), (g.L, g.T, (c, c * 1.25)), (g.R, g.T, (c, c * 1.25)), (g.R, 0)])
        g.stroke([(g.L, H * .3), (g.R, H * .3)])
    else:
        q = g.s * .56
        g.band(ext((g.s * .55, 0), (g.C - q * .42, H)), ext((g.w - g.s * .55, 0), (g.C + q * .42, H)))
        g.stroke([(g.w * .24, H * .235), (g.w * .76, H * .235)])
    g = put('B', cap(590), 's', 'r'); m = H * .52; r2 = g.R - g.w * .05
    bowl(g, g.L, m, r2, g.T, 'bl tl'); bowl(g, g.L, g.B, g.R, m, 'bl tl')
    def cee(g, y0, y1, hgt):
        w, h = g.R - g.L, y1 - y0
        g.stroke([(g.R, y1 - a_ * hgt), (g.R, y1, cc(w, h, 'tr')), (g.L, y1, cc(w, h, 'tl')), (g.L, y0, cc(w, h, 'bl')), (g.R, y0, cc(w, h, 'br')), (g.R, y0 + a_ * hgt)])
    def ringcut(g, y0, y1):  # blade-cut opening of the round letters
        cy = (y0 + y1) / 2; hh = (y1 - y0)
        g.cut([(g.C + g.w * .1, cy), (g.C + g.w * .75, cy + hh * .36), (g.C + g.w * .9, cy - hh * .30)])
    g = put('C', cap(600), 'r', 'o')
    if st.name == 'ring': bowl(g, g.L, g.B - o, g.R, g.T + o); ringcut(g, 0, H)
    else: cee(g, g.B, g.T, H)
    g = put('D', cap(620), 's', 'r'); bowl(g, g.L, g.B, g.R, g.T, 'bl tl')
    g = put('E', cap(530), 's', 'o'); g.stroke([(g.w, g.T), (g.L, g.T), (g.L, g.B), (g.w, g.B)]); g.stroke([(g.L, H * .515), (g.w * .92, H * .515)])
    g = put('F', cap(515), 's', 'o'); g.stroke([(g.w, g.T), (g.L, g.T), (g.L, 0)]); g.stroke([(g.L, H * .475), (g.w * .92, H * .475)])
    g = put('G', cap(630), 'r', 's'); mg = H * .45
    if st.name == 'ring':
        bowl(g, g.L, g.B - o, g.R, g.T + o)
        g.cut([(g.C + g.w * .1, H * .5), (g.C + g.w * .75, H * .86), (g.C + g.w * .9, mg + g.t / 2 - 1), (g.C, mg + g.t / 2 - 1)])
        g.stroke([(g.C + g.w * .04, mg), (g.w - g.s * .1, mg)])
        out['G'] = (g, 'r', 'r')
    else:
        w, h = g.R - g.L, g.T - g.B
        g.stroke([(g.R, g.T - a_ * H * .8), (g.R, g.T, cc(w, h, 'tr')), (g.L, g.T, cc(w, h, 'tl')), (g.L, g.B, cc(w, h, 'bl')), (g.R, g.B, cc(w, h, 'br')), (g.R, mg), (g.C + g.w * .05, mg)])
    g = put('H', cap(630)); g.stroke([(g.L, 0), (g.L, H)]); g.stroke([(g.R, 0), (g.R, H)]); g.stroke([(g.L, H * .515), (g.R, H * .515)])
    g = put('I', G(st, st.s)); g.stroke([(g.C, 0), (g.C, H)])
    g = put('J', cap(500), 'o', 's'); w = g.R - g.L; g.stroke([(g.R, H), (g.R, g.B - o, cc(w, H, 'br')), (g.L, g.B - o, cc(w, H, 'bl')), (g.L, H * .27)])
    def kay(g, a, b, c, e, h, stem):
        g.band(ext(c, e), y1=h)
        m = (b[1] - a[1]) / (b[0] - a[0]); f = lambda X: a[1] + m * (X - a[0])
        g.cut([(-BIG, f(-BIG)), (BIG, f(BIG)), (-BIG, BIG)])      # the leg starts at the arm's centre line
        g.cut([(-BIG, -BIG), (g.L, -BIG), (g.L, BIG), (-BIG, BIG)])
        g.band(ext(a, b), x0=g.L, y1=h); g.stroke([(g.L, 0), (g.L, stem)])
    g = put('K', cap(610), 's', 'd'); j = (g.s * 1.05, H * .39)
    kay(g, j, (g.w - g.s * .62, H), (g.w * .43, H * .56), (g.w - g.s * .56, 0), H, H)
    g = put('L', cap(500), 's', 'o'); g.stroke([(g.L, H), (g.L, g.B), (g.w, g.B)])
    g = put('M', cap(760)); g.stroke([(g.L, 0), (g.L, H)]); g.stroke([(g.R, 0), (g.R, H)]); v = H * .30
    g.band(ext((g.s * .55, H), (g.C, v)), x0=0, x1=g.C, y0=v * .6); g.band(ext((g.w - g.s * .55, H), (g.C, v)), x0=g.C, x1=g.w, y0=v * .6)
    g = put('N', cap(640)); g.stroke([(g.L, 0), (g.L, H)]); g.stroke([(g.R, 0), (g.R, H)]); g.band(ext((g.s * .55, H), (g.w - g.s * .55, 0)), x0=0, x1=g.w)
    g = put('O', cap(650), 'r', 'r'); bowl(g, g.L, g.B - o, g.R, g.T + o)
    g = put('P', cap(580), 's', 'r'); mp = H * .4; bowl(g, g.L, mp, g.R, g.T, 'bl tl'); g.stroke([(g.L, 0), (g.L, H)])
    g = put('Q', cap(650), 'r', 'r'); bowl(g, g.L, g.B - o, g.R, g.T + o)
    g.band(ext((g.w * .56, H * .30), (g.w * .97, -H * .03)), y0=0 if st.name == 'gate' else -H * .05, y1=H * .3)
    g = put('R', cap(600), 's', 'd'); mp = H * .42; bowl(g, g.L, mp, g.R - g.w * .02, g.T, 'bl tl'); g.stroke([(g.L, 0), (g.L, H)])
    if st.name == 'gate':
        out['R'] = (g, 's', 's'); g.stroke([(g.L, mp), (g.R, mp, g.w * .24), (g.R, 0)])
    else: g.band(ext((g.w * .47, mp), (g.w - g.s * .56, 0)), y1=mp)
    def ess(g, y0, y1, hgt, m):
        w = g.R - g.L; up, lo = y1 - m, m - y0
        g.stroke([(g.R, y1 - st.sa * hgt), (g.R, y1, cc(w, up, 'tr')), (g.L, y1, cc(w, up, 'tl')), (g.L, m, cc(w, up, 'bl')),
                  (g.R, m, cc(w, lo, 'tr')), (g.R, y0, cc(w, lo, 'br')), (g.L, y0, cc(w, lo, 'bl')), (g.L, y0 + st.sa * hgt)])
    g = put('S', cap(570), 'o', 'o'); ess(g, g.B - o, g.T + o, H, H * .515)
    g = put('T', cap(560), 'd', 'd'); g.stroke([(0, g.T), (g.w, g.T)]); g.stroke([(g.C, 0), (g.C, H)])
    g = put('U', cap(620)); w = g.R - g.L; g.stroke([(g.L, H), (g.L, g.B - o, cc(w, H, 'bl')), (g.R, g.B - o, cc(w, H, 'br')), (g.R, H)])
    def vee(g, h, s=None):
        q = g.s * .24
        g.band(ext((g.s * .55, h), (g.C - q, 0)), ext((g.w - g.s * .55, h), (g.C + q, 0)), y1=h)
    g = put('V', cap(620), 'd', 'd'); vee(g, H)
    def dub(g, h, top):
        q = g.s * .2; a1, a2 = g.w * .28, g.w * .72; e = g.s * .52
        g.band(ext((e, h), (a1 - q, 0)), ext((g.w - e, h), (a2 + q, 0)), y1=h)
        g.band(ext((a1 + q, 0), (g.C - q * .6, h * top)), ext((a2 - q, 0), (g.C + q * .6, h * top)), y1=h * top)
    g = put('W', cap(900), 'd', 'd'); dub(g, H, .86)
    g = put('X', cap(620), 'd', 'd'); e = g.s * .6; g.band(ext((e, 0), (g.w - e, H)), ext((e, H), (g.w - e, 0)))
    g = put('Y', cap(610), 'd', 'd'); e = g.s * .58; ym = H * .37
    g.band(ext((e, H), (g.C, ym - 30), 200), y0=ym - 60, x1=g.C); g.band(ext((g.w - e, H), (g.C, ym - 30), 200), y0=ym - 60, x0=g.C); g.stroke([(g.C, 0), (g.C, ym + 10)])
    def zed(g, h):
        t = g.t; g.stroke([(0, h - t / 2), (g.w, h - t / 2)]); g.stroke([(0, t / 2), (g.w, t / 2)])
        g.band(ext((g.s * .68, t * .4), (g.w - g.s * .68, h - t * .4)), y0=0, y1=h, x0=0, x1=g.w)
    g = put('Z', cap(570), 'o', 'o'); zed(g, H)

    # ---------------- lowercase
    def low(f): return G(st, W(f))
    def shoulder(g, x0, x1, top=None):
        w = x1 - x0; top = g.X + o if top is None else top
        g.stroke([(x0, top), (x1, top, cc(w, x * .8, 'tr')), (x1, 0)]) if not st.round else \
        g.stroke([(x0, x * .52), (x0, top, cc(w, x * .8, 'tl')), (x1, top, cc(w, x * .8, 'tr')), (x1, 0)])
    g = put('a', low(520), 'o', 's'); w = g.R - g.L; am = x * .56
    g.stroke([(g.L + g.w * .02, g.X + o), (g.R, g.X + o, cc(w, x * .8, 'tr')), (g.R, 0)]) if not st.round else \
        g.stroke([(g.L + g.w * .03, x * .74), (g.L + g.w * .03, g.X + o, cc(w, x * .5, 'tl')), (g.R, g.X + o, cc(w, x * .7, 'tr')), (g.R, 0)])
    g.stroke([(g.R, am), (g.L, am, cc(w, am, 'tl')), (g.L, g.B - o, cc(w, am, 'bl')), (g.R, g.B - o)] if not st.round else
             [(g.R, am), (g.L, am, (w * .5, am * .5)), (g.L, g.B - o, (w * .5, am * .5)), (g.R, g.B - o, (w * .5, am * .5)), (g.R, am * .7)])
    def stemmed(ch, side, y0, y1, l, r):
        g = put(ch, low(560), l, r)
        sq = '' if st.round else ('bl tl' if side == 'l' else 'br tr')
        bowl(g, g.L, g.B - o, g.R, g.X + o, sq); X = g.L if side == 'l' else g.R; g.stroke([(X, y0), (X, y1)]); return g
    asc = st.asc; dsc = -st.dsc
    stemmed('b', 'l', 0, asc, 's', 'r'); stemmed('d', 'r', 0, asc, 'r', 's'); stemmed('p', 'l', dsc, x, 's', 'r'); stemmed('q', 'r', dsc, x, 'r', 's')
    g = put('c', low(500), 'r', 'o')
    if st.name == 'ring': bowl(g, g.L, g.B - o, g.R, g.X + o); ringcut(g, 0, x)
    else: cee(g, g.B, g.X, x)
    g = put('e', low(550), 'r', 'r'); w = g.R - g.L; em = x * .49; hh = g.X - g.B
    if st.round and st.name == 'ring':
        bowl(g, g.L, g.B - o, g.R, g.X + o); g.stroke([(g.L, em), (g.R, em)])
        g.cut([(g.C + g.w * .05, em - g.t / 2 + 1), (g.w + 50, em - g.t / 2 + 1), (g.w + 50, x * .17), (g.C + g.w * .22, x * .235)])
    else:
        g.stroke([(g.L, em), (g.R, em), (g.R, g.X, cc(w, hh, 'tr')), (g.L, g.X, cc(w, hh, 'tl')), (g.L, g.B, cc(w, hh, 'bl')), (g.w * .94, g.B)])
    g = put('f', low(350), 'd', 'o'); fx = g.w * .22 + g.s / 2
    g.stroke([(g.w, asc - g.t / 2), (fx, asc - g.t / 2, cc(g.w * .9, x * .7, 'tl')), (fx, 0)]); g.stroke([(0, g.X), (g.w * .95, g.X)])
    g = stemmed('g', 'r', x * .3, x, 'r', 's'); w = g.R - g.L; db = dsc + g.t / 2
    g.stroke([(g.R, x * .4), (g.R, db, cc(w, x * .6, 'br')), (g.L + g.w * .06, db)] if not st.round else
             [(g.R, x * .4), (g.R, db, cc(w, x * .55, 'br')), (g.L + g.w * .04, db, cc(w, x * .5, 'bl')), (g.L + g.w * .04, db + x * .16)])
    g = put('h', low(550)); g.stroke([(g.L, 0), (g.L, asc)]); shoulder(g, g.L, g.R)
    dw = st.s * 1.12; dy = st.x + (H - st.x) * .42
    g = put('i', G(st, dw)); g.stroke([(g.C, 0), (g.C, x)]); g.dot(g.C, dy + 10, dw)
    g = put('j', low(270), 'o', 's'); g.stroke([(g.R - 4, x), (g.R - 4, db, cc(g.w * .8, x * .5, 'br')), (0, db)]); g.dot(g.R - 4, dy + 10, dw)
    g = put('k', low(540), 's', 'd'); kay(g, (g.s * 1.0, x * .36), (g.w - g.s * .64, x), (g.w * .42, x * .56), (g.w - g.s * .58, 0), x, asc)
    g = put('l', low(255), 's', 'o'); g.stroke([(g.L, asc), (g.L, g.B, cc(g.w * 1.1, x * .5, 'bl')), (g.w, g.B)])
    g = put('m', low(840)); g.stroke([(g.L, 0), (g.L, x)]); shoulder(g, g.L, g.C) if st.round else g.stroke([(g.C, 0), (g.C, x)]); shoulder(g, g.C if st.round else g.L, g.R)
    g = put('n', low(550)); g.stroke([(g.L, 0), (g.L, x)]); shoulder(g, g.L, g.R)
    g = put('o', low(560), 'r', 'r'); bowl(g, g.L, g.B - o, g.R, g.X + o)
    g = put('r', low(360), 's', 'o'); g.stroke([(g.L, 0), (g.L, x)])
    g.stroke([(g.L, g.X), (g.w, g.X)]) if not st.round else g.stroke([(g.L, x * .5), (g.L, g.X + o * .5, (g.w * .6, x * .33)), (g.w, g.X + o * .5)])
    g = put('s', low(490), 'o', 'o'); ess(g, g.B - o, g.X + o, x, x * .51)
    g = put('t', low(360), 'd', 'o'); tx = g.w * .2 + g.s / 2; g.stroke([(tx, x + (H - x) * .72), (tx, g.B, cc(g.w * .9, x * .6, 'bl')), (g.w, g.B)]); g.stroke([(0, g.X), (g.w * .95, g.X)])
    g = put('u', low(550)); w = g.R - g.L; g.stroke([(g.R, 0), (g.R, x)])
    g.stroke([(g.L, x), (g.L, g.B - o, cc(w, x * .8, 'bl')), (g.R, g.B - o)]) if not st.round else \
        g.stroke([(g.L, x), (g.L, g.B - o, cc(w, x * .8, 'bl')), (g.R, g.B - o, cc(w, x * .8, 'br')), (g.R, x * .48)])
    g = put('v', low(530), 'd', 'd'); vee(g, x)
    g = put('w', low(780), 'd', 'd'); dub(g, x, .92)
    g = put('x', low(530), 'd', 'd'); e = g.s * .62; g.band(ext((e, 0), (g.w - e, x)), ext((e, x), (g.w - e, 0)), y1=x)
    g = put('y', low(530), 'd', 'd'); q = g.s * .1; e = g.s * .55
    p0, p1 = (g.w - e, x), (g.C + q, 0); g.band(ext((e, x), (g.C - q, 0)), y1=x, y0=-q * x / (g.C - q - e))  # ends where both left edges meet
    dx = (p1[0] - p0[0]) / (p1[1] - p0[1]); g.band(ext(p0, (p1[0] + dx * dsc, dsc)), y0=dsc, y1=x)
    g = put('z', low(490), 'o', 'o'); zed(g, x)

    # ---------------- figures: all the same width, so counters don't jump
    N = 575
    fw = round(N * st.fw)
    def fig(): return G(st, fw)
    g = put('0', fig(), 'f', 'f'); bowl(g, g.L, g.B - o, g.R, g.T + o)
    g = put('1', fig(), 'f', 'f'); c1 = g.w * .56; g.stroke([(c1, 0), (c1, H)])
    g.band(ext((g.w * .16, H * .735), (c1, H * .965), 60), y1=H, x1=c1, x0=g.w * .14)
    g = put('2', fig(), 'f', 'f'); w = g.R - g.L
    g.stroke([(g.L, g.T + o - st.sa * H * 1.05), (g.L, g.T + o, cc(w, H * .45, 'tl')), (g.R, g.T + o, cc(w, H * .45, 'tr')), (g.R, H * .56, (W(110), H * .13)), (g.L + g.s * .12, g.t * .5), (g.L, g.t * .5)], clip=(0, 0, g.w, H + 40))
    g.stroke([(0 + g.s * .1, g.B), (g.w, g.B)])
    g = put('3', fig(), 'f', 'f'); w = g.R - g.L; m = H * .52; r2 = g.R - g.w * .03
    g.stroke([(g.L, g.T + o - st.sa * H * .9), (g.L, g.T + o, cc(w, m, 'tl')), (r2, g.T + o, cc(w, H - m, 'tr')), (r2, m, cc(w, H - m, 'br')), (g.w * .36, m)])
    g.stroke([(g.w * .36, m), (g.R, m, cc(w, m, 'tr')), (g.R, g.B - o, cc(w, m, 'br')), (g.L, g.B - o, cc(w, m, 'bl')), (g.L, g.B - o + st.sa * H * .9)])
    g = put('4', fig(), 'f', 'f'); y4 = H * .235; sx = g.w * .7
    g.stroke([(sx, 0), (sx, H * .60 if st.name != 'gate' else H * .56)]); g.stroke([(g.w * .02, y4), (g.w * 1.0, y4)])
    g.band(ext((g.w * .02 + g.s * .52, y4 - g.t * .3), (g.w * .56, H)), y0=y4 - g.t / 2, x0=g.w * .02)
    g = put('5', fig(), 'f', 'f'); w = g.R - g.L; m = H * .59; l5 = g.L + g.w * .03
    g.stroke([(g.w * .96, g.T), (l5, g.T), (l5, m), (g.R, m, cc(w, m, 'tr')), (g.R, g.B - o, cc(w, m, 'br')), (g.L, g.B - o, cc(w, m, 'bl')), (g.L, g.B - o + st.sa * H * .95)])
    def six():
        g = fig(); w = g.R - g.L; m = H * .585
        bowl(g, g.L, g.B - o, g.R, m)
        g.stroke([(g.L, H * .3), (g.L, g.T + o, cc(w * 1.05, H * .8, 'tl')), (g.w * .9, g.T + o)])
        return g
    put('6', six(), 'f', 'f'); g = six(); g.path = g.path.transform(-1, 0, 0, -1, fw, H); put('9', g, 'f', 'f')
    g = put('7', fig(), 'f', 'f'); g.stroke([(0 + g.w * .02, g.T), (g.w * .98, g.T)]); g.band(ext((g.w * .98 - g.s * .6, H - g.t * .5), (g.w * .3, 0)), x1=g.w * .98)
    g = put('8', fig(), 'f', 'f'); m = H * .53; i = g.w * .035; bowl(g, g.L + i, m, g.R - i, g.T + o); bowl(g, g.L, g.B - o, g.R, m)

    # ---------------- signs
    d = st.s * 1.18
    g = put('.', G(st, d)); g.dot(g.C, 0, d)
    def comma(g, y): g.fill([(g.C - d/2, y), (g.C + d/2, y), (g.C + d/2, y + d), (g.C - d/2, y + d)]); g.fill([(g.C + d/2, y + 2), (g.C - d*.02, y - d*.85), (g.C - d*.5, y - d*.85), (g.C - d*.12, y + 2)])
    g = put(',', G(st, d)); comma(g, 0)
    g = put(':', G(st, d)); g.dot(g.C, 0, d); g.dot(g.C, x - d, d)
    g = put(';', G(st, d)); comma(g, 0); g.dot(g.C, x - d, d)
    g = put('·', G(st, d)); g.dot(g.C, H * .5 - d / 2, d)
    g = put('•', G(st, d * 1.5)); g.dot(g.C, H * .5 - d * .75, d * 1.5)
    g = put('…', G(st, d * 4.6)); [g.dot(d * (.5 + 1.8 * i), 0, d) for i in range(3)]
    g = put('!', G(st, d)); g.dot(g.C, 0, d); g.stroke([(g.C, H * .29), (g.C, H)])
    g = put('?', low(480), 'o', 'o'); w = g.R - g.L; g.stroke([(g.L, g.T - st.sa * H * .7), (g.L, g.T, cc(w, H * .42, 'tl')), (g.R, g.T, cc(w, H * .42, 'tr')), (g.R, H * .46, cc(w, H * .42, 'br')), (g.C, H * .46), (g.C, H * .27)]); g.dot(g.C, 0, d)
    q = st.s * .92
    for ch in "'’‘": g = put(ch, G(st, q)); g.fill([(0, H), (q, H), (q * .82, H * .66), (q * .18, H * .66)])
    for ch in '"”“': g = put(ch, G(st, q * 2.6)); [g.fill([(b, H), (b + q, H), (b + q * .82, H * .66), (b + q * .18, H * .66)]) for b in (0, q * 1.6)]
    my = H * .4
    for ch, f in (('-', 330), ('–', 480), ('—', 760), ('−', 480)): g = put(ch, low(f)); g.stroke([(0, my), (g.w, my)])
    g = put('_', low(500)); g.stroke([(0, -g.t), (g.w, -g.t)])
    g = put('+', low(500)); g.stroke([(0, my), (g.w, my)]); g.stroke([(g.C, my - g.w / 2), (g.C, my + g.w / 2)])
    g = put('=', low(500)); [g.stroke([(0, my + b), (g.w, my + b)]) for b in (-g.t * 1.05, g.t * 1.05)]
    g = put('×', low(440), 'd', 'd'); z = g.w; e = g.s * .5; g.band(ext((e, my - z / 2 + e * .7), (z - e, my + z / 2 - e * .7), 40), ext((e, my + z / 2 - e * .7), (z - e, my - z / 2 + e * .7), 40), y0=-100)
    for ch, a, b in (('/', 0, 1), ('\\', 1, 0)):
        g = put(ch, low(400), 'd', 'd'); xs = (g.s * .5, g.w - g.s * .5); g.band(ext((xs[a], -60), (xs[b], H + 40)), y0=-60, y1=H + 40)
    g = put('|', G(st, st.s * .8)); g.stroke([(g.C, dsc), (g.C, asc + 20)], s=st.s * .8)
    top, bot = H + 50, -90
    for ch, mir in (('(', 0), (')', 1)):
        g = put(ch, low(250)); e = g.w * .72; g.stroke([(g.w, top - g.t / 2), (g.L, top - g.t / 2, (e, W(170))), (g.L, bot + g.t / 2, (e, W(170))), (g.w, bot + g.t / 2)])
        if mir: g.path = g.path.transform(-1, 0, 0, 1, g.w, 0)
    for ch, mir in (('[', 0), (']', 1)):
        g = put(ch, low(250)); g.stroke([(g.w, top - g.t / 2), (g.L, top - g.t / 2), (g.L, bot + g.t / 2), (g.w, bot + g.t / 2)])
        if mir: g.path = g.path.transform(-1, 0, 0, 1, g.w, 0)
    for ch, mir in (('{', 0), ('}', 1)):
        g = put(ch, low(290)); e = g.w * .4; mx = g.w * .28 + g.s / 2; my2 = (top + bot) / 2
        g.stroke([(g.w, top - g.t / 2), (mx, top - g.t / 2, e), (mx, bot + g.t / 2, e), (g.w, bot + g.t / 2)]); g.stroke([(0, my2), (mx, my2)])
        if mir: g.path = g.path.transform(-1, 0, 0, 1, g.w, 0)
    g = put('^', low(440), 'd', 'd'); e = g.s * .55; g.band(ext((e, H * .6), (g.C, H + 10)), y0=H * .6, y1=H + 10, x1=g.C); g.band(ext((g.w - e, H * .6), (g.C, H + 10)), y0=H * .6, y1=H + 10, x0=g.C)
    g = put('`', low(200)); g.fill([(0, H), (g.s * 1.1, H), (g.w, H * .84), (g.w - g.s * .8, H * .84)])
    g = put('~', low(500)); z = g.t * .75; g.stroke([(g.L, my - z * 1.3), (g.L, my + z, 60), (g.C, my + z, 40), (g.C, my - z, 40), (g.R, my - z, 60), (g.R, my + z * 1.3)])
    for ch, mir in (('<', 0), ('>', 1)):
        g = put(ch, low(470)); z = g.w * .42; e = g.s * .5; g.band(ext((g.w, my + z), (e, my), 100), y0=my, x1=g.w); g.band(ext((g.w, my - z), (e, my), 100), y0=my - z - 90, y1=my, x1=g.w)
        if mir: g.path = g.path.transform(-1, 0, 0, 1, g.w, 0)
    for ch, rot in (('→', 0), ('←', 1)):
        g = put(ch, low(720)); z = g.w * .3; g.stroke([(0, my), (g.w - g.s * .7, my)]); e = g.w - g.s * .72
        g.stroke([(e - z, my + z), (e, my), (e - z, my - z)])
        if rot: g.path = g.path.transform(-1, 0, 0, 1, g.w, 0)
    g = put('°', low(270)); th = g.s * .62; g.stroke([(th / 2, H - g.w + th / 2, .3 * g.w), (th / 2, H - th / 2, .3 * g.w), (g.w - th / 2, H - th / 2, .3 * g.w), (g.w - th / 2, H - g.w + th / 2, .3 * g.w)], closed=True, s=th, t=th)
    g = put('%', cap(780), 'r', 'r'); th = g.s * .74; z = g.w * .39; zh = H * .46
    for (bx, by) in ((0, H - zh), (g.w - z, 0)):
        c_ = lambda p: cc(z - th, zh - th, p)
        g.stroke([(bx + th/2, by + th/2, c_('bl')), (bx + th/2, by + zh - th/2, c_('tl')), (bx + z - th/2, by + zh - th/2, c_('tr')), (bx + z - th/2, by + th/2, c_('br'))], closed=True, s=th, t=th * st.t / st.s)
    g.band(ext((g.w * .24, 0), (g.w * .76, H)), s=th, t=th * .95)
    g = put('&', cap(660), 'r', 'd'); w = g.w * .8 - g.s; hi = g.L + g.w * .06; m = H * .53; hr = g.w * .62
    g.stroke([(hr, H * .7), (hr, g.T, cc(hr - hi, H * .4, 'tr')), (hi, g.T, cc(hr - hi, H * .4, 'tl')), (hi, m, cc(hr - hi, H * .4, 'bl')), (g.w, m)])
    g.stroke([(g.C, m), (g.L, m, cc(w, m, 'tl')), (g.L, g.B, cc(w, m, 'bl')), (g.w * .8, g.B, cc(w, m, 'br')), (g.w * .8, m)])
    g = put('#', cap(640), 'd', 'd'); z = g.s * .8
    for b in (.3, .66): g.band(ext((g.w * b - 30, 0), (g.w * b + 50, H)), s=z, t=z)
    for b in (.33, .67): g.stroke([(0, H * b), (g.w, H * b)], t=g.t * .8)
    g = put('*', low(360)); z = g.w * .5; cy = H - z
    for k in range(3): a = math.pi / 2 + k * math.pi / 3; g.stroke([(z + math.cos(a) * z, cy + math.sin(a) * z), (z - math.cos(a) * z, cy - math.sin(a) * z)], s=g.s * .7, t=g.s * .7)
    g = put('$', cap(570), 'o', 'o'); ess(g, g.B, g.T, H, H * .515); g.stroke([(g.C, -80), (g.C, H + 80)], s=g.s * .7)
    g = put('@', cap(820), 'r', 'r'); th = g.s * .7; p = th / 2; q0, q1 = -90, H - 20
    c_ = lambda p_: cc(g.w * .7, q1 - q0, p_)
    g.stroke([(g.w * .8, q0 + p), (p, q0 + p, c_('bl')), (p, q1 - p, c_('tl')), (g.w - p, q1 - p, c_('tr')), (g.w - p, H * .18), (g.w * .68, H * .18), (g.w * .68, H * .64)], s=th, t=th * .9)
    g.stroke([(g.w * .28, H * .18, 60), (g.w * .28, H * .64, 60), (g.w * .68, H * .64), (g.w * .68, H * .18)], closed=True, s=th, t=th * .9)
    return out


# ------------------------------------------------------------------ the three designs
def gate(s):
    """Cut corners like the Gate's posts: a deep cut top right and bottom left, a light one on the others."""
    def ck(w, h, pos):
        m = min(w, h)
        deep = min(m * .36, 150); light = min(m * .17, 62)
        return deep if pos in ('tr', 'bl') else light
    return Style(name='gate', family='Relay Gate', s=s, t=s * .84, wf=.88, fw=1.0, x=520, asc=730, dsc=170, round=False, k=0, corner=ck,
                 over=0, ap=.215, sa=.2, gap=0, dotround=False, sb=dict(s=56, r=46, o=32, d=12, f=38))
def ring(s):
    """The Gate's ring: full round bowls, openings cut along the swirl's blades."""
    def ck(w, h, pos): return (w * .5, h * .5)
    return Style(name='ring', family='Relay Ring', s=s, t=s * .88, wf=1.03, fw=1.03, x=525, asc=735, dsc=175, round=True, k=.63, corner=ck,
                 over=9, ap=.2, sa=.155, gap=0, dotround=True, sb=dict(s=66, r=42, o=34, d=14, f=34))
def handoff(s):
    """Tall and narrow, straight sides; capitals carry a slit where one stroke hands off to the next."""
    def ck(w, h, pos): r = min(w * .5, h * .5, 128); return (r, r)
    return Style(name='handoff', family='Relay Handoff', s=s, t=s * .8, wf=.74, fw=.74, x=535, asc=735, dsc=165, round=True, k=.6, corner=ck,
                 over=5, ap=.23, sa=.18, gap=1, dotround=False, sb=dict(s=50, r=42, o=28, d=10, f=30))

DESIGNS = {'gate': gate, 'ring': ring, 'handoff': handoff}
WEIGHTS = {'gate': (92, 116, 134), 'ring': (90, 110, 128), 'handoff': (84, 104, 118)}   # Regular, SemiBold, Bold stems
NAMES = [('Regular', 400), ('SemiBold', 600), ('Bold', 700)]


def slits(st, gl):
    """Handoff's mark: one slanted slit per capital, never on figures or lowercase."""
    g_ = max(34, st.s * .36)
    def slit(ch, x, y, along='h', sl=.45):
        g = gl[ch][0]; h = g.t * .5 + 6; v = g.s * .5 + 6
        if along == 'h': g.cut([(x - g_/2 - h*sl, y - h), (x + g_/2 - h*sl, y - h), (x + g_/2 + h*sl, y + h), (x - g_/2 + h*sl, y + h)])
        else: g.cut([(x - v, y - g_/2 - v*sl), (x + v, y - g_/2 + v*sl), (x + v, y + g_/2 + v*sl), (x - v, y + g_/2 - v*sl)])
    for ch, xf, yf, al in [('B', 0, .52, 'hm'), ('D', 0, .12, 'v'), ('E', 0, .515, 'hm'), ('F', 0, .475, 'hm'), ('G', 0, .30, 'v'), ('H', 0, .515, 'hm'),
                           ('O', 0, .30, 'v'), ('P', 0, .4, 'hm'), ('R', 0, .42, 'hm'), ('U', 0, .36, 'v'), ('Q', 0, .3, 'v'), ('C', 0, .3, 'v'), ('N', 0, 0, ''), ('S', 0, 0, '')]:
        g = gl[ch][0]
        if al == 'hm':        # the bar stops short of the stem, its end cut on the slant
            h = g.t * .5 + (0 if ch in 'BPR' else 6); y = H * yf
            g.cut([(g.s, y - h), (g.s, y + h), (g.s + g_ * .7 + h * .9, y + h), (g.s + g_ * .7, y - h)])
        elif al == 'h': slit(ch, g.w * xf, H * yf)
        elif al == 'v': slit(ch, g.L, H * yf, 'v')


KERN = [("A", "V W Y T v w y quote", -46), ("V W Y", "A a o e c s d g q comma period", -40), ("T", "a c d e g o q s u r A comma period", -52), ("L", "T V W Y quote", -58),
        ("P F", "A comma period a", -44), ("r", "comma period", -40), ("K X", "O C G o e", -18), ("v w y", "comma period a o e", -24), ("one", "one", 0)]


def build(name, wi, outdir):
    st = DESIGNS[name](WEIGHTS[name][wi]); sty, wt = NAMES[wi]
    gl = draw(st)
    if st.gap: slits(st, gl)
    gn = {}
    from fontTools.agl import UV2AGL
    order = ['.notdef', 'space']; cmap = {32: 'space', 160: 'space'}; glyf = {}; met = {}
    pen = TTGlyphPen(None); nd = G(st, 420); nd.stroke([(nd.L, nd.B), (nd.L, nd.T), (nd.R, nd.T), (nd.R, nd.B)], closed=True); nd.path.draw(Cu2QuPen(pen, .8))
    glyf['.notdef'] = pen.glyph(); met['.notdef'] = (540, 60); glyf['space'] = TTGlyphPen(None).glyph(); met['space'] = (round(285 * (.5 + .5 * st.wf)), 0)
    wide = (WEIGHTS[name][2] - st.s) * .18 + 3     # lighter weights sit a little looser
    for ch, (g, l, r) in gl.items():
        n = UV2AGL.get(ord(ch), 'uni%04X' % ord(ch)); order.append(n); cmap[ord(ch)] = n
        ls, rs = round(st.sb[l] * st.sbk(ch, 0) + wide), round(st.sb[r] * st.sbk(ch, 1) + wide)
        p = g.path.transform(1, 0, 0, 1, ls, 0); p.simplify(fix_winding=True, clockwise=True)
        pen = TTGlyphPen(None); p.draw(Cu2QuPen(pen, .8)); gg = pen.glyph(round=round); glyf[n] = gg; met[n] = (round(g.w) + ls + rs, 0); gn[ch] = n
    fb = FontBuilder(1000, isTTF=True); fb.setupGlyphOrder(order); fb.setupCharacterMap(cmap); fb.setupGlyf(glyf)
    t = fb.font['glyf']; met = {n: (a, t[n].xMin if t[n].numberOfContours else 0) for n, (a, _) in met.items()}
    fb.setupHorizontalMetrics(met); fb.setupHorizontalHeader(ascent=st.asc_m, descent=-st.dsc_m)
    fb.setupNameTable({'familyName': st.family, 'styleName': sty, 'fullName': f'{st.family} {sty}', 'psName': f'{st.family.replace(" ", "")}-{sty}', 'version': 'Version 0.1',
                       'copyright': 'Drawn for The Relay, 2026.'})
    fb.setupOS2(sTypoAscender=st.asc_m, sTypoDescender=-st.dsc_m, sTypoLineGap=0, usWinAscent=st.asc_m, usWinDescent=st.dsc_m, usWeightClass=wt, sxHeight=st.x, sCapHeight=H); fb.setupPost()
    def cls(s):
        r = []
        for k in s.split(): r += ['quotesingle', 'quoteright', 'quotedbl'] if k == 'quote' else [k]
        return ' '.join(r)
    fea = 'languagesystem DFLT dflt;\nfeature kern {\n' + ''.join(f'  pos [{cls(a)}] [{cls(b)}] {round(v * st.wf)};\n' for a, b, v in KERN if v) + '} kern;\n'
    addOpenTypeFeaturesFromString(fb.font, fea)
    f = os.path.join(outdir, f'{st.family.replace(" ", "")}-{sty}.ttf'); fb.save(f); return f

Style.sbk = lambda st, ch, side: 1
Style.asc_m, Style.dsc_m = 992, 308     # same line height as the display face the game uses today

if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for n in sys.argv[2:] or DESIGNS:
        for wi in range(3): print(build(n, wi, out))
