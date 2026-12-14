extends Node
## Headless match fixture for formation, event delivery, windows and legacy triggers.
var failures := 0
var events := []


func _ready() -> void:
	# A script error inside run() would stall the test; fail fast instead.
	get_tree().create_timer(120.0).timeout.connect(func():
		print("FAIL synergy_smoke did not finish (script error above?)")
		get_tree().quit(1))
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1


func run() -> void:
	reparent(get_tree().root)
	AbilityFx.force = true
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var blue := setup.blue_team.duplicate()
	var red := setup.red_team.duplicate()
	setup.blue_team = [load("res://data/astronaut.tres"), load("res://data/rover.tres"), load("res://data/capcom.tres")]
	setup.red_team = [load("res://data/roche.tres"), load("res://data/kessler.tres"), load("res://data/keel.tres")]
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 3
	Game.fx.connect(func(kind, unit, pos, info):
		if kind == "bond":
			events.append(FxDirector.describe(kind, unit, pos, info)))
	get_tree().change_scene_to_file("res://main.tscn")
	# Slow CI runners can take more than a few frames to spawn the teams.
	var names := ["Astronaut", "Q.U.I.N.N.", "Roche", "Kessler"]
	for i in 600:
		await get_tree().process_frame
		if i >= 5 and Game.synergies != null and names.all(func(n): return _voyager(n) != null):
			break
	setup.blue_team = blue
	setup.red_team = red
	var syn: Synergies = Game.synergies
	var missing := names.filter(func(n): return _voyager(n) == null)
	check(syn != null and missing.is_empty(), "match spawns the test Voyagers %s" % [missing])
	if syn == null or not missing.is_empty():
		get_tree().quit(1)
		return
	var astro = _voyager("Astronaut")
	var rover = _voyager("Q.U.I.N.N.")
	var target = _voyager("Roche")
	var kessler = _voyager("Kessler")
	check(syn.find_bond(astro, "wayfinder_crew").members.size() == 3, "three form a squad")
	check(syn.find_bond(astro, "wayfinder_crew").members.all(func(c): return c.bond_badges & Champion.SQUAD_BADGE), "every squad member has its badge")
	check(events.any(func(e): return e.bond == "wayfinder_crew"), "squad announces formation")
	var hud: Hud = get_tree().current_scene._match_hud
	check(hud._bond_banner.text == "Wayfinder Crew!", "HUD receives initial squad formation")
	check(astro._bond_plate_nodes.has("squad"), "squad member has a geometric plate badge")
	var icons := BondBar.ICONS
	for kind in icons.SHAPES:
		var mesh: Mesh = icons.plate_mesh(kind)
		check(mesh.get_surface_count() == 1 and mesh.get_aabb().size.x <= 2.001 and mesh.get_aabb().size.y <= 2.001,
				kind + " icon triangulates within its slot")
	var window := get_tree().root
	window.content_scale_size = Vector2i.ZERO
	window.size = Vector2i(900, 720)
	for i in 4:
		await get_tree().process_frame
	hud._set_help_expanded(true)
	check(hud.get_viewport().get_visible_rect().size == Vector2(900, 720) and hud._help_scroll.visible, "test uses a 900 by 720 HUD with controls expanded")
	Game.bond_callout.emit("fetch", "rescue", "Fetch!", rover, astro)
	check(hud._bond_banner.visible and hud._bond_banner.text == "Fetch!" and hud._bond_timer.wait_time == 1.5, "new callout replaces its predecessor")
	hud._respawn.show()
	hud._place_feed()
	var banner := hud._bond_banner.get_rect()
	var feed := hud._feed.get_rect()
	check(not banner.intersects(hud._help_scroll.get_rect()) and not feed.intersects(hud._help_scroll.get_rect()),
			"narrow HUD keeps announcements clear of expanded controls")
	check(not banner.intersects(hud._respawn.get_rect()) and not feed.intersects(hud._respawn.get_rect()) and feed.end.y <= banner.position.y,
			"respawn, feed and bond callout occupy separate rows")
	hud._bond_timer.timeout.emit()
	check(not hud._bond_banner.visible, "banner hides on timeout")
	check(Synergies.bonds_for([astro.data, rover.data]).all(func(s): return s.trigger != "squad"), "two cannot form squad")
	check(syn.find_bond(target, "same_wrecks").is_empty(), "allied rivals cannot form")
	kessler.team = astro.team
	syn.rebuild()
	check((target.bond_badges & kessler.bond_badges & Champion.RIVAL_BADGE) != 0, "both rivals have their badge")
	check(target._bond_plate_nodes.has("rival") and kessler._bond_plate_nodes.has("rival"), "both rivals have geometric plate icons")
	check(Synergies.bonds_for([target.data], [kessler.data]).any(func(s): return s.bond_id == "same_wrecks"), "draft shows a locked enemy rivalry")
	var decoy := Decoy.spawn(kessler, kessler.team, 1.0)
	check(decoy.bond_badges == kessler.bond_badges and decoy._bar_root.get_children().any(func(n):
		return n is MeshInstance3D and n.mesh == icons.plate_mesh("rival")), "decoy copies the visible rival plate")
	decoy.queue_free()
	var before: int = kessler.gold
	syn.on_takedown(target, kessler, [])
	check(kessler.gold == before + 40 and _last().bond == "same_wrecks", "cross-team rival takedown rewards winner")
	var crossings := []
	syn.rescue_ready.connect(func(b, hurt, rescuer): crossings.append([b.data.bond_id, hurt, rescuer]))
	rover.global_position = astro.global_position
	astro.hp = astro.max_hp
	astro.hp *= 0.25
	astro.hp -= 1
	check(crossings.count(["fetch", astro, rover]) == 1, "one rescue per downward threshold crossing")
	var b: Dictionary = syn.find_bond(astro, "fetch")
	check(b.fires == 1 and is_equal_approx(b.ready_at, Game.match_time + float(b.data.params.cooldown_s)) and not syn.fire(b, rover, astro), "rescue enforces data cooldown")
	for template in ["setup", "callout", "relay", "crew", "echo"]:
		var data = Synergies.load_all().filter(func(s): return s.trigger == template)[0]
		var pair := syn._pair(data, astro, rover, [])
		check(syn.fire(pair, astro, rover, target) and _last().template == template and _last().tgt == target,
				template + " sends both partners and target")
	syn.arm(astro, "Q", "test", 1.0)
	check(syn.consume_armed(astro, "Q", "test") and not syn.consume_armed(astro, "Q", "test"), "armed cast consumes once")
	syn.arm(astro, "Q", "test", 1.0)
	Game.match_time += 1.0
	check(not syn.consume_armed(astro, "Q", "test"), "arm expires at window boundary")
	var legacy := SynergyData.new()
	legacy.trigger = "proximity"
	legacy.stats = {"armor": 2}
	var old := syn._pair(legacy, astro, rover, [])
	syn.bonds.append(old)
	syn._process(0)
	check(old.on, "legacy proximity still activates")
	legacy.trigger = "combo"
	target.mark_cc(astro, 2, true)
	syn.on_ability_hit(rover, target)
	check(old.fires == 1, "legacy combo still fires")
	print("Synergy failures: ", failures)
	get_tree().quit(1 if failures else 0)


func _voyager(display_name: String):
	for c in Game.units:
		if is_instance_valid(c) and c.is_champion and c.data.display_name == display_name:
			return c
	return null


func _last() -> Dictionary:
	return events.back() if not events.is_empty() else {"bond": "", "template": "", "tgt": null}
