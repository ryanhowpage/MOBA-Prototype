extends Node3D
## Headless test for the camera kick and the held bodies when your ultimate
## hits (UltImpact, CameraRig.kick, ChampionModel.freeze). Run from the project
## folder (about 40 s):
##   godot --headless --path . --fixed-fps 30 res://tests/ult_impact_smoke.tscn
## 1. The camera: a kick moves the picture, never where the mouse aims, and
##    settles at zero.
## 2. A held body: stands still, then catches up exactly; acting ends it.
## 3. Who gives an impact: only your own ultimate, on an enemy Voyager or a
##    copy of one, with the setting on.
## 4. Every Voyager's real ultimate: a kick if it hits, none if it doesn't.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const DT := 1.0 / 60.0

var _failures := 0
var _rig: CameraRig
var _hit := false


func _ready() -> void:
	Game.reset()
	Game.world = self
	_rig = CameraRig.new()
	_rig.locked = false
	_rig.edge_pan = false
	add_child(_rig)
	Game.camera = _rig
	Display.camera_options["screen_impact"] = true
	_start.call_deferred()


func _start() -> void:
	_test_camera()
	_test_hold()
	await _test_rules()
	await _test_every_ultimate()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _sway() -> Vector2:
	return Vector2(_rig.h_offset, _rig.v_offset)


func _test_camera() -> void:
	print("== The camera")
	var m := Vector2(300, 200)
	var aim := _rig._ground_at(m)
	var raw := _rig.project_ray_origin(m)
	_rig.kick(Vector2(0.2, 0.0))
	var most := 0.0
	var off := 0.0
	var moved := 0.0
	for i in 30:
		_rig._sway(DT)
		most = maxf(most, _sway().length())
		off = maxf(off, _rig._ground_at(m).distance_to(aim))
		moved = maxf(moved, _rig.project_ray_origin(m).distance_to(raw))
	_check(most > 0.15 and most <= 0.201 and moved > 0.15, "a kick moves the picture by %.2f m" % most)
	_check(off < 0.001, "the mouse aims at the same ground all along (%.4f m off)" % off)
	_check(_sway() == Vector2.ZERO, "it settles at zero")
	_rig.kick(Vector2(3.0, 0.0))
	_rig.shake(3.0, 0.3)
	_rig._sway(DT)
	_check(_sway().length() <= CameraRig.SWAY_MAX + 0.001, "a kick and a shake together stay small")
	for i in 30:
		_rig._sway(DT)
	_check(_sway() == Vector2.ZERO, "a shake settles too")
	Display.camera_options["screen_impact"] = false
	EpochFx.shake(0.2, 0.3)
	_rig._sway(DT)
	_check(_sway() == Vector2.ZERO, "no shakes with the setting off")
	Display.camera_options["screen_impact"] = true


func _test_hold() -> void:
	print("\n== A held body")
	var m := ChampionModel.new()
	m.freeze(0.07)
	var got := 0.0
	var real := 0.0
	var fastest := 0.0
	for i in 60:
		var d := m.paced(DT)
		if real + DT < 0.07:
			_check(d == 0.0, "still at %.3f s" % real)
		got += d
		real += DT
		fastest = maxf(fastest, d / DT)
	_check(absf(got - real) < 0.0001 and fastest <= 1.0 + ChampionModel.FREEZE_CATCH_UP + 0.001, "it catches up fully, at most %.1f times as fast" % fastest)
	m.freeze(0.07)
	_check(m.paced(DT, true) == DT and m.paced(DT) == DT, "acting ends it at once")
	m.freeze(0.07)
	m.on_cast("skillshot")
	_check(m.paced(DT) == DT, "so does a new cast")
	m.free()


