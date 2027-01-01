extends Node
## Headless test for the Tachyon, Quasar and Solstice systems (BETA): delayed
## strikes and attack echoes, Pre-fire, backward dashes and blinks with their
## bursts, beams, lenses and the steerable channel beam, Feed, and Day/Night
## stances. Then the online side: the server sends the new effect nodes, a
## client builds visual-only copies, and the new statuses ride the second
## status word. Run from the project folder:
##   godot --headless --path . res://tests/time_light_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0
var _passives: Array = []
var p = null
var ally = null
var enemy = null


## A ClientWorld that never boots (no server to talk to): only its effect
## handler is used.
class FakeClient extends ClientWorld:
	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	Game.fx.connect(func(kind: String, unit, _pos: Vector3, info: Dictionary) -> void:
		if kind == "passive" and unit == p:
			_passives.append(str(info.get("effect", ""))))
	await _tachyon()
	await _quasar()
	await _solstice()
	await _online()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _match(id: String) -> void:
	Game.picked_champion = load("res://data/%s.tres" % id)
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(6)
	# Check base stats and kit effects without Reactor bonuses.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	Game.vision = null
	OpenDeck.clear()
	p = Game.player
	ally = null
	enemy = null
	for u in Game.units:
		if u.is_champion and u != p:
			if u.team == p.team and ally == null:
				ally = u
			elif u.team != p.team and enemy == null:
				enemy = u
	while p.level < 18:
		p.gain_xp(p.xp_to_next())
	p.skill_points = 20
	for k in p.ability_order:
		while p.order_level_ability(k):
			pass
	# Keep the enemy alive and still through every check.
	enemy.max_hp = 100000.0
	enemy.hp = enemy.max_hp
	_reset()


func _reset() -> void:
	_put(p, Vector3(-4, 0, 0))
	_put(ally, Vector3(-4, 0, 6))
	_put(enemy, Vector3(0, 0, 0))
	for u in [p, enemy]:
		u.stun_time = 0.0
		u.slow_time = 0.0
		u.root_until = 0.0
	enemy.hp = enemy.max_hp
	p.mana = p.max_mana
	for k in p.cooldowns:
		p.cooldowns[k] = 0.0
	p.stop()


func _cast(k: String, at: Vector3) -> bool:
	p.cooldowns[k] = 0.0
	p.mana = p.max_mana
	var ok: bool = p.cast(k, at)
	await _frames(2)
	return ok


# ---------------------------------------------------------------- Tachyon

