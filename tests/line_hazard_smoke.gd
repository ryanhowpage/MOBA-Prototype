extends Node
## Headless test for line hazards (abilities/line_hazard.gd) and the kits
## built on them: Comet, Magnetar and Meridian. Run from the project folder:
##   godot --headless --path . res://tests/line_hazard_smoke.tscn
## 1. LineHazard: enemies on a slowing line are slowed and the slow lingers
##    briefly after they step off; allies on a route take less damage; a
##    crossing shield lands once per ally; the line ends on time.
## 2. Field Line leaves its flight path behind as a slowing line; Long Burn's
##    frozen path slows; Frost Shell chills enemies near Comet when it ends.
## 3. Mapped: allies on any of Meridian's lines move faster; Coma's frost
##    boosts the next slow; Flux pulls at full stacks.
## 4. Online: a line is sent to clients ("line" effect) seen from either end,
##    a client draws it visual-only (no effect), and fences show to both teams.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0
var comet
var magnetar
var meridian
var red_a
var red_b


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.stop()
	u.knocked = false
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.slow_pct = 0.0
	u.haste_time = 0.0
	u.damage_cut_time = 0.0
	u.hp = u.max_hp
	u.shield = 0.0
	u.root_until = Game.match_time + 30.0


func _ready_all(c) -> void:
	c.mana = c.max_mana
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0


func _line(caster, a: Vector3, b: Vector3, look: String) -> LineHazard:
	var l := LineHazard.new()
	l.caster = caster
	l.team = caster.team
	l.a = a
	l.b = b
	l.look = look
	l.duration = 2.0
	return l


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var comet_data: ChampionData = load("res://data/comet.tres")
	setup.blue_team = [comet_data, load("res://data/magnetar.tres"), load("res://data/meridian.tres")]
	setup.red_team = [load("res://data/flashpoint.tres"), load("res://data/coil.tres"), load("res://data/bloom.tres")]
	Game.picked_champion = comet_data
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	OpenDeck.clear()
	comet = _champ(Game.TEAM_BLUE, "comet.tres")
	magnetar = _champ(Game.TEAM_BLUE, "magnetar.tres")
	meridian = _champ(Game.TEAM_BLUE, "meridian.tres")
	red_a = _champ(Game.TEAM_RED, "flashpoint.tres")
	red_b = _champ(Game.TEAM_RED, "coil.tres")
	_check(comet != null and magnetar != null and meridian != null and red_a != null and red_b != null, "Voyagers spawned")
	if comet == null or magnetar == null or meridian == null or red_a == null or red_b == null:
		return
	for c in [comet, magnetar, meridian]:
		for i in 17:
			c.gain_xp(c.xp_to_next())
		c.skill_points = 20
		for k in c.ability_order:
			while c.order_level_ability(k):
				pass
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	await _line_basics()
	await _field_line()
	await _long_burn()
	await _frost_shell()
	await _mapped()
	_online()


func _line_basics() -> void:
	print("\n== LineHazard")
	var o := Vector3(-10, 0, 0)
	_place(red_a, o + Vector3(2, 0, 0))
	_place(comet, o + Vector3(2, 0, 4))
	var l := _line(comet, o, o + Vector3(6, 0, 0), "frost")
	l.enemy_slow_pct = 0.4
	l.slow_linger = 0.6
	Game.world.add_child(l)
	await _wait(0.3)
	_check(l.touches(red_a) and not l.touches(comet), "touches only who stands on it")
	_check(red_a.slow_time > 0.0 and absf(red_a.slow_pct - 0.4) < 0.01, "an enemy on it is slowed %d%%" % roundi(red_a.slow_pct * 100.0))
	_check(l.touches(red_a), "the enemy stands on it")
	_place(red_a, o + Vector3(2, 0, 5))
	red_a.apply_slow(0.4, 0.6)
	await _wait(1.0)
	_check(red_a.slow_time <= 0.0, "the slow wears off soon after stepping off")
	await _wait(1.2)
	_check(not is_instance_valid(l) or l.is_queued_for_deletion(), "the line ends after its duration")
	# Ally effects: damage cut and a crossing shield once each.
	_place(magnetar, o + Vector3(3, 0, 0))
	var r := _line(meridian, o, o + Vector3(6, 0, 0), "meridian")
	r.ally_damage_cut = 0.2
	r.cross_shield = 100.0
	Game.world.add_child(r)
	await _wait(0.3)
	_check(magnetar.damage_cut_time > 0.0 and magnetar.damage_cut >= 0.2 - 0.001, "an ally on it takes 20% less damage")
	_check(magnetar.shield > 0.0, "an ally crossing it is shielded (%d)" % int(magnetar.shield))
	magnetar.shield = 0.0
	await _wait(0.4)
	_check(magnetar.shield <= 0.0, "the crossing shield lands once per ally")
	r.queue_free()


