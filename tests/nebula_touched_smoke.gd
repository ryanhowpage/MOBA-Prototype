extends Node
## Headless test for the Nebula-Touched update (Wane, Vigil, Hush, Spall,
## Crucible) and the mechanics it adds. Run from the project folder:
##   godot --headless --path . res://tests/nebula_touched_smoke.tscn
## 1. Data: the five champions load, fill the roster gaps they were made for
##    (Halcyon mage, fighter and assassin; Kestrel marksman and warden), have
##    models, icons, effect recipes and talents that change real fields.
## 2. In a match, with bots removed:
##    - Nightfall caps every enemy champion's sight and the vision system
##      stops seeing past it; Dropout caps only its target.
##    - Crucible's zone grounds enemies: no dash, blink or engage dash.
##    - Quench stuns a target that just dashed, only slows one that didn't.
##    - Heat Sink shields Crucible when an enemy dashes near her.
##    - Fracture stacks armor shred to its cap, and shred cuts kinetic damage
##      taken by the target's armor.
##    - Fixation marks a target; attacks on it deal max-health damage and heal.
##    - Let It Take Me adds lifesteal, then costs health when it ends.
##    - Dead Signal only fires on an isolated target; Dark Adaptation only on
##      a target that can't see Wane.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

const NEW := ["wane", "vigil", "hush", "spall", "crucible"]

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


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _run() -> void:
	_check_data()
	await _check_match()


func _data(id: String) -> ChampionData:
	return load("res://data/%s.tres" % id)


# ------------------------------------------------------------------ data

func _check_data() -> void:
	print("\n== Data")
	var want := {"wane": ["Mage", "Halcyon"], "vigil": ["Fighter", "Halcyon"], "hush": ["Assassin", "Halcyon"],
		"spall": ["Marksman", "Kestrel"], "crucible": ["Warden", "Kestrel"]}
	var roster := ChampionSelect.find_champions()
	for id in NEW:
		var d := _data(id)
		_check(d != null and roster.has(d), "%s is on the roster" % id)
		if d == null:
			continue
		_check(d.champion_class == want[id][0] and d.faction == want[id][1], "%s is a %s from %s" % [d.display_name, d.champion_class, d.faction])
		_check(d.abilities.size() == 4 and d.passive != null and d.talents.size() == 4, "%s has Q, W, E, R, a passive and 4 talent tiers" % d.display_name)
		_check(ChampionModel.create(d, Color.WHITE) != null, "%s has a model" % d.display_name)
		var missing := []
		for a in d.abilities:
			if AbilityIcons.champion(d, a) == null:
				missing.append(a.key)
			if not FxCatalog.RECIPES.has("%s:%s" % [id, a.key]):
				missing.append("fx " + a.key)
		if AbilityIcons.champion(d, d.passive) == null:
			missing.append("passive")
		if not FxCatalog.RECIPES.has("passive:" + id):
			missing.append("fx passive")
		_check(missing.is_empty(), "%s has every icon and effect recipe %s" % [d.display_name, "" if missing.is_empty() else str(missing)])
		var bad_talents := []
		for tier in d.talents:
			for opt in tier.options:
				for k in opt.ability_mods:
					var a = null
					for ab in d.abilities:
						if ab.key == k:
							a = ab
					for f in opt.ability_mods[k]:
						if a == null or not (f in a or a.kit_nums.has(f)):
							bad_talents.append("%s.%s" % [k, f])
		_check(bad_talents.is_empty(), "%s's talents change real fields %s" % [d.display_name, "" if bad_talents.is_empty() else str(bad_talents)])


# ------------------------------------------------------------------ match

func _champ(team: int, file: String):
	for u in Game.units:
		if u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.move_target = null
	u.attack_target = null
	u.dashing = false


func _reset(u) -> void:
	u.hp = u.max_hp
	u.shield = 0.0
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.sight_cap_time = 0.0
	u.grounded_time = 0.0
	u.shred_time = 0.0
	u.shred_stacks = 0
	u.mark_time = 0.0
	u.marked_by = null
	u.brand_time = 0.0
	u.last_dash_at = -100.0
	u.passive_cooldown_left = 0.0
	u.mana = u.max_mana
	for k in u.cooldowns:
		u.cooldowns[k] = 0.0


func _learn_all(u) -> void:
	u.gain_xp(20000.0)
	for _i in 30:
		for k in u.ability_order:
			u.order_level_ability(k)


