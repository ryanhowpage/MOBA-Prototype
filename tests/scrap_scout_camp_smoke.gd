extends Node
## Headless test for the Scrap scouts jungle camp. Run from the project folder:
##   godot --headless --path . res://tests/scrap_scout_camp_smoke.tscn
## Checks the camp data (data/map/scrap_scouts_camp.tres), that its model
## builds with every part its animation poses, that a camp spawns its two
## scouts with the right stats and rewards, that a hurt scout scatters once
## (away from its attacker, inside its leash) and that the minimap knows the
## camp's kind. Prints PASS/FAIL lines; exits 1 on any failure.

const CAMP := "res://data/map/scrap_scouts_camp.tres"

var _failures := 0
var _scatters := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_check_data()
	_check_model()
	await _check_camp()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _check_data() -> void:
	print("\n== Camp data")
	var d: CampData = load(CAMP)
	_check(d != null, "scrap_scouts_camp.tres loads as CampData")
	if d == null:
		return
	_check(d.model_id == "scrap_scout", "model id is scrap_scout")
	_check(d.display_name == "Scrap scouts", "display name is Scrap scouts")
	_check(d.count == 2 and d.lead_scale > 1.0, "two scouts, the first one bigger")
	_check(d.respawn_seconds < 120.0, "respawns faster than a minor camp")
	_check(d.gold > 0 and d.xp > 0.0, "pays gold and XP")
	_check(d.move_speed > 3.4, "scouts are faster than other minor monsters")
	var brain = MonsterBrains.make("scrap_scout")
	_check(brain is ScrapScoutBrain, "scouts get the scatter brain")
	_check(MonsterBrains.make("minor_a") == null, "other camps get no brain")


func _check_model() -> void:
	print("\n== Model")
	for lead in [false, true]:
		var m := NpcModels.jungle("scrap_scout", lead)
		var label := "lead" if lead else "scout"
		_check(m.get_node_or_null("Body") != null, "%s model has a Body" % label)
		var parts: Dictionary = m.parts if "parts" in m else {}
		var missing := []
		for key in ["body", "head", "neck", "claw", "leg_l", "leg_r", "shin_l", "shin_r", "satchel", "eye", "dish"]:
			if not parts.has(key) or not is_instance_valid(parts[key]):
				missing.append(key)
		_check(missing.is_empty(), "%s model registers every posed part %s" % [label, str(missing)])
		_check(m.get_node_or_null("MonsterAnim") is ScrapScoutAnim, "%s model carries its own animation" % label)
		m.free()
	# The plain shardback is still the fallback for unknown ids.
	var other := NpcModels.jungle("minor_a")
	_check(not (other.get_node_or_null("MonsterAnim") is ScrapScoutAnim), "other monsters don't get the scout animation")
	other.free()


