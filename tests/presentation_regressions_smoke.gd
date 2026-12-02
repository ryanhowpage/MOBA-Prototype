extends Node3D

var failures := 0

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func spawn(id: String, team: int) -> Champion:
	var c := Champion.new()
	c.apply_data(load("res://data/" + id + ".tres"), team)
	add_child(c)
	return c

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var strafe := spawn("strafe", 0)
	var mirage := spawn("mirage", 1)
	var decoy := Decoy.new()
	decoy.maker = mirage
	decoy.team = mirage.team
	var victim := spawn("glass", 0)
	victim.die(decoy)
	check(mirage.kills == 1, "Mirage receives the decoy kill")
	decoy.free()
	var dome := ShelterDome.new()
	dome.configure(1, 4, 500, 5)
	add_child(dome)
	strafe.strafe_gun = "R"
	strafe._release_attack(dome)
	var projectiles := get_children().filter(func(n): return n is Projectile)
	check(not projectiles.is_empty() and projectiles.back().strafe_gun == "", "dome shot carries no gun proc")
	var hud := Hud.new()
	hud.champ = strafe
	strafe.relic = RelicData.new()
	strafe.relic.active = true
	strafe.relic_tier = 1
	check(hud._relic_text().contains(hud._k("relic_active") + ": ready"), "relic HUD shows bound key")
	hud.free()
	var zerus: ChampionData = load("res://data/zerus.tres")
	var card := ChampionHoverCard.new()
	card._data = zerus
	var browser := ChampionBrowser.new()
	browser._champions = [zerus]
	check(browser._entries().has(zerus.abilities[0].form_variant) and card._entries().has(zerus.abilities[0].form_variant), "both views list Wick")
	card.free()
	browser.free()
	var vision := ClientVision.new()
	Game.vision = vision
	Game.player = null
	Game.spectating = true
	Game.spectate_team = 1
	strafe.set_meta("net_seen", false)
	check(AbilityFx.is_hostile(0) and not AbilityFx.is_hostile(1), "spectator zone hostility follows team")
	check(not Audio._heard(strafe), "team spectator cannot hear unseen enemies")
	var last := LastSeen.new()
	add_child(last)
	LastSeen.ghosts.append({"unit": strafe})
	Game.spectate_team = -1
	last._process(0)
	check(LastSeen.ghosts.is_empty(), "all-team spectator has no ghosts")
	LastSeen.ghosts.clear()
	Game.vision = null
	vision.free()
	for pair in [["epoch", 3], ["strafe", 0], ["strafe", 1], ["strafe", 2], ["strafe", 3], ["shear", 1], ["shear", 3]]:
		var data: ChampionData = load("res://data/" + pair[0] + ".tres")
		var a: AbilityData = data.abilities[pair[1]]
		var preview := AbilityRangePreview.new()
		preview.setup(strafe, a)
		add_child(preview)
		if a.kind in ["midnight", "slide_step", "pin_down", "ram"]:
			check(preview._shape.get_child_count() > 0, a.display_name + " shows its area")
		else:
			check(preview.get_child_count() == 0, a.display_name + " omits unrelated range")
		preview.free()
	AbilityFx.force = true
	AbilityFx.cast({"unit": strafe, "ak": "slide_step", "st": "strafe:Q"})
	check(get_children().any(func(n): return n is AbilityFx.Follow and n.until_not_dashing), "Slide Step draws a dash trail")
	AbilityFx.force = false
	var world := ClientWorld.new()
	world.net = DedicatedServer.new()
	world.net.replaying = true
	world._clock = 4
	world._push_sample(1, 4, Vector3.ZERO)
	world._push_sample(1, 8, Vector3.RIGHT * 4)
	check(world._sample_at(1, 6).is_equal_approx(Vector3.RIGHT * 2), "recorded motion interpolates between recorded ticks")
	world.net.free()
	world.free()
	get_tree().quit(1 if failures else 0)
