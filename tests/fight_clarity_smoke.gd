extends Node
## Headless test for what keeps a crowded fight readable. Run from the project folder:
##   godot --headless --path . res://tests/fight_clarity_smoke.tscn
## 1. Only your own Voyager wears the white ring and bar frame, and not while spectating.
## 2. Voyagers and their copies share one bar, marked every 250 health.
## 3. Minions show a bar when hurt, shielded or marked for a last hit, smaller signs and no "revealed" eye.
## 4. A tower's range ring shows only while you are near it.
## 5. An allied ward's sight ring fades while Voyagers fight near it.
## 6. In a crowd your own bar stays put, the others (copies too) stack clear of
##    each other, and names that don't fit hide until there is room.
## 7. What Truss builds shows no crowd control immunity.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = load("res://data/mirage.tres")
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(3)
	var me: Champion = Game.player
	var foe: Champion = null
	for u in Game.voyagers:
		if u.team != me.team:
			foe = u
	Game.vision.reveal_all_until[me.team] = 1.0e9
	await _own(me)
	await _bars(me, foe)
	await _crowd(me, foe)
	await _minions(me)
	await _towers(me)
	await _wards(me, foe)
	_finish()


func _own(me: Champion) -> void:
	_check(me._own_ring != null and me._own_ring.visible and me._own_frame.visible, "your Voyager wears the white ring and frame")
	_check(Game.voyagers.all(func(u) -> bool: return u == me or u._own_ring == null), "nobody else does")
	Game.spectating = true
	await _frames(2)
	_check(not me._own_ring.visible and not me._own_frame.visible, "a spectator sees neither")
	Game.spectating = false
	await _frames(2)
	_check(me._own_ring.visible, "and they come back")


func _bars(me: Champion, foe: Champion) -> void:
	foe.max_hp = 1100.0
	foe._update_bar()
	_check(_marks(foe) == 4, "1100 health has marks at 250, 500, 750 and 1000 (%d)" % _marks(foe))
	foe.max_hp = 200.0
	foe._update_bar()
	_check(foe._bar_marks.mesh == null, "200 health has none")
	foe.max_hp = 6000.0
	foe._update_bar()
	_check(_marks(foe) == 5, "past 4000 health only the big marks stay (%d)" % _marks(foe))
	var copy := Afterimage.spawn(me, 5.0)
	await _frames(2)
	_check(copy.voyager_bar and copy.bar_width == me.bar_width and _marks(copy) == _marks(me), "a copy's bar matches the real one's")
	var plate: Label3D = copy.get_meta("plate")
	_check(is_equal_approx(copy.plate_scale, me.plate_scale) and is_equal_approx(plate.position.y, copy.bar_height_offset + Champion.NAME_RISE * me.plate_scale + copy.plate_lift),
			"and grows with the camera's distance like the real one's")
	var spot := me.global_position
	me.global_position += Vector3(0, 0, 40)
	await _frames(2)
	var over := get_viewport().get_camera_3d().unproject_position(copy._bar_root.global_position)
	_check(PlateStack.screen_rects.any(func(r: Rect2) -> bool: return r.has_point(over)), "minion bars step back behind a copy too")
	me.global_position = spot
	copy.queue_free()
	me.apply_slow(0.3, 1.0)
	_check(me.is_slowed() and me._status_text() == "", "a slow isn't spelled out by the name")


func _marks(u) -> int:
	return u._bar_marks.mesh.surface_get_array_len(0) / 6


func _crowd(me: Champion, foe: Champion) -> void:
	# Gaps are in pixels, so this needs a real screen (headless starts tiny).
	get_tree().root.size = Vector2i(1600, 900)
	await _frames(2)
	var cam := get_viewport().get_camera_3d()
	var mates := []
	for u in Game.voyagers:
		if u.team == me.team and u != me and mates.size() < 2:
			mates.append(u)
	var spot := me.global_position
	foe.global_position = spot + Vector3(0.3, 0, 0.4)
	mates[0].global_position = spot + Vector3(-0.3, 0, 0.6)
	mates[1].global_position = spot + Vector3(0.1, 0, -0.3)
	var copy := Afterimage.spawn(foe, 30.0)
	copy.global_position = spot + Vector3(0.5, 0, 0.1)
	var all := [me, foe, mates[0], mates[1], copy]
	for u in all:
		u.set_process(false)
		if u is Champion:
			u._update_plate_scale()
	for i in 60:
		PlateStack.step(get_viewport(), 0.05)
	_check(me.plate_lift == 0.0, "your own bar stays put in a crowd")
	var bars := []
	for u in all:
		var r = PlateStack.bar_rect(u, cam)
		bars.append(Rect2(r[0].position - Vector2(0, u.plate_lift * r[1]), r[0].size))
	var clear := true
	for i in bars.size():
		for j in i:
			clear = clear and not bars[i].intersects(bars[j])
	_check(clear, "no two bars overlap, a copy's included")
	var top := 0
	for i in bars.size():
		if bars[i].position.y < bars[top].position.y:
			top = i
	_check(all[top].plate_name_on, "the bar on top keeps its name")
	_check(all.any(func(u) -> bool: return not u.plate_name_on and PlateStack.name_label(u).modulate.a == 0.0), "names without room are hidden")
	copy.free()
	all.pop_back()
	mates[0].stow_left = 1.0
	_check(mates[0].hidden_in_peak_drop() and PlateStack.bar_rect(mates[0], cam) == null, "nothing makes room for a Voyager hidden in a Stow")
	mates[0].stow_left = 0.0
	for i in 3:
		all[i + 1].global_position = spot + Vector3(200, 0, 40 * (i + 1))
	for i in 60:
		PlateStack.step(get_viewport(), 0.05)
	_check(me.plate_name_on and me._name_label.modulate.a == 1.0, "and come back when there is room")
	foe.global_position = spot + Vector3(4, 0, -4)
	foe._update_plate_scale()
	var under := 0
	for i in 60:
		var twin := Afterimage.spawn(foe, 30.0)
		twin.set_process(false)
		twin.global_position = foe.global_position
		foe.plate_lift_target = 0.0
		for j in 3:
			PlateStack.step(get_viewport(), 0.05)
		under += int(twin.plate_lift_target < foe.plate_lift_target)
		twin.free()
	_check(under > 10 and under < 50, "a copy's bar goes under its Voyager's as often as over (%d of 60)" % under)
	for u in all:
		u.set_process(true)
	var turret := TrussBuild.new()
	turret.configure(me.team, "turret", 100.0)
	_check(turret.cc_immune_time > 0.0 and not StatusFx.active(turret).has("immune"), "a Truss turret shows no immunity")
	turret.free()


