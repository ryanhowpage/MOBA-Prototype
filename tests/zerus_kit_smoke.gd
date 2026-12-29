extends Node3D

class FogFixture extends ClientVision:
	var ground_visible := true
	func point_seen(_team: int, _point: Vector2, _radius := 0.0) -> bool:
		return ground_visible

var failures := 0

func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	check_shroud_escape()
	check_seep_decisions()
	var c := Champion.new()
	c.apply_data(load("res://data/zerus.tres"), Game.TEAM_BLUE)
	var bank_text := AbilityText.effect(c.data.abilities[0])
	var crystal_text := AbilityText.effect(c.data.abilities[2].form_variant)
	check("20%" in bank_text and "Residue" in bank_text, "Dust Bank describes its slow and Residue")
	check("60%" in crystal_text and "Phase Change" in crystal_text, "Crystallize describes its refund")
	add_child(c)
	var t := Champion.new()
	t.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(t)
	t.position = Vector3.RIGHT * 2
	t.energy_resist = 0
	check(c.ranks.R == 1 and c.skill_points == 1 and c.max_rank("R") == 4 and not c.can_level_ability("R"), "free R rank, unspent point and four rank pips")
	for k in ["Q","W","E"]:
		c.ranks[k] = 1
		c._refresh_ability(k)
	check_bot_crystallize(c, t)
	c.mana = 900
	check(c.cast("Q", t.position), "place Dust Bank")
	Game.match_time += 0.5
	c.zerus.tick(c, 0)
	check(c.zerus.fields.size() == 1 and t.hp < t.max_hp, "delayed bank lands")
	Game.match_time += 1.0
	c.zerus.tick(c, 1.0)
	check(c.zerus.stacks(t) == 1, "one second of residence adds a stack")
	c.cast("W", Vector3.ZERO)
	t.position = Vector3.RIGHT * 4
	c.zerus.tick(c, 0.01)
	check(c.zerus.stacks(t) == 3, "ring crossing adds two stacks")
	t.position = Vector3.RIGHT * 2
	c.zerus.tick(c, 0.01)
	check(c.zerus.stacks(t) == 3, "recross does not reapply")
	check(c.cast("E", Vector3.ZERO) and c.zerus.fields.is_empty() and t.is_rooted() and t.knocked, "inversion pulls and roots once then clears fields")
	c.zerus.make_field(c, c.abilities.Q, Vector3.ZERO)
	c.zerus.make_field(c, c.abilities.W, Vector3.RIGHT * 11)
	check_rings_after_jump(c)
	check(c.cast("R", Vector3.ZERO), "phase change accepted")
	Game.match_time += 0.26
	c.zerus.tick(c, 0)
	check(c.zerus_form == "condensed" and c.abilities.Q.kind == "wick" and c.cooldowns.Q == 0 and c.inactive_cooldowns.Q > 0, "swap shares rank and preserves independent cooldowns")
	check(is_equal_approx(c.attack_range, 1.6) and c.projectile_speed == 0, "melee attack profile")
	check(c.cast("W", Vector3.RIGHT * 11), "seep into distant owned field")
	c._tick_dash(0.36)
	check(c.position.distance_to(Vector3.RIGHT * 11) < 0.1 and c.targetable and c.zerus.empowered != null, "field travel restores targeting and empowers attack")
	c.zerus.fields.clear()
	c.zerus.add_mark(c, t, 30)
	check(c.zerus.stacks(t) == 6, "residue cap")
	Game.match_time += 4.1
	c.zerus.tick(c, 0)
	check(c.zerus.stacks(t) == 5, "four seconds without refresh loses one stack")
	Game.match_time += 1.0
	c.zerus.tick(c, 0)
	check(c.zerus.stacks(t) == 4, "one stack fades per additional second")
	t.position = c.position + Vector3.RIGHT
	t.hp = t.max_hp * 0.1
	var crystal: AbilityData = c.abilities.E
	var raw: float = AbilityRunner.scaled_damage(c, crystal) + 6 * (crystal.per_stack_damage + c.ability_power * crystal.per_stack_ap_ratio)
	check(is_equal_approx(c.zerus.crystal_damage(c, t, crystal, 6), raw * 1.6), "missing health multiplier capped at 1.6")
	t.max_hp = 10000
	t.hp = 1100
	c.zerus.add_mark(c, t, 2)
	c.cooldowns.R = 4.0
	check(c.cast("E", t.position), "crystallize cast")
	Game.match_time += 0.26
	c.zerus.tick(c, 0)
	check(c.zerus.shells.has(t), "eligible enemy is shelled")
	Game.match_time += 0.51
	c.zerus.tick(c, 0)
	check(not t.alive and c.cooldowns.R == 0.0 and c.cooldowns.E < 7.0, "threshold execution and cooldown refunds")
	check(is_equal_approx(c.base_abilities.R.at_rank(4).execute_threshold, 0.16), "R rank four raises threshold")
	var snap := c.zerus.snapshot(c, -1, c, func(u): return u.get_instance_id(), func(_team, _p): return true)
	check(snap.form == "condensed" and snap.has("fields") and snap.has("wick") and snap.has("shells"), "replay snapshot carries form and active effects")
	var enemy := Champion.new()
	enemy.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(enemy)
	enemy.energy_resist = 0
	enemy.hp = 60
	check(c.zerus.lethal(c, enemy, crystal, 2), "unprotected two-stack target is lethal")
	enemy.damage_cut_time = 5
	enemy.damage_cut = 0.9
	check(not c.zerus.lethal(c, enemy, crystal, 2), "active damage reduction prevents the lethal marker")
	enemy.damage_cut_time = 0
	enemy.parry_time = 1
	enemy.hp = 1
	check(not c.zerus.lethal(c, enemy, crystal, 6), "parry prevents a lethal marker below execute threshold")
	shatter_now(c, enemy, 6)
	check(enemy.alive and enemy.hp == 1 and not c.zerus.assists.has(enemy), "parried Crystallize cannot execute or earn an assist")
	enemy.hp = enemy.max_hp
	shatter_now(c, enemy, 2)
	check(enemy.alive and c.zerus.assists.has(enemy), "nonlethal Crystallize opens the assist window")
	c.cooldowns.R = 4
	c.zerus.empowered = c.abilities.W
	c.zerus.empower_until = Game.match_time + 3
	enemy.hp = 1
	c._release_attack(enemy)
	check(not enemy.alive and c.cooldowns.R == 0, "Zerus's follow-up basic kill within the window refunds cooldowns")
	check(c.zerus.empowered == null, "a lethal first attack consumes Seep")
	var ally := Champion.new()
	ally.apply_data(load("res://data/glass.tres"), Game.TEAM_BLUE)
	add_child(ally)
	enemy._respawn()
	enemy.energy_resist = 0
	shatter_now(c, enemy, 2)
	enemy.take_damage(10000, ally, Unit.DMG_TRUE)
	check(c.cooldowns.R == 0, "a teammate kill within the Crystallize window refunds cooldowns")

	enemy._respawn()
	c.zerus.make_field(c, c.base_abilities.Q.at_rank(1), Vector3.ZERO)
	var cap := int(c.passive_value("count"))
	c.zerus.add_mark(c, enemy, cap)
	var vision := FogFixture.new()
	Game.vision = vision
	c.set_meta("net_seen", false)
	var server := DedicatedServer.new()
	c.set_meta("net_id", 42)
	enemy.set_meta("net_id", 43)
	AbilityFx.force = true
	c.zerus.present(c)
	check(_residue_on(enemy) == cap, "offline presentation restores marks without an FX event")
	var motes = enemy.get_node_or_null("ZerusResidue")
	if motes != null:
		motes._process(3.5)
		c.zerus.add_mark(c, enemy, 1)
		c.zerus.present(c)
		motes._process(1.0)
		check(_residue_on(enemy) == cap, "same-count refresh survives the old visual deadline")
	var delivered := server._zerus_state(enemy.team, enemy)
	check(delivered.has(42) and delivered[42].marks.has(43), "dedicated server sends the hidden caster’s visible effects")
	enemy.set_meta("net_seen", false)
	var unseen := server._zerus_state(c.team, c)
	check(not unseen[42].marks.has(43), "hidden targets send no Residue counts")
	var watch := server._watch_state()
	var replay := ReplayState.new()
	replay.apply([0.0, "_watch", [watch]])
	var units := {42: c, 43: enemy}
	c.puppet = true
	var feeds := {"player": delivered, "caster": watch.zerus_watch, "replay": replay.watch.zerus_watch}
	for feed in feeds:
		c.zerus.apply_snapshot(c, unseen[42], units)
		c.zerus.present(c)
		check(_residue_on(enemy) == 0, "fog or a cleared snapshot removes motes immediately")
		c.zerus.apply_snapshot(c, feeds[feed][42], units)
		c.zerus.present(c)
		check(_residue_on(enemy) == cap, "%s snapshot restores motes without events" % feed)
	Game.spectating = true
	Game.spectate_team = c.team
	c.zerus.present(c)
	check(_residue_on(enemy) == 0, "team fog hides marks from the full replay state")
	Game.spectate_team = -1
	c.zerus.present(c)
	check(_residue_on(enemy) == cap, "all-vision replay restores the same marks")
	Game.spectating = false
	c.puppet = false
	AbilityFx.force = false
	var event := FxDirector.describe("passive", c, enemy.position, {"effect": "residue", "target": enemy})
	server._new_fx_events.append(event)
	var effects := server._collect_effects()
	check(server._effects_for(1, c.team, effects).is_empty() and server._effects_for(2, enemy.team, effects).size() == 1, "target visibility controls passive events for both teams")
	enemy.alive = false
	var ground_events := server._effects_for(1, c.team, effects)
	check(ground_events.size() == 1 and ground_events[0].t == 0, "a same-tick death anchors the effect at the visible impact point")
	vision.ground_visible = false
	check(server._effects_for(1, c.team, effects).is_empty(), "a death in unseen terrain sends no effect")
	enemy.alive = true
	vision.ground_visible = true
	check(watch.has("zerus_watch") and not server._props_state().has("zerus_watch"), "spectator clocks carry Zerus state on the fast channel")
	server.free()
	var seen := func(_team, _p): return true
	var id_of := func(u): return u.get_instance_id()
	var hidden := c.zerus.snapshot(c, enemy.team, enemy, id_of, seen)
	check(not hidden.has("form") and hidden.fields.size() == 1 and hidden.marks.has(id_of.call(enemy)), "fog hides enemy form while visible fields and marks update")
	c.zerus.present(c)
	var rings := c.zerus._rings.values()
	check(rings.size() == 1 and rings[0].get_parent() == Game.world, "a field remains visible independently of the hidden caster")
	c.zerus.fields.clear()
	c.zerus.marks.clear()
	var cleared := c.zerus.snapshot(c, enemy.team, enemy, id_of, seen)
	c.zerus.apply_snapshot(c, cleared, {})
	c.zerus.present(c)
	check(c.zerus._rings.is_empty() and c.zerus._labels.is_empty(), "hidden caster snapshots clear expired rings and marks")
	Game.vision = null
	vision.free()
	var amounts := []
	var record := func(kind, caster, pos, info):
		if kind == "passive" and info.get("effect") == "residue":
			var ev := FxDirector.describe(kind, caster, pos, info)
			var wire := FxDirector.encode(ev, func(_u): return 0)
			amounts.append([info.get("stacks"), wire.get("n")])
	Game.fx.connect(record)
	c.zerus.add_mark(c, enemy, 3)
	Game.match_time += 4.1
	c.zerus.tick(c, 0)
	Game.fx.disconnect(record)
	check(amounts == [[3, 3], [2, 2]], "Residue FX carries the exact gained and faded counts over the wire")
	# Override only this fixture's resources to catch accidental baked-in tuning.
	c.data = c.data.duplicate()
	c.data.form_attack_range = 2.3
	c.data.form_attack_speed_pct = 0.4
	c.data.form_move_speed = 0.8
	c.recalculate_stats()
	check(is_equal_approx(c.attack_range, 2.3) and is_equal_approx(c.attack_speed, c.data.attack_speed * 1.4) and is_equal_approx(c.move_speed, c.data.move_speed + 0.8), "Condensed Form reads its attack and move profile from data")
	crystal.execute_stacks = 5
	crystal.refund_on_kill = 0.25
	enemy.max_hp = 10000
	enemy.hp = 900
	enemy.energy_resist = 0
	check(not c.zerus.lethal(c, enemy, crystal, 4) and c.zerus.lethal(c, enemy, crystal, 5), "lethal marker reads the configured stack requirement")
	c.cooldowns.E = c.cooldown_after_haste(crystal)
	shatter_now(c, enemy, 5)
	check(not enemy.alive and is_equal_approx(c.cooldowns.E, c.cooldown_after_haste(crystal) * 0.75), "shatter applies its configured execute and cooldown refund")
	c.level = 15
	c.skill_points = 2
	var leash: float = c.abilities.Q.leash_range
	var reach: float = c.abilities.W.field_reach
	check(c.order_pick_talent(1) and c.abilities.Q.leash_range > leash, "Long Wick applies on pick")
	check(c.order_pick_talent(1) and c.abilities.W.field_reach > reach, "Deep Seep applies on pick")
	c.position = Vector3.ZERO
	Game.obstacles = PackedVector3Array([Vector3(2, 0, 0.5)])
	c.zerus.cast(c, c.abilities.W, Vector3.RIGHT * 5)
	c._tick_dash(1)
	check(c.position.x < 2, "Seep stops on the near side of a rock")
	Game.obstacles = PackedVector3Array()
	Game.walls = LaneWalls.new(PackedVector4Array([Vector4(3,-3,3,3)]))
	c.zerus.cast(c, c.abilities.W, Vector3.RIGHT * 5)
	check(c._dash_target.x < 3, "Seep stops on the near side of a wall")
	c.die(enemy)
	c._respawn()
	check(c.targetable and not c.dashing, "death during Seep restores targeting and cancels the dash")
	var creep := Minion.new()
	c.zerus.assists[creep] = Game.match_time + crystal.shatter_assist_window
	c.cooldowns.R = 8
	c.cooldowns.E = 5
	c.zerus.unit_died(c, creep, c)
	check(c.cooldowns.R == 8 and c.cooldowns.E == 5, "direct shatter on a minion gives no refund")
	creep.free()
	print("Zerus failures: ", failures)
	get_tree().quit(1 if failures else 0)


