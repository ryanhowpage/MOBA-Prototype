class_name SnowPrints
extends MultiMeshInstance3D
## Footprints in The Spire's snow: each step a Voyager takes there leaves a
## print for a few seconds. Presentation only.
##
## A print is laid when a foot of the model comes down (ChampionModel's gait),
## where it comes down, and the shader shows it only where the deck's frost map
## has snow, so bare plating stays clean. Voyagers that fly leave none, and
## Rover leaves the track of its wheels.
##
## It gives nothing away: a step is only marked while the viewer sees the one
## who takes it (AbilityFx.viewer_sees), so prints lead to where somebody was
## last seen and no further. Decoys leave them like the Voyager they copy. The
## fog of war covers prints like the floor they are in.
##
## All prints are one draw, under every zone, warning and floor mark, and the
## node does nothing while nobody walks. One lives in each match on The Spire
## with a display (attach). Its own switch (Display.EFFECTS)
## or Map Atmosphere off stops it.

const SHADER := preload("res://visuals/shaders/snow_print.gdshader")
enum {BOOT, ROUND, TRACK}

## Prints at once: ten Voyagers walking for LIFE seconds. Then the oldest goes.
const MAX_PRINTS := 256
const LIFE := 6.0
## Over the deck, under floor marks and the brush.
const HEIGHT := 0.03
## Prints are drawn this much bigger than the foot, to read from the match camera.
const BOLD := 1.5
## Voyagers whose feet, if any, never touch the floor.
const FLIERS: Array[String] = ["chorus", "comet", "lumen", "truss", "zerus"]
## Meters of track rolled out at a time.
const TRACK_STEP := 0.5
const TRACK_HALF := 0.34
## Walkers are looked for this often (s).
const LOOK := 0.25

## Tests build it headless when this is true.
static var force := false


class Walker:
	var unit
	var step := 0
	var last := Vector3.ZERO


var _walkers := {}  # instance id -> Walker
var _until_look := 0.0
var _now := 0.0
var _next := 0
## When the newest print is gone.
var _busy_until := 0.0
var _mat := ShaderMaterial.new()


static func attach(world: Node) -> SnowPrints:
	if not force and (not Game.presentation or not AbilityFx.enabled()):
		return null
	if Game.map_id != MatchSetup.MAP_SPIRE:
		return null
	var s := SnowPrints.new()
	world.add_child(s)
	return s


func _init() -> void:
	name = "SnowPrints"
	var quad := PlaneMesh.new()
	quad.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MAX_PRINTS
	_mat.shader = SHADER
	_mat.set_shader_parameter("frost_map", SpireLook.FROST_MAP)
	_mat.set_shader_parameter("frost_size", SpireLook.plate_size(LaneMap.HALF))
	_mat.set_shader_parameter("snow_col", SpireLook.FROST)
	_mat.set_shader_parameter("deck_col", SpireLook.DECK)
	# Drawn before floor marks and every other effect on the floor, and before the fog.
	_mat.render_priority = -2
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-LaneMap.HALF.x, -1, -LaneMap.HALF.y) * 1.2, Vector3(LaneMap.HALF.x, 1, LaneMap.HALF.y) * 2.4)
	clear()


func _ready() -> void:
	# After the models have been posed this frame.
	process_priority = 103
	Display.map_atmosphere_changed.connect(_on_setting.unbind(1))
	Display.effect_changed.connect(_on_setting.unbind(2))
	_on_setting()


func _on_setting() -> void:
	_set_on(Display.map_effect("snow_prints"))


func _set_on(on: bool) -> void:
	set_process(on)
	if not on:
		clear()


## Smooths the snow over at once (a replay jumped to another moment).
func clear() -> void:
	for i in MAX_PRINTS:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_walkers.clear()
	_until_look = 0.0
	_now = 0.0
	_next = 0
	_busy_until = 0.0
	visible = false


