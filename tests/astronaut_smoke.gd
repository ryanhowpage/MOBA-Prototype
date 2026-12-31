extends Node
## Headless test for Astronaut's kit. Run from the project folder:
##   godot --headless --path . res://tests/astronaut_smoke.tscn
## 1. Safety Tether leashes the enemy it pulls: straying past 6 m snaps the
##    line and stuns them; staying close or waiting it out doesn't.
## 2. Momentum Shot stuns briefly in the open, and longer when it pins the
##    target into a second enemy (both stunned) or the map's edge.
## 3. Lifeline reels a stunned ally in and shields them.
## 4. Field Samples: they drift in on schedule near Astronaut, only his team
##    sees them, only he collects them (not allies or enemies), each gives
##    XP and a Sample Rush stack whose time and speed grow if he chains
##    another before it wears off, at most 3 lie around,
##    each lengthens Safety Tether (capped), and the 10 and 20 sample
##    milestones make Lifeline heal and cut Slingshot Corridor's cooldown.
##    Charged Glove grows with samples and slows. Bot Astronauts walk over
##    their samples; other bots leave them be.
## 5. Slingshot Corridor: Astronaut and enemies ride it to the far end,
##    allies come out faster; talents make it allies-only and add a Zero-G
##    pulse; Backstop pins against a tower; Sample Survey speeds samples up.
## 6. Online: samples go only to their team, the sample count and the
##    corridor reach the client, and so do Sample Rush stacks.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0
var astro
var bloom
var flashpoint
var coil


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _place(u, pos: Vector3) -> void:
	# A unit left near a tower by an earlier check can die before the next
	# one (Coil did, about 1 run in 4): bring it back first.
	if not u.alive and u.has_method("revive_now"):
		u.revive_now()
	u.global_position = pos
	u._last_pos = pos
	u.stop()
	u.knocked = false
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.leash_time = 0.0
	u.leash_by = null
	u.hp = u.max_hp
	u.shield = 0.0


## Minions and towers would get in the way of the shots: clear the minions.
func _clear_minions() -> void:
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()


func _ready_all() -> void:
	astro.mana = astro.max_mana
	for k in astro.cooldowns:
		astro.cooldowns[k] = 0.0
	for k in astro.charges:
		astro.charges[k] = astro.abilities[k].charges


## The longest stun `u` shows over `seconds`.
func _max_stun(u, seconds: float) -> float:
	var best := 0.0
	var until := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		best = maxf(best, u.stun_time)
		await get_tree().process_frame
	return best


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var astro_data: ChampionData = load("res://data/astronaut.tres")
	setup.blue_team = [astro_data, load("res://data/bloom.tres")]
	setup.red_team = [load("res://data/flashpoint.tres"), load("res://data/coil.tres")]
	Game.picked_champion = astro_data
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	OpenDeck.clear()
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	astro = _champ(Game.TEAM_BLUE, "astronaut.tres")
	bloom = _champ(Game.TEAM_BLUE, "bloom.tres")
	flashpoint = _champ(Game.TEAM_RED, "flashpoint.tres")
	coil = _champ(Game.TEAM_RED, "coil.tres")
	_check(astro != null and bloom != null and flashpoint != null and coil != null, "Voyagers spawned")
	if astro == null or bloom == null or flashpoint == null or coil == null:
		return
	_check(astro.model != null, "Astronaut has his own model")
	for i in 17:
		astro.gain_xp(astro.xp_to_next())
	astro.skill_points = 20
	for k in astro.ability_order:
		while astro.order_level_ability(k):
			pass
	_check(astro.level == 18 and astro.ability_rank("R") == 3, "Astronaut at level 18, every ability at max rank")
	_clear_minions()
	await _tether()
	await _pin()
	await _lifeline()
	await _samples()
	await _charged_glove()
	await _corridor()
	await _corridor_into_edge()
	await _talents()
	await _bot_collects()
	_online()


