extends Node
## Headless test for the new-look sounds (tools/sfx_gen/kits/):
##   godot --headless --path . res://tests/new_look_sounds_smoke.tscn
## Checks that every landing, impact, stun, fall and body sound a kit made is
## played by the event it belongs to, offline and online, that fog hides it,
## that extra takes rotate, that walking is silent and hums follow their
## Voyager and stop with it, and that the number of players stays capped.
## Exits 1 on any failure.

const Held := preload("res://tests/held.gd")
const NEW := ["albedo", "ballast", "breach", "cadence", "cinder", "comet", "cordon", "corona", "coupler", "drogue", "drydock", "equinox",
			"flashpoint", "geyser", "glass", "gyre", "hawser", "hush", "keel", "klaxon", "lodestar", "meridian", "mirage", "null",
			"oort", "orrery", "payload", "perihelion", "photon", "rime", "rivet", "rover", "sable", "salvor", "solstice", "spall",
			"summit", "tachyon", "torque", "truss", "umbra", "vela", "vesper", "vigil", "wane"]

var _failures := 0
var _heard: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	# Changing scenes must not free this test with the old scene.
	get_tree().current_scene = null
	Game.picked_champion = load("res://data/keel.tres")
	Game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(8)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.process_mode = Node.PROCESS_MODE_DISABLED
	Game.vision = null
	Audio.enabled = true
	Audio.cull_distance = INF
	Audio.played.connect(func(s: String) -> void: _heard.append(s))
	_takes()
	await _hits()
	await _landings()
	await _impacts()
	_falls()
	await _statuses()
	await _gear()
	await _bodies()
	_seasons()
	await _charged()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _takes() -> void:
	var last: AudioStream = null
	var seen := {}
	var repeats := 0
	for i in 40:
		var s := Audio.take_of("attacks/keel")
		repeats += int(s == last)
		seen[s] = true
		last = s
	_check(seen.size() == 5 and repeats == 0, "an attack rotates its five takes without repeats (%d takes, %d repeats)" % [seen.size(), repeats])
	var recent := []
	var soon := 0
	for i in 60:
		var s := Audio.take_of("minions/melee_hit")
		soon += int(recent.has(s))
		recent = (recent + [s]).slice(-2)
	_check(soon == 0, "with many takes none comes back within two plays (%d)" % soon)
	for name in ["last_hit_coin", "ui_click"]:
		_check(Audio.take_of(name) != Audio.take_of(name), "%s has more than one take" % name)
	# Voyagers that switch attacks (Zerus, Strafe, Sharkbite) play their
	# champions/ files, so a new attacks/ file of theirs would never be heard.
	for f in DirAccess.get_files_at("res://entities/models"):
		var id := f.trim_suffix(".remap").trim_suffix(".gd")
		if ResourceLoader.exists("res://audio/sfx/attacks/%s_v2.wav" % id):
			_check(not Audio.ATTACK_VARIANTS.any(func(v) -> bool: return Audio._sfx("champions/%s_%s" % [id, v]) != null), "%s's new attack sound is the one that plays" % id)
	_check(Audio.take_of("champions/no_such_sound") == null, "a missing sound has no takes")
	_check(Audio.take_of("champions/ballast_q") != null, "an older sound with one take still plays")


