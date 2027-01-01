class_name KitStage
extends Node3D
## Shared stage for a Voyager kit's test: the Voyager `c`, an ally and two
## enemies, put where each check needs them, and a clock the test turns by hand.
## A test extends this, calls stage(id) in _ready() and done(name) at the end.

const STEP := 1.0 / 60.0
const FAR := Vector3(0, 0, 40)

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


func stage(id: String) -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	c = voyager(id, Game.TEAM_BLUE, Vector3.ZERO)
	ally = voyager("rivet", Game.TEAM_BLUE, FAR)
	foe = voyager("glass", Game.TEAM_RED, -FAR)
	foe2 = voyager("vesper", Game.TEAM_RED, -FAR * 1.1)
	c.ability_power = 100.0
	ranks(1)


func done(what: String) -> void:
	print("%s: %d failures" % [what, failures])
	get_tree().quit(int(failures > 0))


func voyager(id: String, team: int, at: Vector3) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.spawn_point = Vector3(0, 0, 60)
	u.set_physics_process(false)
	put(u, at)
	return u


## Fresh and unhurt at `at`, with nothing on it.
func put(u: Champion, at: Vector3) -> void:
	if not u.alive:
		u.revive_now()
	u.stasis_time = 0.0
	u.cleanse(0.0)
	u.targetable = true
	u.safe_until = 0.0
	u.silence_time = 0.0
	u.stun_time = 0.0
	u.slow_time = 0.0
	u._slow_durations.clear()
	u.damage_cut_time = 0.0
	u.shield = 0.0
	u.haste_time = 0.0
	u._hastes.clear()
	u.last_hit_by = null
	u.max_hp = 3000.0
	u.hp = u.max_hp
	u.hp_regen = 0.0
	u.mana = u.max_mana
	u.armor = 0.0
	u.energy_resist = 0.0
	u.global_position = at
	u._last_pos = at
	u.velocity = Vector3.ZERO
	u.attack_counter = 0
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0
	u.stop()


## Everything back to the start: `c` in the middle, nothing on the ground.
## Long enough passes for every mark and lockout to run out.
func fresh(f := -FAR, f2 := -FAR * 1.1, a := FAR) -> void:
	for n in get_children():
		if not n is Champion and not n is BotAI:
			n.free()
	Game.match_time += 30.0
	c.kit.died(null)
	c._recast_until.clear()
	put(c, Vector3.ZERO)
	c.ability_power = 100.0
	put(ally, a)
	put(foe, f)
	put(foe2, f2)
	run(STEP)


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
			if is_instance_valid(n) and not n.is_queued_for_deletion() and (n is KitZone or n is Skillshot or n is FieldEffect or n is ConeEffect or n is AreaEffect):
				n._process(step)
		# Nothing frees queued nodes while a test runs in one go.
		for n in get_children():
			if n.is_queued_for_deletion():
				n.free()
		t += step


func minion(at: Vector3, team := Game.TEAM_RED) -> Minion:
	var m := Minion.new()
	m.configure("melee", team)
	add_child(m)
	m.global_position = at
	m.max_hp = 5000.0
	m.hp = m.max_hp
	return m


## Checks the tooltips: every number filled in.
func check_texts() -> void:
	for a in c.data.abilities:
		var text := AbilityText.effect(a, 1)
		check(text != "" and not text.contains("{"), "%s: %s" % [a.display_name, text])
	var p := AbilityText.passive_text(c.data.passive, c)
	check(p != "" and not p.contains("{"), "the passive: " + p)


func id_of(u) -> int:
	return u.get_instance_id() if u != null and is_instance_valid(u) else 0


func unit_of(id):
	return instance_from_id(id) if id != 0 else null


## What a client of `team` builds from the zones it is sent.
func client_zones(team: int) -> Array:
	KitZone.apply_rows(KitZone.rows(team, id_of), self, unit_of)
	return KitZone.active.filter(func(z): return z.visual_only and not z.is_queued_for_deletion())


func bot() -> BotAI:
	var ai := BotAI.new()
	ai.champ = c
	add_child(ai)
	ai.set_physics_process(false)
	return ai
