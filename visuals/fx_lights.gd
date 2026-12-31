class_name FxLights
extends Node3D
## The light abilities throw on the ground around them (Settings > Video >
## Ability Light). Presentation only.
##
## Effects ask for light with glow() (as long as they last), line() (long
## ones) and flash() (a moment); the node then shares a few lights among the
## ones that count most on screen. Only the map takes this light
## (mark_ground): on a Voyager it would wash the body out, and Voyagers must
## stay darker than the floor to stand out. An effect that isn't drawn, such
## as one in the fog, gives no light, so light never tells where it is.
##
## One lives in each match world with a display (FxDirector.attach). Without
## one, every call does nothing.

## Lights at once, over the whole screen. None of them cast shadows.
const MAX_LIGHTS := 12
## The render layer the map is on besides the usual one.
const GROUND_LAYER := 1 << 19
const ENERGY := 12.0
## Meters above the ground, so the pool of light is soft.
const HEIGHT := 1.1
## Where several lights overlap they are dimmed to this much together, so a
## full team fight doesn't bleach the floor or hide a zone's edge.
const BUDGET := 1.3
## Closer than this, two effects share one light (meters).
const MERGE := 1.4
## Farther than this from the middle of the view, nothing is lit (meters).
const SIGHT := 30.0
## Effects waiting for a light; past this many, new flashes are left out.
const MAX_SOURCES := 64
const RISE := 0.07
const FALL := 0.22

static var _now: FxLights


class Source:
	var node: Node3D
	var offset := Vector3.ZERO
	var color := Color.WHITE
	var reach := 3.0
	var power := 1.0
	## Seconds it lasts, or 0 for as long as its node does.
	var life := 0.0
	var age := 0.0
	var shown := 0.0
	var wanted := false
	var at := Vector3.ZERO


var _sources: Array[Source] = []
var _lights: Array[OmniLight3D] = []


## Light around `node` (at `offset` in its own space) for as long as it exists
## and is visible. `radius` is the effect's size in meters.
static func glow(node: Node3D, col: Color, radius: float, power := 1.0, offset := Vector3.ZERO) -> void:
	if _ready_for(node):
		_now._add(node, offset, col, radius, power, 0.0)


## glow() for something long: up to three lights along its local Z axis.
static func line(node: Node3D, col: Color, length: float, width: float, power := 1.0, middle := Vector3.ZERO) -> void:
	var n := clampi(ceili(length / 5.0), 1, 3)
	for i in n:
		glow(node, col, maxf(width, length / n * 0.5), power, middle + Vector3(0, 0, ((i + 0.5) / n - 0.5) * length))


## A flash of light at `offset` from `node` that fades over `life` seconds.
static func flash(node: Node3D, offset: Vector3, col: Color, radius: float, life: float, power := 1.0) -> void:
	if _ready_for(node) and _now._sources.size() < MAX_SOURCES:
		_now._add(node, offset, col, radius, power, maxf(life, 0.05))


## Puts the map built so far under `world` on the layer these lights shine on.
static func mark_ground(world: Node) -> void:
	if not Game.presentation:
		return
	for gi: GeometryInstance3D in world.find_children("*", "GeometryInstance3D", true, false):
		if gi.layers & 1:
			gi.layers |= GROUND_LAYER


static func _ready_for(node: Node3D) -> bool:
	return is_instance_valid(_now) and Display.ability_light and is_instance_valid(node)


func _enter_tree() -> void:
	_now = self
	Display.ability_light_changed.connect(_on_setting)


func _exit_tree() -> void:
	if Display.ability_light_changed.is_connected(_on_setting):
		Display.ability_light_changed.disconnect(_on_setting)
	if _now == self:
		_now = null


func _on_setting(on: bool) -> void:
	if on:
		return
	_sources.clear()
	for l in _lights:
		l.queue_free()
	_lights.clear()