## A body sounds like what it is made of when it is hit, offline and online.
func _hits() -> void:
	for id in Audio.BODY_HITS:
		_check((ResourceLoader.exists("res://data/%s.tres" % id) or Held.out(id)) and Audio._sfx("hits/" + Audio.BODY_HITS[id]) != null, "%s's body has a sound (%s)" % [id, Audio.BODY_HITS[id]])
	var foe = _enemy()
	var was = foe.data
	for row in [["rime", "hits/ice"], ["bulkhead", "hits/hull"], ["vesper", ""]]:
		foe.data = load("res://data/%s.tres" % row[0])
		var want: Array = ["hit_champion"] + ([row[1]] if row[1] != "" else [])
		_heard.clear()
		Audio._on_fx("hit", foe, foe.global_position, {})
		_check(_heard == want, "hitting %s offline %s" % [row[0], _heard])
		_heard.clear()
		Audio.play_net_event({"e": "hit_champion", "unit": foe, "x": foe.global_position.x, "z": foe.global_position.z})
		_check(_heard == want, "and online %s" % [_heard])
		await _wait(0.6)
	foe.data = was
	for kind in ["melee", "caster", "cannon"]:
		var m := Minion.new()
		m.kind = kind
		_check(Audio.hit_sound(m) == "minions/%s_hit" % kind, "a %s minion has its own hit" % kind)
		m.free()
	var w := SiegeWalker.new()
	_check(Audio.hit_sound(w) == "minions/walker_hit", "and so has the Siege Walker")
	w.free()
	_check(Audio.hit_sound(null) == "hit", "a target already gone falls back to the plain hit")
	_heard.clear()
	Audio.play_net_event({"e": "hit_champion", "unit": null, "x": foe.global_position.x, "z": foe.global_position.z})
	_check(_heard == ["hit_champion"], "online, a Voyager already gone still sounds like a Voyager %s" % [_heard])


func _landings() -> void:
	var p = Game.player
	for st in ["keel:E", "flashpoint:Q", "flashpoint:R", "rime:R", "rivet:W", "rivet:R", "drydock:E", "breach:Q", "breach:R", "ballast:Q", "ballast:R", "salvor:E",
			"summit:Q", "vesper:W", "cordon:E", "meridian:W", "solstice:W/night", "solstice:E", "corona:W", "corona:R", "wane:E", "hush:W", "hush:R", "null:R",
			"glass:E", "vigil:Q", "spall:R"]:
		var own := "champions/%s_land" % st.replace(":", "_").replace("/", "_").to_lower()
		# Online: a client's copy of the area.
		_heard.clear()
		for ring in 2:
			var a := AreaEffect.new()
			a.team = p.team
			a.fx_style = st
			a.radius = 2.0 + ring
			a.visual_only = true
			a.sounds_landing = true
			add_child(a)
			a.global_position = p.global_position
			a.land()
			a.free()
		_check(_heard.count(own) == 1 and not _heard.has("area_land"), "online, %s lands with one sound of its own %s" % [st, _heard])
		await _wait(Audio.TAIL_AFTER * 0.5)  # a group holds four: let the oldest reach its tail
	# A ring that is only drawn (a repulse's flash, an echo's warning) is quiet.
	_heard.clear()
	_ring(p, "keel:E", true).land()
	_check(_heard.is_empty(), "a drawn ring makes no landing sound %s" % [_heard])
	var server = load("res://net/dedicated_server.gd").new()
	var drawn := _ring(p, "nobody:Q", true)
	var real := _ring(p, "nobody:Q", false)
	_check(not server._zone_effect(drawn).fx.has("lands") and server._zone_effect(real).fx.get("lands") == true, "the server tells clients which circles really land")
	# A circle with no delay (Twilight, Close the Gap) can fall before the
	# server's tick; clients are told once that it landed.
	var fell := _ring(p, "solstice:E", false)
	var fell_drawn := _ring(p, "solstice:E", true)
	fell._fired = true
	fell_drawn._fired = true
	server._new_effects.append_array([fell, fell_drawn])
	var told: Array = server._collect_effects().map(func(e: Dictionary) -> Dictionary: return e.fx)
	_check(told.size() == 1 and told[0].k == "landed" and server._collect_effects().is_empty(), "the server tells clients once about a circle that already fell %s" % [told])
	_heard.clear()
	var client = load("res://net/client_world.gd").new()
	client._on_effects(told)
	client.free()
	_check(_heard.count("champions/solstice_e_land") == 1, "online, it sounds its landing %s" % [_heard])
	fell.free()
	fell_drawn.free()
	drawn.queue_free()
	await _strikes(server)
	_heard.clear()
	real.land()
	await _wait(0.3)
	_check(_heard.count("area_land") == 1, "a landing with the generic sound plays it once %s" % [_heard])
	server.free()
	# Offline: the real cast, heard when the circle lands and not before.
	_heard.clear()
	p.global_position = Vector3(-4, 0, 0)
	p.gain_xp(100000)
	p.skill_points = 20
	p.order_level_ability("E")
	p.mana = p.max_mana
	p.cast("E", p.global_position + Vector3(3, 0, 0))
	await _wait(0.35)
	_check(_heard.has("champions/keel_e") and not _heard.has("champions/keel_e_land"), "Anchor Drop's cast plays first %s" % [_heard])
	await _wait(0.6)
	_check(_heard.count("champions/keel_e_land") == 1, "and its landing once, on landing %s" % [_heard])
	# The group is full of old tails: a new landing takes the oldest one's
	# voice, but never cuts off a sound that has only just started.
	for i in 4:
		Audio.play_at("champions/rime_r_land", p.global_position, 0.0, "ability_land")
	_heard.clear()
	_check(Audio.play_at("champions/rime_r_land", p.global_position, 0.0, "ability_land") == null, "a full group doesn't cut off fresh sounds")
	await _wait(Audio.TAIL_AFTER + 0.2)
	_check(Audio.play_at("champions/rime_r_land", p.global_position, 0.0, "ability_land") != null, "but a tail gives way to a new hit")
	_check(Audio._playing["ability_land"] <= 4 and Audio._voices <= Audio.MAX_VOICES, "and the group stays capped (%d)" % Audio._playing["ability_land"])
	# With every voice busy a voice line is never cut off for a sound.
	var line := AudioStreamPlayer3D.new()
	line.stream = Audio.take_of("champions/rime_r")
	Audio.add_child(line)
	line.play()
	await _wait(Audio.TAIL_AFTER + 0.2)
	var voices: int = Audio._voices
	Audio._voices = Audio.MAX_VOICES
	Audio._make_room("champions/keel_q")
	_check(is_instance_valid(line) and line.playing and not Audio._playing.has(""), "a voice line keeps playing when every voice is busy")
	Audio._voices = voices
	line.free()
	_heard.clear()
	Audio.play_landing("nobody:Q", p.global_position)
	_check(_heard.has("area_land"), "an ability without a landing of its own keeps the generic one")


