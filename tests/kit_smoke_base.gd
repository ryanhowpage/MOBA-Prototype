class_name KitSmokeBase
extends Node3D
## What the tests of Voyagers with a kit file share: an empty stage with one
## Voyager `c`, an ally and two enemies, stepped by hand. Extend it, call
## stage(id), then the tests, then done(). `c` stands at the origin.

const STEP := 1.0 / 60.0
const FAR := Vector3(0, 0, 40)
const PARKED := Vector3(0, 0, -40)

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion
var foe2: Champion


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


func stage(id: String) -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("rivet", Game.TEAM_BLUE, FAR)
	foe = voyager("glass", Game.TEAM_RED, PARKED)
	foe2 = voyager("glass", Game.TEAM_RED, PARKED)
	c.ability_power = 100.0
	ranks(1)


func done(what: String) -> void:
	print("%s smoke: %d failures" % [what, failures])
	get_tree().quit(int(failures > 0))


## Fresh and unhurt at `at`, with nothing on it.
func put(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	if u.carry != null:
		u.carry.finish("test")
	u.cleanse(0.0)
	u.cancel_dash()
	u.knocked = false
	u.targetable = true
	u.safe_until = 0.0
	u.silence_time = 0.0
	u.stun_time = 0.0
	u.airborne_until = 0.0
	u.slow_time = 0.0
	u.root_until = 0.0
	u.grounded_time = 0.0
	u.damage_cut_time = 0.0
	u.shield = 0.0
	u._hastes.clear()
	u.haste_time = 0.0
	u._refresh_haste()
	u.last_hit_by = null
	u.max_hp = 4000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	u._recast_until.clear()
	u.stop()


## Everything back to the start: `c` in the middle, the others where asked,
## nothing on the ground.
func fresh(f := PARKED, a := FAR, f2 := PARKED + Vector3(3, 0, 0)) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	put(c, Vector3.ZERO)
	put(ally, a)
	put(foe, f)
	put(foe2, f2)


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
		for z in KitZone.active.duplicate():
			if is_instance_valid(z) and not z.is_queued_for_deletion():
				z._process(step)
		for n in get_children():
			if (n is AreaEffect or n is Projectile) and not n.is_queued_for_deletion():
				n._process(step)
		t += step


func lost(u) -> float:
	return u.max_hp - u.hp


func texts() -> void:
	for a in c.data.abilities:
		var text := AbilityText.effect(a, 1)
		check(text != "" and not text.contains("{"), "%s: %s" % [a.display_name, text])
	var p := AbilityText.passive_text(c.data.passive, c)
	check(p != "" and not p.contains("{"), "passive: " + p)


# ------------------------------------------------------- what clients are sent

func id_of(u) -> int:
	return Game.units.find(u) + 1 if u != null and is_instance_valid(u) else 0


func unit_of(id: int):
	return Game.units[id - 1] if id > 0 and id <= Game.units.size() else null


## The client's copies of the zones that `team` sees right now, made from the
## same rows that go over the wire.
func mirrored(team: int) -> Array:
	var rows: Dictionary = bytes_to_var(var_to_bytes(KitZone.rows(team, id_of)))
	KitZone.apply_rows(rows, self, unit_of)
	return KitZone.active.filter(func(z) -> bool: return z.visual_only and not z.is_queued_for_deletion())


func unmirror() -> void:
	KitZone.apply_rows({}, self, unit_of)


## A bot for `c` that has already looked around and picked `foe`.
func bot_for(u: Champion, enemy) -> BotAI:
	var ai := BotAI.new()
	ai.champ = u
	add_child(ai)
	ai.set_physics_process(false)
	ai.set_process(false)
	ai.enemy = enemy
	return ai