func _tachyon() -> void:
	print("\n== Tachyon")
	await _match("tachyon")
	# Pre-fire: one of the first four attacks lands instantly.
	_passives.clear()
	p.passive_stacks = 0
	p.order_attack(enemy)
	var ok := await _until(func(): return "prefire" in _passives, 8.0)
	_check(ok, "Pre-fire: one attack in four lands instantly")
	p.stop()
	await _wait(0.3)

	# Echo Round: the empowered attack hits again a second later.
	_reset()
	_check(await _cast("Q", enemy.global_position), "Echo Round casts")
	var before: float = enemy.hp
	p.order_attack(enemy)
	ok = await _until(func(): return not _nodes(DelayedStrike).is_empty(), 3.0)
	_check(ok, "the empowered attack leaves an echo following the target")
	var hit_at: float = enemy.hp
	await _until(func(): return _nodes(DelayedStrike).is_empty(), 3.0)
	_check(enemy.hp < hit_at and enemy.hp < before, "the echo hits again (%.0f -> %.0f)" % [hit_at, enemy.hp])
	p.stop()

	# Causality Loop: a tally over the target counts the replays queued on it,
	# rises live and clears once they have all landed.
	_reset()
	AbilityFx.force = true
	_check(await _cast("R", p.global_position), "Causality Loop casts")
	p.order_attack(enemy)
	ok = await _until(func(): return DelayedStrike.queued_on(enemy) >= 1, 3.0)
	_check(ok, "a looped attack queues a replay on the target")
	var tally = enemy.get_node_or_null(LoopTally.NODE_NAME)
	await _frames(1)
	_check(tally is LoopTally and tally._count == DelayedStrike.queued_on(enemy) and tally.text == "×%d" % tally._count,
			"a tally over the target shows the queued count")
	# Another looped attack landing queues one more: the tally counts up live.
	var before_n := DelayedStrike.queued_on(enemy)
	p.spawn_echoes(enemy, 50.0, [[p.replay_ability.replay_share, p.replay_ability.echo_delay, p.replay_ability]])
	await _frames(1)
	_check(is_instance_valid(tally) and tally._count == before_n + 1 and DelayedStrike.queued_on(enemy) == before_n + 1,
			"the count rises live with another queued attack (%d -> %d)" % [before_n, tally._count if is_instance_valid(tally) else -1])
	_check(_nodes(DelayedStrike).all(func(d): return d.loop), "Causality Loop replays are flagged as loop strikes")
	p.stop()
	ok = await _until(func(): return DelayedStrike.queued_on(enemy) == 0 and enemy.get_node_or_null(LoopTally.NODE_NAME) == null, 4.0)
	_check(ok, "the tally clears once the loop resolves")
	AbilityFx.force = false
	await _wait(0.6)

	# Lead Shot: lands after its delay, damages and reveals.
	_reset()
	enemy.revealed_until = 0.0
	_check(await _cast("W", enemy.global_position), "Lead Shot casts")
	var ds := _nodes(DelayedStrike)
	_check(ds.size() == 1 and ds[0].mode == "point", "Lead Shot marks the spot")
	_check(enemy.hp == enemy.max_hp, "nothing lands at once")
	var mark = ds[0] if ds.size() == 1 else null
	await _until(func(): return mark == null or not is_instance_valid(mark) or mark._landed, 3.0)
	await _frames(1)
	_check(enemy.hp < enemy.max_hp, "the strike lands after the delay")
	_check(enemy.revealed_until > Game.match_time, "and reveals the enemy it hit")

	# Step Back: away from the cursor, and the next attack is a Pre-fire.
	_reset()
	var start: Vector3 = p.global_position
	_check(await _cast("E", enemy.global_position), "Step Back casts")
	await _wait(0.5)
	_check(Game.flat_dist(p.global_position, enemy.global_position) > Game.flat_dist(start, enemy.global_position) + 2.0,
		"Step Back dashes away from the cursor (%.1f m back)" % Game.flat_dist(start, p.global_position))
	_check(p.prefire_ready, "and readies an instant Pre-fire shot")

	# Causality Loop: attacks echo for its duration.
	_reset()
	_check(await _cast("R", p.global_position), "Causality Loop casts")
	_check(p.replay_ability != null and p.loop_time > 0.0, "Causality Loop is running (%.1f s)" % p.loop_time)
	_check(StatusFx.extra_flags2(p) & (1 << 24) != 0, "the looping status is in the second status word")
	p.order_attack(enemy)
	ok = await _until(func(): return not _nodes(DelayedStrike).is_empty(), 3.0)
	_check(ok, "an attack during the loop is replayed")
	p.stop()


# ---------------------------------------------------------------- Quasar