func check_shroud_escape() -> void:
	var c := Champion.new()
	c.apply_data(load("res://data/zerus.tres"), Game.TEAM_BLUE)
	add_child(c)
	var foe := Champion.new()
	foe.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(foe)
	var camp := Monster.new()
	camp.team = Game.TEAM_NEUTRAL
	add_child(camp)
	camp.position = Vector3.RIGHT * 5
	c.spawn_point = Vector3.LEFT * 12
	c.ranks.W = 1
	var escape := BotAI.new()
	escape.champ = c
	escape.enemy = camp
	foe.position = Vector3.RIGHT * 2
	c.cooldowns.R = 5
	escape._retreat()
	check(c.cooldowns.W > 0 and c.zerus.fields.back().pos == foe.position and c.move_target == c.spawn_point, "Shroud slows the pursuing Voyager and keeps walking")
	c.cooldowns.R = 0
	escape._retreat()
	check(c.zerus.winding_up() and not c.dashing, "Shroud casts Phase Change before Seep")
	Game.match_time += c.abilities.R.delay
	c.zerus.tick(c, 0)
	escape._retreat()
	check(c.dashing and c._dash_target.x < 0, "newly Condensed Zerus Seeps away on its next decision")
	c._tick_dash(1)
	c.position = Vector3.ZERO
	c.cooldowns.R = 0
	c.cooldowns.W = 0
	c.mana = c.max_mana
	escape.free()
	camp.free()
	foe.free()
	c.free()