# ---------------------------------------------------------------- tether

func _tether() -> void:
	print("\n== Safety Tether")
	var me := Vector3(0, 0, -4)
	_place(astro, me)
	_place(flashpoint, me + Vector3(6, 0, 0))
	_place(coil, Vector3(-30, 0, -8))
	_ready_all()
	_check(astro.cast("Q", flashpoint.global_position), "Safety Tether cast")
	await _wait(0.7)
	var q: AbilityData = astro.abilities["Q"]
	_check(flashpoint.leash_time > 0.0 and flashpoint.leash_by == astro, "the enemy hit is leashed to Astronaut (%.1f s left)" % flashpoint.leash_time)
	_check(StatusFx.active(flashpoint).has("leashed"), "the leash shows as a status")
	_check(astro.global_position.distance_to(flashpoint.global_position) < 3.5, "and pulled 4 m in (%.1f m away)" % Game.flat_dist(astro.global_position, flashpoint.global_position))
	flashpoint.stun_time = 0.0
	flashpoint.global_position = astro.global_position + Vector3(5.0, 0, 0)
	await _frames(3)
	_check(flashpoint.stun_time <= 0.0 and flashpoint.leash_time > 0.0, "within 6 m: no snap")
	flashpoint.global_position = astro.global_position + Vector3(7.5, 0, 0)
	await _frames(2)
	_check(flashpoint.stun_time > q.leash_stun - 0.1 and flashpoint.leash_time <= 0.0, "past 6 m the line snaps: stunned %.2f s (rank 4: %.2f)" % [flashpoint.stun_time, q.leash_stun])
	_check(absf(q.leash_stun - 1.05) < 0.01, "snap stun grows with rank to 1.05 s")
	# A leash that runs out does nothing.
	_place(flashpoint, me + Vector3(6, 0, 0))
	_ready_all()
	astro.cast("Q", flashpoint.global_position)
	await _wait(0.7)
	_check(flashpoint.leash_time > 0.0, "leashed again")
	flashpoint.stun_time = 0.0
	await _wait(q.leash_duration + 0.1)
	flashpoint.global_position = astro.global_position + Vector3(8.0, 0, 0)
	await _frames(2)
	_check(flashpoint.stun_time <= 0.0 and flashpoint.leash_time <= 0.0, "after %.0f s the leash is gone and walking away is safe" % q.leash_duration)


# ---------------------------------------------------------------- pin

func _pin() -> void:
	print("\n== Momentum Shot")
	var e: AbilityData = astro.abilities["E"]
	var me := Vector3(0, 0, -4)
	# In the open: the short stun only.
	_place(astro, me)
	_place(flashpoint, me + Vector3(4, 0, 0))
	_place(coil, Vector3(-30, 0, -8))
	_ready_all()
	var hp0: float = flashpoint.hp
	astro.cast("E", flashpoint.global_position)
	var open := await _max_stun(flashpoint, 0.8)
	_check(flashpoint.hp < hp0, "hits the first enemy (%d -> %d)" % [int(hp0), int(flashpoint.hp)])
	_check(open > 0.6 and open < 0.8, "in the open it stuns %.2f s (0.75)" % open)
	# Into a second enemy: both get the long stun.
	_clear_minions()
	_place(flashpoint, me + Vector3(4, 0, 0))
	_place(coil, me + Vector3(6, 0, 0))
	_ready_all()
	astro.cast("E", flashpoint.global_position)
	var stuns := [0.0, 0.0]
	var until := Time.get_ticks_msec() + 800
	while Time.get_ticks_msec() < until:
		stuns[0] = maxf(stuns[0], flashpoint.stun_time)
		stuns[1] = maxf(stuns[1], coil.stun_time)
		await get_tree().process_frame
	_check(stuns[0] > e.pin_stun - 0.15 and stuns[1] > e.pin_stun - 0.15, "pinned into a second enemy: both stunned (%.2f and %.2f s, rank 4: %.2f)" % [stuns[0], stuns[1], e.pin_stun])
	# Into the map's edge.
	var edge_z: float = Game.map_half.y
	_place(astro, Vector3(0, 0, edge_z - 7.0))
	_place(flashpoint, Vector3(0, 0, edge_z - 2.5))
	_place(coil, Vector3(-30, 0, -8))
	_ready_all()
	astro.cast("E", flashpoint.global_position)
	var wall := await _max_stun(flashpoint, 0.8)
	_check(wall > e.pin_stun - 0.15, "pinned against the edge of the map: stunned %.2f s" % wall)


