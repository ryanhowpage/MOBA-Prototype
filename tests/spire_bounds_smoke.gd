extends Node
## Headless test for The Spire's edge. Run from the project folder:
##   godot --headless --path . res://tests/spire_bounds_smoke.tscn
## Checks the rim wall stands all round the deck just outside the line movement
## is clamped to (Game.map_half, a 131.2 x 44 m box) and Game.map_bounds is its
## inner face; that points past it are unwalkable (move orders stop at the
## edge); that dashes, blinks, leaps, knockbacks, pulls and even a direct
## teleport past the edge end inside; that every Voyager's Q, W, E and R cast
## outward across the narrow side leaves nobody outside; that bots and minions
## path normally in a bot match and never leave the deck; and that the
## Practice Range (a narrower deck like the Spire's) has the same wall. Add
## `-- names=null,hush` to sweep only some Voyagers.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SPEED := 6.0
## How far past the clamp line still counts as inside (float slack).
const SLACK := 0.05
## Team size for the match: under 5 plays The Spire.
const TEAM_SIZE := 3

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
	return absf(p.x) <= Game.map_half.x + SLACK and absf(p.z) <= Game.map_half.y + SLACK


## Samples every moving unit for `game_seconds`; a unit outside on two samples
## in a row counts as an escape (one frame can pass between a move and the
## unit's own clamp when another unit moved it).
func _watch(game_seconds: float, label: String) -> void:
	while game_seconds > 0.0:
		await get_tree().process_frame
		game_seconds -= get_process_delta_time()
		_sample(label)


func _sample(label: String) -> void:
	var now := {}
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or u.is_structure or u.move_speed <= 0.0:
			continue
		if _on_map(u.global_position):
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
	Game.picked_team_size = TEAM_SIZE
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	if Game.player == null or Game.map_id != MatchSetup.MAP_SPIRE:
		return false
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	return true


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	print("\n== The Spire loads")
	var ok := await _load_match(setup.blue_team[0])
	_check(ok and Game.map_id == MatchSetup.MAP_SPIRE, "a %dv%d plays The Spire (%s)" % [TEAM_SIZE, TEAM_SIZE, Game.map_id])
	if not ok:
		return
	Engine.time_scale = SPEED
	_rim_nodes("The Spire")
	_deck_nodes("The Spire")
	_base_plazas()
	_structures_inside()
	_longer_layout()
	await _unwalkable()
	await _movement_kinds()
	await _ability_sweep()
	await _bots()
	await _practice_range()


# -------------------------------------------------------------- rim wall

func _rim_nodes(where: String) -> void:
	print("\n== Rim wall (%s)" % where)
	var hx: float = Game.map_half.x
	var hz: float = Game.map_half.y
	var rim := get_tree().root.find_child("RimWall", true, false) as Node3D
	_check(rim != null, "%s: the rim wall exists" % where)
	if rim == null:
		return
	var walls := 0
	var lines := 0
	var pylons := 0
	var faces_ok := true
	for c in rim.get_children():
		if c.name.begins_with("Wall"):
			walls += 1
			var box := (c as MeshInstance3D).mesh.get_aabb()
			# Walls at +-z run along x; walls at +-x run along z.
			var along_x := absf(c.position.z) > absf(c.position.x)
			var h := hz if along_x else hx
			var run := hx if along_x else hz
			var center := absf(c.position.z) if along_x else absf(c.position.x)
			var inner := center - box.size.z * 0.5
			# Its inner face sits just past where movement stops, and it runs
			# the deck's full length so the corners close.
			if inner < h or inner > h + 0.8 or box.size.x < run * 2.0 + 1.0 or box.size.y < 1.2:
				faces_ok = false
				print("  %s: inner face %.2f, length %.1f, height %.1f (clamp line %.1f)" % [c.name, inner, box.size.x, box.size.y, h])
		elif c.name.begins_with("EdgeLine"):
			lines += 1
		elif c.name.begins_with("Pylon"):
			pylons += 1
	_check(walls == 4, "%s: four wall runs round the deck (%d)" % [where, walls])
	_check(faces_ok, "%s: each wall's inner face stands 0 to 0.8 m outside the clamp line, at least 1.2 m tall, corner to corner" % where)
	_check(lines == 4, "%s: a glowing edge line runs along the foot of each wall (%d)" % [where, lines])
	_check(pylons >= 8, "%s: pylons with glowing tips stand along the wall (%d)" % [where, pylons])
	# Game.map_bounds is the wall's inner face, so every clamp and the
	# per-frame push out of terrain stop units right at the wall.
	var b: PackedVector2Array = Game.map_bounds
	var bounds_ok := b.size() == 4
	for q in b:
		if absf(absf(q.x) - (hx + Terrain.RIM_INSET)) > 0.01 or absf(absf(q.y) - (hz + Terrain.RIM_INSET)) > 0.01:
			bounds_ok = false
	_check(bounds_ok, "%s: Game.map_bounds is the rectangle at the wall's inner face (%s)" % [where, b])


