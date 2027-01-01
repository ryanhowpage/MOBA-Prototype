class_name KitCase
extends Node3D
## What the kit tests share: one Voyager under test in the middle, an ally and
## an enemy, and time that runs by hand. A test extends this, sets `id`, and
## puts its checks in tests().

const STEP := 1.0 / 60.0
const FAR := Vector3(0, 0, 40)

var id := ""
var failures := 0
var c: Champion
var ally: Champion
var foe: Champion
var foe2: Champion
## Every moment() the kit reported since the last fresh(), by name.
var moments := []


func tests() -> void:
	pass


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, by := 0.6) -> bool:
	return absf(a - b) <= by


func voyager(who: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % who), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50)
	u.set_process(false)
	u.set_physics_process(false)
	put(u, at)
	return u


## Fresh and unhurt at `at`, with nothing on it.
func put(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	u.cleanse(0.0)
	u.targetable = true
	u.safe_until = 0.0
	u.silence_time = 0.0
	u.stun_time = 0.0
	u.damage_cut_time = 0.0
	u.passive_damage_cut = 0.0
	u.shield = 0.0
	u.haste_time = 0.0
	u.sight_cap_time = 0.0
	u.cloud_exposed_until = 0.0
	u.empower_time = 0.0
	u.last_hit_by = null
	u.dashing = false
	u.knocked = false
	u.max_hp = 4000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.max_mana = 5000.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	u._recast_until.clear()
	u._attack_cooldown = 0.0
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	u.stop()


func fresh(a := FAR, f := -FAR, f2 := -FAR * 1.5) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for n in get_children():
		if n is Node3D and not n is Champion:
			n.free()
	put(c, Vector3.ZERO)
	put(ally, a)
	put(foe, f)
	put(foe2, f2)
	moments.clear()


func talent(tier: int, pick: int) -> void:
	c.level = 25
	c.talent_picks.clear()
	if tier > 0:
		c.talent_picks[tier] = pick
	for k in c.ability_order:
		c._refresh_ability(k)


func ranks(n: int) -> void:
	for k in c.ability_order:
		c.ranks[k] = mini(n, 3 if k == "R" else 4)
		c._refresh_ability(k)


func run(seconds: float, step := STEP) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += step
		for u in Game.units.duplicate():
			if is_instance_valid(u) and not u.is_queued_for_deletion():
				u._simulate(step)
		for n in get_children():
			if n is Node3D and not n is Unit and n.has_method("_process") and not n.is_queued_for_deletion():
				n._process(step)
		t += step


## Runs until `done` answers true. False when it never did.
func until(done: Callable, seconds := 3.0) -> bool:
	var t := 0.0
	while t < seconds:
		if done.call():
			return true
		run(STEP)
		t += STEP
	return done.call()


## `by` attacks `t` once, and it lands.
func strike(by: Champion, t) -> void:
	by._attack_cooldown = 0.0
	by._release_attack(t)
	for i in 90:
		run(STEP)
		if not get_children().any(func(n): return n is Projectile and not n.is_queued_for_deletion()):
			return


func id_of(u) -> int:
	return u.get_instance_id() if u != null and is_instance_valid(u) else 0


func unit_of(n: int):
	return instance_from_id(n) if n != 0 else null


func bot() -> BotAI:
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_process(false)
	ai.set_physics_process(false)
	return ai


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	Game.fx.connect(func(kind, _unit, _pos, info):
		if kind == "kit":
			moments.append(info.name))
	c = voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("rivet", Game.TEAM_BLUE, FAR)
	foe = voyager("glass", Game.TEAM_RED, -FAR)
	foe2 = voyager("corona", Game.TEAM_RED, -FAR * 1.5)
	for u in [c, ally, foe, foe2]:
		u.skill_points = 0
	ranks(1)
	tests()
	print("%s smoke: %d failures" % [id.capitalize(), failures])
	get_tree().quit(int(failures > 0))