func _voyager(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.global_position = at
	return c


func _gives(ev: Dictionary) -> bool:
	_rig.hit_at = -INF
	_rig._kick_t = CameraRig.KICK_TIME
	UltImpact.on_event(ev)
	return _rig._kick_t == 0.0


func _test_rules() -> void:
	print("\n== Who gives an impact")
	var me := _voyager("keel", Game.TEAM_BLUE, Vector3(-2, 0, 0))
	var friend := _voyager("rivet", Game.TEAM_BLUE, Vector3(-3, 0, 1))
	var foe := _voyager("bloom", Game.TEAM_RED, Vector3(2, 0, 0))
	var second := _voyager("glass", Game.TEAM_RED, Vector3(3, 0, 1))
	var minion := Minion.new()
	minion.configure("melee", Game.TEAM_RED)
	add_child(minion)
	Game.player = me
	await _frames(3)
	var ev := {"e": "ability_hit", "unit": foe, "src": me, "st": "keel:R"}
	_check(_gives(ev), "my ultimate on an enemy Voyager")
	_check(_rig._kick.x > 0.0 and absf(_rig._kick.y) < 0.001, "the picture jumps along the hit")
	for key in ["sharkbite:CR", "solstice:R/night", "drone_druid:R2"]:
		_check(_gives(ev.merged({"st": key}, true)), "%s is an ultimate" % key)
	for key in ["keel:Q", "zerus:CQ", "item:razorwire_plating", "spell:repair", "hush:E_hit", ""]:
		_check(not _gives(ev.merged({"st": key}, true)), "'%s' is not" % key)
	_check(not _gives(ev.merged({"src": friend}, true)), "not an ally's ultimate")
	_check(not _gives(ev.merged({"src": foe, "unit": me}, true)), "not an enemy's ultimate on me")
	_check(not _gives(ev.merged({"unit": minion}, true)), "not a minion")
	_check(not _gives(ev.merged({"unit": friend}, true)), "not an ally")
	_check(not _gives(ev.merged({"unit": null}, true)) and not _gives(ev.merged({"src": null}, true)), "nothing when a unit is gone")
	foe.global_position = Vector3(90, 0, 0)
	_check(not _gives(ev), "nothing for a hit off screen")
	foe.global_position = Vector3(2, 0, 0)
	Display.camera_options["screen_impact"] = false
	_check(not _gives(ev), "nothing with the setting off")
	Display.camera_options["screen_impact"] = true
	Game.spectating = true
	_check(not _gives(ev), "nothing for a spectator")
	Game.spectating = false

	_gives(ev)
	var one := _rig._kick.length()
	second.model.freeze(0.0)
	UltImpact.on_event(ev.merged({"unit": second}, true))
	_check(_rig._kick.length() > one and second.model._freeze_left > 0.0, "a second Voyager in the same hit makes it bigger and holds too")
	_rig.clock += 0.5
	_rig._kick_t = 0.1
	UltImpact.on_event(ev)
	_check(_rig._kick_t == 0.1, "a hit that goes on doesn't kick again")
	_rig.clock += 0.5
	UltImpact.on_event({"e": "cast", "unit": me, "st": "keel:R"})
	UltImpact.on_event(ev)
	_check(_rig._kick_t == 0.0, "a new cast does")

	foe.model.freeze(0.0)
	foe.model.cast_pulse = 0.5
	_gives(ev)
	_check(foe.model._freeze_left <= 0.0, "a body that is casting doesn't hold")
	foe.model.cast_pulse = 0.0
	me.model.freeze(0.0)
	me.model.cast_key = "R"
	me.model.cast_pulse = 0.8
	me.model.gait_speed = 3.0
	_gives(ev)
	_check(me.model._freeze_left <= 0.0, "my own walk doesn't hitch")
	me.model.gait_speed = 0.0
	_gives(ev)
	_check(me.model._freeze_left > 0.0, "my own ultimate pose holds")
	var hp := foe.hp
	me.order_move(Vector3(-8, 0, 0))
	var from := me.global_position
	var phase := foe.model.time
	await _frames(1)
	_check(me.global_position.x < from.x - 0.01 and foe.hp >= hp, "the unit itself walks on while bodies hold")
	_check(foe.model.time == phase, "the hit body stands still")
	for u in [me, friend, foe, second, minion]:
		u.queue_free()
	await _frames(3)


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if not kind in FxDirector.KINDS:
		return
	var ev := FxDirector.describe(kind, unit, pos, info)
	if kind in ["ability_hit", "rooted"] and ev.src == Game.player and unit is Champion and unit.team == Game.TEAM_RED and UltImpact.is_ultimate(ev.st):
		_hit = true
	FxDirector.play(ev)


func _test_every_ultimate() -> void:
	print("\n== Every Voyager's ultimate")
	Game.fx.connect(_on_fx)
	var silent: PackedStringArray = []
	var extra: PackedStringArray = []
	var hits: PackedStringArray = []
	var count := 0
	for f in DirAccess.get_files_at("res://data/"):
		var data = load("res://data/" + f) if f.ends_with(".tres") else null
		if not data is ChampionData:
			continue
		var id := f.get_basename()
		count += 1
		_hit = false
		_rig.hit_at = -INF
		_rig.impact_at = -INF
		await _use_ultimate(id)
		var kicked := _rig.impact_at > -INF
		if kicked:
			hits.append(id)
		if _hit and not kicked:
			silent.append(id)
		elif kicked and not _hit and id != "epoch":
			extra.append(id)
		if id == "epoch":
			_check(kicked, "Epoch's Midnight kicks through her clocks")
	Game.fx.disconnect(_on_fx)
	_check(count >= 78 and hits.size() >= 44, "%d of %d ultimates hit the enemy and kicked: %s" % [hits.size(), count, ", ".join(hits)])
	_check(silent.is_empty(), "none hit without a kick %s" % ", ".join(silent))
	_check(extra.is_empty(), "none kicked without a hit %s" % ", ".join(extra))


func _use_ultimate(id: String) -> void:
	var p := _voyager(id, Game.TEAM_BLUE, Vector3(-2.2, 0, 0))
	var foe := _voyager("bloom", Game.TEAM_RED, Vector3(1.6, 0, 0))
	# Lagrange flies to an ally.
	var friend := _voyager("rivet", Game.TEAM_BLUE, Vector3(-3.9, 0, 1.4))
	friend.spawn_point = Vector3(40, 0, 40)
	Game.player = p
	while p.level < 18:
		p.gain_xp(p.xp_to_next())
	p.skill_points = 20
	for k in p.ability_order:
		while p.order_level_ability(k):
			pass
	foe.max_hp = 9000.0
	foe.hp = foe.max_hp
	p.face_point(foe.global_position)
	# What some ultimates need on the enemy first.
	var a: AbilityData = p.abilities["R"]
	if id == "epoch":
		for i in 3:
			AbilityRunner.hit(p, foe, 1.0, p.abilities["Q"])
	elif id == "ferrite":
		Magnetize.apply(p, foe, 5.0)
	elif a.kind == "reform":
		foe.flock_by = p
		foe.flock_stacks = 1
	if p.data.passive != null and p.data.passive.trigger == "stack_marks":
		StackMarks.add(p, foe, 3, 3, 6.0)
	if a.kind == "cone":
		foe.global_position = p.global_position + Vector3(a.cast_range * 0.7, 0, 0)
	# Ballast's crate bursts at his feet, Bulkhead's door opens close in front of
	# him, and Breach carries them off: he starts far enough back to end in view.
	if id in ["ballast", "bulkhead"]:
		foe.global_position = p.global_position + Vector3(2.0, 0, 0)
	elif id == "breach":
		p.global_position.x = -9.0
		foe.global_position.x = -6.0
	await _frames(4)
	p.cooldowns["R"] = 0.0
	p.mana = p.max_mana
	p.cast("R", foe.global_position)
	if p.is_charging():
		await _frames(12)
		p.release_charge(foe.global_position)
	await _frames(40)
	if id == "bulkhead":
		p.cast("R", foe.global_position)
	await _frames(65)
	for n in get_children():
		if n != _rig:
			n.queue_free()
	await _frames(3)
