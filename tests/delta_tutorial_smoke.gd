extends Node
## Checks the Delta lesson (core/delta_tutorial.gd):
##   godot --headless --path . res://tests/delta_tutorial_smoke.tscn
## First its data: lineups without doubles for every Voyager on offer, prompts
## that render, and numbers in the text that match the game's rules. Then it
## plays the whole lesson through the player's own orders (walk, attack, G,
## talent), and once more with Skip Step only, checking that a skipped step
## leaves the match as if it had been played.
## Args: --voyager=<id> plays with another Voyager (default vesper);
## --play-only and --skip-only run one half.

const SPEED := 4.0
## Most match seconds one step may take the autopilot.
const STEP_LIMIT := 150.0

var failures := 0
var scene: DeltaTutorial


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	get_tree().root.size = Vector2i(1600, 900)
	var old := ConfigFile.new()
	var existed := old.load(PlayerProfile.CONFIG_PATH) == OK
	var pick := "vesper"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--voyager="):
			pick = arg.trim_prefix("--voyager=")
	_check_data()
	var cfg := ConfigFile.new()
	cfg.load(PlayerProfile.CONFIG_PATH)
	cfg.set_value("profile", "tutorial_delta_done", false)
	cfg.save(PlayerProfile.CONFIG_PATH)
	var args := OS.get_cmdline_user_args()
	if not args.has("--skip-only"):
		await _play(pick)
	if not args.has("--play-only"):
		await _skip_through()
	if existed:
		old.save(PlayerProfile.CONFIG_PATH)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PlayerProfile.CONFIG_PATH))
	print("Delta tutorial smoke: %d failures" % failures)
	get_tree().quit(1 if failures else 0)


func _check_data() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/delta_tutorial.json"))
	check(data.steps.size() == 11, "the lesson has eleven steps")
	for id in Tutorial.VOYAGERS:
		var d: ChampionData = load("res://data/%s.tres" % id)
		var seats := {d: true}
		for row in DeltaTutorial.lineup_for(data, d):
			for c in row:
				if c != null:
					seats[c] = true
		var ok := seats.size() == 9
		for step in data.steps:
			var text := Tutorial.render_prompt(step.title + step.prompt, d)
			ok = ok and not text.is_empty() and not text.contains("{")
		var levels: Array = d.talent_tiers.map(func(t: TalentTier) -> int: return t.level) if "talent_tiers" in d else [10, 15, 20, 25]
		check(ok and levels == [10, 15, 20, 25], "%s: nine different Voyagers, prompts and talent levels" % d.display_name)
	TeamColors.use("high_contrast")
	check(Tutorial.render_prompt(data.steps[9].title, null) == "Knock Out White", "the text uses the team names of the player's color set")
	TeamColors.use(TeamColors.CLASSIC)
	var text := {}
	for step in data.steps:
		text[step.id] = step.prompt
	var r: ReactorRules = load("res://data/reactor_rules.tres")
	var mode: ModeRules = load("res://data/modes/delta.tres")
	check(text.reactor.contains("opens at %d:%02d" % [int(r.open_seconds) / 60, int(r.open_seconds) % 60]), "the Reactor's opening time matches its rules")
	check(text.reward.contains("skips to the next Reactor fight"), "the card explains the clock jump")
	check(text.reward.contains("%d gold" % r.gold_each) and text.reward.contains("%d more each second" % int(r.gold_per_sec)) and r.waves == 4
		and text.reward.contains("%d%% more" % roundi(r.structure_damage_bonus * 100)) and text.reward.contains("%d minutes" % int(r.reform_seconds / 60)),
		"the Reactor's rewards match its rules")
	check(text.knockout.contains("%d gold" % mode.elimination_gold), "the knockout gold matches the mode's rules")
	check(text.finish.contains("%d%% more" % roundi((mode.final_duel_structure_damage_mult - 1.0) * 100)) and mode.final_duel_super_minions,
		"the last two teams' rules match the mode's rules")