## Fountains, spawns, towers and cores all stand on the deck, so nothing the
## match needs is walled off.
func _structures_inside() -> void:
	print("\n== Everything the match needs is inside the wall")
	var ok := true
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var info: Dictionary = Game.map_info[t]
		var pts := [info["fountain"], info["minion_spawn"]]
		for u in Game.units:
			if is_instance_valid(u) and u.is_structure and u.team == t:
				pts.append(u.global_position)
		for p in pts:
			if not _on_map(p) or Game.flat_dist(Game.clamp_to_map(p), p) > 0.01:
				ok = false
				print("  %s outside" % [p])
	_check(ok, "fountains, minion spawns, towers and cores are all inside the clamp line")


## The Spire's lane is 20% longer than its first layout, with every structure
## moved out in proportion; the end walls stand past the fountain pads
## (122 m between the clamp lines, was 96).
func _longer_layout() -> void:
	print("\n== The longer Spire")
	var s := LaneMap.LENGTH_SCALE
	_check(is_equal_approx(s, 1.2), "the lane is 20%% longer (scale %.2f)" % s)
	_check(is_equal_approx(Game.map_half.x, 65.6) and is_equal_approx(Game.map_half.y, 22.0), "the deck is %.1f x %.1f m (was 131.2 x 35 with the straight lane)" % [Game.map_half.x * 2.0, Game.map_half.y * 2.0])
	# Each fountain's pad (FOUNTAIN_RADIUS round it) is wholly inside the
	# walls, and so inside map_bounds.
	var pads_ok := true
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var f: Vector3 = Game.map_info[t]["fountain"]
		var reach := absf(f.x) + Champion.FOUNTAIN_RADIUS
		if reach > Game.map_half.x + Terrain.RIM_INSET or Champion.FOUNTAIN_RADIUS > Game.map_half.y + Terrain.RIM_INSET:
			pads_ok = false
			print("  pad at %s reaches %.1f (wall face %.1f)" % [f, reach, Game.map_half.x + Terrain.RIM_INSET])
	_check(pads_ok, "both fountain pads sit wholly inside the end walls")
	var red: Dictionary = Game.map_info[Game.TEAM_RED]
	var blue: Dictionary = Game.map_info[Game.TEAM_BLUE]
	# The fountains moved back into the walled bases (LaneMap.FOUNTAIN_X).
	var want := {"fountain": LaneMap.FOUNTAIN_X / s, "minion_spawn": 39.0}
	var ok := true
	for k in want:
		if not is_equal_approx(red[k].x, want[k] * s) or not is_equal_approx(blue[k].x, -want[k] * s):
			ok = false
			print("  %s at %s / %s" % [k, blue[k], red[k]])
	var towers := {"outer": LaneMap.OUTER, "inner": Vector2(-28.0 * s, 0.0), "core": Vector2(-42.0 * s, 0.0)}
	for k in towers:
		var want_at := Vector3(towers[k].x, 0.0, towers[k].y)
		if not blue[k].global_position.is_equal_approx(want_at) or not red[k].global_position.is_equal_approx(-want_at):
			ok = false
			print("  %s at %s / %s" % [k, blue[k].global_position, red[k].global_position])
	for ct in red["core_towers"]:
		if not is_equal_approx(ct.global_position.x, 37.0 * s):
			ok = false
	_check(ok, "fountains, spawns, inner towers and cores sit at the old spots x %.1f, the outer towers on their bends" % s)
	var spread := true
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for ct in Game.map_info[t]["core_towers"]:
			if not is_equal_approx(absf(ct.global_position.z), LaneMap.CORE_TOWER_Z) or LaneMap.CORE_TOWER_Z < 4.5:
				spread = false
	_check(spread, "the core towers stand %.1f m either side of the lane, in the larger base" % LaneMap.CORE_TOWER_Z)
	var lane0: Lane = Game.lanes[0]
	_check(absf(lane0.points[0].z) < 0.01 and absf(lane0.points[lane0.points.size() - 1].z) < 0.01, "the lane leaves both bases on the center line")
	_check(lane0.length() > 110.0 and lane0.distance_to(Vector3.ZERO) < 0.01, "and swings through the middle in an S (%.0f m)" % lane0.length())
	var lane: Lane = Game.lanes[0]
	_check(is_equal_approx(lane.points[0].x, -39.0 * s) and is_equal_approx(lane.points[lane.points.size() - 1].x, 39.0 * s), "the minion lane runs spawn to spawn (%.1f m)" % (39.0 * s * 2.0))
	_check(Game.floor_size.x >= Game.map_half.x * 2.0 + 40.0, "the nebula floor reaches well past the deck (%.0f m)" % Game.floor_size.x)