# ---------------------------------------------------------------- lifeline

func _lifeline() -> void:
	print("\n== Lifeline")
	var me := Vector3(0, 0, -4)
	_place(astro, me)
	_place(bloom, me + Vector3(0, 0, 7))
	_place(flashpoint, Vector3(30, 0, -8))
	bloom.apply_stun(3.0)
	_ready_all()
	var gap0 := Game.flat_dist(astro.global_position, bloom.global_position)
	_check(astro.cast("W", bloom.global_position), "Lifeline cast on a stunned ally")
	_check(bloom.shield > 100.0, "the ally is shielded (%d)" % int(bloom.shield))
	await _wait(0.7)
	var gap1 := Game.flat_dist(astro.global_position, bloom.global_position)
	_check(gap1 < gap0 * 0.45, "and reeled in while stunned (%.1f -> %.1f m)" % [gap0, gap1])
	bloom.global_position = Vector3(30, 0, 8)
	_ready_all()
	_check(not astro.cast("W", bloom.global_position) and astro.cooldowns["W"] == 0.0, "with no ally in range it doesn't cast or spend its cooldown")


# ---------------------------------------------------------------- samples

func _samples() -> void:
	print("\n== Field Samples")
	var p: PassiveData = astro.data.passive
	var me := Vector3(-4, 0, -4)
	_place(astro, me)
	_place(bloom, Vector3(-20, 0, 6))
	_place(flashpoint, Vector3(-20, 0, -6))
	_check(astro._sample_next >= p.sample_start, "the first sample is due at %d s or later" % int(p.sample_start))
	# Samples start early in the match, so clear any that already drifted in.
	for old in FieldSample.all():
		old.queue_free()
	_check(FieldSample.count_for(astro) == 0, "none left over before the next is due")
	astro._sample_next = Game.match_time
	await _frames(3)
	var all := FieldSample.all()
	_check(FieldSample.count_for(astro) == 1, "a sample drifts in when it is due")
	if all.is_empty():
		return
	var s: FieldSample = all[0]
	_check(s.team == astro.team and Game.flat_dist(s.global_position, me) <= p.sample_radius + 0.7, "on his team, within %d m of him (%.1f m)" % [int(p.sample_radius), Game.flat_dist(s.global_position, me)])
	_check(absf(astro._sample_next - Game.match_time - p.sample_interval) < 0.5, "the next one is due %d s later" % int(p.sample_interval))
	_check(s.shown(), "his team sees it")
	var real_player = Game.player
	Game.player = flashpoint
	_check(not s.shown(), "the other team doesn't")
	Game.player = real_player
	await _wait(FieldSample.DRIFT + 0.1)
	# An enemy walking over it leaves it be.
	flashpoint.global_position = s.global_position
	await _frames(3)
	_check(is_instance_valid(s) and astro.samples_collected == 0, "an enemy can't collect it")
	flashpoint.global_position = Vector3(-20, 0, -6)
	var range0: float = astro.abilities["Q"].cast_range
	bloom.global_position = s.global_position
	await _frames(3)
	_check(is_instance_valid(s) and astro.samples_collected == 0, "an ally can't collect it")
	bloom.global_position = Vector3(-20, 0, 6)
	var xp0: float = astro.xp
	var lvl0: int = astro.level
	var speed0: float = astro.current_move_speed()
	astro.global_position = s.global_position
	await _frames(3)
	_check(not is_instance_valid(s) or s.is_queued_for_deletion(), "Astronaut walking over it collects it")
	_check(astro.samples_collected == 1, "Astronaut has 1 sample")
	_check(astro.level > lvl0 or absf(astro.xp - xp0 - p.sample_xp) < 0.01, "it grants him %d XP (%.0f -> %.0f)" % [int(p.sample_xp), xp0, astro.xp])
	_check(astro.sample_rush_stacks == 1 and absf(astro.sample_rush_left - p.sample_rush_duration) < 0.2, "and a Sample Rush stack for %.0f s (%.1f s)" % [p.sample_rush_duration, astro.sample_rush_left])
	_check(absf(astro.current_move_speed() - speed0 * (1.0 + p.sample_rush_move_pct)) < 0.01, "+%d%% move speed (%.2f -> %.2f)" % [roundi(p.sample_rush_move_pct * 100.0), speed0, astro.current_move_speed()])
	_check(absf(astro.abilities["Q"].cast_range - range0 - 0.15) < 0.01, "Safety Tether reaches 0.15 m farther (%.2f m)" % astro.abilities["Q"].cast_range)
	# Chaining samples before it wears off adds stacks and time, both capped.
	var left1: float = astro.sample_rush_left
	astro.add_sample()
	_check(astro.sample_rush_stacks == 2 and absf(astro.sample_rush_left - (left1 + p.sample_rush_extend)) < 0.2, "another before it wears off: 2 stacks, %.0f s more (%.1f s)" % [p.sample_rush_extend, astro.sample_rush_left])
	_check(absf(astro.current_move_speed() - speed0 * (1.0 + 2.0 * p.sample_rush_move_pct)) < 0.01, "and +%d%% move speed" % roundi(2.0 * p.sample_rush_move_pct * 100.0))
	for i in 4:
		astro.add_sample()
	_check(astro.sample_rush_stacks == p.sample_rush_max_stacks and astro.sample_rush_left <= p.sample_rush_time_cap + 0.01, "stacks stop at %d and time at %.0f s (%d, %.1f s)" % [p.sample_rush_max_stacks, p.sample_rush_time_cap, astro.sample_rush_stacks, astro.sample_rush_left])
	var srv := DedicatedServer.new()
	var rush: Array = srv._private_state(astro).get("rush", [])
	_check(rush.size() == 2 and int(rush[0]) == astro.sample_rush_stacks, "online, his client is sent the Sample Rush stacks")
	srv.free()
	astro.sample_rush_left = 0.05
	await _wait(0.2)
	_check(astro.sample_rush_stacks == 0 and absf(astro.current_move_speed() - speed0) < 0.01, "when it wears off the stacks and speed are gone")
	astro.add_sample()
	_check(astro.sample_rush_stacks == 1 and absf(astro.sample_rush_left - p.sample_rush_duration) < 0.2, "the next sample starts over at 1 stack")
	astro.sample_rush_left = 0.0
	astro.sample_rush_stacks = 0
	_place(astro, me)
	# At most three on the ground.
	for i in 6:
		astro._sample_next = Game.match_time
		await _frames(2)
	_check(FieldSample.count_for(astro) == p.sample_max, "no more than %d lie around at once (%d)" % [p.sample_max, FieldSample.count_for(astro)])
	for smp in FieldSample.all():
		smp.queue_free()
	astro._sample_next = Game.match_time + 1000.0
	# Milestones and the range cap.
	var w_heal: float = astro.abilities["W"].ally_heal_share
	_check(w_heal == 0.0, "Lifeline doesn't heal before 10 samples")
	while astro.samples_collected < 10:
		astro.add_sample()
	_check(astro.abilities["W"].ally_heal_share > 0.0, "at 10 samples Lifeline also heals")
	var r_cd: float = astro.abilities["R"].cooldown
	while astro.samples_collected < 20:
		astro.add_sample()
	var base_r: AbilityData = astro.base_abilities["R"].at_rank(3)
	_check(absf(astro.abilities["R"].cooldown - (base_r.cooldown - 20.0)) < 0.01 and r_cd > astro.abilities["R"].cooldown, "at 20 samples Slingshot Corridor's cooldown drops 20 s (%d -> %d)" % [int(r_cd), int(astro.abilities["R"].cooldown)])
	while astro.samples_collected < 30:
		astro.add_sample()
	var base_q: AbilityData = astro.base_abilities["Q"]
	_check(absf(astro.abilities["Q"].cast_range - (base_q.cast_range + 3.0)) < 0.01, "Safety Tether's bonus range stops at +3 m (%.2f m)" % astro.abilities["Q"].cast_range)
	_check(absf(p.amount_for(astro) - (20.0 + 6.0 * 30)) < 0.01, "Charged Glove grows 6 per sample (%d)" % int(p.amount_for(astro)))
	# Lifeline heals now.
	_place(astro, Vector3(0, 0, -4))
	_place(bloom, Vector3(0, 0, 3))
	bloom.hp = bloom.max_hp * 0.4
	var hp0: float = bloom.hp
	_ready_all()
	astro.cast("W", bloom.global_position)
	_check(bloom.hp > hp0 + 10.0, "Lifeline heals the ally too (%d -> %d)" % [int(hp0), int(bloom.hp)])


