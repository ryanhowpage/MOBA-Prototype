extends Control
## A circular crop of the actual Voyager portrait with a class-colored ring.
const CLASS_COLORS := {
	"Warden": Color("#59aada"), "Mage": Color("#b593e8"), "Assassin": Color("#ed798a"),
	"Fighter": Color("#df985c"), "Tank": Color("#76b597"), "Marksman": Color("#dbc564"),
	"Enchanter": Color("#6bc8c6"), "Engage": Color("#a8bce3"),
}
var voyager: ChampionData:
	set(value):
		if voyager != value:
			voyager = value
			queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(36, 36)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size * 0.5
	var radius := minf(center.x, center.y)
	var ring: Color = CLASS_COLORS.get(voyager.champion_class, voyager.color_tint) if voyager != null else DarkRelay.UI_LINE
	draw_circle(center, radius, ring, true, -1, true)
	draw_circle(center, radius - 2, DarkRelay.HULL, true, -1, true)
	if voyager == null:
		draw_string(get_theme_default_font(), Vector2(0, center.y + 6), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 17)
		return
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var direction := Vector2.RIGHT.rotated(TAU * i / 40.0)
		points.append(center + direction * (radius - 2))
		uvs.append(Vector2(0.5, 0.5) + direction * 0.5)
	draw_colored_polygon(points, Color.WHITE, uvs, AbilityIcons.portrait(voyager))