# -------------------------------------------------------------- walking

func _unwalkable() -> void:
	print("\n== Points past the edge are unwalkable")
	var hx: float = Game.map_half.x
	var hz: float = Game.map_half.y
	var me: Champion = Game.player
	var outside := [Vector3(-hx - 6.0, 0, 4.0), Vector3(12.0, 0, hz + 8.0), Vector3(-16.0, 0, -hz - 4.0), Vector3(-hx - 40.0, 0, hz + 40.0), Vector3(0.0, 0, -hz - 60.0)]
	for p in outside:
		_check(_on_map(Game.clamp_to_map(p)), "clamp_to_map brings %s inside" % [p])
	# Walk from inside toward each point: the order stops at the edge.
	var starts := [Vector3(-hx + 6.0, 0, 4.0), Vector3(12.0, 0, 6.0), Vector3(-16.0, 0, -6.0), Vector3(-hx + 8.0, 0, hz - 6.0), Vector3(0.0, 0, 0.0)]
	for i in outside.size():
		_place(me, starts[i])
		me.order_move(outside[i])
		_check(me.move_target != null and _on_map(me.move_target), "a move order to %s aims inside (%s)" % [outside[i], me.move_target])
		_escapes = 0
		await _watch(7.0, "walk")
		var p := me.global_position
		var at_edge := absf(p.x) > hx - 1.5 or absf(p.z) > hz - 1.5
		_check(_escapes == 0 and _on_map(p) and at_edge, "walking at %s stops at the edge (%s)" % [outside[i], p])


# -------------------------------------------------------------- movement kinds