func _load_lesson(pick: String) -> bool:
	Game.picked_champion = load("res://data/%s.tres" % pick)
	Game.picked_bot_champions = [[], [], []]
	Game.picked_random_bots = true
	scene = preload("res://delta_tutorial.tscn").instantiate()
	add_child(scene)
	for frame in 3000:
		if scene.lesson != null:
			break
		await get_tree().process_frame
	return scene.lesson != null


func _close_lesson() -> void:
	scene.queue_free()
	scene = null
	await get_tree().process_frame
	await get_tree().process_frame


func _play(pick: String) -> void:
	var ok := await _load_lesson(pick)
	check(ok, "the lesson loads")
	if not ok:
		return
	var setup: MatchSetup = load("res://data/match_setup.tres")
	check(setup.mode == MatchSetup.Mode.CLASSIC and Game.picked_random_bots and Game.picked_bot_champions == [[], [], []],
		"the picks for Play Vs Bots are back once the match runs")
	check(Game.team_count == 3 and Game.practice == null and Game.voyagers.size() == 9 and scene.player.data.resource_path.get_file() == pick + ".tres",
		"three teams of three on the real map, with your Voyager")
	check(scene.player.level == 9 and scene.player.skill_points == 0 and scene.player.inventory.items().size() >= 2, "you start at level 9 with abilities and items")
	check(not scene.can_surrender() and not scene.can_change_voyager(), "no surrender and no Voyager change")
	Engine.time_scale = SPEED
	var me := scene.player
	for number in range(1, 11):
		var id := scene.step_id
		check(scene.index == number - 1 and scene.lesson.count.text == "Step %d Of 11" % number, "step %d (%s) is on the card" % [number, id])
		var clock := Game.match_time
		var took := 0.0
		var falls := me.deaths
		var pointed := false
		while scene.step_id == id and Game.match_time - clock < STEP_LIMIT and not Game.game_over:
			_pilot(id, me)
			took += get_process_delta_time()
			pointed = pointed or scene.lesson.arrow.visible
			await get_tree().process_frame
		print("      %s took %.0f s, the clock went from %.0f to %.0f, you fell %d times" % [id, took, clock, Game.match_time, me.deaths - falls])
		check(scene.step_id != id, "step %d (%s) can be finished by playing" % [number, id])
		check(pointed == (id not in ["rivals", "talent", "reward"]), "step %d (%s): the arrow shows only when there is somewhere to go" % [number, id])
		if scene.step_id == id:
			scene.skip_step()
		match id:
			"rebuild":
				check(TeamCells.stored(Game.TEAM_BLUE, "power") == 0 and scene.ruin.has_tower() and scene.ruin.holder == Game.TEAM_BLUE, "the ruin holds a Blue tower and the cell is spent")
			"talent":
				check(me.level == 10 and me.talent_picks.has(10), "the level 10 talent is taken")
			"reactor":
				check(Game.match_time >= 480.0 and Game.team_systems.reactor.holds(Game.TEAM_BLUE), "Blue captured the Reactor after 8:00")
			"fight":
				check(scene.takedowns.size() == 2, "a takedown on each enemy team")
	check(_finished(), "the last card offers a bot match and saves Finished")
	check(Game.is_eliminated(Game.TEAM_GREEN) and Game.in_final_duel(), "Green is out")
	# The match goes on: everyone plays, waves are super minions, Blue can't fall.
	var core = Game.map_info[Game.TEAM_BLUE].core
	core.hp = 1.0
	var until := Game.match_time + 20.0
	var supers := false
	while Game.match_time < until:
		supers = supers or Game.units.any(func(u) -> bool: return is_instance_valid(u) and u is Minion and u.is_super)
		await get_tree().process_frame
	check(supers and core.hp > core.max_hp * 0.9, "super minions spawn and Blue's core can't fall")
	check(Game.voyagers.filter(func(c) -> bool: return c.team == Game.TEAM_RED and c.alive).size() == 3, "Red is back in the match")
	Game.map_info[Game.TEAM_RED].core.die(me)
	await get_tree().process_frame
	check(Game.game_over and not scene.lesson.visible, "destroying Red's core wins the match and clears the card")
	Engine.time_scale = 1.0
	await _close_lesson()