## Payload's late strikes land on a spot through DelayedStrike, and Q.U.I.N.N.'s
## Drill Anchor as an event of its own, only if Q.U.I.N.N. lives to set it.
func _strikes(server) -> void:
	var p = Game.player
	for st in ["payload:Q", "payload:R", "tachyon:W"]:
		var own := "champions/%s_land" % st.replace(":", "_").to_lower()
		var real := _strike(p, st, false)
		var copy := _strike(p, st, true)
		_check(server._ground_effect(real).fx.get("lands") == true and not server._ground_effect(copy).fx.has("lands"), "the server tells clients that %s really lands" % st)
		real.free()
		copy.free()
		for lands in [true, false]:
			_heard.clear()
			_strike(p, st, true, lands)
			await _wait(0.3)
			_check(_heard.count(own) == int(lands) and not _heard.has("area_land"), "online, %s %s %s" % [st, "lands with one sound of its own" if lands else "stays quiet if it is only drawn", _heard])
			await _wait(0.4)
	Game.vision = Blind.new()
	_heard.clear()
	_strike(_enemy(), "payload:R", true, true)._process(1.0)
	_check(_heard.is_empty(), "an enemy strike in the fog is not heard %s" % [_heard])
	Game.vision = null
	# Offline, the real one reports to Game.fx and must not sound twice.
	var was = p.data
	var kit = p.abilities
	p.data = load("res://data/payload.tres")
	p.abilities = _kit_of(p.data)
	_heard.clear()
	_strike(p, "payload:R", false).ability = p.abilities.R
	await _wait(0.3)
	_check(_heard.count("champions/payload_r_land") == 1, "offline, payload:R lands once %s" % [_heard])
	p.data = load("res://data/rover.tres")
	p.abilities = _kit_of(p.data)
	_heard.clear()
	AbilityRunner.anchor(p, p.abilities.R)
	await _wait(0.3)
	_check(not _heard.has("champions/rover_r_land"), "Drill Anchor's bite waits for the drill %s" % [_heard])
	await _wait(0.5)
	_check(_heard.count("champions/rover_r_land") == 1, "and sounds once %s" % [_heard])
	var ev: Dictionary = {"e": "buffed", "unit": p, "st": "rover:R", "pe": "land", "x": 0.0, "z": 0.0}
	_heard.clear()
	Audio.play_net_event(ev)
	_check(_heard == ["champions/rover_r_land"], "online it sounds once too %s" % [_heard])
	_heard.clear()
	AbilityRunner.anchor(p, p.abilities.R)
	p.respawn_left = 9.0
	p.alive = false
	await _wait(0.8)
	p.alive = true
	p.respawn_left = 0.0
	_check(not _heard.has("champions/rover_r_land"), "and stays quiet if Q.U.I.N.N. dies first %s" % [_heard])
	p.data = was
	p.abilities = kit


