extends Node
## Headless smoke test for champion select. Run from the project folder:
##   godot --headless --path . res://tests/champion_smoke.tscn
## (A scene rather than `-s`, because `-s` scripts compile before the Game
## autoload exists.) It moves itself to the root so it survives scene changes.
## 1. The select screen appears, a number key picks, Enter starts the match.
## 2. For every champion in res://data/: a match starts with you as that
##    champion, the HUD is wired to it, and Q, W and E each cast and do what
##    their kind says (hit an enemy, dash, shield, heal, empower).
##    It also checks leveling: abilities start unlearned, Ctrl+Q learns Q,
##    R unlocks at level 6, and the passive's trigger fires its effect.
## 3. R after the match keeps the pick; F1 goes back to the select screen.
## 4. Leveling: talents open at level 10 and Ctrl+1 takes one; leftover
##    points buy stats (Ctrl+1-4); bots spend their skill points (R first),
##    pick talents and spend leftovers on stats.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(k: Key, ctrl := false) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.ctrl_pressed = ctrl
		ev.pressed = pressed
		Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(3)


func _game() -> Node:
	return Game


func _run() -> void:
	var game := _game()
	var champions := ChampionSelect.find_champions()
	_check(champions.size() >= 5, "select screen finds %d Voyagers" % champions.size())

	# 1. Select screen flow.
	game.picked_champion = null
	game.picked_team_size = 5 # Relay Prime uses the full Voyager grid.
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var select := _find(get_tree().current_scene, "ChampionSelect")
	_check(select != null, "select screen shows when no Voyager is picked")
	_check(game.player == null, "no match runs behind the select screen")
	var next: ChampionData = champions[wrapi(select._selected + 1, 0, champions.size())]
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	# 5v5 Relay Prime: Enter opens the Jammer pick first; 2 picks a spot, Enter places it.
	if select._jammer_applies():
		_check(select._jammer_on and game.player == null, "Enter opens the Jammer pick before the match")
		await _key(KEY_2)
		_check(select.jammer_spots[0] == 1, "key 2 picks Jammer spot 2")
		await _key(KEY_ENTER)
	await _frames(5)
	_check(game.player != null and game.player.data == next, "Right + Enter starts as %s" % next.display_name)
	_check(_find(get_tree().current_scene, "ChampionSelect") == null, "select screen is gone once the match starts")

	# 2. Every champion (or only `-- names=capcom,rover`).
	var only: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("names="):
			only = arg.substr(6).split(",")
	for d in champions:
		if not only.is_empty() and not d.resource_path.get_file().get_basename() in only:
			continue
		await _test_champion(d)

	# 3. Restart keeps the pick, F1 picks again.
	var last: ChampionData = game.player.data if game.player != null else champions[-1]
	game.end_match(game.TEAM_RED)
	await _frames(2)
	await _key(KEY_R)
	await _frames(5)
	_check(game.player != null and game.player.data == last, "R after the match replays as %s" % last.display_name)
	await _key(KEY_F1)
	await _frames(5)
	_check(_find(get_tree().current_scene, "ChampionSelect") != null and game.player == null, "F1 returns to Voyager select")

	# 4. Talents and bots spending points.
	await _test_leveling(champions[0])

	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _find(node: Node, class_id: String) -> Node:
	for c in node.get_children():
		if c.get_script() != null and c.get_script().get_global_name() == class_id:
			return c
	return null


func _test_champion(d: ChampionData) -> void:
	var game := _game()
	print("\n== %s (%s)" % [d.display_name, d.champion_class])
	game.picked_champion = d
	game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	OpenDeck.clear()
	var main := get_tree().current_scene
	var p = game.player
	_check(p != null and p.data == d and p.is_player, "you play %s" % d.display_name)
	if p == null:
		return
	var blue := []
	var red := []
	for u in game.units:
		if u.is_champion:
			(blue if u.team == game.TEAM_BLUE else red).append(u)
	_check(blue.size() == 2 and red.size() == 2, "2v2: %d blue, %d red" % [blue.size(), red.size()])
	var names := {}
	for u in blue:
		names[u.data.display_name] = true
	_check(names.size() == blue.size(), "no duplicate Voyager on your team")

	var hud: Hud = _find(main, "Hud")
	_check(hud != null and hud.champ == p, "HUD follows your Voyager")
	if hud != null:
		_check(hud._panel.champ == p and hud._items.champ == p and hud._shop.champ == p, "HUD panel, item bar and shop use your Voyager")
		for k in p.ability_order:
			var tip: String = hud._panel._ability_tooltip(p.abilities[k])
			_check(tip.begins_with("[%s] %s" % [k, p.abilities[k].display_name]), "HUD tooltip for %s: %s" % [k, tip.get_slice("\n", 0)])
			_check(tip.get_slice_count("\n") >= 3 and not tip.get_slice("\n", 1).begins_with(p.abilities[k].kind), "HUD tooltip for %s explains it: %s" % [k, tip.get_slice("\n", 1)])

	# Freeze the bots so they don't interfere, then line up a target.
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var ally = blue[1]
	var enemy = red[0]

	# Skill points: one at level 1, nothing learned, Ctrl+Q learns Q.
	var first: String = p.ability_order[0]
	_check(p.level == 1 and p.skill_points == 1 and p.ability_rank(first) == 0 and (not p.can_cast(first) or p.abilities[first].kind == "brood_shift"), "starts at level 1 with 1 skill point and nothing learned")
	if p.abilities.has("R"):
		_check(not p.can_level_ability("R"), "R can't be learned at level 1")
	else:
		print("TODO  %s has no ultimate (R) yet" % d.display_name)
	if d.passive == null:
		print("TODO  %s has no passive yet" % d.display_name)
	await _key(KEY_Q, true)
	_check(p.ability_rank("Q") == 1 and p.skill_points == 0, "Ctrl+Q learns Q (rank %d)" % p.ability_rank("Q"))
	_check(p.cooldowns["Q"] == 0.0, "Ctrl+Q does not cast Q")
	while p.level < 6:
		p.gain_xp(p.xp_to_next())
	if p.abilities.has("R"):
		_check(p.can_level_ability("R"), "R can be learned at level 6")
	while p.level < 18:
		p.gain_xp(p.xp_to_next())
	p.skill_points = 20
	for k in p.ability_order:
		while p.order_level_ability(k):
			pass
		_check(p.ability_rank(k) == p.max_rank(k), "%s at max rank %d by level 18" % [k, p.ability_rank(k)])
	var q0: AbilityData = p.base_abilities[first]
	if q0.damage_per_rank != 0.0:
		_check(p.abilities[first].damage > q0.damage, "%s grows with rank (%d -> %d)" % [first, int(q0.damage), int(p.abilities[first].damage)])
	if hud != null:
		_check(hud._panel._passive_tooltip() != "" and hud._panel._level_tooltip().begins_with("Level 18"), "HUD passive and level tooltips")

	for k in p.ability_order:
		await _test_ability(p, ally, enemy, p.abilities[k])
	if d.passive != null:
		await _test_passive(p, ally, enemy, d.passive)
		if d.passive.trigger == "attack_stacks":
			await _test_attack_stacks(p, red, d.passive)
	for k in p.ability_order:
		if p.abilities[k].kind == "empower":
			await _test_attack_reset(p, enemy, k)
	# Monolith's rework: Grav Well's pull, Singularity's drag, Mass Shell's
	# burst and Event Horizon's slow aura.
	for k in p.ability_order:
		var ab: AbilityData = p.abilities[k]
		if ab.kind == "area" and ab.land_pull > 0.0:
			await _test_land_pull(p, enemy, ab)
		if ab.kind == "area" and ab.drag_speed > 0.0:
			await _test_drag(p, enemy, ab)
		if ab.kind == "area" and ab.center_pull > 0.0:
			await _test_center_pull(p, enemy, ab)
		if ab.kind == "shield" and ab.shield_burst_share > 0.0:
			await _test_shell_burst(p, enemy, ab)
	if d.passive != null and d.passive.slow_aura_radius > 0.0:
		await _test_slow_aura(p, enemy, d.passive)


## A full-health enemy with no crowd control on it, rooted in place (so
## its bot can't walk it around mid-test; roots don't stop pulls or drags).
func _fresh_enemy(enemy) -> void:
	_revive(enemy)
	enemy.hp = enemy.max_hp
	enemy.stun_time = 0.0
	enemy.slow_time = 0.0
	enemy.shield = 0.0
	enemy.knocked = false
	enemy.airborne_until = 0.0
	enemy.root_until = Game.match_time + 30.0


func _ready_cast(p, a: AbilityData) -> void:
	p.cooldowns[a.key] = 0.0
	p.mana = p.max_mana
	p.stun_time = 0.0
	p.shield = 0.0
	p.shield_time = 0.0


## Grav Well: an enemy inside the circle ends up closer to the caster after
## it lands (pulled in, but not through the caster).
func _test_land_pull(p, enemy, a: AbilityData) -> void:
	var label := "%s %s" % [a.key, a.display_name]
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_fresh_enemy(enemy)
	_place(enemy, me + Vector3(minf(a.radius - 0.2, 2.6), 0, 0))
	_ready_cast(p, a)
	var gap := _flat(p.global_position, enemy.global_position)
	_check(p.cast(a.key, p.global_position), label + ": casts for the pull test")
	if a.follow_caster:
		_place(p, me + Vector3(0, 0, 7))
		_place(enemy, p.global_position + Vector3(gap, 0, 0))
	await _wait(a.delay + 0.45)
	var after := _flat(p.global_position, enemy.global_position)
	_check(after < gap - 0.5, label + ": pulls the enemy it hits in toward you (%.1f -> %.1f m)" % [gap, after])
	_check(after >= p.radius + enemy.radius, label + ": stops at melee range (%.1f m)" % after)


	if a.follow_caster:
		var old: Vector3 = p.global_position
		_place(p, me)
		_place(enemy, old)
		enemy.slow_time = 0.0
		# The well ticks every 0.5 s: past its second tick, well before its third.
		await _wait(0.3)
		_check(enemy.slow_time <= 0.0, label + ": no slow at the former center")
		_place(enemy, me + Vector3(1.8, 0, 0))
		await _wait(0.55)
		_check(enemy.slow_time > 0.0, label + ": slow follows the caster")


## Singularity: an enemy standing inside, trying to walk out, is dragged
## toward the center while it charges and is still caught when it lands.
func _test_drag(p, enemy, a: AbilityData) -> void:
	var label := "%s %s" % [a.key, a.display_name]
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_fresh_enemy(enemy)
	var center := me + Vector3(5.0, 0, 0)
	_place(enemy, center + Vector3(0, 0, a.radius * 0.4))
	_ready_cast(p, a)
	var start := _flat(enemy.global_position, center)
	_check(p.cast(a.key, center), label + ": casts for the drag test")
	await _wait(a.delay * 0.6)
	var mid := _flat(enemy.global_position, center)
	_check(mid < start - 0.2, label + ": drags an enemy toward the center while it charges (%.1f -> %.1f m)" % [start, mid])
	await _wait(a.delay * 0.4 + 0.2)
	if a.stun_duration > 0.0:
		_check(enemy.stun_time > 0.0, label + ": the dragged enemy is still caught by the stun")
	else:
		_check(enemy.hp < enemy.max_hp, label + ": the dragged enemy is still caught when it lands")


## Attract: an enemy inside the circle, off its center, is pulled toward the
## center when it lands.
func _test_center_pull(p, enemy, a: AbilityData) -> void:
	var label := "%s %s" % [a.key, a.display_name]
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_fresh_enemy(enemy)
	var center := me + Vector3(minf(5.0, a.cast_range - 1.0), 0, 0)
	_place(enemy, center + Vector3(0, 0, a.radius * 0.8))
	_ready_cast(p, a)
	var start := _flat(enemy.global_position, center)
	_check(p.cast(a.key, center), label + ": casts for the pull test")
	await _wait(a.delay + 0.45)
	var after := _flat(enemy.global_position, center)
	_check(after < start - 0.5, label + ": pulls the enemy toward its center (%.1f -> %.1f m)" % [start, after])


## Mass Shell: if the shield runs out with some left, enemies near the
## caster take damage; a shield broken to zero doesn't burst.
func _test_shell_burst(p, enemy, a: AbilityData) -> void:
	var label := "%s %s" % [a.key, a.display_name]
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_fresh_enemy(enemy)
	_place(enemy, me + Vector3(minf(a.shield_burst_radius - 0.5, 2.0), 0, 0))
	_ready_cast(p, a)
	var bursts := [0]
	var count := func(kind: String, _u, _pos, _info) -> void:
		if kind == "shell_burst":
			bursts[0] += 1
	Game.fx.connect(count)
	_check(p.cast(a.key, p.global_position), label + ": casts for the burst test")
	await _frames(2)
	if a.move_speed_pct > 0.0 and a.buff_duration > 0.0:
		_check(p.haste_time > 0.0, label + ": also speeds you up (%.1f s)" % p.haste_time)
	var hp0: float = enemy.hp
	await _wait(a.duration + 0.3)
	_check(bursts[0] == 1 and enemy.hp < hp0 - 1.0, label + ": what's left of the shield bursts on nearby enemies when it runs out (%d bursts, %d -> %d)" % [bursts[0], int(hp0), int(enemy.hp)])
	_fresh_enemy(enemy)
	_place(enemy, me + Vector3(1.5, 0, 0))
	_ready_cast(p, a)
	p.cast(a.key, p.global_position)
	await _frames(2)
	p.shield = 0.0
	await _wait(a.duration + 0.3)
	_check(bursts[0] == 1, label + ": a broken shield doesn't burst (%d bursts)" % bursts[0])
	Game.fx.disconnect(count)


## Event Horizon: an enemy near the Voyager is slowed; one far away isn't.
func _test_slow_aura(p, enemy, pd: PassiveData) -> void:
	var label := "passive %s" % pd.display_name
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_fresh_enemy(enemy)
	_place(enemy, me + Vector3(pd.slow_aura_radius * 0.6, 0, 0))
	await _wait(0.4)
	_check(enemy.is_slowed(), label + ": slows an enemy %.1f m away" % (pd.slow_aura_radius * 0.6))
	_fresh_enemy(enemy)
	_place(enemy, me + Vector3(pd.slow_aura_radius + 3.0, 0, 0))
	enemy.slow_time = 0.0
	await _wait(0.6)
	_check(not enemy.is_slowed(), label + ": doesn't slow an enemy outside %.1f m" % pd.slow_aura_radius)


