class_name KitBench
extends Node3D
## Shared bench for tests of one Voyager's kit file: the Voyager `c`, an ally
## and an enemy on a bare deck, stepped by hand. A test extends this and
## overrides tests(). See tests/bloom_smoke.gd.

const STEP := 1.0 / 60.0
const FAR := Vector3(0, 0, 40)

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion


## The Voyager's data name, and the test itself.
func subject() -> String:
	return ""


func tests() -> void:
	pass


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager(subject(), Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("rivet", Game.TEAM_BLUE, FAR)
	foe = voyager("glass", Game.TEAM_RED, -FAR)
	c.ability_power = 100.0
	ranks(1)
	fresh()
	test_text()
	tests()
	print("%s smoke: %d failures" % [subject().capitalize(), failures])
	get_tree().quit(int(failures > 0))


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, by := 0.6) -> bool:
	return absf(a - b) <= by


## A kit's texts name every number they have.
func test_text() -> void:
	check(c.kit != null, "its kit file is found")
	for a in c.data.abilities:
		var text := AbilityText.effect(a, 1)
		check(text != "" and not text.contains("{"), "%s: %s" % [a.display_name, text])


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50)
	u.set_physics_process(false)
	put(u, at)
	return u


## Unhurt at `at`, with nothing on it and everything ready.
func put(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	u.cleanse(0.0)
	u.stasis_time = 0.0
	u.targetable = true
	u.safe_until = 0.0
	u.damage_cut_time = 0.0
	u.shield = 0.0
	u._hastes.clear()
	u.haste_time = 0.0
	u.last_hit_by = null
	u.last_hit_at = -100.0
	u.max_hp = 2000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
		if u.abilities[k].charges > 1:
			u.charges[k] = u.abilities[k].charges
	u._recast_until.clear()
	u.assist_marks.clear()
	u.stop()


## Everything back to the start: the ally at `a`, the enemy at `f`, no zones, no
## shots, and no heals from a passive in the way of the numbers.
func fresh(a := FAR, f := -FAR) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for n in get_children():
		if n is Skillshot or n is Projectile:
			n.free()
	put(c, Vector3.ZERO)
	put(ally, a)
	put(foe, f)
	for u in Game.units:
		c._passive_heal_ready[u.get_instance_id()] = INF


func talent(tier: int, pick: int) -> void:
	c.level = 25 if tier > 0 else 1
	c.talent_picks.clear()
	if tier > 0:
		c.talent_picks[tier] = pick
	for k in c.ability_order:
		c._refresh_ability(k)


func ranks(n: int) -> void:
	for k in c.ability_order:
		c.ranks[k] = mini(n, 3 if k == "R" else 4)
		c._refresh_ability(k)


func run(seconds: float) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += STEP
		for u in Game.units.duplicate():
			if is_instance_valid(u) and not u.is_queued_for_deletion():
				u._simulate(STEP)
		for n in get_children():
			if (n is Skillshot or n is Projectile) and not n.is_queued_for_deletion():
				n._process(STEP)
		for z in KitZone.active.duplicate():
			if is_instance_valid(z) and not z.is_queued_for_deletion():
				z._process(STEP)
		t += STEP


## The living zones called `what`, the server's or the clients' copies.
func zones(what: String, copies := false) -> Array:
	return KitZone.active.filter(func(z): return z.kind == what and z.visual_only == copies and not z.is_queued_for_deletion())


## `amount` as `c` gives it to another Voyager.
func given(amount: float) -> float:
	return AbilityRunner.ally_amount(c, ally, amount)


## Walks `u` to `to` in a straight line at `speed` while everything runs.
func walk(u: Champion, to: Vector3, speed := 4.0) -> void:
	while Game.flat_dist(u.global_position, to) > 0.02:
		u.global_position = u.global_position.move_toward(to, speed * STEP)
		run(STEP)


## An enemy shot of `damage` from `from` along `way`.
func shoot(from: Vector3, way: Vector3, damage: float, by: Champion = null, reach := 12.0) -> Skillshot:
	var s := Skillshot.new()
	s.setup(by if by != null else foe, way.normalized(), damage, 20.0, reach, 0.6, null)
	add_child(s)
	s.global_position = from + Vector3(0, 1, 0)
	return s


# Clients: what the server would send, applied to copies in the same scene.

func id_of(u) -> int:
	return u.get_instance_id() if u != null and is_instance_valid(u) else 0


func unit_of(id: int):
	return instance_from_id(id) if id != 0 else null


## Sends what team `viewer` may know about the zones and builds the copies.
func send(viewer: int) -> Dictionary:
	var rows: Dictionary = bytes_to_var(var_to_bytes(KitZone.rows(viewer, id_of)))
	KitZone.apply_rows(rows, self, unit_of)
	return rows


func bot() -> BotAI:
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	return ai