func _check_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [_data("wane"), _data("crucible"), _data("vigil")]
	setup.red_team = [_data("hush"), _data("spall"), _data("glass") if ResourceLoader.exists("res://data/glass.tres") else _data("beepis")]
	Game.picked_champion = _data("wane")
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	OpenDeck.clear()
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	var wane = _champ(Game.TEAM_BLUE, "wane.tres")
	var crucible = _champ(Game.TEAM_BLUE, "crucible.tres")
	var vigil = _champ(Game.TEAM_BLUE, "vigil.tres")
	var hush = _champ(Game.TEAM_RED, "hush.tres")
	var spall = _champ(Game.TEAM_RED, "spall.tres")
	var third = null
	for u in Game.units:
		if u.is_champion and u.team == Game.TEAM_RED and u != hush and u != spall:
			third = u
	_check(wane != null and crucible != null and vigil != null and hush != null and spall != null and third != null, "all five spawned in a 3v3")
	if wane == null or crucible == null or vigil == null or hush == null or spall == null or third == null:
		return
	for u in [wane, crucible, vigil, hush, spall, third]:
		_learn_all(u)
		_reset(u)
	# Park everyone well apart, away from towers and minion lanes.
	var spots := {wane: Vector3(-30, 0, 8), crucible: Vector3(-20, 0, 8), vigil: Vector3(-10, 0, 8),
		hush: Vector3(0, 0, 8), spall: Vector3(10, 0, 8), third: Vector3(20, 0, 8)}
	for u in spots:
		_place(u, spots[u])
	await _frames(3)

	print("\n== Nightfall and Dropout (sight caps)")
	_place(hush, Vector3(-22, 0, 8))  # 8 m from Wane: inside Hush's normal sight
	await _frames(3)
	_check(Game.can_see(Game.TEAM_RED, wane), "before Nightfall, Hush sees Wane 8 m away")
	_check(wane.cast("R", wane.global_position), "Wane casts Nightfall")
	await _frames(3)
	var capped := true
	for u in [hush, spall, third]:
		capped = capped and u.sight_cap_time > 0.0 and u.effective_sight() <= 4.01
	_check(capped, "every enemy champion's sight is capped at 4 m")
	_check(wane.sight_cap_time <= 0.0 and crucible.sight_cap_time <= 0.0, "allies keep their sight")
	_check(not Game.can_see(Game.TEAM_RED, wane), "Hush no longer sees Wane at 8 m (vision follows the cap)")
	# Dark Adaptation: Hush can't see Wane now, so Wane's hits get the bonus.
	_reset(hush)
	hush.apply_sight_cap(4.0, 5.0)
	var hp0: float = hush.hp
	wane.on_ability_hit(hush)
	_check(hush.hp < hp0 and hush.revealed_until > Game.match_time, "Dark Adaptation fires on a target that can't see Wane and reveals it")
	_reset(hush)
	_place(hush, Vector3(-27, 0, 8))
	await _frames(3)
	hp0 = hush.hp
	wane.passive_cooldown_left = 0.0
	wane.on_ability_hit(hush)
	_check(is_equal_approx(hush.hp, hp0), "Dark Adaptation does nothing on a target that can see Wane")
	# Dropout caps only the target.
	for u in [hush, spall, third, wane, crucible, vigil]:
		_reset(u)
	_place(hush, Vector3(0, 0, 8))
	_place(vigil, Vector3(4, 0, 8))
	_place(crucible, Vector3(-20, 0, 8))
	await _frames(2)
	_check(hush.cast("R", vigil.global_position), "Hush casts Dropout at Vigil")
	await _wait(0.6)
	_check(vigil.sight_cap_time > 0.0 and vigil.effective_sight() <= 3.01, "Dropout caps Vigil's sight at 3 m")
	_check(crucible.sight_cap_time <= 0.0, "Dropout leaves other champions' sight alone")

	print("\n== Crucible: grounded, Quench and Heat Sink")
	for u in [hush, spall, third, wane, crucible, vigil]:
		_reset(u)
		_place(u, spots[u])
	_place(crucible, Vector3(0, 0, -8))
	_place(hush, Vector3(2, 0, -8))
	await _frames(2)
	_check(crucible.cast("R", crucible.global_position), "Crucible casts her zone")
	await _wait(0.6)
	_check(hush.is_grounded(), "Hush inside the zone is grounded")
	var start: Vector3 = hush.global_position
	_check(not hush.can_cast("E") and not hush.cast("E", start + Vector3(5, 0, 0)), "grounded Hush can't Signal Jump")
	_check(not hush.can_cast("R"), "grounded Hush can't Dropout")
	_check(hush.can_cast("Q"), "grounded Hush can still cast Feedback Spike")
	_check(AbilityRunner.why_no_target(hush, hush.abilities["E"], start) == "Grounded", "the HUD reason says Grounded")
	# Heat Sink: an enemy dash near Crucible shields her.
	for u in [hush, crucible]:
		_reset(u)
	# Let the zone end: wait for its node to go (it lasts 4 s plus 0.5 per
	# rank), then for the last 0.6 s grounding tick to wear off, rather than a
	# fixed wall-clock wait that a slow frame can outrun.
	var waited := 0.0
	while waited < 15.0 and Game.world.get_children().any(func(n): return n is FieldEffect and n.caster == crucible):
		await _wait(0.2)
		waited += 0.2
	await _wait(0.8)
	_check(not hush.is_grounded(), "grounded wears off after the zone ends")
	_place(hush, Vector3(3, 0, -8))
	crucible.shield = 0.0
	crucible.passive_cooldown_left = 0.0
	_check(hush.cast("E", hush.global_position + Vector3(2, 0, 0)), "Hush blinks near Crucible")
	await _frames(2)
	_check(crucible.shield > 0.0, "Heat Sink shields Crucible (%d)" % int(crucible.shield))
	# Quench: stun if the target just dashed, slow otherwise.
	_reset(hush)
	_place(hush, Vector3(4, 0, -8))
	hush.last_dash_at = Game.match_time
	var q: AbilityData = crucible.abilities["E"]
	AbilityRunner.hit(crucible, hush, 0, q)
	_check(hush.cc_by == crucible and hush.cc_was_stun, "Quench credits the dash punishment as a stun")
	_check(hush.stun_time > 0.0, "Quench stuns a target that just dashed (%.2f s)" % hush.stun_time)
	_reset(hush)
	AbilityRunner.apply_on_hit(hush, q)
	_check(hush.stun_time <= 0.0 and hush.slow_time > 0.0, "Quench only slows a target that didn't dash")

	print("\n== Spall: Fracture and armor shred")
	for u in [vigil, spall]:
		_reset(u)
	var energy_before: float = spall.damage_after_resist(100.0, vigil, Unit.DMG_ENERGY)
	var dmg_before: float = spall.damage_after_resist(100.0, vigil, Unit.DMG_KINETIC)
	for i in 6:
		spall._release_attack(vigil)
		await _frames(1)
	_check(vigil.shred_stacks == 4 and absf(vigil.armor_shred() - 0.2) < 0.001, "Fracture stacks to 4 (20%% armor shred), got %d stacks" % vigil.shred_stacks)
	var dmg_after: float = spall.damage_after_resist(100.0, vigil, Unit.DMG_KINETIC)
	_check(dmg_after > dmg_before, "shred raises kinetic damage taken (%.1f -> %.1f per 100)" % [dmg_before, dmg_after])
	_check(is_equal_approx(spall.damage_after_resist(100.0, vigil, Unit.DMG_ENERGY), energy_before), "shred leaves energy damage alone")
	vigil.shred_time = 0.01
	await _frames(3)
	_check(vigil.shred_stacks == 0, "shred stacks fall off together")

	print("\n== Vigil: Fixation and Let It Take Me")
	for u in [vigil, spall]:
		_reset(u)
	_place(vigil, Vector3(-10, 0, 0))
	_place(spall, Vector3(-9, 0, 0))
	vigil.passive_cooldown_left = 0.0
	vigil._passive_event("ability_cast", null)
	_check(vigil.spellblade_time > 0.0, "a cast charges Vigil's next attack")
	vigil.hp = vigil.max_hp * 0.5
	var vhp: float = vigil.hp
	hp0 = spall.hp
	var spall_res: float = spall.armor
	spall.armor = 500.0
	vigil._on_attack_landed(spall, 0.0)
	spall.armor = spall_res
	_check(spall.hp < hp0 - spall.max_hp * 0.045, "the charged attack deals 5%% max-health true damage through Kinetic Resist (%d)" % int(hp0 - spall.hp))
	_check(vigil.hp > vhp, "and heals Vigil")
	_check(vigil.spellblade_time <= 0.0, "and uses up the charge")
	hp0 = spall.hp
	vigil._on_attack_landed(spall, 0.0)
	_check(is_equal_approx(spall.hp, hp0), "an uncharged attack adds nothing")
	var tower = null
	for u in Game.units:
		if is_instance_valid(u) and u is Tower and u.alive and u.team != vigil.team and u.max_hp > 0.0:
			tower = u
			break
	if tower != null:
		vigil.spellblade_time = 1.0
		var thp: float = tower.hp
		vigil._on_attack_landed(tower, 0.0)
		var lost: float = thp - tower.hp
		tower.hp = thp
		# Early-game and mode multipliers can only shrink it below 2.5%.
		_check(lost > 0.0 and lost <= tower.max_hp * 0.0251, "against a tower it deals at most 2.5%% max health (%d of %d)" % [int(lost), int(tower.max_hp)])
	_reset(vigil)
	_check(vigil.cast("R", vigil.global_position), "Vigil casts Let It Take Me")
	_check(vigil.surge_time > 0.0 and vigil.surge_lifesteal > 0.0, "Let It Take Me adds lifesteal")
	vigil.hp = vigil.max_hp * 0.8
	var before_end: float = vigil.hp
	vigil.surge_time = 0.01
	await _frames(3)
	_check(vigil.hp < before_end - 1.0 and vigil.alive, "it costs health when it ends (%d -> %d)" % [int(before_end), int(vigil.hp)])

	print("\n== Hush: Dead Signal")
	for u in [hush, spall, wane, crucible]:
		_reset(u)
	_place(hush, Vector3(10, 0, -5))
	_place(wane, Vector3(12, 0, -5))
	_place(crucible, Vector3(-20, 0, -5))
	_place(vigil, Vector3(-25, 0, -5))
	await _frames(2)
	var minion := Minion.new()
	var monster := Monster.new()
	for ally in [minion, monster]:
		ally.team = wane.team
		add_child(ally)
		ally.global_position = wane.global_position + Vector3.RIGHT
	hp0 = wane.hp
	hush.on_ability_hit(wane)
	minion.free()
	monster.free()
	_check(wane.hp < hp0, "Dead Signal fires beside an allied minion and jungle monster")
	_reset(hush)
	_reset(wane)
	_place(crucible, Vector3(13, 0, -5))
	await _frames(2)
	hp0 = wane.hp
	hush.on_ability_hit(wane)
	_check(is_equal_approx(wane.hp, hp0), "Dead Signal does nothing with Crucible beside Wane")
	_check_dead_air(hush, wane, crucible)
	_check_signal_jump(hush, wane, crucible)


