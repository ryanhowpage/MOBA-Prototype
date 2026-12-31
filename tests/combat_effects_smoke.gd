extends Node3D
## Isolated combat and sound regressions. No match or bot controllers.

const Held := preload("res://tests/held.gd")

var failures := 0


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func unit(id: String, team: int, x := 0.0) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	c.position = Vector3(x, 0, 0)
	c.set_process(false)
	for key in c.ability_order:
		c.ranks[key] = 1
		c._refresh_ability(key)
	return c


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	Game.match_time = 30.0
	if not Held.out("stowaway"):
		_blocked_leaps()
		_dash_cues()
		_barbed_text()
	_field_parry()
	_ultimate_timers()
	_stun_cues()
	_charge_fog()
	get_tree().quit(1 if failures else 0)


func _blocked_leaps() -> void:
	# Without a wall, both targeted leaps still hit a walking enemy.
	for key in ["E", "R"]:
		for direction in [Vector3.RIGHT, Vector3.BACK]:
			var c := unit("stowaway", Game.TEAM_BLUE)
			var t := unit("gyre", Game.TEAM_RED, 2.7 if key == "E" else 4.0)
			var hp := t.hp
			var m := Minion.new()
			m.configure("melee", Game.TEAM_BLUE)
			add_child(m)
			var cast := c.cast(key, t.position)
			if key == "R":
				cast = cast and c.cast(key, t.position)
			var steps := 0
			while c.dashing and steps < 60:
				t.position += direction * t.current_move_speed() / 60.0
				c._tick_dash(1.0 / 60.0)
				steps += 1
			check(cast and steps > 0 and not c.dashing and t.hp < hp,
					key + " lands on a target walking " + ("away" if direction == Vector3.RIGHT else "sideways"))
			m.free()
			t.free()
			c.free()

	var wall := Construct.new()
	wall.kind = "blast"
	wall.team = Game.TEAM_RED
	wall.a = Vector3(0.3, 0, -3)
	wall.b = Vector3(0.3, 0, 3)
	wall._up = true
	Construct.barriers.append(wall)
	for key in ["E", "R"]:
		var c := unit("stowaway", Game.TEAM_BLUE)
		var t := unit("gyre", Game.TEAM_RED, 2.7)
		var hp := t.hp
		var m := Minion.new()
		m.configure("melee", Game.TEAM_BLUE)
		add_child(m)
		var cast := c.cast(key, t.position)
		if key == "R":
			cast = cast and c.cast(key, t.position)
		check(cast and c.dashing, key + " starts the leap")
		c._tick_dash(0.5)
		check(not c.dashing and c.position.x < wall.a.x and t.hp == hp and not t.is_silenced(),
				key + " blocked by Blast Wall deals no damage or silence")
		m.free()
		t.free()
		c.free()
	Construct.barriers.erase(wall)
	wall.free()


func _field_parry() -> void:
	var ion := unit("ion", Game.TEAM_RED, 1.0)
	var eq := unit("equinox", Game.TEAM_BLUE)
	eq.parry_time = 1.0
	eq.parry_stun = 0.5
	var field := FieldEffect.new()
	var a: AbilityData = ion.abilities.W
	field.setup(ion, a.damage, a)
	add_child(field)
	var hp := eq.hp
	field._tick()
	check(eq.hp == hp and eq.parry_time == 0.0 and ion.is_stunned()
			and not eq.is_stunned() and not eq.is_slowed(), "Parry blocks the whole Static Field tick")
	field._tick()
	check(eq.hp < hp and eq.is_slowed() and not eq.is_stunned(), "the next tick hurts and slows")
	field.free()
	eq.free()
	ion.free()


func _ultimate_timers() -> void:
	for id in ["tachyon", "solstice"]:
		for recall in [true, false]:
			var c := unit(id, Game.TEAM_BLUE)
			var a: AbilityData = c.abilities.R
			if id == "tachyon":
				c.start_replay(a)
			else:
				c.start_dual_stance(a)
			if recall:
				c.start_recall()
			else:
				c.start_channel(8.0, "Test", Callable())
			for i in 120:
				Game.match_time += 1.0 / 60.0
				c._simulate(1.0 / 60.0)
			check((c.is_recalling() if recall else c.is_channeling())
					and is_equal_approx(c.loop_time + c.dual_time, a.duration - 2.0),
					id + " ultimate ticks during " + ("recall" if recall else "interaction"))
			c.free()


func _stun_cues() -> void:
	var ion := unit("ion", Game.TEAM_RED)
	var t := unit("equinox", Game.TEAM_BLUE)
	var cues := []
	var listen := func(kind, who, _pos, _info):
		if who == t and kind in ["stunned", "knocked_up"]:
			cues.append(kind)
	Game.fx.connect(listen)
	var a: AbilityData = ion.abilities.Q.duplicate()
	a.stun_duration = 0.6
	t.cc_immune_time = 2.0
	AbilityRunner.apply_on_hit(t, a, ion)
	a.knockup = true
	AbilityRunner.apply_on_hit(t, a, ion)
	check(cues.is_empty(), "immune target has no stun or knock-up cue")
	cues.clear()
	t.cc_immune_time = 0.0
	AbilityRunner.apply_on_hit(t, a, ion)
	a.knockup = false
	AbilityRunner.apply_on_hit(t, a, ion)
	check(cues == ["knocked_up", "stunned", "stunned"], "accepted control keeps its cues")
	Game.fx.disconnect(listen)
	t.free()
	ion.free()


class Sight:
	var seen := true

	func is_visible_to(_team, _unit) -> bool:
		return seen


func _charge_fog() -> void:
	var listener := unit("ion", Game.TEAM_BLUE)
	var c := unit("salvor", Game.TEAM_RED, 1.0)
	Game.player = listener
	Game.vision = Sight.new()
	var enabled := Audio.enabled
	Audio.enabled = true
	c.begin_charge("R", Vector3.ZERO)
	var p = Audio._charge_players.get(c.get_instance_id())
	check(is_instance_valid(p) and p.playing, "Reel In starts in sight")
	if is_instance_valid(p):
		var gain: float = p.volume_db
		Game.vision.seen = false
		Audio._process(0.1)
		check(p.volume_db <= -80.0, "Reel In goes quiet in fog")
		Game.vision.seen = true
		Audio._process(0.1)
		check(p.volume_db == gain, "Reel In restores its gain on sight")
		Audio.stop_charge(c)
	Audio.enabled = enabled
	Game.vision = null
	Game.player = null
	c.free()
	listener.free()


func _dash_cues() -> void:
	var c := unit("stowaway", Game.TEAM_BLUE)
	var gyre := unit("gyre", Game.TEAM_RED, 2.7)
	gyre.note_buffed(gyre, 5.0)
	var cues := []
	var listen := func(kind, _who, _pos, info):
		if kind == "passive" and info.get("effect") == "slow_target":
			cues.append(kind)
	Game.fx.connect(listen)
	check(c.cast("E", gyre.position) and cues.size() == 1, "one Jump Ship triggers Pressure Front once")
	Game.fx.disconnect(listen)
	gyre.free()
	c.free()


func _barbed_text() -> void:
	var c := unit("stowaway", Game.TEAM_BLUE)
	var a: AbilityData = c.abilities.Q.duplicate()
	a.slow_pct = 0.25
	a.slow_duration = 1.0
	check("Each stab slows by 25% for 1 s" in AbilityText.effect(a), "Barbed Hook describes both slows")
	c.free()