func check_seep_decisions() -> void:
	var c := Champion.new()
	c.apply_data(load("res://data/zerus.tres"), Game.TEAM_BLUE)
	add_child(c)
	var foe := Champion.new()
	foe.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(foe)
	var camp := Monster.new()
	camp.team = Game.TEAM_NEUTRAL
	add_child(camp)
	camp.position = Vector3.RIGHT * 5
	c.spawn_point = Vector3.LEFT * 12
	c.ranks.W = 1
	c.zerus.change_form(c, "condensed")
	c.cooldowns.Q = 5
	c.cooldowns.E = 5
	var bot := BotAI.new()
	bot.champ = c
	bot.enemy = camp
	check(not bot._try_abilities(0.6) and c.cooldowns.W == 0, "Zerus saves Seep when attacking a neutral camp")
	bot.enemy = foe
	foe.position = Vector3.RIGHT * 10
	check(not bot._try_abilities(1) and c.cooldowns.W == 0, "Zerus holds Seep when its landing falls short")
	foe.position = Vector3.RIGHT * 5
	bot.temperament = 0.0
	check(not bot._try_abilities(1) and c.cooldowns.W == 0, "Zerus holds Seep in an unfavorable fight")
	bot.temperament = 5.0
	check(bot._try_abilities(1) and c.dashing, "Zerus uses Seep to reach a Voyager in a favorable fight")
	c._tick_dash(1)
	c.position = Vector3.ZERO
	c.cooldowns.W = 0
	foe.position = Vector3.RIGHT * 2
	bot._retreat()
	check(c.dashing and c._dash_target.x < 0, "Zerus uses Seep toward home when pursued")
	c._tick_dash(1)
	c.position = Vector3.ZERO
	bot._retreat()
	check(c.cooldowns.R > 0, "Zerus casts Phase Change when pursued with Seep on cooldown")
	bot.free()
	camp.free()
	foe.free()
	c.free()


