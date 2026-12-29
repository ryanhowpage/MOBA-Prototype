extends Node
## Headless test for the teleport animations (visuals/recall_fx.gd and
## visuals/teleport_marker.gd) on a 5v5 map. Run from the project folder:
##   godot --headless --path . res://tests/teleport_fx_smoke.tscn
## 1. Base teleport (T): the champion channels with the chevron relay pad,
##    progress ring and beam in its own style; a marker charges where it will
##    land, with teleport_lock; damage cancels both; finishing makes the
##    departure and arrival flashes with their sounds.
## 2. An enemy's base teleport from the fog: its landing marker shows (as
##    before, for counterplay) but the channel on the hidden champion doesn't.
## 3. Relay Transit: the same, with the sigil pad, a marker beside the tower,
##    departure and arrival. An enemy's transit to a spot in the fog shows no
##    marker.
## 4. Online: base teleport events go to both teams, transit events carry the
##    landing so teams that see either end get them, and an event survives
##    encode() / decode() and draws on a client.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _events: Array = []
var _heard: Array = []
var _made: Array = []
var ts
var me: Champion
var red: Champion


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind in FxDirector.KINDS:
		_events.append(FxDirector.describe(kind, unit, pos, info))


func _on_node_added(n: Node) -> void:
	if n.is_in_group("ability_fx"):
		_made.append([n, String(n.name)])


func _names(from: int) -> Array:
	var out := []
	for pair in _made.slice(from):
		# The name now if it still exists (some are renamed after adding).
		var nm: String = String(pair[0].name) if is_instance_valid(pair[0]) else pair[1]
		out.append(nm.rstrip("0123456789"))
	return out


func _event(kind: String, unit) -> Dictionary:
	for ev in _events:
		if ev.e == kind and ev.unit == unit:
			return ev
	return {}


func _markers() -> Array:
	return get_tree().root.find_children("*", "TeleportMarker", true, false)


