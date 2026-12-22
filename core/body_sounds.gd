class_name BodySounds
extends Node
## What Voyagers sound like up close: footsteps, the gear that moves with
## them, and the hum of fire, plasma or cold they carry. A child of Audio.
##
## Everything here is read from the models on screen (ChampionModel.gait_phase
## drives the feet), so it needs no network messages and is the same offline,
## online and in replays. A decoy has a model too, so it walks just as loudly
## as the Voyager it copies.
##
## Only the few Voyagers nearest the middle of the screen are heard, only
## while the viewer's team can see them, and the players are pooled: a full
## teamfight costs WALKERS * 2 + HUMS sounds at most, outside Audio's own
## voice limit so a footstep never pushes out an ability.

## Voyager id -> what it is made of. `step` and `move` are the shared sets
## bodies/step_<x> and bodies/move_<x> (tools/sfx_gen/kits/bodies.py), `pitch`
## the size of its feet (below 1 is bigger). Voyagers that float or roll leave
## `step` out. A hum needs no entry: a Voyager has one when the file
## bodies/<id>_loop.wav exists (its own kit makes it).
const BODY := {
	"accretor": {"step": "heavy", "move": "scrap", "pitch": 0.85},
	"airlock": {"step": "robot", "pitch": 0.95},
	"albedo": {"step": "heavy", "pitch": 1.05},
	"ansible": {"step": "robot", "move": "gear", "pitch": 1.12},
	"astronaut": {"step": "boot", "move": "hose"},
	"ballast": {"step": "mech", "pitch": 1.05},
	"beepis": {"step": "light", "move": "gear", "pitch": 1.1},
	"bivouac": {"step": "boot", "move": "coat", "pitch": 0.92},
	"bloom": {"step": "cloth", "move": "coat"},
	"breach": {"step": "heavy", "move": "gear", "pitch": 0.88},
	"bulkhead": {"step": "mech", "pitch": 0.84},
	"cadence": {"step": "cloth"},
	"capcom": {"step": "boot", "move": "gear", "pitch": 1.05},
	"chorus": {},
	"cinder": {"step": "light"},
	"coil": {"step": "heavy", "move": "scrap", "pitch": 0.95},
	"comet": {},
	"cordon": {"step": "heavy", "move": "gear"},
	"corona": {"step": "cloth", "move": "coat"},
	"corvid": {"step": "light", "move": "gear", "pitch": 1.05},
	"coupler": {"step": "mech", "move": "chain", "pitch": 0.86},
	"crucible": {"step": "heavy", "move": "gear", "pitch": 0.9},
	"drogue": {"step": "boot", "move": "gear", "pitch": 0.95},
	"drone_druid": {"step": "cloth", "move": "coat", "pitch": 0.95},
	"drydock": {"step": "mech", "move": "chain", "pitch": 0.92},
	"epoch": {"step": "cloth", "move": "brass"},
	"equinox": {"step": "light", "move": "brass", "pitch": 0.94},
	"ferrite": {"step": "stone", "pitch": 0.9},
	"flashpoint": {"step": "boot", "move": "hose"},
	"flyby": {"step": "light", "move": "gear", "pitch": 1.08},
	"gemini": {"step": "boot", "move": "hose", "pitch": 0.9},
	"geyser": {"step": "claw"},
	"glass": {"step": "light"},
	"goobler": {"step": "boot", "move": "gear"},
	"gyre": {"step": "cloth", "move": "coat", "pitch": 0.9},
	"hawser": {"step": "boot", "move": "chain", "pitch": 1.05},
	"hush": {"step": "light", "move": "gear", "pitch": 1.08},
	"ion": {"step": "light", "move": "coat"},
	"keel": {"step": "heavy", "move": "chain", "pitch": 0.94},
	"kessler": {"step": "boot", "move": "scrap", "pitch": 1.05},
	"kite": {"step": "light", "move": "gear", "pitch": 1.1},
	"klaxon": {"step": "mech", "pitch": 0.95},
	"lagrange": {"step": "heavy", "move": "gear"},
	"launchpad": {"step": "mech", "move": "gear", "pitch": 0.78},
	"lodestar": {"step": "robot", "move": "coat", "pitch": 0.9},
	"lumen": {},
	"magnetar": {"step": "boot", "move": "coat"},
	"meridian": {"step": "boot", "move": "gear"},
	"mirage": {"step": "cloth", "move": "coat", "pitch": 1.08},
	"monolith": {"step": "stone", "pitch": 0.78},
	"null": {"step": "light", "pitch": 0.95},
	"oort": {"step": "ice", "move": "chain", "pitch": 0.95},
	"orrery": {"step": "robot", "move": "brass", "pitch": 1.15},
	"parsec": {"step": "heavy", "move": "gear", "pitch": 1.1},
	"payload": {"step": "boot", "move": "gear", "pitch": 1.05},
	"perihelion": {"step": "heavy", "pitch": 1.08},
	"photon": {"step": "boot", "move": "coat", "pitch": 1.08},
	"quasar": {"step": "cloth", "move": "coat"},
	"redshift": {"step": "light", "pitch": 1.12},
	"regolith": {"step": "mech", "pitch": 0.82},
	"rime": {"step": "ice", "pitch": 0.9},
	"rivet": {"step": "heavy", "move": "gear"},
	"roche": {"step": "light", "pitch": 0.92},
	"rover": {},
	"sable": {"step": "light", "move": "coat"},
	"salvor": {"step": "heavy", "move": "chain", "pitch": 1.02},
	"sapper": {"step": "boot", "move": "gear", "pitch": 0.94},
	"sharkbite": {"step": "robot"},
	"shear": {"step": "boot", "move": "gear"},
	"solstice": {"step": "cloth"},
	"spall": {"step": "boot", "move": "hose", "pitch": 0.96},
	"stowaway": {"step": "light", "move": "gear", "pitch": 1.05},
	"strafe": {"step": "boot", "move": "gear", "pitch": 1.08},
	"summit": {"step": "boot", "move": "chain"},
	"tachyon": {"step": "light", "move": "coat", "pitch": 1.04},
	"torque": {"step": "mech", "move": "chain"},
	"truss": {},
	"umbra": {"step": "heavy", "move": "coat", "pitch": 0.95},
	"vela": {"step": "light", "move": "coat", "pitch": 1.05},
	"vesper": {"step": "boot", "move": "gear"},
	"vigil": {"step": "stone", "pitch": 1.1},
	"wane": {"step": "cloth", "move": "coat"},
	"zerus": {"move": "coat"},
}