func _quasar() -> void:
	print("\n== Quasar")
	await _match("quasar")
	# Pulse: a beam that strikes its line after a short delay.
	_check(await _cast("Q", enemy.global_position), "Pulse casts")
	var beams := _nodes(BeamEffect)
	_check(beams.size() == 1 and not beams[0].channel and beams[0].points.size() == 2, "Pulse is a straight beam")
	await _until(func(): return enemy.hp < enemy.max_hp, 2.0)
	_check(enemy.hp < enemy.max_hp, "Pulse hits the enemy on its line")
	await _wait(0.6)

	# Feed: hits charge the core (one charge per gap), the full core powers the next spell.
	_check(p.passive_stacks >= 1, "a Voyager hit charges the core (%d)" % p.passive_stacks)
	p.passive_stacks = 3
	p.fed_full = 1.0
	_check(StatusFx.extra_flags2(p) & (1 << 25) != 0, "a full core is in the second status word")
	_reset()
	_passives.clear()
	_check(await _cast("Q", enemy.global_position), "Pulse casts on a full core")
	_check("core_spent" in _passives and p.passive_stacks == 0 and p.fed_full == 0.0, "the full core is spent on it")
	await _wait(1.0)

	# Lensing: the next Pulse bends at the lens.
	_reset()
	var lens_at: Vector3 = p.global_position + Vector3(2.0, 0, 3.0)
	_check(await _cast("W", lens_at), "Lensing casts")
	var lenses := _nodes(LensEffect)
	_check(lenses.size() == 1, "a lens is placed")
	await _until(func(): return lenses[0].is_ready(), 2.0)
	_check(await _cast("Q", enemy.global_position), "Pulse casts with a lens out")
	beams = _nodes(BeamEffect).filter(func(b): return b.points.size() == 3)
	_check(beams.size() == 1, "Pulse bends at the lens (three points)")
	_check(_nodes(LensEffect).filter(func(l): return l.is_ready()).is_empty(), "the lens is used up")
	await _wait(1.0)

	# Recoil: blinks backward, bursting where she stood.
	_reset()
	_put(enemy, p.global_position + Vector3(1.0, 0, 0))
	var start: Vector3 = p.global_position
	_check(await _cast("E", enemy.global_position), "Recoil casts")
	await _wait(0.6)
	_check(Game.flat_dist(p.global_position, enemy.global_position) > Game.flat_dist(start, enemy.global_position) + 2.0, "Recoil blinks away from the cursor")
	_check(enemy.hp < enemy.max_hp, "and the burst where she left hits the enemy beside her")

	# Quasar: the steerable channel beam.
	_reset()
	_check(await _cast("R", enemy.global_position), "Quasar casts")
	_check(p.is_beam_channeling(), "she is channeling")
	_check(not p.can_cast("Q"), "and can't cast while channeling")
	beams = _nodes(BeamEffect).filter(func(b): return b.channel)
	_check(beams.size() == 1, "a channel beam is out")
	await _until(func(): return enemy.hp < enemy.max_hp, 2.0)
	_check(enemy.hp < enemy.max_hp, "the beam burns the enemy in front of her")
	var aim: Vector3 = p.global_position + Vector3(0, 0, 10)
	p.order_move(aim)
	_check(p.beam_aim.distance_to(aim) < 0.01 and Game.flat_dist(p.global_position, Vector3(-4, 0, 0)) < 0.1, "a move order steers the beam instead of moving her")
	var d0: Vector3 = beams[0].dir
	await _wait(0.5)
	_check(beams[0].dir.angle_to(d0) > 0.05, "the beam turns toward the cursor")
	p.stun_time = 0.5
	await _frames(3)
	_check(not p.is_beam_channeling(), "a stun ends the channel")
	await _wait(0.6)


# ---------------------------------------------------------------- Solstice