func _kit_of(d: ChampionData) -> Dictionary:
	var out := {}
	for a in d.abilities:
		out[a.key] = a
	return out


func _strike(c, st: String, drawn: bool, lands := false) -> DelayedStrike:
	var s := DelayedStrike.new()
	s.caster = c
	s.team = c.team
	s.fx_style = st
	s.visual_only = drawn
	s.sounds_landing = lands
	s.delay = 0.1
	add_child(s)
	s.global_position = c.global_position
	return s


func _ring(p, st: String, drawn: bool) -> AreaEffect:
	var a := AreaEffect.new()
	a.team = p.team
	a.fx_style = st
	a.visual_only = drawn
	a.delay = 9.0
	add_child(a)
	a.global_position = p.global_position
	return a


func _impacts() -> void:
	var foe = _enemy()
	for st in ["comet:Q", "flashpoint:W", "rime:Q", "rivet:Q", "drydock:Q", "salvor:Q", "klaxon:Q", "klaxon:W", "klaxon:E", "torque:Q", "torque:R", "rover:Q",
			"perihelion:Q", "drogue:Q", "cordon:Q", "photon:R", "lodestar:Q", "cadence:Q", "cadence:E", "vela:Q", "coupler:Q", "coupler:E", "hawser:W", "hawser:R",
			"oort:Q", "gyre:R", "solstice:Q", "solstice:Q/night", "solstice:Q/dual", "orrery:W", "wane:Q", "hush:Q", "glass:Q", "glass:R", "sable:W", "vigil:E",
			"spall:Q"]:
		if Held.out(st.get_slice(":", 0)):
			continue
		_heard.clear()
		Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": st, "x": foe.global_position.x, "z": foe.global_position.z})
		_check(_heard == ["champions/%s_impact" % st.replace(":", "_").replace("/", "_").to_lower()] or _heard.has("champions/%s_impact" % st.replace(":", "_").replace("/", "_").to_lower()), "%s bursts on its target %s" % [st, _heard])
		await _wait(Audio.TAIL_AFTER * 0.5)
	_heard.clear()
	Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": "hush:E", "x": 0.0, "z": 0.0})
	Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": "monolith:E", "x": 0.0, "z": 0.0})
	_check(_heard.is_empty(), "abilities without an impact stay as they were %s" % [_heard])
	await _laser()
	await _sub_events()
	Audio.play_stun(foe, "comet:R", foe.global_position)
	_check(_heard.has("champions/comet_r_stun"), "Long Burn's crash is its stun's sound %s" % [_heard])
	for st in ["lodestar:R", "coupler:R"]:
		await _wait(Audio.TAIL_AFTER)
		_heard.clear()
		Audio.play_stun(foe, st, foe.global_position)
		_check(_heard.has("champions/%s_stun" % st.replace(":", "_").to_lower()), "%s stuns with its own sound %s" % [st, _heard])