## attack_stacks passives (Coil's Polarity): stacks cap at `count`, only the
## attacks after that shock, the shock reaches a second enemy near the target
## (not one farther away), and the stacks fall off after stack_duration.
func _test_attack_stacks(p, red: Array, pd: PassiveData) -> void:
	var label := "passive %s" % pd.display_name
	var target = red[0]
	var near = red[1] if red.size() > 1 else null
	for u in red:
		_revive(u)
		u.hp = u.max_hp
		u.shield = 0.0
	_place(target, p.global_position + Vector3(1.4, 0, 0))
	if near != null:
		_place(near, target.global_position + Vector3(0, 0, pd.radius * 0.6))
	p.passive_stacks = 0
	p.passive_cooldown_left = 0.0
	var near_hp: float = near.hp if near != null else 0.0
	var seen := []
	var watch := func(kind: String, unit, _pos, info: Dictionary) -> void:
		if kind == "passive" and unit == p and str(info.get("effect", "")).begins_with("charged_"):
			seen.append(str(info["effect"]))
	Game.fx.connect(watch)
	for i in pd.count:
		p._release_attack(target)
	await _frames(2)
	_check(seen == ["charged_on"], label + ": full charge sends a charged_on event for online puppets (%s)" % [seen])
	_check(p.passive_stacks == pd.count, label + ": %d attacks build %d stacks (%d)" % [pd.count, pd.count, p.passive_stacks])
	if near != null:
		_check(near.hp >= near_hp - 0.5, label + ": no shock before the stacks are full")
	p._release_attack(target)
	await _frames(2)
	_check(p.passive_stacks == pd.count, label + ": stacks cap at %d (%d)" % [pd.count, p.passive_stacks])
	if near != null:
		_check(near.hp < near_hp - 1.0, label + ": at full stacks an attack shocks an enemy %.1f m from the target (%d -> %d)" % [pd.radius * 0.6, int(near_hp), int(near.hp)])
		near.hp = near.max_hp
		_place(near, target.global_position + Vector3(0, 0, pd.radius + 2.5))
		near_hp = near.hp
		p._release_attack(target)
		await _frames(2)
		_check(near.hp >= near_hp - 0.5, label + ": the shock doesn't reach past %.1f m" % pd.radius)
	await _wait(pd.stack_duration + 0.4)
	_check(p.passive_stacks == 0, label + ": stacks fall off after %.1f s without attacking (%d left)" % [pd.stack_duration, p.passive_stacks])
	_check(seen.size() == 2 and seen[1] == "charged_off", label + ": and a charged_off event when they fall off (%s)" % [seen])
	Game.fx.disconnect(watch)


## An empower (Charged Fist) resets the attack timer, so the empowered attack
## comes out at once instead of waiting out the last swing.
func _test_attack_reset(p, enemy, k: String) -> void:
	p.cooldowns[k] = 0.0
	p.mana = p.max_mana
	p.stun_time = 0.0
	p._attack_cooldown = 1.0 / p.current_attack_speed()
	var origin: Vector3 = p.global_position
	var a: AbilityData = p.abilities[k]
	var point: Vector3 = origin + Vector3(8, 0, 0) if a.empower_dash_distance > 0.0 else enemy.global_position
	var ok: bool = p.cast(k, point)
	if a.empower_dash_distance > 0.0:
		await _wait(0.35)
		_check(absf(_flat(origin, p.global_position) - 4.0) < 0.15 and p.empower_time > 0.0, "Charged Fist travels 4 m and empowers on arrival")
		_check(is_equal_approx(p.base_abilities[k].cooldown, 9.0), "Charged Fist base cooldown is 9 s")
		_place(p, origin)
		var saved_walls = Game.walls
		var x := origin.x + 2.5
		Game.walls = LaneWalls.new(PackedVector4Array([Vector4(x, origin.z - 3, x, origin.z + 3)]))
		p.cooldowns[k] = 0.0
		p.mana = p.max_mana
		ok = ok and p.cast(k, point)
		await _wait(0.35)
		Game.walls = saved_walls
		_check(p.global_position.x > origin.x and p.global_position.x < x - p.radius, "Charged Fist stops before a lane wall")
	_check(ok and p._attack_cooldown <= 0.0, "%s %s resets the attack timer (%.2f s left)" % [k, p.abilities[k].display_name, p._attack_cooldown])