func _solstice() -> void:
	print("\n== Solstice")
	await _match("solstice")
	_check(p.stance_name() == "day", "Solstice starts in Day")
	# Day Sunbolt: damage, no slow.
	_check(await _cast("Q", enemy.global_position), "Day Sunbolt casts")
	await _until(func(): return enemy.hp < enemy.max_hp, 2.0)
	var day_dmg: float = enemy.max_hp - enemy.hp
	_check(day_dmg > 0.0 and enemy.slow_time <= 0.0, "Day Sunbolt hits for %.0f without a slow" % day_dmg)

	# Twilight: blink, burst where she lands, swap to Night.
	_reset()
	_put(enemy, p.global_position + Vector3(4.0, 0, 0))
	_passives.clear()
	_check(await _cast("E", enemy.global_position), "Twilight casts")
	await _wait(0.5)
	_check(p.stance_name() == "night" and "night" in _passives, "Twilight swaps to Night")
	_check(StatusFx.extra_flags2(p) & (1 << 26) != 0, "Night is in the second status word")
	_check(enemy.hp < enemy.max_hp, "Twilight's landing burst hits the enemy there")

	# Night Sunbolt: less damage, a slow.
	_reset()
	_check(await _cast("Q", enemy.global_position), "Night Sunbolt casts")
	await _until(func(): return enemy.hp < enemy.max_hp, 2.0)
	var night_dmg: float = enemy.max_hp - enemy.hp
	_check(night_dmg > 0.0 and night_dmg < day_dmg and enemy.slow_time > 0.0, "Night Sunbolt hits for %.0f and slows" % night_dmg)

	# Night Noon roots.
	_reset()
	_check(await _cast("W", enemy.global_position), "Night Noon casts")
	await _until(func(): return enemy.is_rooted(), 2.0)
	_check(enemy.is_rooted(), "Night Noon roots")

	# Solstice: both at once.
	_reset()
	_check(await _cast("R", p.global_position), "Solstice casts")
	_check(p.stance_name() == "dual" and p.dual_time > 0.0, "she is in Day and Night at once")
	_check(StatusFx.extra_flags2(p) & (1 << 27) != 0, "dual stance is in the second status word")
	# Corona: shield, NRG and cooldown reduction for the stance.
	_check(p.shield >= 120.0, "Corona gives at least a 120 shield (%.0f)" % p.shield)
	_check(p.timed_stats.has("solstice_corona") and is_equal_approx(p.ability_haste, 100.0 / 9.0) , "Corona adds NRG and 10%% shorter cooldowns (haste %.2f)" % p.ability_haste)
	_check(is_equal_approx(p.cooldown_after_haste(p.abilities.Q), p.abilities.Q.cooldown * 0.9), "Sunbolt's cooldown is 10% shorter during Corona")
	_check(is_equal_approx(float(p.timed_stats.solstice_corona.stats.get("ability_power", 0.0)), 30.0), "Corona adds 30 NRG")
	_check(p.cooldowns.R >= p.abilities.R.cooldown - 0.5, "Solstice's own cooldown is not shortened (%.1f s)" % p.cooldowns.R)
	_check(not AbilityText.effect(p.abilities.R).contains("Shields you for"), "R tooltip lists Corona's shield once")
	_check(await _cast("Q", enemy.global_position), "Sunbolt casts in dual stance")
	await _until(func(): return enemy.hp < enemy.max_hp, 2.0)
	var dual_dmg: float = enemy.max_hp - enemy.hp
	_check(dual_dmg >= day_dmg * 0.99 and enemy.slow_time > 0.0, "dual Sunbolt hits like Day (%.0f) and slows like Night" % dual_dmg)


# ---------------------------------------------------------------- online

