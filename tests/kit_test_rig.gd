class_name KitTestRig
extends Node3D
## What the tests of one-file Voyager kits share: a Voyager `c`, an `ally` and a
## `foe` on an empty field, time that runs only when told to, and what a client
## would be sent. A test extends this, calls begin("<id>") and ends with done().

const STEP := 1.0 / 60.0
const FAR := Vector3(0, 0, 40)

var failures := 0
var c: Champion
var ally: Champion
var foe: Champion
var id_of := func(u): return u.get_instance_id() if u != null and is_instance_valid(u) else 0
var unit_of := func(id): return instance_from_id(id) if id != 0 else null


func check(ok: bool, message: String) -> void:
	print(("PASS " if ok else "FAIL ") + message)
	if not ok:
		failures += 1


func near(a: float, b: float, by := 0.6) -> bool:
	return absf(a - b) <= by


func begin(id: String) -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("rivet", Game.TEAM_BLUE, FAR)
	foe = voyager("glass", Game.TEAM_RED, -FAR)
	c.ability_power = 100.0
	c.attack_damage = 100.0
	ranks(1)


func done() -> void:
	print("%s smoke: %d failures" % [c.data.display_name, failures])
	get_tree().quit(int(failures > 0))


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 50)
	u.set_process(false)
	put(u, at)
	return u


## Alive, unhurt and free of everything at `at`, with 2000 health, no resists.
func put(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	u.cancel_dash()
	u.cc_immune_time = 0.0
	u.belay_time = 0.0
	u.cleanse(0.0)
	u.targetable = true
	u.safe_until = 0.0
	u.silence_time = 0.0
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.slow_pct = 0.0
	u._slow_durations.clear()
	u.stasis_time = 0.0
	u.knocked = false
	u.damage_cut_time = 0.0
	u.shield = 0.0
	u.shield_time = 0.0
	u._hastes.clear()
	u.haste_time = 0.0
	u.last_dash_at = -INF
	u.revealed_until = -INF
	u.last_hit_by = null
	u.max_hp = 2000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.max_mana = 1000.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	u.passive_cooldown_left = 0.0
	u._recast_until.clear()
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	u.stop()


## Everything back to the start: `c` in the middle, nothing on the ground.
func fresh(a := FAR, f := -FAR) -> void:
	for z in KitZone.active.duplicate():
		z.free()
	for n in get_children():
		if n is Skillshot or n is Minion:
			Game.units.erase(n)
			n.free()
	put(c, Vector3.ZERO)
	put(ally, a)
	put(foe, f)


## Only the talent `pick` (0 or 1) of level `tier`; tier 0 is none at all.
func talent(tier: int, pick := 0) -> void:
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


func ready_again() -> void:
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0
	for k in c.charges:
		c.charges[k] = c.abilities[k].charges
	c.mana = c.max_mana
	run(STEP)


func run(seconds: float, step := STEP) -> void:
	var t := 0.0
	while t < seconds - 0.0001:
		Game.match_time += step
		for u in Game.units.duplicate():
			if is_instance_valid(u) and not u.is_queued_for_deletion():
				u._simulate(step)
		for n in KitZone.active.duplicate() + get_children().filter(func(x): return x is Skillshot):
			if is_instance_valid(n) and not n.is_queued_for_deletion():
				n._process(step)
		t += step


func minion(team: int, at: Vector3) -> Minion:
	var m := Minion.new()
	m.configure("melee", team)
	add_child(m)
	m.set_process(false)
	m.global_position = at
	m.max_hp = 3000.0
	m.hp = 3000.0
	m.armor = 0.0
	m.energy_resist = 0.0
	return m


func zones(kind: String) -> Array:
	return KitZone.active.filter(func(z): return not z.visual_only and z.kind == kind and not z.is_queued_for_deletion())


## The zones a client of `team` would build from the next snapshot.
func client_zones(team: int) -> Array:
	KitZone.apply_rows(KitZone.rows(team, id_of), self, unit_of)
	return KitZone.active.filter(func(z): return z.visual_only and not z.is_queued_for_deletion())


func drop_client() -> void:
	KitZone.apply_rows({}, self, unit_of)


## A second kit standing in for the one on a client, told what `team` is sent.
func client_kit(team: int) -> VoyagerKit:
	var k: VoyagerKit = c.kit.get_script().new()
	k.c = c
	k.apply_public(c.kit.public_state(team, id_of), unit_of)
	return k


func bot() -> BotAI:
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_process(false)
	ai.set_physics_process(false)
	return ai


## Every tooltip reads whole, and every talent changes a number it has.
func check_texts() -> void:
	for a in c.data.abilities:
		for r in [0, 1]:
			var text := AbilityText.effect(a, r)
			check(text != "" and not text.contains("{"), "%s: %s" % [a.display_name, text])
	var p := AbilityText.passive_text(c.data.passive, c)
	check(p != "" and not p.contains("{"), "the passive: " + p)