func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK
		_look()
	for id: int in _walkers.keys():
		var w: Walker = _walkers[id]
		if not is_instance_valid(w.unit) or not is_instance_valid(w.unit.model):
			_walkers.erase(id)
			continue
		# Between two steps there is nothing to lay, and nothing to ask.
		if _step_of(w.unit.model) == w.step and w.unit.model.voyager_id != "rover":
			continue
		if _walks(w.unit):
			_follow(w)
		else:
			_walkers.erase(id)
	if visible:
		_now += delta
		_mat.set_shader_parameter("now", _now)
		if _now >= _busy_until:
			visible = false
			_now = 0.0


func _look() -> void:
	for u in Game.units:
		if is_instance_valid(u) and not _walkers.has(u.get_instance_id()) and _walks(u):
			var w := Walker.new()
			w.unit = u
			w.step = _step_of(u.model)
			w.last = u.global_position
			_walkers[u.get_instance_id()] = w


## Whether `u` is a Voyager (or a copy of one) on its feet that the viewer sees.
static func _walks(u) -> bool:
	if not (u is Champion or u is Decoy) or not u.alive or u.model == null or u.model.voyager_id in FLIERS:
		return false
	if u.global_position.y > 0.3 or not AbilityFx.viewer_sees(u) or not u.model.visible:
		return false
	return not (u is Champion and (u.jump_time > 0.0 or u.hidden_in_peak_drop()))


## Which foot stands now: 0 the left (ChampionModel.leg_pose(0.0)), 1 the right.
static func _step_of(m: ChampionModel) -> int:
	return floori(fposmod(m.gait_phase + PI * 0.5, TAU) / PI)


func _follow(w: Walker) -> void:
	var m: ChampionModel = w.unit.model
	var at: Vector3 = w.unit.global_position
	var ahead := Vector3(sin(w.unit.rotation.y), 0.0, cos(w.unit.rotation.y))
	if m.voyager_id == "rover":
		var moved := Vector3(at.x - w.last.x, 0.0, at.z - w.last.z)
		if moved.length() >= TRACK_STEP:
			# Not across a blink or a dash.
			if moved.length() < TRACK_STEP * 2.0:
				_lay(TRACK, (at + w.last) * 0.5, moved.normalized(), Vector2(TRACK_HALF + 0.1, moved.length() * 0.5), 1.0)
			w.last = at
		return
	var step := _step_of(m)
	if step == w.step:
		return
	w.step = step
	var side := 1.0 if step == 0 else -1.0
	var out := Vector3(ahead.z, 0.0, -ahead.x)
	var leg := m.leg_l if step == 0 else m.leg_r
	var wide := clampf(absf((leg.global_position - at).dot(out)), 0.1, 0.45) if is_instance_valid(leg) else 0.2
	var foot := at + ahead * (m.step_length() * 0.5) + out * (wide * side)
	if m.voyager_id == "geyser":
		_lay(ROUND, foot + out * (0.3 * side), ahead, Vector2(0.13, 0.13) * BOLD, side)
		return
	# Broad stances belong to heavy Voyagers with big boots.
	var half := clampf(wide * 0.42, 0.075, 0.14) * BOLD
	_lay(BOOT, foot, ahead, Vector2(half, half * 2.1), side)


func _lay(kind: int, at: Vector3, ahead: Vector3, half: Vector2, side: float) -> void:
	# Waves keep the lane's plating clean.
	for l in Game.lanes:
		if l.distance_to(at) < l.width * 0.5:
			return
	visible = true
	var turn := Basis(Vector3.UP, atan2(ahead.x, ahead.z))
	multimesh.set_instance_transform(_next, Transform3D(turn.scaled_local(Vector3(half.x, 1.0, half.y)), Vector3(at.x, HEIGHT, at.z)))
	multimesh.set_instance_custom_data(_next, Color(kind, side, _now, LIFE))
	_next = (_next + 1) % MAX_PRINTS
	_busy_until = _now + LIFE
