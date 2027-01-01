#!/usr/bin/env python3
"""Draws The Relay's branding: the Gate mark, the logo lettering and the icons.

    pip install fonttools pillow
    python3 tools/branding/gen.py [--out DIR]

Writes the SVGs into ui/relay_logo.gd (the game rasterizes them at runtime),
icon.png, icon.ico, boot_splash.png, launcher/icon.ico and launcher/assets/logo.svg. With --out it also saves the files
used outside the game: SVG logos for the website and launcher, and PNGs for
Discord. PNGs are rendered by headless Chrome.

The mark is the relay gate from the main menu, front on: a ring held by two
pylons on a stepped base. The lettering is Chakra Petch Bold (beside this file, OFL)
turned into outlines, with a dark ink edge and a violet side.

Keep the SVG to shapes, gradients, clip paths, groups and <use>: Godot's SVG
reader draws those, and not nested <svg> elements or <text>.
"""
import argparse
import math
import pathlib
import re
import subprocess
import tempfile

from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
FONT = pathlib.Path(__file__).with_name("ChakraPetch-Bold.ttf")

INK = "#0A0D18"
VIOLET = "#5B48D0"  # Portal Violet: the lettering's side
LIGHT = "#8CF2FF"  # Gate Light: energy strips, "THE"
ICE = "#E9F0FF"  # Ice White: the lettering's face
SPLASH_BG = "#070A13"  # The main menu's dark (_menu_backing in ui/main_menu.gd)
TILE = "#2A2170"  # Behind the mark on app icons

GATE_BOX = (-18, -8, 136, 117)  # the mark's own units: x, y, width, height
RING_BOX = (3, -4, 94, 94)  # just the ring, for icons of 32 px and less
MIRROR = "matrix(-1 0 0 1 100 0)"

_font = TTFont(FONT)
_glyphs = _font.getGlyphSet()
_cmap = _font.getBestCmap()


def _bounds(ch):
    pen = BoundsPen(_glyphs)
    _glyphs[_cmap[ord(ch)]].draw(pen)
    return pen.bounds


def text(s, h, x=0.0, y=0.0, stretch=1.0, track=0.0):
    """`s` as an SVG path with capitals `h` tall, top left at (x, y), and its width."""
    k = h / _bounds("E")[3]
    first = _bounds(s[0])[0]
    out, cur, right = [], 0.0, 0.0
    for ch in s:
        glyph = _glyphs[_cmap[ord(ch)]]
        pen = SVGPathPen(_glyphs, ntos=lambda v: f"{v:.1f}".rstrip("0").rstrip("."))
        ox = (cur - first) * k * stretch
        glyph.draw(TransformPen(pen, (k * stretch, 0, 0, -k, x + ox, y + h)))
        out.append(pen.getCommands())
        right = ox + _bounds(ch)[2] * k * stretch
        cur += glyph.width + track / k / stretch
    return " ".join(out), right


def _arc(cx, cy, r0, r1, a0, a1):
    def p(r, a):
        return f"{cx + r * math.cos(math.radians(a)):.2f},{cy + r * math.sin(math.radians(a)):.2f}"

    return f"M{p(r1, a0)}A{r1},{r1} 0 0 1 {p(r1, a1)}L{p(r0, a1)}A{r0},{r0} 0 0 0 {p(r0, a0)}Z"


