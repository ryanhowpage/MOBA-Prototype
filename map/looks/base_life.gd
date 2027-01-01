class_name BaseLife
extends Node3D
## Work going on outside each base, past the rim wall: a service yard where
## shuttles set down and a crane, a cart and a small crew unload them
## (BaseYard), and ships passing below the deck all round the map.
##
## Pure presentation, and all of it outside the play area: nothing here can be
## walked to, hit, or taken for a unit. It never covers the play area either:
## yards hang off a side the camera looks along or away from, a little below
## the deck, and ships stay under it. No part uses a team color. What a yard
## does follows its own clock, never the match, so it tells nothing about the
## team. Like the floor, it goes dark in the fog of war. A team that is
## knocked out leaves a dead yard behind.
##
## Everything that moves is a function of the clock, worked out only while it
## is on screen (Offstage). One lives in each match with a display (attach).
## Its own switch (Display.EFFECTS) or Map Atmosphere off takes it away.

## Tests build it headless when this is true.
static var force := false

## A map's paints: hull, its dark side, steel, pale trim, cargo, the crew's
## suits, small lamps (never a team hue), and what the depth fades to.
const THEMES := {
	MatchSetup.MAP_PRIME: {"hull": Color("5A5378"), "dark": Color("2A2640"), "steel": Color("8C88A6"), "pale": Color("C9C4DC"),
		"cargo": Color("A7803F"), "suit": Color("C58B4A"), "lamp": Color("FFE2B8"), "deep": Color("0B0918"), "fogged": true},
	MatchSetup.MAP_DELTA: {"hull": Color("5B4C42"), "dark": Color("2B2320"), "steel": Color("8A7B6C"), "pale": Color("BDAE98"),
		"cargo": Color("6F7A74"), "suit": Color("B9A27C"), "lamp": Color("FFC27A"), "deep": Color("120A07"), "fogged": true},
	MatchSetup.MAP_SPIRE: {"hull": Color("38434F"), "dark": Color("1E252D"), "steel": Color("76818C"), "pale": Color("A2ADB6"),
		"cargo": Color("8A5A3C"), "suit": Color("C29A5A"), "lamp": Color("FFB46B"), "deep": Color("18222F"), "fogged": false},
}
## Routes round the map: [meters out from the rim on the x sides, on the z
## sides, height, speed (m/s), ships, 1 freighters or 0 shuttles]. They keep
## clear of what the map hangs off its own rim.
const ROUTES := {
	MatchSetup.MAP_PRIME: [[11.0, 11.0, -8.0, 3.2, 6, 1], [17.0, 17.0, -6.0, -6.5, 5, 0]],
	MatchSetup.MAP_DELTA: [[14.0, 14.0, -8.5, 3.2, 6, 1], [20.0, 20.0, -6.5, -6.5, 5, 0]],
	MatchSetup.MAP_SPIRE: [[12.0, 19.0, -9.0, 3.2, 5, 1], [18.0, 25.0, -7.0, -6.5, 4, 0]],
}

var theme := {}
var yards: Array[BaseYard] = []
## Passing ships: [node, route (Curve3D), meters along it at 0 s, speed].
var _ships: Array[Array] = []
var _time := 0.0


static func attach(world: Node, map: String, info: Dictionary) -> BaseLife:
	if not force and (not Game.presentation or not AbilityFx.enabled()):
		return null
	if not THEMES.has(map) or Game.map_bounds.size() < 3:
		return null
	var b := BaseLife.new()
	b.name = "BaseLife"
	b.theme = THEMES[map]
	# Never baked into the minimap's painting (tools/minimap_art).
	b.add_to_group(&"no_minimap")
	world.add_child(b)
	b._build(map, info)
	return b


func _build(map: String, info: Dictionary) -> void:
	var paint := material(theme)
	for t in Game.teams():
		var at := yard_place(Vector2(info[t].fountain.x, info[t].fountain.z))
		var y := BaseYard.new()
		y.name = "Yard%d" % t
		y.team = t
		y.start = 17.0 * t
		y.transform = at
		# +z of the yard runs toward the bottom of the screen on every side,
		# so the crane stands behind the ship it unloads.
		y.flip = -1.0 if at.basis.z.z < -0.01 else 1.0
		add_child(y)
		y.build(theme, paint)
		yards.append(y)
	var freighter := BaseYard.freighter(theme)
	var shuttle := BaseYard.shuttle(theme)
	for r: Array in ROUTES[map]:
		var way := route(r)
		var far := way.get_baked_length()
		for i: int in r[4]:
			var mi := MeshInstance3D.new()
			mi.name = "Passing%d" % _ships.size()
			mi.mesh = freighter if r[5] == 1 else shuttle
			mi.material_override = paint
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.scale = Vector3.ONE * (1.0 if r[5] == 1 else 1.25)
			add_child(mi)
			# Not evenly spaced, so they don't read as a belt.
			_ships.append([mi, way, far * (i + 0.35 * sin(i * 2.4)) / r[4], r[3]])


func _ready() -> void:
	# After the camera has moved this frame, and after Offstage.
	process_priority = 103
	Display.map_atmosphere_changed.connect(_on_setting.unbind(1))
	Display.effect_changed.connect(_on_setting.unbind(2))
	_on_setting()


func _on_setting() -> void:
	_set_on(Display.map_effect("base_life"))


func _set_on(on: bool) -> void:
	visible = on
	set_process(on)


