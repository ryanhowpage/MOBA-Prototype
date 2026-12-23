extends Node3D
## Headless test for the Pilots' new sounds (tools/sfx_gen/kits/):
##   godot --headless --audio-driver Dummy --path . res://tests/pilot_sounds_smoke.tscn
## Checks that every impact, passive and fall sound the Pilots' kits made is
## played by the event it belongs to, offline and online, that Strafe's guns
## each play their own, that Jarvis's bites and the Pickler's rams use their
## own files, and that the new hums exist. Exits 1 on any failure.

const Held := preload("res://tests/held.gd")
const PILOTS := ["beepis", "redshift", "strafe", "parsec", "goobler", "sharkbite", "stowaway"]
## Voyager -> abilities with a sound of their own on the body they hit.
const IMPACTS := {
	"beepis": ["Q", "R"], "redshift": ["Q", "R"], "strafe": ["E"], "parsec": ["Q"],
	"sharkbite": ["Q", "R"], "stowaway": ["Q", "E", "R"],
}
## Voyager -> passive effect -> the sound it plays.
const PASSIVES := {
	"beepis": {"double_shot": "passive_double_shot", "double_shot_fire": "passive_double_shot_fire"},
	"redshift": {"afterimage": "passive_afterimage", "image_swap": "passive_image_swap", "image_pop": "passive_image_pop"},
	"strafe": {"tally": "passive_tally", "true_shot": "passive_true_shot"},
	"parsec": {"dash_guard": "passive_dash_guard"},
	"goobler": {"": "passive", "bonus_damage": "passive_bonus_damage"},
	"sharkbite": {
		"mark": "passive", "cash": "passive_cash", "javelin_stick": "passive_javelin_stick",
		"javelin_pull": "passive_javelin_pull", "surface": "surface", "dive": "dive", "execute": "execute",
	},
	"stowaway": {
		"stow": "passive", "hop": "passive_hop", "exit": "passive_exit", "crit": "passive_crit",
		"mark": "passive_mark", "burst": "passive_burst", "second_stab": "passive_second_stab",
	},
}

