class_name WorldHums
extends Node
## The quiet running noise of the big things on a map: the Salvage Hauler's
## and the Salvage drones' propellers, a lane gate's light bar and the Core. A child
## of Audio, next to BodySounds (which does the same for Voyagers), with its
## own few players so it never takes a Voyager's hum away.
##
## It only looks at which units exist and where they are, so it needs no
## network messages. Only the nearest few to the middle of the screen are
## heard, and only while the viewer's team can see them.

const HUMS := 3
## How far from the middle of the screen they are heard (meters).
const REACH := 16.0
const HUM_DB := -19.0
const FADE_DB_PER_S := 90.0
const SILENT_DB := HUM_DB - 40.0
const SCAN_EVERY := 0.25

var _scan_left := 0.0
var _hums: Array[AudioStreamPlayer3D] = []
var _hum_of: Array = []  # the unit each player follows, or null


## The loop `u` makes while it stands or flies, or "" (tools/sfx_gen/kits/).
static func sound_of(u) -> String:
	# Online, the neutral Hauler is a plain Monster that carries the model id.
	if u is AlliedHauler or NpcFx.model_of(u) == "salvage_hauler":
		return "bodies/npc_salvage_hauler_loop"
	if u is SalvageDrone:
		return "bodies/npc_salvage_drone_loop"
	if u is LaneGate:
		return "bodies/npc_lane_gate_loop"
	if u is CoreStructure:
		return "bodies/npc_core_loop"
	return ""


func _ready() -> void:
	for i in HUMS:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.unit_size = Audio.NEAR_DISTANCE
		p.max_distance = Audio.MAX_DISTANCE
		p.panning_strength = 0.7
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p)
		_hums.append(p)
		_hum_of.append(null)


func _process(delta: float) -> void:
	if not Audio.enabled:
		# The loops never end by themselves.
		for i in HUMS:
			_hum_of[i] = null
			_hums[i].stop()
		return
	_scan_left -= delta
	if _scan_left <= 0.0:
		_scan_left = SCAN_EVERY
		_scan()
	for i in HUMS:
		_follow(i, delta)


func _audible(u) -> bool:
	return is_instance_valid(u) and u.alive and u.is_visible_in_tree() and Audio.hears(u)


func _scan() -> void:
	var here: Vector3 = Audio.listener_position()
	var reach := minf(REACH, Audio.cull_distance)
	var near := []
	for u in Game.units:
		if is_instance_valid(u) and sound_of(u) != "" and _audible(u) and Game.flat_dist(here, u.global_position) <= reach:
			near.append(u)
	near.sort_custom(func(a, b) -> bool: return Game.flat_dist(here, a.global_position) < Game.flat_dist(here, b.global_position))
	near.resize(mini(near.size(), HUMS))
	# A hum stays on its own player for as long as its unit is near.
	for i in HUMS:
		if not is_instance_valid(_hum_of[i]) or not near.has(_hum_of[i]):
			_hum_of[i] = null
		else:
			near.erase(_hum_of[i])
	for i in HUMS:
		if _hum_of[i] == null and not near.is_empty() and not _hums[i].playing:
			_start(i, near.pop_front())


func _start(i: int, u) -> void:
	var sound := sound_of(u)
	var stream := Audio.take_of(sound)
	if stream == null:
		return
	_hum_of[i] = u
	var p := _hums[i]
	p.stream = stream
	p.volume_db = SILENT_DB
	p.global_position = u.global_position + Vector3.UP
	# Two of a kind don't hum in step.
	p.play(randf() * stream.get_length())
	Audio.played.emit(sound)


## Follows its unit, fading in while it is heard and out (then stopping) as
## soon as it is gone, dead or in the fog.
func _follow(i: int, delta: float) -> void:
	var p := _hums[i]
	if not p.playing:
		return
	var u = _hum_of[i]
	if _audible(u):
		p.global_position = u.global_position + Vector3.UP
		p.volume_db = move_toward(p.volume_db, HUM_DB, FADE_DB_PER_S * delta)
		return
	p.volume_db -= FADE_DB_PER_S * 2.0 * delta
	if p.volume_db < SILENT_DB:
		p.stop()
		_hum_of[i] = null
