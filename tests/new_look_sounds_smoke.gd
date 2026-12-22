extends Node
## Headless test for the new-look sounds (tools/sfx_gen/kits/):
##   godot --headless --path . res://tests/new_look_sounds_smoke.tscn
## Checks that every landing, impact, stun, fall and body sound a kit made is
## played by the event it belongs to, offline and online, that fog hides it,
## that extra takes rotate, that feet follow the walk and hums follow their
## Voyager and stop with it, and that the number of players stays capped.
## Exits 1 on any failure.

const NEW := ["cinder", "comet", "corona", "drogue", "equinox", "flashpoint", "glass", "hush", "keel", "mirage", "null", "orrery", "payload", "perihelion",
	"rime", "rover", "sable", "solstice", "spall", "summit", "tachyon", "umbra", "vesper", "vigil", "wane"]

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
	await _landings()
	await _impacts()
	_falls()
	await _bodies()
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
	_check(seen.size() == 3 and repeats == 0, "an attack rotates its three takes without repeats (%d takes, %d repeats)" % [seen.size(), repeats])
	# Voyagers that switch attacks (Zerus, Strafe, Sharkbite) play their
	# champions/ files, so a new attacks/ file of theirs would never be heard.
	for id in BodySounds.BODY:
		if ResourceLoader.exists("res://audio/sfx/attacks/%s_v2.wav" % id):
			_check(not Audio.ATTACK_VARIANTS.any(func(v) -> bool: return Audio._sfx("champions/%s_%s" % [id, v]) != null), "%s's new attack sound is the one that plays" % id)
	_check(Audio.take_of("champions/no_such_sound") == null, "a missing sound has no takes")
	_check(Audio.take_of("champions/ballast_q") != null, "an older sound with one take still plays")


func _landings() -> void:
	var p = Game.player
	for st in ["keel:E", "flashpoint:Q", "flashpoint:R", "rime:R", "summit:Q", "vesper:W", "solstice:W/night", "solstice:E", "corona:W", "corona:R", "wane:E", "hush:W", "hush:R",
			"null:R", "glass:E", "vigil:Q", "spall:R"]:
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
		await _wait(0.4)  # let the group's voices free up
	# A ring that is only drawn (a repulse's flash, an echo's warning) is quiet.
	_heard.clear()
	_ring(p, "keel:E", true).land()
	_check(_heard.is_empty(), "a drawn ring makes no landing sound %s" % [_heard])
	var server = load("res://net/dedicated_server.gd").new()
	var drawn := _ring(p, "ballast:Q", true)
	var real := _ring(p, "ballast:Q", false)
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
	_check(Audio._playing["ability_land"] <= 4 and Audio.voices() <= Audio.MAX_VOICES, "and the group stays capped (%d)" % Audio._playing["ability_land"])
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
	Audio.play_landing("ballast:Q", p.global_position)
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
	for st in ["comet:Q", "flashpoint:W", "rime:Q", "rover:Q", "perihelion:Q", "drogue:Q", "solstice:Q", "solstice:Q/night", "solstice:Q/dual", "orrery:W", "wane:Q", "hush:Q",
			"glass:Q", "glass:R", "sable:W", "vigil:E", "spall:Q"]:
		_heard.clear()
		Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": st, "x": foe.global_position.x, "z": foe.global_position.z})
		_check(_heard.has("champions/%s_impact" % st.replace(":", "_").replace("/", "_").to_lower()), "%s bursts on its target %s" % [st, _heard])
		await _wait(0.4)
	_heard.clear()
	Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": "hush:E", "x": 0.0, "z": 0.0})
	Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": "monolith:E", "x": 0.0, "z": 0.0})
	_check(_heard.is_empty(), "abilities without an impact stay as they were %s" % [_heard])
	# The center strip of Void Cut is Null's own sound, not Hush's.
	Audio.play_net_event({"e": "band_hit", "unit": foe, "st": "null:E", "x": 0.0, "z": 0.0})
	_check(_heard.has("champions/null_e_band") and not _heard.has("champions/hush_e_hit"), "Void Cut's strip bites with its own sound %s" % [_heard])
	_seasons()
	await _charged()
	Audio.play_stun(foe, "comet:R", foe.global_position)
	_check(_heard.has("champions/comet_r_stun"), "Long Burn's crash is its stun's sound %s" % [_heard])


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