func _check_dead_air(hush, wane, crucible) -> void:
	var data: ChampionData = hush.data
	var passive := data.passive
	var q: AbilityData = hush.base_abilities.Q
	var w: AbilityData = hush.base_abilities.W
	var r: AbilityData = hush.base_abilities.R
	var level: int = hush.level
	for sample in [[1, 30.0], [6, 55.0]]:
		hush.level = sample[0]
		_check(is_equal_approx(passive.amount_for(hush), sample[1] + 0.2 * hush.ability_power), "Dead Signal damage at level %d" % sample[0])
	hush.level = level
	_check(q.damage == 85 and w.damage == 60 and r.damage == 175 and r.at_rank(3).damage == 375, "Q, W and Dropout damage at the specified ranks")
	_check(w.signal_mark_duration == 1.0 and w.silence_duration == 1.0 and w.slow_duration == 1.0 and is_equal_approx(w.slow_pct, 0.3), "Dead Air status data")
	hush.talent_picks[15] = 1
	hush._refresh_ability("W")
	_check(hush.abilities.W.silence_duration == 1.5 and hush.abilities.W.slow_duration == 1.5 and hush.abilities.W.signal_mark_duration == 1.0, "Long Silence extends only slow and silence")
	hush.talent_picks.erase(15)
	hush._refresh_ability("W")
	var tooltip := AbilityText.effect(w, 1)
	_check("Slows by 30% for 1 s" in tooltip and "isolated" in tooltip, "Dead Air tooltip explains slow and isolation")
	var words := RegEx.new()
	words.compile("\\b(AD|AP|armor)\\b")
	var text := passive.description + AbilityText.passive_damage_line(passive)
	for ability in data.abilities:
		text += "\n" + AbilityText.describe(ability)
	_check(words.search(text) == null, "Hush tooltips use Voyager terms")
	var procs := []
	var record := func(kind, unit, _pos, _info):
		if kind == "passive" and unit == hush:
			procs.append(kind)
	Game.fx.connect(record)
	AbilityRunner.hit(hush, wane, w.damage, w)
	_check(procs.size() == 1 and wane.signal_marked_by(hush), "Dead Air itself procs beside another Voyager")
	_check(wane.silence_time == 1 and wane.slow_time == 1 and is_equal_approx(wane.slow_pct, 0.3), "Dead Air applies silence and slow together")
	var other := Champion.new()
	other.data = data
	_check(not other.passive_condition_met(passive, wane), "another Hush cannot use the mark")
	other.free()
	var bot := BotAI.new()
	bot.champ = hush
	bot.enemy = crucible
	_check(bot._try_abilities(1.0) and bot.enemy == wane and hush.cooldowns.Q > 0.0, "Hush bot casts Feedback Spike at its marked Voyager")
	bot.free()
	AbilityRunner.hit(hush, wane, q.damage, q)
	_check(procs.size() == 2, "Feedback Spike procs inside the mark")
	var start := Game.match_time
	Game.match_time += 1.1
	AbilityRunner.hit(hush, wane, q.damage, q)
	_check(procs.size() == 2 and not wane.signal_marked_by(hush), "Feedback Spike cannot proc after 1.1 s beside an ally")
	Game.match_time = start
	Game.fx.disconnect(record)
	AbilityRunner.hit(hush, wane, w.damage, w)
	wane.die(hush)
	_check(not wane.signal_marked_by(hush), "death clears Dead Air")
	wane._respawn()
	_check(not wane.signal_marked_by(hush), "respawn starts unmarked")


