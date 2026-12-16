class_name VoyagerSwatch
extends Control
## A Voyager's identity swatch: its color (ChampionData.color_tint) with its
## mark (ChampionData.color_mark) drawn over it in a darker shade. Hue alone
## runs out of clearly different colors long before the roster does, so
## Voyagers that share a hue family always get different marks: about twelve
## hue families times seven marks gives room for more than 66 Voyagers.

const MARKS := ["solid", "stripes", "chevrons", "dots", "checks", "waves", "dial_ticks", "peaks", "teeth"]

var color := Color.WHITE:
	set(v):
		color = v
		queue_redraw()
var mark := "solid":
	set(v):
		mark = v
		queue_redraw()


## A swatch for Voyager `d`.
static func of(d) -> VoyagerSwatch:
	var s := VoyagerSwatch.new()
	s.color = d.color_tint
	s.mark = d.color_mark
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, color)
	if mark == "solid" or size.x < 4.0 or size.y < 4.0:
		return
	var ink := color.darkened(0.45)
	var h := size.y
	match mark:
		"stripes":
			var step := maxf(h * 0.9, 6.0)
			var x := -h
			while x < size.x:
				draw_colored_polygon(_clip([Vector2(x, h), Vector2(x + h, 0), Vector2(x + h + step * 0.4, 0), Vector2(x + step * 0.4, h)]), ink)
				x += step
		"chevrons":
			var step := maxf(h * 1.2, 8.0)
			var x := 0.0
			while x < size.x:
				var pts := PackedVector2Array([Vector2(x, 0), Vector2(x + h * 0.5, h * 0.5), Vector2(x, h)])
				draw_polyline(pts, ink, maxf(h * 0.18, 1.5), true)
				x += step
		"dots":
			var step := maxf(h * 0.9, 6.0)
			var x := step * 0.5
			while x < size.x:
				draw_circle(Vector2(x, h * 0.5), h * 0.22, ink)
				x += step
		"checks":
			var c := maxf(h * 0.5, 3.0)
			var row := 0
			var y := 0.0
			while y < h:
				var x := c * float(row % 2)
				while x < size.x:
					draw_rect(Rect2(x, y, c, c).intersection(r), ink)
					x += c * 2.0
				y += c
				row += 1
		"peaks", "teeth":
			if mark == "teeth":
				draw_set_transform(Vector2(0, h), 0.0, Vector2(1, -1))
			var step := maxf(h, 7.0)
			var x := 0.0
			while x < size.x:
				draw_colored_polygon(_clip([Vector2(x, h), Vector2(x + step * 0.5, h * 0.18), Vector2(x + step, h)]), ink)
				x += step
		"dial_ticks":
			var center := size * 0.5
			var radius := minf(size.x, size.y) * 0.45
			for tick in 12:
				var dir := Vector2.UP.rotated(tick * TAU / 12.0)
				draw_line(center + dir * radius * 0.65, center + dir * radius, ink, 1.5)
		"waves":
			var pts := PackedVector2Array()
			var x := 0.0
			while x <= size.x:
				pts.append(Vector2(x, h * 0.5 + sin(x / maxf(h, 4.0) * PI) * h * 0.28))
				x += 2.0
			draw_polyline(pts, ink, maxf(h * 0.2, 1.5), true)


## Keeps a polygon inside the swatch.
func _clip(pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(Vector2(clampf(p.x, 0.0, size.x), clampf(p.y, 0.0, size.y)))
	return out