func _check_camp() -> void:
	print("\n== Camp in a match")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var beepis: ChampionData = load("res://data/beepis.tres")
	var flashpoint: ChampionData = load("res://data/flashpoint.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	setup.blue_team = [beepis]
	setup.red_team = [flashpoint]
	Game.picked_champion = beepis
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.queue_free()
	await _frames()
	Game.fx.connect(_on_fx)

	var d: CampData = load(CAMP)
	var camp := JungleCamp.new()
	camp.setup(d, false)
	Game.world.add_child(camp)
	camp.global_position = Vector3(-58, 0, -4)
	# Let the camp spawn on its own clock, so its respawn timer is set as in a match.
	camp._timer = 0.0
	await _frames(3)
	_check(camp.monsters.size() == 2, "camp spawns 2 scouts")
	_check(CampIcons.id_of(camp) == "scrap_scout", "minimap reads the camp as Scrap scouts")
	if camp.monsters.size() < 2:
		return
	var lead: Monster = camp.monsters[0]
	var scout: Monster = camp.monsters[1]
	_check(lead.unit_name == "Scrap scouts" and lead.is_monster and lead.team == Game.TEAM_NEUTRAL, "scouts are neutral monsters")
	_check(is_equal_approx(lead.max_hp, d.max_hp * d.lead_scale) and is_equal_approx(scout.max_hp, d.max_hp), "lead has lead_scale health")
	_check(lead.gold_value > scout.gold_value and scout.gold_value == d.gold, "lead pays more gold")

	# Scatter, straight through the brain (works whether or not Monster wires it yet).
	var champ = null
	for u in Game.units:
		if u is Champion and u.team == Game.TEAM_BLUE:
			champ = u
	_check(champ != null, "a Voyager to hit the scouts")
	if champ == null:
		return
	champ.global_position = scout.global_position + Vector3(-2.0, 0, 0)
	var brain := ScrapScoutBrain.new()
	scout.hp = scout.max_hp * 0.8
	brain.damaged(scout, 10.0, champ)
	_check(not scout.knocked and not brain.scattered, "a healthy scout doesn't scatter")
	scout.hp = scout.max_hp * 0.3
	var before := scout.global_position
	var fx_before := _scatters
	brain.damaged(scout, 10.0, champ)
	_check(scout.knocked and brain.scattered, "a scout below 40% health scatters")
	_check(_scatters == fx_before + 1, "scatter plays the scout_scatter effect")
	await get_tree().create_timer(0.6).timeout
	var moved := scout.global_position - before
	_check(moved.x > 1.0, "it darts away from its attacker (moved %.2f m)" % moved.x)
	_check(Game.flat_dist(scout.global_position, scout.home) <= scout.leash_radius, "and stays inside its leash")
	brain.damaged(scout, 10.0, champ)
	_check(not scout.knocked, "only once per life")
	# If Monster wires brains, a real hit should scatter the lead too.
	if "brain" in lead:
		lead.hp = lead.max_hp * 0.35
		lead.take_damage(5.0, champ)
		_check(lead.knocked, "a real hit on a hurt scout scatters it through Monster")
	_check_online(lead)
	# Kill both and check the camp clears and pays.
	var gold_before: int = champ.gold
	for m in camp.monsters:
		m.take_damage(99999.0, champ, Unit.DMG_TRUE)
	await _frames(3)
	_check(not camp.is_alive(), "camp clears")
	_check(champ.gold > gold_before, "killer gets gold")
	_check(camp.time_to_spawn() > d.respawn_seconds - 2.0 and camp.time_to_spawn() <= d.respawn_seconds, "camp waits its respawn time (%.1f s)" % camp.time_to_spawn())


## Online: clients get the scout model, its scatter and its death.
func _check_online(lead: Monster) -> void:
	print("\n== Online")
	_check("scout_scatter" in FxDirector.NET_KINDS, "scout_scatter is sent to clients")
	var server := DedicatedServer.new()
	lead.set_meta("net_id", 4343)
	var snap: Dictionary = server._describe(lead)
	_check(snap.get("kind") == "monster" and snap.get("model") == "scrap_scout" and snap.get("lead") == true, "the snapshot sends the scout model and lead flag")
	server.free()
	var cw := preload("res://tests/client_world_fixture.gd").new()
	add_child(cw)
	var p = cw._make_unit({"kind": "monster", "team": Game.TEAM_NEUTRAL, "radius": lead.radius, "max_hp": lead.max_hp,
		"name": "Scrap scouts", "model": "scrap_scout", "lead": true, "x": 0.0, "z": 0.0, "id": 1})
	_check(p is Monster and p.model_id() == "scrap_scout" and p.is_lead(), "a client puppet takes the Scrap scout model")
	if p is Node:
		p.free()
	cw.free()
	var world: Node = Game.world
	var before := world.get_child_count()
	FxDirector._monster_died({"e": "monster_died", "unit": null, "x": 1.0, "z": 2.0, "mid": "scrap_scout", "ld": false, "r": 0.45})
	var wreck = world.get_child(world.get_child_count() - 1) if world.get_child_count() > before else null
	_check(wreck != null and wreck.get_node_or_null("MonsterAnim") is ScrapScoutAnim, "an online death draws a collapsing scout where it fell")


func _on_fx(kind: String, _unit, _pos, _info) -> void:
	if kind == "scout_scatter":
		_scatters += 1