func _add(node: Node3D, offset: Vector3, col: Color, radius: float, power: float, life: float) -> void:
	var s := Source.new()
	s.node = node
	s.offset = offset
	s.color = Color.from_hsv(col.h, clampf(col.s, 0.3, 0.8), 1.0)
	s.reach = 3.2 + clampf(radius, 0.0, 3.5)
	s.power = clampf(power, 0.0, 1.0)
	s.life = life
	_sources.append(s)


func _process(delta: float) -> void:
	if _sources.is_empty() and _lights.is_empty():
		return
	_update(delta)
	_share()


## Ages every source and picks the ones that get a light.
func _update(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var middle := _view_middle(cam)
	var live: Array[Source] = []
	for s in _sources:
		if not is_instance_valid(s.node) or not s.node.is_inside_tree():
			# The effect is over: its light goes out where it was.
			s.node = null
			s.wanted = false
		else:
			s.age += delta
			# Once it is hidden the light fades where it was last seen: following
			# it would show the way it went into the fog.
			var drawn := s.node.is_visible_in_tree()
			if drawn:
				s.at = s.node.global_transform * s.offset
			s.wanted = drawn and (s.life <= 0.0 or s.age < s.life) \
				and (cam == null or Game.flat_dist(s.at, middle) < SIGHT)
		live.append(s)
	# Lit ones come first among equals, so lights don't jump back and forth.
	live.sort_custom(func(a: Source, b: Source) -> bool: return _rank(a) > _rank(b))
	var chosen: Array[Source] = []
	for s in live:
		if not s.wanted:
			continue
		s.wanted = chosen.size() < MAX_LIGHTS and not chosen.any(func(c: Source) -> bool: return Game.flat_dist(c.at, s.at) < MERGE)
		if s.wanted:
			chosen.append(s)
	for s in live:
		var goal := 0.0
		if s.wanted:
			goal = s.power * (1.0 if s.life <= 0.0 else 1.0 - s.age / s.life)
		s.shown = move_toward(s.shown, goal, delta / (RISE if goal > s.shown else FALL))
	_sources = live.filter(func(s: Source) -> bool:
		return s.shown > 0.0 or (s.node != null and (s.life <= 0.0 or s.age < s.life)))


static func _rank(s: Source) -> float:
	return s.power * s.reach * (1.3 if s.shown > 0.0 else 1.0) if s.wanted else 0.0


## Hands the lights to what shows now, dimming the ones that overlap.
func _share() -> void:
	var on := _sources.filter(func(s: Source) -> bool: return s.shown > 0.01)
	on.sort_custom(func(a: Source, b: Source) -> bool: return a.shown > b.shown)
	on.resize(mini(on.size(), MAX_LIGHTS))
	while _lights.size() < on.size():
		_lights.append(_new_light())
	for i in _lights.size():
		var l := _lights[i]
		l.visible = i < on.size()
		if not l.visible:
			continue
		var s: Source = on[i]
		var together := 0.0
		for o: Source in on:
			together += o.shown * clampf(1.0 - Game.flat_dist(o.at, s.at) / (o.reach + s.reach) * 2.0, 0.0, 1.0)
		l.global_position = Vector3(s.at.x, maxf(s.at.y, 0.0) * 0.3 + HEIGHT, s.at.z)
		l.light_color = s.color
		l.omni_range = s.reach
		l.light_energy = ENERGY * s.shown * _even(s.color) * minf(1.0, BUDGET / maxf(together, 0.01))


## Deep colors (violet, blue) look dark, so they get more energy to match.
static func _even(col: Color) -> float:
	return clampf(0.75 / maxf(col.get_luminance(), 0.1), 1.0, 1.4)


func _new_light() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.shadow_enabled = false
	l.omni_attenuation = 1.3
	l.light_specular = 0.5
	l.light_cull_mask = GROUND_LAYER
	add_child(l)
	return l


## Where the middle of the view meets the ground.
static func _view_middle(cam: Camera3D) -> Vector3:
	if cam == null:
		return Vector3.ZERO
	var d := -cam.global_basis.z
	if d.y > -0.1:
		return cam.global_position
	return cam.global_position + d * (cam.global_position.y / -d.y)