## Void Edge and Breakwater charge an attack; only that attack has their hit.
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
			Audio.play_attack(p, false, charged, p.global_position)
			_check(_heard.has("champions/%s_w_impact" % id) == charged, "%s's %s attack %s" % [id, "charged" if charged else "plain", _heard])
		# Online your own swing is predicted, and the server's echo adds only this.
		_heard.clear()
		Audio.play_charged_hit(p, p.global_position)
		_check(_heard == ["ability_impact", "champions/%s_w_impact" % id], "%s's own charged hit online %s" % [id, _heard])
	p.data = was
	p.abilities = had


func _falls() -> void:
	var foe = _enemy()
	for id in NEW:
		_check(Audio._sfx("champions/%s_fall" % id) != null, "%s's body has a fall" % id)
	var was = foe.data
	foe.data = load("res://data/rime.tres")
	_heard.clear()
	Audio._on_unit_died(foe, null)
	_check(_heard.has("champions/rime_fall"), "a dying Voyager's gear drops %s" % [_heard])
	foe.data = was


func _bodies() -> void:
	var p = Game.player
	var b := Audio.bodies
	_check(b != null and b._pool.size() == BodySounds.WALKERS * 2 and b._hums.size() == BodySounds.HUMS, "body sounds use a fixed set of players")
	for f in DirAccess.get_files_at("res://entities/models"):
		var id := f.trim_suffix(".remap").trim_suffix(".gd")
		if ResourceLoader.exists("res://data/%s.tres" % id):
			_check(BodySounds.BODY.has(id), "%s has body sounds" % id)
	_check(BodySounds.has_hum("comet") and not BodySounds.has_hum("keel"), "a hum plays when its file exists")
	for id in BodySounds.BODY:
		for s in BodySounds.sounds_of(id):
			_check(Audio._sfx(s) != null, "%s's %s exists" % [id, s])
	# Footsteps wait while many sounds play, so stop what the checks above started.
	for c in Audio.get_children():
		if c.has_meta("mix_key"):
			c.queue_free()
	await _frames(2)
	Audio._listener.global_position = p.global_position
	Audio.set_process(false)  # keeps the ears on the player
	var m: ChampionModel = p.model
	b._scan()
	_check(b._walkers.any(func(w) -> bool: return w[0] == p), "the player's Voyager is a walker")
	b.set_process(false)
	# Both feet start where the cycle starts, wherever the idle body was.
	m.gait_phase = 0.0
	for w in b._walkers:
		if w[0] == p:
			w[1] = b._half(m)
	_heard.clear()
	m.stride_scale = 1.0
	var steps := 0
	for i in 200:
		m.gait_phase = fmod(TAU * 2.0 * i / 200.0, TAU)
		for w in b._walkers:
			if w[0] == p:
				b._walk(w)
	steps = _heard.count("bodies/step_heavy")
	_check(steps == 4, "two walk cycles make four footsteps (%d)" % steps)
	_check(_heard.count("bodies/move_chain") == steps, "Keel's chain swings with every step")
	_heard.clear()
	for i in 60:
		for w in b._walkers:
			b._walk(w)
	_check(_heard.is_empty(), "standing still is silent %s" % [_heard])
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
	# Fog: an enemy the viewer can't see makes no steps.
	m.voyager_id = "keel"
	var foe = _enemy()
	if foe.model != null:
		foe.model.voyager_id = "keel"
		foe.global_position = p.global_position + Vector3(2, 0, 0)
		b._scan()
		_check(b._walkers.any(func(w) -> bool: return w[0] == foe), "a visible enemy is heard walking")
		Game.vision = Blind.new()
		b._scan()
		_check(not b._walkers.any(func(w) -> bool: return w[0] == foe), "an enemy in the fog is not")
		Game.vision = null


## Fog that hides every enemy.
class Blind:
	var serial := 1
	func is_visible_to(_team: int, _u) -> bool:
		return false
	func point_seen(_team: int, _p: Vector2) -> bool:
		return false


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
