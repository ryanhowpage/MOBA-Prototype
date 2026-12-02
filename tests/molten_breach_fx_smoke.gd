extends Node
## Headless test for the look and sound of Shear's Molten Breach. Run from
## the project folder:
##   godot --headless --path . res://tests/molten_breach_fx_smoke.tscn
## 1. Assets: the R icon, the rev loop, the cut and the seam sizzle exist and
##    Audio finds them; the effect recipe and the seam trail look are set.
## 2. In a match (effects forced on): while R is held ChargeFx draws an aim
##    lane (not Reel In's rings) that points at the aim, starts at the tap
##    reach and grows to the full reach, with sparks; the model revs (crouch,
##    hotter blade) and rams while the dash runs; the seam it leaves is the
##    molten seam, and an online copy of it (visual_only) looks the same.
## 3. Online: the charge_start event carries the aim point, and a puppet
##    that gets it aims its lane there.
## 4. Shear's heal cues (they key off events, so they run with or without
##    the heal code): Molten Edge's "molten_heal" passive event and a
##    Cutting Torch Dash "healed" event each draw their cue and have a sound.
## 5. Finishing Cut's stun: a "stunned" event naming only W is keyed to
##    Shear and draws its own cue; other stuns don't.
## 6. Breach Surge: the "buffed" event with effect breach_surge draws the
##    aura with one pip per stack, which runs out after 5 s.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	AbilityFx.force = true
	await _run()
	AbilityFx.force = false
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
	_check_assets()
	await _check_match()


func _check_assets() -> void:
	print("\n== Assets")
	_check(load("res://art/abilities/shear_r.png") is Texture2D, "the R icon loads")
	for n in ["shear_r", "shear_r_charge", "shear_r_trail"]:
		_check(load("res://audio/sfx/champions/%s.wav" % n) is AudioStream, "sound %s loads" % n)
	var rec := FxCatalog.recipe("shear:R")
	_check(rec.motif == "molten" and rec.ground == "chevrons", "Molten Breach's recipe: molten sparks, chevron lane")
	_check(FxCatalog.trail_look("shear:R", "burn") == "seam", "its trail draws the molten seam")
	_check(FxCatalog.trail_look("cinder:E", "burn") == "burn" and FxCatalog.trail_look("oort:E", "frost") == "frost", "other trails keep their looks")
	var salvor: ChampionData = load("res://data/salvor.tres")
	for a in salvor.abilities:
		if a.key == "R":
			_check(ChargeFx.min_range(a) == 0.0, "Reel In keeps the ring indicator")


func _ready_champ(c) -> void:
	for i in 40:
		c.gain_xp(c.xp_to_next())
	for k in c.ability_order:
		c.order_level_ability(k)