## Makes the passive's trigger happen and checks its effect lands.
func _test_passive(p, ally, enemy, pd: PassiveData) -> void:
	if p.kit != null and not pd.kit_nums.is_empty():
		return  # its own test covers it (tests/<id>_smoke)
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_place(ally, me + Vector3(0, 0, 2.0))
	_revive(enemy)
	_place(enemy, me + Vector3(3, 0, 0))
	enemy.hp = enemy.max_hp
	enemy.shield = 0.0
	enemy.slow_time = 0.0
	enemy.stun_time = 0.0
	ally.hp = ally.max_hp * 0.5
	ally.shield = 0.0
	p.shield = 0.0
	p.hp = p.max_hp
	p.mana = p.max_mana * 0.5
	p.haste_time = 0.0
	p.passive_cooldown_left = 0.0
	p.passive_alternate = false
	p.attack_counter = 0
	for k in p.cooldowns:
		p.cooldowns[k] = 5.0
	enemy.mark_time = 0.0
	enemy.marked_by = null
	enemy.shred_time = 0.0
	enemy.shred_stacks = 0
	# A condition the passive needs: blind the target so it can't see you.
	if pd.condition == "unaware":
		enemy.apply_sight_cap(0.5, 2.0)
	if pd.effect == "cleave_heal":
		p.hp = p.max_hp * 0.5
	var before := {"enemy_hp": enemy.hp, "ally_hp": ally.hp, "hp": p.hp}
	var label := "passive %s (%s -> %s)" % [pd.display_name, pd.trigger, pd.effect]
	if pd.effect == "feeding_time":
		p.shark.reset(p)
		p._release_attack(enemy)
		_check(p.mana == pd.shark_rules.attack_voyager, label + ": a Voyager attack builds Shark Bar")
		return
	if pd.effect == "residue":
		p.zerus.make_field(p, p.base_abilities.Q.at_rank(1), enemy.global_position)
		await _wait(1.2)
		_check(p.zerus.stacks(enemy) > 0, label + ": staying in dust adds Residue")
		return
	if pd.effect == "breaching_hammer":
		p.sapper.arm(p)
		var hammer_hp: float = enemy.hp
		p.sapper.attack(p, enemy)
		_check(enemy.hp < hammer_hp and p.sapper.hammer_left == 0, label + ": empowered hit consumes the window")
		return
	if pd.effect == "clear_the_pad":
		LaunchpadKit.launch(p, p, p.global_position + Vector3.RIGHT, p.base_abilities.E.at_rank(1))
		LaunchpadKit.tick_flight(p, 0.5)
		_check(p.damage_cut > 0 and p.pad_passive == pd, label + ": landing grants protection and next-attack slow")
		return
	if pd.effect == "gravity_assist":
		p.flyby.last_pos = p.global_position
		p.flyby.dash_assisted = false
		p.flyby.sweep(p, enemy.global_position)
		_check(p.flyby.assist_left > 0 and p.haste_time > 0, label + ": close pass empowers an attack and grants haste")
		return
	if pd.effect == "right_of_way":
		var partner := preload("res://tests/coupler_fixture.gd").link_enemy(p, enemy)
		enemy.apply_stun(0.5)
		_check(partner.stun_time >= 0.5 * p.abilities.Q.cc_share - 0.01, "Hitch Chain's link copies an outside stun")
		enemy.stun_time = 0.0
		p.way_time = pd.ram_ready_time
		var gap := _flat(p.global_position, enemy.global_position)
		p._release_attack(enemy)
		await _wait(0.4)
		_check(p.way_time < pd.ram_ready_time and enemy.hp < before["enemy_hp"] - pd.amount * 0.3 and _flat(p.global_position, enemy.global_position) > gap + pd.ram_distance * 0.5, label + ": the ready attack rams its target back")
		return
	if pd.effect == "copilot":
		p.gemini.attacks = pd.count - 1
		p.gemini.handoff_left = 0
		p.gemini.set_form(p, false)
		var base_hit: float = p.damage_after_resist(p.attack_damage, enemy, Unit.DMG_KINETIC)
		p._release_attack(enemy)
		_check(before.enemy_hp - enemy.hp > base_hit and p.gemini.attacks == 0, label + ": fourth attack adds the other pilot's hit")
		return
	if pd.effect == "thin_crust":
		var health_before_crack: float = enemy.hp
		p.geyser.crack(p, enemy.global_position)
		await _wait(p.passive_value("crack_delay") + 0.05)
		_check(enemy.hp < health_before_crack, label + ": crack erupts on the target")
		return
	if pd.effect == "tip_weight":
		_place(enemy, p.global_position + Vector3.RIGHT * (p.radius + enemy.radius + 2.5))
		p.hp = p.max_hp * 0.5
		var hp_before_tip: float = p.hp
		p._release_attack(enemy)
		_check(p.hp >= hp_before_tip + p.max_hp * 0.03 - 0.01, label + ": a cable-tip attack heals Hawser")
		return
	match pd.trigger:
		"attack_count":
			for i in pd.count:
				p._release_attack(enemy)
			await _wait(0.6)
		"charged_attack":
			p._release_attack(enemy)
			await _wait(0.6)
		"attack_stacks":
			# Fill the stacks, then one more attack fires the effect.
			p.passive_stacks = 0
			for i in pd.count + 1:
				p._release_attack(enemy)
			await _wait(0.3)
		"ability_hit":
			if pd.effect == "clock":
				AbilityRunner.hit(p, enemy, 1.0, p.abilities["Q"])
			else:
				p.on_ability_hit(enemy)
		"ability_cast":
			p._passive_event("ability_cast", null)
		"support_or_damage":
			p._passive_heal_ready.clear()
			enemy.take_damage(10.0, p, Unit.DMG_ENERGY)
		"low_health":
			p.hp = p.max_hp * (pd.threshold + 0.02)
			p.take_damage(p.max_hp * 0.1, null)
		"takedown":
			# Passives that also count assists are checked on the assist path.
			if pd.include_assists:
				p.on_assist(enemy)
				label += " on an assist"
			else:
				p.on_takedown(enemy)
		"enemy_dash":
			if pd.from_buffed_allies:
				# Pressure Front: measured from an ally under the caster's buff.
				p.note_buffed(ally, 3.0)
			enemy.note_dash()
		"flux":
			p.passive_stacks = 0
			for i in pd.count:
				p._cast_serial += 1
				p.on_ability_hit(enemy)
				p.on_ability_hit(enemy)
			_check(p.passive_stacks == pd.count, label + ": one stack per cast, %d casts fill it (%d)" % [pd.count, p.passive_stacks])
			before["gap"] = _flat(p.global_position, enemy.global_position)
			enemy.root_until = 0.0
			p._cast_serial += 1
			p.on_ability_hit(enemy)
			await _wait(0.4)
		"flock_mark":
			for i in pd.count + 1:
				p.note_flock_hit(enemy)
			await _wait(0.1)
		"stack_marks":
			StackMarks.clear(enemy)
			for i in pd.count:
				p.on_ability_hit(enemy)
			_check(StackMarks.count(p, enemy) == pd.count, label + ": ability hits stack %d marks" % StackMarks.count(p, enemy))
			before["enemy_hp"] = enemy.hp
			p._roadmap_hit(enemy, false)
		"magnetize":
			p.on_ability_hit(enemy)
			await _wait(0.4)
		"afterimage":
			p.note_dash()
			await _frames(2)
		"pack_hunt":
			# Pet and owner both hit inside the window: the target is Hunted,
			# and the owner's next attack cashes it in.
			p.note_hunt_hit(enemy, true)
			p.note_hunt_hit(enemy, false)
			p._release_attack(enemy)
			await _wait(0.6)
		"always" when pd.effect == "focal_length":
			# Place Mirror. A mirror on the line to the target: the hit bounces to a second enemy.
			for m in Mirror.of(p):
				m.queue_free()
			await _frames(1)
			Mirror.place(p, me + Vector3(1.5, 0, 0), 6.0, 2)
			for u in Game.units:
				if u != enemy and u.is_champion and u.team == enemy.team:
					_revive(u)
					_place(u, enemy.global_position + Vector3(0, 0, 2.0))
					u.hp = u.max_hp
					u.shield = 0.0
					before["enemy2"] = u
					before["enemy2_hp"] = u.hp
					break
			p._release_attack(enemy)
			await _wait(0.6)
		"always":
			pass
		"energy_taken":
			p.take_damage(200.0, enemy, Unit.DMG_ENERGY)
			await _frames(1)
		"ally_lethal":
			p.note_ally_shield(ally)
			ally.take_damage(ally.hp + 5000.0, enemy)
			await _frames(2)
	var ok := false
	match pd.effect:
		"cut_off":
			enemy.airlock_marks[p.get_instance_id()] = Game.match_time + 1.0
			ok = AirlockKit.cut_off(p, enemy)
			enemy.airlock_marks.erase(p.get_instance_id())
		"penumbra":
			# An enemy Voyager 3 m away: each second builds Eclipse shield and
			# cuts its healing.
			p.eclipse_pulse_at = 0.0
			await _wait(1.2)
			ok = p.shield > 0.0 and enemy.heal_cut_pct() >= pd.cut_pct - 0.001
		"cascade":
			# A hit adds a shard; the next hit spends it for bonus damage.
			p.passive_stacks = 0
			var q: AbilityData = p.base_abilities["Q"].at_rank(1)
			AbilityRunner.hit(p, enemy, 10.0, q)
			var one: bool = p.passive_stacks == 1
			var hp1: float = enemy.hp
			AbilityRunner.hit(p, enemy, 10.0, q)
			ok = one and p.passive_stacks == 1 and hp1 - enemy.hp > 12.0
		"pressurized":
			ok = p.passive_active and is_equal_approx(p.take_damage(100.0, null, Unit.DMG_TRUE), 85.0)
		"focal_length":
			var e2 = before.get("enemy2")
			_check(e2 != null and e2.hp < before["enemy2_hp"] - 1.0, "Place Mirror: an attack past a mirror bounces to a second enemy")
			for m in Mirror.of(p):
				m.queue_free()
			_place(enemy, p.global_position + Vector3(p.radius + enemy.radius + pd.focal_near, 0, 0))
			var close: float = p._attack_damage_against(enemy)
			_place(enemy, p.global_position + Vector3(p.radius + enemy.radius + pd.focal_far, 0, 0))
			var far_off: float = p._attack_damage_against(enemy)
			ok = absf(far_off / close - 1.0 - pd.amount) < 0.001
		"scrap_plating":
			var slow := AbilityData.new()
			slow.slow_pct = 0.2
			slow.slow_duration = 1.0
			p.passive_stacks = 0
			p.plate_ready_at.clear()
			var resist: float = p.bonus_resist()
			_place(enemy, p.global_position + Vector3(2.0, 0, 0))
			AbilityRunner.hit(ally, enemy, 1.0, slow)
			ok = p.passive_stacks == 1 and absf(p.bonus_resist() - resist - pd.amount) < 0.01
		"reflect_damage":
			ok = enemy.hp < before["enemy_hp"] - 1.0
			var e_hp: float = enemy.hp
			p.take_damage(200.0, enemy, Unit.DMG_KINETIC)
			_check(absf(enemy.hp - e_hp) < 0.5, label + ": kinetic hits aren't reflected")
		"lethal_decoy":
			ok = ally.alive and ally.hp >= 1.0 and ally.veil_time > 0.0 and not ally.targetable
			var decoys: Array = _game().world.get_children().filter(func(n): return n is Decoy)
			_check(not decoys.is_empty(), label + ": leaves a decoy where the ally stood")
			await _wait(pd.duration + 0.2)
			_check(ally.targetable and ally.veil_time <= 0.0, label + ": the ally can be targeted again after %.1f s" % pd.duration)
			p.note_ally_shield(ally)
			ally.take_damage(ally.hp + 5000.0, enemy)
			_check(not ally.alive, label + ": once per %d s per ally" % int(pd.per_ally_cooldown))
			_revive(ally)
		"bonus_damage":
			ok = enemy.hp < before["enemy_hp"] - 1.0
			if pd.trigger == "charged_attack" and pd.slow_pct > 0.0:
				ok = ok and enemy.slow_time > 0.0
		"slow_target":
			ok = enemy.slow_time > 0.0
		"stun_target":
			ok = enemy.stun_time > 0.0
		"second_wind":
			ok = p.second_wind_active and p.shield > 0.0 and p.haste_time > 0.0
		"shield_self":
			ok = p.shield > 0.0
		"cleave_heal":
			ok = p.hp > before["hp"] + 1.0
		"chain_shock":
			ok = enemy.hp < before["enemy_hp"] - 1.0
		"shield_allies":
			ok = ally.shield > 0.0 and p.shield > 0.0
		"heal_allies":
			ok = ally.hp > before["ally_hp"]
		"haste_self":
			ok = p.haste_time > 0.0
		"cooldown_refund":
			ok = p.cooldowns["Q"] < 5.0
		"mark_target":
			ok = enemy.mark_time > 0.0 and enemy.marked_by == p
			if ok:
				# An attack on the marked target deals its bonus.
				var hp0: float = enemy.hp
				p._mark_bonus(enemy)
				ok = enemy.hp < hp0 - 1.0
		"double_shot":
			ok = p.double_shot_time > 0.0
			var hp0: float = enemy.hp
			var base: float = p.damage_after_resist(p._attack_damage_against(enemy), enemy, p.attack_damage_type)
			p._release_attack(enemy)
			await _wait(0.8)
			ok = ok and p.double_shot_time <= 0.0 and hp0 - enemy.hp >= base * 1.45
		"spellblade":
			ok = p.spellblade_time > 0.0
			if ok:
				# The next attack cashes the charge in.
				var hp0: float = enemy.hp
				p._on_attack_landed(enemy, 0.0)
				ok = enemy.hp < hp0 - 1.0 and p.spellblade_time <= 0.0
		"shred_target":
			ok = enemy.armor_shred() > 0.0
		"stats":
			var st: Dictionary = pd.stats_at(p.level)
			ok = st.size() > 0
		"tidal_tithe":
			_place(enemy, p.global_position + Vector3(2.0, 0, 0))
			for i in 8:
				RocheKit.tick(p, 0.05)
			ok = enemy.heal_cut_pct() >= pd.tithe_pct - 0.001
		"trade_wind":
			p.add_timed_stats("smoke_as", {"attack_speed_pct": 0.5}, 5.0)
			ok = is_equal_approx(VelaKit.move_bonus(p), 0.5 * pd.tw_ms_per_as)
			p.timed_stats.erase("smoke_as")
			p.recalculate_stats()
		"drawn_fire":
			ok = KlaxonKit.taunt(p, enemy, 1.0) and enemy.drawn_fire_source == p
			enemy.taunt_time = 0.0
			enemy.taunt_by = null
		"designator":
			var hp0: float = enemy.hp
			PayloadKit.paint_target(p, enemy)
			await _wait(pd.strike_delay + 0.4)
			ok = enemy.hp < hp0 - 1.0
		"free_ride":
			p.stow_crit_until = Game.match_time + pd.exit_crit_window
			ok = is_equal_approx(p._forced_crit_mult(enemy), pd.exit_crit_mult) and p.stow_crit_until <= 0.0
		"flywheel":
			p.spin = 0.0
			TorqueKit.damaged(p, 50.0, enemy)
			ok = is_equal_approx(p.spin, 10.0)
		"high_orbit":
			p.drogue_combat_at = -100.0
			var ready: bool = DrogueKit.orbit_ready(p)
			DrogueKit.note_combat(p, enemy)
			ok = ready and not DrogueKit.orbit_ready(p)
			p.drogue_combat_at = -100.0
		"twin_rhythm":
			var old_tally: int = p.strafe_tally
			p.on_assist(enemy)
			ok = p.strafe_tally == old_tally + pd.takedown_tally
		"proximity_damage":
			# Up close it hits harder; far away it doesn't.
			_place(enemy, p.global_position + Vector3(1.4, 0, 0))
			var near: float = p.outgoing_damage_mult(enemy)
			_place(enemy, p.global_position + Vector3(pd.radius + 2.0, 0, 0))
			var far: float = p.outgoing_damage_mult(enemy)
			ok = near > 1.0 + pd.amount * 0.8 and absf(far - 1.0) < 0.001
			_check(ok, label + ": %.2fx in melee, %.2fx out of range" % [near, far])
		"equal_measure":
			p.hp = p.max_hp * 0.4
			var behind: float = p.outgoing_damage_mult(enemy)
			p.hp = p.max_hp
			var even: float = p.outgoing_damage_mult(enemy)
			ok = absf(behind - (1.0 + pd.amount * 0.6)) < 0.01 and absf(even - 1.0) < 0.001
			_check(ok, label + ": %.2fx while 60%% behind, %.2fx when even" % [behind, even])
		"station_keeping":
			# Held Fast: an enemy Voyager next to you cuts the damage you take.
			enemy.global_position = p.global_position + Vector3(1.5, 0, 0)
			await _wait(0.2)
			var cut: float = p.passive_damage_cut
			enemy.global_position = p.global_position + Vector3(30, 0, 0)
			await _wait(0.2)
			ok = absf(cut - pd.amount) < 0.001 and p.passive_damage_cut == 0.0
			_check(ok, label + ": %d%% less damage with an enemy near, none alone" % roundi(cut * 100.0))
		"dash_guard":
			p.damage_cut_time = 0.0
			p.damage_cut = 0.0
			p.start_dash(p.global_position + Vector3(0, 0, pd.radius), 30.0)
			await _wait(0.5)
			ok = p.damage_cut_time > 0.0 and absf(p.damage_cut - pd.amount) < 0.01
		"toward_haste":
			ally.haste_time = 0.0
			ally.global_position = p.global_position + Vector3(0, 0, 5)
			ally.move_target = p.global_position
			await _wait(0.6)
			ok = ally.haste_time > 0.0
		"heal_near_target":
			ok = ally.hp > before["ally_hp"]
			if ok:
				# Each ally waits per_ally_cooldown; a shield on them doesn't heal again yet.
				var hp_a: float = ally.hp
				ally.grant_shield(30.0, 2.0, p)
				_check(absf(ally.hp - hp_a) < 0.01, label + ": the same ally isn't healed again right away")
				# Its own heal never sets it off again.
				p._passive_heal_ready.clear()
				p._in_passive_heal = true
				p.on_support_or_damage(enemy)
				p._in_passive_heal = false
				_check(absf(ally.hp - hp_a) < 0.01, label + ": its own heal doesn't trigger it")
				# Shielding an ally fires it once the cooldown is over.
				p._passive_heal_ready.clear()
				ally.grant_shield(30.0, 2.0, p)
				_check(ally.hp > hp_a, label + ": shielding an ally heals allies near them")
			if not pd.bonus_stats_per_level.is_empty():
				var k: String = pd.bonus_stats_per_level.keys()[0]
				_check(float(pd.stats_at(25).get(k, 0.0)) > float(pd.stats_at(1).get(k, 0.0)), label + ": %s grows with level (%s at 25)" % [k, pd.stats_at(25).get(k, 0.0)])
				_check(p.get(k) != null and float(p.get(k)) >= float(pd.stats_at(p.level).get(k, 0.0)) - 0.001, label + ": you have it (%s)" % p.get(k))
		"escort_aura":
			ally.haste_time = 0.0
			ally.shield = 0.0
			p.haste_time = 0.0
			p._escort_ready.clear()
			await _wait(0.6)
			ok = ally.haste_time > 0.0 and ally.shield > 0.0 and p.haste_time > 0.0
			if ok:
				# Once escorted, the same ally waits ally_cooldown before the next one.
				ally.shield = 0.0
				await _wait(0.6)
				_check(ally.shield <= 0.0, label + ": the same ally can't be escorted again right away")
		"momentum_frost":
			p.coma_frost = 0.0
			p._coma_time = 0.0
			# Along the lane: The Spire is only 22 m across between its walls.
			# Step off the lane's center line first: towers stand on it and now
			# block walking, and curving around one would restart the build.
			p.global_position.z += 3.0
			p.move_target = Game.clamp_to_map(p.global_position + Vector3(-30, 0, 0))
			await _wait(pd.build_time + 0.6)
			p.move_target = null
			ok = p.coma_frost > 0.0
			if ok:
				var q: AbilityData = p.abilities["Q"]
				var boosted: AbilityData = p._coma_boost(q)
				_check(boosted.slow_pct >= q.slow_pct + pd.slow_pct - 0.001 and p.coma_frost <= 0.0, label + ": the next ability slows %d%% more, then the frost is spent" % roundi(pd.slow_pct * 100.0))
				_check(StatusFx.FLAGS2.has("frosted"), label + ": the frost shows online (FLAGS2)")
		"flux_pull":
			ok = enemy.hp < before["enemy_hp"] - 1.0 and p.passive_stacks == 0
			_check(_flat(p.global_position, enemy.global_position) < before.get("gap", 0.0) - 0.5, label + ": the full-stack hit pulls the target toward you (%.1f -> %.1f m)" % [before.get("gap", 0.0), _flat(p.global_position, enemy.global_position)])
		"route_haste":
			var line := LineHazard.new()
			line.caster = p
			line.team = p.team
			line.a = ally.global_position - Vector3(2, 0, 0)
			line.b = ally.global_position + Vector3(2, 0, 0)
			line.duration = 2.0
			Game.world.add_child(line)
			ally.haste_time = 0.0
			await _wait(0.5)
			ok = ally.haste_time > 0.0 and ally.haste_move_pct >= pd.move_speed_pct - 0.001
			line.queue_free()
		"supply_cycle":
			# Manifest: crates cycle heal, shield, speed.
			ok = "supply_next" in p and pd.effect_label != ""
		"accrete":
			# An enemy ability lands next to you: debris drops; walk over it.
			for k in Pickup.owned_by(p):
				k.queue_free()
			p._debris_ready_at = 0.0
			p.passive_stacks = 0
			AbilityRunner.hit(enemy, p, 1.0, null)
			var pieces: Array = Pickup.owned_by(p, ["debris"])
			ok = pieces.size() == 1
			if ok:
				await _wait(0.1)
				_place(p, pieces[0].global_position)
				await _wait(0.3)
				ok = p.shield > 0.0 and p.passive_stacks == 1
				# The ally can't take Accretor's debris.
				p._debris_ready_at = 0.0
				AbilityRunner.hit(enemy, p, 1.0, null)
				var again: Array = Pickup.owned_by(p, ["debris"])
				if not again.is_empty():
					_place(p, me + Vector3(-4, 0, -4))
					_place(ally, again[0].global_position)
					await _wait(0.3)
					_check(is_instance_valid(again[0]) and not again[0].is_queued_for_deletion(), label + ": allies can't pick up the debris")
					again[0].queue_free()
		"treads":
			# Moving builds Kinetic Resist and Energy Resist; stopping fades it.
			p.treads = 0.0
			var still: float = p.bonus_resist()
			p.move_target = p.global_position + Vector3(0, 0, -8)
			await _wait(1.2)
			var moving: float = p.bonus_resist()
			p.stop()
			await _wait(1.4)
			ok = moving >= still + pd.amount * 0.8 and p.bonus_resist() < moving - pd.amount * 0.5
			_check(ok, label + ": %.0f resist standing, %.0f moving, %.0f after stopping" % [still, moving, p.bonus_resist()])
		"orbit_belt":
			# Belt: the shards are up, and an enemy shot at you breaks one and stops.
			var belt = p.belt
			ok = belt != null and belt.alive_count() == pd.count
			if ok:
				var hp0: float = p.hp
				var shot := Skillshot.new()
				shot.setup(enemy, Vector3(-1, 0, 0), 80.0, 20.0, 8.0, 0.5, null)
				get_tree().current_scene.add_child(shot)
				shot.global_position = enemy.global_position + Vector3(0, 1.0, 0)
				await _wait(0.5)
				_check(p.hp >= hp0 - 0.01 and belt.alive_count() == pd.count - 1, label + ": a shard stops an enemy shot (%d -> %d hp, %d shards left)" % [int(hp0), int(p.hp), belt.alive_count()])
				belt.reset()
		"afterburn":
			# Afterburn: a dash leaves a burning trail; it burns enemies on it
			# and you recharge Re-entry faster standing in it.
			for t in TrailZone.of(p):
				t.queue_free()
			p.start_dash(me + Vector3(4, 0, 0), 20.0)
			await _wait(0.4)
			var trails := TrailZone.of(p)
			ok = not trails.is_empty()
			if ok:
				_place(enemy, me + Vector3(2, 0, 0))
				var hp0: float = enemy.hp
				await _wait(0.6)
				_check(enemy.hp < hp0 - 1.0, label + ": the trail burns an enemy on it (%d -> %d)" % [int(hp0), int(enemy.hp)])
				_place(p, me + Vector3(3, 0, 0))
				p.cooldowns[pd.recharge_key] = 5.0
				await _wait(0.5)
				_check(p.cooldowns[pd.recharge_key] < 5.0 - 0.5 * 1.3, label + ": standing in it recharges %s faster (%.2f left)" % [pd.recharge_key, p.cooldowns[pd.recharge_key]])
				for t in TrailZone.of(p):
					t.queue_free()
		"prefire":
			# Pre-fire: the counted attack lands instantly (no projectile).
			ok = enemy.hp < before["enemy_hp"] - 1.0
		"feed_core":
			p._feed_ready_at = 0.0
			p.passive_stacks = 0
			p.on_ability_hit(enemy)
			ok = p.passive_stacks == 1
			if ok:
				# One charge per gap: an instant second hit adds nothing.
				p.on_ability_hit(enemy)
				_check(p.passive_stacks == 1, label + ": a second hit inside the gap adds no charge")
		"clock":
			ok = p.clocks != null and p.clocks.active.has(enemy)
		"season":
			# Day and Night: some ability has a Night version.
			ok = p.abilities.values().any(func(ab): return ab.night_variant != null) and p.stance_name() in ["day", "night"]
		"mark_detonate":
			ok = enemy.hp < before["enemy_hp"] - 1.0 and StackMarks.count(p, enemy) == 0
		"ferrous_skin":
			ok = Magnetize.is_on(enemy, p) and p.ferrous_resist > 0.0 and p.bonus_resist() >= p.ferrous_resist
		"afterimage":
			var img = Afterimage.live_of(p)
			ok = img != null
			if ok:
				img.take_damage(100.0, enemy)
				_check(not img.alive or img.is_queued_for_deletion(), label + ": a hit on the afterimage is wasted and breaks it")
		"hive_tending":
			var minion := Minion.new()
			minion.configure("melee", p.team)
			Game.world.add_child(minion)
			minion.global_position = me
			var prey := Minion.new()
			prey.configure("melee", enemy.team)
			Game.world.add_child(prey)
			prey.global_position = me + Vector3.RIGHT
			var gold0: int = p.gold
			prey.take_damage(prey.hp + 99999.0, minion, Unit.DMG_TRUE)
			ok = p.gold - gold0 == int(p.data.passive.minion_kill_gold)
			minion.queue_free()
			if is_instance_valid(prey):
				prey.queue_free()
		"dug_in":
			for t in TrussBuild.of(p):
				t._end(null)
			for w in Construct.of_kind("blast", p):
				w._finish()
			await _wait(pd.stack_duration + 0.5)
			var hp_max0: float = p.max_hp
			var nrg0: float = p.ability_power
			var q: AbilityData = p.abilities["Q"]
			TrussKit.execute(p, q, me + Vector3(0, 0, -2.0), Vector3(0, 0, -1))
			await _wait(0.4)
			ok = p.passive_stacks == 1 and p.max_hp > hp_max0 + 1.0 and p.ability_power > nrg0 + 1.0
			for t in TrussBuild.of(p):
				t._end(null)
			await _wait(pd.stack_duration + 0.4)
			ok = ok and p.passive_stacks == 0 and absf(p.max_hp - hp_max0) < 0.5
		"repairs":
			p.hp = p.max_hp * 0.5
			p._last_damaged_at = -100.0
			var hp0: float = p.hp
			await _wait(0.6)
			ok = p.hp > hp0 + 1.0
		"paired":
			# Buffing the ally links it; then a heal on you echoes to it.
			CrewPassives.on_buff(p, ally, null)
			await _wait(0.4)
			var linked: bool = p.link_partner == ally and ally.linked_time > 0.0 and p.linked_time > 0.0
			_check(linked, label + ": the buffed ally is Linked")
			_check(ally.effective_sight() > ally.sight_radius, label + ": the Linked ally sees farther")
			p.hp = p.max_hp * 0.5
			var a_hp: float = ally.hp
			p.heal(200.0, ally)
			ok = linked and ally.hp > a_hp + 10.0
		"planet_model":
			CrewPassives.on_buff(p, ally, null)
			await _frames(2)
			ok = PlanetOrbiter.planets_on(ally, p).size() >= 1
		"harmony":
			var q := AbilityData.new()
			q.key = "Q"
			var w := AbilityData.new()
			w.key = "W"
			ally.haste_time = 0.0
			ally.harmony_time = 0.0
			ally.remove_meta(ComboTracker.META)
			CrewPassives.on_buff(p, ally, q)
			_check(ally.harmony_time <= 0.0, label + ": one ability alone gives nothing")
			CrewPassives.on_buff(p, ally, w)
			ok = ally.harmony_time > 0.0 and ally.haste_time > 0.0 and ally.haste_attack_pct > 0.0
	_check(ok, label + ": works")
	if pd.trigger == "flock_mark" and pd.pop_shield_share > 0.0:
		_check(p.shield > 0.0, label + ": popping the drones shields you (%d)" % int(p.shield))
	for k in p.abilities:
		if p.abilities[k].reset_on_takedown:
			p.cooldowns[k] = 5.0
			p.on_takedown(enemy)
			_check(p.cooldowns[k] <= 0.0, "%s %s: a takedown resets its cooldown" % [k, p.abilities[k].display_name])
	if pd.has_alternate() and pd.trigger == "ability_cast":
		# Alternating passives (Chorus): the next firing does the other effect.
		_check(p.passive_alternate, label + ": the next firing is %s" % pd.alternate_effect)
		p.passive_cooldown_left = 0.0
		var hp1: float = enemy.hp
		p._passive_event("ability_cast", null)
		if pd.alternate_effect == "damage_enemies":
			_check(enemy.hp < hp1 - 1.0, label + ": then %s hurts a nearby enemy" % pd.alternate_effect)
		_check(not p.passive_alternate, label + ": and then back to %s" % pd.effect)