func _process(delta: float) -> void:
	_time += delta
	for s: Array in _ships:
		var way: Curve3D = s[1]
		var far := way.get_baked_length()
		var d := fposmod(s[2] + s[3] * _time, far)
		var p := way.sample_baked(d)
		var node: MeshInstance3D = s[0]
		node.visible = not out_of_view(p)
		if node.visible:
			var on := way.sample_baked(fposmod(d + signf(s[3]) * 3.0, far)) - p
			node.position = p + Vector3.UP * (0.25 * sin(_time * 0.7 + s[2]))
			node.rotation.y = atan2(on.x, on.z)
	for y in yards:
		if not Offstage.away(y.middle) or not out_of_view(y.ship_spot(_time)):
			y.pose(_time)


## Offstage.away for what flies far below the deck, where the camera sees
## further out than on the ground: asked for the spot that hides `p`.
static func out_of_view(p: Vector3) -> bool:
	var cam := Game.camera
	if p.y < Offstage.BELOW and is_instance_valid(cam) and cam.global_position.y > 0.0:
		var eye: Vector3 = cam.global_position
		p = eye + (p - eye) * ((eye.y - Offstage.BELOW) / (eye.y - p.y))
	return Offstage.away(p)


## Where the yard of the base whose fountain is at `fountain` hangs: on the
## rim wall's outer face, +x pointing away from the map. The nearest side of
## the map that doesn't face the camera; of two as near, the more upright one
## on screen.
static func yard_place(fountain: Vector2) -> Transform3D:
	var poly := Game.map_bounds
	var mid := Vector2.ZERO
	for p in poly:
		mid += p / poly.size()
	var best := INF
	var at := Transform3D()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		if a.distance_to(b) < BaseYard.LONG:
			continue
		var d := (b - a).normalized()
		var out := Vector2(d.y, -d.x)
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		if out.y > 0.6:
			continue
		var near := Geometry2D.get_closest_point_to_segment(fountain, a, b)
		var cost := near.distance_to(fountain) + absf(out.y) * 2.0
		if cost >= best:
			continue
		best = cost
		# A little up the screen from the fountain, where there is more view,
		# and never past the end of the side.
		var slack := maxf(0.0, a.distance_to(b) * 0.5 - BaseYard.LONG * 0.5 - 1.0)
		var along := clampf((near - (a + b) * 0.5).dot(d) + (2.5 if d.y < 0.0 else -2.5) * absf(d.y), -slack, slack)
		var spot := (a + b) * 0.5 + d * along + out * Terrain.RIM_THICK
		at = Transform3D(Basis(Vector3.UP, -out.angle()), Vector3(spot.x, 0.0, spot.y))
	return at


## The closed way round the map of a ROUTES row.
static func route(r: Array) -> Curve3D:
	var poly := Game.map_bounds
	var curve := Curve3D.new()
	curve.bake_interval = 1.0
	# Grown by the smaller distance, then stretched along x or z by the rest.
	var least: float = minf(r[0], r[1])
	var ring: PackedVector2Array = Geometry2D.offset_polygon(poly, least, Geometry2D.JOIN_ROUND)[0]
	var half := Vector2.ZERO
	for p in ring:
		half = half.max(p.abs())
	for i in ring.size() + 1:
		var p := ring[i % ring.size()]
		p += Vector2(signf(p.x) * (r[0] - least) * smoothstep(0.5, 1.0, absf(p.x) / half.x), signf(p.y) * (r[1] - least) * smoothstep(0.2, 1.0, absf(p.y) / half.y))
		curve.add_point(Vector3(p.x, r[2], p.y))
	return curve


## Whether a rock `r` meters across its half width at `p` would stand in a
## route (PrimeLook keeps its asteroids out of them).
static func in_the_way(ways: Array, p: Vector3, r: float) -> bool:
	return ways.any(func(c: Curve3D) -> bool: return c.get_closest_point(p).distance_to(p) < r + 2.6)


static func material(th: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Terrain._shader(SHADER)
	m.set_shader_parameter("deep_col", th.deep)
	m.set_shader_parameter("fogged", 1.0 if th.fogged else 0.0)
	Terrain._register_fog(m)
	return m


## Painted parts: the paint is in the vertex color and its glow in the alpha
## (SpireKit). Whatever hangs far down fades into the deep. The fog of war's
## plane covers what is under it; parts above it darken themselves.
const SHADER := """
shader_type spatial;

uniform vec3 deep_col : source_color;
uniform float fogged = 1.0;
varying vec3 world_pos;
varying vec3 world_n;
#NOISE
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 paint = pow(max(COLOR.rgb, vec3(0.00001)), vec3(2.2));
	float glow = COLOR.a;
	float haze = 1.0 - exp(min(world_pos.y + 1.5, 0.0) / 10.0);
	float fog = fogged > 0.5 && world_pos.y > 0.08 ? fog_amount(world_pos.xz) : 0.0;
	float wear = noise(world_pos.xz * 1.3 + world_pos.y * 2.1);
	vec3 col = paint * (0.6 + 0.15 * fogged + 0.26 * wear) * (0.8 + 0.2 * clamp(world_n.y + 0.5, 0.0, 1.0));
	ALBEDO = fog_shade(col * (1.0 - glow) * (1.0 - haze), fog);
	ROUGHNESS = 0.75;
	METALLIC = 0.15;
	EMISSION = paint * glow * 1.7 * (1.0 - fog * 0.9) * (1.0 - haze * 0.6) + deep_col * haze * 0.5;
}
"""
