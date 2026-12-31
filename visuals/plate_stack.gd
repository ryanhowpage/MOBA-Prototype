class_name PlateStack
extends RefCounted
## Keeps the health bars over Voyagers (and their copies) readable when they
## bunch up. Only the bars stack: the bar lowest on screen (usually the Voyager
## nearest the camera) stays put and each one above it rises just clear of the
## ones already placed. Your own bar never moves, the others make room for it.
## A name that a bar or another name would cover fades out until there is room,
## so a crowd is a short stack of bars close to their owners. Champion runs
## step() once a frame.

## Pixels kept between two stacked bars.
const GAP := 3.0
## Pixels a raised bar counts as higher than it is, so two Voyagers side by
## side don't keep trading places.
const STICKY := 14.0
## How fast bars glide to their new height and names fade (1 / s).
const GLIDE := 12.0
const NAME_FADE := 8.0
## Free pixels a hidden name needs around it before it comes back.
const NAME_ROOM := 6.0
## Meters a line of plate text stands. A billboard label's own box is no help:
## it is as tall as the text is wide.
const TEXT_HEIGHT := 0.22

## Where Voyagers' bars, names and bodies are on screen this frame, so minion
## health bars can step back behind them (Minion._behind_voyager).
static var screen_rects: Array[Rect2] = []


## The name over `u`: a Voyager's own label, or the one a copy was given.
static func name_label(u) -> Label3D:
	return u._name_label if u is Champion else u.get_meta("plate", null)


## `u`'s health and mana bars (and cooldown line) on screen before any lift, and
## the pixels one meter of lift moves them. Null if off camera, dead or hidden.
static func bar_rect(u, cam: Camera3D):
	if name_label(u) == null or not u.is_inside_tree() or not u.visible or not u.alive:
		return null
	if u is Champion and u.hidden_in_peak_drop():
		return null  # its bar isn't drawn, so nothing makes room for it
	var c: Vector3 = u.global_position + Vector3(0, u.bar_height_offset, 0)
	if cam.is_position_behind(c):
		return null
	var s0 := cam.unproject_position(c)
	# Bars face the camera, but lifts and labels go straight up in the world,
	# which the tilted camera shows shorter.
	var ppm := s0.distance_to(cam.unproject_position(c + cam.global_basis.y))
	var up := s0.y - cam.unproject_position(c + Vector3.UP).y
	if ppm <= 0.001 or up <= 0.001:
		return null
	var k: float = u.plate_scale * u.bar_grow
	var w: float = (u.bar_width + 0.16) * k * ppm
	var top := (Unit.VOYAGER_BAR_HEIGHT * 0.5 + 0.075) * k * ppm
	var bottom := 0.28 * k * ppm
	var cd: Label3D = u._cd_label if u is Champion else null
	if cd != null and cd.text != "":
		w = maxf(w, cd.get_aabb().size.x * u.plate_scale * ppm)
		bottom = (Champion.CD_DROP * up + TEXT_HEIGHT * 0.5 * ppm) * u.plate_scale
	return [Rect2(s0.x - w * 0.5, s0.y - top, w, top + bottom), up]


## Where `u`'s name is on screen when its bar is lifted `lift` pixels.
static func _name_rect(u, cam: Camera3D, up: float, lift: float) -> Rect2:
	var c: Vector3 = u.global_position + Vector3(0, u.bar_height_offset, 0)
	var s0 := cam.unproject_position(c)
	var ppm := s0.distance_to(cam.unproject_position(c + cam.global_basis.y))
	var size: Vector3 = name_label(u).get_aabb().size * u.plate_scale * ppm
	var mid: float = s0.y - Champion.NAME_RISE * u.plate_scale * up - lift
	var high: float = TEXT_HEIGHT * u.plate_scale * ppm
	return Rect2(s0.x - size.x * 0.5, mid - high * 0.5, size.x, high)


