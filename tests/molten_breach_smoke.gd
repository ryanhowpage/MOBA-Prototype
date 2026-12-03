extends Node
## Headless test for Shear's Molten Breach (hold-to-charge ram). Run from the
## project folder:
##   godot --headless --path . res://tests/molten_breach_smoke.tscn
## 1. Data and text: R is a charged ram whose reach and damage grow with the
##    charge, with a burning seam and a kill reset; the tooltip says so.
## 2. In a match: a tap runs about 3.5 m, a full charge about 9 m; enemies in
##    the path are hit and knocked aside; the seam burns a minion; an enemy
##    Voyager killed by the hit or by the seam's burn refreshes R; a kill by
##    another ability does not; Salvage Cutter refunds R on an assist.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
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


func _secs(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _run() -> void:
	_check_data()
	await _check_match()


func _check_data() -> void:
	print("\n== Data and text")
	var d: ChampionData = load("res://data/shear.tres")
	var r: AbilityData = null
	for a in d.abilities:
		if a.key == "R":
			r = a
	_check(r != null and r.display_name == "Molten Breach", "Shear's R is Molten Breach")
	if r == null:
		return
	_check(r.kind == "ram" and r.is_charged() and r.kill_reset, "a hold-to-charge ram with a kill reset")
	_check(is_equal_approx(r.trail_width, 1.5), "seam width is 1.5 m")
	_check(AbilityText.effect(d.abilities[1]).contains("Stuns for 0.5 s"), "Finishing Cut shows the stun duration")
	_check(AbilityText.effect(r).contains("+10% Kinetic, +5% lifesteal and +20% move speed for 5 s"), "Breach Surge tooltip uses the cast bonuses")
	for path in ["res://data/shear.tres", "res://data/corona.tres", "res://data/flashpoint.tres"]:
		var cd: ChampionData = load(path)
		for t in cd.talents:
			for option in t.options:
				for key in ["Q", "W", "E", "R"]:
					var m := {}
					option.add_mods_for(key, m)
					if m.has("burn_share") or m.has("burn_flat"):
						var ab: AbilityData = null
						for x in cd.abilities:
							if x.key == key:
								ab = x
						if ab != null:
							_check(is_equal_approx(ab.at_rank(1, m).burn_duration, 3.0), "%s %s burns over 3 s" % [cd.display_name, option.display_name])
	for tier in d.talents:
		if tier.level == 15:
			for option in tier.options:
				var mods := {}
				option.add_mods_for("W", mods)
				var w: AbilityData = d.abilities[1].at_rank(1, mods)
				var keeps_bonus := is_equal_approx(w.heal_cut_pct, 0.5) if option.display_name == "Searing Cut" else (is_equal_approx(w.burn_flat, 60.0) and is_equal_approx(w.burn_duration, 3.0) and is_zero_approx(w.missing_hp_ratio))
				_check(is_equal_approx(w.stun_duration, 0.5) and keeps_bonus, option.display_name + " stacks with the stun")
	var tap := r.charged(0.0)
	var full := r.charged(r.charge_time)
	var half := r.charged(r.charge_time * 0.5)
	_check(is_equal_approx(tap.cast_range, 3.5) and is_equal_approx(full.cast_range, 9.0), "reach 3.5 m on a tap, 9 m at full (%.2f, %.2f)" % [tap.cast_range, full.cast_range])
	_check(is_equal_approx(half.cast_range, 6.25), "reach grows evenly (%.2f m at half)" % half.cast_range)
	_check(is_equal_approx(tap.damage, 73.5) and is_equal_approx(full.damage, 147.0) and is_equal_approx(tap.ad_ratio, 0.45), "damage 73.5 + 45% on a tap, 147 + 90% at full")
	_check(is_equal_approx(tap.missing_hp_ratio, 0.075) and is_equal_approx(full.missing_hp_ratio, 0.15), "missing-health bonus is half on a tap like the rest of the damage (%.3f, %.3f)" % [tap.missing_hp_ratio, full.missing_hp_ratio])
	var hurt := Champion.new()
	hurt.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	hurt.hp = hurt.max_hp * 0.4
	var lost := hurt.max_hp - hurt.hp
	_check(is_equal_approx(AbilityRunner.damage_against(100.0, hurt, tap), 100.0 + 0.075 * lost), "a tap on a damaged Voyager adds 7.5% of missing health")
	hurt.free()
	var r3 := r.at_rank(3)
	_check(is_equal_approx(r3.trail_dps, 62.0) and is_equal_approx(r3.damage, 287.0) and is_equal_approx(r3.cooldown, 70.0), "rank 3: seam burns 62/s, 287 damage, 70 s cooldown")
	var text := AbilityText.effect(r)
	_check(text.contains("Hold to charge") and text.contains("3.5 m (a tap) to 9 m"), "tooltip: hold to charge, 3.5 m to 9 m")
	_check(text.contains("32 / 47 / 62"), "tooltip shows seam damage at every rank")
	_check(is_zero_approx(d.abilities[1].missing_hp_ratio), "Finishing Cut has no missing-health execute")
	_check(text.contains("burns") and text.contains("refreshes its cooldown"), "tooltip: the seam burns and kills refresh it")
	_check(not text.contains("AD") and not text.contains("attack damage"), "tooltip uses Kinetic wording")


func _ready_champ(c) -> void:
	for i in 40:
		c.gain_xp(c.xp_to_next())
	for k in c.ability_order:
		c.order_level_ability(k)


func _reset(shear, spot: Vector3) -> void:
	shear.global_position = spot
	shear._last_pos = spot
	shear.dashing = false
	shear.stop()
	shear.cooldowns["R"] = 0.0
	shear.mana = shear.max_mana
	shear.hp = shear.max_hp
	for t in TrailZone.of(shear):
		t.queue_free()


func _check_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var shear_data: ChampionData = load("res://data/shear.tres")
	setup.blue_team = [shear_data, load("res://data/bloom.tres")]
	setup.red_team = [load("res://data/glass.tres"), load("res://data/coil.tres")]
	Game.picked_champion = shear_data
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	var shear = _champ(Game.TEAM_BLUE, "shear.tres")
	var bloom = _champ(Game.TEAM_BLUE, "bloom.tres")
	var glass = _champ(Game.TEAM_RED, "glass.tres")
	var coil = _champ(Game.TEAM_RED, "coil.tres")
	_check(shear != null and bloom != null and glass != null and coil != null, "Voyagers spawned")
	if shear == null or bloom == null or glass == null or coil == null:
		return
	for c in [shear, bloom, glass, coil]:
		_ready_champ(c)
	var spot := Vector3(-4, 0, 9)
	var park := Vector3(20, 0, -9)
	for c in [bloom, glass, coil]:
		c.global_position = park
		c._last_pos = park
		c.stop()
	coil.global_position = park + Vector3(0, 0, 3)

	shear.hp = shear.max_hp * 0.5
	var before_cut: float = shear.hp
	_check(shear.cast("W", glass.global_position), "Finishing Cut arms")
	shear._release_attack(glass)
	_check(shear.hp > before_cut, "Finishing Cut triggers Molten Edge healing")
	_check(is_equal_approx(glass.stun_time, 0.5), "the empowered hit stuns a Voyager for 0.5 s")
	var base_ad: float = shear.attack_damage
	var base_ms: float = shear.move_speed
	var base_ls: float = shear.lifesteal

	print("\n== Interruptions while revving")
	for status in ["root", "grounded", "taunt"]:
		_reset(shear, spot)
		var start_mana: float = shear.mana
		_check(shear.cast("R", spot + Vector3.RIGHT * 8.0), "start rev before " + status)
		_check(not shear.cast("E", spot + Vector3.RIGHT) and not shear.cast("Q", spot), "other abilities cannot interrupt the rev")
		match status:
			"root": shear.apply_root(1.0)
			"grounded": shear.apply_grounded(1.0)
			"taunt": shear.apply_taunt(glass, 1.0)
		shear._tick_charge(0.01)
		_check(not shear.is_charging() and shear.mana == start_mana and shear.cooldowns.R == 0.0, status + " cancels the rev for free")
		_check(shear.breach_surge_ends.is_empty(), status + " grants no Breach Surge")
		shear.root_until = 0.0
		shear.grounded_time = 0.0
		shear.taunt_time = 0.0

	print("\n== Reach grows with the charge")
	_reset(shear, spot)
	_check(shear.cast("R", spot + Vector3(20, 0, 0)), "R starts charging")
	_check(shear.is_charging(), "Shear is revving")
	_check(shear.release_charge(), "a tap fires")
	await _secs(1.0)
	_check(shear.breach_surge_ends.size() == 1 and is_equal_approx(shear.attack_damage, base_ad * 1.1) and is_equal_approx(shear.move_speed, base_ms * 1.2) and is_equal_approx(shear.lifesteal, base_ls + 0.05), "tap applies one stack to total stats")
	var tap_d: float = Game.flat_dist(spot, shear.global_position)
	_check(tap_d > 2.8 and tap_d < 4.2, "a tap runs about 3.5 m (%.2f m)" % tap_d)
	_check(TrailZone.of(shear).size() >= 1, "the charge leaves a seam")
	_reset(shear, spot)
	shear.cast("R", spot + Vector3(20, 0, 0))
	await _secs(2.6)
	var full_d: float = Game.flat_dist(spot, shear.global_position)
	_check(not shear.is_charging() and full_d > 8.0 and full_d < 9.8, "a full charge fires by itself and runs about 9 m (%.2f m)" % full_d)
	_check(shear.cooldowns["R"] > 0.0, "R is on cooldown after firing")

	_check(shear.breach_surge_ends.size() == 2 and is_equal_approx(shear.attack_damage, base_ad * 1.2) and is_equal_approx(shear.move_speed, base_ms * 1.4) and is_equal_approx(shear.lifesteal, base_ls + 0.1), "full charge adds a second stack without compounding")
	if shear.breach_surge_ends.size() == 2:
		shear.set_meta("net_id", 42)
		var snapshot := DedicatedServer._breach_surges(shear.team)
		var client := ClientWorld.new()
		var puppet := NetChampion.new()
		puppet.apply_data(shear_data, shear.team)
		client._units[42] = puppet
		client._apply_breach_surges(snapshot)
		_check(puppet.breach_surge_ends == shear.breach_surge_ends and puppet.breach_surge_ends[0] < puppet.breach_surge_ends[1], "client restores both independent deadlines from snapshot")
		client._apply_breach_surges({})
		_check(puppet.breach_surge_ends.is_empty(), "client clears the buff when the server drops it")
		puppet.free()
		client.free()
		shear.remove_meta("net_id")
		await _secs(1.7)
		_check(shear.breach_surge_ends.size() == 1 and is_equal_approx(shear.attack_damage, base_ad * 1.1), "only first cast expires after five seconds")
		await _secs(2.6)
		_check(shear.breach_surge_ends.is_empty() and is_equal_approx(shear.attack_damage, base_ad) and is_equal_approx(shear.move_speed, base_ms) and is_equal_approx(shear.lifesteal, base_ls), "second expiry restores base stats")

	var strip := ChampionPanel.SURGE_RECT
	var panel := ChampionPanel.new()
	var r_box := panel._ability_rect(3)
	var font := panel.get_theme_default_font()
	var label_size := font.get_string_size("Breach Surge ×22  5.0 s", HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var economy := Rect2(ChampionPanel.SPELL_X, 58, ChampionPanel.BARS_RIGHT - ChampionPanel.SPELL_X, 23)
	_check(not strip.intersects(economy) and strip.position.x > r_box.end.x and strip.position.y > panel._spell_rect(1).end.y and Rect2(Vector2.ZERO, ChampionPanel.PANEL_SIZE).encloses(strip) and label_size.x + 4 <= strip.size.x and label_size.y + 4 <= strip.size.y, "surge label fits beside the resource bars, clear of gold, income, spells and rank pips")
	panel.free()
	shear.add_breach_surge(shear.abilities.R)
	shear.set_meta("net_id", 42)
	shear.die(null)
	_check(shear.breach_surge_ends.is_empty() and not DedicatedServer._breach_surges(shear.team).has(42), "death clears Breach Surge from the server snapshot")
	shear.revive_now()
	_check(shear.alive and is_equal_approx(shear.attack_damage, base_ad) and is_equal_approx(shear.move_speed, base_ms) and is_equal_approx(shear.lifesteal, base_ls), "immediate revive keeps stats and the cleared buff in sync")
	shear.remove_meta("net_id")

	print("\n== Hit, knock aside and seam burn")
	_reset(shear, spot)
	glass.global_position = spot + Vector3(4, 0, 0.3)
	glass._last_pos = glass.global_position
	glass.hp = glass.max_hp
	glass.shield = 0.0
	var minion := Minion.new()
	minion.configure("melee", Game.TEAM_RED)
	Game.world.add_child(minion)
	minion.global_position = spot + Vector3(2.0, 0, 0)
	await _frames()
	var hp0: float = glass.hp
	shear.cast("R", spot + Vector3(20, 0, 0))
	await _secs(0.9)
	shear.release_charge()
	await _secs(1.0)
	_check(glass.hp < hp0 - 50.0, "Glass in the path takes the hit (%.0f -> %.0f)" % [hp0, glass.hp])
	_check(absf(glass.global_position.z - spot.z) > 1.0, "Glass is knocked aside (%.2f m off the line)" % absf(glass.global_position.z - spot.z))
	if is_instance_valid(minion) and minion.alive:
		minion.global_position = spot + Vector3(2.0, 0, 0)
		var mhp: float = minion.hp
		await _secs(0.6)
		_check(not minion.alive or minion.hp < mhp, "the seam burns a minion on it (%.0f -> %.0f)" % [mhp, minion.hp if minion.alive else 0.0])
		if minion.alive:
			minion.queue_free()
	else:
		_check(true, "the minion died to the charge")

	print("\n== Kill reset")
	_reset(shear, spot)
	glass.global_position = spot + Vector3(3, 0, 0)
	glass._last_pos = glass.global_position
	glass.hp = 5.0
	glass.shield = 0.0
	shear.cast("R", spot + Vector3(20, 0, 0))
	shear.release_charge()
	await _secs(1.0)
	_check(not glass.alive, "Molten Breach's hit kills a low Glass")
	_check(shear.cooldowns["R"] == 0.0, "a Voyager kill by the hit refreshes Molten Breach")

	print("\n== Seam kill reset")
	coil.global_position = park + Vector3(0, 0, 3)
	_reset(shear, spot)
	shear.cast("R", spot + Vector3(20, 0, 0))
	shear.release_charge()
	await _secs(0.8)
	_check(shear.cooldowns["R"] > 0.0, "R on cooldown after a miss")
	var seams: Array = TrailZone.of(shear)
	_check(seams.size() >= 1, "the seam is down")
	if seams.size() >= 1:
		var seam: TrailZone = seams[0]
		coil.global_position = (seam.a + seam.b) * 0.5 + Vector3(0, 0, 0.7)
		_check(seam.covers(coil.global_position), "enemy centre 0.7 m from path lies on the seam")
		coil._last_pos = coil.global_position
		coil.stop()
		coil.hp = 3.0
		coil.shield = 0.0
		await _secs(0.8)
		_check(not coil.alive, "the seam's burn kills a low Coil")
		_check(shear.cooldowns["R"] == 0.0, "a Voyager kill by the seam refreshes Molten Breach")

	print("\n== Other kills do not reset")
	shear.cooldowns["R"] = 30.0
	bloom.global_position = park
	var dummy = coil if coil.alive else null
	if glass.has_method("revive_now"):
		glass.revive_now()
	await _frames(2)
	if glass.alive:
		glass.hp = 3.0
		glass.shield = 0.0
		AbilityRunner.hit(shear, glass, 50.0, shear.abilities["Q"])
		await _frames(2)
		_check(not glass.alive and shear.cooldowns["R"] > 0.0, "a kill by Spin Cut leaves R on cooldown")
	else:
		_check(false, "Glass revived for the next check")

	print("\n== Salvage Cutter")
	var mods := {}
	for t in shear_data.talents:
		if t.level == 25:
			t.options[0].add_mods_for("R", mods)
	var salvage: AbilityData = shear_data.abilities[3].at_rank(3, mods)
	_check(salvage.refund_on_kill >= 1.0, "Salvage Cutter makes Molten Breach refund on an assist")
	_check(AbilityText.effect(salvage).contains("dies within 3 s"), "the tooltip mentions the assist refund")
	if coil.has_method("revive_now"):
		coil.revive_now()
	await _frames(2)
	shear.cooldowns["R"] = 40.0
	coil.hp = coil.max_hp
	var reset_events: Array = []
	Game.fx.connect(func(kind, unit, _pos, info):
		if kind == "cooldown_reset" and unit == shear and info.get("key") == "R":
			reset_events.append(kind))
	var assist_seam := TrailZone.lay(shear, coil.global_position, coil.global_position + Vector3.RIGHT, 2.0, 1.2, 0.3, 35.0, "burn", "")
	assist_seam.ability = salvage
	assist_seam._tick()
	_check(shear._refund_watch.has(coil), "a seam-only hit starts the assist window")
	coil.hp = 3.0
	coil.shield = 0.0
	coil.take_damage(100.0, bloom, Unit.DMG_TRUE)
	await _frames(2)
	_check(not coil.alive and shear.cooldowns["R"] == 0.0, "a Voyager it hit dying to an ally within 3 s refunds Molten Breach")
	_check(reset_events.size() == 1, "a full assist refund emits one cooldown reset cue")
	shear.watch_refund(coil, salvage, 3.0)
	_check(not shear._refund_watch.has(coil), "a killed target cannot leave an assist watch behind")
	shear.global_position = Vector3(0, 0, -30)