func _check_signal_jump(hush, near, far) -> void:
	var jump: AbilityData = hush.abilities.E
	_check(jump.deals_damage() and AbilityText._deals_damage(jump), "Signal Jump counts as damage for kit stats and tooltip details")
	var origin := Vector3(0, 0, 8)
	var landing := origin + Vector3.RIGHT * 5.0
	for u in [hush, near, far]:
		_reset(u)
	_place(hush, origin)
	_place(near, landing + Vector3.RIGHT)
	_place(far, landing + Vector3.RIGHT * 2.0)
	var events: Array = []
	var capture := func(kind, unit, pos, info):
		if kind in ["ability_hit", "cooldown_reset"] and info.get("source") == hush:
			var event := FxDirector.describe(kind, unit, pos, info)
			var packet := FxDirector.encode(event, func(u): return u.get_instance_id())
			events.append(FxDirector.decode(packet, instance_from_id))
	Game.fx.connect(capture)
	_check(hush.cast("E", landing) and near.hp < near.max_hp and far.hp == far.max_hp, "Signal Jump hits only the closest enemy")
	var mana_after: float = hush.mana
	var cast_time: float = Game.match_time
	Game.match_time = cast_time + 2.9
	hush.on_assist(near)
	Game.fx.disconnect(capture)
	_check(events.any(func(ev): return ev.e == "ability_hit" and ev.st == "hush:E_hit" and ev.unit == near), "network hit cue identifies the landing target")
	_check(events.any(func(ev): return ev.e == "cooldown_reset" and ev.st == "hush:E" and ev.unit == hush), "network reset cue identifies Hush and E")
	_check(hush.cooldowns.E == 0.0 and hush.mana == mana_after, "assist at 2.9 s resets without refunding mana")
	_place(near, landing + Vector3.RIGHT * 3.1)
	_place(far, landing + Vector3.RIGHT * 5.0)
	var hp_before: float = near.hp
	_check(hush.cast("E", landing) and near.hp == hp_before and far.hp == far.max_hp, "no landing hit outside 3 m")
	Game.match_time += 3.1
	hush.on_takedown(near)
	_check(hush.cooldowns.E > 0.0, "kill at 3.1 s leaves the cooldown running")
	_reset(hush)
	hush.talent_picks[15] = 0
	hush._refresh_ability("E")
	hush.cast("E", origin)
	hush.cast("E", origin)
	hush.on_takedown(near)
	hush.on_assist(far)
	_check(hush.charges_ready("E") == 1 and hush.cooldowns.E > 0.0, "Ghost Signal restores exactly one charge per cast")
	Game.match_time = cast_time
	hush.talent_picks[20] = 1
	hush._refresh_ability("Q")
	_check(hush.abilities.Q.cast_range == 10.0, "Long Feedback extends the effective Q range to 10 m")
	_place(far, origin - Vector3.RIGHT * 8.0)
	for distance in [9.5, 10.5]:
		_reset(hush)
		_reset(near)
		_place(near, origin + Vector3.RIGHT * distance)
		_check(hush.cast("Q", near.global_position), "Feedback Spike fires")
		for node in Game.world.get_children():
			if node is Skillshot and node.caster == hush and not node.is_queued_for_deletion():
				while not node.is_queued_for_deletion():
					node._process(0.016)
		_check((near.hp < near.max_hp) == (distance < 10.0), "Long Feedback %s at %.1f m" % ["hits" if distance < 10.0 else "misses", distance])
