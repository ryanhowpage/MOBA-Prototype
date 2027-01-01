extends Node3D

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for test in [_orbit_lock, _orbital_swap, _long_burn, _second_pass, _tow_back, _salvor, _salvor_meets_halfway, _ansible]:
		Game.reset()
		Game.presentation = false
		var world := Node3D.new()
		add_child(world)
		Game.world = world
		test.call()
		world.free()
	print("Voyager movement failures: %d" % failures)
	get_tree().quit(1 if failures else 0)


func _champ(id: String, team: int, pos: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/" + id + ".tres"), team)
	c.position = pos
	Game.world.add_child(c)
	return c


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func _ansible() -> void:
	var src := _champ("ansible", 0, Vector3.ZERO)
	var ally := _champ("coil", 0, Vector3.RIGHT * 4)
	var arrivals := []
	ally.start_dash(Vector3.RIGHT * 10, 12, func(): arrivals.append(true))
	AbilityRunner.swap_places(src, ally, src.abilities.E)
	_check(not ally.dashing and not ally._dash_arrive.is_valid() and arrivals.is_empty() and ally.position == Vector3.ZERO, "Ansible rescues a dashing ally without its arrival effect")


func _salvor() -> void:
	var src := _champ("salvor", 0, Vector3.ZERO)
	var wall := Vector3.RIGHT * 5
	src.apply_root(1.0)
	AbilityRunner.pull_to_terrain(src, wall, Vector3.RIGHT, src.abilities.Q)
	_check(not src.dashing, "a root prevents Salvor from pulling himself to terrain")
	src.root_until = 0.0
	src.grounded_time = 1.0
	AbilityRunner.pull_to_terrain(src, wall, Vector3.RIGHT, src.abilities.Q)
	_check(not src.dashing, "grounding prevents the terrain pull")
	src.grounded_time = 0.0
	AbilityRunner.pull_to_terrain(src, wall, Vector3.RIGHT, src.abilities.Q)
	_check(src.dashing, "a mobile Salvor can still hook terrain")


## Tow Line on a Voyager: both travel half the gap at any distance. Minions,
## and a Salvor who can't move or is charging Reel In, keep the 5 m pull.
func _salvor_meets_halfway() -> void:
	var src := _champ("salvor", 0, Vector3.ZERO)
	var foe := _champ("coil", 1, Vector3.RIGHT * 9)
	var events: Array[Dictionary] = []
	var note := func(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
		if kind == "hooked":
			var msg := FxDirector.encode(FxDirector.describe(kind, unit, pos, info), func(u): return u.get_instance_id() if is_instance_valid(u) else 0)
			events.append(FxDirector.decode(msg, func(id): return instance_from_id(id) if id else null))
	Game.fx.connect(note)
	var touching := src.radius + foe.radius + 0.3
	for gap in [2.5, 6.0, 9.0, 12.0]:
		_hook(src, foe, gap)
		var together := src.dashing and foe.knocked
		for i in 60:
			src._tick_dash(0.01) if src.dashing else null
			foe._tick_knock(0.01) if foe.knocked else null
			together = together and src.dashing == foe.knocked
		_check(together, "at %s m both start and arrive together" % gap)
		_check(is_equal_approx(src.position.x, gap - foe.position.x) and is_equal_approx(foe.position.x - src.position.x, touching), "at %s m they meet in the middle" % gap)
	_check(events.size() == 4 and events.all(func(ev): return ev.get("mt", false) and ev.src == src and ev.unit == foe), "the haul survives network encoding")
	for held in ["root", "stun", "ground", "knock", "charge"]:
		match held:
			"root": src.root_until = Game.match_time + 1.0
			"stun": src.stun_time = 1.0
			"ground": src.grounded_time = 1.0
			"knock": src.knocked = true
			"charge": src.charging_key = "R"
		_hook(src, foe, 9.0)
		foe._tick_knock(1.0)
		_check(not src.dashing and is_equal_approx(foe.position.x, 4.0) and (held != "charge" or src.is_charging()), held + ": Salvor stays and pulls 5 m")
		src.root_until = 0.0
		src.stun_time = 0.0
		src.grounded_time = 0.0
		src.knocked = false
		src.charging_key = ""
	foe.position = Vector3(0, 0, 20)
	var creep := Unit.new()
	creep.team = Game.TEAM_RED
	Game.world.add_child(creep)
	_hook(src, creep, 8.0)
	creep._tick_knock(1.0)
	_check(not src.dashing and is_equal_approx(creep.position.x, 3.0), "a minion is still pulled 5 m to a still Salvor")
	Game.fx.disconnect(note)


func _hook(src: Champion, target, gap: float) -> void:
	src.cancel_dash()
	src.position = Vector3.ZERO
	target.position = Vector3.RIGHT * gap
	target.knocked = false
	var shot := Skillshot.new()
	shot.setup(src, Vector3.RIGHT, 1.0, 22.0, 12.0, 0.6, src.abilities.Q)
	Game.world.add_child(shot)
	for i in 80:
		if shot.is_queued_for_deletion():
			break
		shot._process(0.01)
	shot.free()


func _tow_back() -> void:
	var src := _champ("drydock", 0, Vector3(-2, 0, 1))
	src.ranks.E = 1
	src.ranks.Q = 1
	src.abilities.E = src.abilities.E.duplicate()
	src.abilities.E.recast_window = 2.0
	var origin := src.position
	_check(src.cast("E", origin + Vector3.RIGHT * 4), "Drydock opens Tow Back")
	src._tick_dash(1.0)
	_check(src.cast("Q", origin), "Drydock can cast Q between dashes")
	_check(src.cast("E", src.position) and src.dashing and src._dash_target.is_equal_approx(origin), "Tow Back retains its original destination")


func _second_pass() -> void:
	var src := _champ("corvid", 0, Vector3.ZERO)
	var first := _champ("coil", 1, Vector3.RIGHT * 3)
	src.ranks.E = 1
	src.abilities.E = src.abilities.E.duplicate()
	src.abilities.E.recast_window = 3.0
	src.note_flock_hit(first)
	_check(src.cast("E", first.position), "Corvid opens Second Pass")
	_check(not src.cast("E", first.position), "Second Pass rejects its first target without consuming the window")
	var near := _champ("glass", 1, Vector3.RIGHT * 4)
	var aimed := _champ("comet", 1, Vector3.BACK * 3)
	src.note_flock_hit(near)
	src.note_flock_hit(aimed)
	var hp := aimed.hp
	_check(src.cast("E", aimed.position) and aimed.hp < hp and near.hp == near.max_hp, "Second Pass hits the marked target nearest the new aim")


func _long_burn() -> void:
	var src := _champ("comet", 0, Vector3.ZERO)
	var far := _champ("glass", 1, Vector3.RIGHT * 10.2)
	var first := _champ("coil", 1, Vector3.RIGHT * 8)
	var hp := first.hp
	AbilityRunner.start_trail_charge(src, src.abilities.R, src.position, Vector3.RIGHT, Vector3.RIGHT * 10)
	src._tick_dash(2.0)
	_check(first.hp < hp and first.is_stunned() and far.hp == far.max_hp and src.position.x < first.position.x, "Long Burn stops at the first contact even on its arrival tick")


func _orbital_swap() -> void:
	var src := _champ("goobler", 0, Vector3.ZERO)
	if not src.pet_up():
		src._spawn_pet()
	src.pet.position = Vector3.RIGHT * 4
	var dest: Vector3 = src.pet.position
	Game.match_time = 12.0
	AbilityRunner.recast(src, src.abilities.E, dest)
	_check(src.position == dest and src.last_dash_at == Game.match_time, "Orbital Swap notifies blink passives")


func _orbit_lock() -> void:
	var src := _champ("perihelion", 0, Vector3(-4, 0, 0))
	var enemy := _champ("coil", 1, Vector3(10, 0, 0))
	var tether := Construct.new()
	tether.kind = "lock"
	tether.caster = src
	tether.target = enemy
	Game.world.add_child(tether)
	Game.obstacles = PackedVector3Array([Vector3(0, 0, 2)])
	for i in 90:
		tether._hold_lock(1.0 / 60.0)
	_check(Game.flat_dist(Vector3.ZERO, src.global_position) >= 2.0 + src.radius - 0.01, "Orbit Lock respects solid terrain")
	Game.arena_rect = Rect2(100, -5, 10, 10)
	enemy.position = Vector3(105, 0, 0)
	var before := src.position
	tether._hold_lock(0.2)
	_check(tether.is_queued_for_deletion() and src.position == before and src.lock_target == null, "Orbit Lock breaks across arena boundaries")
