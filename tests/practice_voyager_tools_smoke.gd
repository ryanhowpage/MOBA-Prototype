extends "res://tests/practice_range_smoke.gd"
## godot --headless --path . res://tests/practice_voyager_tools_smoke.tscn

var _hits := []


func _hit(kind: String, unit, _pos: Vector3, info: Dictionary) -> void:
	if kind == "hit" and unit == Game.player:
		_hits.append(info.amount)


class ChatErrors extends Logger:
	var count := 0

	func _log_error(_fn: String, _file: String, _line: int, code: String, rationale: String, _notify: bool, _kind: int, _trace: Array[ScriptBacktrace]) -> void:
		var message := code + rationale
		if "disconnect" in message and "_on_friend_wrote" in message:
			count += 1


func _run() -> void:
	Game.picked_champion = load("res://data/flashpoint.tres")
	Game.last_hit_helper = true
	var r := await _open()
	var p := r.player
	var d := _dummy(r, TrainingDummy.Kind.FIGHTER)
	var prior := p.reactor_page
	p.reactor_page = {"nodes": {}, "module": "decoy_beacon", "strain": ""}
	ReactorPage.on_attack_landed(d, p, 10.0)
	_check(ReactorPage.state(d).has("decoy_marks"), "dummy attacks trigger the target's Decoy Beacon")
	ReactorPage.state(d).erase("decoy_marks")
	p.reactor_page = prior
	var bolt: AbilityData = d.abilities[TrainingDummy.BOLT.key]
	Game.fx.connect(_hit)
	r.set_invulnerable(true)
	AbilityRunner.hit(d, p, 100.0, bolt)
	_check(_hits == [0.0] and p.hp == p.max_hp, "Training Bolt lands for zero")
	r.set_invulnerable(false)
	r.set_lock_health(true)
	AbilityRunner.hit(d, p, 100.0, bolt)
	_check(_hits.back() > 0.0 and p.hp < p.max_hp, "health lock still takes damage")
	Game.fx.disconnect(_hit)
	await _frames()
	_check(p.hp == p.max_hp, "health lock refills on the next frame")
	r.set_lock_health(false)
	p.hp = 1.0
	p.mana = 0.0
	p.apply_stun(2.0)
	r.refill()
	_check(p.hp == p.max_hp and p.mana == p.max_mana and p.stun_time == 0.0, "refill and cleanse")
	p.order_move(Vector3.ZERO)
	var point := Vector3(-5, 0, 3)
	r.teleport_to(point)
	_check(p.global_position == point and p.move_target == null, "teleport cancels movement")
	_check(p.start_channel(3.0, "Test", func(): pass), "channel started")
	r.teleport_to(Vector3(0, 4, Game.map_half.y + 0.6))
	var at := p.global_position
	_check(at.y == 0 and at.z <= Game.map_half.y and at.z > Game.map_half.y - 2.0
		and Game.spot_clear(at, p.radius) and p.channel_left < 0, "rim clamped and channel cancelled")
	r.revive()
	_check(p.global_position == at, "revive ignores living player")
	p.last_hit_by = d
	p.last_hit_at = Game.match_time
	r.kill_self()
	_check(not p.alive and p.respawn_left > 0 and not p.last_kill_credited, "normal death without credit")
	var dead_mana := p.mana
	r.set_level(3)
	_check(p.hp == 0 and p.mana == dead_mana and not p.alive, "level up does not refill a dead Voyager")
	r.revive()
	_check(p.alive and p.global_position == PracticeRange.PLAYER_HOME and p.hp == p.max_hp
		and p.mana == p.max_mana and p.respawn_left == 0, "instant respawn at home")
	r.set_level(9)
	_check(p.order_level_ability("Q"), "spend a point")
	r.reset_skills()
	_check(p.skill_points == 9 and p.ranks.values().max() == 0 and p.talent_picks.is_empty()
		and p.stat_point_picks.is_empty() and p.order_level_ability("W"), "refund and re-level at 9")
	r.set_level(Champion.max_level())
	for key in p.ability_order:
		while p.can_level_ability(key):
			p.order_level_ability(key)
	while p.pending_talent_tier() != null:
		if not p.order_pick_talent(0):
			break
	_check(not p.talent_picks.is_empty() and p.order_stat_point(0), "spend talent and stat points")
	r.reset_skills()
	_check(p.skill_points == p.level and p.talent_picks.is_empty() and p.stat_point_picks.is_empty(),
		"talent and stat picks refunded")
	r.set_level(10)
	_check(p.order_pick_talent(0), "pick a level 10 talent")
	for key in ["Q", "Q", "Q", "Q", "W", "W", "E", "E", "R"]:
		_check(p.order_level_ability(key), "spend a point on " + key)
	p.gain_xp(0.9 * p.xp_to_next())
	r.set_level(4)
	await _frames(8)
	_check(_range() == r and r.player == p and p.level == 4 and p.xp == 0, "10 to 4 in place")
	_check(p.ranks.Q <= 2 and p.ranks.W <= 2 and p.ranks.E <= 2 and p.ranks.R == 0
		and p.ranks.Q + p.ranks.W + p.ranks.E == 4 and p.skill_points == 0
		and p.talent_picks.is_empty() and p.stat_point_picks.is_empty(), "level 4 rank caps and budget")
	var errors := ChatErrors.new()
	OS.add_logger(errors)
	r.restart()
	await _frames(8)
	r = _range()
	p = r.player
	_check(p.level == 4 and PracticeRange.level == 4, "restart retains level 4")
	var box: ChatBox
	for child in r.get_children():
		if child is Hud:
			box = child._chat
	_check(box != null and Social.messages.arrived.is_connected(box._on_friend_wrote), "friend chat connected after restart")
	if box != null:
		Social.messages.arrived.emit({"id": "test", "name": "Friend"}, "Restart message")
		_check(box._log.get_parsed_text().count("Restart message") == 1, "friend message appears once after restart")
	r.set_gold(20)
	p.gold += 5
	r.add_gold(75)
	_check(p.gold == 100 and PracticeRange.gold == 100, "gold includes earnings")
	r.set_free_items(true)
	r.add_gold(30)
	r.set_free_items(false)
	_check(p.gold == 100, "Free Items ignores add gold")
	r.reset_gold()
	_check(p.gold == 0 and PracticeRange.gold == 0, "reset gold")
	r.set_gold(600)
	r.clear_items()
	_check(p.order_buy("iron_edge") and Shop.can_undo(p), "a pad purchase can be undone")
	var paid := p.gold
	r.clear_items()
	_check(not Shop.can_undo(p) and not p.order_undo() and p.gold == paid and p.inventory.counts[0] == 0,
		"Clear Items resets counts and prevents a refund through Undo")
	r.set_gold(123)
	r.teleport_to(point)
	_build_fixture(r)
	var opponent := r.add_bot(Game.TEAM_RED, load("res://data/vesper.tres"))
	var ai: BotAI = r.bots.back()[1]
	var middle := PracticeRange.PLAYER_HOME.lerp(PracticeRange.ENEMY_HOME, 0.5)
	r.teleport_to(PracticeRange.PLAYER_HOME)
	ai._think()
	_check(opponent.move_target == middle, "a range bot leaves the pad for midfield")
	opponent.position = middle
	r.teleport_to(middle + Vector3.LEFT * 10.0)
	ai._think()
	_check(ai.enemy == p and ai.note == "fight", "range bots pursue beyond the tutorial duel radius")
	r.teleport_to(PracticeRange.PLAYER_HOME)
	r.spawn_wave_now()
	opponent.position = middle + Vector3.RIGHT * 3.0
	opponent.stop()
	ai._think()
	_check(opponent.move_target != middle and ai.note != "hold", "a range bot lanes while its team has minions")
	r.kill_all_minions()
	opponent.position = middle + Vector3.RIGHT * 3.0
	ai._think()
	_check(opponent.move_target == middle, "it goes back to midfield once the minions are gone")
	r.clear_bots()
	r.teleport_to(point)
	var pet_bot := r.add_bot(Game.TEAM_RED, load("res://data/goobler.tres"))
	await _frames(2)
	var pet = pet_bot.pet
	_check(is_instance_valid(pet) and Game.units.has(pet), "pet registered")
	var turret := TrussBuild.new()
	turret.maker = pet_bot
	turret.configure(pet_bot.team, "turret", 100.0)
	r.add_child(turret)
	var mine := TripwireMine.new()
	mine.setup(pet_bot.team, pet_bot, AbilityData.new(), false)
	r.add_child(mine)
	var dome := ShelterDome.new()
	dome.configure(pet_bot.team, 3.0, 100.0, 5.0)
	dome.maker = pet_bot
	r.add_child(dome)
	var pending := AbilityData.new()
	pending.delay = 0.01
	pending.duration = 5.0
	ShelterDome.inflate(pet_bot, pending, point)
	var copy := Decoy.spawn(pet_bot, pet_bot.team, 5.0)
	var trail := TrailZone.lay(pet_bot, point, at, 5.0, 1.0, 0.0, 0.0, "burn", "")
	var own := TrailZone.lay(p, point, at, 5.0, 1.0, 0.0, 0.0, "burn", "")
	r.clear_bots()
	_check(not Game.units.has(turret) and not Game.units.has(copy) and not Game.units.has(mine)
		and not ShelterDome.active.has(dome) and trail.is_queued_for_deletion(),
		"Remove Bots clears structures, decoys and zones")
	_check(not own.is_queued_for_deletion(), "Remove Bots preserves player zones")
	pet_bot.reactor_page = {"nodes": {}, "module": "kite_jets", "strain": ""}
	var cues := []
	var watch := func(kind, unit, _pos, info):
		if kind == "reactor" and unit == pet_bot:
			cues.append(info.id)
	Game.fx.connect(watch)
	ReactorPage.on_attack_landed(pet_bot, p, 10.0)
	Game.fx.disconnect(watch)
	_check(cues.is_empty(), "a late shot from a detached bot emits no reactor cue")
	_check(not Game.units.has(pet_bot) and not Game.units.has(pet), "bot and pet unregister immediately")
	await _frames(2)
	await _seconds(0.1)
	_check(ShelterDome.active.is_empty(), "a pending bot dome cannot appear after removal")
	_check(not is_instance_valid(pet_bot) and not is_instance_valid(pet), "bot and pet freed")
	p.gain_xp(p.xp_to_next())
	p.gold = 456
	r.restart()
	await _frames(8)
	r = _range()
	p = r.player
	_check(p.level == 5 and p.gold == 456 and not p.inventory.can_undo(), "XP level and live wallet restored without Undo")
	r.set_free_items(true)
	await _frames(2)
	_check(p.order_buy("arcguard_blade"), "free purchase")
	r.set_free_items(false)
	_check(not p.inventory.can_undo() and p.gold == 456, "free purchase cannot be refunded")
	r.add_bot(Game.TEAM_RED, ChampionSelect.find_champions()[0])
	PracticeRange.no_cooldowns = true
	PracticeRange.infinite_mana = true
	r.set_invulnerable(true)
	r.set_lock_health(true)
	r.set_free_items(true)
	r.restart()
	await _frames(8)
	r = _range()
	_check(PracticeRange.invulnerable and PracticeRange.lock_health and r.bots.size() == 1
		and r.player.inventory.slots[0] != null, "settings and items survive restart")
	PracticePanel.place_kind = TrainingDummy.Kind.MOVING
	PracticePanel.place_team = Game.TEAM_BLUE
	r.reset_everything()
	await _frames(8)
	r = _range()
	_check(r.player.level == 1 and r.player.gold == 0 and r.bots.is_empty()
		and r.player.inventory.slots.all(func(it): return it == null), "fresh level, wallet, bots and items")
	_check(not PracticeRange.no_cooldowns and not PracticeRange.infinite_mana
		and not PracticeRange.invulnerable and not PracticeRange.lock_health
		and not PracticeRange.free_items, "all cheats off")
	_check(not Game.last_hit_helper and not r.panel._checks["last_hit_helper"].button_pressed, "Reset turns Last-Hit Helper off")
	_check_placement(r, "Reset")
	r = await _swap_named(r, "Zerus")
	p = r.player
	p.inactive_cooldowns["Q"] = 5.0
	var state := ReactorPage.state(p)
	state.ablative_entry = Game.match_time + 10.0
	state.overload = {1: {"ready": Game.match_time + 5.0}}
	state.scavenger = 2
	r.panel._reset_cooldowns()
	_check(not state.has("ablative_entry") and state.overload[1].ready <= Game.match_time and state.scavenger == 2,
		"reset clears Module and target cooldowns but keeps stacks")
	state.erase("scavenger")
	state.erase("overload")
	_check(p.inactive_cooldowns.Q == 0.0, "reset covers alternate form")
	p.inactive_cooldowns.Q = 5.0
	PracticeRange.no_cooldowns = true
	await _frames(2)
	_check(p.inactive_cooldowns.Q == 0.0, "no cooldowns covers alternate form")
	r.set_level(9)
	r.set_level(1)
	_check(p.skill_points == 1 and p.ability_rank("R") == 1, "level down preserves the free ultimate")
	_check(p.ability_rank("R") == 1 and p.order_level_ability("Q"), "Zerus starts with a free ultimate")
	r.reset_skills()
	_check(p.ability_rank("R") == 1 and p.ability_rank("Q") == 0 and p.skill_points == 1,
		"Zerus keeps Phase Change and gets the spent point back")
	r.set_level(8)
	r.set_gold(789)
	r.set_free_items(true)
	PracticeRange.infinite_mana = true
	PracticePanel.place_kind = TrainingDummy.Kind.MOVING
	PracticePanel.place_team = Game.TEAM_BLUE
	r.leave_match()
	await _frames(8)
	OS.remove_logger(errors)
	_check(errors.count == 0, "no duplicate friend chat disconnect on restart or leave")
	_check(Game.last_hit_helper, "Leave restores the normal helper preference after reset and swaps")
	_check(PracticeRange.level == 1 and PracticeRange.gold == 0 and not PracticeRange.free_items
		and not PracticeRange.infinite_mana and not PracticeRange.no_cooldowns, "Leave Match clears the visit")
	Game.last_hit_helper = false
	r = await _open()
	_check_placement(r, "Reopening")
	r.panel._checks["last_hit_helper"].button_pressed = true
	_check(Game.last_hit_helper, "Practice can enable the helper")
	r.leave_match()
	await _frames(8)
	_check(not Game.last_hit_helper, "The Practice helper does not carry into regular matches")


