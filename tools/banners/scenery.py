"""Pieces the Deep Space banners share: hills, water, trees, lamps, light.

Built on the small tools in skins.py, with the same rule: plain shapes and
gradients, because Godot's SVG reader has no filters, masks or text.
"""
import math
import random

from build import W
from skins import box, circle, group, line, oval, path, poly, ridge


def curve(points, close=False):
    """The path of a soft line through `points`."""
    p = [points[-1], *points, points[0], points[1]] if close else [points[0], *points, points[-1]]
    d = f"M{p[1][0]:.1f} {p[1][1]:.1f}"
    for i in range(1, len(p) - 2):
        a, b, c, e = p[i - 1:i + 3]
        d += (f"C{b[0] + (c[0] - a[0]) / 6:.1f} {b[1] + (c[1] - a[1]) / 6:.1f} {c[0] - (e[0] - b[0]) / 6:.1f} {c[1] - (e[1] - b[1]) / 6:.1f} {c[0]:.1f} {c[1]:.1f}")
    return d + ("Z" if close else "")


def blob(points, fill, **kw):
    return path(curve(points, True), fill, **kw)


def land(points, fill, **kw):
    """Soft ground from the left edge to the right, down to the bottom."""
    return path(curve([(-10, points[0][1])] + points + [(W + 10, points[-1][1])]) + "V210H-10Z", fill, **kw)


def both(body):
    """`body` and its mirror image."""
    return body + group(body, k="-1 1")


def around(n, body, turn=0):
    return "".join(group(body, turn=turn + 360 * i / n) for i in range(n))


def rays(x, y, n, reach, color, opacity=0.2, wide=0.4, turn=0):
    a = math.pi / n * wide
    wedge = path(f"M0 0L{-math.sin(a) * reach:.0f} {-math.cos(a) * reach:.0f}H{math.sin(a) * reach:.0f}Z", color)
    return group(around(n, wedge, turn), x, y, opacity=opacity)


def dots(seed, n, colors, area=(0, 0, 640, 200), sizes=(0.8, 1.2, 2), low=0.4):
    r = random.Random(seed)
    return "".join(circle(r.uniform(area[0], area[2]), r.uniform(area[1], area[3]), r.choice(sizes), r.choice(colors), opacity=round(r.uniform(low, 1), 2)) for _ in range(n))


def bubbles(seed, n, area=(20, 4, 620, 180), color="#c8fff0"):
    r = random.Random(seed)
    return "".join(circle(r.uniform(area[0], area[2]), r.uniform(area[1], area[3]), r.choice([1, 1.5, 2.5, 4]), "none", stroke=color, stroke_width=1, opacity=0.6) for _ in range(n))


def shafts(color="url(#shaft)", opacity=0.6, at=((90, 34, -40), (190, 22, -20), (292, 46, 0), (420, 26, 30), (520, 38, 60))):
    """Light falling through water. Needs a `shaft` gradient that fades out."""
    return "".join(path(f"M{x} -10H{x + w}L{x + w + s} 200H{x - 30 + s}Z", color, opacity=opacity) for x, w, s in at)


def fish(x, y, k, color, turn=0, face=1):
    return group(path("M-16 0Q-4 -10 12 0Q-4 10 -16 0L-25 -8L-22 0L-25 8Z", color), x, y, turn, f"{k * face} {k}")


def peak(x, base, wide, high, rock, shade, snow=None, cap=0.36):
    """A mountain with its right side in shade and a ragged snow cap."""
    out = path(f"M{x - wide} {base}L{x} {base - high}L{x + wide} {base}Z", rock) + path(f"M{x} {base - high}L{x + wide} {base}H{x + wide * .2:.0f}L{x - wide * .06:.0f} {base - high * .5:.0f}Z", shade)
    if snow:
        w, h = wide * cap, high * cap
        out += path(f"M{x} {base - high}L{x + w:.0f} {base - high + h:.0f}L{x + w * .5:.0f} {base - high + h * .78:.0f}L{x + w * .2:.0f} {base - high + h * 1.25:.0f}L{x - w * .2:.0f} {base - high + h * .8:.0f}L{x - w * .55:.0f} {base - high + h * 1.2:.0f}L{x - w:.0f} {base - high + h:.0f}Z", snow)
    return out


def pine(x, y, h, color, snow=None):
    out = box(x - h * .03, y - h * .15, h * .06, h * .16, color)
    for i, (top, wide) in enumerate([(0.42, 0.26), (0.68, 0.2), (1.0, 0.14)]):
        low = 0.1 + i * 0.25
        out += path(f"M{x} {y - h * top:.1f}L{x + h * wide:.1f} {y - h * low:.1f}H{x - h * wide:.1f}Z", color)
        if snow:
            out += path(f"M{x} {y - h * top:.1f}L{x + h * wide * .55:.1f} {y - h * (top + (low - top) * .55):.1f}L{x} {y - h * (top + (low - top) * .42):.1f}L{x - h * wide * .55:.1f} {y - h * (top + (low - top) * .55):.1f}Z", snow)
    return out


