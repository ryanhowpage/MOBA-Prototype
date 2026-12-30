extends Node
## Bots use abilities with their own hit code (cones, beams, Spanner Swing...)
## on minion waves, last hits and camps, and only where they would land.
## godot --headless --path . res://tests/bot_farm_kinds_smoke.tscn

const Held := preload("res://tests/held.gd")

## [Voyager, ability, how far the target stands, seconds until it is hit].
const CASES := [
	["albedo", "Q", 4.0, 0.3], ["cinder", "Q", 2.5, 0.3], ["equinox", "Q", 2.5, 0.3],
	["gyre", "Q", 6.0, 0.8], ["null", "E", 2.5, 0.3], ["umbra", "Q", 3.0, 0.3],
	["quasar", "Q", 8.0, 0.8], ["cadence", "Q", 6.0, 0.8], ["geyser", "Q", 6.0, 1.5],
	["tachyon", "W", 8.0, 1.5], ["stowaway", "Q", 1.8, 0.6], ["goobler", "Q", 5.0, 1.5],
	["drogue", "Q", 2.5, 0.3], ["klaxon", "Q", 6.0, 0.3], ["torque", "Q", 2.5, 0.3],
	["hawser", "Q", 3.5, 0.3], ["truss", "Q", 5.0, 2.5], ["perihelion", "W", 2.0, 1.5],
	["lagrange", "Q", 9.0, 2.0], ["payload", "Q", 7.0, 2.0], ["orrery", "W", 4.0, 1.2],
]
const HP := 100000.0

var failures := 0


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	reparent(get_tree().root)
	Game.picked_team_size = 1
	Game.picked_champion = load("res://data/glass.tres")
	get_tree().change_scene_to_file("res://main.tscn")
	for frame in 5:
		await get_tree().process_frame
	# Only this test's own units matter.
	Game.world._wave_timer = INF
	for brain in get_tree().root.find_children("*", "BotAI", true, false):
		brain.set_physics_process(false)
	for u in Game.units.duplicate():
		if is_instance_valid(u) and (u is Minion or u.is_champion):
			u.process_mode = Node.PROCESS_MODE_DISABLED
			u.global_position = Vector3(60, 0, 60)
	for row in CASES:
		if Held.out(row[0]):
			continue
		await _check_farm(row[0], row[1], row[2], row[3])
	for row in [["perihelion", "Q", true], ["rivet", "W", true], ["redshift", "Q", true],
			["breach", "Q", false], ["parsec", "Q", false], ["ballast", "Q", false], ["summit", "E", false]]:
		await _check_camp_dash(row[0], row[1], row[2])
	await _check_clutch()
	print("Bot farm kinds: %d failure(s)" % failures)
	get_tree().quit(1 if failures else 0)


func _spawn(id: String, team: int, at: Vector3) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/%s.tres" % id), team)
	Game.world.add_child(c)
	c.global_position = at
	return c


