extends Node
## Headless test for bots staying alive around towers, camps and waves.
## Run from the project folder:
##   godot --headless --path . res://tests/bot_retreat_smoke.tscn
## 1. Retreating past an enemy tower, a bot walks around its reach instead of
##    through it (BotAI._tower_detour), step by step until the way home is
##    clear; already inside the reach it just heads home.
## 2. A big enemy wave at its own tower with no enemy Voyager near: it casts
##    a damage ability on the wave (BotAI._try_wave_clear); not with an enemy
##    Voyager next to it when escorted wave clear is disabled.
## 3. A lone enemy at one of its towers with no ally near: the team sends its
##    closest healthy bot (BotTeamPlan split answer).
## 4. Low with a monster hitting it hard, it leaves before the flat health
##    line (BotAI._leave_attacking_monster).
## Knobs live in data/bot_tuning.tres. Exits 1 on any failure.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var d := func(id): return load("res://data/%s.tres" % id)
	setup.blue_team = [setup.blue_team[0], d.call("glass"), d.call("monolith"), d.call("kite")]
	setup.red_team = [d.call("ballast"), d.call("vesper"), d.call("coil"), d.call("rime")]
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 4
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red

	var brains := {}
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.set_physics_process(false)
		if b.champ.team == Game.player.team:
			brains[b.champ.data.resource_path.get_file().get_basename()] = b
	_check(brains.has("glass"), "a glass bot is on the player's team")
	if not brains.has("glass"):
		return
	var bot: BotAI = brains["glass"]
	var me = bot.champ
	var team: int = me.team
	var foe_tower = null
	var own_tower = null
	for u in Game.units:
		if u is Tower and u.alive:
			if u.team != team and foe_tower == null:
				foe_tower = u
			elif u.team == team and own_tower == null:
				own_tower = u
	_check(foe_tower != null and own_tower != null, "both teams have a tower")
	if foe_tower == null or own_tower == null:
		return
	# Everyone else parked far from both towers, away from each other.
	var park := Vector3(12, 0, 20)
	for u in Game.units:
		if u.is_champion and u != me:
			var p: Vector3 = Game.push_out_of_rocks((park if u.team == team else -park) + Vector3(randf() * 2.0, 0, 0), u.radius)
			_put(u, p)
			u.attack_target = null
	for u in Game.units:
		if u is Minion:
			u.process_mode = Node.PROCESS_MODE_DISABLED
			u.global_position = Vector3(0, -50, 0)

	# 1. Around the enemy tower's reach on the way home.
	var c: Vector3 = foe_tower.global_position
	var r: float = foe_tower.attack_range + foe_tower.radius + me.radius + 0.5
	var home: Vector3 = me.spawn_point
	var back: Vector3 = (c - home)
	back.y = 0.0
	back = back.normalized()
	_put(me, Game.push_out_of_rocks(c + back * (r + 2.5), me.radius))
	await _frames(2)
	var from: Vector3 = me.global_position
	var cuts: bool = bot._seg_dist(c, from, home) < r
	_check(cuts, "staging: the straight way home cuts through the enemy tower's reach")
	var w: Vector3 = bot._tower_detour(home)
	_check(Game.flat_dist(w, c) >= r and w != home, "retreating, it walks to a point outside the tower's reach first (%.1f m out, reach %.1f)" % [Game.flat_dist(w, c), r])
	_check(bot._seg_dist(c, from, w) >= r - 0.3, "the walk to that point stays out of the reach")
	# Step by step from there: every leg stays out of the reach, it keeps
	# moving (never handed the point it stands on) and gets clear in a few.
	# With The Spire's cover beside the tower there may be no way round: then
	# it goes home past the tower instead of walking to and fro.
	for i in 20:
		w = bot._tower_detour(home)
		if w == home:
			break
		_put(me, w)
		await _frames(1)
	_check(bot._tower_detour(home) == home, "between a tower and cover it doesn't walk to and fro")
	OpenDeck.clear()
	_put(me, from)
	await _frames(1)
	var at: Vector3 = from
	var legs_ok := true
	var moved := true
	var steps := 0
	while steps < 20:
		w = bot._tower_detour(home)
		if w == home:
			break
		if Game.flat_dist(w, at) < 0.5:
			moved = false
		if bot._seg_dist(c, at, w) < r - 0.3:
			legs_ok = false
		_put(me, w)
		await _frames(1)
		at = me.global_position
		steps += 1
	_check(moved and legs_ok, "each step goes on around the tower without entering its reach")
	_check(steps < 20 and bot._seg_dist(c, at, home) >= r - 0.3, "in %d steps it has a clear line home" % steps)
	# From off the middle too, where some steps round gain only a little.
	var cut := PackedStringArray()
	for deg in range(-90, 91, 3):
		for past in [0.2, 0.6, 1.2, 2.0, 3.0]:
			var start: Vector3 = c + back.rotated(Vector3.UP, deg_to_rad(deg)) * (r + past)
			if Game.flat_dist(Game.clamp_to_map(start), start) > 0.01:
				continue
			at = start
			for i in 20:
				_put(me, at)
				w = bot._tower_detour(home)
				if w == home:
					break
				at = w
			if bot._seg_dist(c, at, at.move_toward(home, 6.0)) < r - 0.3:
				cut.append("%d° %.1f m" % [deg, past])
	_check(cut.is_empty(), "from any side of the tower it never gives up the way round (gave up from: %s)" % ", ".join(cut))
	_put(me, Game.push_out_of_rocks(c + back * (r * 0.5), me.radius))
	await _frames(2)
	_check(bot._tower_detour(home) == home, "inside the reach, it takes its usual way home (the quickest way out)")
	_check(bot._tower_detour(c + back * 0.5) == c + back * 0.5, "a spot inside the reach it means to go to is left as is")

	# 2. Abilities on a big wave at its own tower.
	var oc: Vector3 = own_tower.global_position
	var fwd: Vector3 = (Game.map_info[1 - team]["fountain"] - oc)
	fwd.y = 0.0
	fwd = fwd.normalized()
	_put(me, Game.push_out_of_rocks(oc + fwd * 2.0, me.radius))
	var wave := []
	for i in 5:
		var m := Minion.new()
		m.configure("melee", 1 - team)
		Game.world.add_child(m)
		m.global_position = Game.push_out_of_rocks(oc + fwd * 5.5 + Vector3(0, 0, (i - 2) * 0.7), m.radius)
		m.process_mode = Node.PROCESS_MODE_DISABLED
		wave.append(m)
	await _frames(3)
	me.ranks["Q"] = 1
	me.ranks["E"] = 1
	me.cooldowns.Q = 0.0
	me.cooldowns.E = 0.0
	me.mana = me.max_mana
	bot._ability_delay = 0.0
	var mana0: float = me.mana
	_check(bot._try_wave_clear() and me.mana < mana0, "a big wave at its tower with no enemy Voyager near: it casts on the wave")
	me.cooldowns.Q = 0.0
	me.cooldowns.E = 0.0
	me.mana = me.max_mana
	bot._ability_delay = 0.0
	var foe = null
	for u in Game.units:
		if u.is_champion and u.team != team:
			foe = u
			break
	_put(foe, Game.push_out_of_rocks(me.global_position + fwd * 3.0, foe.radius))
	await _frames(2)
	var escort_odds := bot.tune.wave_clear_escort_odds
	bot.tune.wave_clear_escort_odds = 0.0
	_check(not bot._try_wave_clear(), "with escorted wave clear disabled, a nearby Voyager protects the wave")
	bot.tune.wave_clear_escort_odds = escort_odds
	me.mana = me.max_mana * 0.1
	_put(foe, Game.push_out_of_rocks(-park, foe.radius))
	await _frames(2)
	_check(not bot._try_wave_clear(), "below its mana floor it doesn't cast on the wave")
	for m in wave:
		m.queue_free()
	await _frames(2)

	# 3. A lone enemy at its tower, nobody there: the closest healthy bot goes.
	_put(me, Game.push_out_of_rocks(oc - fwd * 22.0, me.radius))
	_put(foe, Game.push_out_of_rocks(oc + fwd * 3.0, foe.radius))
	for b in brains.values():
		b.champ.hp = b.champ.max_hp
	await _frames(3)
	var plan := BotTeamPlan.for_team(team)
	plan._next_update = -INF
	plan.update(bot._team_bots())
	_check(plan.split_structure == own_tower, "the team sees the lone enemy at its tower")
	_check(plan.answers_split(me), "it sends its closest healthy bot")
	_check(plan.split_answerers.size() == 1, "one enemy there: one bot goes (%d)" % plan.split_answerers.size())
	_put(me, Game.push_out_of_rocks(oc - fwd * 3.0, me.radius))
	await _frames(2)
	plan._next_update = -INF
	plan.update(bot._team_bots())
	_check(plan.answers_split(me), "it keeps the job once it gets there")
	_put(foe, Game.push_out_of_rocks(-park, foe.radius))
	await _frames(2)
	plan._next_update = -INF
	plan.update(bot._team_bots())
	_check(plan.split_structure == null and not plan.answers_split(me), "the enemy gone, the job ends")

	# 4. Leaves a monster hitting it hard before the flat health line. No
	# camp is up this early, so a stand-in unit marked as a monster hits it.
	var mon := Minion.new()
	mon.configure("cannon", 1 - team)
	Game.world.add_child(mon)
	mon.is_monster = true
	mon.process_mode = Node.PROCESS_MODE_DISABLED
	mon.global_position = Game.push_out_of_rocks(me.global_position + Vector3(1.5, 0, 0), mon.radius)
	mon.attack_damage = 120.0
	await _frames(2)
	mon.attack_target = me
	var dps: float = me.preview_damage(mon.attack_damage, mon, mon.attack_damage_type) * mon.current_attack_speed()
	me.hp = minf(me.max_hp, dps * bot.tune.monster_leave_seconds - 1.0)
	var expect: bool = me.hp > me.max_hp * bot.tune.monster_leave_hp
	_check(expect, "staging: %.0f damage a second puts the leave line above the flat %.0f%% (%.0f health)" % [dps, 100.0 * bot.tune.monster_leave_hp, me.hp])
	_check(bot._leave_attacking_monster(), "with %.0f health against %.0f damage a second it leaves" % [me.hp, dps])
	me.hp = me.max_hp
	_check(not bot._leave_attacking_monster(), "at full health it stays on the monster")
	mon.queue_free()