func _place(u, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	u._last_pos = u.global_position
	u.stop()


func _run() -> void:
	AbilityFx.force = true
	Audio.enabled = true
	Audio.cull_distance = INF
	Audio.played.connect(func(s): _heard.append(s))
	Game.fx.connect(_on_fx)
	get_tree().node_added.connect(_on_node_added)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _wait(0.4)
	# Bots decide on staggered ticks, so one may have started a base
	# teleport before it was freed: cancel it so only our markers remain.
	for u in Game.units:
		if u.is_champion and u.is_channeling():
			u.cancel_recall()
	ts = Game.team_systems
	# Only beacons are base-teleport destinations by default; the effects are
	# the same for every destination, so test them on towers.
	ts.rules.teleport_to_towers = true
	me = Game.player
	for u in Game.units:
		if u.is_champion and u.team != me.team:
			red = u
			break
	Game.match_time = 30.0
	# Let the opening sounds finish so ours get a voice.
	await _wait(1.5)
	await _test_base()
	await _test_enemy_base()
	await _test_transit()
	await _test_online()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _mid_dest() -> Vector3:
	return ts.nearest_destination(me.team, Game.lanes[1].point_at(Game.lanes[1].length() * 0.5))["pos"]


func _test_base() -> void:
	print("\n== Base teleport")
	var r: RecallFx = me.get_node("RecallFx")
	_place(me, me.spawn_point)
	await _frames(2)
	var dest := _mid_dest()
	_events.clear()
	_heard.clear()
	_check(ts.start_teleport(me, dest) == "", "the base teleport starts")
	await _frames(3)
	var ev := _event("teleport_start", me)
	_check(ev.get("tk") == "base" and Vector2(ev.get("px", 0), ev.get("pz", 0)).distance_to(Vector2(dest.x, dest.z)) < 0.1,
		"its event names the kind and the landing (%s)" % ev.get("tk"))
	_check(r.teleporting() and r.showing() and r.kind == "base", "the Voyager channels it with the teleport animation")
	_check(r._pad.get_shader_parameter("pattern") == AbilityFx.GROUNDS["chevrons"], "on a chevron relay pad")
	var rec := RecallFx.recipe_for(me)
	_check(r.rec.color == rec.color and r._pad.get_shader_parameter("edge_color") == Game.team_color(me.team),
		"in the Voyager's own colors, rimmed in its team's")
	var ms := _markers()
	_check(ms.size() == 1 and Game.flat_dist(ms[0].global_position, dest) < 0.1, "a marker shows where it will land")
	_check(_heard.has("teleport_lock") and _heard.has("recall_start"), "the landing locks on with a sound (%s)" % [_heard])
	var p0: float = ms[0].progress() if ms.size() > 0 else 0.0
	var r0 := r.progress()
	await _wait(1.0)
	_check(ms.size() > 0 and ms[0].progress() > p0 + 0.2 and r.progress() > r0 + 0.2,
		"the marker and the channel charge together (%.2f, %.2f)" % [ms[0].progress() if ms.size() > 0 else 0.0, r.progress()])
	# Damage cancels it.
	var before := _made.size()
	_events.clear()
	me.take_damage(5.0, red)
	await _wait(0.6)
	_check(not _event("teleport_cancel", me).is_empty(), "damage cancels it with a teleport_cancel event")
	_check(_markers().is_empty() and not r.showing() and not r.teleporting(), "the marker and the channel fade out")
	_check(_made.size() > before and not _names(before).has("RecallDepart"), "the channel fizzles, no departure")
	# Finish one.
	_events.clear()
	_heard.clear()
	before = _made.size()
	ts.start_teleport(me, dest)
	await _wait(ts.rules.teleport_channel + 0.4)
	_check(Game.flat_dist(me.global_position, dest) < 0.5, "the Voyager lands at the marker")
	var dep := _event("recall_depart", me)
	var arr := _event("recall_done", me)
	_check(not dep.is_empty() and Game.flat_dist(Vector3(dep.x, 0, dep.z), me.spawn_point) < 3.0, "it leaves from the fountain")
	_check(not arr.is_empty() and Game.flat_dist(Vector3(arr.x, 0, arr.z), dest) < 0.5, "and arrives at the landing")
	var names := _names(before)
	_check(names.has("RecallDepart") and names.has("RecallArrive") and names.has("TeleportMarker"), "departure, arrival and marker play (%s)" % [names])
	_check(_heard.has("recall_depart") and _heard.has("recall_done"), "with the departure and arrival sounds (%s)" % [_heard])
	await _wait(0.5)
	_check(_markers().is_empty() and not r.showing(), "everything clears after the landing")


func _test_enemy_base() -> void:
	print("\n== Enemy base teleport")
	_place(me, Vector3(0, 0, 0))
	_place(red, red.spawn_point)
	await _wait(0.5)
	_check(not Game.can_see(me.team, red), "the enemy is in its fountain, in the fog")
	var dest: Vector3 = ts.nearest_destination(red.team, Vector3.ZERO)["pos"]
	_check(ts.start_teleport(red, dest) == "", "it starts a base teleport")
	await _frames(3)
	var r: RecallFx = red.get_node("RecallFx")
	var ms := _markers()
	_check(ms.size() == 1 and ms[0].is_visible_in_tree(), "its landing marker shows to us (counterplay)")
	_check(r.showing() and not r.is_visible_in_tree(), "but its channel stays hidden in the fog")
	red.take_damage(1.0, me)
	await _wait(0.6)
	_check(_markers().is_empty(), "canceled, the marker goes")


func _test_transit() -> void:
	print("\n== Relay Transit")
	Game.match_time = 400.0
	me.set_spells(Spells.from_ids(["relay_transit", "revive"]))
	_place(me, me.spawn_point + Vector3(0, 0, 0))
	await _frames(2)
	var tower = SpellRunner.transit_destination(me, Game.lanes[1].point_at(Game.lanes[1].length() * 0.5))
	var r: RecallFx = me.get_node("RecallFx")
	_events.clear()
	_heard.clear()
	var before := _made.size()
	_check(me.use_spell(0, tower.global_position), "Relay Transit starts")
	await _frames(3)
	var ev := _event("teleport_start", me)
	_check(ev.get("tk") == "transit" and r.kind == "transit" and r.showing(), "it channels with the teleport animation")
	_check(r._pad.get_shader_parameter("pattern") == AbilityFx.GROUNDS["sigil"], "on a sigil relay pad")
	var ms := _markers()
	_check(ms.size() == 1 and Game.flat_dist(ms[0].global_position, tower.global_position) < 4.0, "a marker shows beside the tower")
	_check(_heard.has("teleport_lock"), "the landing locks on with a sound")
	await _wait(Spells.by_id("relay_transit").delay + 0.4)
	_check(Game.flat_dist(me.global_position, tower.global_position) < 4.0, "the Voyager lands by the tower")
	var names := _names(before)
	_check(names.has("RecallDepart") and names.has("RecallArrive"), "departure and arrival flashes play (%s)" % [names])
	_check(_heard.has("recall_depart") and _heard.has("recall_done"), "with their sounds")
	await _wait(0.5)
	_check(_markers().is_empty() and not r.showing(), "everything clears after the landing")
	# An enemy transit into the fog shows no marker.
	red.set_spells(Spells.from_ids(["relay_transit", "revive"]))
	_place(me, Vector3(0, 0, 0))
	_place(red, red.spawn_point)
	var red_tower = SpellRunner.transit_destination(red, red.spawn_point)
	await _wait(0.5)
	var land := SpellRunner.arrival_spot(red, red_tower)
	var seen := RecallFx._seen_point(red, land)
	_check(red.use_spell(0, red_tower.global_position), "an enemy starts Relay Transit")
	await _frames(3)
	_check(not seen and _markers().is_empty(), "to a spot we can't see: no marker for us")
	red.take_damage(1.0, me)
	await _wait(0.4)


func _test_online() -> void:
	print("\n== Online")
	var server := DedicatedServer.new()
	me.set_meta("net_id", 7)
	red.set_meta("net_id", 8)
	_place(me, me.spawn_point)
	await _frames(2)
	var dest := _mid_dest()
	_events.clear()
	ts.drone_packs_spawned = 2
	ts.start_teleport(me, dest)
	await _frames(2)
	var ev := _event("teleport_start", me)
	server.world = Game.world
	server._new_fx_events = [ev]
	var out: Array = server._collect_effects()
	_check(out.size() == 1 and out[0].get("all", false), "a base teleport goes to both teams")
	me.cancel_recall()
	var tev := FxDirector.describe("teleport_start", red, red.global_position,
		{"kind": "transit", "dur": 4.0, "point": Vector3(5, 0, 6)})
	server._new_fx_events = [tev]
	out = server._collect_effects()
	_check(out.size() == 1 and not out[0].get("all", false) and is_equal_approx(out[0].get("x2", 0.0), 5.0),
		"a transit goes to whoever sees the Voyager or its landing")
	server.free()
	var ids := {red: 8}
	var msg := FxDirector.encode(tev, func(x): return ids.get(x, 0))
	var back := FxDirector.decode(msg, func(i: int): return red if i == 8 else null)
	_check(back == tev and back.tk == "transit" and back.dur == 4.0, "the event survives the trip (%s)" % back.get("tk"))
	# Drawn on a client: the champion's RecallFx counts the channel itself.
	var r: RecallFx = red.get_node("RecallFx")
	r.online = true
	# Red stands in blue's fountain here: switch the fountain turrets off so
	# their shots don't cancel the channel being drawn.
	for u in Game.units:
		if is_instance_valid(u) and u is FountainTurret:
			u.process_mode = Node.PROCESS_MODE_DISABLED
	_place(red, me.global_position + Vector3(3, 0, 0))
	await _wait(0.4)
	var bev := FxDirector.describe("teleport_start", red, red.global_position,
		{"kind": "base", "dur": 3.0, "point": Vector3(5, 0, 6)})
	_heard.clear()
	var original_vision = Game.vision
	var client := ClientVision.new()
	Game.vision = client
	FxDirector.play(FxDirector.decode(FxDirector.encode(bev, func(x): return ids.get(x, 0)), func(i: int): return red if i == 8 else null))
	Game.vision = original_vision
	await _wait(1.0)
	_check(r.teleporting() and r.progress() > 0.25 and _markers().size() == 1, "a client draws the channel and the marker (%.2f)" % r.progress())
	_check(_heard.has("teleport_lock") and _heard.has("recall_start"), "and plays their sounds itself (%s)" % [_heard])
	FxDirector.play(FxDirector.decode(FxDirector.encode(FxDirector.describe("teleport_cancel", red, red.global_position, {"kind": "base"}),
		func(x): return ids.get(x, 0)), func(i: int): return red if i == 8 else null))
	await _wait(0.6)
	_check(not r.teleporting() and _markers().is_empty(), "the cancel event clears them")
	r.online = false
	_heard.clear()
	Game.vision = client
	FxDirector.play(FxDirector.decode(FxDirector.encode(bev, func(x): return ids.get(x, 0)), func(_i): return null))
	Game.vision = original_vision
	client.free()
	_check(_heard.has("teleport_lock") and not _heard.has("recall_start"), "an unknown caster plays only the public landing lock")