func _check_farm(id: String, key: String, dist: float, wait: float) -> void:
	var c := _spawn(id, Game.TEAM_BLUE, Vector3.ZERO)
	c.level = 6
	c.skill_points = 6
	c.order_level_ability(key)
	c.max_mana = 5000.0
	c.mana = c.max_mana
	var minion := Minion.new()
	minion.configure("melee", Game.TEAM_RED)
	var monster := Monster.new()
	monster.configure(load("res://data/map/minor_camp.tres"), false)
	for u in [minion, monster]:
		Game.world.add_child(u)
		u.process_mode = Node.PROCESS_MODE_DISABLED
		u.max_hp = HP
		u.hp = HP
		u.global_position = Vector3(60, 0, 0)
	# Truss's turrets only shoot a monster that is fighting his team.
	monster.attack_target = c
	if id == "orrery":
		PlanetOrbiter.grant(c, c, 1, 20.0)
	# A pet or planets need a moment to take their places.
	for frame in 10:
		await get_tree().physics_frame
	for lane_case in [true, false]:
		var target: Unit = minion if lane_case else monster
		target.hp = HP
		var label := "%s's %s on a %s" % [c.data.display_name, c.abilities[key].display_name, "minion" if lane_case else "monster"]
		var brain: BotAI = BotAI.new() if lane_case else JungleAI.new()
		brain.champ = c
		c.cooldowns[key] = 0.0
		target.global_position = Vector3(25, 0, 0)
		await get_tree().physics_frame
		var cast: bool = brain._cast_on_wave(target) if lane_case else (brain as JungleAI)._cast_on_monster(target)
		check(not cast, label + ": saved when out of reach")
		target.global_position = Vector3(dist, 0, 0)
		# Long enough for the team to see it.
		await get_tree().create_timer(0.5).timeout
		# It may have walked at the target meanwhile: cast from where the case says.
		c.stop()
		c.global_position = Vector3.ZERO
		cast = brain._cast_on_wave(target) if lane_case else (brain as JungleAI)._cast_on_monster(target)
		check(cast, label + ": used in reach")
		c.attack_target = null
		await get_tree().create_timer(wait).timeout
		check(target.hp < HP, label + ": hits")
		target.global_position = Vector3(60, 0, 0)
		brain.free()
		for build in TrussBuild.of(c):
			build.free()
	minion.free()
	monster.free()
	c.free()


## Short dashes without a stun go to camps; the ones ganks open with do not.
func _check_camp_dash(id: String, key: String, used: bool) -> void:
	var c := _spawn(id, Game.TEAM_BLUE, Vector3.ZERO)
	c.level = 6
	c.skill_points = 6
	c.order_level_ability(key)
	c.mana = c.max_mana
	var monster := Monster.new()
	monster.configure(load("res://data/map/minor_camp.tres"), false)
	Game.world.add_child(monster)
	monster.process_mode = Node.PROCESS_MODE_DISABLED
	# Along the lane: beside it, The Spire's cover would hide the enemy.
	var lane: Vector3 = Vector3(7.0, 0, -9.6).normalized()
	monster.global_position = lane * 3.0
	var brain := JungleAI.new()
	brain.champ = c
	var foe := _spawn("glass", Game.TEAM_RED, lane * 10.0)
	foe.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().create_timer(0.3).timeout
	var label := "%s's %s on a camp" % [c.data.display_name, c.abilities[key].display_name]
	check(Game.can_see(c.team, foe) and c.can_cast(key) and not brain._cast_on_monster(monster), label + ": saved with an enemy Voyager near")
	foe.free()
	check(brain._cast_on_monster(monster) == used, label + (": used" if used else ": saved for ganks"))
	brain.free()
	monster.free()
	c.free()


func _check_clutch() -> void:
	if Held.out("torque"):
		return
	var c := _spawn("torque", Game.TEAM_BLUE, Vector3.ZERO)
	c.level = 6
	c.skill_points = 6
	c.order_level_ability("W")
	var foe := _spawn("glass", Game.TEAM_RED, Vector3(9, 0, 0))
	foe.process_mode = Node.PROCESS_MODE_DISABLED
	var brain := BotAI.new()
	brain.champ = c
	brain.enemy = foe
	for case in [[9.0, false, "saved for a Voyager too far to catch"], [2.0, false, "saved for a Voyager already in reach"], [5.0, true, "used to close a short gap"]]:
		foe.global_position = Vector3(case[0], 0, 0)
		await get_tree().physics_frame
		c.cooldowns.W = 0.0
		check(brain._try_abilities(1.0) == case[1], "Clutch: " + case[2])
	c.clutch_time = 0.0
	c.cc_immune_time = 0.0
	c.cooldowns.W = 0.0
	foe.global_position = Vector3(9, 0, 0)
	c.apply_slow(0.4, 2.0)
	check(c.is_slowed() and brain._try_abilities(1.0), "Clutch: shakes off a slow at any distance")
	brain.free()
	foe.free()
	c.free()