func _check_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var shear_data: ChampionData = load("res://data/shear.tres")
	setup.blue_team = [shear_data]
	setup.red_team = [load("res://data/glass.tres")]
	Game.picked_champion = shear_data
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames()
	var shear = _champ(Game.TEAM_BLUE, "shear.tres")
	var glass = _champ(Game.TEAM_RED, "glass.tres")
	_check(shear != null and glass != null, "Voyagers spawned")
	if shear == null or glass == null:
		return
	_ready_champ(shear)
	glass.global_position = Vector3(20, 0, -9)
	glass._last_pos = glass.global_position
	var spot := Vector3(-4, 0, 9)
	shear.global_position = spot
	shear._last_pos = spot
	shear.stop()
	shear.cooldowns["R"] = 0.0
	shear.mana = shear.max_mana
	await _frames()
	await _check_heals(shear, glass)
	# The art can land before or after the code: without the charged ram
	# (DEV before Molten Breach's code merges) the R checks are skipped.
	var r = shear.abilities.get("R")
	if r == null or not r.is_charged() or ChargeFx.min_range(r) <= 0.0:
		print("SKIP  Molten Breach match checks: Shear's R is not the charged ram yet (its code is not merged)")
		return

	print("\n== Aim lane while revving")
	_check(Audio.champion_sound(shear, "r_charge") == "champions/shear_r_charge", "Audio finds Shear's rev loop")
	_check(Audio.champion_sound(shear, "r") == "champions/shear_r", "Audio finds the cut")
	var cfx = shear.get_node_or_null("ChargeFx")
	_check(cfx != null, "Shear has a charge indicator")
	if cfx == null:
		return
	var aim := spot + Vector3(0, 0, -20)
	_check(shear.cast("R", aim), "R starts revving")
	await _frames(3)
	_check(cfx._lane and cfx.visible, "the indicator is an aim lane, showing")
	var dir: Vector3 = cfx._aim_dir()
	_check(dir.dot(Vector3(0, 0, -1)) > 0.95, "it points at the aim (%s)" % dir)
	var tip0: float = cfx._lane_tip.position.z
	_check(absf(tip0 - 3.5) < 0.6, "at the start it reaches the tap reach (%.2f m)" % tip0)
	_check(is_equal_approx(cfx._lane_full.scale.z, cfx.reach(1.0)), "the faint strip shows the full reach (%.2f m)" % cfx._lane_full.scale.z)
	_check(cfx._sparks != null and cfx._sparks.emitting, "sparks spray while revving")
	var model = shear.model
	var glow0: float = model._blade_mat.emission_energy_multiplier
	await _secs(1.1)
	var tip1: float = cfx._lane_tip.position.z
	_check(tip1 > tip0 + 3.0, "the lane grows with the charge (%.2f -> %.2f m)" % [tip0, tip1])
	_check(model._rev > 0.9 and model._rev_fill > 0.6, "the model is in the rev crouch (%.2f, fill %.2f)" % [model._rev, model._rev_fill])
	_check(model._blade_mat.emission_energy_multiplier > glow0 + 1.0, "the blade heats up as it revs (%.1f -> %.1f)" % [glow0, model._blade_mat.emission_energy_multiplier])
	_check(shear.release_charge(), "letting go fires it")
	await _secs(0.1)
	_check(model._ram > 0.5, "the model rams while the charge runs (%.2f)" % model._ram)
	await _secs(0.3)
	_check(not cfx.visible or cfx._fade < 0.5, "the lane fades once it fires")
	await _secs(0.8)

	print("\n== Molten seam")
	var trails := TrailZone.of(shear)
	_check(trails.size() >= 1, "the charge leaves a seam")
	if trails.size() >= 1:
		var t: TrailZone = trails[0]
		_check(t._seam and t._core_mat != null and t._embers != null, "it is the molten seam (fissure, hot core, sparks)")
		_check(t._embers.emitting, "sparks rise off it")
	var copy := TrailZone.new()
	copy.team = Game.TEAM_BLUE
	copy.a = spot
	copy.b = spot + Vector3(0, 0, -6)
	copy.duration = 4.0
	copy.width = 1.2
	copy.look = "burn"
	copy.fx_style = "shear:R"
	copy.caster = shear
	copy.visual_only = true
	Game.world.add_child(copy)
	await _frames()
	_check(copy._seam, "an online copy of the seam draws the same look")
	copy.queue_free()

	print("\n== Online aim")
	shear.global_position = spot
	shear._last_pos = spot
	shear.stop()
	shear.cooldowns["R"] = 0.0
	shear.mana = shear.max_mana
	await _frames()
	var side := spot + Vector3(15, 0, 0)
	shear.begin_charge("R", side)
	var ev := FxDirector.describe("charge_start", shear, shear.global_position, {"ability": shear.abilities["R"], "key": "R", "dur": 1.5})
	_check(ev.has("px") and is_equal_approx(float(ev.px), side.x) and is_equal_approx(float(ev.pz), side.z), "charge_start carries the aim point")
	shear.cancel_charge()
	# A puppet hearing it aims its lane there.
	shear.puppet = true
	shear.charge_point = Vector3.ZERO
	var ev2 := ev.duplicate()
	ev2["unit"] = shear
	FxDirector.play(ev2)
	_check(shear.charging_key == "R" and shear.charge_point.distance_to(Vector3(side.x, 0, side.z)) < 0.01, "a puppet takes the aim point from the event")
	await _frames(2)
	_check(cfx._aim_dir().dot(Vector3(1, 0, 0)) > 0.95, "and its lane points there")
	shear.charging_key = ""
	shear.puppet = false


func _fx_count() -> int:
	return get_tree().get_nodes_in_group("ability_fx").size()


