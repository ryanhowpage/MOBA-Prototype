extends Node
## Each case creates a fresh roster and invokes its kit on authoritative game units.
const Held := preload("res://tests/held.gd")
const IDS := ["resupply_run", "still_point", "kill_count", "same_shift", "crack_and_go",
	"hauled_out", "yard_and_builder", "hook_and_haul", "seal_the_seam", "scholar_and_core",
	"immovable", "debris_rights", "feeding_ground", "same_wrecks", "apprentices_tail",
	"found_her", "through_the_storm", "deep_bore", "doors_shut", "everyone_out", "nobody_saw_her", "blast_and_bore",
	"cold_open", "escort_chain", "sleepers_spring", "the_thaw"]

var failed := 0
var events := []
var a: Champion
var b: Champion
var enemy: Champion
var syn: Synergies


func _ready() -> void:
	if get_tree().current_scene == self or get_parent() == get_tree().root:
		run.call_deferred()


func run() -> void:
	for id in IDS:
		if Held.bond_out(id):
			continue
		if not run_case(id):
			failed += 1
	print("Lane B failures: ", failed)
	get_tree().quit(1 if failed else 0)


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1


func unit(d: ChampionData, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(d, team)
	Game.world.add_child(u)
	return u


func capture(kind, _unit, _pos, info) -> void:
	if kind == "bond":
		events.append([info.bond, info.template])


func run_case(id: String) -> bool:
	if id not in IDS:
		return false
	var before := failed
	Game.reset()
	Game.presentation = false
	Game.world = Node3D.new()
	add_child(Game.world)
	events.clear()
	Game.fx.connect(capture)
	var s: SynergyData = load("res://data/synergies/" + id + ".tres")
	a = unit(s.champion_a, 0)
	b = unit(s.champion_b, 1 if s.trigger == "rival" else 0)
	enemy = unit(load("res://data/rivet.tres") if a.data.display_name != "Rivet" else load("res://data/vesper.tres"), 1)
	a.position = Vector3.ZERO
	b.position = Vector3.RIGHT * 2
	enemy.position = Vector3.RIGHT * 4
	syn = Synergies.new()
	Game.world.add_child(syn)
	var p := s.params
	var pair := syn.find_bond(a, id)
	check(not pair.is_empty(), id + " forms")
	match id:
		"blast_and_bore":
			_blast_and_bore(pair)
		"cold_open":
			_cold_open(pair)
		"everyone_out":
			a.cooldowns.E = 10.0
			b.position.x = p.range_m + 1
			b.hp = b.max_hp * 0.2
			check(a.cooldowns.E > 0.0 and pair.fires == 0, "distant damage cannot arm the rescue")
			b.hp = b.max_hp
			b.position.x = p.range_m
			b.hp = b.max_hp * p.health_threshold_pct / 100.0
			check(pair.fires == 0, "Everyone Out needs a crossing below the threshold")
			b.hp -= 1.0
			check(a.cooldowns.E == 0.0 and pair.fires == 1, "Everyone Out refreshes All Hands at the range boundary")
			enemy.position = b.position + Vector3.RIGHT * p.taunt_radius_m
			var outside := unit(enemy.data, 1)
			outside.position = enemy.position + Vector3.RIGHT * (outside.radius + 1.0)
			a.ranks.E = 1
			a._refresh_ability("E")
			check(syn.try_rescue(a), "bot can use rescue range beyond ordinary All Hands range")
			check(not enemy.is_taunted(), "rescue waits for arrival")
			a._tick_dash(1.0)
			check(Game.flat_dist(a.position, b.position) < a.radius + b.radius + 0.5 and enemy.taunt_by == a and not outside.is_taunted(), "All Hands arrives beside Torque and taunts around Torque")
			check(not syn.has_mark(a, "armed:All Hands:everyone_out"), "rescue charge is spent")
			b.hp = b.max_hp
			b.hp *= 0.2
			check(pair.fires == 1 and is_equal_approx(pair.ready_at, Game.match_time + p.cooldown_s), "rescue respects cooldown")
		"deep_bore":
			enemy.armor = 0.0
			var minion := Minion.new()
			minion.configure("melee", 1)
			Game.world.add_child(minion)
			minion.position = enemy.position + Vector3.BACK * 2.0
			minion.process_mode = Node.PROCESS_MODE_DISABLED
			AbilityRunner.hit(a, minion, 1, a.abilities.R)
			check(pair.fires == 0, "Core Drill on a minion does not arm Deep Bore")
			minion.position = Vector3.BACK * 500.0
			minion.queue_free()
			enemy.cc_immune_time = 1.0
			AbilityRunner.hit(a, enemy, 1, a.abilities.R)
			check(pair.fires == 0, "Core Drill must actually stun")
			enemy.cc_immune_time = 0.0
			AbilityRunner.hit(a, enemy, 1, a.abilities.R)
			check(pair.fires == 1, "successful Core Drill arms the swing")
			check(syn.combo_ready_on(b, enemy), "bots see the armed Deep Bore target during its setup cooldown")
			b.spin = 24.0
			var damage := AbilityRunner.scaled_damage(b, b.abilities.Q) + b.spin
			var extra := unit(enemy.data, 1)
			extra.armor = 0.0
			extra.position = enemy.position
			var hp0 := enemy.hp
			var extra_hp := extra.hp
			AbilityRunner.execute(b, b.abilities.Q, enemy.position)
			check(is_equal_approx(hp0 - enemy.hp, damage * (1.0 + p.bonus_damage_pct / 100.0)) and b.spin == 0.0, "Deep Bore amplifies the swing including all stored spin")
			check(is_equal_approx(extra_hp - extra.hp, damage), "another target in the cone gets the ordinary swing")
			check(not syn.has_mark(b, "armed:Spanner Swing:deep_bore"), "Deep Bore consumes its follow-up")
			AbilityRunner.hit(a, enemy, 1, a.abilities.R)
			check(pair.fires == 1, "Deep Bore respects cooldown")
			Game.match_time = pair.ready_at
			AbilityRunner.hit(a, enemy, 1, a.abilities.R)
			Game.match_time += p.window_s
			check(LoreBondsA.follow_hit(b, enemy, b.abilities.Q).is_empty(), "Deep Bore expires at its window")
			b.die(null)
			Game.match_time = pair.ready_at
			var fires_before: int = pair.fires
			AbilityRunner.hit(a, enemy, 1, a.abilities.R)
			check(pair.fires == fires_before and pair.ready_at == Game.match_time and not syn.has_mark(b, "armed:Spanner Swing:deep_bore"), "dead partner gets no arm, callout or cooldown")
		"doors_shut":
			b.cooldowns.W = 10.0
			b.position.x = p.range_m + 1.0
			syn.on_ability_cast(a, a.abilities.R)
			check(pair.fires == 0 and b.cooldowns.W > 0.0, "distant Red Alert cannot refresh Seal Off")
			b.position.x = p.range_m
			syn.on_ability_cast(a, a.abilities.Q)
			check(pair.fires == 0, "Doors Shut requires Red Alert")
			syn.on_ability_cast(a, a.abilities.R)
			check(pair.fires == 1 and b.cooldowns.W == 0.0, "Red Alert refreshes Seal Off at the boundary")
		"nobody_saw_her":
			var g := b.gold
			syn.on_takedown(a, enemy, [])
			check(pair.fires == 0, "unrelated killer cannot earn rival reward")
			syn.on_takedown(a, b, [])
			var buff: Dictionary = b.timed_stats.values()[0] if not b.timed_stats.is_empty() else {}
			check(b.gold == g + p.bonus_gold and not buff.is_empty() and is_equal_approx(buff.stats.move_speed_pct, p.move_speed_pct / 100.0) and is_equal_approx(buff.until, Game.match_time + p.duration_s), "opposing rival earns gold and the timed move speed buff")
		"resupply_run", "seal_the_seam", "hauled_out", "found_her":
			var key := "W" if id == "seal_the_seam" else "Q"
			a.cooldowns[key] = 12.0
			b.position.x = p.range_m + 1
			b.hp = b.max_hp * 0.1
			check(pair.fires == 0, id + " requires range")
			b.hp = b.max_hp
			b.position.x = 2
			b.hp = b.max_hp * float(p.health_threshold_pct) / 100.0
			check(pair.fires == 0, id + " requires strictly below threshold")
			b.hp = b.max_hp * 0.1
			match id:
				"resupply_run":
					AbilityRunner.execute(a, a.abilities.Q, b.position)
					check(is_equal_approx(b.shield, p.shield) and a.cooldowns.Q == 0, "Tow Cable refreshed and shielded")
				"seal_the_seam":
					AbilityRunner.execute(a, a.abilities.W, b.position)
					check(is_equal_approx(b.shield_time, a.abilities.W.duration + p.extra_duration_s) and a.cooldowns.W == 0, "Seal Off duration and refresh")
				"hauled_out":
					var shot := Skillshot.new()
					shot.setup(a, Vector3.RIGHT, 0, 20, 9, 0.6, a.abilities.Q)
					Game.world.add_child(shot)
					shot._process(0.12)
					check(is_equal_approx(b.shield, p.shield) and b.knocked, "Tow Line catches its partner")
				"found_her":
					check(LoreBondsB.absorb_shards(b, p.shard_shield) == 0 and LoreBondsB.absorb_shards(b, p.shard_shield + 1) == 1, "two shards absorb specified damage")
			b.hp = b.max_hp
			b.hp = b.max_hp * 0.1
			check(pair.fires == 1, id + " cooldown")
			if id == "resupply_run":
				Game.match_time = pair.ready_at + 1
				b.hp = b.max_hp
				b.hp = b.max_hp * 0.1
				Game.match_time += 600
				check(syn.has_mark(a, "armed:Tow Cable:" + id), "unspent rescue survives elapsed time")
				syn.arm(a, "Unrelated", "other", INF)
				b.die(null)
				check(not syn.has_mark(a, "armed:Tow Cable:" + id) and not a.has_meta("bond_rescue"), "partner death cancels its rescue arm and bot order")
				check(syn.has_mark(a, "armed:Unrelated:other"), "partner death preserves unrelated arms")
				a.die(null)
				check(not a.has_meta("bond_marks"), "rescuer death clears its own arms")
		"kill_count":
			syn.on_damage_dealt(a, enemy, 1)
			syn.on_damage_dealt(b, enemy, 1)
			var gold0 := b.gold
			enemy.death_finisher = a
			syn.on_takedown(enemy, b, [a])
			check(b.gold == gold0, "credited kill without final hit earns no tally")
			enemy.death_finisher = b
			syn.on_takedown(enemy, b, [a])
			check(b.gold == gold0 + p.bonus_gold, "final hitter receives bounty")
			Game.match_time += p.window_s
			syn.on_takedown(enemy, a, [b])
			check(pair.fires == 1, "expired hits do not count")
			syn.on_damage_dealt(a, enemy, 1)
			enemy.die(null)
			enemy._respawn()
			syn.on_damage_dealt(b, enemy, 1)
			enemy.death_finisher = b
			syn.on_takedown(enemy, b, [])
			check(pair.fires == 1 and not syn.has_mark(enemy, "kill_count:" + str(b.get_instance_id())), "old-life damage cannot award another tally")
		"same_shift":
			syn.on_damage_dealt(a, enemy, 1)
			syn.on_damage_dealt(b, enemy, 1)
			var damage := enemy.take_damage(100, a, Unit.DMG_TRUE)
			check(is_equal_approx(damage, 100 + p.damage_taken_pct), "Riveted damage increase")
			enemy.die(null)
			check(not syn.has_mark(enemy, "riveted"), "Riveted clears on death")
		"crack_and_go":
			b.cooldowns.Q = 12
			AbilityRunner.hit(a, enemy, 1, a.abilities.R)
			check(b.cooldowns.Q == 0, "Core Drill refreshes Breaching Charge")
			enemy.stun_time = 0
			AbilityRunner.hit(b, enemy, 1, b.abilities.Q)
			check(is_equal_approx(enemy.stun_time, b.abilities.Q.stun_duration + p.extra_stun_s), "follow-up adds stun")
		"hook_and_haul":
			AbilityRunner._repulse(b, b.abilities.R)
			check(is_equal_approx(LoreBondsB.hit_bonus(a, enemy, a.abilities.Q, 100), 100 + p.bonus_damage_pct), "marked target empowers Heave")
		"still_point":
			OrbitKit._lock_point(a, a.abilities.Q, b.position, Vector3.RIGHT)
			var zone = Game.world.get_children().filter(func(n): return n is AreaEffect)[0]
			var copy := LoreBondsB.anchor_drop(b, zone.position, b.abilities.E)
			check(is_equal_approx(copy.stun_duration, b.abilities.E.stun_duration + p.extra_stun_s), "Anchor Drop inside Lock Point")
		"scholar_and_core":
			var field := FieldEffect.new()
			field.setup(b, 0, b.abilities.Q.duplicate())
			field.ability.delay = 0
			Game.world.add_child(field)
			var pull := AreaEffect.new()
			pull.setup(a, 0, 5, 0, a.abilities.E)
			Game.world.add_child(pull)
			enemy.position.x = 2
			var second := unit(enemy.data, enemy.team)
			second.position.x = -2
			var outside := unit(enemy.data, enemy.team)
			outside.position.x = 30
			pull._pull_to_center([outside, enemy, second])
			check(is_equal_approx(enemy.root_until - Game.match_time, p.root_s) and is_equal_approx(second.root_until, enemy.root_until), "one Attract roots every target pulled into Grav Well")
			check(pair.fires == 1 and is_equal_approx(pair.ready_at, Game.match_time + p.cooldown_s) and outside.root_until == 0, "one cooldown per pull and no root outside the well")
			second.root_until = 0
			pull._pull_to_center([second])
			check(second.root_until == 0 and pair.fires == 1, "next pull on cooldown cannot root")
		"immovable":
			var result = LoreBondsB.collapse_destination(a)
			check(result == b and is_equal_approx(b.damage_cut, -p.damage_taken_pct / 100), "collapse centers on protected Ferrite")
		"debris_rights":
			var field := FieldEffect.new()
			field.setup(b, 0, b.abilities.W)
			Game.world.add_child(field)
			var piece := Pickup.new()
			b.mana -= 20
			var mana0 := b.mana
			LoreBondsB.scrap_crossing(piece, a, Vector3.LEFT * 4, Vector3.RIGHT * 4)
			LoreBondsB.scrap_crossing(piece, a, Vector3.ZERO, Vector3.RIGHT)
			check(is_equal_approx(a.shield, p.shield_per_piece) and is_equal_approx(b.mana - mana0, p.mana_refund_per_piece) and pair.fires == 1, "one reward per crossing piece")
			piece.free()
		"feeding_ground":
			a.roche_tether = enemy
			a.roche_tether_left = a.abilities.E.duration
			a.roche_tether_tick = 0
			enemy.shield = 100
			RocheKit._tick_tether(a, 0.01)
			b.hp -= 100
			var hp0 := b.hp
			LoreBondsB.beam_heal(b, enemy, 100)
			check(is_equal_approx(b.hp - hp0, p.heal_pct_of_damage), "beam heals on drained enemy")
		"escort_chain":
			var other := unit(enemy.data, enemy.team)
			other.position = enemy.position + Vector3.RIGHT
			b.cooldowns.Q = 12.0
			enemy.cc_immune_time = 1.0
			AbilityRunner.hit(a, enemy, 1.0, a.abilities.E)
			check(b.cooldowns.Q == 12.0 and pair.fires == 0, "immune target cannot set up Escort Chain")
			enemy.cc_immune_time = 0.0
			AbilityRunner.hit(a, enemy, 1.0, a.abilities.E)
			check(b.cooldowns.Q == 0.0 and enemy.is_stunned(), "Anchor Drop refreshes Hitch Chain on stun")
			CouplerKit.hitch(b, other)
			check(b.coupler.links.size() == 1 and is_equal_approx(b.coupler.links[0].left, CouplerKit.LINK_TIME + p.extra_link_s), "Hitch Chain extends the marked link")
			CouplerKit.hitch(b, enemy)
			check(is_equal_approx(b.coupler.links[0].left, CouplerKit.LINK_TIME + p.extra_link_s), "ordinary refresh preserves longer link")
			b.coupler.remove(b, b.coupler.links[0])
			CouplerKit.hitch(b, enemy)
			check(is_equal_approx(b.coupler.links[0].left, CouplerKit.LINK_TIME), "extension is consumed once")
		"sleepers_spring":
			var field := FieldEffect.new()
			field.setup(a, 0.0, a.abilities.W)
			Game.world.add_child(field)
			field.position = enemy.position
			var event := {"kind": "crust", "pos": enemy.position}
			var before_hp := enemy.hp
			b.geyser.resolve(b, event)
			var normal := before_hp - enemy.hp
			check(pair.fires == 0, "unformed Cryo Field does not empower Thin Crust")
			field._time = field.ability.delay
			before_hp = enemy.hp
			var knockups := b.stats.geyser_knockups.size()
			b.geyser.resolve(b, event)
			check(is_equal_approx(before_hp - enemy.hp, normal * (1 + p.bonus_damage_pct / 100.0)), "eruption gains damage inside Cryo Field")
			check(is_equal_approx(enemy.slow_pct, p.slow_pct / 100.0) and is_equal_approx(enemy.slow_time, enemy.cc_duration(p.slow_time_s)), "eruption applies the specified slow")
			check(b.stats.geyser_knockups.size() == knockups, "empowered eruption respects the normal knock-up cap")
			before_hp = enemy.hp
			b.geyser.resolve(b, event)
			check(pair.fires == 1 and is_equal_approx(before_hp - enemy.hp, normal), "successive eruptions respect the cooldown")
		"the_thaw":
			var gold0 := b.gold
			var haste := b.ability_haste
			syn.on_takedown(a, enemy, [])
			check(pair.fires == 0, "unrelated takedown gives no rivalry reward")
			syn.on_takedown(a, enemy, [b])
			check(b.gold == gold0 + p.bonus_gold and is_equal_approx(b.ability_haste - haste, p.ability_haste), "rival assist grants gold and haste")
		"same_wrecks":
			var gold0 := a.gold
			var haste := a.ability_haste
			syn.on_takedown(b, a, [])
			check(a.gold == gold0 + p.bonus_gold and is_equal_approx(a.ability_haste - haste, p.ability_haste), "rival gold and haste")
			Game.team_count = 3
			var mirror := unit(b.data, 2)
			syn.rebuild()
			var mirror_pair := syn.find_bond(mirror, id)
			check(not mirror_pair.is_empty() and mirror_pair.a == a and mirror_pair.b == mirror, "third team mirror forms its own rivalry")
			syn.on_takedown(mirror, a, [])
			check(pair.fires == 1 and mirror_pair.get("fires", 0) == 1, "each opposing rival has an independent reward")
			mirror.free()
		"apprentices_tail":
			a.belt.lend(b, a.abilities.W.duration)
			var copy := LoreBondsB.long_burn(b, b.abilities.R)
			check(is_equal_approx(copy.trail_duration, b.abilities.R.trail_duration * (1.0 + p.long_burn_duration_pct / 100)), "belt extends Long Burn trail")
		"through_the_storm":
			var storm := AllyStorm.new()
			storm.caster = a
			storm.target = a
			storm.ability = a.abilities.W
			Game.world.add_child(storm)
			storm._tick()
			storm._tick()
			check(pair.fires == 1 and is_equal_approx(b.haste_time, p.duration_s), "one haste per entry")
		"yard_and_builder":
			TrussKit._build_turret(b, b.abilities.Q, a.position)
			var turret = TrussBuild.of(b, "turret")[0]
			turret.hp -= turret.max_hp * 0.5
			var hp0: float = turret.hp
			var ring := Construct.new()
			ring.kind = "ring"
			ring.caster = a
			ring.ability = a.abilities.R
			Game.world.add_child(ring)
			LoreBondsB.dock_repair(ring, 1.0)
			check(is_equal_approx(turret.hp - hp0, turret.max_hp * p.repair_pct_max_health_per_s / 100) and is_equal_approx(turret.damage_cut, -p.damage_taken_pct / 100), "Dry Dock repairs and protects turret")
			# Without the ring, Drydock coming by the turret gives it a timed repair burst.
			ring.free()
			turret.set_meta("dock_ring_at", -1.0)
			syn.find_bond(a, id).ready_at = 0.0
			a.position = turret.position + Vector3.RIGHT * (p.yard_range_m - 1.0)
			var yard: LoreBondsB = null
			for child in syn.get_children():
				if child is LoreBondsB:
					yard = child
			var hp1: float = turret.hp
			yard._process(1.0)
			check(turret.hp > hp1, "Drydock beside a turret starts a repair burst")
			Game.match_time += p.burst_s + 1.0
			turret.hp = turret.max_hp * 0.5
			yard._process(1.0)
			check(is_equal_approx(turret.hp, turret.max_hp * 0.5), "the burst ends and waits out its cooldown")
			turret._simulate(1.5)
			check(turret.damage_cut == 0.0, "the burst's damage cut runs out")
			Game.match_time += p.cooldown_s
			a.position = turret.position + Vector3.RIGHT * (p.yard_range_m + 3.0)
			yard._process(1.0)
			check(is_equal_approx(turret.hp, turret.max_hp * 0.5), "Drydock out of range does not repair")
	check(events.has([id, s.trigger]), id + " emits its template")
	b.team = 0 if s.trigger == "rival" else 1
	syn.rebuild()
	check(syn.find_bond(a, id).is_empty(), id + " rejects wrong team")
	Game.fx.disconnect(capture)
	Game.world.free()
	Game.reset()
	return failed == before


func _blast_and_bore(pair: Dictionary) -> void:
	var p: Dictionary = pair.data.params
	var minion := Minion.new()
	minion.configure("melee", enemy.team)
	Game.world.add_child(minion)
	minion.take_damage(1, b, Unit.DMG_TRUE)
	minion.take_damage(1, a, Unit.DMG_TRUE)
	check(pair.fires == 0, "Blast and Bore only cracks Voyagers")
	var other := unit(load("res://data/glass.tres"), enemy.team)
	enemy.take_damage(1, a, Unit.DMG_TRUE)
	other.take_damage(1, b, Unit.DMG_TRUE)
	check(pair.fires == 0, "Blast and Bore requires the same enemy")
	Game.match_time += p.window_s + 0.01
	enemy.take_damage(1, b, Unit.DMG_TRUE)
	enemy.take_damage(1, b, Unit.DMG_TRUE)
	check(pair.fires == 0, "one partner and expired hits cannot crack an enemy")
	enemy.take_damage(1, a, Unit.DMG_TRUE)
	var before := enemy.hp
	var preview := enemy.preview_damage(100, b, Unit.DMG_TRUE)
	enemy.take_damage(100, b, Unit.DMG_TRUE)
	check(pair.fires == 1 and is_equal_approx(preview, 108) and is_equal_approx(before - enemy.hp, preview), "Cracked amplifies preview and actual damage")
	Game.match_time += p.duration_s
	check(is_equal_approx(enemy.preview_damage(100, b, Unit.DMG_TRUE), 100), "Cracked ends after three seconds")
	enemy.take_damage(1, a, Unit.DMG_TRUE)
	enemy.take_damage(1, b, Unit.DMG_TRUE)
	check(pair.fires == 1, "Blast and Bore respects its cooldown")
	Game.match_time += p.cooldown_s - p.duration_s
	enemy.take_damage(1, a, Unit.DMG_TRUE)
	enemy.take_damage(1, b, Unit.DMG_TRUE)
	check(pair.fires == 2, "Blast and Bore works in either order")


func _cold_open(pair: Dictionary) -> void:
	var other := unit(load("res://data/glass.tres"), enemy.team)
	other.position = enemy.position + Vector3.BACK * 2.5
	enemy.hp = 3000.0
	enemy.max_hp = 3000.0
	var q: AbilityData = b.abilities.Q
	var before := enemy.hp
	AirlockKit.cast(b, q, enemy.position, Vector3.RIGHT)
	var base := before - enemy.hp
	check(base > 0 and not AirlockKit.cut_off(b, enemy) and enemy.slow_time == 0, "grouped target receives an ordinary Pressure Cut")
	KlaxonKit.taunt(a, other, 1.0)
	AirlockKit.cast(b, q, enemy.position, Vector3.RIGHT)
	check(pair.fires == 0, "Pressure Cut must hit the taunted target")
	enemy.cc_immune_time = 1.0
	KlaxonKit.taunt(a, enemy, 1.0)
	enemy.cc_immune_time = 0.0
	AirlockKit.cast(b, q, enemy.position, Vector3.RIGHT)
	check(pair.fires == 0, "rejected taunts do not arm Cold Open")
	KlaxonKit.taunt(a, enemy, 1.0)
	Game.match_time += pair.data.params.window_s
	AirlockKit.cast(b, q, enemy.position, Vector3.RIGHT)
	check(pair.fires == 0, "Cold Open expires after its setup window")
	KlaxonKit.taunt(a, other, 1.0)
	KlaxonKit.taunt(a, enemy, 1.0)
	before = enemy.hp
	AirlockKit.cast(b, q, enemy.position, Vector3.RIGHT)
	var taunted_damage := base * (1.0 + a.data.passive.amount) # Klaxon also grants Drawn Fire.
	var expected := taunted_damage * (1.0 + float(pair.data.params.bonus_damage_pct) / 100.0) * (1.0 + b.data.passive.amount)
	check(pair.fires == 1 and is_equal_approx(before - enemy.hp, expected) and enemy.slow_time > 0, "Cold Open applies bonus damage, Cut Off and its slow")
	check(not AirlockKit.cut_off(b, enemy), "the forced isolation only applies to that Pressure Cut")
	check(not syn.combo_ready_on(b, other), "a second marked target is unavailable while the bond cools down")
	before = enemy.hp
	KlaxonKit.taunt(a, enemy, 1.0)
	AirlockKit.cast(b, q, enemy.position, Vector3.RIGHT)
	check(pair.fires == 1 and is_equal_approx(before - enemy.hp, taunted_damage), "Cold Open cannot fire during cooldown")
	Game.match_time = pair.ready_at - 1.0
	KlaxonKit.taunt(a, enemy, 1.0)
	check(not syn.combo_ready_on(b, enemy), "a late-cooldown taunt cannot prime the next combo")
	Game.match_time = pair.ready_at
	AirlockKit.cast(b, q, enemy.position, Vector3.RIGHT)
	check(pair.fires == 1, "cooldown expiry cannot revive a rejected setup")
	KlaxonKit.taunt(a, enemy, 1.0)
	check(syn.combo_ready_on(b, enemy), "a fresh taunt arms the combo after cooldown")
	AirlockKit.cast(b, q, enemy.position, Vector3.RIGHT)
	check(pair.fires == 2, "fresh setup fires after cooldown")
