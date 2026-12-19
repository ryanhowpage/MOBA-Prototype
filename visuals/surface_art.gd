class_name SurfaceArt
extends RefCounted
## Extra surface patterns for Voyager paint (ArtDirection.SURFACE), next to
## the default plates. Each is a small tileable grayscale image that the paint
## color multiplies, projected from three axes (no UVs needed), with an
## average close to ArtDirection.DETAIL_MEAN so paint keeps its value.
## Presentation only.

const N := 256


static func _lattice(seed: int, n := 16) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var lat := PackedFloat32Array()
	for k in n * n:
		lat.append(rng.randf())
	return lat


static func _put(img: Image, x: int, y: int, v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	img.set_pixel(x, y, Color(v, v, v))


## Racing carbon: a 2x2 twill weave in small cells, with a faint gloss
## stripe every cell row and soft wear.
static func carbon() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(11)
	const C := 16  # Tow width (px).
	for y in N:
		for x in N:
			# Twill: the over/under flips along a diagonal step.
			var over := ((x / C + y / C) % 4) < 2
			var u := float(x % C) / C
			var w := float(y % C) / C
			# Each tow is rounded across its width.
			var across := sin(PI * (w if over else u))
			var v := 0.8 + 0.14 * across + (0.04 if over else 0.0)
			v += (ArtDirection.wrap_noise(lat, 16, x * 8.0 / N, y * 8.0 / N) - 0.5) * 0.06
			_put(img, x, y, v)
	return img


## Cryo quilting: padded diamonds with stitched dark seams, each pad
## brightest at its puffed middle.
static func quilt() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(23)
	const D := 64.0  # Diamond size (px).
	for y in N:
		for x in N:
			# Diamond grid: distance to the nearest of the two diagonal seam sets.
			var a := fposmod(x + y, D)
			var b := fposmod(x - y, D)
			var da := minf(a, D - a)
			var db := minf(b, D - b)
			var seam := minf(da, db)
			var puff := clampf(minf(da, db) / (D * 0.25), 0.0, 1.0)
			var v := 0.78 + 0.18 * sqrt(puff)
			if seam < 1.5:
				v = 0.5
			elif seam < 3.0 and int((x + y * 3) / 3) % 3 == 0:
				v = 0.62  # Stitch dots along the seam.
			v += (ArtDirection.wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N) - 0.5) * 0.05
			_put(img, x, y, v)
	return img


## Linen: fine plain-weave threads with slubs (thicker, lighter runs) and a
## soft fold shading.
static func linen() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(37)
	var slub := _lattice(41, 32)
	const T := 4  # Thread pitch (px).
	for y in N:
		for x in N:
			var warp := sin(PI * float(x % T) / T)
			var weft := sin(PI * float(y % T) / T)
			var over := ((x / T + y / T) % 2) == 0
			var thread := warp if over else weft
			var v := 0.8 + 0.12 * thread
			var s := ArtDirection.wrap_noise(slub, 32, x * 32.0 / N, (y / T) * 2.0 * T / N * 4.0)
			if s > 0.78 and not over:
				v += 0.06
			v += (ArtDirection.wrap_noise(lat, 16, x * 2.0 / N, y * 2.0 / N) - 0.5) * 0.12
			_put(img, x, y, v)
	return img


## Worn canvas: a coarse weave, scuffs and two stitched patch outlines per
## tile, like a suit that has been mended many times.
static func canvas() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(53)
	const T := 6
	var patches := [Rect2i(28, 36, 74, 58), Rect2i(150, 140, 60, 80)]
	for y in N:
		for x in N:
			var over := ((x / T + y / T) % 2) == 0
			var thread := sin(PI * float((x if over else y) % T) / T)
			var v := 0.82 + 0.08 * thread
			var g := ArtDirection.wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N) * 0.6 \
				+ ArtDirection.wrap_noise(lat, 16, x * 4.0 / N + 7.0, y * 4.0 / N + 2.0) * 0.4
			v += (g - 0.5) * 0.18
			if g > 0.72:
				v -= 0.08  # Grime.
			for r in patches:
				var rr: Rect2i = r
				var dx := mini(absi(x - rr.position.x), absi(x - rr.end.x))
				var dy := mini(absi(y - rr.position.y), absi(y - rr.end.y))
				var inside := rr.has_point(Vector2i(x, y))
				if inside:
					v += 0.05
				var edge := (dx < 2 and y >= rr.position.y and y <= rr.end.y) or (dy < 2 and x >= rr.position.x and x <= rr.end.x)
				if edge:
					v = 0.55
				elif inside and (dx == 4 or dy == 4) and ((x + y) / 4) % 2 == 0:
					v = 0.66  # Stitches just inside the patch edge.
			_put(img, x, y, v)
	return img


## Frost crust: Voronoi ice cells with dark cracks, lighter rime crystals
## near the cracks and a pitted inside.
static func frost() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(71)
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	const G := 6  # Cells per side.
	var pts: Array[Vector2] = []
	for k in G * G:
		pts.append(Vector2((k % G + rng.randf_range(0.15, 0.85)) * N / G, (k / G + rng.randf_range(0.15, 0.85)) * N / G))
	for y in N:
		for x in N:
			var p := Vector2(x, y)
			var d1 := INF
			var d2 := INF
			var cx := x * G / N
			var cy := y * G / N
			# Only the 3 x 3 cells around this one can hold the nearest points.
			for oy in [-1, 0, 1]:
				for ox in [-1, 0, 1]:
					var gx: int = cx + ox
					var gy: int = cy + oy
					var q: Vector2 = pts[posmod(gy, G) * G + posmod(gx, G)]
					q += Vector2((gx - posmod(gx, G)) * N / G, (gy - posmod(gy, G)) * N / G)
					var d := p.distance_to(q)
					if d < d1:
						d2 = d1
						d1 = d
					elif d < d2:
						d2 = d
			var crack := d2 - d1
			var g := ArtDirection.wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N)
			var v := 0.86 + (g - 0.5) * 0.12
			if crack < 1.6:
				v = 0.48
			elif crack < 6.0:
				v = 0.98 - crack * 0.01
			_put(img, x, y, v)
	return img
