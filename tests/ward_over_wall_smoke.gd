extends Node
## Headless test for League-style wards over walls. Run from the project
## folder:
##   godot --headless --path . res://tests/ward_over_wall_smoke.tscn
## 1. A ward aimed past a lane wall, with the wall at the edge of its range,
##    lands on the wall's far side (not snapped back to the near side).
## 2. The same for a jungle block, and for a click inside a wall's far half.
## 3. A click in the wall's near half still lands on the near side.
## 4. Open ground in range lands exactly where clicked; out of range it is
##    pulled in to place_range as before.
## 5. Placing the ward for real puts it where the preview said.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	get_tree().current_scene = null
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _put(c, p: Vector3) -> void:
	c.global_position = p
	if "_last_pos" in c:
		c._last_pos = p
	if c.has_method("stop"):
		c.stop()


func _v3(q: Vector2) -> Vector3:
	return Vector3(q.x, 0.0, q.y)


## A lane wall segment whose middle has open ground `reach` out on one side
## and 2.5 m out on the other: [middle, normal toward the open side].
func _find_wall(reach: float) -> Array:
	var walls = Game.walls
	for s in walls.segments:
		var a := Vector2(s.x, s.y)
		var b := Vector2(s.z, s.w)
		if a.distance_to(b) < 3.0:
			continue
		var m := (a + b) * 0.5
		var n := (b - a).orthogonal().normalized()
		for sgn in [1.0, -1.0]:
			var nn: Vector2 = n * sgn
			var ok := true
			for d in [reach, reach - 1.0, -1.0, -1.5, -2.0, -2.5]:
				if not Game.spot_clear(_v3(m + nn * d), 0.6):
					ok = false
			if ok and walls.block_at(m) < 0:
				return [m, nn]
	return []


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	var me: Champion = Game.player
	var ward_item := Shop.get_item("scout_ward")
	_check(me != null and ward_item != null and Game.walls != null, "match, player, Scout Ward and walls are set up")
	if me == null or ward_item == null or Game.walls == null:
		return
	var reach: float = ward_item.param("place_range", 6.0)
	var half: float = Game.walls.half

	var found := _find_wall(reach)
	_check(not found.is_empty(), "found a lane wall with open ground on both sides")
	if not found.is_empty():
		var m: Vector2 = found[0]
		var n: Vector2 = found[1]
		_put(me, _v3(m + n * reach))
		# 1. Aim 2 m past the wall: the range pulls the aim onto the wall.
		var land := me.ward_landing(_v3(m - n * 2.0), ward_item)
		var side := (Vector2(land.x, land.z) - m).dot(n)
		_check(side < -half, "ward aimed over a lane wall lands on its far side (%.2f)" % side)
		_check(Game.spot_clear(land, 0.3), "and on open ground")
		_check(Game.flat_dist(land, me.global_position) <= reach + 2.0 + 0.01, "within place_range plus the wall allowance")
		# 2. Click inside the wall's far half (in range).
		_put(me, _v3(m + n * (reach - 1.0)))
		land = me.ward_landing(_v3(m - n * half * 0.6), ward_item)
		_check((Vector2(land.x, land.z) - m).dot(n) < -half, "click in the wall's far half lands on the far side")
		# 3. Click in the near half.
		land = me.ward_landing(_v3(m + n * half * 0.6), ward_item)
		_check((Vector2(land.x, land.z) - m).dot(n) > half, "click in the wall's near half lands on the near side")
		# 5. Place for real: the ward stands where the preview said.
		_put(me, _v3(m + n * reach))
		me.inventory.ward_charges = max(me.inventory.ward_charges, 1)
		var expect := me.ward_landing(_v3(m - n * 2.0), ward_item)
		if me.inventory.ward_item() != null:
			_check(me.order_place_ward(_v3(m - n * 2.0)), "placing the ward over the wall works")
			var placed = me.placed_wards.back() if not me.placed_wards.is_empty() else null
			_check(placed != null and Game.flat_dist(placed.global_position, expect) < 0.01, "placed ward stands on the far side, as previewed")

	# 2b. A jungle block: aim over its edge from outside, with place_range
	# ending inside the block and open ground just past it.
	var tested_block := false
	for poly in Game.walls.blocks:
		var box := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			box = box.expand(v)
		var c := box.get_center()
		for dir in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2(1, 1).normalized(), Vector2(1, -1).normalized(), Vector2(-1, 1).normalized(), Vector2(-1, -1).normalized()]:
			var exit_d := 0.0
			while Game.walls.block_at(c + dir * exit_d) >= 0 and exit_d < 30.0:
				exit_d += 0.1
			var far_pt: Vector2 = c + dir * (exit_d + 1.2)
			var cast_pt: Vector2 = far_pt - dir * (reach + 1.5)
			if Game.walls.block_at(cast_pt) >= 0 or not Game.spot_clear(_v3(cast_pt), 0.4) \
					or not Game.spot_clear(_v3(far_pt), 0.4) or Game.spot_clear(_v3(cast_pt + dir * reach), 0.3):
				continue
			_put(me, _v3(cast_pt))
			var land := me.ward_landing(_v3(far_pt + dir * 1.0), ward_item)
			var along := (Vector2(land.x, land.z) - cast_pt).dot(dir)
			_check(along > reach and Game.spot_clear(land, 0.3),
				"ward aimed over a jungle block's edge lands on open ground past it (%.2f m out)" % along)
			tested_block = true
			break
		if tested_block:
			break
	_check(tested_block, "found a jungle block edge to ward over")

	# 2c. Deep in a wide block, the nearest open edge can be its far side,
	# well out of range: a ward never lands past place_range + the wall
	# allowance. Sweep casters around every block, aiming into it.
	var cap := reach + Champion.WARD_WALL_REACH + 0.05
	var worst := 0.0
	var tries := 0
	for poly in Game.walls.blocks:
		var box := Rect2(poly[0], Vector2.ZERO)
		for v in poly:
			box = box.expand(v)
		var c := box.get_center()
		for k in 16:
			var dir := Vector2.RIGHT.rotated(k * TAU / 16.0)
			var cast_pt: Vector2 = c + dir * (box.size.length() * 0.5 + 1.0)
			if not Game.spot_clear(_v3(cast_pt), 0.4):
				continue
			for aim_d in [reach - 0.5, reach, reach + 3.0]:
				_put(me, _v3(cast_pt))
				var land := me.ward_landing(_v3(cast_pt - dir * aim_d), ward_item)
				worst = maxf(worst, Game.flat_dist(land, _v3(cast_pt)))
				tries += 1
	_check(tries > 50 and worst <= cap, "aiming into wide blocks never lands past place_range + the allowance (worst %.2f m of %.2f, %d tries)" % [worst, cap, tries])
	_put(me, Vector3(-42.40041, 0, -34.56141))
	if Game.spot_clear(me.global_position, 0.3):
		var land := me.ward_landing(Vector3(-44.69651, 0, -29.01814), ward_item)
		_check(Game.flat_dist(land, me.global_position) <= cap, "Neon's thick-block case stays in range (%.2f m)" % Game.flat_dist(land, me.global_position))

	# 4. Open ground.
	var open := me.global_position
	for k in 40:
		var cand := Vector3(-20.0 + k, 0.0, 0.0)
		if Game.spot_clear(cand, 1.0) and Game.spot_clear(cand + Vector3(3, 0, 0), 1.0) and Game.spot_clear(cand + Vector3(reach, 0, 0), 1.0):
			open = cand
			break
	_put(me, open)
	var aim := open + Vector3(3, 0, 0)
	_check(me.ward_landing(aim, ward_item).is_equal_approx(aim), "open ground in range lands exactly where clicked")
	var far_aim := open + Vector3(reach + 4.0, 0, 0)
	var land_far := me.ward_landing(far_aim, ward_item)
	if Game.spot_clear(open + Vector3(reach, 0, 0), 0.3):
		_check(absf(Game.flat_dist(land_far, open) - reach) < 0.01, "open ground out of range is pulled in to place_range")