func _check_heals(shear, glass) -> void:
	print("\n== Heal cues")
	for n in ["shear_passive_molten_heal", "shear_e_heal"]:
		_check(load("res://audio/sfx/champions/%s.wav" % n) is AudioStream, "sound %s loads" % n)
	_check(Audio.champion_sound(shear, "passive_molten_heal") == "champions/shear_passive_molten_heal", "Audio finds Molten Edge's heal sound")
	_check(Audio._sfx("champions/shear_e_heal") != null, "Audio finds Cutting Torch Dash's heal sound")
	_check(FxCatalog.passive_key("passive:shear", "molten_heal") == "passive:shear/molten_heal", "Molten Edge's heal has its own recipe")
	glass.global_position = shear.global_position + Vector3(2, 0, 0)
	glass._last_pos = glass.global_position
	await _frames()
	var before := _fx_count()
	var ev := FxDirector.describe("passive", shear, shear.global_position, {"effect": "molten_heal", "target": glass})
	_check(ev.get("pe", "") == "molten_heal" and ev.get("st", "") == "passive:shear", "the passive event names the heal")
	FxDirector.play(ev)
	await _frames()
	_check(_fx_count() > before, "Molten Edge's heal draws its cue (%d -> %d effects)" % [before, _fx_count()])
	var e = shear.abilities.get("E")
	var hv := FxDirector.describe("healed", shear, shear.global_position, {"ability": e, "source": shear})
	_check(hv.get("st", "") == "shear:E", "a Cutting Torch Dash heal is keyed shear:E (%s)" % hv.get("st", ""))
	before = _fx_count()
	FxDirector.play(hv)
	await _frames()
	_check(_fx_count() > before, "Cutting Torch Dash's heal draws its cue")
	var bv := FxDirector.describe("buffed", shear, shear.global_position, {"ability": e, "source": shear, "effect": "pass_heal"})
	before = _fx_count()
	FxDirector.play(bv)
	await _frames()
	_check(bv.get("st", "") == "shear:E" and _fx_count() > before, "the cue also plays when the heal comes as a buffed event")
	print("\n== Finishing Cut stun cue")
	_check(load("res://audio/sfx/champions/shear_w_stun.wav") is AudioStream, "sound shear_w_stun loads")
	var w = shear.abilities.get("W")
	var sv := FxDirector.describe("stunned", glass, glass.global_position, {"ability": w})
	_check(sv.get("st", "") == "shear:W", "a stun naming only Finishing Cut is keyed shear:W (%s)" % sv.get("st", ""))
	_check("stunned" in FxDirector.KINDS, "stuns are sent to online clients")
	before = _fx_count()
	FxDirector.play(sv)
	await _frames()
	_check(_fx_count() > before, "Finishing Cut's stun draws its cue")
	var other := FxDirector.describe("stunned", glass, glass.global_position, {})
	before = _fx_count()
	FxDirector.play(other)
	await _frames()
	_check(_fx_count() == before, "other stuns keep only the status look")
	print("\n== Breach Surge")
	_check(load("res://audio/sfx/champions/shear_r_breach_surge.wav") is AudioStream, "sound shear_r_breach_surge loads")
	var r = shear.abilities.get("R")
	var bs := FxDirector.describe("buffed", shear, shear.global_position, {"ability": r, "source": shear, "effect": "breach_surge", "stacks": 1})
	_check(bs.get("st", "") == "shear:R" and bs.get("pe", "") == "breach_surge" and int(bs.get("n", 0)) == 1, "the buff event names Breach Surge and its stacks")
	FxDirector.play(bs)
	await _frames()
	var aura = shear.get_node_or_null("BreachSurge")
	_check(aura != null and aura.pip_count() == 1, "one stack shows one ember pip")
	bs["n"] = 3
	FxDirector.play(bs)
	await _frames()
	aura = shear.get_node_or_null("BreachSurge")
	_check(aura != null and aura.pip_count() == 3, "three stacks show three pips")
	await _secs(5.3)
	_check(shear.get_node_or_null("BreachSurge") == null, "the aura runs out after 5 s")
	glass.global_position = Vector3(20, 0, -9)
	glass._last_pos = glass.global_position