## Photon's beam sounds when it fires, however short its charge (Quick Charge),
## offline and on a client's copy; a branch or a bounce flash stays quiet.
func _laser() -> void:
	for online in [false, true]:
		for part in [["the main beam", 0.3, false, 1], ["a branch", 0.0, false, 0], ["a bounce flash", 0.0, true, 0]]:
			await _wait(Audio.TAIL_AFTER)
			_heard.clear()
			var b := LightBeam.new()
			b.team = Game.player.team
			b.fx_style = "photon:R"
			b.start = Game.player.global_position
			b.end = b.start + Vector3(5, 0, 0)
			b.delay = part[1]
			b.flash_only = part[2]
			b.branches = false
			b.visual_only = online
			add_child(b)
			await _wait(0.15)
			_check(part[1] == 0.0 or not _heard.has("champions/photon_r_land"), "%s is quiet while it charges (online %s)" % [part[0], online])
			await _wait(0.3)
			_check(_heard.count("champions/photon_r_land") == part[3], "%s sounds %d time(s) (online %s) %s" % [part[0], part[3], online, _heard])


## Passives that also report other moments (a snag, a haul, a stack) sound
## only for their own, so nothing doubles an impact or a stun.
func _sub_events() -> void:
	var p = Game.player
	var was = p.data
	for row in [["hawser", "tip", ["snag", "snag_end", "yank", "reel", "hard_over_land"]],
			["coupler", "slack", ["train_grab", "train_end", "drawbar_pull"]], ["vela", "full_sail", ["solar_stack"]]]:
		await _wait(Audio.TAIL_AFTER)
		p.data = load("res://data/%s.tres" % row[0])
		_heard.clear()
		for pe in row[2]:
			Audio.play_passive(p, pe, p.global_position)
		_check(_heard.is_empty(), "%s's other moments leave the passive quiet %s" % [row[0], _heard])
		Audio.play_passive(p, row[1], p.global_position)
		_check(_heard.has("champions/%s_passive_%s" % [row[0], row[1]]), "%s's passive sounds %s" % [row[0], _heard])
	p.data = was


## Solstice's Q and W by day, by night, and with both at once.
func _seasons() -> void:
	var p = Game.player
	var was = p.data
	p.data = load("res://data/solstice.tres")
	for stance in [["day", 0.0, 0.0, "q"], ["night", 1.0, 0.0, "q_night"], ["dual", 1.0, 5.0, "q"], ["night", 1.0, 0.0, "w_night"], ["night", 1.0, 0.0, "e"]]:
		p.night_stance = stance[1]
		p.dual_time = stance[2]
		_heard.clear()
		# W and E use another cast kind, since only a few casts of one kind play at once.
		Audio.play_cast(p, stance[3].left(1).to_upper(), "skillshot" if stance[3].begins_with("q") else "ground_area", p.global_position)
		_check(_heard.filter(func(h: String) -> bool: return h.begins_with("champions/")) == ["champions/solstice_" + stance[3]], "Solstice in %s casts with %s %s" % [stance[0], stance[3], _heard])
	p.night_stance = 0.0
	p.dual_time = 0.0
	p.data = was