## Hold-to-charge (Reel In): a tap against a full charge, an auto-release,
## and a stun canceling the charge for free.
func _test_charge(p, enemy, a: AbilityData, label: String, spot: Vector3) -> void:
	var me: Vector3 = p.global_position
	var tap := await _charge_hit(p, enemy, a, spot, 0.0)
	var full := await _charge_hit(p, enemy, a, spot, -1.0)
	_check(full.fired_alone, label + ": a full charge fires by itself after %.1f s" % a.charge_time)
	_check(full.dmg > tap.dmg * 1.6 and tap.dmg > 0.0,
		label + ": a full charge deals about twice a tap's damage (%d vs %d)" % [int(full.dmg), int(tap.dmg)])
	_check(absf(tap.stun - a.charge_min_stun) < 0.1,
		label + ": a tap stuns for %.2f s (%.2f s)" % [a.charge_min_stun, tap.stun])
	_check(absf(full.stun - a.stun_duration) < 0.1,
		label + ": a full charge stuns for %.2f s (%.2f s)" % [a.stun_duration, full.stun])
	var half: AbilityData = a.charged(a.charge_time * 0.5)
	_check(half.stun_duration > tap.stun + 0.05 and half.stun_duration < full.stun - 0.05 and half.damage > a.damage * a.charge_min_share and half.damage < a.damage,
		label + ": a half charge lands in between (%.2f s stun, %d base damage)" % [half.stun_duration, int(half.damage)])
	# A stun while charging drops the charge for free.
	_place(p, me)
	p.cooldowns[a.key] = 0.0
	p.mana = p.max_mana
	_check(p.begin_charge(a.key, spot), label + ": charges again")
	p.apply_stun(0.3)
	await _frames(2)
	_check(not p.is_charging() and p.cooldowns[a.key] <= 0.0 and absf(p.mana - p.max_mana) < 1.0,
		label + ": a stun cancels the charge, nothing spent")
	p.stun_time = 0.0
	_place(p, me)
	# Online, a puppet learns its charge from the server's events.
	var ids := {p: 1}
	var start := FxDirector.encode(FxDirector.describe("charge_start", p, p.global_position, {"ability": a, "key": a.key, "dur": a.charge_time}), func(u): return ids.get(u, 0))
	var end := FxDirector.encode(FxDirector.describe("charge_end", p, p.global_position, {"ability": a, "key": a.key, "fired": true}), func(u): return ids.get(u, 0))
	_check("charge_start" in FxDirector.KINDS and "charge_end" in FxDirector.KINDS, label + ": the server sends charge events to clients")
	p.puppet = true
	FxDirector.play(FxDirector.decode(start, func(id): return p if id == 1 else null))
	var showed: bool = p.charging_key == a.key
	FxDirector.play(FxDirector.decode(end, func(id): return p if id == 1 else null))
	_check(showed and p.charging_key == "" and float(start.get("dur", 0.0)) == a.charge_time,
		label + ": a puppet shows the charge from charge_start and drops it on charge_end")
	p.puppet = false
	await _test_charge_bot(p, enemy, a, label, spot)


## Bots: a full charge with 2+ enemy Voyagers in reach, a tap with one.
func _test_charge_bot(p, enemy, a: AbilityData, label: String, spot: Vector3) -> void:
	var me: Vector3 = p.global_position
	var others: Array = []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == enemy.team and u != enemy:
			others.append(u)
	var saved_cd := {}
	for k in p.cooldowns:
		saved_cd[k] = p.cooldowns[k]
		if k != a.key:
			p.cooldowns[k] = 99.0
	var bot := BotAI.new()
	bot.champ = p
	bot.enemy = enemy
	# One enemy Voyager in reach (the rest far away): a tap.
	for i in others.size():
		_place(others[i], me + Vector3(-40.0, 0, 6.0 * i))
	_revive(enemy)
	enemy.hp = enemy.max_hp
	_place(enemy, spot)
	enemy.apply_stun(3.0)
	p.cooldowns[a.key] = 0.0
	p.mana = p.max_mana
	await _frames(3)
	_check(bot._try_abilities(1.0) and p.is_charging() and p.charge_hold_for <= 0.01,
		label + ": a bot taps it with one enemy Voyager in reach")
	await _frames(3)
	_check(not p.is_charging() and p.cooldowns[a.key] > 0.0, label + ": the bot's tap fires at once")
	# Two enemy Voyagers in reach: a full charge.
	if others.size() > 0:
		_revive(others[0])
		_place(others[0], me + Vector3(0, 0, 2.5))
		others[0].apply_stun(3.0)
		_place(enemy, spot)
		p.cooldowns[a.key] = 0.0
		p.mana = p.max_mana
		await _frames(3)
		_check(bot._try_abilities(1.0) and p.is_charging() and absf(p.charge_hold_for - a.charge_time) < 0.01,
			label + ": a bot holds for a full charge with 2 enemy Voyagers in reach")
		p.cancel_charge()
		others[0].stun_time = 0.0
	else:
		_check(false, label + ": a second enemy Voyager to test bots with")
	bot.free()
	enemy.stun_time = 0.0
	for k in saved_cd:
		p.cooldowns[k] = saved_cd[k]
	_place(p, me)


## Fires `a` after holding for `hold` seconds (-1: until it fires by itself)
## at an enemy placed at `spot`; returns {dmg, stun, fired_alone}.
func _charge_hit(p, enemy, a: AbilityData, spot: Vector3, hold: float) -> Dictionary:
	var me: Vector3 = p.global_position
	_revive(enemy)
	enemy.hp = enemy.max_hp
	enemy.stun_time = 0.0
	enemy.shield = 0.0
	enemy.knocked = false
	_place(enemy, spot)
	p.cooldowns[a.key] = 0.0
	p.mana = p.max_mana
	p.stun_time = 0.0
	var hp0: float = enemy.hp
	p.begin_charge(a.key, spot, hold)
	var fired_alone := false
	var left: float = a.charge_time + 1.0
	var stun := 0.0
	while left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
		# Keep it in place while charging, so only the charge differs.
		if p.is_charging():
			_place(enemy, spot)
		elif hold < 0.0 and not fired_alone and p.cooldowns[a.key] > 0.0:
			fired_alone = true
		stun = maxf(stun, enemy.stun_time)
		if p.cooldowns[a.key] > 0.0 and stun > 0.0:
			break
	var dmg: float = hp0 - enemy.hp
	_place(p, me)
	return {"dmg": dmg, "stun": stun, "fired_alone": fired_alone}


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.move_target = null
	u.attack_target = null