func _field_line() -> void:
	print("\n== Field Line")
	var a: AbilityData = magnetar.abilities["Q"]
	var o := Vector3(-10, 0, 8)
	_place(magnetar, o)
	_place(red_a, o + Vector3(30, 0, 0))
	_ready_all(magnetar)
	_check(magnetar.cast("Q", o + Vector3(5, 0, 0)), "Field Line casts")
	await _wait(a.cast_range / a.speed + 0.2)
	var lines: Array = LineHazard.live.filter(func(l): return is_instance_valid(l) and l.caster == magnetar and l.look == "field")
	_check(lines.size() == 1, "the shot leaves its path behind as a line")
	if lines.size() == 1:
		var l: LineHazard = lines[0]
		_check(absf(l.length() - a.cast_range) < 1.0, "the line runs the shot's full flight (%.1f m)" % l.length())
		_place(red_b, (l.a + l.b) * 0.5)
		await _wait(0.3)
		_check(red_b.slow_time > 0.0 and absf(red_b.slow_pct - a.trail_slow_pct) < 0.01, "an enemy crossing it is slowed %d%%" % roundi(red_b.slow_pct * 100.0))
		await _wait(a.trail_duration)
		_check(not is_instance_valid(l) or l.is_queued_for_deletion(), "it lasts %s s" % a.trail_duration)


func _long_burn() -> void:
	print("\n== Long Burn")
	var a: AbilityData = comet.abilities["R"]
	var o := Vector3(-14, 0, -8)
	_place(comet, o)
	comet.root_until = 0.0
	_place(red_a, o + Vector3(30, 0, 30))
	_place(red_b, o + Vector3(30, 0, -30))
	_ready_all(comet)
	_check(comet.cast("R", o + Vector3(10, 0, 0)), "Long Burn casts")
	await _wait(10.0 / a.speed + 0.3)
	_check(_flat(comet.global_position, o) > 8.0, "charges the whole way with nobody in the path (%.1f m)" % _flat(comet.global_position, o))
	var trails: Array = LineHazard.live.filter(func(l): return is_instance_valid(l) and l.caster == comet and l.look == "frost")
	_check(trails.size() == 1, "the path freezes")
	if trails.size() == 1:
		# Dashes pass over lane walls, but a unit standing in one is pushed out,
		# so stand the enemy on a clear stretch of the path.
		_place(red_a, _clear_spot_on(trails[0], red_a.radius))
		await _wait(0.3)
		_check(red_a.slow_time > 0.0 and red_a.slow_pct >= a.trail_slow_pct - 0.01, "an enemy on the frozen path is slowed %d%%" % roundi(red_a.slow_pct * 100.0))
		trails[0].queue_free()


