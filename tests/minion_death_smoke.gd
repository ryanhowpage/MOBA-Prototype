extends Node3D
## Headless test for the minion deaths that match the hit (MinionDeath):
##   godot --headless --path . res://tests/minion_death_smoke.tscn
## 1. What a killing hit is read as: heavy abilities throw, fire burns, ice
##    shatters, and everything else stays the plain collapse.
## 2. The server's event carries it, and one without it (an older server or
##    replay) plays the plain collapse.
## 3. Every kind of minion plays every death and leaves nothing behind.
## 4. The switch turns it off, and a crowd of deaths is capped.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _events := []


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	var old_path := Display.settings_path
	Display.settings_path = "user://minion-death-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.load_settings()
	AbilityFx.force = true
	Game.reset()
	Game.world = self
	Game.match_time = 10.0
	Game.fx.connect(func(kind, unit, _p, info):
		if kind == "creep_died":
			_events.append(FxDirector.describe(kind, unit, unit.global_position, info)))
	_reads()
	_online()
	await _plays()
	await _limits()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Display.settings_path))
	Display.settings_path = old_path
	Display.load_settings()
	AbilityFx.force = false
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _voyager(id: String, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), Game.TEAM_BLUE)
	add_child(c)
	c.set_process(false)
	c.global_position = at
	return c


func _minion(kind := "melee", at := Vector3(3, 0, 0)) -> Minion:
	var m := Minion.new()
	m.configure(kind, Game.TEAM_RED)
	add_child(m)
	m.set_process(false)
	m.global_position = at
	return m


## Kills a fresh minion with `from` (an ability, "attack" or "dot") and
## returns what the death was read as. `share` is the health the hit takes.
func _kill(c, from, share: float, prepare := Callable()) -> Dictionary:
	var m := _minion()
	if prepare.is_valid():
		prepare.call(m)
	m.hp = 1.0
	Unit.pending_source = from
	m.take_damage(m.max_hp * share, c, Unit.DMG_TRUE)
	Unit.pending_source = null
	_check(not m.alive, "the hit kills")
	return m.death_how


func _reads() -> void:
	var fire := _voyager("flashpoint", Vector3.ZERO)
	var ice := _voyager("rime", Vector3.ZERO)
	var plain := _voyager("vesper", Vector3.ZERO)
	var how := _kill(plain, "attack", 2.0)
	_check(how.is_empty(), "a basic attack, however hard, is a plain death (%s)" % how)
	how = _kill(null, null, 2.0)
	_check(how.is_empty(), "nobody's damage is a plain death")
	how = _kill(_minion("cannon"), "attack", 2.0)
	_check(how.is_empty(), "another minion's hit is a plain death")
	how = _kill(plain, plain.abilities.Q, 0.1)
	_check(how.is_empty(), "a light ability hit is a plain death (%s)" % how)
	how = _kill(plain, plain.abilities.Q, 0.8)
	_check(not how.has("way") and how.get("push", Vector2.ZERO).is_equal_approx(Vector2.RIGHT), "a heavy ability throws it straight away from the caster (%s)" % how)
	how = _kill(plain, plain.abilities.R, 0.3)
	_check(how.has("push"), "an ultimate throws with less")
	how = _kill(fire, fire.abilities.Q, 0.1)
	_check(how == {"way": MinionDeath.BURNED}, "a fire ability burns it (%s)" % how)
	how = _kill(fire, fire.abilities.R, 0.9)
	_check(how.get("way") == MinionDeath.BURNED and how.has("push"), "a heavy fire ability burns and throws it (%s)" % how)
	var lit := func(m): m.apply_burn(50.0, 3.0, plain)
	how = _kill(plain, "dot", 0.1, lit)
	_check(how == {"way": MinionDeath.BURNED}, "a burn's own tick burns it (%s)" % how)
	how = _kill(plain, "attack", 0.1, lit)
	_check(how == {"way": MinionDeath.BURNED}, "a basic attack on a burning minion burns it")
	how = _kill(ice, ice.abilities.Q, 0.9)
	_check(how == {"way": MinionDeath.SHATTERED}, "an ice ability shatters it, and ice never throws (%s)" % how)
	var cold := func(m):
		m.apply_slow(0.3, 2.0)
		m.chill(2.0)
	how = _kill(plain, "attack", 0.1, cold)
	_check(how == {"way": MinionDeath.SHATTERED}, "a basic attack on a chilled minion shatters it (%s)" % how)
	# A tick of the real burn, through the simulation.
	var m := _minion()
	m.apply_burn(400.0, 1.0, plain)
	m.hp = 1.0
	m._tick_burn(0.6)
	_check(not m.alive and m.death_how.get("way") == MinionDeath.BURNED, "a real burn burns it")
	# Nothing about it may shift the numbers bots and waves draw.
	seed(7)
	var want := randi()
	seed(7)
	m = _minion()
	seed(7)
	Unit.pending_source = plain.abilities.R
	MinionDeath.read(m, plain, 400.0)
	Unit.pending_source = null
	_check(randi() == want, "reading a hit draws no random number")
	m.free()
	for c in [fire, ice, plain]:
		c.queue_free()


