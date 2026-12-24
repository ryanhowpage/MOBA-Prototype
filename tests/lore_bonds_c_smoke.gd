extends Node
## Exercise each Lane C bond on freshly formed teams and capture its feedback.
const Held := preload("res://tests/held.gd")
const IDS := ["hum_along", "paired_minds", "one_sky", "forgiven_again", "the_record", "her_ride",
	"salvage_rights", "never_stop", "one_garden", "shade_and_green", "hidden_swarm",
	"toward_the_whisper", "keep_up", "turning_to_glass", "two_hunters", "same_storm", "violet_glass", "stowed_in_the_hold", "unpaid_tab"]
var failures := 0
var events := []
var syn: Synergies
var a: Champion
var b: Champion
var enemy: Champion


func _ready() -> void:
	if get_tree().current_scene == self or get_parent() == get_tree().root:
		run.call_deferred()


func run() -> void:
	for id in IDS:
		if Held.bond_out(id):
			continue
		run_case(id)
	print("Lane C failures: ", failures)
	get_tree().quit(1 if failures else 0)


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func unit(data: ChampionData, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(data, team)
	Game.world.add_child(u)
	return u


func capture(kind, _u, _pos, info) -> void:
	if kind == "bond":
		events.append([info.bond, info.template])


func run_case(id: String) -> bool:
	if id not in IDS:
		return false
	var before := failures
	Game.reset()
	Game.presentation = false
	Game.team_count = 3
	Game.world = Node3D.new()
	add_child(Game.world)
	Game.fx.connect(capture)
	events.clear()
	var data: SynergyData = load("res://data/synergies/" + id + ".tres")
	a = unit(data.champion_a, 0)
	b = unit(data.champion_b, 1 if data.trigger == "rival" else 0)
	enemy = unit(load("res://data/rivet.tres"), 1)
	b.position = Vector3.RIGHT * 2
	enemy.position = Vector3.RIGHT * 5
	syn = Synergies.new()
	Game.world.add_child(syn)
	var pair := syn.find_bond(a, id)
	check(not pair.is_empty(), id + " forms")
	var p := data.params
	match id:
		"stowed_in_the_hold":
			enemy.position = Vector3.RIGHT * 2
			b.position = Vector3.RIGHT
			enemy.armor = 0.0
			var extra := unit(enemy.data, 1)
			extra.position = Vector3.RIGHT * 9
			AbilityRunner.execute(a, a.abilities.W, enemy.position)
			check(pair.fires == 1 and LoreBondsA.follow_hit(b, extra, b.abilities.E).is_empty(), "Provoke arms Jump Ship only on the hit Voyager")
			var hp0 := enemy.hp
			AbilityRunner.execute(b, b.abilities.E, enemy.position)
			b._tick_dash(1.0)
			var dmg := AbilityRunner.scaled_damage(b, b.abilities.E)
			check(is_equal_approx(hp0 - enemy.hp, dmg * (1.0 + p.bonus_damage_pct / 100.0)), "Jump Ship deals the enhanced damage")
			check(is_equal_approx(enemy.silence_time, b.abilities.E.silence_duration + p.extra_silence_s), "Jump Ship extends its normal silence")
			check(LoreBondsA.follow_hit(b, enemy, b.abilities.E).is_empty(), "jump bonus is consumed on impact")
			AbilityRunner.execute(a, a.abilities.W, enemy.position)
			check(pair.fires == 1, "Stowed in the Hold respects cooldown")
			Game.match_time = pair.ready_at
			AbilityRunner.execute(a, a.abilities.W, enemy.position)
			Game.match_time += p.window_s
			check(pair.fires == 2 and LoreBondsA.follow_hit(b, enemy, b.abilities.E).is_empty(), "Stowed in the Hold expires at its window")
			Game.match_time = pair.ready_at
			AbilityRunner.execute(a, a.abilities.W, enemy.position)
			var own_silence: float = b.abilities.E.silence_duration + p.extra_silence_s
			enemy.apply_silence(own_silence + 2.0)
			var credit_before: float = b.stats.cc_seconds
			StowawayKit._leap_landed(weakref(b), weakref(enemy), b.abilities.E)
			check(is_equal_approx(b.stats.cc_seconds - credit_before, own_silence), "Jump Ship credits only its own extended silence")
			check(is_equal_approx(enemy.silence_time, own_silence + 2.0), "Jump Ship preserves a longer existing silence")
			b.die(null)
			Game.match_time = pair.ready_at
			var fires_before: int = pair.fires
			AbilityRunner.execute(a, a.abilities.W, enemy.position)
			check(pair.fires == fires_before and pair.ready_at == Game.match_time and not syn.has_mark(b, "armed:Jump Ship:stowed_in_the_hold"), "dead partner gets no arm, callout or cooldown")
		"the_record", "violet_glass", "unpaid_tab":
			var start := a.gold
			syn.on_takedown(b, a, [])
			check(a.gold == start + p.bonus_gold and not a.timed_stats.is_empty(), id + " grants gold and stats")
		"her_ride":
			a.position = Vector3.LEFT * (p.pickup_range_m + 1.0)
			LoreBondsC.start_ride(b, b.abilities.R.delay)
			check(not a.in_stasis(), "Strafe outside pickup range stays grounded")
			a.position = Vector3.ZERO
			a.cooldowns.W = 10.0
			AbilityRunner.execute(b, b.abilities.R, Vector3.RIGHT * 12)
			check(a.in_stasis() and b.jump_time > 0, "Strafe boards")
			b._tick_long_jump(b.jump_time)
			check(Game.flat_dist(a.position, b.position) <= a.radius + b.radius + 0.1 and a.cooldowns.W == 0, "Strafe lands beside Parsec with Hot Mags")
		"never_stop":
			for i in 4:
				a.note_dash()
			check(pair.stacks == int(p.max_stacks) and b.timed_stats.has(id), "both dash buffs cap at three stacks")
			Game.match_time += p.duration_s
			b.note_dash()
			check(pair.stacks == 1, "expired dash stacks reset")
		"two_hunters":
			syn.on_damage_dealt(a, enemy, 1)
			check(syn.combo_ready_on(b, enemy), "partner can complete Crossfire")
			syn.on_damage_dealt(b, enemy, 1)
			check(not syn.combo_ready_on(a, enemy), "Crossfire cannot fire on cooldown")
			check(not enemy.is_revealed_to(2), "Two Hunters keeps the target hidden from the third team")
			check(enemy.is_revealed_to(a.team) and enemy.slow_time > 0, "both hunter hits reveal and slow")
		"one_sky", "turning_to_glass":
			var hp0 := enemy.hp
			syn.on_ability_hit(a, enemy, a.abilities.E if id == "turning_to_glass" else a.abilities.Q)
			syn.on_ability_hit(b, enemy, b.abilities.Q)
			if id == "one_sky":
				check(not enemy.is_revealed_to(2), "One Sky keeps the target hidden from the third team")
				check(enemy.is_revealed_to(0) and is_equal_approx(enemy.take_damage(100, a, Unit.DMG_TRUE), 100 + p.damage_taken_pct), "drone crossfire makes target vulnerable")
			else:
				check(enemy.hp < hp0, "shards shatter")
		"forgiven_again":
			b.cooldowns.W = 10
			a.hp = a.max_hp * 0.2
			check(b.cooldowns.W == 0 and is_equal_approx(LoreBondsC.patch_note(b, a, 100), 100 + p.heal_bonus_pct), "Ion gets empowered Patch Note")
		"salvage_rights", "same_storm":
			if id == "salvage_rights":
				a._spawn_pet()
			b.hp = b.max_hp * 0.2
			check(is_equal_approx(b.shield, p.shield + p.per_level * (a.level - 1)), id + " shields low partner")
			var shield0 := b.shield
			b.grant_shield(shield0 + 40, 0.2)
			b._tick_status(0.3)
			check(is_equal_approx(b.shield, shield0), "only the unspent rescue shield persists")
			if id == "salvage_rights":
				check(a.pet.knocked, "Pickler leaps")
		"toward_the_whisper":
			b.cooldowns.E = 20
			AbilityRunner.execute(a, a.abilities.R, enemy.position)
			check(b.cooldowns.E == 0 and is_equal_approx(LoreBondsC.jump_range(b, b.abilities.E), b.abilities.E.cast_range * 1.5), "Nightfall refreshes and extends Signal Jump")
			Game.match_time += a.abilities.R.sight_cap_duration
			check(LoreBondsC.jump_range(b, b.abilities.E) == b.abilities.E.cast_range, "normal range returns after Nightfall")
		"keep_up":
			AbilityRunner.execute(a, a.abilities.Q, Vector3.RIGHT * 6)
			check(LoreBondsC.follow(b, Vector3.LEFT) == a.position, "Slipstream follows actual blink landing")
		"paired_minds":
			var friend := unit(load("res://data/kite.tres"), 0)
			var link := Entangle.new()
			link.caster = a
			link.target = friend
			Game.world.add_child(link)
			a.hp -= 100
			var start := a.hp
			LoreBondsC.heal_cast(b, b.abilities.W, friend, [friend], 50)
			check(is_equal_approx(a.hp - start, AbilityRunner.ally_amount(b, friend, 50) * p.paired_heal_pct / 100), "Mend heals opposite end of Quantum Pair")
		"hum_along":
			a.hp -= 100
			var start := a.hp
			LoreBondsC.heal_cast(a, a.abilities.R, a, [a], 50)
			var enhanced := LoreBondsC.heal_cast(b, b.abilities.R, b, [b], 100)
			check(is_equal_approx(enhanced, 100 + p.heal_bonus_pct) and a.hp > start, "both ult heals gain their bonus")
		"shade_and_green":
			var bond: Dictionary = Game.synergies.find_bond(b, id)
			b.position = a.position + Vector3.RIGHT * (p.shade_range_m + 3.0)
			var friend := unit(load("res://data/kite.tres"), 0)
			friend.position = b.position + Vector3.RIGHT
			check(is_equal_approx(LoreBondsC.heal_cast(b, b.abilities.Q, friend, [friend], 100), 100), "Graft away from Mirage gets no bonus")
			friend.position = a.position + Vector3.RIGHT
			check(is_equal_approx(LoreBondsC.heal_cast(b, b.abilities.Q, friend, [friend], 100), 100 + p.heal_bonus_pct), "Graft on an ally near Mirage gains bonus")
			check(is_equal_approx(LoreBondsC.heal_cast(b, b.abilities.Q, friend, [friend], 100), 100), "Shade waits out its cooldown")
			bond.ready_at = 0.0
			AbilityRunner.execute(a, a.abilities.R, b.position)
			check(is_equal_approx(LoreBondsC.heal_cast(b, b.abilities.R, b, [b], 100), 100 + p.heal_bonus_pct), "Ring gains bonus in allied Oasis")
		"hidden_swarm", "one_garden":
			var owner := a if id == "hidden_swarm" else b
			var m := Minion.new()
			m.configure("caster", owner.team)
			m.druid_spawn_owner = owner
			Game.world.add_child(m)
			if id == "hidden_swarm":
				AbilityRunner.execute(b, b.abilities.E, a.position)
				check(m.stealthed, "Heat Fade conceals owned brood")
				Game.match_time += p.invisible_s
				m._tick_status(0)
				check(not m.stealthed, "brood concealment expires")
			else:
				AbilityRunner.execute(a, a.abilities.W, m.position)
				var fields := Game.world.get_children().filter(func(n): return n is FieldEffect)
				fields[0]._tick()
				enemy.position = m.position
				a.hp -= 80
				var start := a.hp
				m._on_attack_landed(enemy, 1)
				check(is_equal_approx(a.hp - start, p.heal_per_hit + p.per_level * (b.level - 1)), "spore-touched brood heals on hit")
	check(events.has([id, data.trigger]), id + " emits feedback")
	b.team = 0 if data.trigger == "rival" else 1
	syn.rebuild()
	check(syn.find_bond(a, id).is_empty(), id + " requires intended teams")
	Game.fx.disconnect(capture)
	Game.world.free()
	Game.reset()
	return failures == before
