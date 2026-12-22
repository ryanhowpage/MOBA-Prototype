extends Node
## Headless test for the new-look sounds (tools/sfx_gen/kits/):
##   godot --headless --path . res://tests/new_look_sounds_smoke.tscn
## Checks that every landing, impact, stun, fall and body sound a kit made is
## played by the event it belongs to, offline and online, that fog hides it,
## that extra takes rotate, that feet follow the walk and hums follow their
## Voyager and stop with it, and that the number of players stays capped.
## Exits 1 on any failure.

const NEW := ["comet", "flashpoint", "keel", "rime"]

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
	_impacts()
	_falls()
	await _statuses()
	await _gear()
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
	for st in ["keel:E", "flashpoint:Q", "flashpoint:R", "rime:R"]:
		var own := "champions/%s_land" % st.replace(":", "_").to_lower()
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
		await _wait(0.15)
	# A ring that is only drawn (a repulse's flash, an echo's warning) is quiet.
	_heard.clear()
	_ring(p, "keel:E", true).land()
	_check(_heard.is_empty(), "a drawn ring makes no landing sound %s" % [_heard])
	var server = load("res://net/dedicated_server.gd").new()
	var drawn := _ring(p, "ballast:Q", true)
	var real := _ring(p, "ballast:Q", false)
	_check(not server._zone_effect(drawn).fx.has("lands") and server._zone_effect(real).fx.get("lands") == true, "the server tells clients which circles really land")
	drawn.queue_free()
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
	for st in ["comet:Q", "flashpoint:W", "rime:Q"]:
		_heard.clear()
		Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": st, "x": foe.global_position.x, "z": foe.global_position.z})
		_check(_heard == ["champions/%s_impact" % st.replace(":", "_").to_lower()] or _heard.has("champions/%s_impact" % st.replace(":", "_").to_lower()), "%s bursts on its target %s" % [st, _heard])
	_heard.clear()
	Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": "hush:E", "x": 0.0, "z": 0.0})
	Audio.play_net_event({"e": "ability_hit", "unit": foe, "st": "monolith:E", "x": 0.0, "z": 0.0})
	_check(_heard.is_empty(), "abilities without an impact stay as they were %s" % [_heard])
	Audio.play_stun(foe, "comet:R", foe.global_position)
	_check(_heard.has("champions/comet_r_stun"), "Long Burn's crash is its stun's sound %s" % [_heard])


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
	await _frames(1)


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
	Audio._listener.global_position = p.global_position
	Audio.set_process(false)  # keeps the ears on the player
	var m: ChampionModel = p.model
	b._scan()
	_check(b._walkers.any(func(w) -> bool: return w[0] == p), "the player's Voyager is a walker")
	b.set_process(false)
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
	# A recall channel lasts as long as the recall, and never gives away an
	# enemy who went into the fog while it plays.
	for f in VoyagerMoments.CHANNELS:
		var stream: AudioStream = load("res://audio/sfx/moments/chan_%s.wav" % f)
		_check(stream.get_length() / 1.07 >= Champion.RECALL_TIME - 0.05, "recall channel %s lasts the whole recall (%.1f s)" % [f, stream.get_length()])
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
