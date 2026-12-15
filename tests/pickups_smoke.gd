extends Node
## Headless test for the pickup, ram, anchor and sight systems behind
## Capcom, Accretor and . Run from the project folder:
##   godot --headless --path . res://tests/pickups_smoke.tscn
## 1. Capcom's Drop Crate falls, then lands: an ally who walks over it is
##    healed, an enemy can't open it, Manifest cycles Heal, Shield, Speed,
##    the next crate reaches the player's client state, and an unopened
##    crate disappears when its time runs out. Resupply drops all three.
## 2. Ground Track gives Capcom and nearby allies extra sight for a while.
## 3. Accretor's Accrete: an enemy ability hitting Accretor's team near it
##    knocks debris loose (an ally's hit doesn't), which only
##    Accretor can take; it becomes a shield and a stack. Gather drags
##    debris in, hurting an enemy on the way.
## 4. Q.U.I.N.N.'s Ram damages and knocks an enemy off the path; Drill Anchor
##    roots enemies around it and Q.U.I.N.N., with a damage cut; Treads builds
##    resists while moving and fades when stopped.
## 5. Online: a pickup is sent to clients ("pick"), the client builds a
##    visual copy under the same id, and the "pickup" take event (encoded
##    and decoded) removes it.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var capcom
var accretor
var rover
var bloom


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(120.0).timeout.connect(func() -> void:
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
	u.dashing = false
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.root_until = 0.0
	u.hp = u.max_hp
	u.shield = 0.0


func _ready_all(c) -> void:
	c.mana = c.max_mana
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0


func _clear_pickups() -> void:
	for k in Pickup.live.values():
		if is_instance_valid(k):
			k.free()
	Pickup.live.clear()


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var cap_data: ChampionData = load("res://data/capcom.tres")
	setup.blue_team = [cap_data, load("res://data/accretor.tres")]
	setup.red_team = [load("res://data/rover.tres"), load("res://data/bloom.tres")]
	Game.picked_champion = cap_data
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	capcom = _champ(Game.TEAM_BLUE, "capcom.tres")
	accretor = _champ(Game.TEAM_BLUE, "accretor.tres")
	rover = _champ(Game.TEAM_RED, "rover.tres")
	bloom = _champ(Game.TEAM_RED, "bloom.tres")
	_check(capcom != null and accretor != null and rover != null and bloom != null, "Voyagers spawned")
	if capcom == null or accretor == null or rover == null or bloom == null:
		return
	for c in [capcom, accretor, rover, bloom]:
		while c.level < 18:
			c.gain_xp(c.xp_to_next())
		c.skill_points = 20
		for k in c.ability_order:
			while c.order_level_ability(k):
				pass
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	await _frames()
	await _crates()
	await _sight()
	await _debris()
	await _ram_and_anchor()
	await _treads()
	await _online()


# ---------------------------------------------------------------- crates

func _crates() -> void:
	print("\n== Capcom's crates")
	_clear_pickups()
	_place(capcom, Vector3(-10, 0, 0))
	_place(accretor, Vector3(-10, 0, 8))
	_place(rover, Vector3(-2, 0, 8))
	_place(bloom, Vector3(6, 0, 8))
	_ready_all(capcom)
	capcom.supply_next = 0
	var spot := Vector3(-6, 0, 0)
	_check(capcom.cast("Q", spot), "Drop Crate casts")
	await _frames(2)
	var crates := Pickup.near(spot, 2.0, ["crate_heal"])
	_check(crates.size() == 1, "a Heal crate is on its way to the spot")
	_check(capcom.supply_next == 1, "Manifest moves on to Shield")
	_check(DedicatedServer.new()._private_state(capcom).get("crate", -1) == 1, "the next crate reaches Capcom's client state")
	if crates.is_empty():
		return
	var k: Pickup = crates[0]
	_check(not k.is_landed(), "it is still falling right after the cast")
	# An enemy standing on it can't open it.
	_place(rover, k.global_position)
	await _wait(1.0)
	_check(k.is_landed() and is_instance_valid(k) and not k._taken, "it lands, and the enemy on it can't open it")
	_place(rover, Vector3(-2, 0, 8))
	accretor.hp = accretor.max_hp * 0.4
	var hp_before: float = accretor.hp
	accretor.global_position = k.global_position
	accretor._last_pos = k.global_position
	await _wait(0.3)
	_check(accretor.hp > hp_before + 40.0, "an ally walking over it is healed (%.0f -> %.0f)" % [hp_before, accretor.hp])
	_check(Pickup.near(spot, 2.0, ["crate_heal"]).is_empty(), "and the crate is gone")
	# The next one is a Shield crate; let it run out.
	_ready_all(capcom)
	capcom.cast("Q", Vector3(-6, 0, -3))
	await _frames(2)
	var sh := Pickup.near(Vector3(-6, 0, -3), 2.0, ["crate_shield"])
	_check(sh.size() == 1 and capcom.supply_next == 2, "the second drop is a Shield crate, then Speed is next")
	if sh.size() == 1:
		sh[0].duration = 0.2
		await _wait(1.3)
		_check(not is_instance_valid(sh[0]), "an unopened crate disappears when its time runs out")
	# Resupply: all three at once.
	_clear_pickups()
	_ready_all(capcom)
	_place(accretor, Vector3(-10, 0, 8))
	_check(capcom.cast("R", capcom.global_position), "Resupply casts")
	await _frames(2)
	var all := Pickup.near(capcom.global_position, 5.0, ["crate_heal", "crate_shield", "crate_speed"])
	var kinds := {}
	for c in all:
		kinds[c.kind] = c.power
	_check(kinds.size() == 3, "Resupply drops all three kinds (%s)" % str(kinds.keys()))
	_check(kinds.values().all(func(pw): return pw > 1.5), "at boosted strength")
	_clear_pickups()


# ---------------------------------------------------------------- sight

func _sight() -> void:
	print("\n== Ground Track")
	_place(capcom, Vector3(-10, 0, 0))
	_place(accretor, Vector3(-10, 0, 3))
	_ready_all(capcom)
	var base_c: float = capcom.effective_sight()
	var base_a: float = accretor.effective_sight()
	_check(capcom.cast("E", capcom.global_position), "Ground Track casts")
	await _frames(2)
	_check(capcom.effective_sight() > base_c + 2.0 and accretor.effective_sight() > base_a + 2.0,
		"Capcom and a nearby ally see farther (%.1f -> %.1f)" % [base_c, capcom.effective_sight()])
	capcom.sight_bonus_until = Game.match_time
	accretor.sight_bonus_until = Game.match_time
	await _frames(2)
	_check(is_equal_approx(capcom.effective_sight(), base_c), "and it wears off")


# ---------------------------------------------------------------- debris

func _debris() -> void:
	print("\n== Accretor's debris")
	_clear_pickups()
	_place(accretor, Vector3(-10, 0, 0))
	_place(capcom, Vector3(-9, 0, 2))
	_place(rover, Vector3(-6, 0, 0))
	_place(bloom, Vector3(6, 0, 8))
	accretor._debris_ready_at = 0.0
	accretor.passive_stacks = 0
	AbilityRunner.accrete_from_hit(bloom, rover)
	await _frames(2)
	_check(Pickup.owned_by(accretor, ["debris"]).is_empty(), "an ally hitting an enemy drops nothing")
	AbilityRunner.accrete_from_hit(rover, capcom)
	await _frames(2)
	var mine := Pickup.owned_by(accretor, ["debris"])
	_check(mine.size() == 1, "an enemy ability hitting an ally near Accretor knocks debris loose")
	if mine.is_empty():
		return
	var d: Pickup = mine[0]
	_check(not d.can_take(capcom) and not d.can_take(rover) and d.can_take(accretor), "only Accretor can take it")
	await _wait(0.4)
	accretor.global_position = d.global_position
	accretor._last_pos = d.global_position
	await _wait(0.3)
	_check(accretor.shield > 0.0 and accretor.passive_stacks == 1, "collecting it gives a shield and a stack (%.0f)" % accretor.shield)
	# Gather: drag a fresh piece through .
	_place(accretor, Vector3(-10, 0, 0))
	accretor.shield = 0.0
	accretor.passive_stacks = 0
	accretor._debris_ready_at = 0.0
	accretor.drop_debris(Vector3(-4, 0, 0))
	await _wait(0.4)
	mine = Pickup.owned_by(accretor, ["debris"])
	if mine.is_empty():
		_check(false, "a second piece of debris dropped")
		return
	var far: Pickup = mine[0]
	var mid: Vector3 = (far.global_position + accretor.global_position) * 0.5
	_place(rover, mid)
	var rover_hp: float = rover.hp
	_ready_all(accretor)
	_check(accretor.cast("Q", far.global_position), "Gather casts with debris in range")
	await _wait(1.2)
	_check(not is_instance_valid(far), "the debris comes back to Accretor")
	_check(rover.hp < rover_hp, "and hits the enemy in the way (%.0f -> %.0f)" % [rover_hp, rover.hp])
	_check(accretor.passive_stacks >= 1, "Accretor collects it on arrival")
	_clear_pickups()
	accretor._debris_ready_at = 0.0
	_ready_all(accretor)
	_check(not accretor.cast("Q", Vector3(-4, 0, 0)), "Gather refuses with no debris around")


# ---------------------------------------------------------------- Q.U.I.N.N.

func _ram_and_anchor() -> void:
	print("\n== Q.U.I.N.N.'s Ram and Drill Anchor")
	_place(rover, Vector3(-4, 0, 0))
	_place(capcom, Vector3(-1.5, 0, 0.4))
	_place(accretor, Vector3(-12, 0, 8))
	_ready_all(rover)
	var hp0: float = capcom.hp
	_check(rover.cast("Q", Vector3(4, 0, 0)), "Ram casts")
	await _wait(0.8)
	_check(capcom.hp < hp0, "Ram damages the enemy in its path (%.0f -> %.0f)" % [hp0, capcom.hp])
	_check(absf(capcom.global_position.z) > 1.2, "and knocks it off to the side (z %.2f)" % capcom.global_position.z)
	_place(rover, Vector3(-4, 0, 0))
	_place(capcom, Vector3(-2, 0, 0))
	_place(accretor, Vector3(-4, 0, 2))
	_ready_all(rover)
	_check(rover.cast("R", rover.global_position), "Drill Anchor casts")
	await _wait(0.7)
	_check(capcom.is_rooted() and accretor.is_rooted(), "enemies around Q.U.I.N.N. are rooted after the drill lands")
	_check(rover.is_rooted() and rover.damage_cut > 0.2 and rover.damage_cut_time > 0.0, "Q.U.I.N.N. anchors itself and takes less damage")


func _treads() -> void:
	print("\n== Q.U.I.N.N.'s Treads")
	_place(rover, Vector3(-10, 0, -6))
	rover.treads = 0.0
	var base: float = rover.bonus_resist()
	rover.order_move(Vector3(10, 0, -6))
	await _wait(1.4)
	_check(rover.treads > 0.9 and rover.bonus_resist() > base + 20.0, "moving builds Treads (%.2f, +%.0f resists)" % [rover.treads, rover.bonus_resist() - base])
	rover.stop()
	await _wait(1.4)
	_check(rover.treads < 0.1, "standing still lets it fade (%.2f)" % rover.treads)


# ---------------------------------------------------------------- online

func _online() -> void:
	print("\n== Online")
	_clear_pickups()
	_place(capcom, Vector3(-10, 0, 0))
	_ready_all(capcom)
	capcom.supply_next = 1
	capcom.cast("Q", Vector3(-6, 0, 0))
	await _frames(2)
	var crates := Pickup.near(Vector3(-6, 0, 0), 2.0, ["crate_shield"])
	if crates.is_empty():
		_check(false, "a crate to send")
		return
	var k: Pickup = crates[0]
	var server := DedicatedServer.new()
	capcom.set_meta("net_id", 11)
	server._new_effects.append(k)
	var fx := server._collect_effects()
	var found := fx.filter(func(e): return e.fx.get("k", "") == "pick")
	_check(found.size() == 1 and int(found[0].fx.id) == k.pid and found[0].fx.kind == "crate_shield", "the crate is sent to clients with its id and kind")
	server.free()
	if found.is_empty():
		return
	# ClientWorld resets the match when it enters the tree, so it stays out
	# of it here: the copy it builds moves into the world to come alive.
	var cw: ClientWorld = ClientWorld.new()
	cw._units = {11: capcom}
	cw._on_effects([found[0].fx])
	for n in cw.get_children():
		if n is Pickup:
			cw.remove_child(n)
			Game.world.add_child(n)
	await _frames(1)
	var copy = Pickup.live.get(-k.pid)
	_check(copy != null and copy.visual_only and copy.kind == "crate_shield" and copy.dropper == capcom, "the client builds a visual copy under the same id")
	var ids := {accretor: 12}
	var ev := FxDirector.describe("pickup", accretor, k.global_position, {"pid": k.pid, "act": "take", "pk": k.kind, "fx_key": k.fx_style})
	var back := FxDirector.decode(FxDirector.encode(ev, func(x): return ids.get(x, 0)), func(i: int): return accretor if i == 12 else null)
	_check(int(back.get("pid", 0)) == k.pid and back.get("act", "") == "take", "the take event reaches clients intact")
	Pickup.on_event(back)
	await _frames(2)
	_check(not is_instance_valid(copy), "and removes the client's copy")
	_check(is_instance_valid(k), "without touching the server's own crate")
	cw.free()
	_clear_pickups()