def gate(uid, small=False):
    """The full-color mark. `small` drops the clamps and swirl for tiny icons."""
    pylon = "M-7,92 L-3,18 L3,10 L15,10 L20,18 L22,92 Z"
    side = "M13,10 L15,10 L20,18 L22,92 L15,92 Z"
    top = "M-3,18 L3,10 L15,10 L17,13.4 L5,13.4 L-1.2,21.5 Z"
    strip = "M1,27 L9,27 L9.6,76 L-1,76 Z"
    base = "M-14,104 L-8,90 L108,90 L114,104 Z"
    clamp = "M43,3 L46,-3 L54,-3 L57,3 L56,9 L44,9 Z"
    clamps = "" if small else "".join(
        f'<path d="{clamp}" transform="rotate({a} 50 43)"/>' for a in range(0, 360, 45))
    o = (
        f'<defs><linearGradient id="{uid}r" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#C9D3F1"/>'
        f'<stop offset=".55" stop-color="#8391C2"/><stop offset="1" stop-color="#535E8C"/></linearGradient>'
        f'<radialGradient id="{uid}c"><stop offset="0" stop-color="#C3AEFF"/><stop offset=".5" stop-color="#7650E8"/>'
        f'<stop offset="1" stop-color="#2F1A80"/></radialGradient></defs>'
        f'<g fill="{INK}" stroke="{INK}" stroke-width="{9 if small else 6.5}" stroke-linejoin="round">'
        f'<path d="{pylon}"/><path d="{pylon}" transform="{MIRROR}"/><circle cx="50" cy="43" r="38"/>{clamps}<path d="{base}"/></g>'
    )
    edge = "" if small else f' stroke="{INK}" stroke-width="2"'
    for mirror, face, shade, light in (("", "#AEBBE2", "#6B78A8", "#EEF2FF"),
            (f' transform="{MIRROR}"', "#8D9BCB", "#56628F", "#CBD5F2")):
        o += (f'<g{mirror}><path d="{pylon}" fill="{face}"/><path d="{side}" fill="{shade}"/>'
              f'<path d="{top}" fill="{light}"/><path d="{strip}" fill="{LIGHT}"{edge}/></g>')
    o += f'<path d="{base}" fill="#7683B4"/><path d="M-8,90 L108,90 L109.4,93.4 L-9.4,93.4 Z" fill="#DCE3F8"/>'
    o += f'<circle cx="50" cy="43" r="41.2" fill="{INK}"/>'
    if clamps:
        o += f'<g fill="#A9B6DC" stroke="{INK}" stroke-width="2.4">{clamps}</g>'
    o += (f'<circle cx="50" cy="43" r="38" fill="url(#{uid}r)"/><path d="{_arc(50, 43, 35.8, 38, 195, 345)}" fill="#F6F8FF"/>'
          f'<circle cx="50" cy="43" r="31.5" fill="{INK}"/><circle cx="50" cy="43" r="29.6" fill="{LIGHT}"/>'
          f'<circle cx="50" cy="43" r="{24.6 if small else 26}" fill="url(#{uid}c)"/>')
    if not small:
        o += '<g fill="#BFEFFF" opacity=".9">' + "".join(
            f'<path transform="rotate({a} 50 43)" d="M50,43 C58,35 70,38 71.5,52 C66,43 58,41 50,43 Z"/>'
            for a in range(0, 360, 90)) + "</g>"
    return o + f'<circle cx="50" cy="43" r="{10.5 if small else 8.6}" fill="#fff"/>'


def gate_flat(color, hole):
    """The one-color mark; `hole` is the color behind it."""
    p = "M-7,86 L-3,18 L3,10 L10,10 L10,86 Z"
    return (f'<g fill="{color}"><path d="{p}"/><path d="{p}" transform="{MIRROR}"/><path d="M-14,104 L-8,91 L108,91 L114,104 Z"/></g>'
            f'<circle cx="50" cy="43" r="45" fill="{hole}"/><circle cx="50" cy="43" r="34" fill="none" stroke="{color}" stroke-width="11"/>'
            f'<circle cx="50" cy="43" r="12" fill="{color}"/>')


def place(body, x, y, w, box=GATE_BOX):
    k = w / box[2]
    return f'<g transform="translate({x - box[0] * k:.2f} {y - box[1] * k:.2f}) scale({k:.4f})">{body}</g>'