func _finished() -> bool:
	return scene.step_id == "finish" and scene.lesson.proceed.visible and scene.lesson.proceed.text == "Play A Bot Match" \
		and not scene.lesson.skip.visible and PlayerProfile.lesson_done("delta")


## The player's part of step `id`, in orders a player can give.
func _pilot(id: String, me: Champion) -> void:
	if not me.alive:
		return
	var ts: TeamSystems = Game.team_systems
	match id:
		"rivals":
			if scene.seen_rivals < 0.3:
				Input.action_press("scoreboard")
			else:
				Input.action_release("scoreboard")
		"lanes":
			for m in scene._marks:
				if not m.done:
					me.order_move(m.at)
					break
		"cell":
			if Game.flat_dist(me.global_position, scene._camp.global_position) > 6.0:
				me.order_move(scene._camp.global_position)  # no orders on what the fog hides
			elif scene._camp.is_alive():
				for m in scene._camp.monsters:
					if is_instance_valid(m) and m.alive:
						me.order_attack(m)
						break
		"rebuild":
			if me.is_channeling():
				return
			if Game.flat_dist(me.global_position, scene.ruin.global_position) > 3.0:
				me.order_move(scene.ruin.global_position)
			else:
				me.stop()
				ts.interact(me)
		"talent":
			# A point spent on an ability comes back until the talent is taken.
			for k in me.ability_order:
				if me.order_level_ability(k):
					return
			me.order_pick_talent(1)
		"reactor":
			me.order_move(Vector3(-2.5, 0, 2.5))
		"reward":
			scene.lesson.proceed.pressed.emit()
		"fight":
			var foe = scene._fight_target(me, func(u) -> bool: return u.team != me.team and not scene.takedowns.has(u.team))
			if foe != null and not Game.can_see(me.team, foe):
				me.order_move(foe.global_position)
			elif foe != null:
				me.order_attack(foe)
				for k in ["Q", "W", "E"]:
					if me.can_cast(k):
						me.cast(k, foe.global_position)
						break
		"break", "knockout":
			var s = scene._push_target()
			if s != null:
				if s.targetable:
					me.order_attack(s)
				else:
					me.order_move(s.global_position)


## What a step must survive when it goes another way than _pilot plays it.
func _check_edges(id: String) -> void:
	var me := scene.player
	match id:
		"cell":
			for i in 20:
				me.gain_xp(270.0)
				await get_tree().process_frame
			check(me.level == 9 and me.open_talent_tier() == null, "no amount of camps opens the talent before its step")
		"rebuild":
			await get_tree().process_frame
			check(scene._goal() == scene.ruin.global_position, "the arrow points at the ruin with the cell stored")
			var spot := me.global_position
			me.global_position = scene.ruin.global_position
			check(TeamCells.prompt(TeamCells.action_at(me)).contains("rebuild"), "the marked ruin offers a rebuild")
			var overload := {}
			for unit in Game.units:
				if unit is Tower and unit.team == me.team and unit.alive:
					me.global_position = unit.global_position
					overload = TeamCells.action_at(me)
					if overload.get("action") == "overload":
						break
			check(overload.get("action") == "overload" and TeamCells.prompt(overload).is_empty(), "the lesson hides the overload prompt")
			me.global_position = me.spawn_point
			check(TeamCells.prompt(TeamCells.action_at(me)).is_empty(), "the lesson hides the cash-in prompt")
			var before: int = Game.pool.available(me.team)
			for i in 2:
				var message: String = Game.team_systems.interact(me)
				check(message.contains("marked ruin") and TeamCells.stored(me.team, "power") == 1 and Game.pool.available(me.team) == before, "the lesson cell cannot be cashed in")
				scene._hold_cell()
			me.global_position = spot
			me.die(null)
			await get_tree().process_frame
			check(TeamCells.stored(me.team, "power") == 1 and scene._goal() == scene.ruin.global_position, "the cell stays stored when you fall, and the arrow stays on the ruin")
			me.respawn_left = 0.0
			await get_tree().process_frame
		"fight":
			# Still moving when the fight ends: one dashes, one is knocked away.
			var ally: Champion = scene.teams[Game.TEAM_BLUE][1]
			me.start_dash(me.global_position * 0.2, 6.0)
			ally.knock_to(ally.global_position * 0.2, 6.0)
			check(me.dashing and ally.knocked, "a dash and a knockback are under way")
			scene._start_push()
			var spots := [me.global_position, ally.global_position]
			scene._orders = 10.0
			for i in 30:
				await get_tree().process_frame
			check(not me.dashing and Game.flat_dist(me.global_position, spots[0]) < 1.0, "your dash ends when the lesson moves you to the lane")
			check(not ally.knocked and Game.flat_dist(ally.global_position, spots[1]) < 1.0, "an ally's knockback ends there too")