func _minions(me: Champion) -> void:
	var m := Minion.new()
	m.configure("melee", me.team)
	Game.world.add_child(m)
	m.global_position = me.global_position + Vector3(2, 0, 0)
	m.set_process(false)
	m._update_bar()
	_check(not m._bar_root.visible, "an unhurt minion shows no bar")
	m.shield = 20.0
	m._update_bar()
	_check(m._bar_root.visible, "a shielded one does")
	m.shield = 0.0
	m.hp = m.max_hp * 0.8
	m._update_bar()
	_check(m._bar_root.visible, "a hurt one does")
	m.revealed_until = Game.match_time + 30.0
	m.silence_time = 30.0
	await _frames(20)
	var rack: SignRack = null
	for r in m.find_children("SignRack", "", true, false):
		rack = r
	_check(rack == null or not rack.up().has("revealed"), "a revealed minion hangs no eye")
	m.queue_free()

	var saved_helper := Game.last_hit_helper
	var enemy := Minion.new()
	enemy.configure("melee", 1 - me.team)
	Game.world.add_child(enemy)
	Game.last_hit_helper = false
	enemy._update_bar()
	_check(not enemy._bar_root.visible, "an unhurt enemy shows no bar with the helper off")
	Game.last_hit_helper = true
	enemy._update_bar()
	_check(not enemy._bar_root.visible, "the helper leaves the bar hidden if the enemy survives one hit")
	enemy.max_hp = 1.0
	enemy.hp = enemy.max_hp
	enemy._update_bar()
	_check(enemy._bar_root.visible and enemy._bar_fill_mat.albedo_color == Color.WHITE,
			"the helper marks a full-health enemy in white when one hit would kill it")
	Game.last_hit_helper = false
	enemy._update_bar()
	_check(not enemy._bar_root.visible, "turning the helper off hides the full-health target's bar")
	Game.last_hit_helper = saved_helper
	enemy.queue_free()


func _towers(me: Champion) -> void:
	var tower: Tower = null
	for u in Game.units:
		if u is Tower and u.team != me.team:
			tower = u
	var edge := tower.attack_range + tower.radius
	me.global_position = tower.global_position + Vector3(edge + Tower.RING_NEAR + 2.0, 0, 0)
	_check(not tower.wants_range_ring(), "no tower range from far away")
	me.global_position = tower.global_position + Vector3(edge + Tower.RING_NEAR - 1.0, 0, 0)
	_check(tower.wants_range_ring(), "tower range shows when you come close")
	Game.spectating = true
	_check(not tower.wants_range_ring(), "never for a spectator")
	Game.spectating = false
	await _frames(1)


func _wards(me: Champion, foe: Champion) -> void:
	var at := Vector3(0, me.global_position.y, 0)
	me.global_position = at
	foe.global_position = at + Vector3(60, 0, 0)
	await _frames(1)
	_check(not RingFade.fight_near(at, 8.0), "no fight while the enemy is far off")
	foe.global_position = at + Vector3(4, 0, 0)
	await _frames(1)
	_check(RingFade.fight_near(at, 8.0), "a fight when both are near")
	var ring := MeshInstance3D.new()
	Game.world.add_child(ring)
	ring.global_position = at
	var fade := RingFade.new()
	for i in 60:
		fade.step(ring, 8.0, 0.02)
	_check(is_equal_approx(ring.transparency, RingFade.FAINT), "the ring steps back in a fight")
	var copy := Afterimage.spawn(foe, 5.0)
	foe.global_position = at + Vector3(60, 0, 0)
	await _frames(4)
	_check(RingFade.fight_near(at, 8.0), "a copy counts as a fight, so the ring can't tell it from the real one")
	copy.queue_free()
	await _frames(2)
	foe.global_position = at + Vector3(4, 0, 0)
	foe.alive = false
	for i in 60:
		fade.step(ring, 8.0, 0.02)
	_check(ring.transparency == 0.0, "and returns after it")
	foe.alive = true
	ring.queue_free()
	for code in [SightCue.SHADER, NpcCue.SHADER]:
		_check(code.contains("ALPHA *="), "the ring's shader keeps the fade")


func _finish() -> void:
	Game.picked_team_size = 0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame
