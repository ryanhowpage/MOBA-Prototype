extends Node3D
## Run res://tests/lore_bonds_a_smoke.tscn headless. Each case forms its bond
## from the shipped resources and exercises the authoritative combat hooks.

const IDS := [
	"trust_your_gut", "fetch", "beacon_and_camp", "remote_drive",
	"reined_in", "wayfinder_crew", "clock_and_calendar", "even_light",
	"sun_and_eclipse", "model_and_clock", "broken_time", "elders_favorite",
	"matched_heat", "always_racing", "forge_and_reactor", "mirror_wall",
	"polished_plates", "lit_route", "reading_the_light", "marching_beat",
	"lost_light", "twin_launch", "slingshot", "tied_off",
]

var failures := 0
var a: Champion
var b: Champion
var foe: Champion
var syn: Synergies


func _ready() -> void:
	if get_tree().current_scene == self or get_parent() == get_tree().root:
		run.call_deferred()


func champ(data: ChampionData, team: int, x: float) -> Champion:
	var c := Champion.new()
	c.apply_data(data, team)
	c.position = Vector3.RIGHT * x
	add_child(c)
	c.set_process(false)
	c.set_physics_process(false)
	return c


func setup(id: String) -> void:
	for child in get_children():
		child.free()
	Game.reset()
	Game.world = self
	Game.presentation = false
	Game.match_time = 100.0
	var data: SynergyData = load("res://data/synergies/%s.tres" % id)
	if id == "wayfinder_crew":
		a = champ(load("res://data/astronaut.tres"), 0, 0)
		b = champ(load("res://data/capcom.tres"), 0, 3)
		champ(load("res://data/summit.tres"), 0, 4)
	else:
		a = champ(data.champion_a, 0, 0)
		b = champ(data.champion_b, 1 if data.trigger == "rival" else 0, 3)
	foe = champ(load("res://data/glass.tres"), 1, 6)
	syn = Synergies.new()
	add_child(syn)


func run_case(bond_id: String) -> bool:
	if bond_id not in IDS:
		return false
	setup(bond_id)
	if syn.find_bond(a, bond_id).is_empty():
		return false
	return call("_case_" + bond_id)


func run() -> void:
	for id in IDS:
		var passed := run_case(id)
		print(("PASS " if passed else "FAIL ") + id)
		if not passed:
			failures += 1
	print("Lane A: %d cases, %d failures" % [IDS.size(), failures])
	get_tree().quit(0 if failures == 0 else 1)


func _case_trust_your_gut() -> bool:
	var panel := ChampionPanel.new()
	panel.champ = b
	panel.cue_callout("trust_your_gut", b, a)
	var cue_ok := panel._callout_left == 0.0
	panel.cue_callout("trust_your_gut", a, b)
	cue_ok = cue_ok and panel._callout_slot == b.abilities.W.key and panel._callout_left > 0.0
	panel.free()
	syn.on_ability_hit(a, foe, a.abilities.Q)
	var other := champ(load("res://data/cinder.tres"), 1, 9)
	var wrong := LoreBondsA.follow_hit(b, other, b.abilities.W)
	AbilityRunner.hit(b, foe, 90.0, b.abilities.W)
	return cue_ok and wrong.is_empty() and is_equal_approx(foe.silence_time, b.abilities.W.silence_duration + 0.5) and LoreBondsA.follow_hit(b, foe, b.abilities.W).is_empty()


func _case_tied_off() -> bool:
	var other := champ(foe.data, 1, 9)
	var hp := foe.hp
	AbilityRunner.hit(b, foe, 40.0, b.abilities.Q)
	var normal := hp - foe.hp
	AbilityRunner.hit(a, foe, 1.0, a.abilities.W)
	AbilityRunner.hit(b, other, 40.0, b.abilities.Q)
	hp = foe.hp
	AbilityRunner.hit(b, foe, 40.0, b.abilities.Q)
	var boosted := hp - foe.hp
	hp = foe.hp
	AbilityRunner.hit(b, foe, 40.0, b.abilities.Q)
	return is_equal_approx(boosted, normal * 1.4) and is_equal_approx(hp - foe.hp, normal)


func _case_fetch() -> bool:
	b.level = 4
	b.position.x = 15
	a.hp = a.max_hp * 0.29
	syn.on_health_changed(a)
	if b.haste_move_pct != 0.0:
		return false
	b.position.x = 3
	a.hp = a.max_hp
	syn.on_health_changed(a)
	a.hp = a.max_hp * 0.29
	syn.on_health_changed(a)
	AbilityRunner.execute(b, b.abilities.E, a.position)
	var shot: Skillshot = get_children().back()
	shot._process(0.14)
	return a.knocked and a.shield == 100 + 10 * (b.level - 1) and is_equal_approx(b.haste_move_pct, 0.4)


func _case_beacon_and_camp() -> bool:
	AbilityRunner.execute(a, a.abilities.R, Vector3.RIGHT * 15.0)
	a._tick_long_jump(a.abilities.R.delay + 0.1)
	AbilityRunner.execute(b, b.abilities.E, a.position)
	var extended := Game.flat_dist(b._dash_target, a.position) < 0.1
	b.position = a.position
	var improved := LoreBondsA.cast_ability(b, b.abilities.R, a.position)
	Game.match_time += 8.1
	return extended and is_equal_approx(improved.dome_hp_mult, b.abilities.R.dome_hp_mult * 1.3) and LoreBondsA.cast_ability(b, b.abilities.R, b.position) == b.abilities.R


func _case_remote_drive() -> bool:
	AbilityRunner.execute(a, a.abilities.E, b.position)
	AbilityRunner.execute(a, a.abilities.Q, a.position + Vector3.LEFT * 5)
	var crate: Pickup = get_children().back()
	b.position += Vector3.RIGHT
	crate._process(crate.delay)
	if not crate._taken or crate.global_position != b.position:
		return false
	var reach: float = b.abilities.Q.cast_range + 3.0
	AbilityRunner.execute(b, b.abilities.Q, b.position + Vector3.RIGHT * 30)
	b.apply_stun(1.0)
	return is_equal_approx(Game.flat_dist(b.position, b._dash_target), reach) and b.cc_immune_time > 0.0 and not b.is_stunned()


func _case_reined_in() -> bool:
	a.cooldowns.W = 9
	b.position.x = 8
	b._fire_passive(b.data.passive, foe)
	var gap: float = 8.0 - a.radius - b.radius - 0.3
	AbilityRunner.reel_ally(a, b, a.abilities.W)
	return a.cooldowns.W == 0 and b.knocked and is_equal_approx(Game.flat_dist(b.position, b._knock_target), minf(8.0 * a.abilities.W.pull_share + 4.0, gap)) and b.haste_move_pct >= 0.25


func _case_wayfinder_crew() -> bool:
	b.hp = b.max_hp * 0.4
	b.grant_shield(50, 2, a)
	if b.shield != 50:
		return false
	b.shield = 0
	b.hp = b.max_hp * 0.2
	var before := b.hp
	b.heal(50, a)
	b.grant_shield(50, 2, a)
	return is_equal_approx(b.hp - before, 60) and b.shield == 60


func _case_clock_and_calendar() -> bool:
	var haste := b.ability_haste
	b.position.x = 16
	syn.on_ability_cast(a, a.abilities.R)
	if b.ability_haste != haste:
		return false
	b.position.x = 15
	syn.on_ability_cast(a, a.abilities.R)
	return b.ability_haste == haste + 30


func _case_even_light() -> bool:
	b.level = 5
	syn.on_damage_dealt(a, foe, 1)
	Game.match_time += 2.1
	syn.on_damage_dealt(b, foe, 1)
	if syn.find_bond(b, "even_light").fires != 0:
		return false
	syn.on_damage_dealt(a, foe, 1)
	var hp := foe.hp
	LoreBondsA.follow_hit(b, foe, b.abilities.Q)
	LoreBondsA.follow_hit(b, foe, b.abilities.Q)
	return is_equal_approx(hp - foe.hp, 50.0 + (b.level - 1) * 6)


func _case_sun_and_eclipse() -> bool:
	AbilityRunner.execute(b, b.abilities.R, b.position)
	var field: FieldEffect = get_children().back()
	field._time = field.ability.delay
	var q := LoreBondsA.cast_ability(a, a.abilities.Q, a.position)
	var r := LoreBondsA.cast_ability(a, a.abilities.R, a.position)
	return is_equal_approx(q.radius, a.abilities.Q.radius * 1.25) and is_equal_approx(q.duration, a.abilities.Q.duration + 0.5) and is_equal_approx(r.stun_duration, a.abilities.R.stun_duration + 0.5)


func _case_model_and_clock() -> bool:
	b.cooldowns.E = 9
	AbilityRunner.execute(a, a.abilities.Q, b.position)
	AbilityRunner.execute(a, a.abilities.Q, b.position)
	return b.cooldowns.E == 5


func _case_broken_time() -> bool:
	b.cooldowns.Q = 3
	b.cooldowns.W = 4
	syn.on_ability_cast(a, a.abilities.R)
	return b.cooldowns.Q == 0 and b.cooldowns.W == 0


func _case_elders_favorite() -> bool:
	syn.on_ability_hit(b, foe, b.abilities.Q)
	Game.match_time += 4.1
	if not LoreBondsA.follow_hit(a, foe, a.abilities.W).is_empty():
		return false
	Game.match_time += 6.0
	syn.on_ability_hit(b, foe, b.abilities.Q)
	var boost := LoreBondsA.follow_hit(a, foe, a.abilities.W)
	return boost.get("bonus_damage_pct") == 40.0 and LoreBondsA.follow_hit(a, foe, a.abilities.W).is_empty()


func _case_matched_heat() -> bool:
	syn.on_takedown(foe, a, [])
	return is_equal_approx(a.haste_move_pct, 0.2) and is_equal_approx(b.haste_attack_pct, 0.15) and b.haste_time == 4


func _case_always_racing() -> bool:
	a.cooldowns.E = 4
	a.charges.E = 0
	b.start_long_jump(b.position, 0.1)
	b._tick_long_jump(0.2)
	if a.cooldowns.E != 4:
		return false
	AbilityRunner.execute(b, b.abilities.R, foe.position)
	b._tick_long_jump(b.abilities.R.flight_time + 0.1)
	return a.cooldowns.E == 0 and a.charges.E == a.abilities.E.charges


func _case_forge_and_reactor() -> bool:
	AbilityRunner.execute(a, a.abilities.R, a.position)
	var field: FieldEffect = get_children().back()
	field._time = field.ability.delay
	AbilityRunner.execute(b, b.abilities.E, b.position)
	var r := LoreBondsA.cast_ability(b, b.abilities.R, b.position)
	return is_equal_approx(b.shield, AbilityRunner.scaled_damage(b, b.abilities.E) * 1.25) and is_equal_approx(r.radius, b.abilities.R.radius * 1.2)


func _case_mirror_wall() -> bool:
	Unit.pending_source = a.abilities.W
	AbilityRunner.execute(a, a.abilities.W, b.position)
	Unit.pending_source = null
	var hp := foe.hp
	var expected: float = a.damage_after_resist(12, foe, Unit.DMG_ENERGY)
	b.take_damage(40, foe, Unit.DMG_TRUE)
	return is_equal_approx(hp - foe.hp, expected)


func _case_polished_plates() -> bool:
	# The Laser bends off Albedo with or without Mirror Plate.
	foe.position.z = 2
	AbilityRunner.execute(a, a.abilities.R, Vector3.RIGHT * 10)
	var beam: LightBeam = get_children().back()
	beam._fire()
	var bent: LightBeam = get_children().back()
	var laser_ok := bent != beam and Game.flat_dist(bent.start, b.position) < 0.1 and is_equal_approx(bent.damage, beam.damage * 1.2) and bent.direction().z > 0
	# Photon's attacks bounce off Albedo only while Mirror Plate is up.
	syn.find_bond(a, "polished_plates").ready_at = 0.0
	foe.position.z = 0
	var other := champ(load("res://data/glass.tres"), 1, 3)
	other.position.z = 2
	var hp := other.hp
	a._mirror_bounce(foe, 100)
	var no_plate := is_equal_approx(other.hp, hp)
	b.reflect_time = 2
	a._mirror_bounce(foe, 100)
	var bounced := other.hp < hp
	# Then the bond waits out its cooldown.
	var after := other.hp
	a._mirror_bounce(foe, 100)
	return laser_ok and no_plate and bounced and is_equal_approx(other.hp, after)


func _case_lit_route() -> bool:
	AbilityRunner.execute(a, a.abilities.Q, b.position)
	var route: LineHazard = get_children().back()
	route._tick()
	return is_equal_approx(b.haste_move_pct, a.data.passive.move_speed_pct + 0.15) and route.has_meta(&"lit_route")


func _case_reading_the_light() -> bool:
	Mirror.place(a, b.position + Vector3.RIGHT, 5, 2)
	AbilityRunner.execute(b, b.abilities.Q, Vector3.RIGHT * 15)
	var shot: Skillshot = get_children().back()
	var reach := shot.max_range
	var damage := shot.damage
	shot._process(0.04)
	return is_equal_approx(shot.max_range, reach + 3.0) and is_equal_approx(shot.damage, damage * 1.3)


func _case_marching_beat() -> bool:
	AbilityRunner.execute(a, a.abilities.W, b.position)
	var e := LoreBondsA.cast_ability(b, b.abilities.E, b.position)
	return e.radius == b.abilities.E.radius + 1 and LoreBondsA.cast_ability(b, b.abilities.E, b.position) == b.abilities.E


func _case_lost_light() -> bool:
	var gold := a.gold
	b.team = a.team
	syn.rebuild()
	syn.on_takedown(b, a, [])
	if a.gold != gold:
		return false
	b.team = 1
	syn.rebuild()
	var haste := a.ability_haste
	syn.on_takedown(b, a, [])
	return a.gold == gold + 40 and a.ability_haste == haste + 20


func _case_twin_launch() -> bool:
	var pair := syn.find_bond(a, "twin_launch")
	b.cooldowns.R = 60.0
	b.position.x = pair.data.params.range_m + 0.1
	syn.on_ability_cast(a, a.abilities.R)
	if b.cooldowns.R != 60.0 or pair.fires != 0:
		return false
	b.position.x = pair.data.params.range_m
	syn.on_ability_cast(a, a.abilities.Q)
	if b.cooldowns.R != 60.0:
		return false
	a.ranks.R = 1
	a._refresh_ability("R")
	if not a.cast("R", a.position) or b.cooldowns.R != 0 or pair.fires != 1:
		return false
	if not syn.find_bond(a, "wayfinder_crew").is_empty():
		return false
	var third := champ(load("res://data/astronaut.tres"), a.team, 4)
	syn.rebuild()
	var squad := syn.find_bond(a, "wayfinder_crew")
	return not squad.is_empty() and squad.members.size() == 3 and [a, b, third].all(
		func(c): return c in squad.members and (c.bond_badges & Champion.SQUAD_BADGE) != 0)


func _case_slingshot() -> bool:
	var pair := syn.find_bond(a, "slingshot")
	LaunchpadKit.launch(a, b, b.position + Vector3.RIGHT, a.abilities.R)
	LaunchpadKit.tick_flight(b, a.abilities.R.flight_time)
	if b.flyby.assist_left != 0 or pair.fires != 0:
		return false
	b.cc_immune_time = 0.0
	var w: AbilityData = a.abilities.W
	var pad := LaunchpadKit.make_zone(a, w, "pad", b.position, Vector3.RIGHT, w.duration, w.radius)
	pad._process(0.01)
	if b.pad_flight.is_empty() or b.flyby.assist_left != 0:
		return false
	LaunchpadKit.tick_flight(b, w.flight_time)
	if pair.fires != 1 or b.flyby.assist_left != b.data.passive.flyby_attack_window:
		return false
	if not is_equal_approx(b.haste_move_pct, b.passive_value("move_speed_pct")) or b.haste_fade_total != b.data.passive.duration:
		return false
	var hp := foe.hp
	b.flyby.attack(b, foe)
	if b.flyby.assist_left != 0 or foe.hp >= hp:
		return false
	LoreBondsV.pad_landed(a, b)
	if pair.fires != 1 or b.flyby.assist_left != 0:
		return false
	Game.match_time += pair.data.params.cooldown_s
	LoreBondsV.pad_landed(a, b)
	return pair.fires == 2 and b.flyby.assist_left > 0
