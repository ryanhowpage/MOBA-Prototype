extends Node
## Headless test for the world and menu sounds (tools/sfx_gen/world.py and kits/maps.py):
##   godot --headless --path . res://tests/world_sounds_smoke.tscn
## Turns Audio on (headless runs use the dummy audio driver) and checks:
## every file loads and has a MIX row; the four beds import as forward loops;
## each map's atmosphere starts its own ambient bed, Settings > Map
## Atmosphere stops and restarts it, and freeing the map stops it (an old map
## leaving never stops the next one's bed, same map included); a bed
## stopped mid fade-in fades out and is freed; a crumbling tower plays the
## crumble, then the settle once its first chunk lands; the 3D main menu hums
## while it shows, plays the swap whoosh on a swap and goes quiet when hidden
## or closed; a Voyager arriving on the select pedestal plays the reveal, at
## most once per REVEAL_SOUND_GAP_MS. Also prints what a playing bed costs
## the audio thread (INFO line).
## Settings saved during the run go to a scratch file. Prints PASS/FAIL
## lines; exits 1 on any failure.

const PRIME: MapLayout = preload("res://data/map/three_lane.tres")
const DELTA: TriangleLayout = preload("res://data/map/triangle.tres")
const LOOPS := ["world/atmo_prime", "world/atmo_delta", "world/atmo_spire", "world/menu_gate_hum"]
const SHOTS := ["world/rubble_crumble", "world/rubble_settle", "world/menu_swap", "world/pedestal_reveal"]

