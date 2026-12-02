extends Node3D
## Headless test for N46 and N47 (Zerus passive sounds). Run from the
## project folder:
##   godot --headless --path . res://tests/zerus_audio_cues_smoke.tscn
## N46: Crystallize's glass shatter plays when the shell breaks (0.5 s after
## it forms), not when it forms, and not at all if the target dies first.
## N47: Residue plays its grain tick when stacks are gained, never as they
## fade. Checks offline (Game.fx) and online (Audio.play_net_event) paths.
## Prints PASS/FAIL lines; exits 1 on any failure.

const SHATTER := "champions/zerus_passive_crystallize"
const GAIN := "champions/zerus_passive_residue"

var failures := 0
var heard: Array = []


func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	Audio.enabled = true
	Audio.cull_distance = INF
	Audio.played.connect(func(s): heard.append(s))
	var c := Champion.new()
	c.apply_data(load("res://data/zerus.tres"), Game.TEAM_BLUE)
	add_child(c)
	var t := Champion.new()
	t.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(t)
	t.position = Vector3.RIGHT * 2
	for k in ["Q", "W", "E"]:
		c.ranks[k] = 1
		c._refresh_ability(k)

	# --- N47: Residue decay is silent, gains still tick.
	heard.clear()
	c.zerus.add_mark(c, t, 3)
	check(heard.count(GAIN) == 1, "gaining Residue plays the grain tick (heard %s)" % [heard])
	heard.clear()
	for i in 4:
		Game.match_time += c.data.passive.stack_duration if i == 0 else 1.0
		c.zerus.tick(c, 0.0)
	check(c.zerus.stacks(t) == 0, "Residue faded to zero")
	check(not heard.has(GAIN), "fading Residue plays no gain sound (heard %s)" % [heard])
	var decay_ev := FxDirector.describe("passive", c, t.position, {"effect": "residue", "target": t, "stacks": 1, "decay": true})
	var wire := FxDirector.encode(decay_ev, func(_u): return 0)
	check(wire.get("decay") == true, "decay flag reaches the wire for online clients")
	heard.clear()
	Audio.play_net_event(FxDirector.decode(wire, func(_id): return null))
	check(not heard.has(GAIN), "online: a decay event plays no gain sound")
	var gain_ev := FxDirector.encode(FxDirector.describe("passive", c, t.position, {"effect": "residue", "target": t, "stacks": 2}), func(_u): return 0)
	heard.clear()
	Audio.play_net_event(FxDirector.decode(gain_ev, func(_id): return null))
	check(heard.has(GAIN), "online: a gain event still plays the grain tick")

	# --- N46: shatter waits for the shell to break.
	var ce := c.zerus.condensed_e(c)
	c.zerus.add_mark(c, t, 6)
	heard.clear()
	c.zerus.resolve(c, ce, c.global_position)
	check(c.zerus.shells.has(t), "Crystallize encases the target")
	await _wait(0.05)
	check(not heard.has(SHATTER), "no shatter sound when the shell forms (heard %s)" % [heard])
	await _wait(ce.duration + 0.15)
	check(heard.has(SHATTER), "shatter sound plays once the shell breaks")

	t.hp = t.max_hp
	t.alive = true
	c.zerus.add_mark(c, t, 6)
	heard.clear()
	c.zerus.resolve(c, ce, c.global_position)
	t.die(c)
	await _wait(ce.duration + 0.15)
	check(not heard.has(SHATTER), "no shatter sound if the target died before the shell broke (heard %s)" % [heard])
	t.alive = true

	var online := FxDirector.encode(FxDirector.describe("passive", c, t.position, {"effect": "crystallize", "target": t, "n": 6, "dur": 0.5}), func(_u): return 0)
	heard.clear()
	Audio.play_net_event(FxDirector.decode(online, func(_id): return t))
	await _wait(0.05)
	check(not heard.has(SHATTER), "online: no shatter sound when the shell forms")
	await _wait(0.6)
	check(heard.has(SHATTER), "online: shatter sound plays when the shell breaks")

	# Online: no shatter if the target went untargetable during the wait, or
	# if the event has no target to check.
	heard.clear()
	Audio.play_net_event(FxDirector.decode(online, func(_id): return t))
	t.targetable = false
	await _wait(0.6)
	check(not heard.has(SHATTER), "online: no shatter sound if the target went untargetable first")
	t.targetable = true
	heard.clear()
	Audio.play_net_event(FxDirector.decode(online, func(_id): return null))
	await _wait(0.6)
	check(not heard.has(SHATTER), "online: no shatter sound at a stale spot when the target is unknown")

	# Online: no shatter if the target walked into fog during the wait,
	# for a player and for a spectator watching one team's fog.
	var vision := Vision.new()
	add_child(vision)
	Game.vision = vision
	for who in ["player", "spectator"]:
		if who == "player":
			Game.player = c
		else:
			Game.player = null
			Game.spectating = true
			Game.spectate_team = c.team
		t.position = Vector3.RIGHT * 300.0
		vision.rebuild()
		check(not Game.can_see(c.team, t), "%s: a target 300 m away is in fog" % who)
		t.position = Vector3.RIGHT * 2
		vision.rebuild()
		heard.clear()
		Audio.play_net_event(FxDirector.decode(online, func(_id): return t))
		await _wait(0.1)
		t.position = Vector3.RIGHT * 300.0
		vision.rebuild()
		await _wait(0.6)
		check(not heard.has(SHATTER), "%s: no shatter sound if the target went into fog first (heard %s)" % [who, heard])
		# Every other Zerus cue on a target in fog is silent too (the server
		# sends spectators all of them).
		heard.clear()
		Audio.play_net_event(FxDirector.decode(gain_ev, func(_id): return t))
		check(not heard.has(GAIN), "%s: no Residue gain sound from a target in fog (heard %s)" % [who, heard])
		# An execute arrives with no puppet (the victim died that tick) but with
		# its team: the victim's own team hears it even with no sight there.
		var exec_ev := FxDirector.encode(FxDirector.describe("passive", c, t.position, {"effect": "execute", "target": t}), func(_u): return 0)
		exec_ev["tt"] = c.team
		heard.clear()
		Audio.play_net_event(FxDirector.decode(exec_ev, func(_id): return null))
		check(heard.has("champions/zerus_passive_execute"), "%s: the victim's team hears an execute with no puppet left (heard %s)" % [who, heard])
		t.position = Vector3.RIGHT * 2
	Game.player = null
	Game.spectating = false
	Game.spectate_team = -1
	Game.vision = null
	vision.queue_free()

	print("Zerus audio cue failures: %d" % failures)
	get_tree().quit(1 if failures > 0 else 0)