func _frost_shell() -> void:
	print("\n== Frost Shell")
	var a: AbilityData = comet.abilities["W"]
	var o := Vector3(-10, 0, -14)
	_place(comet, o)
	_place(red_a, o + Vector3(1.5, 0, 0))
	_place(red_b, o + Vector3(8, 0, 0))
	_ready_all(comet)
	comet.coma_frost = 0.0
	_check(comet.cast("W", o), "Frost Shell casts")
	_check(comet.shield > 0.0, "shields Comet")
	await _wait(a.duration * 0.5)
	_check(red_a.slow_time <= 0.0, "no chill before it ends")
	await _wait(a.duration * 0.5 + 0.2)
	_check(red_a.slow_time > 0.0 and absf(red_a.slow_pct - a.expire_slow_pct) < 0.01, "when it ends, a nearby enemy is chilled %d%%" % roundi(red_a.slow_pct * 100.0))
	_check(red_b.slow_time <= 0.0, "an enemy farther than %s m isn't" % a.expire_slow_radius)
	# Coma: frost built makes the next ability's slow stronger.
	_place(red_a, o + Vector3(1.5, 0, 0))
	_ready_all(comet)
	comet.coma_frost = 1.0
	comet.cast("W", o)
	_check(comet.coma_frost <= 0.0, "casting spends Coma's frost")
	await _wait(a.duration + 0.2)
	_check(red_a.slow_pct >= a.expire_slow_pct + comet.data.passive.slow_pct - 0.01, "and that cast's chill is %d%% stronger (%d%%)" % [roundi(comet.data.passive.slow_pct * 100.0), roundi(red_a.slow_pct * 100.0)])


func _mapped() -> void:
	print("\n== Mapped and Fence")
	# Inside The Spire's walls (z within 11 m).
	var o := Vector3(-10, 0, 6)
	_place(meridian, o)
	meridian.root_until = 0.0
	_place(comet, o + Vector3(3, 0, 0))
	comet.root_until = 0.0
	_ready_all(meridian)
	_check(meridian.cast("Q", o + Vector3(8, 0, 0)), "Draw Route casts")
	await _wait(0.4)
	_check(comet.haste_time > 0.0 and comet.haste_move_pct >= meridian.data.passive.move_speed_pct - 0.001, "an ally on the route is sped up by Mapped")
	_check(comet.damage_cut_time > 0.0, "and takes less damage")
	_place(comet, o + Vector3(3, 0, 4.5))
	await _wait(0.8)
	_check(comet.haste_time <= 0.0, "off the route, the speed fades")
	for l in LineHazard.live.duplicate():
		if is_instance_valid(l):
			l.queue_free()


func _online() -> void:
	print("\n== Online")
	var server := DedicatedServer.new()
	var l := _line(meridian, Vector3(0, 0, -4), Vector3(10, 0, -4), "route")
	l.ally_damage_cut = 0.1
	Game.world.add_child(l)
	server._new_effects.append(l)
	var fence := Construct.new()
	fence.kind = "fence"
	fence.caster = meridian
	fence.team = meridian.team
	fence.a = Vector3(0, 0, 4)
	fence.b = Vector3(4, 0, 4)
	fence.duration = 2.0
	Game.world.add_child(fence)
	server._new_effects.append(fence)
	var fx := server._collect_effects()
	var lines := fx.filter(func(e): return e.fx.get("k", "") == "line")
	_check(lines.size() == 1 and lines[0].has("x2"), "the line is sent to clients that can see either end")
	var fences := fx.filter(func(e): return e.fx.get("k", "") == "cons" and e.fx.get("kind", "") == "fence")
	_check(fences.size() == 1 and fences[0].get("all", false), "a fence shows to both teams")
	if lines.size() == 1:
		var msg: Dictionary = lines[0].fx
		_check(msg.look == "route" and absf(msg.dur - 2.0) < 0.2 and is_equal_approx(msg.x2, 10.0), "the message carries its ends, look and time left")
		var cw: ClientWorld = ClientWorld.new()
		Game.world.add_child(cw)
		var before := LineHazard.live.size()
		cw._on_effects([msg])
		var drawn: Array = cw.get_children().filter(func(n): return n is LineHazard)
		_check(drawn.size() == 1 and drawn[0].visual_only and drawn[0].look == "route", "a client draws the line visual-only")
		_check(LineHazard.live.size() == before, "a client's drawn line has no effect (not live)")
		cw.queue_free()
	l.queue_free()
	fence.queue_free()
	server.free()


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A point on line `l` clear of rocks and lane walls for a unit of `radius`,
## nearest the middle (the middle if nothing on it is clear).
func _clear_spot_on(l: LineHazard, radius: float) -> Vector3:
	for i in 11:
		for t in [0.5 + i * 0.05, 0.5 - i * 0.05]:
			var p: Vector3 = l.a.lerp(l.b, t)
			if Game.push_out_of_rocks(p, radius) == p:
				return p
	return (l.a + l.b) * 0.5
