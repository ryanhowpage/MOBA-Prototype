class_name Minimap
extends Control
## Top-down map of the lane in the corner of the screen: towers, cores,
## minions, champions and wards as team-coloured marks, and a box showing what
## the camera sees. Enemy units hidden by the fog of war are left off (once the
## fog exists; until then everything is shown). Read-only.

## Ground area the minimap covers (world units, the lane runs along X).
const WORLD_HALF := Vector2(52.0, 15.0)
const COL_BLUE := Color(0.3, 0.55, 1.0)
const COL_RED := Color(1.0, 0.32, 0.28)
const COL_GROUND := Color(0.06, 0.06, 0.12)
const COL_LANE := Color("222C42")
const SWEEP_SECONDS := 4.0

var champ = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(_delta: float) -> void:
	queue_redraw()


## World position on the ground -> minimap pixel.
func to_map(p: Vector3) -> Vector2:
	return Vector2(
		(p.x + WORLD_HALF.x) / (WORLD_HALF.x * 2.0) * size.x,
		(p.z + WORLD_HALF.y) / (WORLD_HALF.y * 2.0) * size.y)


func _team_color(t: int) -> Color:
	return COL_BLUE if t == Game.TEAM_BLUE else COL_RED


## Duck-typed so the minimap works with or without the fog of war.
func _visible(u) -> bool:
	if champ == null or not is_instance_valid(champ):
		return true
	if Game.has_method("can_see"):
		return Game.can_see(champ.team, u)
	return true


func _draw() -> void:
	var scale_x := size.x / (WORLD_HALF.x * 2.0)
	var scale_z := size.y / (WORLD_HALF.y * 2.0)
	draw_rect(Rect2(Vector2.ZERO, size), COL_GROUND)
	# Lane strip (92 x 7 in the world) and centre line.
	var lane_tl := to_map(Vector3(-46, 0, -3.5))
	draw_rect(Rect2(lane_tl, Vector2(92 * scale_x, 7 * scale_z)), COL_LANE)
	var mid_top := to_map(Vector3(0, 0, -3.5))
	draw_line(mid_top, mid_top + Vector2(0, 7 * scale_z), Color(DarkRelay.SIGNAL, 0.6), 1.0)
	# Fountains.
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var fx := -LaneMap.FOUNTAIN_X if t == Game.TEAM_BLUE else LaneMap.FOUNTAIN_X
		draw_circle(to_map(Vector3(fx, 0, 0)), Champion.FOUNTAIN_RADIUS * scale_x, Color(_team_color(t), 0.25))

	var champs := []
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive:
			continue
		if u.is_champion:
			champs.append(u)
			continue
		if not _visible(u):
			continue
		var p := to_map(u.global_position)
		var col := _team_color(u.team)
		if u is CoreStructure:
			_diamond(p, 8.0, col)
		elif u.is_structure:
			var r := Rect2(p - Vector2(5, 5), Vector2(10, 10))
			draw_rect(r, col.darkened(0.2))
			draw_rect(r, Color(0, 0, 0), false, 1.0)
			# Health shown as a thin bar under the tower.
			var f: float = clampf(u.hp / maxf(u.max_hp, 1.0), 0.0, 1.0)
			draw_rect(Rect2(p + Vector2(-6, 7), Vector2(12 * f, 2)), Color(0.9, 0.9, 0.9))
		elif "is_ward" in u and u.is_ward:
			_diamond(p, 4.0, Color(1.0, 0.9, 0.4) if u.team == champ_team() else col)
		else:
			draw_circle(p, 2.2, col.lightened(0.15))

	# Champions on top, the player last with a white ring.
	for c in champs:
		if c == champ or not _visible(c):
			continue
		_champ_mark(c, false)
	if champ != null and is_instance_valid(champ) and champ.alive:
		_champ_mark(champ, true)

	_draw_camera_box()
	_draw_sweep()
	draw_rect(Rect2(Vector2.ZERO, size), Color(DarkRelay.UI_LINE, 0.7), false, 2.0)


func champ_team() -> int:
	return champ.team if champ != null and is_instance_valid(champ) else Game.TEAM_BLUE


func _champ_mark(c, is_me: bool) -> void:
	var p := to_map(c.global_position)
	draw_circle(p, 6.5, Color(1, 1, 1) if is_me else Color(0, 0, 0))
	draw_circle(p, 5.0, _team_color(c.team))
	var font := get_theme_default_font()
	draw_string(font, p + Vector2(-6, 4), c.unit_name.substr(0, 1), HORIZONTAL_ALIGNMENT_CENTER, 12, 10, Color(1, 1, 1))


func _diamond(p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(0, 0, 0), 1.0)


## Outline of the ground the camera can see.
func _draw_camera_box() -> void:
	var cam := Game.camera
	if cam == null or not is_instance_valid(cam):
		return
	var vsize := get_viewport().get_visible_rect().size
	var pts := PackedVector2Array()
	for s in [Vector2.ZERO, Vector2(vsize.x, 0), vsize, Vector2(0, vsize.y)]:
		var origin := cam.project_ray_origin(s)
		var dir := cam.project_ray_normal(s)
		if dir.y > -0.0001:
			return
		var g := origin + dir * (-origin.y / dir.y)
		pts.append(to_map(g))
	pts.append(pts[0])
	draw_polyline(pts, Color(1, 1, 1, 0.8), 1.0)


## Sensor-screen sweep: a faint line that crosses the map every few seconds.
func _draw_sweep() -> void:
	var x := fmod(Time.get_ticks_msec() / 1000.0, SWEEP_SECONDS) / SWEEP_SECONDS * size.x
	for i in 6:
		var a := 0.22 * (1.0 - i / 6.0)
		draw_line(Vector2(x - i * 3.0, 0), Vector2(x - i * 3.0, size.y), Color(DarkRelay.UI_LINE, a), 2.0)