func _charged_glove() -> void:
	print("\n== Charged Glove")
	var p: PassiveData = astro.data.passive
	var me := Vector3(0, 0, -4)
	_place(astro, me)
	_place(flashpoint, me + Vector3(3, 0, 0))
	astro.passive_cooldown_left = 0.0
	astro._charged_bonus = 0.0
	var hp0: float = flashpoint.hp
	astro._release_attack(flashpoint)
	await _wait(0.5)
	var dealt: float = hp0 - flashpoint.hp
	_check(flashpoint.slow_time > 0.0, "the charged attack slows")
	_check(dealt > astro.attack_damage * 0.5 + 60.0, "and hits much harder (%d damage)" % int(dealt))
	_check(absf(astro.passive_cooldown_left - (p.cooldown - 0.5)) < 0.3, "then waits %d s (%.1f left)" % [int(p.cooldown), astro.passive_cooldown_left])
	flashpoint.slow_time = 0.0
	hp0 = flashpoint.hp
	astro._release_attack(flashpoint)
	await _wait(0.5)
	_check(flashpoint.slow_time <= 0.0 and hp0 - flashpoint.hp < dealt * 0.5, "the next attack is a plain one (%d damage)" % int(hp0 - flashpoint.hp))


# ---------------------------------------------------------------- corridor