## Void Edge and Breakwater charge an attack; only that attack has their hit,
## not one that a passive makes stronger.
func _charged() -> void:
	var p = Game.player
	var was = p.data
	var had = p.abilities
	for id in ["null", "vigil"]:
		await _wait(0.8)  # let the group's voices free up
		p.data = load("res://data/%s.tres" % id)
		p.abilities = {}
		for a in p.data.abilities:
			p.abilities[a.key] = a
		for charged in [true, false]:
			_heard.clear()
			Audio.play_attack(p, false, true, p.global_position, -1, "", "", "W" if charged else "")
			_check(_heard.has("champions/%s_w_impact" % id) == charged, "%s's %s attack %s" % [id, "charged" if charged else "passive's", _heard])
		# Online your own swing is predicted, and the server's echo adds only this.
		_heard.clear()
		Audio.play_charged_hit(p, p.global_position, "W")
		_check(_heard == ["ability_impact", "champions/%s_w_impact" % id], "%s's own charged hit online %s" % [id, _heard])
	p.data = was
	p.abilities = had


func _falls() -> void:
	var foe = _enemy()
	for id in NEW:
		if Held.out(id):
			continue
		_check(Audio._sfx("champions/%s_fall" % id) != null, "%s's body has a fall" % id)
	var was = foe.data
	foe.data = load("res://data/rime.tres")
	_heard.clear()
	Audio._on_unit_died(foe, null)
	_check(_heard.has("champions/rime_fall"), "a dying Voyager's gear drops %s" % [_heard])
	foe.data = was


## A silence, taunt, blinding or grounding is heard once when it starts on a
## Voyager in sight, and never gives away one in the fog.
func _statuses() -> void:
	var foe = _enemy()
	if foe == null:
		_check(false, "there is an enemy to silence")
		return
	var starts := {
		"silence": func(s: float) -> void: foe.silence_time = s,
		"taunted": func(s: float) -> void:
			foe.taunt_by = Game.player if s > 0.0 else null
			foe.taunt_time = s,
		"sight_capped": func(s: float) -> void: foe.sight_cap_time = s,
		"grounded": func(s: float) -> void: foe.grounded_time = s,
	}
	_check(Audio.STATUS_HITS.keys() == starts.keys(), "every status with a sound is tested")
	# Headless matches draw no effects, so dress the enemy here.
	var drawn := StatusFx.for_unit(foe)
	foe.add_child(drawn)
	for id in starts:
		var file: String = Audio.STATUS_HITS[id]
		_check(Audio.MIX.has(file) and id in StatusFx.IDS, "%s has a mix row and is drawn" % file)
		for hidden in [false, true]:
			Game.vision = Blind.new() if hidden else null
			_heard.clear()
			starts[id].call(5.0)
			await _frames(3)
			starts[id].call(5.0)
			await _frames(3)
			var n := _heard.filter(func(x) -> bool: return x.begins_with(file)).size()
			_check(n == (0 if hidden else 1), "%s: %d sound(s) %s" % [id, n, "in the fog" if hidden else "in sight"])
			starts[id].call(0.0)
			await _frames(3)
	drawn.free()
	Game.vision = null
	foe.visible = true  # the fog hid it
	# A decoy sounds like the Voyager it copies.
	var decoy := Decoy.spawn(foe, foe.team, 5.0)
	decoy.add_child(StatusFx.for_unit(decoy))
	await _frames(3)
	_heard.clear()
	decoy.apply_silence(2.0)
	await _frames(3)
	_check(_heard.any(func(x) -> bool: return x.begins_with("silence_hit")), "silencing a decoy sounds like silencing a Voyager")
	decoy.queue_free()
	await _frames(2)