func _movement_kinds() -> void:
	print("\n== Dashes, blinks, leaps, knockbacks and pulls")
	var hx: float = Game.map_half.x
	var hz: float = Game.map_half.y
	var me: Champion = Game.player
	# Across the narrow side (z), away from towers, and out the blue end (x).
	for leg in [[Vector3(-6.0, 0, hz - 4.0), Vector3(-6.0, 0, hz + 30.0), "the side"], [Vector3(-hx + 4.0, 0, 6.0), Vector3(-hx - 30.0, 0, 6.0), "the end"]]:
		var from: Vector3 = leg[0]
		var far: Vector3 = leg[1]
		var name: String = leg[2]

		_place(me, from)
		me.start_dash(far, 30.0)
		await _watch(2.0, "dash")
		_check(_on_map(me.global_position) and not me.dashing, "a dash past %s ends inside (%s)" % [name, me.global_position])

		_place(me, from)
		var blink := AbilityData.new()
		blink.kind = "blink"
		blink.cast_range = 40.0
		AbilityRunner.execute(me, blink, far)
		await _frames(2)
		var near_edge := absf(me.global_position.z) > hz - 1.0 or absf(me.global_position.x) > hx - 1.0
		_check(_on_map(me.global_position) and near_edge, "a blink aimed past %s lands at the nearest point inside (%s)" % [name, me.global_position])

		_place(me, from)
		me.start_long_jump(far, 0.3)
		await _watch(1.5, "leap")
		_check(_on_map(me.global_position), "a leap aimed past %s lands inside (%s)" % [name, me.global_position])

		_place(me, from)
		me.knock_to(far, 25.0)
		await _watch(2.0, "knockback")
		_check(_on_map(me.global_position) and not me.knocked, "a knockback past %s stops inside (%s)" % [name, me.global_position])

	var me_corner := Vector3(-hx + 3.0, 0, -hz + 3.0)
	_place(me, me_corner)
	var b2 := AbilityData.new()
	b2.kind = "blink"
	b2.cast_range = 40.0
	AbilityRunner.execute(me, b2, Vector3(-hx - 30.0, 0, -hz - 30.0))
	await _frames(2)
	_check(_on_map(me.global_position), "a blink into the corner lands inside (%s)" % me.global_position)

	# A pull toward a caster standing at the wall leaves the target inside.
	var enemy = _first_champion(Game.TEAM_RED)
	if enemy != null:
		_place(me, Vector3(-4.0, 0, hz - 0.5))
		_place(enemy, Vector3(-4.0, 0, hz - 8.0))
		var hook := AbilityData.new()
		hook.kind = "hook"
		hook.pull_distance = 30.0
		hook.speed = 30.0
		AbilityRunner.pull(me, enemy, hook)
		await _watch(1.5, "pull")
		_check(_on_map(enemy.global_position), "a pull toward a caster at the wall leaves the target inside (%s)" % enemy.global_position)
		_place(enemy, Vector3(20.0, 0, -6.0))

	# Anything that sets a position directly (no clamp of its own) is caught
	# on the unit's next frame.
	_place(me, Vector3(-10.0, 0, hz + 12.0))
	await _frames(3)
	_check(_on_map(me.global_position), "a unit put past the edge is back inside the next frame (%s)" % me.global_position)
	_place(me, Vector3(-hx - 5.0, 0, -hz - 9.0))
	await _frames(3)
	_check(_on_map(me.global_position), "and past a corner (%s)" % me.global_position)
	_place(me, Game.map_info[Game.TEAM_BLUE]["fountain"])


func _first_champion(team: int):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u != Game.player:
			return u
	return null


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
		# The untested ones fill every seat: player, then allies and enemies.
		var next := todo.values()
		var pick: ChampionData = next[0]
		Game.picked_bot_champions = [[null] + next.slice(1, TEAM_SIZE), next.slice(TEAM_SIZE, TEAM_SIZE * 2), []]
		if not await _load_match(pick):
			_check(false, "match loads as %s" % pick.display_name)
			todo.erase(pick.resource_path.get_file().get_basename())
			continue
		Game.world._wave_timer = INF  # only the Voyagers matter here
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
	Game.picked_bot_champions = [[], [], []]
	_check(tested > 0 and escapes_total == 0, "%d Voyagers cast every ability outward at the edge and nobody ended outside (%d escapes)" % [tested, escapes_total])


func _sweep_one(c) -> void:
	var hz: float = Game.map_half.y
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
	# Mid-map between the lane and the side wall, away from every tower: the
	# narrow side is where a dash or knock most easily overshoots.
	var x := -4.0
	for k in c.ability_order:
		for u in [c, foe, friend]:
			if u != null:
				if not u.alive:
					u._respawn()
				u.hp = u.max_hp
				u.stun_time = 0.0
		_place(c, Vector3(x, 0, hz - 3.0))
		if foe != null:
			_place(foe, Vector3(x + 1.2, 0, hz - 1.0))
		if friend != null:
			_place(friend, Vector3(x - 1.2, 0, hz - 1.0))
		c.mana = c.max_mana
		for kk in c.cooldowns:
			c.cooldowns[kk] = 0.0
		var target := Vector3(x, 0, hz + 25.0)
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
	var travelled := {}
	var last := {}
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			last[u] = u.global_position
			travelled[u] = 0.0
	_escapes = 0
	var minions_seen := 0
	for i in 300:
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
	_check(_escapes == 0, "no bot or minion left the deck in 150 s of bot play (%d escapes)" % _escapes)
	_check(minions_seen > 0, "minion waves walked the lane")
	var slow := []
	for u in travelled.keys():
		if is_instance_valid(u) and travelled[u] < 40.0:
			slow.append("%s %.0f m" % [u.unit_name, travelled[u]])
	_check(slow.is_empty(), "every bot walked out to play (40 m or more each)%s" % ("" if slow.is_empty() else ": " + ", ".join(slow)))