func _test_ability(p, ally, enemy, a: AbilityData) -> void:
	var game := _game()
	var fwd := Vector3(1, 0, 0)
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_place(ally, me + Vector3(0, 0, 2.0))
	_revive(enemy)
	enemy.hp = enemy.max_hp
	enemy.stun_time = 0.0
	enemy.slow_time = 0.0
	enemy.shield = 0.0
	enemy.knocked = false
	enemy.sight_cap_time = 0.0
	enemy.grounded_time = 0.0
	enemy.root_until = 0.0
	enemy.airborne_until = 0.0
	enemy.shred_time = 0.0
	enemy.shred_stacks = 0
	p.grounded_time = 0.0
	p.root_until = 0.0
	p.haste_time = 0.0
	ally.haste_time = 0.0
	var dist := clampf(minf(4.0, a.cast_range - 1.0), 1.0, 4.0)
	if a.kind in ["repulse", "dock_ring", "flare_aura", "totality", "full_eclipse"] or (a.kind in ["area", "field"] and a.cast_range <= 0.0) \
			or (a.kind == "shield" and a.root_duration > 0.0):
		dist = 1.0
	if a.kind == "shaped_charge":
		dist = a.cast_range + 1.0
	if a.kind == "hook":
		dist = clampf(a.cast_range - 1.5, 3.0, 6.0)
	if a.kind == "blink" and a.backward:
		# Recoil: the burst is where you leave, right next to the enemy.
		dist = 1.0
	if a.kind == "repulse" and a.knockback < 0.0:
		dist = clampf(a.radius - 1.0, 2.5, 6.0)
	if a.kind == "anchor":
		dist = clampf(a.radius - 1.5, 1.5, 3.0)
	_place(enemy, me + fwd * dist)
	if a.kind == "gather":
		# Debris to pull: one piece past the enemy, so it is hit on the way in.
		for k in Pickup.owned_by(p):
			k.queue_free()
		p._debris_ready_at = 0.0
		p.drop_debris(me + fwd * 7.0)
		for k in Pickup.owned_by(p, ["debris"]):
			k.global_position = me + fwd * minf(a.cast_range - 0.5, dist + 2.5)
	if a.kind in ["ally_pull", "ally_link"] or (a.kind == "ally_shield" and a.dash_to_ally):
		_place(ally, me + Vector3(0, 0, minf(5.0, a.cast_range - 1.0)))
	p.scatter_time = 0.0
	p.targetable = true
	if a.kind in ["reform", "flock_strike"]:
		enemy.flock_by = p
		enemy.flock_stacks = 1
		enemy.flock_time = 5.0
	# Roadmap Voyagers: Sable's Step and Dead of Night need marks, Ferrite's
	# Rail Slide and Slam a magnetized enemy, Redshift's Recall Image an
	# afterimage standing 3 m away.
	StackMarks.clear(enemy)
	if a.kind in ["mark_step", "nightfall"]:
		StackMarks.add(p, enemy, 2, 3, 6.0)
	if a.kind == "rail_slide" or a.magnetized_only:
		Magnetize.apply(p, enemy, 4.0)
	if a.kind == "drawbar":
		preload("res://tests/coupler_fixture.gd").link_enemy(p, enemy)
	if a.kind == "image_swap":
		Afterimage.spawn(p, 3.0)
		_place(p, me + Vector3(0, 0, -3.0))
	ally.hp = ally.max_hp * 0.5
	ally.shield = 0.0
	p.shield = 0.0
	p.cooldowns[a.key] = 0.0
	p.mana = p.max_mana
	p.stun_time = 0.0

	var target: Vector3 = enemy.global_position
	if a.kind in ["ally_heal", "ally_shield", "ally_pull", "ally_link", "belt_lend", "storm", "ally_swap", "quantum_pair", "decoy", "co_orbit", "transfer_orbit", "clear_orbit", "homing_beacon"] or (a.kind == "haste" and a.cast_range > 0.0):
		target = ally.global_position
	if a.kind == "mirror_step":
		# Lightstep needs a mirror to step to.
		for m in Mirror.of(p):
			m.queue_free()
		Mirror.place(p, me + Vector3(0, 0, -minf(6.0, a.cast_range - 1.0)), 6.0, 2)
		target = me + Vector3(0, 0, -6.0)
	if a.kind == "laser":
		# Line the shot up through a mirror so a branch can split off.
		for m in Mirror.of(p):
			m.queue_free()
		await _frames(1)
		Mirror.place(p, me + fwd * 2.0, 6.0, 2)
	if a.kind == "planet_align":
		# Align fires the planets already out: give the ally two to fire.
		PlanetOrbiter.grant(p, ally, 2, 5.0)
		await _wait(0.3)
	if a.kind == "midnight":
		AbilityRunner.hit(p, enemy, 1.0, p.abilities["Q"])
	var mana_before: float = p.mana
	var hp_before: float = enemy.hp
	var ally_hp_before: float = ally.hp
	var ally_gap_before := _flat(p.global_position, ally.global_position)
	if a.kind == "even_scales":
		p.hp = p.max_hp * 0.4
	var stow_minion: Minion = null
	if a.kind == "stow":
		# Stow needs a lane minion to ride: an allied melee minion beside her.
		stow_minion = Minion.new()
		stow_minion.configure("melee", p.team)
		stow_minion.acquire_range = 0.0
		game.world.add_child(stow_minion)
		stow_minion.global_position = me - fwd * 1.5
		stow_minion.set_process(false)
		target = stow_minion.global_position
	if a.kind in ["close_pass", "escape_velocity", "controlled_demolition", "lug_wrench", "pet_leap", "reform", "flock_strike", "orbit_lock", "even_scales", "mark_step", "rail_slide", "light_delay", "target_shot", "gut_hook", "jump_ship", "breakout", "overpressure", "vent_drag", "outer_door"]:
		# Leap targets come from fog vision, which updates a beat after the move.
		await _wait(0.3)
		if p.pet != null:
			_place(p.pet, me + Vector3(-1, 0, 1))
	var label := "%s %s (%s)" % [a.key, a.display_name, a.kind]
	if a.resist_ratio > 0.0:
		var plain := AbilityRunner.scaled_damage(p, a)
		p.apply_resist_bonus(20.0, 0.5)
		var braced := AbilityRunner.scaled_damage(p, a)
		p.resist_bonus_time = 0.0
		_check(braced > plain + 1.0, label + ": grows with bonus resists (%d -> %d)" % [int(plain), int(braced)])
	var brood_before: int = p.druid_brood
	var brood_minion: Minion
	if a.brood_slot > 0 and not DroneDruidKit.is_spawn(a):
		brood_minion = Minion.new()
		brood_minion.configure(DroneDruidKit.KINDS[brood_before], p.team)
		game.world.add_child(brood_minion)
		brood_minion.global_position = me
		if a.key == "E":
			await _wait(0.3)  # Update team vision after placing the target.
	if a.is_kit():
		await _test_kit_cast([p, ally, enemy], a, label, target)
		return
	var perm_before: float = p.permanent_max_hp
	var max_hp_before: float = p.max_hp
	if a.is_kit():
		await _test_kit_cast([p, ally, enemy], a, label, target)
		return
	var ok: bool = p.cast(a.key, target)
	_check(ok, label + ": casts")
	if not ok:
		return
	if a.is_charged():
		# Hold-to-charge (Reel In): pressing only starts the charge; nothing
		# is spent until it fires. Let go at once (a tap) for the checks below.
		_check(p.is_charging() and p.charging_key == a.key and p.cooldowns[a.key] <= 0.0 and absf(p.mana - mana_before) < 0.5,
			label + ": pressing starts a charge (nothing spent yet)")
		_check(not p.can_cast(a.key), label + ": can't press it again while charging")
		await _frames(2)
		_check(p.release_charge(target), label + ": letting go fires it")
		_check(not p.is_charging(), label + ": the charge ends when it fires")
	if a.is_burst():
		_check(p.is_burst_recast(a.key) and p.charges_ready(a.key) == a.charges - 1 and p.cooldowns[a.key] == 0.0, label + ": first charge opens the burst window")
	elif a.kind == "snag":
		_check(p.cooldowns.W == 0.0 and p.hawser.snag_in_flight and not p.can_cast("W"), label + ": no second throw while the cooldown is deferred")
	else:
		_check(p.cooldowns[a.key] > 0.0, label + ": cooldown starts")
	_check(absf(p.mana - minf(p.max_mana, mana_before - a.mana_cost)) < 0.5, label + ": mana spent")
	match a.kind:
		"javelin_of_jarvis", "blood_trail":
			await _wait(0.5)
			_check(enemy.hp < hp_before and StackMarks.count(p, enemy) >= a.residue_gain, label + ": projectile damages and marks")
		"circling":
			_check(p.stealthed and p.shark.lunge_left > 0.0, label + ": camouflage primes the lunge")
		"fin_hop":
			await _wait(0.6)
			_check(enemy.hp < hp_before and _flat(p.global_position, me) > dist, label + ": landing damages the target and bounces past it")
		"midnight":
			await _wait(a.delay + 0.2)
			_check(enemy.hp < hp_before and not p.clocks.active.has(enemy), label + ": a clock strikes on delay")
		"dust_bank":
			await _wait(a.delay + 0.1)
			_check(not p.zerus.fields.is_empty() and enemy.hp < hp_before, label + ": delayed bank hits and persists")
		"veil_ring":
			_check(p.zerus.fields.back().a.kind == "veil_ring", label + ": ring persists")
		"inversion":
			_check(p.zerus.fields.is_empty(), label + ": nearby fields collapse")
		"phase_change":
			await _wait(a.delay + 0.1)
			_check(p.zerus_form == "condensed" and p.abilities.Q.kind == "wick", label + ": switches the active kit")
		"skillshot", "area", "engage_dash", "pin_shot", "pin_down":
			# Watch every frame, since a stun can wear off before the wait ends.
			var was_stunned := false
			var was_airborne := false
			var left: float = a.delay + 0.8
			while left > 0.0:
				was_stunned = was_stunned or enemy.stun_time > 0.0
				was_airborne = was_airborne or enemy.airborne_until > Game.match_time
				await get_tree().process_frame
				left -= get_process_delta_time()
			if a.knockup:
				_check(was_airborne, label + ": knocks the enemy up")
			if a.deals_damage():
				_check(enemy.hp < hp_before, label + ": hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.stun_duration > 0.0:
				_check(was_stunned, label + ": stuns")
			if a.inner_radius > 0.0:
				_check(enemy.slow_time <= 0.0, label + ": the stun core excludes the outer slow")
			elif a.slow_pct > 0.0:
				_check(enemy.slow_time > 0.0, label + ": slows")
			if a.kind == "engage_dash":
				_check(_flat(p.global_position, me) > 1.0, label + ": dashes in")
				if a.self_shield > 0.0:
					_check(p.shield > 0.0, label + ": shields you")
			if a.self_shield > 0.0 and a.stun_duration > 0.0 and a.kind != "engage_dash":
				# Polar Slam: shields you, and the shield has to outlast the stun to be worth it.
				_check(p.shield > 0.0, label + ": shields you")
				_check(a.duration > a.delay + a.stun_duration, label + ": shield (%.2f s) outlasts the stun (%.2f s after cast)" % [a.duration, a.delay + a.stun_duration])
			if a.sight_cap_radius > 0.0 and a.sight_cap_duration > 0.0:
				_check(enemy.sight_cap_time > 0.0, label + ": caps the target's sight")
			if a.shred_pct > 0.0:
				_check(enemy.armor_shred() > 0.0, label + ": shreds armor (%d%%)" % roundi(enemy.armor_shred() * 100.0))
		"hook":
			var gap_before := _flat(p.global_position, enemy.global_position)
			await _wait(0.9)
			_check(enemy.hp < hp_before, label + ": hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			var gap_after := _flat(p.global_position, enemy.global_position)
			_check(gap_after < gap_before - 0.5, label + ": pulls the enemy in (%.1f -> %.1f m)" % [gap_before, gap_after])
			if a.slow_pct > 0.0:
				_check(enemy.slow_time > 0.0, label + ": slows")
			if a.hook_terrain:
				await _test_hook_terrain(p, enemy, a, label)
		"field":
			var was_slowed := false
			var was_stunned := false
			var left: float = a.delay + 1.2
			while left > 0.0:
				was_slowed = was_slowed or enemy.slow_time > 0.0
				was_stunned = was_stunned or enemy.stun_time > 0.0
				await get_tree().process_frame
				left -= get_process_delta_time()
			if a.damage > 0.0:
				_check(enemy.hp < hp_before, label + ": burns the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.slow_pct > 0.0:
				_check(was_slowed, label + ": slows")
			if a.stun_duration > 0.0:
				_check(was_stunned, label + ": stuns")
			if a.ground_duration > 0.0:
				_check(enemy.grounded_time > 0.0, label + ": grounds enemies inside")
		"repulse":
			var gap_before := _flat(p.global_position, enemy.global_position)
			await _wait(0.6)
			if a.damage > 0.0:
				_check(enemy.hp < hp_before, label + ": hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			var gap_after := _flat(p.global_position, enemy.global_position)
			if a.knockback < 0.0:
				_check(gap_after < gap_before - 0.5, label + ": pulls the enemy in (%.1f -> %.1f m)" % [gap_before, gap_after])
			elif a.knockback > 0.0:
				_check(gap_after > gap_before + 0.5, label + ": knocks the enemy away (%.1f -> %.1f m)" % [gap_before, gap_after])
			else:
				# A spin (Coil's Magnet Spin): hits all around and leaves them where they stand.
				_check(absf(gap_after - gap_before) < 0.5, label + ": doesn't move the enemy (%.1f -> %.1f m)" % [gap_before, gap_after])
			if a.slow_pct > 0.0:
				_check(enemy.slow_time > 0.0, label + ": slows")
			if a.is_charged():
				await _test_charge(p, enemy, a, label, me + fwd * dist)
		"haste":
			var who = ally if a.cast_range > 0.0 else p
			if a.move_speed_pct <= 0.0 and a.attack_speed_pct > 0.0:
				# An attack-speed-only haste (Photon's Focus).
				_check(who.haste_time > 0.0 and who.current_attack_speed() > who.attack_speed,
					label + ": speeds up %s attacks (%.2f -> %.2f)" % ["the ally's" if who == ally else "your", who.attack_speed, who.current_attack_speed()])
				if a.mirror_bounces > 0:
					_check(who.mirror_focus_time > 0.0, label + ": autos bounce off mirrors while it lasts")
			else:
				_check(who.haste_time > 0.0 and who.current_move_speed() > who.move_speed, label + ": speeds up %s (%.1f -> %.1f)" % ["the ally" if who == ally else "you", who.move_speed, who.current_move_speed()])
			if a.also_caster and who != p:
				_check(p.haste_time > 0.0, label + ": speeds you up too")
		"blink":
			await _frames(2)
			_check(_flat(p.global_position, me) > 1.0, label + ": teleports you %.1f m" % _flat(p.global_position, me))
			if a.backward:
				_check(_flat(p.global_position, enemy.global_position) > _flat(me, enemy.global_position) + 1.0, label + ": goes away from the cursor")
			if a.damage > 0.0 and a.radius > 0.0 and not a.backward:
				await _wait(0.3)
				_check(enemy.hp < hp_before, label + ": hits the enemy where you land (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.blink_burst and a.backward:
				await _wait(a.delay + 0.4)
				_check(enemy.hp < hp_before, label + ": the spot you left bursts on the enemy beside you (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			elif a.blink_burst:
				# The spot left behind bursts: put the enemy on it.
				_place(enemy, me)
				await _wait(a.delay + 0.4)
				_check(enemy.hp < hp_before, label + ": the spot you left bursts (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"global_sight_cap":
			_check(enemy.sight_cap_time > 0.0 and enemy.effective_sight() <= a.sight_cap_radius + 0.01,
				label + ": caps enemy sight (%.1f m for %.1f s)" % [enemy.effective_sight(), enemy.sight_cap_time])
		"dash":
			await _wait(0.8)
			_check(_flat(p.global_position, me) > 1.0, label + ": moves you %.1f m" % _flat(p.global_position, me))
			if a.trail_duration > 0.0:
				var trails := TrailZone.of(p)
				_check(not trails.is_empty() and trails[0].slow_pct > 0.0, label + ": leaves a slowing trail")
				if not trails.is_empty():
					_place(enemy, trails[0].a.lerp(trails[0].b, 0.5))
					enemy.slow_time = 0.0
					await _wait(0.4)
					_check(enemy.slow_time > 0.0, label + ": the trail slows an enemy on it")
				for t in trails:
					t.queue_free()
		"empower":
			if a.empower_dash_distance > 0.0:
				await _wait(0.35)
			_check(p.bonus_next_attack > 0.0 and p.empower_time > 0.0, label + ": next attack empowered")
			if a.empower_range_pct > 0.0:
				_check(is_equal_approx(p.attack_reach_bonus(), p.attack_range * a.empower_range_pct), label + ": the empowered attack reaches %d%% farther" % roundi(a.empower_range_pct * 100.0))
		"shield":
			_check(p.shield > 0.0, label + ": shields you (%d)" % int(p.shield))
			if a.root_duration > 0.0:
				_check(enemy.is_rooted() and enemy.current_move_speed() == 0.0 and enemy.is_grounded(), label + ": roots the nearby enemy")
				if a.perm_hp_per_champion > 0.0:
					_check(p.permanent_max_hp > perm_before and p.max_hp > max_hp_before,
						label + ": rooting a Voyager adds max health (%d -> %d)" % [int(max_hp_before), int(p.max_hp)])
				enemy.root_until = 0.0
			if a.next_attack_window > 0.0:
				_check(p._attack_cooldown == 0.0 and p.empower_ability == a, label + ": resets your attack and readies the next one")
				_place(enemy, p.global_position + Vector3(1.2, 0, 0))
				enemy.root_until = 0.0
				p._release_attack(enemy)
				await _wait(0.6)
				_check(enemy.is_rooted(), label + ": your next attack roots its target")
				enemy.root_until = 0.0
		"ally_shield":
			_check(ally.shield > 0.0, label + ": shields the ally (%d)" % int(ally.shield))
			if a.also_caster:
				_check(p.shield > 0.0, label + ": shields you too")
			if a.dash_to_ally:
				await _wait(0.5)
				_check(_flat(p.global_position, ally.global_position) < ally_gap_before - 0.5, label + ": dashes you to the ally")
		"ally_heal":
			if a.duration > 0.0:
				await _wait(minf(a.duration, 1.0))
			_check(ally.hp > ally_hp_before, label + ": heals the ally (%d -> %d)" % [int(ally_hp_before), int(ally.hp)])
		"ally_pull":
			if a.damage > 0.0 or a.ap_ratio > 0.0:
				_check(ally.shield > 0.0, label + ": shields the ally (%d)" % int(ally.shield))
			if a.damage_cut_pct > 0.0:
				_check(ally.damage_cut_time > 0.0 and ally.damage_cut > 0.0, label + ": the ally takes less damage")
			await _wait(maxf(a.delay, 0.1) + 0.3)
			var gap_after := _flat(p.global_position, ally.global_position)
			_check(gap_after < ally_gap_before - 1.0, label + ": reels the ally in (%.1f -> %.1f m)" % [ally_gap_before, gap_after])
		"corridor":
			await _wait(0.5)
			_check(_flat(p.global_position, me) > 2.0, label + ": you ride it %.1f m" % _flat(p.global_position, me))
			await _wait(4.0)
			_check(not p.knocked, label + ": you can act again at the far end")
			# Close it so later checks that stand at the same spot don't ride it.
			for n in game.world.get_children():
				if n is CorridorEffect:
					n.queue_free()
		"ally_link":
			await _wait(0.4)
			_check(not AbilityRunner.links_of(p).is_empty() and ally.damage_cut_time > 0.0, label + ": links the ally (damage cut)")
			var gap_linked := _flat(p.global_position, ally.global_position)
			_check(p.cast(a.key, ally.global_position), label + ": recast reels the ally in")
			await _wait(maxf(a.delay, 0.3) + 0.4)
			var gap_reeled := _flat(p.global_position, ally.global_position)
			_check(gap_reeled < gap_linked - 1.0 and AbilityRunner.links_of(p).is_empty(), label + ": the ally comes to you (%.1f -> %.1f m)" % [gap_linked, gap_reeled])
		"beacon":
			await _wait(0.1)
			var stars: Array = game.world.get_children().filter(func(n): return n is Construct and n.kind == "star")
			_check(not stars.is_empty(), label + ": plants the star")
			for n in stars:
				n.queue_free()
		"scatter":
			_check(p.scatter_time > 0.0 and not p.targetable and not p.can_cast("Q"), label + ": scattered (untargetable, can't cast)")
			await _wait(a.duration + 0.2)
			_check(p.targetable, label + ": reforms")
		"reform":
			await _wait(0.2)
			_check(enemy.hp < hp_before and _flat(p.global_position, enemy.global_position) < 2.5, label + ": blinks onto the marked enemy and hits it (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"flock_strike":
			await _wait(a.delay + 0.4 + a.pass_interval * a.passes + 0.3)
			_check(enemy.hp < hp_before, label + ": the flock hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"wall" when not a.blocks_shots:
			# Meridian's Fence: stops enemy dashes across it, not shots.
			await _wait(a.delay + 0.1)
			var fences: Array = game.world.get_children().filter(func(n): return n is Construct and n.kind == "fence")
			var from: Vector3 = p.global_position + fwd * (dist + 3.0)
			var to: Vector3 = p.global_position - fwd * 1.0
			_check(not fences.is_empty(), label + ": puts up a fence")
			_check(not Construct.blocks(enemy.team, from + Vector3(0, 1, 0), to + Vector3(0, 1, 0)), label + ": enemy shots fly over the fence")
			_check(_flat(Construct.clip_dash(enemy.team, from, to), to) > 0.5, label + ": an enemy dash across it stops at the fence")
			for n in fences:
				n.queue_free()
		"arc_turret":
			await _wait(a.build_time + 0.15)
			var turrets := TrussBuild.of(p, "turret")
			_check(turrets.size() == 1 and turrets[0].built, label + ": builds a turret")
			await _wait(a.bolt_interval + 0.2)
			_check(enemy.hp < hp_before, label + ": the turret zaps the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			for t in TrussBuild.of(p):
				t._end(null)
		"blast_wall":
			await _wait(a.delay + 0.1)
			var blasts := Construct.of_kind("blast", p)
			_check(blasts.size() == 1 and blasts[0]._up, label + ": raises the wall")
			_check(enemy.hp >= hp_before and enemy.slow_time > 0.0, label + ": the rise slows the enemy on its line without damage (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if not blasts.is_empty():
				var bw: Construct = blasts[0]
				await _wait(0.4)
				_check(bw.seg_dist(enemy.global_position) > 0.45, label + ": pushes the enemy off its line (%.2f m)" % bw.seg_dist(enemy.global_position))
				var mid: Vector3 = (bw.a + bw.b) * 0.5
				_check(Construct.blocks(p.team, mid - fwd * 3.0 + Vector3(0, 1, 0), mid + fwd * 3.0 + Vector3(0, 1, 0)), label + ": stops the first skillshot (even your own)")
				_check(not Construct.blocks(enemy.team, mid + fwd * 3.0, mid - fwd * 3.0), label + ": lets later skillshots through")
				_check(_flat(Construct.clip_dash(p.team, mid - fwd * 3.0, mid + fwd * 3.0), mid + fwd * 3.0) > 0.5, label + ": stops your own dash across it")
				_check(_flat(Construct.clip_dash(enemy.team, mid + fwd * 3.0, mid - fwd * 3.0), mid - fwd * 3.0) > 0.5, label + ": stops an enemy dash across it")
				var walker: Vector3 = mid - fwd * 1.5
				for i in 60:
					walker = game.slide_past_rocks(walker, walker + fwd * 0.08, 0.5)
				_check((walker - mid).dot(fwd) < -0.3, label + ": blocks walking through it (%.2f m)" % (walker - mid).dot(fwd))
				bw._finish()
		"tripwire":
			_check(TripwireMine.of(p).size() == 1, label + ": throws a mine")
			await _wait(a.arm_time + 0.4)
			_check(enemy.hp < hp_before and TripwireMine.of(p).is_empty(), label + ": an enemy Voyager on it sets it off (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_check(enemy.slow_time > 0.0, label + ": the blast slows")
		"keystone":
			await _wait(a.delay + 0.2)
			var pylons := TrussBuild.of(p, "pylon")
			_check(pylons.size() == 1, label + ": drops the pylon")
			_check(enemy.hp >= hp_before, label + ": the landing deals no damage (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			await _wait(0.3)
			_check(enemy.slow_time > 0.0, label + ": enemies in the field are slowed")
			_check(TrussKit.in_field(p, enemy.global_position), label + ": the field covers the landing spot")
			for t in TrussBuild.of(p):
				t._end(null)
		"wall":
			await _wait(a.delay + 0.1)
			var walls: Array = game.world.get_children().filter(func(n): return n is Construct and n.kind == "wall")
			_check(not walls.is_empty() and Construct.blocks(enemy.team, me + Vector3(8, 1, 0), me + Vector3(-1, 1, 0)), label + ": the wall stops an enemy shot across it")
			for n in walls:
				n.queue_free()
		"dock_ring":
			await _wait(a.delay + 0.5)
			var rings: Array = game.world.get_children().filter(func(n): return n is Construct and n.kind == "ring")
			_check(not rings.is_empty() and _flat(enemy.global_position, me) >= a.radius, label + ": the ring pushes the enemy out (%.1f m)" % _flat(enemy.global_position, me))
			for n in rings:
				n.queue_free()
		"belt_lend":
			var belt = p.belt
			_check(belt != null and belt.current_host() == ally, label + ": the belt moves to the ally")
			if belt != null:
				var at: Vector3 = ally.global_position
				_check(OrbitBelt.blocks(enemy.team, at + Vector3(6, 1, 0), at + Vector3(0, 1, 0), 0.3), label + ": its shards stop a shot at the ally")
				await _wait(a.duration + 0.2)
				_check(belt.current_host() == p, label + ": the belt comes back after %.1f s" % a.duration)
				belt.reset()
		"belt_grow":
			var belt = p.belt
			_check(belt != null and belt.is_big() and belt.alive_count() == a.belt_shards, label + ": the belt grows to %d shards" % a.belt_shards)
			if belt != null:
				var c: Vector3 = p.global_position
				_check(OrbitBelt.blocks(enemy.team, c + Vector3(-a.belt_radius - 3.0, 1, 0), c + Vector3(-a.belt_radius + 0.5, 1, 0), 0.3)
					and belt.alive_count() == a.belt_shards - 1, label + ": a shot crossing into the ring breaks a shard")
				belt.reset()
		"storm":
			await _wait(0.1)
			var storms: Array = AllyStorm.storms.filter(func(n): return is_instance_valid(n) and n.caster == p)
			_check(not storms.is_empty(), label + ": wraps an ally in a storm")
			if not storms.is_empty():
				var st = storms[0]
				var c: Vector3 = st.global_position
				_place(enemy, c + Vector3(0.8, 0, 0))
				var hp0: float = enemy.hp
				await _wait((a.storm_push_every if a.storm_push_every > 0.0 else 0.2) + 0.4)
				var d := _flat(enemy.global_position, st.global_position)
				if a.storm_push_every > 0.0:
					_check(enemy.hp < hp0 and d >= a.radius - 1.0, label + ": hurts enemies inside and pushes them to the edge (%d -> %d, %.1f m)" % [int(hp0), int(enemy.hp), d])
				else:
					_check(d >= a.radius, label + ": pushes an enemy who walks in back out (%.1f m)" % d)
			for n in AllyStorm.storms.duplicate():
				if is_instance_valid(n):
					n.queue_free()
		"flashover":
			# Light a trail under the enemy, then Flashover it.
			var at: Vector3 = enemy.global_position
			TrailZone.lay(p, at - Vector3(1, 0, 0), at + Vector3(1, 0, 0), 3.0, 1.6, 0.0, 0.0, "burn", "")
			await _frames(2)
			p.cooldowns[a.key] = 0.0
			var hp0: float = enemy.hp
			_check(p.cast(a.key, at), label + ": casts with a trail down")
			await _frames(2)
			_check(enemy.hp < hp0, label + ": burns the enemy standing on your trail (%d -> %d)" % [int(hp0), int(enemy.hp)])
			for t in TrailZone.of(p):
				t.queue_free()
		"burnout":
			await _wait(a.cast_range / maxf(a.speed, 18.0) + 0.4)
			_check(_flat(p.global_position, me) > a.cast_range * 0.6, label + ": dashes %.1f m" % _flat(p.global_position, me))
			_check(enemy.hp < hp_before, label + ": hits the enemy Voyager on the path (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			var trails := TrailZone.of(p)
			if a.trail_duration > 0.0 and p.data.passive != null and p.data.passive.effect == "afterburn":
				_check(trails.any(func(t): return t.duration >= a.trail_duration - 0.01), label + ": leaves a %.0f s trail" % a.trail_duration)
			for t in trails:
				t.queue_free()
		"pet_leap":
			await _wait(a.delay + 1.0)
			_check(enemy.hp < hp_before, label + ": the pet lands on the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.slow_pct > 0.0:
				_check(enemy.slow_time > 0.0, label + ": slows")
		"pet_frenzy":
			if p.pet_up():
				_check(p.pet.frenzy_time > 0.0, label + ": the pet frenzies")
			else:
				_check(p.haste_time > 0.0, label + ": you gain speed (pet offline)")
		"pet_heel":
			_check(p.shield > 0.0 and p.pet_up() and p.pet.shield > 0.0, label + ": shields you and the pet")
		"pet_grow":
			await _wait(a.delay + 0.2)
			_check(p.pet.grow_time > 0.0 and p.pet.size_scale > 1.0, label + ": the pet grows")
		"cone":
			if a.rectangle_width > 0.0:
				await _wait(a.delay + 0.1)
			else:
				await _frames(3)
			_check(enemy.hp < hp_before, label + ": hits the enemy in front of you (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.knockback > 0.0:
				await _wait(0.4)
				_check(_flat(p.global_position, enemy.global_position) > dist + a.knockback * 0.6, label + ": knocks the enemy back (%.1f -> %.1f m)" % [dist, _flat(p.global_position, enemy.global_position)])
			if a.burn_flat > 0.0:
				_check(enemy.burn_time > 0.0, label + ": burns the enemy")
			if a.slow_pct > 0.0:
				_check(enemy.slow_time > 0.0, label + ": slows")
			var behind: Vector3 = p.global_position - fwd * 3.0
			_check(ConeEffect.covers(p.global_position, fwd, a.cast_range, a.cone_angle, enemy.global_position, enemy.radius)
				and not ConeEffect.covers(p.global_position, fwd, a.cast_range, a.cone_angle, behind, 0.5),
				label + ": covers what is in front of you, not behind")
		"wave":
			var was_slowed := 0.0
			var left: float = dist / maxf(a.speed, 0.1) + 0.8
			# Watch every frame: an earlier zone may still be slowing the enemy less.
			while left > 0.0 and was_slowed < a.slow_pct - 0.01:
				if enemy.slow_time > 0.0:
					was_slowed = maxf(was_slowed, enemy.slow_pct)
				await get_tree().process_frame
				left -= get_process_delta_time()
			if a.damage > 0.0 or a.ap_ratio > 0.0:
				_check(enemy.hp < hp_before, label + ": the wave reaches and hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.silence_duration > 0.0:
				var silenced: bool = enemy.silence_time > 0.0
				var left_s: float = dist / maxf(a.speed, 0.1) + 0.8
				while not silenced and left_s > 0.0:
					await get_tree().process_frame
					left_s -= get_process_delta_time()
					silenced = enemy.silence_time > 0.0
				_check(silenced, label + ": the wave silences the enemy")
			if a.slow_pct > 0.0:
				_check(was_slowed >= a.slow_pct - 0.01, label + ": slows by %d%%" % roundi(was_slowed * 100.0))
			enemy.slow_time = 0.0
		"guard_allies":
			_check(ally.is_guarded() and ally.guard_by == p, label + ": the nearby ally sends its damage to you")
			if a.resist_buff > 0.0:
				_check(p.bonus_resist() > 0.0, label + ": you get Kinetic Resist and Energy Resist")
			var p_hp: float = p.hp
			ally.take_damage(100.0, enemy)
			_check(p.hp < p_hp, label + ": you take part of the ally's damage")
			ally.guard_time = 0.0
			p.resist_bonus_time = 0.0
		"trail_charge":
			var was_stunned := false
			var left: float = 1.2
			while left > 0.0:
				was_stunned = was_stunned or enemy.stun_time > 0.0
				await get_tree().process_frame
				left -= get_process_delta_time()
			_check(enemy.hp < hp_before, label + ": charges into the enemy Voyager and hits it (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_check(was_stunned, label + ": stuns the first Voyager it reaches")
			_check(_flat(p.global_position, me) > 1.0 and _flat(p.global_position, enemy.global_position) < 2.5, label + ": stops at the Voyager it hit")
			var trails: Array = LineHazard.live.filter(func(l): return is_instance_valid(l) and l.caster == p and l.look == "frost")
			_check(not trails.is_empty() and trails[0].enemy_slow_pct >= a.trail_slow_pct - 0.001, label + ": the path freezes into a slowing line")
			for l in trails:
				l.queue_free()
		"route_line":
			var routes: Array = LineHazard.live.filter(func(l): return is_instance_valid(l) and l.caster == p and l.look == "route")
			_check(not routes.is_empty() and absf(routes[0].length() - a.cast_range) < 0.5, label + ": draws a %s m route" % a.cast_range)
			_place(ally, p.global_position + fwd * 3.0)
			ally.damage_cut_time = 0.0
			await _wait(0.5)
			_check(ally.damage_cut_time > 0.0 and ally.damage_cut >= a.damage_cut_pct - 0.001, label + ": an ally on it takes %d%% less damage" % roundi(ally.damage_cut * 100.0))
			for l in routes:
				l.queue_free()
		"waypoint":
			await _frames(2)
			var marks: Array = game.world.get_children().filter(func(n): return n is Construct and n.kind == "waypoint" and not n.is_queued_for_deletion())
			_check(marks.size() == 1, label + ": places a waypoint")
			if marks.size() == 1:
				var spot: Vector3 = marks[0].global_position
				_place(p, me)
				_check(p.can_cast(a.key) and p.cast(a.key, me), label + ": can cast again to jump to it")
				_check(_flat(p.global_position, spot) < 0.5, label + ": blinks you to the waypoint")
				await _frames(2)
				_check(not is_instance_valid(marks[0]) or marks[0].is_queued_for_deletion(), label + ": the waypoint is used up")
				_check(not p.can_cast(a.key), label + ": only once (then the cooldown)")
		"meridian_line":
			var lines: Array = LineHazard.live.filter(func(l): return is_instance_valid(l) and l.caster == p and l.look == "meridian")
			_check(not lines.is_empty() and absf(lines[0].length() - a.line_length) < 1.0, label + ": draws a %s m line" % a.line_length)
			if not lines.is_empty():
				var l: LineHazard = lines[0]
				var along: Vector3 = (l.b - l.a).normalized()
				_place(ally, (l.a + l.b) * 0.5 + along * 3.0)
				ally.shield = 0.0
				ally.slow_time = 0.0
				ally.slow_pct = 0.0
				ally.apply_slow(0.3, 3.0)
				_place(enemy, (l.a + l.b) * 0.5 - along * 3.0)
				await _wait(0.5)
				_check(ally.shield > 0.0, label + ": an ally who crosses it is shielded (%d)" % int(ally.shield))
				_check(a.cleanses == false or ally.slow_time <= 0.0, label + ": and cleansed")
				_check(enemy.slow_time > 0.0 and enemy.slow_pct >= a.slow_pct - 0.001, label + ": an enemy on it is slowed %d%%" % roundi(enemy.slow_pct * 100.0))
				var sh: float = ally.shield
				ally.shield = 0.0
				await _wait(0.5)
				_check(ally.shield <= 0.0, label + ": each ally is shielded only once (%d earlier)" % int(sh))
			for l in lines:
				l.queue_free()
		"supply_drop":
			# Step away so nobody grabs a crate before it is counted.
			_place(ally, me + Vector3(0, 0, 9))
			_place(p, me + Vector3(0, 0, -9) if not a.drop_all else me)
			await _wait(a.delay + 0.2)
			var crates: Array = Pickup.owned_by(p).filter(func(k): return k.kind.begins_with("crate") and not k.manifest_bonus)
			_check(crates.size() == (3 if a.drop_all else 1), label + ": %d crate(s) land" % crates.size())
			if not crates.is_empty():
				# The hurt ally walks over each crate and gets what it holds.
				ally.shield = 0.0
				ally.haste_time = 0.0
				for k in crates:
					_place(ally, k.global_position)
					await _wait(0.2)
				_check(crates.all(func(k): return not is_instance_valid(k) or k.is_queued_for_deletion()), label + ": the ally picks the crates up")
				if a.drop_all:
					_check(ally.hp > ally_hp_before and ally.shield > 0.0 and ally.haste_time > 0.0, label + ": heal, shield and speed (%d -> %d hp, %d shield)" % [int(ally_hp_before), int(ally.hp), int(ally.shield)])
				else:
					_check(ally.hp > ally_hp_before or ally.shield > 0.0 or ally.haste_time > 0.0, label + ": the crate heals, shields or speeds up the ally")
					# The next crate is a different type (Manifest).
					var before_next: int = p.supply_next
					p.cooldowns[a.key] = 0.0
					p.cast(a.key, me + Vector3(0, 0, -3))
					_check(p.supply_next != before_next, label + ": the next crate is a different type")
			for k in Pickup.owned_by(p):
				k.queue_free()
		"homing_beacon":
			_check(is_instance_valid(p.supply_beacon) and p.supply_beacon.target == ally, label + ": tags the allied Voyager")
			if is_instance_valid(p.supply_beacon):
				p.supply_beacon.queue_free()
		"fortify":
			_check(p.bonus_resist() >= a.resist_buff - 0.01, label + ": +%d Kinetic Resist and Energy Resist" % roundi(p.bonus_resist()))
			p.resist_bonus_time = 0.0
		"ram":
			var gap_line := absf(enemy.global_position.z - me.z)
			await _wait(0.8)
			_check(_flat(p.global_position, me) > 1.0, label + ": charges you %.1f m" % _flat(p.global_position, me))
			if a.damage > 0.0 or a.ap_ratio > 0.0 or a.max_hp_ratio > 0.0:
				_check(enemy.hp < hp_before, label + ": hits the enemy in your path (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.knockback > 0.0:
				if a.knock_aside:
					_check(absf(enemy.global_position.z - me.z) > gap_line + 0.5, label + ": knocks the enemy aside (%.1f m off the line)" % absf(enemy.global_position.z - me.z))
				else:
					_check(enemy.global_position.x > me.x + dist + 0.5, label + ": knocks the enemy back (%.1f m)" % (enemy.global_position.x - me.x - dist))
		"anchor":
			await _wait(a.delay + 0.15)
			_check(enemy.is_rooted() and p.is_rooted(), label + ": roots you and the nearby enemy")
			_check(p.damage_cut_time > 0.0 and absf(p.damage_cut - a.damage_cut_pct) < 0.01, label + ": you take %d%% less damage" % roundi(p.damage_cut * 100.0))
			enemy.root_until = 0.0
			p.root_until = 0.0
			p.damage_cut_time = 0.0
		"gather":
			await _wait(0.9)
			_check(Pickup.owned_by(p, ["debris"]).is_empty(), label + ": pulls the debris in")
			_check(enemy.hp < hp_before, label + ": the debris hits the enemy on the way (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_check(p.shield > 0.0, label + ": collecting it shields you (%d)" % int(p.shield))
		"mirror":
			var placed: Array = Mirror.of(p)
			_check(placed.size() == 1, label + ": places a mirror (%d)" % placed.size())
			for i in a.max_mirrors + 1:
				Mirror.place(p, me + Vector3(0, 0, i), 4.0, a.max_mirrors)
			await _frames(2)
			_check(Mirror.of(p).size() <= a.max_mirrors, label + ": keeps at most %d mirrors" % a.max_mirrors)
			for m in Mirror.of(p):
				m.queue_free()
		"mirror_step":
			_check(_flat(p.global_position, me) > 3.0, label + ": steps to the mirror (%.1f m)" % _flat(p.global_position, me))
			for m in Mirror.of(p):
				m.queue_free()
		"laser":
			await _wait(a.delay * 0.5)
			var mid_hp: float = enemy.hp
			await _wait(a.delay * 0.5 + 0.4)
			_check(absf(mid_hp - hp_before) < 0.5 or a.delay <= 0.0, label + ": waits for the telegraph before it hits")
			_check(enemy.hp < hp_before, label + ": the beam hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			for m in Mirror.of(p):
				m.queue_free()
		"mirror_plate":
			_check(p.reflect_time > 0.0, label + ": you reflect skillshots")
			if a.self_shield > 0.0:
				_check(p.shield > 0.0, label + ": shields you")
			p.reflect_time = 0.0
		"dome":
			await _wait(0.5)
			var domes: Array = game.world.get_children().filter(func(n): return n is ShelterDome if a.dome_hp > 0.0 else n is VisionDome)
			_check(not domes.is_empty(), label + ": raises the dome")
			if a.dome_blind:
				_check(enemy.hp < hp_before, label + ": hurts enemies inside (%d -> %d)" % [int(hp_before), int(enemy.hp)])
				_check(enemy.sight_cap_time > 0.0, label + ": blinds enemies inside")
			if a.dome_conceal:
				_check(ally.hp > ally_hp_before, label + ": heals allies inside (%d -> %d)" % [int(ally_hp_before), int(ally.hp)])
			for n in domes:
				n.queue_free()
			await _frames(2)
		"decoy":
			await _frames(2)
			var decoys: Array = game.world.get_children().filter(func(n): return n is Decoy)
			_check(not decoys.is_empty(), label + ": a decoy appears")
			for n in decoys:
				n.vanish()
		"delayed_shot":
			# Lead Shot: nothing at once, then the strike lands on the spot.
			_check(enemy.hp >= hp_before - 0.01, label + ": nothing lands at once")
			await _wait(a.delay + 0.4)
			_check(enemy.hp < hp_before, label + ": the strike lands after %.1f s (%d -> %d)" % [a.delay, int(hp_before), int(enemy.hp)])
			if a.reveal_duration > 0.0:
				_check(enemy.revealed_until > Game.match_time, label + ": reveals the enemy it hit")
		"beam":
			await _wait(a.delay + 0.3)
			_check(enemy.hp < hp_before, label + ": the beam hits the enemy on its line (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"lens":
			var lenses: Array = game.world.get_children().filter(func(n): return n is LensEffect)
			_check(lenses.size() == 1 and p.lens_node == lenses[0], label + ": places a lens for the next beam")
			for n in lenses:
				n.queue_free()
			p.lens_node = null
		"channel_beam":
			_check(p.is_beam_channeling() and not p.can_cast("Q"), label + ": channels (no other casts meanwhile)")
			await _wait(a.delay + 0.6)
			_check(enemy.hp < hp_before, label + ": the beam burns the enemy in front (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			p.end_beam_channel()
			_check(not p.is_beam_channeling(), label + ": ending the channel frees her")
		"replay":
			_check(p.replay_ability != null and p.loop_time > 0.0, label + ": attacks are replayed for %.1f s" % a.duration)
			p.loop_time = 0.0
		"dual_stance":
			_check(p.stance_name() == "dual", label + ": both stances at once for %.1f s" % a.duration)
			p.dual_time = 0.0
		"flare_aura":
			_check(p.flare_time > 0.0, label + ": the flare is lit")
			await _wait(1.2)
			_check(enemy.hp < hp_before, label + ": burns the enemy next to you (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_place(enemy, p.global_position + Vector3(a.radius + 3.0, 0, 0))
			var hp_far: float = enemy.hp
			await _wait(1.1)
			_check(enemy.hp >= hp_far - 0.5, label + ": doesn't reach an enemy far away")
			p.flare_time = 0.0
		"orbit_lock":
			_check(p.lock_target == enemy and p.lock_time > 0.0, label + ": locks onto the enemy Voyager")
			_check(p.outgoing_damage_mult(enemy) >= 1.0 + a.damage_amp_pct - 0.001, label + ": you deal %d%% more damage to it" % roundi(a.damage_amp_pct * 100.0))
			await _frames(2)
			_place(p, enemy.global_position - fwd * 9.0)
			var far: float = _flat(p.global_position, enemy.global_position)
			await _wait(0.6)
			var after: float = _flat(p.global_position, enemy.global_position)
			_check(after < far - 2.0, label + ": drags you back toward it (%.1f -> %.1f m)" % [far, after])
			p.lock_time = 0.0
			p.lock_target = null
		"parry":
			_check(p.parry_time > 0.0, label + ": you're on guard")
			var hp0: float = p.hp
			var dealt: float = p.take_damage(120.0, enemy, Unit.DMG_KINETIC)
			_check(dealt == 0.0 and p.hp == hp0 and enemy.is_stunned(), label + ": blocks the hit and stuns the attacker")
			p.take_damage(10.0, enemy, Unit.DMG_KINETIC)
			_check(p.hp < hp0, label + ": only the first hit is blocked")
			enemy.stun_time = 0.0
		"even_scales":
			await _wait(1.2)
			_check(enemy.hp < hp_before - enemy.max_hp * 0.15, label + ": the healthier enemy loses health (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			for n in game.world.get_children():
				if n is Construct and n.kind == "scales":
					n.queue_free()
		"long_jump":
			_check(p.jump_time > 0.0 and p.in_stasis() and not p.targetable, label + ": you leave the ground (untargetable)")
			await _wait(a.delay + 0.4)
			_check(_flat(p.global_position, target) < 1.5 and p.targetable, label + ": you land on the spot (%.1f m off)" % _flat(p.global_position, target))
			_check(enemy.hp < hp_before, label + ": the landing hits (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.stun_duration > 0.0:
				_check(enemy.is_stunned() or enemy.airborne_until > Game.match_time - 0.2, label + ": knocks up")
		"ally_swap":
			await _frames(2)
			_check(_flat(p.global_position, me + Vector3(0, 0, 2.0)) < 0.5 and _flat(ally.global_position, me) < 0.5,
				label + ": you and the ally trade places (you %.1f m, ally %.1f m from the other's spot)" % [_flat(p.global_position, me + Vector3(0, 0, 2.0)), _flat(ally.global_position, me)])
			_place(p, me)
		"quantum_pair":
			await _wait(0.3)
			_check(p.split_time > 0.0 and ally.split_time > 0.0 and ally.split_with == p, label + ": you and the ally are entangled")
			_check(p.haste_time > 0.0 and ally.haste_time > 0.0, label + ": both get move speed")
			var p_hp: float = p.hp
			var a_hp: float = ally.hp
			ally.take_damage(200.0, enemy, Unit.DMG_TRUE)
			_check(p.hp < p_hp - 50.0 and a_hp - ally.hp < 150.0, label + ": a hit on the ally is split with you (%d / %d)" % [int(p_hp - p.hp), int(a_hp - ally.hp)])
			for n in Entangle.on(p):
				n.queue_free()
		"bounce_signal":
			# Aimed at the enemy: it hits, then hops to the hurt ally nearby.
			_place(ally, enemy.global_position + Vector3(0, 0, 2.0))
			await _wait(1.6)
			_check(enemy.hp < hp_before, label + ": the signal hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_check(ally.hp > ally_hp_before, label + ": and hops on to heal the ally (%d -> %d)" % [int(ally_hp_before), int(ally.hp)])
		"broadcast":
			_check(p.broadcast_time > 0.0, label + ": you're broadcasting")
			# While it lasts, an ally spell reaches the ally without aiming at it.
			var ally_far: float = ally.current_move_speed()
			for k2 in p.ability_order:
				var b: AbilityData = p.abilities[k2]
				if b.kind == "haste" and b.zone_radius > 0.0 and p.ability_rank(k2) > 0:
					ally.haste_time = 0.0
					p.cooldowns[k2] = 0.0
					p.cast(k2, p.global_position + Vector3(-6, 0, 0))
					_check(ally.haste_time > 0.0, label + ": Tempo reaches the ally through Broadcast (%.1f -> %.1f)" % [ally_far, ally.current_move_speed()])
		"planet_align":
			await _wait(1.2)
			_check(enemy.hp < hp_before, label + ": the planets fire at the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"planet_spin":
			_check(p.orbit_spin_time > 0.0 and p.haste_time > 0.0, label + ": your planets spin and you speed up")
			# A planet on you whirls through an enemy standing next to you.
			PlanetOrbiter.grant(p, p, 2, 3.0)
			_place(enemy, p.global_position + Vector3(PlanetOrbiter.ORBIT_R, 0, 0))
			var hp_spin: float = enemy.hp
			await _wait(1.0)
			_check(enemy.hp < hp_spin, label + ": spinning planets hit the enemy (%d -> %d)" % [int(hp_spin), int(enemy.hp)])
		"grand_orrery":
			await _frames(2)
			_check(PlanetOrbiter.planets_on(ally, p).size() >= mini(a.planets, PlanetOrbiter.MAX_PER_HOST) and PlanetOrbiter.planets_on(p, p).size() >= 1,
				label + ": every ally gets planets (%d on the ally)" % PlanetOrbiter.planets_on(ally, p).size())
		"mark_step":
			await _wait(0.6)
			_check(_flat(p.global_position, enemy.global_position) < 2.5 and StackMarks.count(p, enemy) == 2 + a.marks_on_arrive,
				label + ": dashes to the marked enemy and marks it again (%d marks)" % StackMarks.count(p, enemy))
		"nightfall":
			await _frames(2)
			_check(enemy.hp < hp_before and StackMarks.count(p, enemy) == 0, label + ": detonates the marks (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"rail_slide":
			await _wait(0.7)
			_check(_flat(p.global_position, enemy.global_position) < 2.5 and Magnetize.is_on(enemy, p), label + ": slides to the magnetized enemy")
		"slip":
			await _wait(0.6)
			_check(_flat(p.global_position, me) > 2.0, label + ": dashes you %.1f m" % _flat(p.global_position, me))
			_check(enemy.hp < hp_before, label + ": hits the enemy you pass through (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"image_swap":
			await _frames(2)
			_check(_flat(p.global_position, me) < 0.5 and Afterimage.has_live(p), label + ": swaps you with your afterimage")
		"target_shot":
			await _wait(0.8)
			_check(enemy.hp < hp_before and enemy.slow_time > 0.0, label + ": homing round hits and slows its target")
		"light_delay":
			await _wait(a.delay + 0.4)
			_check(enemy.hp < hp_before and _flat(p.global_position, enemy.global_position) < 2.5, label + ": you reappear behind the target and hit it (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"lock_point":
			await _wait(a.delay + 0.3)
			_check(enemy.hp < hp_before, label + ": the buoy collapses on the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_check(enemy.slow_time > 0.0, label + ": slows")
		"co_orbit":
			await _frames(2)
			_check(ally.shield > 0.0, label + ": shields the ally (%d)" % int(ally.shield))
			_check(p.shield > 0.0, label + ": a nearby ally shares it with you (%d)" % int(p.shield))
			_check(p.haste_time > 0.0, label + ": you speed up")
			_check(OrbitKit.is_co_orbiting(ally, p), label + ": the ally is Co-Orbiting")
			for rk in p.abilities:
				var r: AbilityData = p.abilities[rk]
				if r.kind == "transfer_orbit":
					_check(OrbitKit.windup_for(p, r, ally) < r.delay, label + ": Transfer Orbit to that ally winds up faster (%.2f s, normally %.2f s)" % [OrbitKit.windup_for(p, r, ally), r.delay])
		"mooring_line":
			var was_airborne := false
			var left: float = 0.9
			while left > 0.0:
				was_airborne = was_airborne or enemy.airborne_until > Game.match_time
				await get_tree().process_frame
				left -= get_process_delta_time()
			_check(enemy.hp < hp_before, label + ": reels into the enemy and hits (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_check(was_airborne, label + ": knocks the enemy up")
			_check(OrbitKit.moorings_of(p).size() >= 1, label + ": leaves a Mooring buoy")
		"transfer_orbit":
			_check(p.orbit_windup > 0.0 and p.orbit_zone != null, label + ": winds up with a landing ring")
			_check(not p.can_cast("Q"), label + ": can't cast during the wind-up")
			await _wait(a.delay + a.flight_time + 0.4)
			_check(_flat(p.global_position, ally.global_position) < 2.5, label + ": lands beside the ally (%.1f m)" % _flat(p.global_position, ally.global_position))
			_check(enemy.hp < hp_before, label + ": the landing hits (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_check(ally.damage_cut_time > 0.0, label + ": allies in the ring take less damage")
		"slide_step":
			await _wait(0.4)
			_check(_flat(p.global_position, me) > 0.5 and p.strafe_reload_until > Game.match_time, label + ": dashes and reloads")
		"totality":
			_check(p.shield > 0.0, label + ": you share an Eclipse shield (%d)" % int(p.shield))
		"eclipse_step":
			await _wait(0.6)
			_check(enemy.hp < hp_before and p.shield > 0.0, label + ": dashes in, hits (%d -> %d) and gains Eclipse shield" % [int(hp_before), int(enemy.hp)])
		"full_eclipse":
			await _wait(0.6)
			_check(enemy.hp < hp_before, label + ": the dome hits on cast (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			_check(enemy.heal_block_time > 0.0, label + ": enemies inside can't be healed")
		"clear_orbit":
			_check(ally.shield > 0.0, label + ": shields the ally")
		"kessler_syndrome":
			await _wait(0.8)
			_check(enemy.hp < hp_before, label + ": the cascade hits (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"twin_overclock", "hot_mags":
			_check(p.timed_stats.has(a.kind), label + ": grants the gun buff")
		"turn_the_tide":
			_check(p.shield > 0.0 or ally.shield > 0.0, label + ": shields an ally or you")
		"tidebind":
			_check(p.roche_tether != null, label + ": tethers the enemy Voyager")
		"roche_limit":
			var zones := Game.world.get_children().filter(func(n): return n is FieldEffect and n.ability != null and n.ability.kit_zone == "roche_limit")
			_check(not zones.is_empty(), label + ": opens its zone")
		"unfurl":
			_check(p.haste_time > 0.0 and p.vela_sail_ready, label + ": hastes and readies Full Sail")
		"tack":
			await _wait(0.4)
			_check(_flat(p.global_position, me) > 0.5, label + ": dashes")
		"solar_sail":
			_check(VelaKit.solar_on(p) and VelaKit.reach_bonus(p) >= a.attack_range_bonus, label + ": stretches attack range")
		"paint":
			# Paint: a strike spot lands on the enemy after its delay.
			var strikes: Array = game.world.get_children().filter(func(n): return n is DelayedStrike)
			_check(not strikes.is_empty(), label + ": paints a strike spot")
			_check(p.payload_paint_left == a.paint_spots - 1, label + ": %d more spots to recast" % (a.paint_spots - 1))
			await _wait(a.delay + 0.4)
			_check(enemy.hp < hp_before, label + ": the strike lands (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			p.payload_paint_left = 0
		"overwatch":
			_check(p.timed_stats.has("overwatch"), label + ": grants attack speed and faster strikes")
		"evac":
			await _wait(0.4)
			var zones: Array = game.world.get_children().filter(func(n): return n is FieldEffect)
			_check(not zones.is_empty(), label + ": leaves a slow zone")
			_check(_flat(p.global_position, me) > 0.5, label + ": dashes away")
			for n in zones:
				n.queue_free()
		"spanner_swing", "lug_wrench":
			_check(enemy.hp < hp_before, label + ": deals damage on hit")
		"clutch":
			_check(p.clutch_time > 0.0 and p.cc_immune_time > 0.0, label + ": engaged clutch")
		"redline":
			_check(p.redline_time > 0.0, label + ": flywheel overdrive")
		"siren_pulse":
			_check(enemy.hp < hp_before and enemy.is_slowed(), label + ": hits and slows the line")
		"red_light":
			_check(p.red_light_time > 0.0, label + ": braces")
		"all_hands":
			await _wait(0.5)
			_check(enemy.taunt_by == p, label + ": taunts on contact")
		"red_alert":
			await _wait(a.delay + 0.1)
			_check(enemy.taunt_by == p, label + ": taunts after the warning")
		"shaped_charge":
			_check(p.sapper.plant_left > 0 and p.cast("Q", target), label + ": planted charge can be detonated")
			_check(enemy.hp < hp_before, label + ": directed blast damages enemy")
		"blast_jump":
			await _wait(a.leap_seconds + 0.25)
			_check(not p.dashing and enemy.hp < hp_before, label + ": landing damages nearby enemy")
		"blast_mat":
			_check(p.sapper.mat_left > 0 and p.cast("E", target), label + ": raised mat can be detonated")
			_check(enemy.hp < hp_before, label + ": cone damages enemy")
		"controlled_demolition":
			_check(p.sapper.demo_target == enemy, label + ": arms a charge on the enemy")
			await _wait(a.duration + 0.2)
			_check(not p.sapper.demo_active, label + ": fuse expires")
		"splitter":
			await _wait(0.45)
			_check(enemy.hp < hp_before, label + ": the lunge hits its target")
		"rendezvous":
			_check(p.shield > 0, label + ": Near form gains a shield")
		"crossover":
			_check(p.gemini.far and p.gemini.handoff_left > 0, label + ": enters Far and arms Handoff")
		"undock":
			_check(not p.gemini.far and is_instance_valid(p.gemini.half), label + ": the Near pilot leaves a Far half")
		"pad_down":
			_check(LaunchpadZone.active.any(func(z): return z.mode == "pad"), label + ": crew pad deployed")
		"ignition":
			await _wait(a.flight_time + 0.1)
			_check(p.pad_flight.is_empty() and p.damage_cut > 0, label + ": landed with protection")
		"go_for_launch":
			await _wait(a.delay + a.flight_time + 0.2)
			_check(p.pad_flight.is_empty() and p.damage_cut > 0, label + ": countdown and flight finished")
		"close_pass":
			await _wait(0.6)
			_check(enemy.hp < hp_before and not p.dashing, label + ": dash hits target")
		"delta_v":
			_check(p.haste_time > 0 and p.haste_attack_pct > 0, label + ": movement and attack haste")
		"retroburn":
			await _wait(0.5)
			_check(p.shield > 0 and _flat(p.global_position, me) > 2, label + ": flips away with a shield")
		"escape_velocity":
			await _wait(1.5)
			_check(enemy.hp < hp_before and p.targetable, label + ": kick deals damage and loop ends")
		"hitch_chain":
			await _wait(0.65)
			_check(enemy.hp < hp_before, label + ": hits first Voyager")
		"buffer":
			_check(p.shield > 0, label + ": shield granted")
		"drawbar":
			await _wait(0.65)
			_check(enemy.hp < hp_before, label + ": dash damages linked target")
		"runaway_train":
			_check(p.coupler.train != null, label + ": drive started")
			await _wait(a.duration + 0.2)
			_check(p.coupler.train == null, label + ": drive finished")
		"pressure_cut", "vent_drag", "outer_door":
			_check(enemy.hp < hp_before, label + ": deals kinetic damage")
			if a.kind == "vent_drag":
				await _wait((a.cast_range + a.dash_distance) / a.speed + 0.1)
		"overpressure":
			await _wait(a.delay + 0.1)
			_check(AirlockKit.cut_off(p, enemy), label + ": marks the enemy as cut off")
		"crackline", "cryovolcano":
			_check(not p.geyser.pending.is_empty(), label + ": queued eruptions")
		"steam_mantle":
			_check(p.geyser.mantle_left > 0 and p.shield > 0, label + ": mantle is active")
		"blowhole":
			_check(p.jump_time > 0 and p.in_stasis(), label + ": airborne")
			await _wait(a.duration + 0.1)
		"whipcrack":
			_check(enemy.hp < hp_before, label + ": cable hits the enemy")
		"snag":
			await _wait(0.45)
			_check(p.hawser.snagged == enemy, label + ": first enemy is snagged")
		"belay":
			_check(p.belay_time > 0.0, label + ": anchored")
		"hard_over":
			await _wait(1.15)
			_check(enemy.hp < hp_before, label + ": flung enemy takes landing damage")
		"pod_spike":
			await _wait(0.4)
			_check(enemy.hp < hp_before, label + ": hits the enemy in front (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"sprout", "hornet_nest", "carapace_hatch":
			var spawned: Array = game.world.get_children().filter(func(n): return n is Minion and n.druid_spawn_owner == p and n.kind == DroneDruidKit.KINDS[brood_before])
			_check(not spawned.is_empty(), label + ": spawned a minion of the active brood")
		"thornhide", "stinger_frenzy", "commandeer":
			_check(brood_minion.druid_buff_until > Game.match_time or brood_minion.druid_claim_owner == p, label + ": allied minion received the brood command")
			brood_minion.queue_free()
		"overrun", "crossfire", "bombard":
			_check(brood_minion.druid_focus_target == enemy, label + ": allied minion focuses the aimed Voyager")
			brood_minion.queue_free()
		"brood_shift":
			_check(p.druid_brood == (brood_before + 1) % 3, label + ": selected the next brood")
		"radar_blackout":
			_check(p.stealthed and p.drogue_blackout, label + ": goes unseen")
			DrogueKit.break_stealth(p)
		"ripcord":
			await _wait(0.4)
			_check(_flat(p.global_position, me) > 0.5, label + ": dashes")
		"gut_hook":
			await _wait(0.4)
			_check(enemy.hp < hp_before, label + ": stabs the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"stow":
			_check(StowawayKit.stowed(p) and not p.targetable, label + ": rides inside the minion")
			_check(p.cast(a.key, enemy.global_position) and not StowawayKit.stowed(p) and p.targetable, label + ": a recast leaves it")
			if is_instance_valid(stow_minion):
				stow_minion.queue_free()
		"jump_ship":
			await _wait(0.5)
			_check(enemy.hp < hp_before and enemy.is_silenced(), label + ": leaps on the enemy and silences it")
			enemy.silence_time = 0.0
		"breakout":
			_check(StowawayKit.mark_target(p) == enemy, label + ": marks the enemy Voyager")
			p.stow_mark_target = null
			p._recast_until.erase(a.key)
		"drop":
			_check(p.jump_time > 0.0 and p.in_stasis(), label + ": launches into orbit")
			_check(enemy.drop_marked_until > Game.match_time, label + ": the target sees the warning")
			await _wait(a.flight_time + 0.4)
			_check(enemy.hp < hp_before, label + ": the landing hits (%d -> %d)" % [int(hp_before), int(enemy.hp)])
		"kit":
			# Rules of its own (abilities/kits/): tested in tests/<id>_smoke.tscn.
			_check(p.kit != null and ResourceLoader.exists("res://tests/%s_smoke.tscn" % p.data.id()), label + ": its kit has a test of its own")
		_:
			_check(false, label + ": unknown kind, not tested")


## A Voyager with its own kit file: the key goes off here, or the kit says why
## not. What it does is checked in tests/<id>_smoke.
func _test_kit_cast(who: Array, a: AbilityData, label: String, target: Vector3) -> void:
	var p: Champion = who[0]
	var refused: bool = not p.kit.can_use(a.key, a) or not p.kit.can_pay(a) or AbilityRunner.why_no_target(p, a, target) != ""
	var ok := p.cast(a.key, target)
	_check(ok or refused, label + (": casts" if ok else ": says why it can't be cast"))
	if ok and a.is_charged():
		await _frames(2)
		p.release_charge(target)
	await _wait(0.5)
	# An ability may put its own Voyager in stasis for a while.
	for i in 40:
		if not p.in_stasis() and not p.kit.move_locked():
			break
		await _wait(0.1)
	for u in who:
		if u.carry != null:
			u.carry.finish("test")
		u.cancel_dash()
		u.cleanse(0.0)
	var own := "res://tests/%s_smoke.tscn" % p.data.id()
	_check(ResourceLoader.exists(own), label + ": has its own test (%s)" % own)


## A hook_terrain hook thrown at the map edge with no enemy in the way pulls
## the caster toward the edge, and stops short of it.
func _test_hook_terrain(p, enemy, a: AbilityData, label: String) -> void:
	await _wait(0.5)
	var start := Vector3(-6, 0, Game.map_half.y - minf(a.cast_range - 2.0, 5.0))
	_place(p, start)
	_place(enemy, Vector3(-20, 0, -Game.map_half.y + 3.0))
	p.cooldowns[a.key] = 0.0
	p.mana = p.max_mana
	p.dashing = false
	var ok: bool = p.cast(a.key, start + Vector3(0, 0, 8.0))
	_check(ok, label + ": casts at a wall")
	await _wait(1.0)
	var moved: float = p.global_position.z - start.z
	_check(moved > 1.0, label + ": pulls you toward the wall it hits (%.1f m)" % moved)
	_check(p.global_position.z < Game.map_half.y - p.radius * 0.5, label + ": stops short of the wall")


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _test_leveling(d: ChampionData) -> void:
	var game := _game()
	print("\n== Leveling, talents and bots")
	game.picked_champion = d
	game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var p = game.player
	# Health stat points and Reactor health percentages add to the same base.
	# Isolate this leveling fixture so its first point starts from unmodified HP.
	p.reactor_page = {}
	p.recalculate_stats()
	var rules := LevelingRules.get_rules()
	_check(Champion.max_level() == rules.max_level and rules.max_level >= 20, "level cap %d" % Champion.max_level())
	for i in 40:
		p.gain_xp(p.xp_to_next())
	_check(p.level == Champion.max_level() and p.xp == 0.0, "XP stops at the level cap")
	_check(p.skill_points == Champion.max_level(), "one skill point per level (%d)" % p.skill_points)
	var tier: TalentTier = p.pending_talent_tier()
	_check(tier != null and tier.level == 10, "first talent opens at level 10")
	var hud: Hud = _find(get_tree().current_scene, "Hud")
	await _frames(2)
	_check(hud != null and hud._talents.visible, "talent picker shows")
	var opt: TalentOption = tier.options[0]
	var key: String = opt.ability_keys()[0] if not opt.ability_keys().is_empty() else ""
	var before = p.abilities[key] if key != "" else null
	await _key(KEY_1, true)
	_check(p.talent_picks.get(10, -1) == 0 and key != "" and p.abilities[key] != before and p.talents_for(key).has(opt), "Ctrl+1 takes the left talent (%s, changes %s)" % [opt.display_name, key])
	_check(p.skill_points == Champion.max_level() - 1, "the talent cost a skill point")

	# Stat points: only once nothing else can take the point.
	_check(not p.has_leftover_point() and not p.order_stat_point(0), "no stat points while ranks can still be learned")
	for _i in 40:
		var spent_one := false
		for k in p.ability_order:
			if p.order_level_ability(k):
				spent_one = true
		var t: TalentTier = p.pending_talent_tier()
		if t != null and p.order_pick_talent(0):
			spent_one = true
		if not spent_one:
			break
	var used: int = p.talent_picks.size()
	for k in p.ability_order:
		used += p.ability_rank(k)
	_check(p.skill_points == Champion.max_level() - used and p.skill_points > 0, "%d leftover points after every rank and talent" % p.skill_points)
	_check(p.has_leftover_point(), "leftover points can buy stats")
	await _frames(2)
	_check(hud._stat_points.visible and not hud._talents.visible, "stat point picker shows instead of the talent picker")
	var left: int = p.skill_points
	var hp_before: float = p.max_hp
	await _key(KEY_2, true)
	_check(p.stat_point_picks.get("health", 0) == 1 and p.skill_points == left - 1, "Ctrl+2 buys a health point")
	_check(absf(p.max_hp - hp_before * 1.02) < 0.5, "a health point adds 2%% health (%d -> %d)" % [int(hp_before), int(p.max_hp)])
	var ms_before: float = p.move_speed
	p.order_stat_point(3)
	_check(p.move_speed > ms_before, "a speed point adds move speed")

	# Bots: level them and let them think.
	var bots := []
	for u in game.units:
		if u.is_champion and not u.is_player:
			u.gain_xp(4000.0)
			bots.append(u)
	await _wait(1.0)
	for b in bots:
		var spent := 0
		for k in b.ability_order:
			spent += b.ability_rank(k)
		spent += b.talent_picks.size()
		for id in b.stat_point_picks:
			spent += int(b.stat_point_picks[id])
		var open: bool = b._has_rank_or_talent() or range(StatPointRules.get_rules().options.size()).any(b.can_buy_stat_point)
		_check(not (b.skill_points > 0 and open) and spent == b.level - b.skill_points, "bot %s (level %d) spends its points: %d spent, %d left" % [b.data.display_name, b.level, spent, b.skill_points])
		if b.abilities.has("R"):
			_check(b.ability_rank("R") >= 1, "bot %s learned R" % b.data.display_name)


## Brings a champion that a previous check killed back to life where it stands.
func _revive(u) -> void:
	if not u.alive:
		u._respawn()