const WALKERS := 4
const HUMS := 3
## How far from the middle of the screen steps and hums are heard (meters).
const REACH := 15.0
## With this many sounds already playing the steps drop out: nobody hears
## feet in a teamfight, and it stays clear.
const BUSY_VOICES := 18
const STEP_DB := -23.0
const MOVE_DB := -28.0
const HUM_DB := -23.0
const FADE_DB_PER_S := 90.0
const SCAN_EVERY := 0.25

var _scan_left := 0.0
var _walkers: Array = []  # [unit, last half-cycle of its walk]
var _pool: Array[AudioStreamPlayer3D] = []
var _next := 0
var _hums: Array[AudioStreamPlayer3D] = []
var _hum_of: Array = []  # the unit each hum player follows, or null


## Every sound file `id` uses here, for the loading screen to warm.
static func sounds_of(id: String) -> Array:
	var b: Dictionary = BODY.get(id, {})
	var out := []
	for part in ["step", "move"]:
		if b.has(part):
			out.append("bodies/%s_%s" % [part, b[part]])
	if has_hum(id):
		out.append(_hum_file(id))
	return out


static func _hum_file(id: String) -> String:
	return "bodies/%s_loop" % id


static func has_hum(id: String) -> bool:
	return Audio._sfx(_hum_file(id)) != null


