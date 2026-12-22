"""Paints the minimap art from the top-down captures of bake_minimap.tscn.

    python3 tools/minimap_art/paint_minimap.py /tmp/minimap art/minimap

Reads <in>/<map>_raw.png (+ _raw.json) for every map baked there and writes
<out>/<map>.png: the same ground, flattened into painted color masses
(Kuwahara filter), graded toward the Dark Relay palette, inked along the
edges, with a faint brush grain and a vignette. The image covers exactly the
minimap's area, so ui/minimap.gd draws it full size under the live marks.
"""
import json
import zlib
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

# Output width per map (the minimap is at most ~300 px wide on screen; this
# leaves room for UI scale and mipmaps).
OUT_W = {"prime": 512, "delta": 512, "spire": 768}
# Kuwahara window radius at the working size (pixels).
RADIUS = 4
# Dark Relay grade: shadows toward the void blue, highlights toward warm steel.
SHADOW = np.array([0x0B, 0x10, 0x1C], np.float32) / 255.0
HIGHLIGHT = np.array([0xE8, 0xE2, 0xD4], np.float32) / 255.0


def box_mean(a, r):
	"""Mean over a (2r+1)^2 window, edge-padded, via an integral image."""
	k = 2 * r + 1
	pad = np.pad(a, [(r + 1, r), (r + 1, r)] + [(0, 0)] * (a.ndim - 2), mode="edge")
	c = pad.cumsum(0).cumsum(1)
	return (c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / (k * k)


def kuwahara(rgb, r):
	"""Each pixel takes the mean color of whichever of its four quadrant
	windows has the lowest luminance variance: flat strokes, kept edges."""
	h, w, _ = rgb.shape
	lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
	m = box_mean(rgb, r // 2 + 1)
	ml = box_mean(lum, r // 2 + 1)
	ml2 = box_mean(lum * lum, r // 2 + 1)
	var = ml2 - ml * ml
	s = r // 2 + 1
	best = np.full((h, w), np.inf, np.float32)
	out = np.zeros_like(rgb)
	for dy in (-s, s):
		for dx in (-s, s):
			v = np.roll(var, (dy, dx), (0, 1))
			mm = np.roll(m, (dy, dx), (0, 1))
			pick = v < best
			best = np.where(pick, v, best)
			out[pick] = mm[pick]
	return out


def grain(h, w, seed):
	"""Brush grain: smoothed noise stretched along a diagonal stroke direction."""
	rng = np.random.default_rng(seed)
	n = Image.fromarray((rng.random((h // 4, w // 4)) * 255).astype(np.uint8))
	n = n.resize((w, h), Image.BICUBIC).rotate(35, resample=Image.BICUBIC, expand=False)
	n = n.filter(ImageFilter.GaussianBlur(1.2))
	g = np.asarray(n, np.float32) / 255.0
	streak = Image.fromarray((rng.random((h // 2, w // 16)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
	s = np.asarray(streak, np.float32) / 255.0
	return (g - 0.5) * 0.06 + (s - 0.5) * 0.04


def shade_walls(raw: Image.Image, meta: dict, field: Path) -> Image.Image:
	"""Relay Prime: darkens the ground inside every jungle wall (the green
	channel of art/map/prime_field.png), so pale asteroid tops still read as
	walls at minimap size."""
	half = json.loads(field.with_suffix(".json").read_text())["half"]
	pic = Image.open(field)
	u, v = pic.width / (2 * half), pic.height / (2 * half)
	box = ((half - meta["half_x"]) * u, (half - meta["half_z"]) * v, (half + meta["half_x"]) * u, (half + meta["half_z"]) * v)
	inside = pic.getchannel("G").resize(raw.size, Image.BILINEAR, box=box)
	wall = np.clip(np.asarray(inside, np.float32) / 255.0 / 0.05, 0, 1)[..., None]
	rgb = np.asarray(raw.convert("RGB"), np.float32) * (1.0 - 0.55 * wall)
	return Image.fromarray(rgb.astype(np.uint8))


def paint(raw: Image.Image, map_id: str) -> Image.Image:
	rgb = np.asarray(raw.convert("RGB"), np.float32) / 255.0
	h, w, _ = rgb.shape
	flat = kuwahara(rgb, RADIUS)
	flat = kuwahara(flat, RADIUS // 2 + 1)
	# Grade: tone curve through the palette, a little more saturation.
	lum = flat @ np.array([0.299, 0.587, 0.114], np.float32)
	lum3 = lum[..., None]
	sat = lum3 + (flat - lum3) * 1.25
	tone = SHADOW + (HIGHLIGHT - SHADOW) * np.clip(lum3 * 1.05, 0, 1)
	col = np.clip(sat * 0.82 + tone * 0.18, 0, 1)
	# A touch more contrast so lanes and walls read at minimap size.
	col = np.clip((col - 0.42) * 1.15 + 0.42, 0, 1) * 0.92
	# Ink: luminance edges of the painted image, darkened in.
	gy, gx = np.gradient(lum)
	edge = np.clip(np.hypot(gx, gy) * 6.0, 0, 1)
	edge_img = Image.fromarray((edge * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))
	edge = np.asarray(edge_img, np.float32)[..., None] / 255.0
	col = col * (1.0 - 0.45 * edge)
	# Brush grain and a soft vignette.
	col = col + grain(h, w, zlib.crc32(map_id.encode()))[..., None]
	yy, xx = np.mgrid[0:h, 0:w]
	d = np.hypot((xx / w - 0.5) * 2, (yy / h - 0.5) * 2) / np.sqrt(2)
	col = col * (1.0 - 0.22 * np.clip(d - 0.45, 0, 1) ** 1.5)[..., None]
	img = Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8))
	ow = OUT_W.get(map_id, 512)
	return img.resize((ow, round(ow * h / w)), Image.LANCZOS)


def main():
	src, dst = Path(sys.argv[1]), Path(sys.argv[2])
	dst.mkdir(parents=True, exist_ok=True)
	for meta_path in sorted(src.glob("*_raw.json")):
		meta = json.loads(meta_path.read_text())
		raw = Image.open(src / (meta["map"] + "_raw.png"))
		field = Path(__file__).resolve().parents[2] / "art/map" / (meta["map"] + "_field.png")
		if field.exists():
			raw = shade_walls(raw, meta, field)
		out = paint(raw, meta["map"])
		out.save(dst / (meta["map"] + ".png"))
		print("painted", meta["map"], out.size)


if __name__ == "__main__":
	main()
