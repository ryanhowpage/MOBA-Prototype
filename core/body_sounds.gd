class_name BodySounds
extends Node
## The quiet hum of fire, plasma or cold some Voyagers carry. A child of Audio.
## Walking itself is silent: no footsteps, no rattling gear.
##
## It only looks at the models on screen, so it needs no network messages and
## is the same offline, online and in replays. A decoy has a model too, so it
## hums just as loudly as the Voyager it copies.
##
## Only the few Voyagers nearest the middle of the screen are heard, only
## while the viewer's team can see them, and the players are pooled, outside
## Audio's own voice limit, so a hum never pushes out an ability.
##
## A Voyager has a hum when the file bodies/<id>_loop.wav exists (its own kit
## in tools/sfx_gen/kits/ makes it). A higher tier skin may bring its own,
## bodies/<skin>_loop.wav, and its kit may set `hum_at_rest`: heard only while
## the Voyager stands still.

const HUMS := 3
## How far from the middle of the screen hums are heard (meters).
const REACH := 15.0
const HUM_DB := -23.0
const FADE_DB_PER_S := 90.0
const SCAN_EVERY := 0.25

var _scan_left := 0.0
var _hums: Array[AudioStreamPlayer3D] = []
var _hum_of: Array = []  # the unit each hum player follows, or null
var _hum_name: Array = []  # the sound each hum player plays
var _still: Array[float] = []  # how long each of them has stood still


static func _hum_file(id: String) -> String:
	return "bodies/%s_loop" % id


## The hum of `model` as it is now: its skin's own (skins/<skin>_loop, and
## _loop_2 and _loop_3 for a Flagship's later forms, or bodies/<skin>_loop), else
## its Voyager's.
static func _hum_of_model(model: ChampionModel) -> String:
	if model.skin_id != "":
		for f in range(model.form, 0, -1):
			var own := "skins/%s_loop%s" % [model.skin_id, "" if f == 1 else "_%d" % f]
			if Audio._sfx(own) != null:
				return own
	return _hum_file(_voice(model))


static func has_hum(id: String) -> bool:
	return Audio._sfx(_hum_file(id)) != null


## Whose hum model `m` has: its skin's, else its Voyager's.
static func _voice(m: ChampionModel) -> String:
	return m.skin_id if m.skin_id != "" and has_hum(m.skin_id) else m.voyager_id


static func _rests(m: ChampionModel) -> bool:
	var kit := SkinKit.of(m.skin_id) if _voice(m) == m.skin_id else null
	return kit != null and kit.get("hum_at_rest") == true


func _ready() -> void:
	for i in HUMS:
		_hums.append(_player())
		_hum_of.append(null)
		_hum_name.append("")
		_still.append(0.0)


func _player() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size = Audio.NEAR_DISTANCE
	p.max_distance = Audio.MAX_DISTANCE
	p.panning_strength = 0.7
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(p)
	return p


func _process(delta: float) -> void:
	if not Audio.enabled:
		_silence()
		return
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = SCAN_EVERY
		_scan()
	for i in HUMS:
		_hum(i, delta)


## Sound was turned off: the hums loop, so they have to be stopped.
func _silence() -> void:
	_scan_left = 0.0
	for i in HUMS:
		_hum_of[i] = null
		if _hums[i].playing:
			_hums[i].stop()


## Picks who is heard: the nearest Voyagers in reach that the viewer sees.
func _scan() -> void:
	var here: Vector3 = Audio.listener_position()
	var near := []
	for u in Game.units:
		if is_instance_valid(u) and _body(u) != null and Game.flat_dist(here, u.global_position) <= minf(REACH, Audio.cull_distance) and Audio.hears(u):
			near.append(u)
	near.sort_custom(func(a, b) -> bool: return Game.flat_dist(here, a.global_position) < Game.flat_dist(here, b.global_position))
	var hum := []
	for u in near:
		if hum.size() < HUMS and Audio._sfx(_hum_of_model(u.model)) != null:
			hum.append(u)
	# A hum stays on its own player for as long as its Voyager is near and
	# keeps its form: a new form's hum starts on another while this one fades.
	for i in HUMS:
		if _hum_of[i] != null and (not is_instance_valid(_hum_of[i]) or not hum.has(_hum_of[i]) or _hum_name[i] != _hum_of_model(_hum_of[i].model)):
			_hum_of[i] = null
		hum.erase(_hum_of[i])
	for i in HUMS:
		if _hum_of[i] == null and not hum.is_empty() and not _hums[i].playing:
			_hum_of[i] = hum.pop_front()
			_start_hum(i)


## `u`'s model if it is a living, drawn Voyager body, else null.
func _body(u) -> ChampionModel:
	var m = u.get("model")
	if not m is ChampionModel or not is_instance_valid(m):
		return null
	return m if u.alive and not m.dying and m.is_visible_in_tree() else null


func _start_hum(i: int) -> void:
	var u = _hum_of[i]
	var sound := _hum_of_model(u.model)
	_hum_name[i] = sound
	var p := _hums[i]
	p.stream = Audio.take_of(sound)
	if p.stream == null:
		_hum_of[i] = null
		return
	p.volume_db = HUM_DB - 40.0
	_still[i] = 0.0
	p.global_position = u.global_position + Vector3.UP
	# Two of the same Voyager don't hum in step.
	p.play(randf() * p.stream.get_length())
	Audio.played.emit(sound)


## Follows its Voyager, fading in while it is heard and out (then stopping)
## as soon as it is gone, dead or in the fog.
func _hum(i: int, delta: float) -> void:
	var p := _hums[i]
	if not p.playing:
		return
	var u = _hum_of[i]
	var on: bool = is_instance_valid(u) and _body(u) != null and Audio.hears(u)
	if on:
		var here: Vector3 = u.global_position + Vector3.UP
		_still[i] = 0.0 if p.global_position.distance_to(here) > 0.5 * delta else _still[i] + delta
		p.global_position = here
		var hushed: bool = _rests(u.model) and _still[i] < 0.4
		p.volume_db = move_toward(p.volume_db, HUM_DB - (40.0 if hushed else 0.0), FADE_DB_PER_S * delta)
		return
	p.volume_db -= FADE_DB_PER_S * 2.0 * delta
	if p.volume_db < HUM_DB - 40.0:
		p.stop()
		_hum_of[i] = null
