extends Control
## A circular crop of the actual Voyager portrait with a class-colored ring.
var voyager: ChampionData:
	set(value):
		if voyager != value:
			voyager = value
			material = AbilityIcons.sharp_material() if voyager != null else null
			queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(44, 44)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(center.x, center.y)
	var ring: Color = VoyagerSelectLayout.class_color(voyager) if voyager != null else VoyagerSelectLayout.BORDER
	draw_circle(center, radius, ring, true, -1, true)
	draw_circle(center, radius - 2, VoyagerSelectLayout.BG, true, -1, true)
	if voyager == null:
		draw_string(get_theme_default_font(), Vector2(0, center.y + 6), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, VoyagerSelectLayout.DIM)
		return
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var direction := Vector2.RIGHT.rotated(TAU * i / 40.0)
		points.append(center + direction * (radius - 2))
		uvs.append(Vector2(0.5, 0.5) + direction * 0.5)
	draw_colored_polygon(points, Color.WHITE, uvs, AbilityIcons.broadcast_portrait(voyager))
