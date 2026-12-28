extends Node
## Headless test for fog of war leaks found in the 2026-12-02 sweep. Run:
##   godot --headless --path . res://tests/fog_leaks_smoke.tscn
## On a Relay Prime match it hides a red Voyager in fog and checks:
## 1. Combat text: no number over a hidden enemy you hit; one once it's seen.
## 2. AbilityFx.viewer_sees follows the fog (Event Horizon and the following
##    effects use it), and a planet on a hidden enemy is hidden.
## 3. A lent Orbit Belt draws its shards in the world, with the ally it
##    circles, not under Oort.
## 4. Audio: an enemy area spell landing in fog makes no sound; in sight it does.
## 5. Camp icons: an enemy clearing a camp in fog doesn't empty blue's icon;
##    seeing the empty camp does.
## 6. Online: a homing hop (Long Haul) fired from fog reaches the target's
##    team once the target is seen, not only if the cast spot was seen.
## 7. An echo's warning (Tachyon) hides while the enemy it follows is in fog.
## 8. Strafe's burning round and electric arc are not drawn in fog, and appear
##    as the shot flies into sight, built only then.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _heard: Array = []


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


func _red_champ():
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == Game.TEAM_RED:
			return u
	return null


func _clear(ct: CombatText) -> void:
	for p in ct._popups.duplicate():
		ct._drop(p)


## An online client, whose server sends only the monsters its team can see: a
## camp counts down once the server says its last monster died, and not when a
## monster only leaves their sight or a neighbor's is pulled over (review of PR
## 1197). The same for someone watching every team.
func _client_camp() -> void:
	var data: CampData = Game.map_info["layout"].minor_camp
	var major: CampData = Game.map_info["layout"].major_camp
	var koi: CampData = Game.map_info["layout"].koi_camp
	var camps: Array = Game.map_info["camps"]
	var was: float = Game.match_time
	for team in [Game.TEAM_BLUE, -1]:
		var who := "a player" if team >= 0 else "a spectator"
		var spot: Vector3 = Game.player.global_position + Vector3(0, 0, 2)  # Down the open path.
		var c := _online_camp(data, spot)
		var next := _online_camp(major, spot + Vector3(9.6, 0, 9.6))  # As close as Relay Prime's are.
		Game.map_info["camps"] = [c, next]
		Game.match_time = data.first_spawn_seconds - 5.0
		c.shown_up(team)
		_check(is_equal_approx(c.back_in(team), 5.0), "%s sees the first spawn coming" % who)
		Game.match_time = data.first_spawn_seconds + 20.0
		var m := _online_monster(data, c.global_position)
		_check(c.shown_up(team) and c.back_in(team) < 0.0, "%s sees the camp up" % who)
		m.global_position = c.global_position + Vector3(9.5, 0, 0)
		_check(c.shown_up(team) and c.back_in(team) < 0.0, "%s sees a pulled camp as up" % who)
		m.free()
		c.shown_up(team)
		_check(c.back_in(team) < 0.0, "%s gets no countdown when it only leaves their sight" % who)

		# Two monsters: the camp is clear once the server has said both died.
		m = _online_monster(data, c.global_position)
		var mate := _online_monster(data, c.global_position + Vector3(1.5, 0, 0))
		c.shown_up(team)
		_told_dead(data, m)
		_check(c.shown_up(team) and c.back_in(team) < 0.0, "%s sees it up while one is left" % who)
		_told_dead(data, mate)
		_check(not c.shown_up(team) and is_equal_approx(c.back_in(team), data.respawn_seconds), "%s who sees it cleared gets a countdown" % who)
		m.free()
		mate.free()

		# The next camp's monster, pulled right onto this one's spot.
		Game.match_time += 30.0
		var big := _online_monster(major, next.global_position)
		next.shown_up(team)
		big.global_position = c.global_position
		_check(not c.shown_up(team) and is_equal_approx(c.back_in(team), data.respawn_seconds - 30.0), "%s keeps it while a neighbor is pulled over" % who)
		_check(next.shown_up(team), "and the neighbor still reads as up")
		_told_dead(major, big)
		_check(is_equal_approx(c.back_in(team), data.respawn_seconds - 30.0), "and when the neighbor dies there")
		_check(is_equal_approx(next.back_in(team), major.respawn_seconds), "which starts the neighbor's own countdown")
		big.free()

		m = _online_monster(data, c.global_position)
		_check(c.shown_up(team) and c.back_in(team) < 0.0, "a countdown stops if the camp turns out to be up")
		_told_dead(data, m, Vector3.ZERO, true)
		_check(is_equal_approx(c.back_in(team), data.respawn_seconds), "a queued puppet no longer counts as live")
		m.free()
		m = _online_monster(data, c.global_position)
		_check(c.shown_up(team), "a replacement monster clears the queued puppet countdown")
		m.free()
		# The puppet can be gone before the server's word arrives.
		_told_dead(data, null, c.global_position)
		_check(is_equal_approx(c.back_in(team), data.respawn_seconds), "a death counts without its puppet too")
		c.free()
		next.free()

		var k := _online_camp(koi, spot)
		Game.map_info["camps"] = [k]
		var fish := _online_monster(koi, k.global_position)
		k.shown_up(team)
		fish.global_position += Vector3(12, 0, 0)
		_check(k.shown_up(team), "%s sees a Prism Koi that darted 12 m as up" % who)
		fish.free()
		k.shown_up(team)
		_check(k.back_in(team) < 0.0, "and gets no countdown once it is out of sight")
		k.free()
	Game.map_info["camps"] = camps
	Game.match_time = was