var _failures := 0
var _heard: Array = []
var _events: Array = []


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	Game.vision = null
	Audio.enabled = true
	Audio.cull_distance = INF
	Audio.played.connect(func(s: String) -> void: _heard.append(s))
	Game.fx.connect(func(kind: String, unit, pos: Vector3, info: Dictionary) -> void: _events.append([kind, unit, pos, info]))
	var foe := _voyager("glass", Game.TEAM_RED)
	foe.max_hp = 100000.0
	foe.hp = foe.max_hp
	foe.position = Vector3.RIGHT * 1.5
	for id in PILOTS:
		if Held.out(id):
			continue
		var c := _voyager(id, Game.TEAM_BLUE)
		await _impacts(id, c, foe)
		await _passives(id, c, foe)
		_clear()
		Audio._on_unit_died(c, null)
		_check(_heard.has("champions/%s_fall" % id), "%s's death has a fall %s" % [id, _heard])
		match id:
			"strafe":
				await _guns(c, foe)
			"goobler":
				await _pickler(c, foe)
			"sharkbite":
				await _jarvis(c, foe)
		c.free()
	for id in ["beepis", "parsec"]:
		var hum := Audio._sfx("bodies/%s_loop" % id) as AudioStreamWAV
		_check(BodySounds.has_hum(id) and hum != null and hum.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s's hum exists and loops" % id)
	_check(not BodySounds.has_hum("stowaway"), "Stowaway makes no hum that would give her away")
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _impacts(id: String, c: Champion, foe: Champion) -> void:
	for key in IMPACTS.get(id, []):
		_clear()
		AbilityRunner.hit(c, foe, 1.0, c.abilities[key])
		await _expect("ability_hit", "champions/%s_%s_impact" % [id, key.to_lower()], "%s %s hitting" % [id, key])


func _passives(id: String, c: Champion, foe: Champion) -> void:
	for pe in PASSIVES[id]:
		_clear()
		Game.emit_fx("passive", c, null, {"target": foe, "effect": pe, "n": 1, "dur": 1.0, "px": 0.0, "pz": 0.0})
		await _expect("passive", "champions/%s_%s" % [id, PASSIVES[id][pe]], "%s's passive (%s)" % [id, pe])


## The Right gun burns, the Left is electric, and both together mix them.
func _guns(c: Champion, foe: Champion) -> void:
	for gun in {"R": "attack", "L": "attack_left", "both": "attack_both"}:
		_clear()
		Game.emit_fx("attack", c, null, {"target": foe, "ranged": true, "gun": gun})
		var want: String = {"R": "attack", "L": "attack_left", "both": "attack_both"}[gun]
		await _expect("attack", "champions/strafe_" + want, "Strafe's shot (%s)" % gun)


func _pickler(c: Champion, foe: Champion) -> void:
	_check(c.pet != null, "Goobler has the Pickler")
	if c.pet == null:
		return
	_clear()
	Game.emit_fx("attack", c.pet, null, {"target": foe, "ranged": false})
	await _expect("attack", "champions/goobler_attack", "the Pickler's ram")
	_clear()
	Game.emit_fx("attack", c, null, {"target": foe, "ranged": true})
	await _expect("attack", "attacks/goobler", "Goobler's own shot")
	_clear()
	c.note_hunt_hit(foe, false)
	c.note_hunt_hit(foe, true)
	await _expect("passive", "champions/goobler_passive", "Binary Lock marking a target")


func _jarvis(c: Champion, foe: Champion) -> void:
	c.shark.bar = 100.0
	c.shark.surface(c)
	_check(c.shark_form == "jarvis", "Sharkbite rides Jarvis")
	_clear()
	Game.emit_fx("attack", c, null, {"target": foe, "ranged": false})
	await _expect("attack", "champions/sharkbite_attack_jarvis", "Jarvis's bite")
	for key in ["Q", "R"]:
		_clear()
		if key == "R":
			c.shark.finish_bite(c, foe, c.abilities.R)
		else:
			c.shark.cash_hit(c, foe, c.abilities.Q)
		await _expect("ability_hit", "champions/sharkbite_c%s_impact" % key.to_lower(), "Jarvis's %s hitting" % key)
	# The rider's fall follows the model, so it holds after the form resets.
	c.model = ChampionModel.create(c.data, Color(0.3, 0.55, 1.0))
	c.add_child(c.model)
	for i in 40:
		c.model.update_state(1.0 / 60.0, 0.0, 3.8, false, false)
	c.shark.reset(c)
	_clear()
	Audio._on_unit_died(c, null)
	_check(_heard.count("champions/sharkbite_fall_jarvis") == 1 and not _heard.has("champions/sharkbite_fall"), "Sharkbite dying in the saddle falls off Jarvis %s" % [_heard])
	for i in 60:
		c.model.update_state(1.0 / 60.0, 0.0, 3.8, false, false)
	_clear()
	Audio._on_unit_died(c, null)
	_check(_heard.count("champions/sharkbite_fall") == 1 and not _heard.has("champions/sharkbite_fall_jarvis"), "Sharkbite dying on foot lands on the deck %s" % [_heard])


## The last `kind` event played `want` once here, and plays it once more when
## it goes the way the server sends it.
func _expect(kind: String, want: String, what: String) -> void:
	_check(_heard.count(want) == 1, "%s plays %s %s" % [what, want, _heard])
	var found = null
	for e in _events:
		if e[0] == kind:
			found = e
	if found == null:
		_check(false, "%s reports a %s event" % [what, kind])
		return
	var units := [null, found[1], found[3].get("target"), found[3].get("source")]
	var msg := FxDirector.encode(FxDirector.describe(found[0], found[1], found[2], found[3]), func(u) -> int: return maxi(0, units.find(u)) if u != null else 0)
	_clear()
	await get_tree().process_frame
	Audio.play_net_event(FxDirector.decode(msg, func(i: int): return units[i] if i < units.size() else null))
	_check(_heard.count(want) == 1, "online, %s plays it too %s" % [what, _heard])


## Forgets what was heard and frees every voice, so no group is full.
func _clear() -> void:
	for p in Audio.get_children():
		if p is AudioStreamPlayer3D:
			p.free()
	Audio._playing.clear()
	Audio._voices = 0
	_heard.clear()
	_events.clear()


func _voyager(id: String, team: int) -> Champion:
	var u := Champion.new()
	u.apply_data(load("res://data/%s.tres" % id), team)
	add_child(u)
	u.set_process(false)
	for key in u.ability_order:
		u.ranks[key] = 1
		u._refresh_ability(key)
	return u


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1
