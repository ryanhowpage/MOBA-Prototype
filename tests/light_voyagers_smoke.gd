extends Node
## Headless test for the light and mirror systems that Photon, Albedo and
## Mirage bring. Run from the project folder:
##   godot --headless --path . res://tests/light_voyagers_smoke.tscn
## 1. Mirrors (Photon): Place Mirror keeps at most max_mirrors, mirrors
##    expire, Lightstep teleports to the nearest one and refreshes it.
## 2. Laser (Photon): nothing is hit during the telegraph, then the beam
##    hits enemies on its line, and a mirror on the line splits a branch to
##    an enemy off the line. Each enemy is hit once.
## 3. Mirror Plate (Albedo): an enemy skillshot comes back and hits its
##    caster, not Albedo. White Out blinds, slows and hurts enemies inside.
## 4. Double and Fade (Mirage): a decoy appears, walks the way its source
##    walks, and killing it gives no gold and no kill. Ghosted, a skillshot
##    passes through Mirage.
## 5. Oasis (Mirage): an ally inside can't be seen by enemies outside, but
##    can by an enemy inside; allies inside heal.
## 6. Online: mirrors, beams and domes go to clients of both teams, decoys
##    get their own unit kind, the new statuses ride FLAGS2, and a client
##    builds visual-only copies of each.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const OpenDeck := preload("res://tests/open_deck.gd")

var _failures := 0
var photon
var mirage
var flashpoint
var albedo
var lumen
var coil


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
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


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _champ(team: int, file: String):
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team and u.data.resource_path.ends_with(file):
			return u
	return null


func _place(u, pos: Vector3) -> void:
	if not u.alive:
		u._respawn()
	u.global_position = pos
	u._last_pos = pos
	u.stop()
	u.knocked = false
	u.stun_time = 0.0
	u.slow_time = 0.0
	u.sight_cap_time = 0.0
	u.hp = u.max_hp
	u.shield = 0.0


func _ready_all(c) -> void:
	c.mana = c.max_mana
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0
	for k in c.charges:
		c.charges[k] = c.abilities[k].charges


func _max_level(c) -> void:
	for i in 17:
		c.gain_xp(c.xp_to_next())
	c.skill_points = 20
	for k in c.ability_order:
		while c.order_level_ability(k):
			pass


func _clear_effects() -> void:
	for n in Game.world.get_children():
		if n is Mirror or n is LightBeam or n is VisionDome or n is Decoy or n is Skillshot:
			n.free()


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	var photon_data: ChampionData = load("res://data/photon.tres")
	setup.blue_team = [photon_data, load("res://data/mirage.tres"), load("res://data/flashpoint.tres")]
	setup.red_team = [load("res://data/albedo.tres"), load("res://data/lumen.tres"), load("res://data/coil.tres")]
	Game.picked_champion = photon_data
	Game.picked_team_size = 3
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	setup.blue_team = old_blue
	setup.red_team = old_red
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	OpenDeck.clear()
	await _frames()
	photon = _champ(Game.TEAM_BLUE, "photon.tres")
	mirage = _champ(Game.TEAM_BLUE, "mirage.tres")
	flashpoint = _champ(Game.TEAM_BLUE, "flashpoint.tres")
	albedo = _champ(Game.TEAM_RED, "albedo.tres")
	lumen = _champ(Game.TEAM_RED, "lumen.tres")
	coil = _champ(Game.TEAM_RED, "coil.tres")
	var all := [photon, mirage, flashpoint, albedo, lumen, coil]
	_check(not all.has(null), "Voyagers spawned")
	if all.has(null):
		return
	for c in all:
		_max_level(c)
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	await _frames()
	# Park everyone out of the way, far from towers.
	var spot := 0
	for c in all:
		_place(c, Vector3(-30 + spot * 3, 0, -10))
		spot += 1
	await _mirrors()
	await _laser()
	await _mirror_plate()
	await _white_out()
	await _double()
	await _fade()
	await _oasis()
	await _online()


# ---------------------------------------------------------------- mirrors