func _online() -> void:
	print("\n== Online")
	await _match("quasar")
	var server := DedicatedServer.new()
	p.set_meta("net_id", 11)
	enemy.set_meta("net_id", 12)
	var ds := DelayedStrike.new()
	ds.setup_point(p, 50.0, _ability("tachyon", "W"))
	Game.world.add_child(ds)
	ds.global_position = enemy.global_position
	var ln := LensEffect.new()
	ln.setup(p, _ability("quasar", "W"))
	Game.world.add_child(ln)
	ln.global_position = p.global_position + Vector3(2, 0, 2)
	var bm := BeamEffect.new()
	var pulse := _ability("quasar", "Q")
	bm.setup_line(p, p.global_position, [ln.global_position, enemy.global_position], 10.0, pulse)
	Game.world.add_child(bm)
	bm.global_position = p.global_position
	for n in [ds, ln, bm]:
		server._new_effects.append(n)
	var fx := server._collect_effects()
	var kinds := fx.map(func(e): return e.fx.get("k", ""))
	_check("dstrike" in kinds, "the server sends delayed strikes")
	var plain_ds = fx.filter(func(e): return e.fx.get("k", "") == "dstrike")
	_check(not plain_ds.is_empty() and plain_ds[0].fx.get("loop", true) == false, "Lead Shot is not a loop strike")
	_check("lens" in kinds, "the server sends lenses")
	_check("beam" in kinds, "the server sends beams")
	var beam_msg = fx.filter(func(e): return e.fx.get("k", "") == "beam")
	_check(not beam_msg.is_empty() and beam_msg[0].fx.pts.size() == 6 and beam_msg[0].has("x2"), "a bent beam carries its three points")
	p.beam_channel_left = 1.5
	_check(is_equal_approx(float(server._private_state(p).get("beam_left", 0.0)), 1.5), "the channel time goes to her client")
	p.beam_channel_left = 0.0

	# The client builds visual-only copies.
	var client := FakeClient.new()
	add_child(client)
	client._units = {11: p, 12: enemy}
	client._on_effects(fx.map(func(e): return e.fx))
	await _frames(1)
	var made := client.get_children().filter(func(c): return (c is DelayedStrike or c is BeamEffect or c is LensEffect) and c.visual_only)
	_check(made.filter(func(c): return c is DelayedStrike).size() == 1, "the client draws the delayed strike")
	_check(made.filter(func(c): return c is BeamEffect).size() == 1, "the client draws the beam")
	var hp_before: float = enemy.hp
	for n in [ds, ln, bm]:
		n.queue_free()
	await _wait(1.0)
	_check(enemy.hp == hp_before, "visual copies deal no damage")
	# Statuses: the second status word round-trips onto a puppet.
	p.loop_time = 2.0
	p.fed_full = 1.0
	p.night_stance = 1.0
	p.dual_time = 3.0
	var f2 := StatusFx.extra_flags2(p)
	p.loop_time = 0.0
	p.fed_full = 0.0
	p.night_stance = 0.0
	p.dual_time = 0.0
	StatusFx.apply_extra_flags2(p, f2)
	_check(p.loop_time > 0.0 and p.fed_full > 0.0 and p.night_stance > 0.0 and p.dual_time > 0.0, "looping, fed, Night and dual reach a puppet")
	# A Causality Loop replay reaches the client flagged, and its tally
	# counts the client's visual copies.
	AbilityFx.force = true
	var loop_r := _ability("tachyon", "R")
	var echoes := []
	for i in 2:
		var e := DelayedStrike.new()
		e.setup_unit(p, enemy, 30.0, Unit.DMG_KINETIC, 2.0, loop_r)
		Game.world.add_child(e)
		echoes.append(e)
	_check(echoes[0].loop, "a Causality Loop replay is a loop strike")
	for e in echoes:
		server._new_effects.append(e)
	# An earlier zone's end can share the batch.
	var lfx := server._collect_effects().filter(func(e): return e.fx.k != "effect_end")
	_check(lfx.size() == 2 and lfx.all(func(e): return e.fx.get("loop", false)), "the server marks loop strikes")
	for e in echoes:
		e.queue_free()
	await _frames(2)
	_check(enemy.get_node_or_null(LoopTally.NODE_NAME) == null, "the server copy's tally clears with its strikes")
	client._on_effects(lfx.map(func(e): return e.fx))
	await _frames(2)
	var tl = enemy.get_node_or_null(LoopTally.NODE_NAME)
	_check(tl is LoopTally and tl._count == 2 and tl.text == "×2", "the client shows ×2 over the target")
	await _until(func(): return enemy.get_node_or_null(LoopTally.NODE_NAME) == null, 3.5)
	_check(enemy.get_node_or_null(LoopTally.NODE_NAME) == null, "the client's tally clears when the replays land")
	AbilityFx.force = false
	client.queue_free()
	server.free()


func _ability(id: String, key: String) -> AbilityData:
	var d: ChampionData = load("res://data/%s.tres" % id)
	for a in d.abilities:
		if a.key == key:
			return a
	return null


# ---------------------------------------------------------------- helpers

func _nodes(cls) -> Array:
	return Game.world.get_children().filter(func(c): return is_instance_of(c, cls) and not c.is_queued_for_deletion())


func _put(u, at: Vector3) -> void:
	if u == null:
		return
	if not u.alive:
		u.revive_now()
	u.global_position = Vector3(at.x, u.global_position.y, at.z)
	if "_last_pos" in u:
		u._last_pos = u.global_position
	u.move_target = null
	u.attack_target = null


func _until(cond: Callable, timeout: float) -> bool:
	var left := timeout
	while left > 0.0:
		if cond.call():
			return true
		await get_tree().process_frame
		left -= get_process_delta_time()
	return cond.call()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