func _corridor() -> void:
	print("\n== Slingshot Corridor")
	var r: AbilityData = astro.abilities["R"]
	var me := Vector3(-34, 0, -4)
	_place(astro, me)
	_place(bloom, Vector3(-40, 0, 6))
	_place(flashpoint, Vector3(0, 0, 8))
	_place(coil, Vector3(10, 0, 8))
	_ready_all()
	_check(astro.cast("R", me + Vector3(10, 0, 0)), "Slingshot Corridor cast")
	var corridor: CorridorEffect = null
	for n in Game.world.get_children():
		if n is CorridorEffect:
			corridor = n
	_check(corridor != null and absf(corridor.length() - r.cast_range) < 0.5, "a %d m corridor opens (rank 3)" % int(r.cast_range))
	if corridor == null:
		return
	await _wait(0.4)
	_check(astro.knocked and corridor.riders.has(astro), "Astronaut rides it from his own feet")
	_check(not astro.can_cast("Q"), "and can't act while riding")
	await _wait(r.cast_range / r.ride_speed + 0.3)
	_check(not astro.knocked and Game.flat_dist(astro.global_position, corridor.end) < 1.7, "he comes out at the far end")
	_check(astro.haste_time > 0.0 and astro.current_move_speed() > astro.move_speed * 1.2, "allies leaving get 25%% move speed (%.1f -> %.1f)" % [astro.move_speed, astro.current_move_speed()])
	# Immune enemies cannot board; the same enemy can ride when immunity ends.
	flashpoint.cleanse(2.0)
	flashpoint.global_position = corridor.start + corridor.direction() * 1.0
	await _frames(3)
	_check(not flashpoint.knocked and not corridor.riders.has(flashpoint), "an immune enemy stays outside the corridor")
	flashpoint.cc_immune_time = 0.0
	coil.global_position = flashpoint.global_position
	# A slowed rider and a fast one travel at the same fixed speed.
	flashpoint.slow_pct = 0.6
	flashpoint.slow_time = 5.0
	coil.apply_haste(0.5, 0.0, 5.0)
	_check(flashpoint.current_move_speed() < coil.current_move_speed() * 0.5, "one rider is slowed, the other hasted")
	await _frames(3)
	_check(flashpoint.knocked and corridor.riders.has(flashpoint), "an enemy who steps in rides it too")
	_check(coil.knocked, "second enemy boards before cleansing")
	var from_slow: Vector3 = flashpoint.global_position
	var from_fast: Vector3 = coil.global_position
	var t0: float = corridor._time
	await _wait(0.5)
	var took: float = corridor._time - t0
	var slow_spd := Game.flat_dist(from_slow, flashpoint.global_position) / took
	var fast_spd := Game.flat_dist(from_fast, coil.global_position) / took
	_check(absf(slow_spd - r.ride_speed) < 0.7 and absf(fast_spd - r.ride_speed) < 0.7, "both ride at the fixed %.0f m/s (%.2f and %.2f)" % [r.ride_speed, slow_spd, fast_spd])
	coil.cleanse(1.0)
	_check(not coil.knocked, "cleanse stops an enemy corridor ride")
	await _wait(r.cast_range / r.ride_speed + 0.3)
	_check(not flashpoint.knocked and flashpoint.haste_time <= 0.0, "enemies get no speed boost at the end")
	corridor.queue_free()
	await _frames()