func check_bot_crystallize(c: Champion, target: Champion) -> void:
	var original_hp := target.hp
	target.hp = 1
	c.cooldowns.Q = 5
	c.cooldowns.W = 5
	check(not c.zerus.bot_cast(c, target), "bot holds Phase Change against an unmarked low-health Voyager")
	var crystal := c.zerus.condensed_e(c)
	var creep := Minion.new()
	creep.configure("melee", target.team)
	add_child(creep)
	creep.position = target.position
	creep.hp = 1
	c.cooldowns.Q = 0
	c.mana = c.max_mana * 0.49
	check(not c.zerus.bot_cast(c, creep) and c.cooldowns.Q == 0, "Shroud saves mana against minions with a visible Voyager nearby")
	c.cooldowns.Q = 5
	c.mana = c.max_mana
	c.zerus.add_mark(c, creep, crystal.shell_min_stacks)
	check(not c.zerus.bot_cast(c, creep) and c.cooldowns.R == 0, "bot holds Phase Change for a lethal marked minion")
	c.zerus.add_mark(c, target, crystal.shell_min_stacks)
	check(not c.zerus.bot_cast(c, creep) and c.cooldowns.R == 0, "a nearby marked Voyager cannot trigger an ultimate aimed at a minion")
	c.mana = crystal.mana_cost - 1
	check(not c.zerus.bot_cast(c, target) and c.cooldowns.R == 0, "bot holds Phase Change below the Crystallize mana cost")
	c.mana = crystal.mana_cost
	c.inactive_cooldowns.E = 1
	check(not c.zerus.bot_cast(c, target) and c.cooldowns.R == 0, "bot holds Phase Change while Condensed E is cooling down")
	c.inactive_cooldowns.E = 0
	c.ranks.E = 0
	check(not c.zerus.bot_cast(c, target) and c.cooldowns.R == 0, "bot holds Phase Change with unlearned E")
	c.ranks.E = 1
	check(c.zerus.bot_cast(c, target) and c.cooldowns.R > 0, "bot switches for a lethal marked Voyager at the exact Crystallize mana cost")
	Game.match_time += c.abilities.R.delay
	c.zerus.tick(c, 0)
	check(c.zerus_form == "condensed", "Phase Change enters Condensed Form")
	c.cooldowns.R = 0
	c.mana = c.max_mana
	c.cooldowns.Q = 5
	c.cooldowns.W = 5
	c.ranks.E = 0
	check(not c.zerus.bot_cast(c, target) and c.cooldowns.E == 0, "bot holds unlearned Crystallize")
	c.ranks.E = 1
	c.zerus.marks.erase(target)
	check(not c.zerus.bot_cast(c, creep) and c.cooldowns.E == 0, "bot holds Crystallize for a lethal marked minion")
	c.zerus.marks.clear()
	check(not c.zerus.bot_cast(c, target) and c.cooldowns.E == 0, "bot holds Crystallize with no Residue nearby")
	c.zerus.add_mark(c, target, crystal.shell_min_stacks)
	var original_position := target.position
	target.position = c.position + Vector3.RIGHT * (crystal.radius + 0.1)
	check(not c.zerus.bot_cast(c, target), "bot holds Crystallize when the lethal target is outside its radius")
	target.position = original_position
	check(c.zerus.bot_cast(c, target) and c.cooldowns.E > 0, "bot casts Crystallize on a lethal marked target in range")
	c.zerus.pending.clear()
	c.cooldowns.E = 0
	target.hp = original_hp
	c.zerus.add_mark(c, target, 4)
	c.zerus.marks.erase(target)
	c.zerus.add_mark(c, target, int(c.passive_value("count")))
	check(c.zerus.bot_should_crystallize(c), "one full-health Voyager at the Residue cap warrants Crystallize")
	c.zerus.marks.erase(target)
	c.zerus.add_mark(c, target, 4)
	creep.hp = creep.max_hp
	c.zerus.add_mark(c, creep, 4)
	check(not c.zerus.bot_cast(c, target), "a marked minion does not count as a second Voyager")
	var second := Champion.new()
	second.apply_data(target.data, target.team)
	add_child(second)
	second.position = target.position
	c.zerus.add_mark(c, second, 4)
	check(c.zerus.bot_cast(c, target) and c.cooldowns.E > 0, "bot casts on two heavily marked Voyagers")
	c.zerus.pending.clear()
	c.zerus.marks.clear()
	creep.position = c.position + Vector3.LEFT
	c.zerus.add_mark(c, creep, 4)
	c.cooldowns.Q = 0
	check(c.zerus.bot_cast(c, target) and c.zerus.tether.get("target") == target, "Wick prioritizes the current Voyager over a heavily marked minion")
	c.zerus.tether.clear()
	c.zerus.marks.clear()
	creep.free()
	second.free()
	c.cooldowns.E = 0
	c.cooldowns.Q = 0
	c.cooldowns.W = 0
	c.zerus.change_form(c, "shroud")
	c.cooldowns.Q = 0
	c.cooldowns.W = 0


func shatter_now(c: Champion, target: Champion, n: int) -> void:
	c.zerus.shells[target] = {"a": c.abilities.E, "n": n, "at": Game.match_time}
	c.zerus.tick(c, 0)


## A jump in a replay frees everything on the map, field rings included
## (ClientWorld._clear_effects).
func check_rings_after_jump(c) -> void:
	c.zerus.present(c)
	var rings: Dictionary = c.zerus._rings
	check(rings.size() == 2, "each field has a ring")
	for ring in rings.values():
		ring.free()
	c.zerus.present(c)
	check(rings.size() == 2 and rings.values().all(func(r) -> bool: return is_instance_valid(r)), "after a jump they get new ones")
	for ring in rings.values():
		ring.free()
	var fields: Array = c.zerus.fields.duplicate()
	c.zerus.fields.clear()
	c.zerus.present(c)
	check(rings.is_empty(), "and rings that are already gone are forgotten")
	c.zerus.fields.append_array(fields)


func _residue_on(t: Node) -> int:
	var m := t.get_node_or_null("ZerusResidue")
	return m.count if m != null else 0