def lettering(d, uid, h, face, depth, ink, lip):
    """Raised letters: ink edge, violet side `depth` deep, face with a light top lip."""
    n = max(2, int(round(depth)))
    use = lambda i: f'<use href="#{uid}p" xlink:href="#{uid}p" y="{depth * i / n:.2f}"/>'
    return (
        f'<defs><path id="{uid}p" d="{d}"/><clipPath id="{uid}f"><path d="{d}"/></clipPath></defs>'
        f'<g fill="{INK}" stroke="{INK}" stroke-width="{ink:.1f}" stroke-linejoin="round">{use(0)}{use(n / 3)}{use(n * 2 / 3)}{use(n)}</g>'
        f'<g fill="{VIOLET}">{"".join(use(i) for i in range(1, n + 1))}</g>'
        f'<path d="{d}" fill="#fff"/><g clip-path="url(#{uid}f)"><path d="{d}" fill="{face}" transform="translate(0 {lip:.2f})"/></g>')


def svg(box, body, label="The Relay"):
    x, y, w, h = box
    return (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="{x:g} {y:g} {w:g} {h:g}" '
            f'width="{w:g}" height="{h:g}"><title>{label}</title>{body}</svg>')


def stacked():
    """The full logo: the gate over THE over RELAY."""
    h, top = 170.0, 372.0
    word, w = text("RELAY", h, 0, top, 1.16, h * .035)
    mid = w / 2
    _, tw = text("THE", 44, 0, 0, 1.15, 12)
    the, _ = text("THE", 44, mid - tw / 2, 304, 1.15, 12)
    l, r = mid - tw / 2, mid + tw / 2
    body = (
        f'<defs><linearGradient id="sw" gradientUnits="userSpaceOnUse" x1="0" y1="{top}" x2="0" y2="{top + h}">'
        f'<stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#BFD0FF"/></linearGradient></defs>'
        + place(gate("sg"), mid - 180, 0, 360)
        + lettering(word, "s", h, "url(#sw)", h * .11, h * .11, h * .025)
        + f'<path d="M{l - 46:.1f},290 H{r + 46:.1f} L{r + 26:.1f},362 H{l - 26:.1f} Z" fill="{INK}" stroke="{INK}" stroke-width="8" stroke-linejoin="round"/>'
        + f'<path d="{the}" fill="{LIGHT}"/>')
    return svg((-12, -4, round(w + 24), 582), body)


def _row(h, mark_w):
    mark_h = mark_w * GATE_BOX[3] / GATE_BOX[2]
    y = (mark_h - h) / 2
    a, w1 = text("THE", h, mark_w + h * .34, y, 1.12, h * .03)
    x2 = mark_w + h * .84 + w1
    b, w2 = text("RELAY", h, x2, y, 1.12, h * .03)
    return a + " " + b, x2 + w2, mark_h


def horizontal():
    """The one-line logo: the gate beside THE RELAY."""
    h = 60.0
    d, w, mark_h = _row(h, h * 2)
    return svg((-6, -4, round(w + 12), round(mark_h + 8)),
        place(gate("hg"), 0, 0, h * 2) + lettering(d, "h", h, ICE, h * .1, h * .12, h * .025))


def horizontal_flat(color, hole):
    h = 60.0
    d, w, mark_h = _row(h, h * 2)
    return svg((-2, -2, round(w + 4), round(mark_h + 4)), place(gate_flat(color, hole), 0, 0, h * 2) + f'<path d="{d}" fill="{color}"/>')


def mark():
    side = GATE_BOX[2] + 4
    return svg((GATE_BOX[0] - 2, GATE_BOX[1] - (side - GATE_BOX[3]) / 2, side, side), gate("m"))