## Playtest bug: casting Slingshot Corridor at the map's edge made a corridor
## shorter than its own mouth, so Astronaut landed in the mouth and boarded
## again every frame, frozen in place for the whole 10 s.
func _corridor_into_edge() -> void:
	print("\n== Slingshot Corridor cast into the map's edge")
	var me := Vector3(0, 0, Game.map_half.y - 0.8)
	_place(astro, me)
	_ready_all()
	_check(astro.cast("R", me + Vector3(0, 0, 10)), "Slingshot Corridor cast at the edge")
	var corridor: CorridorEffect = null
	for n in Game.world.get_children():
		if n is CorridorEffect:
			corridor = n
	var held := 0
	for i in 90:
		await get_tree().process_frame
		if astro.knocked:
			held += 1
	_check(held < 30, "Astronaut isn't held in place by his own short corridor (knocked %d of 90 frames)" % held)
	_check(not astro.knocked, "and can act again")
	if corridor != null and is_instance_valid(corridor):
		corridor.queue_free()
	await _frames()


func _talents() -> void:
	print("\n== Talents")
	astro.gain_xp(1.0e6)
	for i in 8:
		astro.gain_xp(astro.xp_to_next())
	astro.skill_points = 4
	# Taut Line, Backstop, Crew Only, Zero-G.
	for i in [0, 1, 0, 0]:
		astro.order_pick_talent(i)
	_check(astro.talent_picks.size() == 4, "took four talents")
	var q: AbilityData = astro.abilities["Q"]
	_check(absf(q.leash_stun - 1.3) < 0.01, "Taut Line: snap stun 1.3 s")
	var r: AbilityData = astro.abilities["R"]
	_check(r.allies_only and r.exit_pulse_radius > 0.0, "Crew Only and Zero-G change Slingshot Corridor")
	_check(AbilityText.effect(r).contains("allies only") and AbilityText.effect(r).contains("stuns enemies"), "the tooltip says so")
	# Allies only, and a Zero-G pulse at the exit.
	var me := Vector3(-34, 0, -4)
	_place(astro, me)
	_place(bloom, me + Vector3(0, 0, 4))
	_place(flashpoint, Vector3(0, 0, 8))
	_ready_all()
	astro.cast("R", me + Vector3(10, 0, 0))
	var corridor: CorridorEffect = null
	for n in Game.world.get_children():
		if n is CorridorEffect:
			corridor = n
	if corridor == null:
		_check(false, "corridor opened")
		return
	_place(coil, corridor.end + Vector3(1.0, 0, 0.5))
	flashpoint.global_position = corridor.start + corridor.direction() * 1.0
	await _frames(3)
	_check(not flashpoint.knocked and not corridor.riders.has(flashpoint), "Crew Only: an enemy can't get in")
	flashpoint.global_position = Vector3(0, 0, 8)
	var coil_stun := await _max_stun(coil, r.cast_range / r.ride_speed + 0.6)
	_check(coil_stun > 0.8, "Zero-G: Astronaut's exit freezes an enemy beside it (%.2f s)" % coil_stun)
	coil.stun_time = 0.0
	bloom.cleanse(2.0)
	bloom.global_position = corridor.start + corridor.direction() * 1.0
	await _frames(3)
	_check(bloom.knocked and corridor.riders.has(bloom), "an immune ally steps in and rides")
	bloom.cleanse(1.0)
	_check(bloom.knocked, "cleanse preserves an allied corridor ride")
	await _wait(r.cast_range / r.ride_speed + 0.4)
	_check(coil.stun_time <= 0.0, "each enemy is frozen once per corridor")
	corridor.queue_free()
	# Backstop: pins against a tower.
	var tower = Game.map_info[Game.TEAM_RED]["outer"]
	var tp: Vector3 = tower.global_position
	_place(astro, tp + Vector3(-7.5, 0, 0))
	_place(flashpoint, tp + Vector3(-3.6, 0, 0))
	_place(coil, Vector3(-30, 0, -8))
	_clear_minions()
	_ready_all()
	astro.cast("E", flashpoint.global_position)
	var e: AbilityData = astro.abilities["E"]
	var stun := await _max_stun(flashpoint, 0.8)
	_check(e.pin_on_towers and stun > e.pin_stun - 0.15, "Backstop: pinned against a tower (%.2f s)" % stun)
	# Force a frame long enough to cross the victim and tower in one step.
	_place(flashpoint, tp + Vector3(-3.6, 0, 0))
	var shot := Skillshot.new()
	shot.setup(astro, Vector3.RIGHT, 0.0, e.speed, e.cast_range, e.width, e)
	Game.world.add_child(shot)
	shot.global_position = tp + Vector3(-7.5, 0, 0)
	shot._process(0.4)
	shot._process(0.4)
	_check(is_equal_approx(flashpoint.stun_time, e.pin_stun), "Backstop sweeps the victim and tower at low frame rates")
	# Sample Survey (the other level 15 option) speeds samples up.
	var survey: TalentOption = astro.talent_tiers()[1].options[0]
	var interval: float = astro.data.passive.sample_interval + float(survey.passive_mods.get("sample_interval", 0.0))
	_check(absf(interval - 17.0) < 0.01, "Sample Survey: samples every 17 s")
	astro.talent_picks[15] = 0
	_check(absf(astro.passive_value("sample_interval") - 17.0) < 0.01, "and the passive uses it once taken")
	astro.talent_picks[15] = 1