func _skip_through() -> void:
	var ok := await _load_lesson("lumen")
	check(ok, "the lesson loads again with another Voyager")
	if not ok:
		return
	for number in range(1, 11):
		var id := scene.step_id
		if id == "talent":
			var camp := scene._camp
			for monster in camp.monsters.duplicate():
				if is_instance_valid(monster) and monster.alive:
					monster.die(scene.player)
			check(not camp.is_alive() and camp.known_spawn_at[Game.TEAM_BLUE] > Game.match_time, "a cleared camp has a known return")
		scene.lesson.skip.pressed.emit()
		for i in 3:
			await get_tree().process_frame
		check(scene.index == number, "Skip Step leaves step %d (%s)" % [number, id])
		match id:
			"rebuild":
				check(scene.ruin.has_tower() and scene.ruin.holder == Game.TEAM_BLUE and scene.ruin.paid == 0 and TeamCells.stored(Game.TEAM_BLUE, "power") == 0, "skipping restores the free Blue tower and spends the cell")
				var me := scene.player
				me.global_position = me.spawn_point
				var ts = Game.team_systems
				var gold: int = Game.pool.available(me.team)
				ts.store_cell("power", me, me.global_position)
				check(TeamCells.prompt(TeamCells.action_at(me)).contains("cash in"), "the cash-in prompt returns after the rebuild")
				check(ts.interact(me) == "" and TeamCells.stored(me.team, "power") == 0 and Game.pool.available(me.team) == gold + ts.rules.cell_cash_pool, "ordinary Power Cells can still be cashed in after the lesson step")
			"talent":
				var camp := scene._camp
				check(not camp.is_alive() and absf(camp.known_spawn_at[Game.TEAM_BLUE] - Game.match_time - camp._timer) < 0.5, "clock skip keeps the camp timer aligned")
			"cell":
				check(TeamCells.stored(Game.TEAM_BLUE, "power") == 1, "skipping the camp stores the Power Cell")
			"reactor":
				check(Game.team_systems.reactor.holds(Game.TEAM_BLUE), "skipping the capture still gives Blue the Reactor")
			"fight":
				check(Game.team_systems.reactor.holds(Game.TEAM_BLUE) and scene.teams[Game.TEAM_GREEN].all(func(c) -> bool: return not c.alive),
					"the push starts with the Reactor held and Green down")
			"break":
				check(Game.lanes[2].gate_down[Game.TEAM_GREEN], "skipping the lane opens Green's base")
		await _check_edges(scene.step_id)
	check(_finished() and Game.is_eliminated(Game.TEAM_GREEN), "skipping every step still ends on the last card with Green out")
	await _close_lesson()