func _ready() -> void:
	for i in WALKERS * 2:
		_pool.append(_player())
	for i in HUMS:
		_hums.append(_player())
		_hum_of.append(null)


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
	for w in _walkers:
		_walk(w)
	for i in HUMS:
		_hum(i, delta)


## Sound was turned off: the hums loop, so they have to be stopped.
func _silence() -> void:
	_walkers.clear()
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
	var was := {}
	for w in _walkers:
		if is_instance_valid(w[0]):
			was[w[0]] = w[1]
	_walkers.clear()
	var hum := []
	for u in near:
		var b: Dictionary = BODY[u.model.voyager_id]
		if (b.has("step") or b.has("move")) and _walkers.size() < WALKERS:
			_walkers.append([u, was.get(u, _half(u.model))])
		if hum.size() < HUMS and has_hum(u.model.voyager_id):
			hum.append(u)
	# A hum stays on its own player for as long as its Voyager is near.
	for i in HUMS:
		if _hum_of[i] != null and (not is_instance_valid(_hum_of[i]) or not hum.has(_hum_of[i])):
			_hum_of[i] = null
		hum.erase(_hum_of[i])
	for i in HUMS:
		if _hum_of[i] == null and not hum.is_empty() and not _hums[i].playing:
			_hum_of[i] = hum.pop_front()
			_start_hum(i)


## `u`'s model if it is a living, drawn Voyager body with sounds, else null.
func _body(u) -> ChampionModel:
	var m = u.get("model")
	if not m is ChampionModel or not is_instance_valid(m) or not BODY.has(m.voyager_id):
		return null
	return m if u.alive and not m.dying and m.is_visible_in_tree() else null


## Which half of its walk a model is in. A foot lands each time it changes
## (ChampionModel.leg_pose: at a quarter and three quarters of the cycle).
func _half(m: ChampionModel) -> int:
	return int(fposmod(m.gait_phase - PI * 0.5, TAU) >= PI)


func _walk(w: Array) -> void:
	var u = w[0]
	if not is_instance_valid(u) or _body(u) == null:
		return
	var half := _half(u.model)
	if half == w[1]:
		return
	w[1] = half
	if u.model.stride_scale < 0.2 or Audio.voices() > BUSY_VOICES or not Audio.hears(u):
		return
	var b: Dictionary = BODY[u.model.voyager_id]
	var pitch: float = b.get("pitch", 1.0)
	# A slow walk sets the feet down softly.
	var soft := linear_to_db(clampf(u.model.stride_scale, 0.35, 1.1))
	if b.has("step"):
		_play("bodies/step_" + b.step, u.global_position, STEP_DB + soft, pitch)
	if b.has("move"):
		_play("bodies/move_" + b.move, u.global_position + Vector3.UP, MOVE_DB + soft, pitch)


func _play(sound: String, pos: Vector3, volume_db: float, pitch: float) -> void:
	var stream := Audio.take_of(sound)
	if stream == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = stream
	p.volume_db = volume_db + randf_range(-1.5, 1.0)
	p.pitch_scale = pitch * randf_range(0.95, 1.05)
	p.global_position = pos
	p.play()
	Audio.played.emit(sound)


func _start_hum(i: int) -> void:
	var u = _hum_of[i]
	var sound := _hum_file(u.model.voyager_id)
	var p := _hums[i]
	p.stream = Audio.take_of(sound)
	if p.stream == null:
		_hum_of[i] = null
		return
	p.volume_db = HUM_DB - 40.0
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
		p.global_position = u.global_position + Vector3.UP
		p.volume_db = move_toward(p.volume_db, HUM_DB, FADE_DB_PER_S * delta)
		return
	p.volume_db -= FADE_DB_PER_S * 2.0 * delta
	if p.volume_db < HUM_DB - 40.0:
		p.stop()
		_hum_of[i] = null
