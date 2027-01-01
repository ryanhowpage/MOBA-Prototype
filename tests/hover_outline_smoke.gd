extends Node
## Headless test for the white hover outline and the name plate stacking. Run
## from the project folder:
##   godot --headless --path . res://tests/hover_outline_smoke.tscn
## 1. PlateStack lifts overlapping plates clear of each other, leaves apart
##    ones alone and keeps the lowest plate in place.
## 2. Hovering a visible enemy Voyager, a minion and a tower picks it; the
##    outline goes on its body meshes only (not bars or rings) and comes off.
## 3. Enemies win over allies under the cursor; your own Voyager is never
##    outlined; an untargetable unit is not outlined.
## 4. Fog of war: an enemy the team can't see is never picked, and an
##    outline already on it comes off as soon as it drops out of sight.
## 5. An ally's existing overlay (the see-through silhouette) is kept under
##    the outline and restored after.
## 6. Two Voyagers standing together get plates that don't overlap on screen.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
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


func _put(u, at: Vector3) -> void:
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position
	if "move_target" in u:
		u.move_target = null


func _outlined(u) -> bool:
	var meshes := HoverOutline.body_meshes(u)
	if meshes.is_empty():
		return false
	for mi in meshes:
		var m = mi.material_overlay
		if not (m is ShaderMaterial and m.shader == HoverOutline.SHADER):
			return false
	return true


func _any_outline(u) -> bool:
	for mi in u.find_children("*", "MeshInstance3D", true, false):
		var m = mi.material_overlay
		if m is ShaderMaterial and m.shader == HoverOutline.SHADER:
			return true
	return false


