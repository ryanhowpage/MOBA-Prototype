extends Node
## Headless test for Relay Prime's edge and the Relay gate arena. Run from the
## project folder:
##   godot --headless --path . res://tests/relay_prime_bounds_smoke.tscn
## Checks the rim wall stands all round the deck just outside the line movement
## is clamped to; that points past it are unwalkable (move orders stop at the
## edge); that dashes, blinks, leaps, knockbacks, pulls and even a direct
## teleport past the edge end inside; that every Voyager's Q, W, E and R cast
## outward from the edge leaves nobody outside; that bots and minions path
## normally in a bot match and never leave the deck; that the Relay gate pit
## and the arena have the Relay floor and edge; and that nobody leaves the
## arena either. Add `-- names=null,hush` to sweep only some Voyagers.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 6.0
## How far past the clamp line still counts as inside (float slack).
const SLACK := 0.05

var _failures := 0
## Units seen outside on the previous sample, by instance id.
var _outside_last := {}
var _escapes := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds / Engine.time_scale, true, false, true).timeout


func _on_map(p: Vector3) -> bool:
	# Inside Game.map_bounds (Relay Prime's kite) give or take SLACK.
	return Game.flat_dist(Game.inside_bounds(p, -SLACK), p) < 0.001


func _in_arena_rect(p: Vector3) -> bool:
	return Game.arena_rect.grow(SLACK).has_point(Vector2(p.x, p.z))


func _inside(p: Vector3) -> bool:
	return _on_map(p) or _in_arena_rect(p)