# -------------------------------------------------------------- Practice Range

func _practice_range() -> void:
	print("\n== Practice Range (the Spire's deck)")
	Engine.time_scale = 1.0
	Game.picked_champion = (load("res://data/match_setup.tres") as MatchSetup).blue_team[0]
	get_tree().change_scene_to_file("res://practice.tscn")
	await _frames(6)
	if Game.player == null:
		_check(false, "the Practice Range loads")
		return
	_rim_nodes("Practice Range")
	_deck_nodes("Practice Range")
	var me: Champion = Game.player
	_place(me, Vector3(0.0, 0, 0.0))
	me.order_move(Vector3(0.0, 0, Game.map_half.y + 20.0))
	await _wait(4.0)
	_check(_on_map(me.global_position), "walking off the side of the Practice Range stops at the wall (%s)" % me.global_position)


## The walled area is plated: a hull deck (Relay Prime's deck shader) out to
## the wall, over a slab, so no open nebula shows inside the walls.
func _deck_nodes(where: String) -> void:
	print("\n== Deck plating (%s)" % where)
	var deck := get_tree().root.find_child("SpireDeck", true, false) as MeshInstance3D
	_check(deck != null, "%s: the deck plating exists" % where)
	if deck == null:
		return
	var m := deck.material_override as ShaderMaterial
	_check(m != null and m.shader != null and m.shader.code.contains("uniform vec2 deck_half"), "%s: it uses the hull deck shader" % where)
	var size: Vector2 = (deck.mesh as PlaneMesh).size
	var need := (Game.map_half + Vector2.ONE * Terrain.RIM_INSET) * 2.0
	_check(size.x >= need.x and size.y >= need.y and absf(deck.global_position.x) < 0.01 and absf(deck.global_position.z) < 0.01, "%s: it covers the whole walled area (%s)" % [where, size])
	_check(get_tree().root.find_child("SpireSlab", true, false) != null, "%s: a slab sits under it" % where)


## Each base's plaza on the deck is 1.5x the first one (14.25 m round the
## core), takes in the core towers, the core and the fountain, and fits
## between the side walls.
func _base_plazas() -> void:
	print("\n== Larger bases")
	var deck := get_tree().root.find_child("SpireDeck", true, false) as MeshInstance3D
	if deck == null:
		_check(false, "the deck exists for the base check")
		return
	var m := deck.material_override as ShaderMaterial
	var r: float = m.get_shader_parameter("plaza_radius")
	var bb: Vector2 = m.get_shader_parameter("blue_base")
	var rb: Vector2 = m.get_shader_parameter("red_base")
	_check(r >= 9.5 * 1.45, "each base plaza is about 1.5x the old 9.5 m (%.2f m)" % r)
	_check(r <= Game.map_half.y + Terrain.RIM_INSET, "and fits between the side walls (wall face %.1f m)" % (Game.map_half.y + Terrain.RIM_INSET))
	var ok := true
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		var c: Vector2 = bb if t == Game.TEAM_BLUE else rb
		var info: Dictionary = Game.map_info[t]
		var pts: Array = [info["core"].global_position, info["fountain"]]
		for ct in info["core_towers"]:
			pts.append(ct.global_position)
		for p in pts:
			if Vector2(p.x, p.z).distance_to(c) > r - 1.0:
				ok = false
				print("  %s outside the plaza round %s" % [p, c])
	_check(ok, "the core, core towers and fountain all stand inside their base plaza")