def waves(y, color, long=40, high=5, width=2, shift=0, x0=0, x1=640, **kw):
    d = f"M{x0 - long + shift} {y}" + "".join(f"q{long / 4} {-high} {long / 2} 0t{long / 2} 0" for _ in range(int((x1 - x0) // long) + 2))
    return line(d, color, width, **kw)


def leaf(x, y, long, turn, color, vein=None, fat=0.3):
    out = path(f"M0 0Q{long * .4:.1f} {-long * fat:.1f} {long} 0Q{long * .4:.1f} {long * fat:.1f} 0 0Z", color)
    return group(out + (line(f"M0 0H{long * .85:.1f}", vein, max(0.8, long * .035)) if vein else ""), x, y, turn)


def flame(x, y, k=1.0, out="#ff9a30", core="#fff0a0"):
    return group(path("M0 -26Q11 -10 7 0Q0 6 -7 0Q-11 -10 0 -26Z", out) + path("M0 -14Q5 -5 3 0Q0 3 -3 0Q-5 -5 0 -14Z", core), x, y, k=k)


def candle(x, y, h, wax="#fff0d0", k=1.0):
    return box(x - 4 * k, y - h, 8 * k, h, wax, 1.5) + flame(x, y - h - 2, 0.55 * k)


def gear(r, teeth, fill, hole=0.3, dark="#1a1210"):
    n, pts = teeth * 4, []
    for i in range(n):
        a, d = math.tau * (i + 0.5) / n, r if i % 4 < 2 else r * 0.82
        pts.append((math.cos(a) * d, math.sin(a) * d))
    return path(poly(pts), fill) + circle(0, 0, r * 0.62, "none", stroke=dark, stroke_width=r * 0.05, opacity=0.5) + circle(0, 0, r * hole, dark)


def wing_key(x, y, k, fill, turn=0):
    """The butterfly key that winds a toy, its stem pointing down."""
    bow = path("M0 0Q-6 -26 -24 -24Q-38 -14 -26 2Q-12 10 0 0Z M-10 -6Q-20 -2 -24 -8Q-26 -16 -20 -17Q-13 -16 -10 -6Z", fill, fill_rule="evenodd")
    return group(box(-3.5, -4, 7, 34, fill, 2) + both(bow), x, y, turn, k)


def moon(x, y, r, spots="#b9c6e6", fill="url(#moon)"):
    return circle(x, y, r, fill) + "".join(oval(x + a * r, y + b * r, c * r, c * r * .8, spots, opacity=0.45) for a, b, c in [(-.35, -.3, .2), (.42, -.42, .12), (.5, .15, .22), (-.5, .3, .12), (.05, -.7, .08), (-.12, .55, .17)])


def crescent(r, fill, bite=0.42, turn=0, **kw):
    """A moon with its open side to the right."""
    a = r * 0.92
    x = r * 0.39
    return group(path(f"M{x:.1f} {-a:.1f}A{r} {r} 0 1 0 {x:.1f} {a:.1f}A{r * (1 + bite * .02):.1f} {r * (1 + bite * .02):.1f} 0 0 1 {x:.1f} {-a:.1f}Z" if bite == 1 else
                      f"M{x:.1f} {-a:.1f}A{r} {r} 0 1 0 {x:.1f} {a:.1f}A{r * .96:.1f} {r * .96:.1f} 0 0 1 {x:.1f} {-a:.1f}Z", fill, **kw), turn=turn)


def flakes(seed, n, color="#ffffff"):
    return dots(seed, n, [color], (0, 0, 640, 196), (1, 1.5, 2.3, 3), 0.5)


def column(x, y, h, w, fill, dark, cap=None):
    """A fluted column standing on `y`."""
    cap = cap or fill
    return (box(x - w / 2, y - h, w, h, fill) + "".join(box(x - w / 2 + w * i / 5 - 0.7, y - h, 1.4, h, dark, opacity=0.5) for i in range(1, 5))
            + box(x - w * .72, y - h - w * .28, w * 1.44, w * .3, cap, 1.5) + box(x - w * .72, y - w * .22, w * 1.44, w * .24, cap, 1.5))


def bird(x, y, k, color, turn=0):
    return group(path("M0 2Q-6 -10 -26 -9Q-14 -5 -7 5Q0 9 7 5Q14 -5 26 -9Q6 -10 0 2Z", color), x, y, turn, k)


def reed(x, y, h, lean, stem, head):
    tip = (x + lean, y - h)
    return line(f"M{x} {y}Q{x} {y - h * .6:.0f} {tip[0]} {tip[1]}", stem, 2.6) + group(box(-3.6, -24, 7.2, 24, head, 3.6) + line("M0 -24V-31", stem, 1.4), tip[0], tip[1] + 6, lean * .5)