func _mirrors() -> void:
	print("\n== Mirrors")
	_clear_effects()
	var me := Vector3(-6, 0, 0)
	_place(photon, me)
	_ready_all(photon)
	var q: AbilityData = photon.abilities["Q"]
	_check(photon.cast("Q", me + Vector3(4, 0, 0)), "Place Mirror casts")
	await _frames()
	_check(Mirror.of(photon).size() == 1, "a mirror stands where Photon aimed")
	for i in q.max_mirrors + 1:
		Mirror.place(photon, me + Vector3(0, 0, 2 + i), 5.0, q.max_mirrors)
	await _frames()
	_check(Mirror.of(photon).size() == q.max_mirrors, "at most %d mirrors at once (oldest goes)" % q.max_mirrors)
	_check(Mirror.of(mirage).is_empty(), "mirrors belong to their Photon")
	_clear_effects()
	await _frames()
	var far := Mirror.place(photon, me + Vector3(0, 0, -10), 5.0, q.max_mirrors)
	await _wait(0.2)
	far.refresh()
	_ready_all(photon)
	_check(photon.cast("E", me + Vector3(0, 0, -10)), "Lightstep casts with a mirror in range")
	await _frames()
	_check(Game.flat_dist(photon.global_position, far.ground()) < 1.0, "Lightstep puts Photon on the mirror (%.1f m away)" % Game.flat_dist(photon.global_position, far.ground()))
	_clear_effects()
	await _frames()
	_ready_all(photon)
	_check(not photon.cast("E", me), "no mirror, no Lightstep")
	var short := Mirror.place(photon, me, 0.3, q.max_mirrors)
	await _wait(0.6)
	_check(not is_instance_valid(short) or not Mirror.of(photon).has(short), "a mirror fades when its time runs out")
	_clear_effects()


# ---------------------------------------------------------------- laser

func _laser() -> void:
	print("\n== Laser")
	_clear_effects()
	await _frames()
	var me := Vector3(-10, 0, 0)
	_place(photon, me)
	_place(albedo, me + Vector3(8, 0, 0))
	_place(coil, me + Vector3(5, 0, 6))
	_place(lumen, me + Vector3(14, 0, 0))
	Mirror.place(photon, me + Vector3(4, 0, 0), 6.0, 2)
	_ready_all(photon)
	var a_hp: float = albedo.hp
	var c_hp: float = coil.hp
	var l_hp: float = lumen.hp
	var r: AbilityData = photon.abilities["R"]
	_check(photon.cast("R", me + Vector3(10, 0, 0)), "Laser casts")
	await _wait(r.delay * 0.5)
	_check(absf(albedo.hp - a_hp) < 0.5, "nothing is hit during the telegraph")
	await _wait(r.delay * 0.5 + 0.4)
	_check(albedo.hp < a_hp - 1.0 and lumen.hp < l_hp - 1.0, "the beam hits every enemy on its line (%d, %d)" % [int(a_hp - albedo.hp), int(l_hp - lumen.hp)])
	_check(coil.hp < c_hp - 1.0, "the mirror splits a branch onto the enemy off the line (%d)" % int(c_hp - coil.hp))
	var expected := AbilityRunner.scaled_damage(photon, r)
	_check(a_hp - albedo.hp < expected * 1.05 + 1.0, "an enemy is hit once even where the beam and a branch cross")
	_clear_effects()


# ---------------------------------------------------------------- Albedo

func _mirror_plate() -> void:
	print("\n== Mirror Plate")
	_clear_effects()
	await _frames()
	var me := Vector3(-6, 0, -6)
	_place(flashpoint, me)
	_place(albedo, me + Vector3(5, 0, 0))
	_ready_all(albedo)
	_ready_all(flashpoint)
	_check(albedo.cast("W", albedo.global_position), "Mirror Plate casts")
	_check(albedo.reflect_time > 0.0, "Albedo is reflecting")
	_check(StatusFx.extra_flags2(albedo) & (1 << 13) != 0, "Reflecting rides the FLAGS2 snapshot bit")
	var a_hp: float = albedo.hp + albedo.shield
	var f_hp: float = flashpoint.hp
	_check(flashpoint.cast("W", albedo.global_position), "an enemy skillshot flies at Albedo")
	await _wait(1.2)
	_check(albedo.hp + albedo.shield >= a_hp - 0.5, "Albedo isn't hurt by it")
	_check(flashpoint.hp < f_hp - 1.0, "it comes back and hits its caster (%d)" % int(f_hp - flashpoint.hp))
	albedo.reflect_time = 0.0
	_clear_effects()


