extends RefCounted
## The surface patterns for Voyager paint (ArtDirection.SURFACE), drawn to
## art/surfaces by bake.gd. Each is a small tileable grayscale image that the paint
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
			v += (wrap_noise(lat, 16, x * 8.0 / N, y * 8.0 / N, 8, 8) - 0.5) * 0.06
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
			v += (wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N) - 0.5) * 0.05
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
			var s := wrap_noise(slub, 32, x * 32.0 / N, (y / T) * 8.0 * T / N, 32, 8)
			if s > 0.78 and not over:
				v += 0.06
			v += (wrap_noise(lat, 16, x * 2.0 / N, y * 2.0 / N, 2, 2) - 0.5) * 0.12
			_put(img, x, y, v)
	return img


## Worn canvas: a coarse weave, scuffs and two stitched patch outlines per
## tile, like a suit that has been mended many times.
static func canvas() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(53)
	const THREADS := 42.0  # An even number of threads closes the alternating weave.
	var patches := [Rect2i(28, 36, 74, 58), Rect2i(150, 140, 60, 80)]
	for y in N:
		for x in N:
			var tx := x * THREADS / N
			var ty := y * THREADS / N
			var over := (int(tx) + int(ty)) % 2 == 0
			var thread := sin(PI * fposmod(tx if over else ty, 1.0))
			var v := 0.82 + 0.08 * thread
			var g := wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N) * 0.6 \
				+ wrap_noise(lat, 16, x * 4.0 / N, y * 4.0 / N, 4, 4, 7, 2) * 0.4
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
			var g := wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N)
			var v := 0.86 + (g - 0.5) * 0.12
			if crack < 1.6:
				v = 0.48
			elif crack < 6.0:
				v = 0.98 - crack * 0.01
			_put(img, x, y, v)
	return img


## Brushed metal: fine streaks running one way, a few deeper scratches and
## faint panel seams.
static func brushed() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(83)
	var rng := RandomNumberGenerator.new()
	rng.seed = 89
	var streak := PackedFloat32Array()
	for y in N:
		streak.append(rng.randf_range(-0.05, 0.05))
	for y in N:
		for x in N:
			var v := 0.86 + streak[y] + (wrap_noise(lat, 16, x * 2.0 / N, y * 16.0 / N, 2, 16) - 0.5) * 0.08
			if (x % 128) < 2:
				v = 0.58  # Panel seam.
			_put(img, x, y, v)
	for k in 10:
		# A few long diagonal scratches.
		var x0 := rng.randi_range(0, N - 1)
		var y0 := rng.randi_range(0, N - 1)
		for t in rng.randi_range(20, 60):
			var xx := posmod(x0 + t, N)
			var yy := posmod(y0 + t / 3, N)
			_put(img, xx, yy, 0.98)
	return img


## Hex cells: a honeycomb of faceted cells with dark edges and a lighter
## inner bevel, like crystal or armored void-glass.
static func hex() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(97)
	# 4 cells across and 4 rows down so the tile wraps (slightly stretched
	# from a regular hex).
	var w := N / 4.0
	var hh := N / 4.0
	for y in N:
		for x in N:
			# Nearest center on a hex lattice (offset rows), wrapped.
			var best := INF
			var second := INF
			for row in range(0, 4):
				var cy := row * hh
				var off := (w * 0.5) if posmod(row, 2) != 0 else 0.0
				for col in range(0, 4):
					var cx := col * w + off
					var dx := fposmod(x - cx + N * 0.5, N) - N * 0.5
					var dy := fposmod(y - cy + N * 0.5, N) - N * 0.5
					var d := sqrt(dx * dx + dy * dy)
					if d < best:
						second = best
						best = d
					elif d < second:
						second = d
			var edge := second - best
			var v := 0.88 + (wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N) - 0.5) * 0.06
			if edge < 2.0:
				v = 0.52
			elif edge < 6.0:
				v = 0.97
			_put(img, x, y, v)
	return img


## Shark skin: small overlapping scales in staggered rows, each darker at
## its trailing edge.
static func scale() -> Image:
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	var lat := _lattice(101)
	const S := 16  # Scale width (px).
	for y in N:
		for x in N:
			var row := y / S
			var sx := float((x + (S / 2 if row % 2 == 1 else 0)) % S) / S
			var sy := float(y % S) / S
			# A rounded scale: brightest at its middle, a dark rim where the
			# next row overlaps it.
			var r := Vector2(sx - 0.5, sy * 1.1).length()
			var v := 0.98 - r * 0.22
			if r > 0.66:
				v = 0.66
			v += (wrap_noise(lat, 16, x * 8.0 / N, y * 8.0 / N, 8, 8) - 0.5) * 0.06
			_put(img, x, y, v)
	return img


## The default surface: wide plates with their own shade, thin dark seams,
## soft grime and light chips along seams.
static func plates() -> Image:
	const P := 128  # One plate's height.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tone := PackedFloat32Array()
	for k in 2:
		tone.append(rng.randf_range(-0.05, 0.05))
	var lat := PackedFloat32Array()
	for k in 16 * 16:
		lat.append(rng.randf())
	var img := Image.create(N, N, true, Image.FORMAT_L8)
	for y in N:
		var row := y / P
		for x in N:
			# Distance (px) to the nearest seam of this plate.
			var sx := mini(x, N - x)
			var sy := mini(y % P, P - y % P)
			var seam := mini(sx, sy)
			var g := wrap_noise(lat, 16, x * 16.0 / N, y * 16.0 / N) * 0.6 \
				+ wrap_noise(lat, 16, x * 4.0 / N, y * 4.0 / N, 4, 4, 3, 5) * 0.4
			var v := ArtDirection.DETAIL_MEAN + tone[row] + (g - 0.5) * 0.1
			if seam < 2:
				v *= 0.5
			elif seam < 3:
				v *= 0.75
			elif seam < 9 and g > 0.68:
				v = 1.0
			img.set_pixel(x, y, Color(v, v, v))
	return img


## Value noise on an n x n lattice that wraps, so the texture tiles.
## Wrap at the sampled span, which can be a smaller rectangle within the lattice.
static func wrap_noise(lat: PackedFloat32Array, n: int, x: float, y: float,
		span_x := 0, span_y := 0, start_x := 0, start_y := 0) -> float:
	var ix := int(floor(x))
	var iy := int(floor(y))
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var w := span_x if span_x > 0 else n
	var h := span_y if span_y > 0 else n
	var x0 := start_x + posmod(ix, w)
	var x1 := start_x + posmod(ix + 1, w)
	var y0 := start_y + posmod(iy, h)
	var y1 := start_y + posmod(iy + 1, h)
	var a := lerpf(lat[y0 * n + x0], lat[y0 * n + x1], fx)
	var b := lerpf(lat[y1 * n + x0], lat[y1 * n + x1], fx)
	return lerpf(a, b, fy)