def icon(px, round_corners=True):
    """The app icon: the mark on a violet tile, simplified as it gets small."""
    small = px <= 48
    f, box = (1.0, RING_BOX) if px <= 32 else (.86, GATE_BOX)
    if not round_corners:
        f = .74  # Discord crops to a circle
    w = 100 * f
    h = w * box[3] / box[2]
    r = 20 if round_corners else 0
    return svg((0, 0, 100, 100),
        f'<clipPath id="t"><rect width="100" height="100" rx="{r}"/></clipPath><g clip-path="url(#t)"><rect width="100" height="100" fill="{TILE}"/>'
        f'{place(gate("i", small), (100 - w) / 2, (100 - h) / 2, w, box)}</g>')


def render(src, png, w, h):
    """Draws an SVG at w x h pixels on a clear background, with headless Chrome."""
    with tempfile.TemporaryDirectory() as tmp:
        page = pathlib.Path(tmp) / "p.html"
        page.write_text(f"<style>html,body{{margin:0;background:transparent}}svg{{display:block;width:{w}px;height:{h}px}}</style>{src}")
        # Chrome won't open a window under 500 px wide, so draw on a big one and crop.
        shot = pathlib.Path(tmp) / "s.png"
        subprocess.run(["google-chrome", "--headless=new", "--no-sandbox", "--disable-gpu", "--hide-scrollbars",
            "--default-background-color=00000000", f"--window-size={max(w, 600)},{max(h, 600)}", f"--screenshot={shot}", page.as_uri()],
            check=True, stderr=subprocess.DEVNULL, stdout=subprocess.DEVNULL)
        from PIL import Image
        im = Image.open(shot).convert("RGBA").crop((0, 0, w, h))
        if png:
            im.save(png)
        return im.copy()


def splash():
    """The picture Godot shows while the game starts: the stacked logo on the
    flat menu dark. project.godot's boot_splash/bg_color is the same color, so
    the picture has no edge on a window of another shape. It stays out of art/:
    tools/split_build.py moves those pictures to a pack that loads after it."""
    from PIL import Image
    im = Image.new("RGB", (1920, 1080), SPLASH_BG)
    w, h = 720, round(720 * 1024 / 1600)
    logo = render(stacked(), None, w, h)
    im.paste(logo, ((1920 - w) // 2, (1080 - h) // 2), logo)
    return im


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--out", type=pathlib.Path, help="also save the website, launcher and Discord files here")
    args = ap.parse_args()

    gd = ROOT / "ui/relay_logo.gd"
    src = gd.read_text()
    for name, art in (("STACKED_SVG", stacked()), ("ROW_SVG", horizontal()), ("MARK_SVG", mark())):
        src, n = re.subn(rf'const {name} := """.*?"""', lambda _: f'const {name} := """{art}"""', src, flags=re.S)
        assert n == 1, name
    gd.write_text(src)

    render(icon(512), ROOT / "icon.png", 512, 512)
    sizes = [256, 128, 64, 48, 32, 24, 16]
    ims = [render(icon(s), None, s, s) for s in sizes]
    for ico in (ROOT / "icon.ico", ROOT / "launcher/icon.ico"):
        ims[0].save(ico, sizes=[(s, s) for s in sizes], append_images=ims[1:])

    splash().save(ROOT / "boot_splash.png", optimize=True)

    (ROOT / "launcher/assets/logo.svg").write_text(horizontal())

    if args.out:
        args.out.mkdir(parents=True, exist_ok=True)
        files = {"logo-stacked": stacked(), "logo-horizontal": horizontal(), "logo-one-color-white": horizontal_flat("#FFFFFF", INK),
            "logo-one-color-dark": horizontal_flat(INK, "#FFFFFF"), "mark": mark(), "app-icon": icon(512), "favicon": icon(32)}
        for name, art in files.items():
            (args.out / f"{name}.svg").write_text(art)
            w, h = map(float, re.search(r'viewBox="\S+ \S+ (\S+) (\S+)"', art).groups())
            k = 1600 / w if w > h * 1.2 else 1024 / h
            render(art, args.out / f"{name}.png", round(w * k), round(h * k))
        render(icon(512, False), args.out / "discord-server-icon.png", 1024, 1024)


if __name__ == "__main__":
    main()
