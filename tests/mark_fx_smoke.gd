extends Node
## Headless test for the marks, stacks and signs on units (visuals/mark_fx.gd,
## visuals/sign_rack.gd). Run:
##   godot --headless --path . res://tests/mark_fx_smoke.tscn
## 1. Every piece and picture the tables name builds, and every mark has a case here.
## 2. Each mark, set up in the simulation, shows on the unit with its count,
##    and goes when it ends.
## 3. The server's word on it draws the same on a client's puppet.
## 4. Big bodies, freed owners and spent sets.
## 5. Fog: a team gets no marks of a unit it can't see, and not who put a
##    mark there when it can't see them.
## 6. Statuses with a reach draw it as a thin line at that distance.
## 7. Ten Voyagers covered in marks stay cheap.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _foe: Champion
var _me: Champion
var _extra: Array = []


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


## Long enough for StatusFx to look at the marks again.
func _look() -> void:
	await get_tree().create_timer(StatusFx.MARK_INTERVAL * 2.0).timeout
	await _frames()


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


## A Voyager standing still beside `_me`, outside the match's own rules.
func _voyager(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	Game.world.add_child(c)
	_put(c, _me.global_position + Vector3(2.0 + _extra.size() * 0.1, 0, 2.0))
	c.set_process(false)
	c.set_meta("net_id", 9000 + _extra.size())
	_extra.append(c)
	return c


func _item(c: Champion, id: String) -> ItemData:
	var it: ItemData = load("res://data/items/%s.tres" % id)
	c.inventory.slots[0] = it
	return it


## Puts mark `kind` on a Voyager and returns [that Voyager, the count to see].
func _make(kind: String) -> Array:
	var now := Game.match_time
	var far := now + 60.0
	match kind:
		"bite", "night":
			var src := _voyager("sharkbite" if kind == "bite" else "sable", Game.TEAM_BLUE)
			StackMarks.add(src, _foe, 2, 3, 60.0)
			return [_foe, 2]
		"flock":
			_foe.flock_by = _voyager("corvid", Game.TEAM_BLUE)
			_foe.flock_stacks = 2
			_foe.flock_time = 60.0
			return [_foe, 2]
		"shred":
			_foe.apply_shred(0.05, 3, 4, 60.0)
			return [_foe, 3]
		"driven", "magnetized":
			var src := _voyager("rivet" if kind == "driven" else "coil", Game.TEAM_BLUE)
			var n := 2 if kind == "driven" else 1
			src.kit.set_marks(_foe, kind, n, 3 if kind == "driven" else 1, 60.0)
			return [_foe, n]
		"split":
			var it := _item(_me, "hullbreaker_lance")
			_foe.add_timed_stats(ItemPassivesA.SPLIT, {"armor": -2.0 * it.param("armor", 0.0)}, 60.0)
			return [_foe, 2]
		"fault":
			_item(_me, "fracture_emitter")
			_me.inventory.passives_b._fault_hits[_foe.get_instance_id()] = [now - 90.0, now]
			return [_foe, 1]
		"cold":
			_voyager("rime", _me.team).kit.chill(_foe, 1)
			return [_foe, 1]
		"static":
			_voyager("ion", _me.team).kit.charge(_foe, 3)
			return [_foe, 3]
		"spark":
			var ion := _voyager("ion", _me.team)
			ion.kit.give_spark(_foe, ion.abilities.W)
			return [_foe, 1]
		"overlay":
			_foe.set_meta("target_overlay", {_me.get_instance_id(): {"team": _me.team, "end_time": far, "amp": 0.1}})
			return [_foe, 1]
		"dead_air":
			_foe.signal_marks[_me.get_instance_id()] = far
			return [_foe, 1]
		"breakout":
			_me.stow_mark_target = _foe
			_me.stow_mark_until = far
			return [_foe, 1]
		"censer":
			_foe.censer_by = _me
			_foe.censer_until = far
			return [_foe, 1]
		"less_k_res":
			_foe.add_timed_stats("test", {"armor": -10.0}, 60.0)
			return [_foe, 1]
		"less_e_res":
			_foe.add_timed_stats("test", {"energy_resist": -10.0}, 60.0)
			return [_foe, 1]
		"slow_hands":
			_foe.add_timed_stats("test", {"attack_speed_pct": -0.2}, 60.0)
			return [_foe, 1]
		"bond":
			_foe.add_timed_stats("item_bond", {"armor": 5.0}, 60.0)
			return [_foe, 1]
		"conduit":
			_foe.conduit_until = far
			return [_foe, 3]
		"primed":
			_item(_foe, "riot_gauntlet")
			_foe.inventory.passives_c.primed["riot_control"] = far
			return [_foe, 3]
		"spin_up":
			_item(_foe, "spin_up_barrel")
			_foe.inventory._spin_stacks = 4
			_foe.inventory._spin_until = far
			return [_foe, 4]
		"marples":
			_item(_foe, "mask_of_marples")
			_foe.inventory.resist_stacks = 3
			_foe.add_timed_stats(Inventory.STACKING_RESIST_KEY, {"armor": 18.0}, 60.0)
			return [_foe, 3]
		"ravenous":
			var it := _item(_foe, "ravager_gauntlet")
			_foe.add_timed_stats("item_ravenous", {"attack_damage": 2.0 * it.param("attack_damage", 0.0)}, 60.0)
			return [_foe, 2]
	# The rest are a Voyager's own passive.
	var id: String = {"glove": "astronaut", "samples": "astronaut", "high_orbit": "drogue"}.get(kind, kind)
	var c := _voyager(id, Game.TEAM_RED)
	match kind:
		"glove":
			c.passive_cooldown_left = 0.0
			return [c, 3]
		"samples":
			c.sample_rush_stacks = 2
			c.sample_rush_left = 60.0
			return [c, 2]
		"high_orbit":
			c.drogue_combat_at = -1000.0
			return [c, 1]
		"coil", "magnetar", "truss", "salvor":
			c.passive_stacks = 2
			c.passive_stack_left = 60.0
			return [c, 2]
		"coupler":
			c.way_time = c.data.passive.ram_ready_time
			return [c, 3]
		"strafe":
			c.last_attack_at = now
			c.strafe_tally = 30
			return [c, 3]
	c.attack_counter = 1
	return [c, 1]


func _clear(u: Champion) -> void:
	if u.has_meta(VoyagerKit.MARKS):
		u.remove_meta(VoyagerKit.MARKS)
	u.remove_meta(StackMarks.META)
	u.remove_meta("target_overlay")
	u.remove_meta(VoyagerKit.MARKS)
	u.marks_time = 0.0
	u.flock_stacks = 0
	u.flock_by = null
	u.shred_time = 0.0
	u.shred_stacks = 0
	u.signal_marks.clear()
	u.censer_until = 0.0
	u.conduit_until = 0.0
	u.timed_stats.clear()
	u.passive_stacks = 0
	u.way_time = 0.0
	u.attack_counter = 0
	u.strafe_tally = 0
	u.sample_rush_stacks = 0
	u.stow_mark_target = null
	u.inventory.slots[0] = null
	u.inventory.passives_b._fault_hits.clear()
	u.inventory.passives_c.primed.clear()
	if u.data.passive.trigger == "charged_attack":
		u.passive_cooldown_left = 60.0
	if FxCatalog.champion_id(u) == "drogue":
		u.drogue_combat_at = Game.match_time


## How many of `kind` StatusFx `fx` shows, as pieces or a sign.
func _seen(fx: StatusFx, kind: String) -> int:
	if MarkFx.KINDS[kind].has("sign"):
		var rack: SignRack = fx.get_node_or_null("SignRack")
		return 1 if rack != null and kind in rack.up() else 0
	var marks: MarkFx = fx.get_node_or_null("MarkFx")
	return marks._sets[kind].count if marks != null and marks._sets.has(kind) else 0


func _run() -> void:
	print("== Pieces")
	var pictures := {}
	for kind in MarkFx.KINDS:
		var k: Dictionary = MarkFx.KINDS[kind]
		pictures[k.get("sign", k.get("own", "tooth"))] = true
	for id in StatusFx.SIGNS:
		pictures[StatusFx.SIGNS[id][0]] = true
		_check(id in StatusFx.IDS and StatusFx.COLORS.has(id), "the sign for %s is a status with a color" % id)
	for id in pictures:
		_check(MarkMesh.of(id).get_surface_count() > 0, "the %s piece builds" % id)

	Game.picked_champion = load("res://data/keel.tres")
	Game.picked_team_size = 5
	AbilityFx.force = true
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 600:
		await get_tree().process_frame
		if Game.player != null and Game.vision is Vision:
			break
	for kind in ["BotAI", "JungleAI"]:
		for b in get_tree().root.find_children("*", kind, true, false):
			b.queue_free()
	await _frames()
	_me = Game.player
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u != _me:
			_put(u, Vector3(-200, 0, -200) if u.team == Game.TEAM_BLUE else Vector3(200, 0, 200))
	_put(_me, Vector3(0, 0, 30))
	_me.set_meta("net_id", 8999)
	_foe = _voyager("rime", Game.TEAM_RED)
	Game.vision.rebuild()

	print("\n== Every mark, here and on a client")
	var server := DedicatedServer.new()
	var client := ClientWorld.new()
	var puppet := _voyager("rime", Game.TEAM_RED)
	puppet.puppet = true
	for kind in MarkFx.KINDS:
		var made := _make(kind)
		var u: Champion = made[0]
		var fx: StatusFx = u.get_node_or_null("StatusFx")
		if fx == null:
			FxDirector.dress_unit(u)
			fx = u.get_node("StatusFx")
		await _look()
		_check(_seen(fx, kind) == made[1], "%s shows %d on the unit (%d)" % [kind, made[1], _seen(fx, kind)])
		Game.vision.rebuild()
		server._marks_by_team.clear()
		var sent: Dictionary = bytes_to_var(var_to_bytes(server._mark_state(Game.TEAM_BLUE)))
		client._units = {u.get_meta("net_id"): puppet, _me.get_meta("net_id"): _me}
		client._apply_marks(sent)
		var got := MarkFx.shown(puppet).filter(func(r: Array) -> bool: return r[0] == kind)
		_check(got.size() == 1 and got[0][1] == made[1], "%s reaches a client with its count (%s)" % [kind, got])
		_clear(u)
		_clear(_me)
		await _look()
		_check(_seen(fx, kind) == 0, "%s goes when it ends" % kind)
		client._apply_marks({})
		_check(MarkFx.shown(puppet).is_empty(), "%s goes on the client too" % kind)

	print("\n== Odd units")
	_clear(_foe)
	var big: StatusFx = _foe.get_node("StatusFx")
	var body := _foe.radius
	var corvid := _voyager("corvid", Game.TEAM_BLUE)
	_foe.radius = 2.5
	_foe.flock_by = corvid
	_foe.flock_stacks = 3
	_foe.flock_time = 60.0
	await _look()
	var flock: Node3D = big.get_node("MarkFx").get_node("flock")
	_check(flock._radius > 2.5, "the drones circle outside a big body (%.2f)" % flock._radius)
	corvid.free()
	_extra.erase(corvid)
	var rows := MarkFx.rows(_foe)
	_check(rows.size() == 1 and rows[0][4] == null, "a mark outlives the Voyager who left it, without naming it")
	_foe.flock_time = 0.0
	_check(MarkFx.rows(_foe).is_empty(), "a mark out of time is no mark")
	_foe.radius = body
	_clear(_foe)
	var sable := _voyager("sable", Game.TEAM_BLUE)
	StackMarks.add(sable, _foe, 3, 3, 60.0)
	await get_tree().create_timer(0.6).timeout
	var night: Node3D = big.get_node("MarkFx").get_node("night")
	_check(night._glow.emitting, "a full set gives off sparks")
	_clear(_foe)
	await get_tree().create_timer(1.0).timeout
	_check(not night._glow.emitting, "and stops when it is spent")

	print("\n== Fog")
	_clear(_foe)
	var hush := _voyager("hush", Game.TEAM_BLUE)
	StackMarks.add(hush, _foe, 1, 3, 60.0)
	_put(_foe, _me.global_position + Vector3(_me.sight_radius + 40.0, 0, 0))
	for c in _extra:
		if c != _foe and c.team == Game.TEAM_BLUE:
			_put(c, Vector3(-200, 0, -200))
	Game.vision.rebuild()
	await _frames(3)
	Game.vision.rebuild()
	server._marks_by_team.clear()
	_check(not Game.can_see(Game.TEAM_BLUE, _foe), "the red Voyager is hidden from blue")
	_check(not server._mark_state(Game.TEAM_BLUE).has(_foe.get_meta("net_id")), "blue gets none of its marks")
	var own: Array = server._mark_state(Game.TEAM_RED).get(_foe.get_meta("net_id"), [])
	_check(own.size() == 1 and own[0][4] == 0, "red gets them, without who put them there (%s)" % [own])
	var all: Array = server._mark_state(-1).get(_foe.get_meta("net_id"), [])
	_check(all.size() == 1 and all[0][4] == hush.get_meta("net_id"), "spectators get both")
	server.free()
	client.free()

	print("\n== Reach rings")
	var chorus := _voyager("chorus", Game.TEAM_RED)
	var perihelion := _voyager("perihelion", Game.TEAM_RED)
	FxDirector.dress_unit(chorus)
	FxDirector.dress_unit(perihelion)
	var radii := {"broadcasting": 10.0, "dissonant": chorus.data.passive.alternate_radius,
			"drop_marked": 1.6, "flaring": perihelion.abilities.W.radius}
	for id in radii:
		if not id in StatusFx.IDS:
			_check(false, "%s is a status" % id)
			continue
		var owner_unit: Champion = {"dissonant": chorus, "flaring": perihelion}.get(id, _foe)
		var fx: StatusFx = owner_unit.get_node("StatusFx")
		var n: Node3D = fx._build(id)
		var ring: Node3D = n.get_node_or_null("ReachRing")
		_check(ring != null, "%s draws its reach as a line" % id)
		if ring != null:
			var box: AABB = ring.get_child(0).mesh.get_aabb()
			var want: float = radii[id]
			_check(absf(box.end.x - 0.13 - want) < 0.05, "%s is %.1f m wide each way" % [id, want])
		n.free()

	print("\n== Cost")
	var ten := []
	for i in 10:
		var c := _voyager("coil", Game.TEAM_RED)
		FxDirector.dress_unit(c)
		StackMarks.add(hush, c, 2, 3, 60.0)
		c.apply_shred(0.05, 3, 4, 60.0)
		c.passive_stacks = 4
		c.passive_stack_left = 60.0
		c.silence_time = 60.0
		c.mark_time = 60.0
		c.haste_time = 60.0
		c.conduit_until = Game.match_time + 60.0
		ten.append(c.get_node("StatusFx"))
	await _frames(30)
	var parts := []
	for fx: StatusFx in ten:
		parts.append(fx)
		parts.append(fx.get_node("SignRack"))
		parts.append_array(fx.get_node("MarkFx").get_children())
	var from := Time.get_ticks_usec()
	for i in 200:
		for n: Node in parts:
			n._process(0.016)
	var ms := (Time.get_ticks_usec() - from) / 200000.0
	# Generous: a shared test machine is several times slower than a player's.
	_check(ms < 4.0, "ten Voyagers covered in marks take %.2f ms a frame" % ms)
