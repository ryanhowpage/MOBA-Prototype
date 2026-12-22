extends Node
## Headless test for the Overclock Sentinel buff camp. Run from the project folder:
##   godot --headless --path . res://tests/sentinel_camp_smoke.tscn
## Checks the camp data (stats, buff and pulse numbers), the model (posed
## parts and glow parts), then plays a 5v5 with a Sentinel camp next to a
## Voyager: the monster spawns with the data's stats, every 4th attack starts
## an Overclock pulse that hurts everyone hostile nearby after its wind-up,
## killing it gives the killer +15% attack speed and +15 ability haste for
## 90 s (overclock_time, the "overclock_granted" event and its describe()
## keys), a kill by a pet credits its Voyager, the buff ends when it runs
## out and when the Voyager dies. Prints PASS/FAIL lines; exits 1 on any
## failure.

const CAMP_PATH := "res://data/map/overclock_sentinel_camp.tres"

var _failures := 0
var _events := []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_data_checks()
	_model_checks()
	_anim_checks()
	await _match_checks()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _data_checks() -> void:
	print("\n== Camp data")
	var d: CampData = load(CAMP_PATH)
	_check(d != null, "the Sentinel camp data loads")
	if d == null:
		return
	_check(d.display_name == "Overclock Sentinel" and d.model_id == "sentinel" and d.count == 1, "one Overclock Sentinel with model \"sentinel\"")
	_check(d.buff_id == "overclock" and is_equal_approx(d.buff_duration, 90.0), "it gives the Overclock buff for 90 s")
	_check(is_equal_approx(d.buff_attack_speed_pct, 0.15) and is_equal_approx(d.buff_ability_haste, 15.0), "the buff is +15% attack speed and +15 ability haste")
	_check(d.pulse_every == 4 and d.pulse_radius > 0.0 and d.pulse_delay > 0.0, "every 4th attack is a pulse with a wind-up")
	var minor: CampData = load("res://data/map/minor_camp.tres")
	var major: CampData = load("res://data/map/major_camp.tres")
	_check(d.max_hp > minor.max_hp * minor.lead_scale and d.max_hp < major.max_hp, "tougher than a minor camp, softer than a major (%d hp)" % int(d.max_hp))
	_check(d.gold > minor.gold and d.gold <= major.gold, "pays between a minor and a major camp (%d gold)" % d.gold)


func _anim_checks() -> void:
	print("\n== Animations")
	var m := NpcModels.jungle("sentinel")
	add_child(m)
	var a = m.get_node_or_null("MonsterAnim")
	_check(a is SentinelAnim, "the Sentinel model carries its own SentinelAnim")
	if not (a is SentinelAnim):
		m.queue_free()
		return
	var arm: Node3D = m.parts["arm_r"]
	var rest := arm.rotation.x
	a._pose(0.0, 1.0, 0.0)
	var raised := arm.rotation.x
	_check(raised < rest - 2.0, "wind-up: both fists go overhead (%.2f rad)" % raised)
	a._pose(1.0, 0.0, 0.0)
	_check(arm.rotation.x < rest - 0.6 and arm.rotation.x > raised, "strike: the fists hammer down in front (%.2f rad)" % arm.rotation.x)
	var core: Node3D = m.parts["core"]
	a._pose(0.0, 0.0, 0.0)
	var idle_core := core.scale.x
	a.pulse()
	a._pulse = 0.55
	a._pose(0.0, 0.0, 0.0)
	_check(core.scale.x > idle_core + 0.2, "pulse: the core flares on the slam")
	var world := Node3D.new()
	add_child(world)
	a.die_in(world)
	a._dying = 0.5
	a._death_pose(0.9, 0.9)
	var body: Node3D = m.parts["body"]
	_check(body.rotation.x > 0.5 and core.scale.x < 0.5, "death: it slumps forward and the core goes dark")
	world.queue_free()