## Once a frame: sets every plate's lift and which names show.
static func step(vp: Viewport, delta: float) -> void:
	screen_rects.clear()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam == null:
		return
	# Ties go to the first in line. A copy starts right on its Voyager, so with
	# Voyagers always first the raised bar would be the copy's every time.
	var under := []
	var over := []
	for u in cam.get_tree().get_nodes_in_group(Champion.COPIES):
		if u.plate_side == 0:
			_start_copy(u)
		(under if u.plate_side > 0 else over).append(u)
	var all: Array = under + Game.voyagers + over
	var shown := []
	var rects := []
	var ups := []
	var order := []
	for u in all:
		if not is_instance_valid(u) or name_label(u) == null:
			continue
		if not u is Champion:
			_scale_copy(u, cam)
		var info = bar_rect(u, cam)
		if info == null:
			u.plate_lift_target = 0.0
			continue
		shown.append(u)
		rects.append(info[0])
		ups.append(info[1])
		var own: bool = u == Game.player and not Game.spectating
		order.append(INF if own else info[0].end.y - (STICKY if u.plate_lift_target > 0.0 else 0.0))
	var up_px := lifts(rects, GAP, order)
	var bars: Array[Rect2] = []
	for i in shown.size():
		shown[i].plate_lift_target = up_px[i] / ups[i]
		bars.append(Rect2(rects[i].position - Vector2(0, up_px[i]), rects[i].size))
	_pick_names(shown, bars, ups, up_px, order, cam)
	for u in all:
		if is_instance_valid(u) and name_label(u) != null:
			_glide(u, delta)


## A new copy starts with the plate as it is over the Voyager it stands on, so
## it doesn't glide or fade into place beside one that is there already.
static func _start_copy(u) -> void:
	u.plate_side = 1 if randf() < 0.5 else -1
	if name_label(u) == null:
		return
	for v in Game.voyagers:
		if is_instance_valid(v) and v.team == u.team and v.visible and Game.flat_dist(v.global_position, u.global_position) < 0.5:
			u.plate_lift = v.plate_lift
			u.plate_lift_target = v.plate_lift_target
			u.plate_name = v.plate_name
			u.plate_name_on = v.plate_name_on
			_place_copy(u)
			_show_name(u)
			return


## Shows each name with nothing over it. Names are placed from the bottom of
## the screen up, like the bars.
static func _pick_names(shown: Array, bars: Array[Rect2], ups: Array, up_px: PackedFloat32Array, order: Array, cam: Camera3D) -> void:
	var line := range(shown.size())
	line.sort_custom(func(a, b): return order[a] > order[b] or (order[a] == order[b] and a < b))
	var names: Array[Rect2] = []
	for i in line:
		var u = shown[i]
		var r := _name_rect(u, cam, ups[i], up_px[i])
		var room := r if u.plate_name_on else r.grow(NAME_ROOM)
		var free := true
		for j in bars.size():
			free = free and (j == i or not bars[j].intersects(room))
		for q in names:
			free = free and not q.intersects(room)
		u.plate_name_on = free
		var all := bars[i]
		if free:
			names.append(r)
			all = all.merge(r)
		# Down to the feet.
		var feet := maxf(cam.unproject_position(u.global_position).y, all.end.y)
		screen_rects.append(Rect2(all.position, Vector2(all.size.x, feet - all.position.y)))


static func _glide(u, delta: float) -> void:
	var t: float = u.plate_lift_target
	if u.plate_lift != t:
		u.plate_lift = t if absf(u.plate_lift - t) < 0.01 else lerpf(u.plate_lift, t, 1.0 - exp(-GLIDE * delta))
		if u is Champion:
			u._place_plate()
		else:
			_place_copy(u)
	var want := 1.0 if u.plate_name_on else 0.0
	if u.plate_name != want:
		u.plate_name = move_toward(u.plate_name, want, NAME_FADE * delta)
		_show_name(u)


static func _show_name(u) -> void:
	var l := name_label(u)
	l.modulate.a = u.plate_name
	l.outline_modulate.a = u.plate_name


## Grows a copy's plate with the camera's distance as Champion._update_plate_scale does.
static func _scale_copy(u, cam: Camera3D) -> void:
	var k := clampf(cam.global_position.distance_to(u.global_position) / Champion.PLATE_REF_DIST, 1.0, Champion.PLATE_MAX_SCALE)
	if not is_equal_approx(k, u.plate_scale):
		u.plate_scale = k
		name_label(u).scale = Vector3.ONE * k
		_place_copy(u)


static func _place_copy(u) -> void:
	name_label(u).position.y = u.bar_height_offset + Champion.NAME_RISE * u.plate_scale + u.plate_lift
	if u._bar_root != null:
		u._bar_root.position.y = u.bar_height_offset + u.plate_lift


## How many pixels to lift each rect in `rects` (same order) so no two overlap.
## `keys` says who is placed first (highest first); without it, the lowest on
## screen is.
static func lifts(rects: Array, gap := GAP, keys := []) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(rects.size())
	var order := range(rects.size())
	# Whole pixels, and ties keep their order, so plates don't swap.
	order.sort_custom(func(a, b):
		var ya: float = roundf(keys[a] if keys else rects[a].end.y)
		var yb: float = roundf(keys[b] if keys else rects[b].end.y)
		return ya > yb or (ya == yb and a < b))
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