func _white_out() -> void:
	print("\n== White Out")
	_clear_effects()
	await _frames()
	var me := Vector3(-6, 0, 6)
	_place(albedo, me)
	_place(photon, me + Vector3(1.5, 0, 0))
	_place(mirage, me + Vector3(12, 0, 0))
	_ready_all(albedo)
	var hp: float = photon.hp
	var r: AbilityData = albedo.abilities["R"]
	_check(albedo.cast("R", me), "White Out casts")
	await _wait(0.4)
	_check(photon.hp < hp - 1.0, "the dome hurts an enemy inside (%d)" % int(hp - photon.hp))
	_check(photon.sight_cap_time > 0.0, "and blinds them")
	if r.slow_pct > 0.0:
		_check(photon.slow_time > 0.0, "and slows them")
	_check(mirage.sight_cap_time <= 0.0 and mirage.hp >= mirage.max_hp - 0.5, "an enemy outside is untouched")
	_clear_effects()


# ---------------------------------------------------------------- Mirage

func _double() -> void:
	print("\n== Double")
	_clear_effects()
	await _frames()
	var me := Vector3(-18, 0, -5)
	_place(mirage, me)
	_ready_all(mirage)
	_check(mirage.cast("W", mirage.global_position), "Double casts")
	await _frames()
	var decoys: Array = Game.world.get_children().filter(func(n): return n is Decoy)
	_check(decoys.size() == 1, "a decoy appears")
	if decoys.is_empty():
		return
	var d: Decoy = decoys[0]
	_check(d.data == mirage.data and d.team == mirage.team, "it looks like Mirage and is on her team")
	var d0: Vector3 = d.global_position
	mirage.order_move(me + Vector3(5, 0, 0))
	await _wait(0.5)
	_check(Game.flat_dist(d.global_position, d0) > 0.5, "it walks the way Mirage walks (%.1f m)" % Game.flat_dist(d.global_position, d0))
	var gold: int = lumen.gold
	var kills: int = lumen.kills
	var died := [false]
	var on_died := func(u, _k): if u == d: died[0] = true
	Game.unit_died.connect(on_died)
	d.take_damage(d.hp + 5000.0, lumen)
	_check(lumen.gold == gold, "killing the double awards no gold")
	await _frames()
	Game.unit_died.disconnect(on_died)
	_check(not is_instance_valid(d) or not d.alive, "it pops when hit hard enough")
	_check(lumen.kills == kills and not died[0], "killing the double records no kill or death")
	_clear_effects()


func _fade() -> void:
	print("\n== Fade")
	_clear_effects()
	await _frames()
	var me := Vector3(-18, 0, 5)
	_place(mirage, me)
	_place(lumen, me + Vector3(6, 0, 0))
	_ready_all(mirage)
	_ready_all(lumen)
	_check(mirage.cast("E", mirage.global_position), "Fade casts")
	_check(mirage.ghost_time > 0.0 and mirage.haste_time > 0.0, "Mirage is ghosted and faster")
	var hp: float = mirage.hp
	_check(lumen.cast("Q", mirage.global_position), "an enemy skillshot flies at Mirage")
	await _wait(0.8)
	_check(mirage.hp >= hp - 0.5, "it passes through her")
	mirage.ghost_time = 0.0
	_clear_effects()


func _oasis() -> void:
	print("\n== Oasis")
	_clear_effects()
	await _frames()
	var me := Vector3(2, 0, -6)
	_place(mirage, me)
	_place(flashpoint, me + Vector3(4, 0, 0))
	flashpoint.hp = flashpoint.max_hp * 0.5
	_place(albedo, me + Vector3(9, 0, 0))
	_ready_all(mirage)
	var hp: float = flashpoint.hp
	_check(mirage.cast("R", flashpoint.global_position), "Oasis casts")
	await _wait(1.2)
	_check(flashpoint.hp > hp + 1.0, "allies inside heal (%d)" % int(flashpoint.hp - hp))
	_check(not Game.visible_enemies_of(Game.TEAM_RED).has(flashpoint), "an enemy outside can't see the ally inside")
	_place(albedo, flashpoint.global_position + Vector3(1, 0, 0))
	await _wait(0.3)
	_check(Game.visible_enemies_of(Game.TEAM_RED).has(flashpoint), "an enemy inside can")
	_clear_effects()