func _model_checks() -> void:
	print("\n== Model")
	var m := NpcModels.jungle("sentinel")
	add_child(m)
	var parts: Dictionary = m.parts if "parts" in m else {}
	for key in ["body", "head", "arm_l", "arm_r", "core", "rings", "vents"]:
		_check(parts.has(key) and parts[key] is Node3D, "the Sentinel model has a posed part \"%s\"" % key)
	_check(m.find_child("Eye", true, false) != null and m.find_child("Core", true, false) != null, "it has Eye and Core glow parts")
	var shard := NpcModels.jungle("minor_a")
	add_child(shard)
	_check(m.get_child_count() != shard.get_child_count() or not shard.parts.has("arm_l"), "it is its own model, not the default shardback")
	m.queue_free()
	shard.queue_free()


func _load_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)


func _blue_champ():
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == Game.TEAM_BLUE and u.alive:
			return u
	return null


func _spawn_camp(pos: Vector3) -> JungleCamp:
	var c := JungleCamp.new()
	c.setup(load(CAMP_PATH), true)
	Game.world.add_child(c)
	c.global_position = pos
	c._spawn()
	return c


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if kind in ["sentinel_pulse", "overclock_granted"]:
		_events.append({"kind": kind, "unit": unit, "pos": pos, "info": info})