## Relics, item passives and Reactor Modules: every cue has its file, and it
## plays the same offline and online, never from the fog.
func _gear() -> void:
	for cue in ["won", "upgraded", "pierce", "slow", "opener", "reset", "pull", "field", "surge", "plating", "prism"]:
		_check(Audio._sfx("relics/" + cue) != null, "relic cue %s has a sound" % cue)
	for o in ReactorPage.rules().options.filter(func(x) -> bool: return x.is_module()):
		_check(Audio._sfx("reactor/" + str(o.id)) != null, "Module %s has a sound" % o.id)
	for f in DirAccess.get_files_at("res://audio/sfx/items"):
		var id := f.get_slice(".", 0)
		if f.ends_with(".import") and not id.contains("_v") and id != "censer_heal":
			_check(Shop.all_items().any(func(it) -> bool: return it.id == id), "items/%s belongs to an item" % id)
	var foe = _enemy()
	var pos: Vector3 = foe.global_position
	var bare := func(x: String) -> bool: return x.begins_with("items/igniter_cell")
	var info := {"source": Game.player, "fx_key": "item:igniter_cell"}
	_heard.clear()
	for i in 3:
		Audio._on_fx("ability_hit", foe, pos, info)
	_check(_heard.filter(bare).size() == 1, "an item passive is heard once, not on every hit in a row %s" % [_heard])
	Audio._item_last.clear()
	_heard.clear()
	var ev := FxDirector.describe("ability_hit", foe, pos, info)
	Audio.play_net_event(FxDirector.decode(FxDirector.encode(ev, func(_u) -> int: return 1), func(_id) -> Object: return foe))
	_check(_heard.filter(bare).size() == 1, "and online too %s" % [_heard])
	Audio._item_last.clear()
	_heard.clear()
	Audio._on_fx("healed", foe, pos, {"source": Game.player, "fx_key": "item:censer_heal"})
	_check(_heard.any(func(x: String) -> bool: return x.begins_with("items/censer_heal")), "Starlight Censer's heal is heard")
	Audio._item_last.clear()
	_heard.clear()
	Game.vision = Blind.new()
	Audio._on_fx("ability_hit", foe, pos, info)
	Audio._on_fx("relic", foe, pos, {"cue": "surge", "relic": "momentum_core"})
	Audio._on_fx("reactor", foe, pos, {"id": "overload"})
	Game.vision = null
	_check(_heard.is_empty(), "none of it is heard from the fog %s" % [_heard])
	Audio._on_fx("relic", foe, pos, {"cue": "surge", "relic": "momentum_core"})
	_check(_heard.has("relics/surge") and not _heard.has("passive_proc"), "a relic plays its own cue %s" % [_heard])
	# A fallen Salvage drone reaches online clients as "monster_died".
	for mid in ["salvage", "salvage_last"]:
		_heard.clear()
		Audio.play_net_event({"e": "monster_died", "unit": null, "mid": mid, "x": pos.x, "z": pos.z})
		_check(_heard.any(func(x: String) -> bool: return x.begins_with("drone_death")) and not _heard.has("minion_death"), "online, a dying drone (%s) sounds like one %s" % [mid, _heard])
	await _frames(1)