## A camp as an online client has it: no data, the server owns the monsters.
func _online_camp(d: CampData, at: Vector3) -> JungleCamp:
	var c := PrismKoiCamp.new() if d.model_id == "prism_koi" else JungleCamp.new()
	c.setup(d, false)
	c.data = null
	Game.world.add_child(c)
	c.global_position = at
	return c


func _online_monster(d: CampData, at: Vector3) -> Monster:
	var m := Monster.new()
	m.configure(d, true)
	Game.world.add_child(m)
	m.global_position = at
	return m


## The server's "monster_died" for `m` (null: its puppet is already gone), sent
## through the same packing and ClientWorld code as in a match.
func _told_dead(d: CampData, m, at := Vector3.ZERO, gone_first := false) -> void:
	var p: Vector3 = m.global_position if m != null else at
	var ev := FxDirector.describe("monster_died", m, p, {"model": d.model_id, "lead": true, "radius": d.radius})
	var client := ClientWorld.new()
	client.net = DedicatedServer.new()
	client.net.my_team = Game.TEAM_BLUE
	if m != null:
		client._units[77] = m
	if gone_first:
		client._on_gone(PackedInt32Array([77]))
	client._on_effects([FxDirector.encode(ev, func(u) -> int: return 77 if u != null and u == m else 0)])
	client._units.clear()
	client.net.free()
	client.free()


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	AbilityFx.force = true
	var old_numbers: bool = Display.damage_numbers
	Display.damage_numbers = true
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for b in get_tree().root.find_children("*", "BotAI", true, false):
		b.queue_free()
	for b in get_tree().root.find_children("*", "JungleAI", true, false):
		b.queue_free()
	await _frames()
	_check(Game.vision is Vision and Game.player != null, "a Relay Prime match with fog of war")
	var me: Champion = Game.player
	var foe = _red_champ()
	if foe == null:
		_check(false, "there is a red Voyager")
		return
	# Everyone else out of the way, far from both spots.
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u != me and u != foe:
			_put(u, Vector3(-200, 0, -200) if u.team == Game.TEAM_BLUE else Vector3(200, 0, 200))
	me.max_hp = 100000.0
	me.hp = me.max_hp
	foe.max_hp = 100000.0
	foe.hp = foe.max_hp
	var near := Vector3(0, 0, 30)
	var hidden := Vector3(0, 0, 30) + Vector3(me.sight_radius + 25.0, 0, 0)
	_put(me, near)
	_put(foe, hidden)
	Game.vision.rebuild()
	await _frames(3)
	Game.vision.rebuild()
	_check(not Game.can_see(Game.TEAM_BLUE, foe), "the red Voyager is hidden in fog")
	var flying := Node3D.new()
	Game.world.add_child(flying)
	flying.global_position = hidden
	StrafeGuns.dress(flying, flying, foe)
	var round: Node3D = flying.get_child(0)
	round.gun = "both"
	await _frames(3)
	_check(not round.visible and round.get_child_count() == 0, "Strafe's shot is not drawn in fog")
	flying.global_position = near
	await _frames(3)
	_check(round.visible and round.get_child_count() > 0, "Strafe's shot is drawn once it is in sight")
	_check(round._from.distance_to(near) < 3.0, "the Left gun's arc does not point back into the fog")
	flying.queue_free()
	var decoy := Decoy.spawn(foe, foe.team, 3.0, near - hidden + Vector3.RIGHT, false)
	Game.vision.rebuild()
	var bot := BotAI.new()
	bot.champ = me
	_check(bot._pick_enemy() == decoy, "a visible decoy attracts bot focus while the real Voyager is hidden")
	bot.free()
	decoy.free()
	Game.vision.rebuild()

	print("\n== Combat text")
	var ct: CombatText = Game.world.get_node_or_null("CombatText")
	_check(ct != null, "combat text is in the match world")
	if ct != null:
		_clear(ct)
		foe.take_damage(100.0, me, Unit.DMG_ENERGY)
		_check(ct._popups.size() == 0, "a hit on an enemy in fog draws no number (%d)" % ct._popups.size())
		_check(not CombatText.relevant(CombatText.KIND_DAMAGE, foe, me, me), "the rule the server uses says no too")
		foe.heal(50.0, foe)
		_check(ct._popups.size() == 0, "nor does its own heal")
		me.take_damage(40.0, foe, Unit.DMG_ENERGY)
		_check(ct._popups.size() == 1, "damage you take from it still shows (it's on you)")
		_clear(ct)

	print("\n== Effects that follow a unit")
	_check(not AbilityFx.viewer_sees(foe), "viewer_sees says no for the hidden enemy")
	_check(AbilityFx.viewer_sees(me), "and yes for yourself")
	var planets := PlanetOrbiter.grant(foe, foe, 1, 5.0)
	await _frames(2)
	var planet: PlanetOrbiter = planets[0] if not planets.is_empty() else null
	_check(planet != null and not planet.visible, "a planet on the hidden enemy is hidden")

	_put(foe, near + Vector3(0, 0, 2))  # Along the open path beside the jungle block.
	Game.vision.rebuild()
	await _frames(3)
	_check(Game.can_see(Game.TEAM_BLUE, foe) and AbilityFx.viewer_sees(foe), "brought into sight, the enemy is seen")
	_check(planet != null and is_instance_valid(planet) and planet.visible, "and its planet shows")
	if ct != null:
		_clear(ct)
		foe.take_damage(100.0, me, Unit.DMG_ENERGY)
		_check(ct._popups.size() == 1, "your hit on it now draws a number")
		_clear(ct)
	if planet != null and is_instance_valid(planet):
		planet.queue_free()

	print("\n== Orbit Belt")
	var oort_data: ChampionData = load("res://data/oort.tres") if ResourceLoader.exists("res://data/oort.tres") else null
	if oort_data == null:
		_check(false, "Oort's data exists")
	else:
		var oort := Champion.new()
		oort.apply_data(oort_data, Game.TEAM_RED)
		Game.world.add_child(oort)
		_put(oort, hidden + Vector3(0, 0, 4))
		await _frames(3)
		var belt: OrbitBelt = oort.belt
		_check(belt != null and belt._root != null and belt._root.get_parent() == Game.world, "the belt's shards are drawn in the world, not under Oort")
		if belt != null and belt._root != null:
			Game.vision.rebuild()
			await _frames(2)
			_check(not belt._root.visible, "Oort in fog: its belt is hidden")
			belt.lend(foe, 3.0)
			await _frames(2)
			_check(belt._root.visible, "lent to a red ally blue can see, it shows though Oort is in fog")
			_put(foe, hidden)
			Game.vision.rebuild()
			await _frames(3)
			_check(not belt._root.visible, "and hides when that ally goes into fog")
			var shards := belt._root
			oort.queue_free()
			await _frames(2)
			_check(not is_instance_valid(shards), "the shards go when Oort does")

	print("\n== Area spell landing sound")
	_put(foe, hidden)
	Game.vision.rebuild()
	await _frames(2)
	Audio.enabled = true
	Audio.played.connect(func(s: String) -> void: _heard.append(s))
	_heard.clear()
	Audio._on_unit_died(foe, null)
	var death_sound := Audio.champion_sound(foe, "death")
	_check(not _heard.has(death_sound if death_sound != "" else "champion_death") and not _heard.has("champion_death") \
		and not _heard.any(func(x): return String(x).begins_with("moments/death_")), "unseen death omits its spatial sound")
	_heard.clear()
	Game.emit_fx("area_land", foe, hidden, {})
	_check(not _heard.has("area_land"), "an enemy area spell landing in fog is silent %s" % [_heard])
	_heard.clear()
	Game.emit_fx("area_land", foe, near + Vector3(0, 0, 2), {})  # down the open path (a loop block sits 2 m east)
	_check(_heard.has("area_land"), "one landing in sight is heard %s" % [_heard])

	print("\n== Camp icons")
	var camp: JungleCamp = null
	for c in Game.map_info.get("camps", []):
		if is_instance_valid(c) and c is JungleCamp and c.data != null \
				and not Game.vision.point_seen(Game.TEAM_BLUE, Vector2(c.global_position.x, c.global_position.z)):
			camp = c
			break
	_check(camp != null, "found a camp in blue's fog")
	if camp != null:
		Game.match_time = maxf(Game.match_time, camp.data.first_spawn_seconds + 1.0)
		camp._spawn()
		camp._timer = camp.data.respawn_seconds
		await _frames(2)
		_check(camp.is_alive() and camp.shown_up(Game.TEAM_BLUE), "the camp is up and blue's icon is full")
		for m in camp.monsters.duplicate():
			if is_instance_valid(m) and m.alive:
				m.take_damage(999999.0, foe, Unit.DMG_TRUE)
		await _frames(2)
		_check(not camp.is_alive(), "red cleared it in fog")
		_check(camp.shown_up(Game.TEAM_BLUE), "blue's icon stays full: blue didn't see it")
		_check(not camp.shown_up(Game.TEAM_RED), "red's icon empties: red cleared it")
		_check(camp.back_in(Game.TEAM_RED) > camp.data.respawn_seconds - 2.0, "red's minimap counts down to its return (%.1f s)" % camp.back_in(Game.TEAM_RED))
		_check(camp.back_in(Game.TEAM_BLUE) < 0.0, "blue's shows no countdown")
		_put(me, camp.global_position + Vector3(2, 0, 0))
		Game.vision.rebuild()
		await _frames(2)
		_check(not camp.shown_up(Game.TEAM_BLUE), "once blue sees the empty camp, its icon empties")
		_put(me, near)
		Game.vision.rebuild()
		await _frames(2)
		_check(not camp.shown_up(Game.TEAM_BLUE), "and stays empty after blue walks away")
		_check(camp.back_in(Game.TEAM_BLUE) < 0.0, "blue saw it empty but not when it fell: still no countdown")
		# Blue knows the respawn time and stays in fog past it: its icon
		# refills; red clearing the new spawn in fog must not empty it again.
		camp.known_spawn_at[Game.TEAM_BLUE] = Game.match_time + 1.0
		Game.match_time += 2.0
		camp._spawn()
		await _frames(2)
		_check(camp.shown_up(Game.TEAM_BLUE), "blue's icon refills at the respawn it knows about")
		for m in camp.monsters.duplicate():
			if is_instance_valid(m) and m.alive:
				m.take_damage(999999.0, foe, Unit.DMG_TRUE)
		await _frames(2)
		_check(not camp.is_alive() and camp.shown_up(Game.TEAM_BLUE),
			"red clearing the respawned camp in fog doesn't empty blue's icon")
		_check(camp.back_in(Game.TEAM_BLUE) < 0.0, "or start a countdown")
		_client_camp()

	print("\n== Online: a homing hop fired from fog")
	_put(me, near)
	_put(foe, hidden)
	Game.vision.rebuild()
	await _frames(2)
	var srv := DedicatedServer.new()
	add_child(srv)
	srv.is_server = true
	me.set_meta("net_id", 901)
	foe.set_meta("net_id", 902)
	var hop := SignalHop.new()
	hop.source = foe
	hop.target = me
	hop.team = foe.team
	hop.speed = 0.01
	Game.world.add_child(hop)
	hop.global_position = hidden + Vector3(0, 1, 0)
	srv._new_effects.append(hop)
	await _frames(1)
	var fxs := srv._collect_effects()
	var blue_got := srv._effects_for(7, Game.TEAM_BLUE, fxs).filter(func(x): return x.get("k") == "hop")
	var red_got := srv._effects_for(8, Game.TEAM_RED, fxs).filter(func(x): return x.get("k") == "hop")
	_check(blue_got.size() == 1, "the target's team is told about the hop though it was fired from fog (%d)" % blue_got.size())
	_check(red_got.size() == 1, "the shooter's team is told too")
	var again := srv._effects_for(7, Game.TEAM_BLUE, srv._collect_effects()).filter(func(x): return x.get("k") == "hop")
	_check(again.is_empty(), "and each player only once")
	hop.queue_free()
	srv.queue_free()

	# 7. An echo follows its target into the fog; its warning may not.
	var strike := DelayedStrike.new()
	strike.fx_style = "tachyon:Q"
	strike.visual_only = true
	strike.setup_unit(me, foe, 0.0, 0, 30.0)
	Game.world.add_child(strike)
	for spot: Array in [[near + Vector3(0, 0, 2), true], [hidden, false], [near + Vector3(0, 0, 2), true]]:
		_put(foe, spot[0])
		Game.vision.rebuild()
		await _frames(3)
		var warning := strike.get_children().filter(func(n): return n is BeamFx.DelayDraw)
		_check(warning.size() == 1 and warning[0].visible == spot[1], "an echo's warning %s" % ("shows on an enemy in sight" if spot[1] else "hides with an enemy in fog"))
	strike.queue_free()

	Display.damage_numbers = old_numbers
	AbilityFx.force = false
