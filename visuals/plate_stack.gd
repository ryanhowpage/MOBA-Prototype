class_name PlateStack
extends RefCounted
## Keeps Voyager name plates from drawing on top of each other. Given each
## plate's rectangle on screen, it works out how far to lift each one so
## none overlap: the plate lowest on screen (usually the Voyager nearest the
## camera) stays put, and each plate above it rises just clear of the ones
## already placed. Champion._stack_plates feeds it every frame.

## Pixels kept between two stacked plates.
const GAP := 3.0


## How many pixels to lift each rect in `rects` (same order) so no two overlap.
static func lifts(rects: Array, gap := GAP) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(rects.size())
	var order := range(rects.size())
	# Lowest on screen first; ties keep their order so plates don't swap.
	order.sort_custom(func(a, b):
		var ya: float = rects[a].end.y
		var yb: float = rects[b].end.y
		return ya > yb or (is_equal_approx(ya, yb) and a < b))
	var placed: Array[Rect2] = []
	for i in order:
		var r: Rect2 = rects[i]
		var lift := 0.0
		var moved := true
		var tries := 0
		# Each pass lifts strictly higher, so this ends; the cap is a guard.
		while moved and tries <= placed.size():
			moved = false
			tries += 1
			var cur := Rect2(r.position - Vector2(0, lift), r.size)
			for q in placed:
				if _overlaps(cur, q, gap):
					lift = maxf(lift, r.end.y - q.position.y + gap) + 0.01
					moved = true
					break
		out[i] = lift
		placed.append(Rect2(r.position - Vector2(0, lift), r.size))
	return out


static func _overlaps(a: Rect2, b: Rect2, gap: float) -> bool:
	return a.position.x < b.end.x and b.position.x < a.end.x \
			and a.position.y < b.end.y + gap - 0.001 and b.position.y < a.end.y + gap - 0.001