func _bodies() -> void:
	var p = Game.player
	var b := Audio.bodies
	_check(b != null and b._hums.size() == BodySounds.HUMS, "body sounds use a fixed set of players")
	_check(Audio._sfx(BodySounds._hum_file("comet")) != null and Audio._sfx(BodySounds._hum_file("keel")) == null, "a hum plays when its file exists")
	Audio._listener.global_position = p.global_position
	Audio.set_process(false)  # keeps the ears on the player
	var m: ChampionModel = p.model
	# Walking makes no sound.
	for c in Audio.get_children():
		if c.has_meta("mix_key"):
			c.queue_free()
	await _frames(2)
	b.set_process(false)
	_heard.clear()
	m.stride_scale = 1.0
	for i in 200:
		m.gait_phase = fmod(TAU * 2.0 * i / 200.0, TAU)
		b._process(0.02)
	_check(not _heard.any(func(x: String) -> bool: return x.begins_with("bodies/step") or x.begins_with("bodies/move")), "walking is silent %s" % [_heard])
	# A hum: starts for a Voyager that has one, stops when it dies.
	m.voyager_id = "flashpoint"
	b._scan()
	var i := b._hum_of.find(p)
	_check(i >= 0 and b._hums[i].playing and _heard.has("bodies/flashpoint_loop"), "a Voyager carrying plasma hums")
	_check((b._hums[maxi(i, 0)].stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "the hum loops")
	p.alive = false
	for k in 60:
		b._hum(maxi(i, 0), 0.05)
	_check(not b._hums[maxi(i, 0)].playing, "and stops when it dies")
	p.alive = true
	b._scan()
	_check(b._hum_of.has(p), "it hums again when it is back")
	Audio.enabled = false
	b._process(0.05)
	_check(not b._hums.any(func(h) -> bool: return h.playing) and not b._hum_of.has(p), "turning sound off stops every hum")
	Audio.enabled = true
	# Fog: an enemy the viewer can't see makes no hum.
	m.voyager_id = "keel"
	var foe = _enemy()
	if foe.model != null:
		foe.model.voyager_id = "flashpoint"
		foe.global_position = p.global_position + Vector3(2, 0, 0)
		for h in b._hums:
			h.stop()
		b._scan()
		var at := b._hum_of.find(foe)
		_check(at >= 0 and b._hums[at].playing, "a visible enemy's hum is heard")
		Game.vision = Blind.new()
		b._scan()
		for k in 60:
			b._hum(maxi(at, 0), 0.05)
		_check(not b._hum_of.has(foe) and not b._hums[maxi(at, 0)].playing, "an enemy in the fog is not")
		Game.vision = null
		foe.model.voyager_id = "keel"
	# A recall channel lasts as long as the recall, and never gives away an
	# enemy who went into the fog while it plays.
	for f in VoyagerMoments.CHANNELS:
		var stream: AudioStream = load("res://audio/sfx/moments/chan_%s.wav" % f)
		_check(stream.get_length() / 1.07 >= ModeRules.new().recall_time - 0.05, "recall channel %s lasts the whole recall (%.1f s)" % [f, stream.get_length()])
	if foe != null:
		var chan := Audio.play_recall(foe, "chan", foe.global_position, "recall_start")
		_check(chan != null, "an enemy's recall in sight is heard")
		if chan != null:
			var loud := chan.volume_db
			Game.vision = Blind.new()
			Audio._watch_recalls()
			_check(chan.volume_db <= -80.0, "it goes silent when the enemy is in the fog")
			Game.vision = null
			Audio._watch_recalls()
			_check(is_equal_approx(chan.volume_db, loud), "and comes back when they are seen again")
			chan.free()
			Audio._watch_recalls()
			_check(Audio._recall_channels.is_empty(), "a stopped recall is forgotten")
	# A short channel (a pickup, a teleport) ends its sound with it, offline
	# and online.
	var me = Game.player
	for net in [false, true]:
		var how := "online" if net else "offline"
		var info := {"label": "Picking up", "dur": 0.3}
		if net:
			var ev := FxDirector.describe("channel_start", me, me.global_position, info)
			Audio.play_net_event(FxDirector.decode(FxDirector.encode(ev, func(_u) -> int: return 1), func(_id) -> Object: return me))
		else:
			Audio._on_fx("channel_start", me, me.global_position, info)
		_check(Audio.has_channel(me), "a short channel is heard " + how)
		await _wait(0.7)
		_check(not Audio.has_channel(me) and Audio._recall_channels.is_empty(), "and its sound ends with it " + how)


## Fog that hides every enemy.
class Blind:
	var serial := 1
	func is_visible_to(_team: int, _u) -> bool:
		return false
	func point_seen(_team: int, _p: Vector2) -> bool:
		return false
	func sight_sources(_team: int) -> Array:
		return []


func _enemy():
	for u in Game.units:
		if u.is_champion and u.team != Game.player.team:
			return u
	return null


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