func _bot_collects() -> void:
	print("\n== Bots")
	_place(bloom, Vector3(-10, 0, -4))
	_place(flashpoint, Vector3(30, 0, 8))
	_place(coil, Vector3(30, 0, -8))
	var s := FieldSample.drop(astro, 0.0)
	s.global_position = Vector3(-6, 0, -4)
	s._time = FieldSample.DRIFT
	var ai := BotAI.new()
	ai.champ = bloom
	get_tree().current_scene.add_child(ai)
	_check(not ai._try_collect_sample(), "an allied bot leaves Astronaut's sample alone")
	ai.queue_free()
	_place(astro, Vector3(-2, 0, -4))
	var aai := BotAI.new()
	aai.champ = astro
	get_tree().current_scene.add_child(aai)
	_check(aai._try_collect_sample(), "a bot Astronaut heads for his sample")
	var n0: int = astro.samples_collected
	var until := Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < until and is_instance_valid(s):
		aai._try_collect_sample()
		await get_tree().process_frame
	_check(astro.samples_collected == n0 + 1, "and collects it")
	# While rushing, he goes farther for the next one to keep it going.
	var far := FieldSample.drop(astro, 0.0)
	far.global_position = astro.global_position + Vector3(-11, 0, 0)
	far._time = FieldSample.DRIFT
	astro.sample_rush_left = 0.0
	astro.sample_rush_stacks = 0
	_check(not aai._try_collect_sample(), "a sample 11 m off isn't worth it without Sample Rush")
	astro.sample_rush_stacks = 1
	astro.sample_rush_left = 4.0
	_check(aai._try_collect_sample(), "but is while Sample Rush runs")
	far.free()
	astro.sample_rush_left = 0.0
	astro.sample_rush_stacks = 0
	astro.stop()
	aai.queue_free()
	# A bot Astronaut reels in a stunned ally with an enemy on it.
	_place(astro, Vector3(0, 0, -4))
	_place(bloom, Vector3(0, 0, 3))
	_place(flashpoint, Vector3(1, 0, 4))
	bloom.apply_stun(2.0)
	_ready_all()
	var bot := BotAI.new()
	bot.champ = astro
	get_tree().current_scene.add_child(bot)
	await _frames()
	bot.enemy = flashpoint
	_check(bot._try_support() and bloom.shield > 0.0, "a bot Astronaut Lifelines a stunned ally an enemy is on")
	bot.queue_free()


