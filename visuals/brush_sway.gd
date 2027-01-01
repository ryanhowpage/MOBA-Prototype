class_name BrushSway
extends Node
## Brush that parts round whoever walks through it, and closes again behind
## them: gas thins and its puffs shrink back on Relay Prime, steam opens on The
## Delta, and mist opens and frost reeds bend away on The Spire.
##
## Presentation only. Vision and collision don't know about it, and the brush's
## edge (where hiding starts) is never thinned.
##
## It gives nothing away: only a unit the viewer sees (AbilityFx.viewer_sees)
## parts the brush. One that is lost from sight stops parting it at once, and
## what closes is where it was last seen. Decoys part it like the Voyager they
## copy, so it can't tell them apart either.
##
## The brush shaders read the same short list of spots (GLSL), on the materials
## the map put in FogOverlay.tinted. One lives in each match world with a
## display (attach). Its own switch (Display.EFFECTS)
## or Map Atmosphere off stops it.

## Spots at once: the units in view first, then the newest wakes.
const MAX_SPOTS := 16
## How far from a unit's middle the brush is open, on top of its own radius (m).
const REACH := 0.75
## A spot is left behind for every stretch this long (m), and closes in this time (s).
const WAKE_EVERY := 0.6
const CLOSE := 1.0
## Seconds the brush takes to open round a unit that enters it.
const OPEN := 0.18
## Units are looked for this often (s).
const LOOK := 0.1

## brush_part(p): xy: the way things at ground point `p` are pushed (0 to 1
## long), z: how open the brush is there (0 closed, 1 a unit's own spot).
const GLSL := """
uniform vec4 brush_spots[16];
uniform int brush_spot_count = 0;
vec3 brush_part(vec2 p) {
	vec3 o = vec3(0.0);
	for (int i = 0; i < brush_spot_count; i++) {
		vec2 d = p - brush_spots[i].xy;
		float l = length(d);
		float w = (1.0 - smoothstep(brush_spots[i].z * 0.3, brush_spots[i].z, l)) * brush_spots[i].w;
		o.xy += d / max(l, 0.05) * w;
		o.z = max(o.z, w);
	}
	o.xy /= max(1.0, length(o.xy));
	return o;
}
"""

## Tests build it headless when this is true.
static var force := false


class Walker:
	var unit
	var at := Vector2.ZERO
	var radius := 0.0
	var open := 0.0
	var left := Vector2.ZERO


var _mats: Array[ShaderMaterial] = []
var _walkers: Array[Walker] = []
## Wakes closing behind units: [spot, radius, strength 0..1], oldest first.
var _wakes: Array[Array] = []
var _until_look := 0.0
var _count := 0


static func attach(world: Node) -> BrushSway:
	if not force and (not Game.presentation or not AbilityFx.enabled()):
		return null
	if Game.clouds.is_empty():
		return null
	var b := BrushSway.new()
	b.name = "BrushSway"
	world.add_child(b)
	return b


func _ready() -> void:
	# After the units have moved this frame.
	process_priority = 103
	for m in FogOverlay.tinted:
		if m is ShaderMaterial and m.shader != null and "brush_spots" in m.shader.code:
			_mats.append(m)
	Display.map_atmosphere_changed.connect(_on_setting.unbind(1))
	Display.effect_changed.connect(_on_setting.unbind(2))
	_on_setting()


func _on_setting() -> void:
	_set_on(Display.map_effect("brush_sway"))


func _set_on(on: bool) -> void:
	set_process(on)
	if not on:
		clear()


## Closes all brush at once (a replay jumped to another moment).
func clear() -> void:
	_walkers.clear()
	_wakes.clear()
	_until_look = 0.0
	_show()


func _process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK
		_look()
	if _walkers.is_empty() and _wakes.is_empty():
		return
	for w: Array in _wakes:
		w[2] -= delta / CLOSE
	while not _wakes.is_empty() and _wakes[0][2] <= 0.0:
		_wakes.pop_front()
	for i in range(_walkers.size() - 1, -1, -1):
		var w := _walkers[i]
		if not is_instance_valid(w.unit) or not _parts(w.unit):
			_leave(w)
			_walkers.remove_at(i)
			continue
		var p: Vector3 = w.unit.global_position
		w.at = Vector2(p.x, p.z)
		w.open = minf(1.0, w.open + delta / OPEN)
		if w.at.distance_to(w.left) >= WAKE_EVERY:
			_leave(w)
	_show()


## Whether `u` opens the brush where it is: on the ground, seen, in brush.
static func _parts(u) -> bool:
	if not u.alive or u.global_position.y > 0.6 or not AbilityFx.viewer_sees(u):
		return false
	if u is Champion and (u.jump_time > 0.0 or u.hidden_in_peak_drop() or u.model != null and not u.model.visible):
		return false
	return SightBlockers.current().cloud_at(Vector2(u.global_position.x, u.global_position.z)) >= 0


func _look() -> void:
	for u in Game.units:
		if _walkers.size() >= MAX_SPOTS:
			return
		if not is_instance_valid(u) or u.is_structure or u.is_ward or Offstage.away(u.global_position) or not _parts(u):
			continue
		if _walkers.any(func(w: Walker) -> bool: return w.unit == u):
			continue
		var w := Walker.new()
		w.unit = u
		w.radius = u.radius + REACH
		w.at = Vector2(u.global_position.x, u.global_position.z)
		w.left = w.at
		_walkers.append(w)


## Leaves a wake where `w` is.
func _leave(w: Walker) -> void:
	_wakes.append([w.at, w.radius, w.open])
	w.left = w.at


func _show() -> void:
	var spots := PackedVector4Array()
	for w in _walkers:
		spots.append(Vector4(w.at.x, w.at.y, w.radius, smoothstep(0.0, 1.0, w.open)))
	for i in range(_wakes.size() - 1, -1, -1):
		if spots.size() >= MAX_SPOTS:
			break
		var k: Array = _wakes[i]
		if k[2] > 0.0:
			spots.append(Vector4(k[0].x, k[0].y, k[1], smoothstep(0.0, 1.0, k[2]) * 0.9))
	if spots.is_empty() and _count == 0:
		return
	_count = spots.size()
	spots.resize(MAX_SPOTS)
	for m in _mats:
		m.set_shader_parameter("brush_spots", spots)
		m.set_shader_parameter("brush_spot_count", _count)