# ---------------------------------------------------------------- online

func _online() -> void:
	print("\n== Online")
	_clear_effects()
	await _frames()
	var server := DedicatedServer.new()
	var me := Vector3(-6, 0, 0)
	_place(photon, me)
	var m := Mirror.place(photon, me + Vector3(3, 0, 0), 5.0, 2)
	var beam := LightBeam.new()
	beam.caster = photon
	beam.team = photon.team
	beam.ability = photon.abilities["R"]
	beam.start = me
	beam.end = me + Vector3(20, 0, 0)
	beam.width = 1.6
	beam.delay = 5.0
	Game.world.add_child(beam)
	var dome := VisionDome.new()
	dome.caster = albedo
	dome.team = albedo.team
	dome.ability = albedo.abilities["R"]
	dome.radius = 3.0
	dome.duration = 3.0
	dome.blind = true
	Game.world.add_child(dome)
	dome.global_position = me + Vector3(10, 0, 0)
	server._new_effects.append_array([m, beam, dome])
	var fx := server._collect_effects()
	var by_kind := {}
	for e in fx:
		by_kind[e.fx.get("k", "")] = e
	_check(by_kind.has("mirror") and by_kind["mirror"].get("all", false), "a mirror goes to clients of both teams")
	_check(by_kind.has("light_beam") and by_kind["light_beam"].get("all", false) and by_kind["light_beam"].fx.has("x2"), "the laser and its telegraph go to both teams")
	# Domes follow team vision now (fog fix): sent to teams that see any of the dome, not to everyone.
	_check(by_kind.has("dome") and not by_kind["dome"].get("all", false) and by_kind["dome"].fx.get("bl", false), "the dome is sent by team vision, not to everyone")
	_ready_all(mirage)
	_place(mirage, me + Vector3(0, 0, 4))
	mirage.cast("W", mirage.global_position)
	await _frames()
	var decoys: Array = Game.world.get_children().filter(func(n): return n is Decoy)
	var desc := {}
	if not decoys.is_empty():
		decoys[0].set_meta("net_id", 9999)
		desc = server._describe(decoys[0])
	_check(desc.get("kind", "") == "decoy" and str(desc.get("data", "")).ends_with("mirage.tres"), "a decoy is sent as its own unit kind, with the Voyager it copies")
	mirage.ghost_time = 2.0
	mirage.veil_time = 0.0
	photon.mirror_focus_time = 2.0
	_check(StatusFx.extra_flags2(mirage) & (1 << 14) != 0 and StatusFx.extra_flags2(photon) & (1 << 12) != 0, "Ghosted and Focused ride FLAGS2")
	mirage.ghost_time = 0.0
	photon.mirror_focus_time = 0.0

	# A client: builds visual-only copies of what the server sent.
	var cw := Node3D.new()
	Game.world.add_child(cw)
	cw.set_script(ClientWorld)
	cw.set_process(false)
	cw.set_physics_process(false)
	var sent := []
	for e in fx:
		sent.append(e.fx)
	cw._on_effects(sent)
	await _frames()
	var vm: Array = cw.get_children().filter(func(n): return n is Mirror)
	var vb: Array = cw.get_children().filter(func(n): return n is LightBeam)
	var vd: Array = cw.get_children().filter(func(n): return n is VisionDome)
	_check(vm.size() == 1 and vm[0].visual_only, "the client draws the mirror (visual only)")
	_check(vb.size() == 1 and vb[0].visual_only, "the client draws the beam telegraph (visual only)")
	_check(vd.size() == 1 and vd[0].visual_only, "the client draws the dome (visual only)")
	_check(not Mirror.of(photon).has(vm[0]) if not vm.is_empty() else false, "a client's mirror never counts for Photon's real mirrors")
	if not desc.is_empty():
		var pu = cw._make_unit(desc)
		_check(pu is Decoy and pu.puppet and pu.model != null, "the client builds the decoy puppet with Mirage's model")
	cw.free()
	_clear_effects()
	server.free()