var _failures := 0
var _heard: Array[String] = []


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _start() -> void:
	reparent(get_tree().root)
	get_tree().create_timer(90.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	var old_path := Display.settings_path
	var scratch := "user://world-sounds-smoke-%d.cfg" % Time.get_ticks_usec()
	Display.settings_path = scratch
	var saved_atmo := Display.map_atmosphere
	var was_enabled := Audio.enabled
	Audio.enabled = true
	Audio.cull_distance = 100000.0
	Audio.played.connect(func(s: String) -> void: _heard.append(s))
	_files()
	MapAtmosphere.force = true
	for map in [MatchSetup.MAP_PRIME, MatchSetup.MAP_DELTA, MatchSetup.MAP_SPIRE]:
		await _map(map)
	await _handover()
	await _bench()
	MapAtmosphere.force = false
	await _rubble()
	await _pedestal()
	await _menu()
	Audio.enabled = was_enabled
	Display.map_atmosphere = saved_atmo
	Display.settings_path = old_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(scratch))
	_finish()


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _files() -> void:
	for s in LOOPS + SHOTS:
		var st := Audio._sfx(s)
		_check(st != null, "%s loads" % s)
		_check(Audio.MIX.has(s), "%s has a MIX row" % s)
		if st is AudioStreamWAV and s in LOOPS:
			_check((st as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s loops (import loop_mode=2)" % s)
			_check(absf(st.get_length() - (8.0 if s == "world/menu_gate_hum" else 25.4)) < 0.01, "%s is a whole loop (%.2f s)" % [s, st.get_length()])
		elif st is AudioStreamWAV:
			_check((st as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_DISABLED and st.get_length() < 4.0, "%s is a short one-shot" % s)


func _build(map: String) -> Node3D:
	Game.reset()
	Game.team_count = 3 if map == MatchSetup.MAP_DELTA else 2
	var world := Node3D.new()
	get_tree().root.add_child(world)
	Game.world = world
	Game.map_id = map
	return world


func _attach(world: Node3D, map: String) -> MapAtmosphere:
	var info: Dictionary
	var river := 0.0
	match map:
		MatchSetup.MAP_PRIME:
			info = ThreeLaneMap.build(world, PRIME)
			river = PRIME.river_width * 0.5
		MatchSetup.MAP_DELTA:
			info = TriangleMap.build(world, DELTA)
		_:
			info = LaneMap.build(world)
	Display.map_atmosphere = true
	return MapAtmosphere.attach(world, map, info, river)


func _map(map: String) -> void:
	var world := _build(map)
	var a := _attach(world, map)
	await _frames(2)
	var want: String = MapAtmosphere.THEMES[map].sound
	_check(Audio.loop_sound(MapAtmosphere.AMBIENCE_SLOT) == want, "%s: its own ambient bed plays (%s)" % [map, Audio.loop_sound(MapAtmosphere.AMBIENCE_SLOT)])
	var p: AudioStreamPlayer = Audio._loops.get(MapAtmosphere.AMBIENCE_SLOT)
	_check(p != null and p.playing and p.bus == "SFX", "%s: the bed is one playing player on the SFX bus" % map)
	Display.set_map_atmosphere(false)
	_check(Audio.loop_sound(MapAtmosphere.AMBIENCE_SLOT) == "", "%s: Map Atmosphere off stops the bed" % map)
	Display.set_map_atmosphere(true)
	_check(Audio.loop_sound(MapAtmosphere.AMBIENCE_SLOT) == want, "%s: Map Atmosphere on starts it again" % map)
	world.free()
	_check(Audio.loop_sound(MapAtmosphere.AMBIENCE_SLOT) == "", "%s: leaving the map stops the bed" % map)
	await get_tree().create_timer(1.0).timeout
	_check(Audio.find_children("Loop_*", "AudioStreamPlayer", false, false).is_empty(), "%s: faded-out beds are freed" % map)


## The next map's atmosphere attaching before the old one leaves keeps its
## bed, on another map and on the same map (a rematch, where the slot's
## player is reused).
func _handover() -> void:
	for pair in [[MatchSetup.MAP_SPIRE, MatchSetup.MAP_PRIME], [MatchSetup.MAP_PRIME, MatchSetup.MAP_PRIME]]:
		var w1 := _build(pair[0])
		_attach(w1, pair[0])
		await _frames(1)
		var w2 := Node3D.new()
		get_tree().root.add_child(w2)
		Game.map_id = pair[1]
		_attach(w2, pair[1])
		await _frames(1)
		w1.free()
		var want: String = MapAtmosphere.THEMES[pair[1]].sound
		_check(Audio.loop_sound(MapAtmosphere.AMBIENCE_SLOT) == want, "%s -> %s: the old map leaving doesn't stop the next map's bed" % pair)
		w2.free()
		_check(Audio.loop_sound(MapAtmosphere.AMBIENCE_SLOT) == "", "%s -> %s: the next map leaving stops it" % pair)
	# A bed stopped while it is still fading in fades out and is freed (the
	# fade-in doesn't keep raising it).
	var p := Audio.play_loop("fade_test", "world/atmo_spire", "SFX", 3.0, self)
	await get_tree().create_timer(0.2).timeout
	var mid := p.volume_db
	Audio.stop_loop("fade_test", 0.3, self)
	await get_tree().create_timer(0.15).timeout
	_check(is_instance_valid(p) and p.volume_db < mid, "a bed stopped mid fade-in fades down (%.1f -> %.1f dB)" % [mid, p.volume_db if is_instance_valid(p) else -99.0])
	await get_tree().create_timer(0.4).timeout
	_check(not is_instance_valid(p), "and is freed")


## CPU cost of a playing bed: decodes and resamples a whole 16 s loop the
## way the audio thread does (AudioStreamPlayback.mix_audio, 512 frames at a
## time at 44.1 kHz) and prints the share of one core it takes while playing.
func _bench() -> void:
	var pb := Audio._sfx("world/atmo_prime").instantiate_playback()
	pb.start(0.0)
	var t := Time.get_ticks_usec()
	var done := 0
	while done < 44100 * 16:
		pb.mix_audio(1.0, 512)
		done += 512
	var pct := (Time.get_ticks_usec() - t) / 1000.0 / 16000.0 * 100.0
	print("INFO  a playing ambient bed costs %.3f%% of one core (audio thread)" % pct)
	_check(pct < 2.0, "a bed costs under 2%% of a core (%.3f%%)" % pct)


func _rubble() -> void:
	var world := _build(MatchSetup.MAP_SPIRE)
	var t := Tower.new()
	t.configure(0, 0)
	t.team_color = Game.team_color(0)
	world.add_child(t)
	t.global_position = Vector3(4, 0, 2)
	_heard.clear()
	var d := StructureDebris.crumble(world, t)
	_check(d != null and "world/rubble_crumble" in _heard, "a crumbling tower plays the crumble")
	_check(not "world/rubble_settle" in _heard, "the settle waits for the chunks to land")
	var tt := 0.0
	while is_instance_valid(d) and not d.settled and tt < 6.0:
		d._process(1.0 / 30.0)
		tt += 1.0 / 30.0
	_check(_heard.count("world/rubble_settle") == 1, "the settle plays once when the chunks land (%d)" % _heard.count("world/rubble_settle"))
	world.free()


func _pedestal() -> void:
	var ped := VoyagerPedestal.new()
	ped.size = Vector2(200, 170)
	get_tree().root.add_child(ped)
	await _frames(2)
	_heard.clear()
	VoyagerPedestal._last_reveal_ms = -100000
	ped.show_voyager(load("res://data/beepis.tres"))
	_check(_heard.count("world/pedestal_reveal") == 1, "a Voyager arriving on the pedestal plays the reveal")
	ped.show_voyager(load("res://data/keel.tres"))
	_check(_heard.count("world/pedestal_reveal") == 1, "a second arrival right after stays quiet (no chatter while hovering)")
	# Once the gap has passed (set back here so a slow model load can't shift it).
	VoyagerPedestal._last_reveal_ms = Time.get_ticks_msec() - VoyagerPedestal.REVEAL_SOUND_GAP_MS - 1
	ped.show_voyager(load("res://data/beepis.tres"))
	_check(_heard.count("world/pedestal_reveal") == 2, "the next arrival after the gap plays it again")
	ped.free()


func _menu() -> void:
	Display.menu_background = Display.MENU_BG_3D
	var scene := MenuScene3D.new()
	get_tree().root.add_child(scene)
	await get_tree().create_timer(1.0).timeout
	_check(Audio.loop_sound(MenuScene3D.HUM_SLOT) == "world/menu_gate_hum", "the 3D menu hums while it shows")
	var p: AudioStreamPlayer = Audio._loops.get(MenuScene3D.HUM_SLOT)
	_check(p != null and p.bus == "UI", "the hum plays on the UI bus")
	_heard.clear()
	scene.next_hero()
	_check("world/menu_swap" in _heard, "a Voyager swap plays the whoosh")
	scene.hide()
	_check(Audio.loop_sound(MenuScene3D.HUM_SLOT) == "", "the hum stops while the menu scene is covered")
	_heard.clear()
	scene.next_hero()
	_check(not "world/menu_swap" in _heard, "no whoosh while the scene is hidden")
	scene.show()
	_check(Audio.loop_sound(MenuScene3D.HUM_SLOT) == "world/menu_gate_hum", "the hum comes back with the scene")
	# A new menu opening before the old one is freed keeps its hum.
	var scene2 := MenuScene3D.new()
	get_tree().root.add_child(scene2)
	await get_tree().create_timer(0.6).timeout
	scene.queue_free()
	await _frames(2)
	_check(Audio.loop_sound(MenuScene3D.HUM_SLOT) == "world/menu_gate_hum", "the old menu closing doesn't stop the new menu's hum")
	scene2.queue_free()
	await _frames(2)
	_check(Audio.loop_sound(MenuScene3D.HUM_SLOT) == "", "closing the menu stops the hum")