func _run() -> void:
	VoyagerSkins.show_unfinished()
	for skin in ["gyre_eye_of_the_storm", "ion_storm_caller", "corona_sun_king", "magnetar_black_heart", "chorus_main_stage"]:
		var d: ChampionData = load("res://data/%s.tres" % VoyagerSkins.every()[skin].voyager)
		var model := ChampionModel.create(d, Color.BLUE, skin)
		add_child(model)
		model.set_form(3)
		model.update_state(0.1, 0.0, 3.8, false, false)
		var body := HoverOutline.body_meshes(model)
		var effects := 0
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			if HoverOutline.body_material(mi) is ShaderMaterial:
				effects += 1
				_check(mi not in body, "%s effect excluded from outline" % skin)
		_check(effects > 0 and not body.is_empty(), "%s has shader effects and an outlined body" % skin)
		model.free()
	print("\n== Plate stacking")
	var r := [Rect2(0, 100, 100, 30), Rect2(20, 90, 100, 30), Rect2(400, 100, 100, 30)]
	var l := PlateStack.lifts(r, 3.0)
	_check(is_zero_approx(l[0]), "the lowest plate stays put")
	_check(absf(l[1] - 23.0) < 0.05, "an overlapping plate lifts just clear of it (%s)" % l[1])
	_check(is_zero_approx(l[2]), "a plate off to the side doesn't move")
	for dy in [-0.004, 0.0, 0.004]:
		var close := PlateStack.lifts([Rect2(0, 700, 80, 20), Rect2(0, 700 + dy, 80, 20)])
		_check(close[0] == 0.0 and close[1] > 20.0, "subpixel jitter keeps plate order")
	var pile := []
	for i in 4:
		pile.append(Rect2(0, 100, 80, 20))
	var pl := PlateStack.lifts(pile, 2.0)
	var tops := []
	for i in 4:
		tops.append(100.0 - pl[i])
	tops.sort()
	var clear := true
	for i in 3:
		clear = clear and tops[i + 1] - tops[i] >= 22.0 - 0.05
	_check(clear, "four plates on one spot stack into a clean column (%s)" % [pl])

	print("\n== Hover outline")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	var me: Champion = Game.player
	var ally = null
	var enemy = null
	for u in Game.units:
		if u is Champion and u != me:
			if u.team == me.team and ally == null:
				ally = u
			elif u.team != me.team and enemy == null:
				enemy = u
	var hov := HoverOutline.new()
	hov.viewer = me
	add_child(hov)
	var spot := me.global_position + Vector3(4, 0, 0)
	_put(enemy, spot)
	await _frames(6)
	_check(Game.can_see(me.team, enemy) and enemy.visible, "an enemy Voyager beside you is in sight")
	hov.update(spot + Vector3(0.3, 0, 0))
	_check(hov.target == enemy, "hovering it picks it")
	_check(_outlined(enemy), "its body meshes wear the white outline")
	var leaked := false
	for mi in enemy.find_children("*", "MeshInstance3D", true, false):
		if mi.get_parent() == enemy._bar_root or mi.get_parent() == enemy._mana_root or mi == enemy._range_ring:
			leaked = leaked or mi.material_overlay != null
	_check(not leaked, "bars and the range ring get no outline")
	hov.update(spot + Vector3(30, 0, 0))
	_check(hov.target == null and not _any_outline(enemy), "moving off clears the outline")
	hov.update(me.global_position)
	_check(hov.target == null, "your own Voyager is never outlined")

	print("\n== Allies, enemies and untargetable units")
	_put(ally, spot + Vector3(0.4, 0, 0))
	await _frames(2)
	_check(HoverOutline.pick(Game.units, me.team, spot + Vector3(0.2, 0, 0), me) == enemy, "the enemy wins over an ally under the cursor")
	_put(enemy, spot + Vector3(0, 0, 40))
	var fake := ShaderMaterial.new()
	fake.shader = preload("res://visuals/shaders/xray_silhouette.gdshader")
	var ally_meshes := HoverOutline.body_meshes(ally)
	for mi in ally_meshes:
		mi.material_overlay = fake
	await _frames(2)
	hov.update(ally.global_position)
	_check(hov.target == ally and _outlined(ally), "an ally can be outlined too")
	var chained := true
	for mi in ally_meshes:
		chained = chained and mi.material_overlay.next_pass == fake
	_check(chained, "the ally's see-through silhouette is kept under the outline")
	hov.update(null)
	var restored := true
	for mi in ally_meshes:
		restored = restored and mi.material_overlay == fake
	_check(restored, "the silhouette is back once the hover moves on")
	# An ally that falls under the cursor lies there without its silhouette.
	Champion._xray_mats["test"] = fake
	hov.update(ally.global_position)
	var worn := _outlined(ally)
	ally._drop_xray()
	hov.update(null)
	var bare := true
	for mi in ally_meshes:
		bare = bare and mi.material_overlay == null
	_check(worn and bare, "an ally that falls while outlined keeps no silhouette")
	Champion._xray_mats.erase("test")
	for mi in ally_meshes:
		mi.material_overlay = fake
	ally.targetable = false
	hov.update(ally.global_position)
	_check(hov.target == null, "an untargetable unit is not outlined")
	ally.targetable = true

	print("\n== Minions and towers")
	var tower = null
	for u in Game.units:
		if u is Tower and u.team != me.team and u.targetable and Game.can_see(me.team, u):
			tower = u
			break
	var my_tower = null
	for u in Game.units:
		if u is Tower and u.team == me.team and u.targetable:
			my_tower = u
			break
	var t = tower if tower != null else my_tower
	_check(t != null, "found a targetable tower in sight")
	if t != null:
		hov.update(t.global_position)
		_check(hov.target == t and _outlined(t), "hovering a tower outlines it")
	Engine.time_scale = 8.0
	await get_tree().create_timer(30.0 / 8.0, true, false, true).timeout
	Engine.time_scale = 1.0
	var minion = null
	for u in Game.units:
		if u is Minion and u.alive and Game.can_see(me.team, u) and u.visible:
			minion = u
			break
	_check(minion != null, "a minion is in sight")
	if minion != null:
		hov.viewer = null
		hov.update(minion.global_position)
		_check(hov.target == null, "no viewer, no outline")
		hov.viewer = me
		hov.update(minion.global_position)
		_check(hov.target != null and _outlined(hov.target), "hovering a minion outlines it")

	print("\n== Fog of war")
	_put(enemy, spot)
	await _frames(6)
	hov.update(spot)
	_check(hov.target == enemy, "the enemy is outlined while seen")
	# Off into the far side of the map, out of every blue sight source.
	var far = null
	for u in Game.units:
		if u is Tower and u.team == enemy.team:
			if far == null or Game.flat_dist(u.global_position, me.global_position) > Game.flat_dist(far.global_position, me.global_position):
				far = u
	var hide_at: Vector3 = far.global_position + Vector3(0, 0, 6) if far != null else spot + Vector3(80, 0, 0)
	_put(enemy, hide_at)
	for i in 30:
		await _frames(1)
		if not Game.can_see(me.team, enemy):
			break
	_check(not Game.can_see(me.team, enemy), "the enemy is now hidden in fog")
	hov.update(enemy.global_position)
	_check(hov.target == null and not _any_outline(enemy), "a hidden enemy under the cursor is not outlined")
	_check(HoverOutline.pick(Game.units, me.team, enemy.global_position, me) == null, "pick never returns a unit in fog")

	print("\n== Name plates")
	hov.update(null)
	enemy.hp = enemy.max_hp  # the fountain turret in range can finish a hurt one
	_put(enemy, spot)
	_put(ally, spot + Vector3(0.2, 0, 0))
	await _frames(40)
	var cam := get_viewport().get_camera_3d()
	var ra = ally.plate_screen_rect(cam)
	var re = enemy.plate_screen_rect(cam)
	_check(ra != null and re != null, "both plates are on screen")
	if ra != null and re != null:
		var a: Rect2 = ra[0]
		var b: Rect2 = re[0]
		a.position.y -= ally.plate_lift * ra[1]
		b.position.y -= enemy.plate_lift * re[1]
		_check(not a.intersects(b), "two Voyagers standing together have plates that don't overlap (lifts %.2f, %.2f)" % [ally.plate_lift, enemy.plate_lift])
		_check(is_equal_approx(ally._name_label.position.y, ally.bar_height_offset + Champion.NAME_RISE * ally.plate_scale + ally.plate_lift), "the name plate moved with the lift")
	var lifted = ally if ally.plate_lift > enemy.plate_lift else enemy
	_put(lifted, spot + Vector3(0, 0, -30))
	await get_tree().create_timer(0.6).timeout
	await _frames(2)
	_check(is_zero_approx(lifted.plate_lift), "a lifted plate settles back once the Voyagers part (%.3f)" % lifted.plate_lift)
