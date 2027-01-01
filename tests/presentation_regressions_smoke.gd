extends Node3D

# Capture dispatch before mixer limits, distance culling or headless audio.
class AudioProbe extends "res://core/audio.gd":
	var sounds: Array[String] = []

	func play_at(sound: String, _pos: Vector3, _volume_db := 0.0, _mix_key := "") -> AudioStreamPlayer3D:
		sounds.append(sound)
		return null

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

func check_spectator_cues(enemy: Champion, ally: Champion) -> void:
	var probe := AudioProbe.new()
	var cases := [
		[{"e": "passive", "st": "passive:epoch", "pe": "clock", "tgt": enemy}, "champions/epoch_passive_clock"],
		[{"e": "passive", "st": "passive:epoch", "pe": "strike"}, "champions/epoch_passive_strike_1"],
		[{"e": "shelter_end", "st": "r_pop", "unit": enemy}, "champions/bivouac_r_pop"],
		[{"e": "passive", "st": "passive:zerus", "pe": "residue", "tgt": enemy}, "champions/zerus_passive_residue"],
		[{"e": "passive", "st": "passive:zerus", "pe": "execute"}, "champions/zerus_passive_execute"],
		[{"e": "monolith_cue", "st": "q_hum"}, "champions/monolith_q_hum"],
		[{"e": "creep_died"}, "minion_death"],
		[{"e": "creep_died", "mk": "caster"}, "minions/caster_death"],
		[{"e": "monster_died", "mid": "raider"}, "monsters/raider_death"],
		[{"e": "npc_move", "mv": "dive", "unit": enemy}, "monsters/relay_beast_dive_wind"],
		[{"e": "npc_impact", "mv": "hauler_slam"}, "monsters/salvage_hauler_slam"],
	]
	for pair in cases:
		var ev: Dictionary = pair[0]
		ev.x = ally.global_position.x + 1000.0
		ev.z = ally.global_position.z
		probe.sounds.clear()
		Game.spectate_team = ally.team
		probe.play_net_event(ev)
		check(probe.sounds.is_empty(), "team fog mutes " + pair[1])
		Game.spectate_team = -1
		probe.play_net_event(ev)
		check(probe.sounds == [pair[1]], "all-team spectator hears " + pair[1])
		Game.spectate_team = ally.team
		ev.x = ally.global_position.x
		enemy.set_meta("net_seen", true)
		probe.sounds.clear()
		probe.play_net_event(ev)
		check(probe.sounds == [pair[1]], "team spectator hears visible " + pair[1])
		enemy.set_meta("net_seen", false)
	probe.free()
	var before := get_tree().get_node_count_in_group("crit_fx")
	CritFx.pop({"unit": enemy})
	check(get_tree().get_node_count_in_group("crit_fx") == before, "team fog hides crit effects")
	enemy.set_meta("net_seen", true)
	CritFx.pop({"unit": enemy})
	check(get_tree().get_node_count_in_group("crit_fx") == before + 1, "visible crit creates an effect")
	enemy.set_meta("net_seen", false)

func check_puppet_status_latency() -> void:
	var first_frames := {}
	var slowest_show := 0
	var all_cleared := true
	for i in 17:
		var puppet := Minion.new()
		puppet.puppet = true
		add_child(puppet)
		var fx := StatusFx.for_unit(puppet)
		puppet.add_child(fx)
		StatusFx.apply_extra_flags(puppet, StatusFx.FLAG_GUARDED)
		for frame in range(1, 8):
			fx._process(1.0 / 60.0)
			if fx.has_node("guarded"):
				first_frames[frame] = true
				slowest_show = maxi(slowest_show, frame)
				break
		var guarded := fx.get_node_or_null("guarded")
		if guarded == null or not guarded.get_meta("on"):
			slowest_show = 7
		StatusFx.apply_extra_flags(puppet, 0)
		for frame in 6:
			fx._process(1.0 / 60.0)
		if guarded == null or guarded.get_meta("on"):
			all_cleared = false
		puppet.free()
	check(first_frames.size() > 1, "New minions stagger their first scan")
	check(slowest_show <= 6 and all_cleared, "Puppets display and clear a received status within 100 ms")


func _run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	check_puppet_status_latency()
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
	var relic := RelicData.new()
	relic.active = true
	check(InventoryBar.relic_tip(relic, 1).contains("(%s): ready" % Hud._k("relic_active")), "relic slot tooltip shows bound key")
	relic.id = "railcharge"
	check(AbilityIcons.relic(relic) is CompressedTexture2D, "relic slot uses the drawn relic icon")
	var zerus: ChampionData = load("res://data/zerus.tres")
	var browser := ChampionBrowser.new()
	browser._champions = [zerus]
	check(browser._entries().has(zerus.abilities[0].form_variant), "the browser lists Wick")
	var info := VoyagerInfo.new()
	add_child(info)
	info.show_voyager(zerus)
	check(zerus.abilities[0].form_variant.display_name in info._rows[1].tooltip_text, "Voyager select tells about Wick")
	info.free()
	browser.free()
	var vision := ClientVision.new()
	Game.vision = vision
	Game.player = null
	Game.spectating = true
	Game.spectate_team = 1
	strafe.set_meta("net_seen", false)
	check(AbilityFx.is_hostile(0) and not AbilityFx.is_hostile(1), "spectator zone hostility follows team")
	check(not Audio._heard(strafe), "team spectator cannot hear unseen enemies")
	check_spectator_cues(strafe, mirage)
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
	world.net.replaying = false
	world._push_sample(2, 4, Vector3.ZERO)
	world._push_sample(2, 7, Vector3.RIGHT / 32.0)
	check(world._sample_at(2, 5.5).is_equal_approx(Vector3.RIGHT / 64.0), "short quantized gaps interpolate slow walking")
	world._push_sample(2, 20, Vector3.RIGHT / 16.0)
	check(world._sample_at(2, 18).is_equal_approx(Vector3.RIGHT / 32.0), "long gaps hold stationary units in place")
	world._push_sample(3, 10, Vector3.ZERO)
	world._push_sample(3, 11, Vector3.RIGHT, DedicatedServer.FLAG_DASHING, StatusFx.KNOCKED_BIT)
	world._push_sample(3, 12, Vector3.RIGHT * 2)
	world._sample_at(3, 10.9, strafe)
	check(not strafe.dashing and not strafe.knocked, "remote movement flags wait for their render tick")
	world._sample_at(3, 11.9, strafe)
	check(strafe.dashing and strafe.knocked, "remote movement flags last through the displacement")
	world._sample_at(3, 12, strafe)
	check(not strafe.dashing and not strafe.knocked, "remote movement flags end at the final sample")
	var pet := Pet.new()
	pet.setup_puppet(0, (load("res://data/goobler.tres") as ChampionData).pet, 1)
	add_child(pet)
	world._units[4] = pet
	world._push_sample(4, 10, Vector3.ZERO)
	pet.teleport_to(Vector3.RIGHT * 3)
	var swap_flags := StatusFx.extra_flags2(pet)
	check(bool(swap_flags & StatusFx.TELEPORT_PARITY_BIT), "pet teleport toggles the replicated parity bit")
	pet.position = Vector3.ZERO
	pet.teleport_parity = false
	world._on_snapshot(11, [[4, 3.0, 0.0, 0.0, 100, 100, DedicatedServer.FLAG_ALIVE, 0, 1, 0, swap_flags]], {})
	check(pet.position == Vector3.RIGHT * 3 and world._samples_by_id[4].size() == 1, "short pet swap snaps and drops the old walk samples")
	world.net.free()
	world.free()
	get_tree().quit(1 if failures else 0)
