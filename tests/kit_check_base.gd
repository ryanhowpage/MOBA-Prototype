extends Node3D
## What the kit tests share (accretor, rivet, coil, comet, spall and glass
## _smoke): three Voyagers in an empty world, stepped by hand, and the checks
## every reworked kit needs. A test extends this file and calls start().

const STEP := 1.0 / 60.0
const FAR := Vector3(0, 0, 40)

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion
var foe2: Champion
var told := []


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, by := 0.6) -> bool:
	return absf(a - b) <= by


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50)
	u.set_physics_process(false)
	u.set_process(false)
	put(u, at)
	return u


func start(id: String) -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("oort", Game.TEAM_BLUE, FAR)
	foe = voyager("breach", Game.TEAM_RED, -FAR)
	foe2 = voyager("hush", Game.TEAM_RED, -FAR)
	Game.fx.connect(func(kind: String, _u, _pos, info: Dictionary) -> void:
		if kind == "kit":
			told.append(info.name))


## Fresh and unhurt at `at`, with nothing on it.
func put(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	u.cleanse(0.0)
	u.targetable = true
	u.dashing = false
	u.safe_until = 0.0
	u.stun_time = 0.0
	u.shield = 0.0
	u.haste_time = 0.0
	u.timed_stats.clear()
	u.resist_bonus_time = 0.0
	u.shred_time = 0.0
	u.shred_stacks = 0
	u.passive_stacks = 0
	u.passive_stack_left = 0.0
	u.passive_cooldown_left = 0.0
	u.attack_counter = 0
	u.bonus_next_attack = 0.0
	u.last_hit_by = null
	if u.has_meta(VoyagerKit.MARKS):
		u.remove_meta(VoyagerKit.MARKS)
	u.recalculate_stats()
	u.max_hp = 3000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	u._tick_charges()
	u.stop()


func fresh(f := Vector3(2, 0, 0), f2 := -FAR, a := FAR) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for id in Pickup.live.duplicate():
		if is_instance_valid(Pickup.live.get(id)):
			Pickup.live[id].free()
	for s in Skillshot.live.duplicate():
		s.free()
	put(c, Vector3.ZERO)
	put(ally, a)
	put(foe, f)
	put(foe2, f2)
	told.clear()


## Level 25 at full rank with talent `pick` of `tier` (0: none).
func talent(tier := 0, pick := 0) -> void:
	c.level = 25
	c.talent_picks.clear()
	if tier > 0:
		c.talent_picks[tier] = pick
	ranks(4)


func ranks(n: int) -> void:
	for k in c.ability_order:
		c.ranks[k] = mini(n, 3 if k == "R" else 4)
		c._refresh_ability(k)


func run(seconds: float, step := STEP) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		tick(step)
		t += step


func tick(step := STEP) -> void:
	Game.match_time += step
	for u in Game.units.duplicate():
		if is_instance_valid(u) and not u.is_queued_for_deletion():
			u._simulate(step)
	for n in get_children():
		if (n is Projectile or (n is AreaEffect or n is ConeEffect) and not n.visual_only) and not n.is_queued_for_deletion():
			n._process(step)
	for list in [KitZone.active.duplicate(), Skillshot.live.duplicate(), Pickup.live.values()]:
		for n in list:
			if is_instance_valid(n) and not n.is_queued_for_deletion() and not n.visual_only:
				n._process(step)


## One attack of `u` landing on `t` right now.
func swing(t, u := c) -> void:
	u.attack_target = t
	u._release_attack(t)
	u.attack_target = null


## A bot for `c` that looks at `enemy`. Free it afterwards.
func bot_for(enemy) -> BotAI:
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	ai.set_process(false)
	ai.enemy = enemy
	return ai


## Runs `each` on a client that was just told about c, ally and foe: their
## copies are units[1], units[2] and units[3].
func on_client(each: Callable) -> void:
	var server := DedicatedServer.new()
	var units := {}
	var n := 1
	for u in [c, ally, foe]:
		u.set_meta("net_id", n)
		n += 1
	n = 1
	for u in [c, ally, foe]:
		var copy := voyager(u.data.id(), u.team, u.global_position)
		copy.puppet = true
		copy.level = u.level
		units[n] = copy
		n += 1
	var client := ClientWorld.new()
	add_child(client)
	client.set_process(false)
	client._units = units
	client._apply_kits(bytes_to_var(var_to_bytes(server._kits_state(c.team))))
	each.call(units, server, client)
	client._apply_kits({})
	client.free()
	server.free()
	for u in units.values():
		u.free()


func finish(what: String) -> void:
	print("%s: %s" % [what, "all passed" if failures == 0 else "%d FAILED" % failures])
	get_tree().quit(1 if failures > 0 else 0)