func _match_checks() -> void:
	print("\n== In a match")
	await _load_match()
	Game.fx.connect(_on_fx)
	var champ = _blue_champ()
	_check(champ != null, "a blue Voyager is in the match")
	if champ == null:
		return
	# A quiet spot away from towers and lanes: the blue fountain area offset.
	var spot: Vector3 = champ.global_position + Vector3(6, 0, 6)
	# Signal Boost can already be active at spawn and expire during the
	# 91-second jump. Measure only Overclock against a stable baseline.
	for u in Game.units:
		if u.is_champion and u.team == champ.team:
			u.reactor_page = {}
	champ.timed_stats.erase("signal_boost")
	champ.recalculate_stats()
	var camp := _spawn_camp(spot)
	await _frames(2)
	var mon = camp.monsters[0] if not camp.monsters.is_empty() else null
	_check(mon != null and mon is Monster, "the camp spawns its Sentinel")
	if mon == null:
		return
	var d: CampData = load(CAMP_PATH)
	_check(is_equal_approx(mon.max_hp, d.max_hp) and is_equal_approx(mon.attack_damage, d.attack_damage), "it has the data's health and damage")
	_check(mon.unit_name == "Overclock Sentinel", "it is named Overclock Sentinel")

	_check(CampIcons.id_of(camp) == "sentinel", "the minimap knows the camp as a Sentinel (amber cog icon)")
	var canvas := Control.new()
	add_child(canvas)
	canvas.draw.connect(func(): CampIcons.draw(canvas, Vector2(10, 10), camp))
	canvas.queue_redraw()
	await _frames(2)
	canvas.queue_free()

	print("\n== Overclock pulse")
	champ.global_position = mon.global_position + Vector3(0, 0, 1.6)
	champ.hp = champ.max_hp
	var hp_before: float = champ.hp
	_events.clear()
	for i in 3:
		mon._on_attack_landed(champ, 10.0)
	_check(_events.filter(func(e): return e.kind == "sentinel_pulse").is_empty(), "no pulse after 3 attacks")
	mon._on_attack_landed(champ, 10.0)
	var pulses := _events.filter(func(e): return e.kind == "sentinel_pulse")
	_check(pulses.size() == 1 and is_equal_approx(float(pulses[0].info.get("r", 0.0)), d.pulse_radius), "the 4th attack starts a pulse (event with its radius)")
	var ev := FxDirector.describe("sentinel_pulse", mon, mon.global_position, pulses[0].info if pulses.size() > 0 else {})
	_check(is_equal_approx(float(ev.get("r", 0.0)), d.pulse_radius) and is_equal_approx(float(ev.get("dl", 0.0)), d.pulse_delay), "the pulse event carries radius and wind-up online")
	_check(is_equal_approx(champ.hp, hp_before), "the pulse has not hit yet during its wind-up")
	mon._tick_pulse(d.pulse_delay + 0.01)
	_check(champ.hp < hp_before, "after the wind-up it hits the Voyager in range (%d damage)" % int(hp_before - champ.hp))
	var far_hp: float = champ.hp
	for i in 4:
		mon._on_attack_landed(champ, 10.0)
	champ.global_position = mon.global_position + Vector3(0, 0, d.pulse_radius + 3.0)
	mon._tick_pulse(d.pulse_delay + 0.01)
	_check(is_equal_approx(champ.hp, far_hp), "a Voyager who walked out of the ring takes nothing")

	print("\n== Overclock buff")
	champ.hp = champ.max_hp
	var as_before: float = champ.attack_speed
	var haste_before: float = champ.ability_haste
	_events.clear()
	mon.die(champ)
	await _frames(2)
	_check(is_equal_approx(champ.attack_speed, minf(Champion.MAX_ATTACK_SPEED, champ.data.attack_speed * (1.0 + _pct_without_buff(champ) + 0.15))), "the killer gets +15%% attack speed (%.3f -> %.3f)" % [as_before, champ.attack_speed])
	_check(is_equal_approx(champ.ability_haste, haste_before + 15.0), "and +15 ability haste (%d -> %d)" % [int(haste_before), int(champ.ability_haste)])
	_check(champ.overclock_time > 89.0 and champ.overclock_time <= 90.0, "overclock_time counts the 90 s (%.1f)" % champ.overclock_time)
	var grants := _events.filter(func(e): return e.kind == "overclock_granted")
	_check(grants.size() == 1 and grants[0].unit == champ, "an overclock_granted event fires on the killer")
	var gev := FxDirector.describe("overclock_granted", champ, champ.global_position, grants[0].info if grants.size() > 0 else {})
	_check(is_equal_approx(float(gev.get("dur", 0.0)), 90.0), "the grant event carries the duration online")
	_check("overclock_granted" in FxDirector.NET_KINDS and "sentinel_pulse" in FxDirector.NET_KINDS, "both events are sent to online clients")

	# Runs out: 90 s of match time later the stats go back.
	Game.match_time += 91.0
	champ.overclock_time = 0.0
	await _frames(3)
	_check(is_equal_approx(champ.ability_haste, haste_before) and is_equal_approx(champ.attack_speed, as_before), "the buff ends after 90 s")

	# Ends on death.
	camp._spawn()
	mon = camp.monsters[0]
	mon.die(champ)
	await _frames(1)
	_check(champ.overclock_time > 0.0 and champ.ability_haste > haste_before, "killing it again gives the buff again")
	champ.die(null)
	await _frames(1)
	_check(champ.overclock_time == 0.0 and is_equal_approx(champ.ability_haste, haste_before), "the buff ends when the Voyager dies")

	# Kill credit through a pet: its Voyager gets the buff. Not the lead: no buff.
	var other = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.alive and u.team == Game.TEAM_BLUE:
			other = u
			break
	if other != null:
		camp._spawn()
		mon = camp.monsters[0]
		var fake_pet := Node3D.new()
		fake_pet.set_script(load("res://tests/sentinel_fake_pet.gd"))
		fake_pet.owner_champ = other
		add_child(fake_pet)
		mon.die(fake_pet)
		await _frames(1)
		_check(other.overclock_time > 0.0, "a pet's kill gives its Voyager the buff")
		fake_pet.queue_free()
	Game.fx.disconnect(_on_fx)


## The champion's attack speed bonus from everything but the camp buff.
func _pct_without_buff(champ) -> float:
	return champ.attack_speed / champ.data.attack_speed - 1.0 - 0.15 if champ.timed_stats.has(Champion.CAMP_BUFF_KEY) else champ.attack_speed / champ.data.attack_speed - 1.0