func _check_placement(r: PracticeRange, action: String) -> void:
	var next: Dictionary = r.panel.new_dummy_settings()
	_check(next.kind == TrainingDummy.Kind.FIGHTER and next.team == Game.TEAM_RED, action + " restores enemy Fighter placement")


func _build_fixture(r: PracticeRange) -> void:
	var old := SavedBuilds.file_path
	SavedBuilds.file_path = "user://practice_build_%d.cfg" % OS.get_process_id()
	var id := SavedBuilds.champion_id(r.player.data)
	SavedBuilds.save_build(id, SavedBuilds.make_path("Older", ["arcguard_blade"]))
	SavedBuilds.save_build(id, SavedBuilds.make_path("Newer", ["amplifying_shard", "amplifier_array"]))
	SavedBuilds.reload_builds()
	_check(r.saved_build_names() == PackedStringArray(["Newer", "Older"]), "latest build first")
	_check(r.load_build("Older") and r.load_build("Newer") and not r.load_build("Missing"), "replace and reject missing")
	var slots := r.player.inventory.slots
	_check(slots[0] != null and slots[0].id == "amplifier_array" and slots[1] == null
		and r.player.gold == 123 and not r.player.can_shop(), "completed items only, free away from home")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SavedBuilds.file_path))
	SavedBuilds.file_path = old
	SavedBuilds.reload_builds()