# ---------------------------------------------------------------- online

func _online() -> void:
	print("\n== Online")
	var server := DedicatedServer.new()
	for smp in FieldSample.all():
		smp.free()
	var s := FieldSample.drop(astro, 3.0)
	var blue_peer := {"champ": astro}
	var red_peer := {"champ": flashpoint}
	var blue_props := server._props_for(blue_peer, {})
	var red_props := server._props_for(red_peer, {})
	_check(blue_props.get("samples", []).size() == 1, "Astronaut's team is sent the sample")
	_check(not red_props.has("samples"), "the other team isn't")
	s.free()
	blue_props = server._props_for(blue_peer, {})
	_check(blue_props.has("samples") and blue_props["samples"].is_empty(), "once collected, an empty list clears it on the client")
	_check(not server._props_for(blue_peer, {}).has("samples"), "then nothing more is sent")
	_check(server._private_state(astro).get("samples", -1) == astro.samples_collected, "the sample count goes to his client")
	var c := CorridorEffect.new()
	c.setup(astro, Vector3(0, 0, -4), Vector3(1, 0, 0), astro.abilities["R"])
	Game.world.add_child(c)
	server._new_effects.append(c)
	var fx := server._collect_effects()
	var found := fx.filter(func(e): return e.fx.get("k", "") == "corridor")
	_check(found.size() == 1 and found[0].has("x2"), "the corridor is sent to clients that can see either end")
	c.free()
	server.free()