## Samples every moving unit for `game_seconds`; a unit outside on two samples
## in a row counts as an escape (one frame can pass between a move and the
## unit's own clamp when another unit moved it).
func _watch(game_seconds: float, label: String) -> void:
	var end := Time.get_ticks_msec() + int(game_seconds / Engine.time_scale * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		_sample(label)


func _sample(label: String) -> void:
	var now := {}
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or u.is_structure or u.move_speed <= 0.0:
			continue
		if _inside(u.global_position):
			continue
		var id: int = u.get_instance_id()
		now[id] = true
		if _outside_last.has(id):
			_escapes += 1
			if _escapes <= 8:
				print("  %s: %s outside at %s" % [label, u.unit_name, u.global_position])
	_outside_last = now


func _place(u, p: Vector3) -> void:
	u.global_position = Vector3(p.x, 0.0, p.z)
	u._last_pos = u.global_position
	u.move_target = null
	u.attack_target = null
	if "dashing" in u:
		u.dashing = false
	u.knocked = false


func _load_match(pick: ChampionData) -> bool:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = pick
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	if Game.player == null or not Game.map_info.has("layout"):
		return false
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	return true


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	print("\n== Relay Prime loads")
	var ok := await _load_match(setup.blue_team[0])
	_check(ok and Game.map_id == MatchSetup.MAP_PRIME, "the 5v5 map (Relay Prime) loaded")
	if not ok:
		return
	Engine.time_scale = SPEED
	_rim_nodes()
	await _unwalkable()
	await _movement_kinds()
	_relay_nodes()
	await _arena()
	await _ability_sweep()
	await _bots()


# -------------------------------------------------------------- rim wall

func _rim_nodes() -> void:
	print("\n== Rim wall")
	var rim := get_tree().root.find_child("RimWall", true, false) as Node3D
	_check(rim != null, "the rim wall exists")
	if rim == null:
		return
	# Game.map_bounds is the wall's inner face (Relay Prime's kite: the
	# square with its two base corners pulled out and its two river corners
	# rounded to follow the side lanes' bends), so every clamp and the
	# per-frame push out of terrain stop units right at the wall.
	var layout: MapLayout = Game.map_info["layout"]
	var b: PackedVector2Array = Game.map_bounds
	var want := Terrain.kite_bounds(layout)
	var bounds_ok := b.size() == want.size() and b.size() >= 4 and layout.base_corner_pull > 0.0
	for i in mini(b.size(), want.size()):
		if b[i].distance_to(want[i]) > 0.01:
			bounds_ok = false
	_check(bounds_ok, "Game.map_bounds is the kite at the wall's inner face (%s)" % [b])
	var walls := 0
	var lines := 0
	var faces_ok := true
	for c in rim.get_children():
		if c.name.begins_with("Wall"):
			walls += 1
			var box := (c as MeshInstance3D).mesh as BoxMesh
			var p := Vector2(c.position.x, c.position.z)
			# Its center stands half its thickness outside one edge of the
			# bounds, and it runs that edge's full length so the corners close.
			var found := false
			for i in b.size():
				var e0 := b[i]
				var e1 := b[(i + 1) % b.size()]
				var mid := (e0 + e1) * 0.5
				var out := Vector2(e1.y - e0.y, -(e1.x - e0.x)).normalized()
				if p.distance_to(mid + out * box.size.z * 0.5) < 0.3 and box.size.x >= e0.distance_to(e1) and box.size.y >= 1.2:
					found = true
			if not found:
				faces_ok = false
				print("  %s at %s, length %.1f, height %.1f" % [c.name, p, box.size.x, box.size.y])
		elif c.name.begins_with("EdgeLine"):
			lines += 1
	_check(walls == b.size(), "a wall run along each edge of the bounds (%d of %d)" % [walls, b.size()])
	_check(faces_ok, "each wall's inner face is on its edge of the bounds, at least 1.2 m tall, corner to corner")
	_check(lines == b.size(), "a glowing edge line runs along the foot of each wall (%d)" % lines)


## The x of the map's right-hand edge (the wall's inner face) at depth z.
func _ex(z: float) -> float:
	var b: PackedVector2Array = Game.map_bounds
	var best := -INF
	for i in b.size():
		var a := b[i]
		var c := b[(i + 1) % b.size()]
		if (a.y - z) * (c.y - z) <= 0.0 and absf(c.y - a.y) > 0.001:
			best = maxf(best, lerpf(a.x, c.x, (z - a.y) / (c.y - a.y)))
	return best


## True if `p` is within `d` of the map's edge.
func _near_edge(p: Vector3, d: float) -> bool:
	return Game.flat_dist(Game.inside_bounds(p, d + Terrain.RIM_INSET), p) > 0.001


# -------------------------------------------------------------- walking

func _unwalkable() -> void:
	print("\n== Points past the edge are unwalkable")
	var h: float = _ex(8.0) - Terrain.RIM_INSET
	var me: Champion = Game.player
	var outside := [Vector3(h + 6.0, 0, 8.0), Vector3(-h - 15.0, 0, -30.0), Vector3(20.0, 0, -h - 4.0), Vector3(-h - 40.0, 0, h + 40.0), Vector3(h + 3.0, 0, h + 3.0)]
	for p in outside:
		_check(_on_map(Game.clamp_to_map(p)), "clamp_to_map brings %s inside" % [p])
	# Walk from just inside toward each point: the order stops at the edge.
	var starts := [Vector3(h - 6.0, 0, 8.0), Vector3(-h + 6.0, 0, -30.0), Vector3(20.0, 0, -h + 6.0), Vector3(-h + 8.0, 0, h - 14.0), Vector3(h - 10.0, 0, h - 6.0)]
	for i in outside.size():
		_place(me, starts[i])
		me.order_move(outside[i])
		_check(me.move_target != null and _on_map(me.move_target), "a move order to %s aims inside (%s)" % [outside[i], me.move_target])
		_escapes = 0
		await _watch(10.0, "walk")
		var p := me.global_position

		_check(_escapes == 0 and _on_map(p) and _near_edge(p, 1.5), "walking at %s stops at the edge (%s)" % [outside[i], p])


# -------------------------------------------------------------- movement kinds

func _movement_kinds() -> void:
	print("\n== Dashes, blinks, leaps, knockbacks and pulls")
	var h: float = _ex(8.0) - Terrain.RIM_INSET
	var me: Champion = Game.player
	var from := Vector3(h - 4.0, 0, 8.0)
	var far := Vector3(h + 30.0, 0, 8.0)

	_place(me, from)
	me.start_dash(far, 30.0)
	await _watch(2.0, "dash")
	_check(_on_map(me.global_position) and not me.dashing, "a dash past the edge ends inside (%s)" % me.global_position)

	_place(me, from)
	var blink := AbilityData.new()
	blink.kind = "blink"
	blink.cast_range = 40.0
	AbilityRunner.execute(me, blink, far)
	await _frames(2)
	_check(_on_map(me.global_position) and _near_edge(me.global_position, 1.0), "a blink aimed past the edge lands at the nearest point inside (%s)" % me.global_position)

	_place(me, Vector3(-h + 4.0, 0, -h + 4.0))
	AbilityRunner.execute(me, blink, Vector3(-h - 30.0, 0, -h - 30.0))
	await _frames(2)
	_check(_on_map(me.global_position), "a blink into the corner lands inside (%s)" % me.global_position)

	_place(me, from)
	me.start_long_jump(far, 0.3)
	await _watch(1.5, "leap")
	_check(_on_map(me.global_position), "a leap aimed past the edge lands inside (%s)" % me.global_position)

	_place(me, from)
	me.knock_to(far, 25.0)
	await _watch(2.0, "knockback")
	_check(_on_map(me.global_position) and not me.knocked, "a knockback past the edge stops inside (%s)" % me.global_position)

	# A pull toward a caster standing at the wall leaves the target inside.
	var enemy = _first_champion(Game.TEAM_RED)
	if enemy != null:
		_place(me, Vector3(h - 0.5, 0, 8.0))
		_place(enemy, Vector3(h - 8.0, 0, 8.0))
		var hook := AbilityData.new()
		hook.kind = "hook"
		hook.pull_distance = 30.0
		hook.speed = 30.0
		AbilityRunner.pull(me, enemy, hook)
		await _watch(1.5, "pull")
		_check(_on_map(enemy.global_position), "a pull toward a caster at the wall leaves the target inside (%s)" % enemy.global_position)
		_place(enemy, Vector3(h - 20.0, 0, -20.0))

	# Anything that sets a position directly (no clamp of its own) is caught
	# on the unit's next frame.
	_place(me, Vector3(h + 12.0, 0, 8.0))
	await _frames(3)
	_check(_on_map(me.global_position), "a unit put past the edge is back inside the next frame (%s)" % me.global_position)
	_place(me, Vector3(-h - 5.0, 0, h + 9.0))
	await _frames(3)
	_check(_on_map(me.global_position), "and past a corner (%s)" % me.global_position)


func _first_champion(team: int):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u != Game.player:
			return u
	return null


# -------------------------------------------------------------- Relay floor and edge

func _relay_nodes() -> void:
	print("\n== Relay gate pit and arena: floor and edge")
	var pit := get_tree().root.find_child("RelayPitFloor", true, false) as MeshInstance3D
	_check(pit != null, "the Relay gate pit has its own floor")
	if pit != null:
		var m := pit.material_override as ShaderMaterial
		_check(m != null and m.shader != null and m.shader.code == RelayArena.FLOOR_SHADER, "the pit floor uses the Relay floor shader")
		var relay: Vector3 = Game.map_info["pits"]["relay"]
		_check(Game.flat_dist(pit.global_position, relay) < 0.1, "the pit floor sits on the Relay gate pit")
	_check(get_tree().root.find_child("RelayPitEdge", true, false) != null, "the Relay gate pit has a raised edge")
	var ts: TeamSystems = Game.team_systems
	_check(ts != null and ts.arena != null, "the Relay gate arena exists")
	if ts == null or ts.arena == null:
		return
	var floor_mi := ts.arena.find_child("ArenaFloor", true, false) as MeshInstance3D
	_check(floor_mi != null, "the arena has its own floor")
	if floor_mi != null:
		var fm := floor_mi.material_override as ShaderMaterial
		_check(fm != null and fm.shader.code == RelayArena.FLOOR_SHADER, "the arena floor uses the Relay floor shader")
		var size: Vector2 = (floor_mi.mesh as PlaneMesh).size
		_check(size.x >= Game.arena_rect.size.x and size.y >= Game.arena_rect.size.y, "the arena floor covers the whole fighting area")
		_check(Game.flat_dist(floor_mi.global_position, ts.arena.center) < 0.1, "the arena floor is centered on the arena")
	var edge := ts.arena.find_child("ArenaEdge", true, false)
	_check(edge != null, "the arena has a raised edge")
	if edge != null:
		var lips := 0
		var ok := true
		var half: float = Game.arena_rect.size.x * 0.5
		for c in edge.get_children():
			if c.name.begins_with("Lip"):
				lips += 1
				var off: Vector3 = c.global_position - ts.arena.center
				var inner := maxf(absf(off.x), absf(off.z)) - ((c as MeshInstance3D).mesh as BoxMesh).size.z * 0.5
				if inner < half or inner > half + 0.8:
					ok = false
		_check(lips == 4, "the edge runs round all four sides (%d)" % lips)
		_check(ok, "its inner face stands just past where movement in the arena stops")


func _arena() -> void:
	print("\n== Nobody leaves the Relay gate arena")
	var ts: TeamSystems = Game.team_systems
	if ts == null or ts.arena == null:
		_check(false, "no arena to test")
		return
	var me: Champion = Game.player
	_place(me, ts.arena.center)
	_check(Game.in_arena(me.global_position), "the player stands in the arena")
	var c: Vector3 = ts.arena.center
	var half: float = Game.arena_rect.size.x * 0.5
	me.order_move(c + Vector3(half + 20.0, 0, 3.0))
	_escapes = 0
	await _watch(5.0, "arena walk")
	_check(_escapes == 0 and _in_arena_rect(me.global_position) and me.global_position.x > c.x + half - 1.5, "walking out stops at the arena's edge (%s)" % me.global_position)
	var blink := AbilityData.new()
	blink.kind = "blink"
	blink.cast_range = 40.0
	AbilityRunner.execute(me, blink, c + Vector3(0, 0, -half - 30.0))
	await _frames(2)
	_check(_in_arena_rect(me.global_position), "a blink out of the arena lands inside it (%s)" % me.global_position)
	me.knock_to(c + Vector3(-half - 30.0, 0, 0), 25.0)
	await _watch(2.0, "arena knock")
	_check(_in_arena_rect(me.global_position), "a knockback out of the arena stops inside it (%s)" % me.global_position)
	_place(me, Game.map_info[Game.TEAM_BLUE]["fountain"])


# -------------------------------------------------------------- every Voyager

func _ability_sweep() -> void:
	print("\n== Every Voyager's abilities cast outward from the edge")
	var only: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("names="):
			only = arg.substr(6).split(",")
	var todo := {}
	for d in ChampionSelect.find_champions():
		var id: String = d.resource_path.get_file().get_basename()
		if only.is_empty() or id in only:
			todo[id] = d
	var tested := 0
	var escapes_total := 0
	while not todo.is_empty():
		var pick: ChampionData = todo.values()[0]
		if not await _load_match(pick):
			_check(false, "match loads as %s" % pick.display_name)
			todo.erase(pick.resource_path.get_file().get_basename())
			continue
		Engine.time_scale = SPEED
		# Every untested Voyager in this match takes a turn.
		var champs := []
		for u in Game.units:
			if is_instance_valid(u) and u.is_champion and u.data != null:
				var id: String = u.data.resource_path.get_file().get_basename()
				if todo.has(id):
					champs.append(u)
					todo.erase(id)
		for c in champs:
			var before := _escapes
			await _sweep_one(c)
			tested += 1
			if _escapes > before:
				escapes_total += _escapes - before
				print("  (%s left the map)" % c.data.display_name)
	_check(tested > 0 and escapes_total == 0, "%d Voyagers cast every ability outward at the edge and nobody ended outside (%d escapes)" % [tested, escapes_total])


func _sweep_one(c) -> void:
	var h: float = _ex(10.0) - Terrain.RIM_INSET
	while c.level < 18:
		c.gain_xp(c.xp_to_next())
	c.skill_points = 20
	for k in c.ability_order:
		while c.order_level_ability(k):
			pass
	var foe = null
	var friend = null
	for u in Game.units:
		if not is_instance_valid(u) or not u.is_champion or u == c:
			continue
		if foe == null and u.team != c.team:
			foe = u
		elif friend == null and u.team == c.team:
			friend = u
	# The right side of the map, between the lane and the wall, away from towers.
	var z := 10.0
	for k in c.ability_order:
		for u in [c, foe, friend]:
			if u != null:
				if not u.alive:
					u._respawn()
				u.hp = u.max_hp
				u.stun_time = 0.0
		_place(c, Vector3(h - 3.0, 0, z))
		if foe != null:
			_place(foe, Vector3(h - 1.0, 0, z + 1.2))
		if friend != null:
			_place(friend, Vector3(h - 1.0, 0, z - 1.2))
		c.mana = c.max_mana
		for kk in c.cooldowns:
			c.cooldowns[kk] = 0.0
		var target := Vector3(h + 25.0, 0, z)
		var a: AbilityData = c.abilities[k]
		if a.kind in ["ally_shield", "ally_heal", "ally_dash", "ally_amplify", "ally_stasis", "ally_pull", "ally_swap", "ally_link", "reel_ally"] and friend != null:
			target = friend.global_position
		elif foe != null and a.kind in ["hook", "grapple", "reform", "mark_step", "pin_shot", "leash"]:
			target = foe.global_position
		c.cast(k, target)
		await _watch(1.2, "%s %s" % [c.data.display_name, k])
		if c.has_method("is_charging") and c.is_charging():
			c.release_charge()
			await _watch(1.0, "%s %s release" % [c.data.display_name, k])
		# Recast (second stage of two-stage abilities).
		c.cooldowns[k] = 0.0
		c.cast(k, target)
		await _watch(1.2, "%s %s recast" % [c.data.display_name, k])


# -------------------------------------------------------------- bots

func _bots() -> void:
	print("\n== Bots and minions path normally")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	if not await _load_match(setup.blue_team[0]):
		_check(false, "match loads for the bot test")
		return
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_INHERIT
	var ai := BotAI.new()
	ai.champ = Game.player
	ai.lane = Game.lanes[0]
	Game.world.add_child(ai)
	Engine.time_scale = 8.0
	var start := {}
	var travelled := {}
	var last := {}
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			start[u] = u.global_position
			last[u] = u.global_position
			travelled[u] = 0.0
	_escapes = 0
	var end := Time.get_ticks_msec() + int(150.0 / Engine.time_scale * 1000.0)
	var minions_seen := 0
	while Time.get_ticks_msec() < end:
		await _wait(0.5)
		_sample("bots")
		for u in travelled.keys():
			if is_instance_valid(u) and u.alive:
				travelled[u] += Game.flat_dist(last[u], u.global_position)
				last[u] = u.global_position
		for u in Game.units:
			if is_instance_valid(u) and u is Minion:
				minions_seen += 1
	Engine.time_scale = 1.0
	_check(_escapes == 0, "no bot, minion or monster left the map in 150 s of bot play (%d escapes)" % _escapes)
	_check(minions_seen > 0, "minion waves walked the lanes")
	var slow := []
	for u in travelled.keys():
		if is_instance_valid(u) and travelled[u] < 40.0:
			slow.append("%s %.0f m" % [u.unit_name, travelled[u]])
	_check(slow.is_empty(), "every bot walked out to play (40 m or more each)%s" % ("" if slow.is_empty() else ": " + ", ".join(slow)))