func _online() -> void:
	var thrown: Dictionary = {}
	for ev in _events:
		if ev.has("dw") and ev.has("da"):
			thrown = ev
	_check(not thrown.is_empty(), "the death event carries how it died")
	_check(_events.any(func(ev): return not ev.has("dw") and not ev.has("da")), "a plain death sends nothing more")
	var got := FxDirector.decode(FxDirector.encode(thrown, func(_u): return 0), func(_i): return null)
	for ch in get_children():
		if ch is NpcModels.Rig:
			ch.free()
	FxDirector._creep_died(got)
	var wreck := _wreck()
	_check(wreck != null and wreck._end != null and wreck._end.way == MinionDeath.BURNED and wreck._end.fling != null, "a client whose minion is gone plays the same death")
	wreck.get_parent().free()
	got.erase("dw")
	got.erase("da")
	FxDirector._creep_died(got)
	wreck = _wreck()
	_check(wreck != null and wreck._end == null, "an event without it plays the plain collapse")
	wreck.get_parent().free()


func _wreck() -> CreepAnim:
	for ch in get_children():
		if ch is NpcModels.Rig and not ch.is_queued_for_deletion():
			return ch.get_node("CreepAnim")
	return null


func _plays() -> void:
	await get_tree().create_timer(0.3).timeout
	for ch in get_children():
		ch.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	var ways := [{"push": Vector2.RIGHT}, {"way": MinionDeath.BURNED}, {"way": MinionDeath.SHATTERED}, {"way": MinionDeath.BURNED, "push": Vector2.UP}]
	for kind in ["melee", "caster", "cannon"]:
		for how in ways:
			var rig := NpcModels.lane_creep(kind, Color.BLUE)
			rig.scale = Vector3.ONE * 0.5
			add_child(rig)
			var a: CreepAnim = rig.get_node("CreepAnim")
			a.die_in(self, how)
			a.set_process(false)
			var far := 0.0
			var low := INF
			var t := 0.0
			while a._end != null and t < 4.0:
				a._tick_death(1.0 / 60.0)
				t += 1.0 / 60.0
				far = maxf(far, Vector2(rig.position.x, rig.position.z).length())
				low = minf(low, rig.position.y)
			_check(rig.is_queued_for_deletion() and t > 0.2 and t < 2.0, "%s %s ends in %.2f s" % [kind, how, t])
			_check((far > 1.0) == how.has("push"), "%s %s: the wreck moved %.1f m" % [kind, how, far])
	await get_tree().create_timer(1.7).timeout
	await get_tree().process_frame
	_check(get_child_count() == 0 and MinionDeath._playing == 0, "nothing is left behind (%d nodes, %d counted)" % [get_child_count(), MinionDeath._playing])


func _limits() -> void:
	var how := {"way": MinionDeath.BURNED}
	var played := 0
	var anims := []
	for i in MinionDeath.MOST + 4:
		var rig := NpcModels.lane_creep("melee", Color.BLUE)
		add_child(rig)
		var a: CreepAnim = rig.get_node("CreepAnim")
		a.die_in(self, how)
		anims.append(a)
		played += 1 if a._end != null else 0
	_check(played == MinionDeath.MOST, "at most %d play at once (%d)" % [MinionDeath.MOST, played])
	anims.clear()
	for ch in get_children():
		ch.free()
	_check(MinionDeath._playing == 0, "a match that ends under them counts none")
	Display.set_effect("minion_deaths", false)
	_check(not MinionDeath.wanted(how), "the switch turns them off")
	Display.set_effect("minion_deaths", true)
	_check(MinionDeath.wanted(how), "and on again")
