class_name RelayArena
extends Node3D
## Visual only: the Relay Gate arena, a separate square deck off the edge of
## the 5v5 map with an exit portal on each team's side. Also tells Game where
## the arena is (Game.arena_rect), so movement there stays inside it. The
## fight itself runs in core/team_systems.gd.

var rules: TeamRules
var center := Vector3.ZERO


func setup(r: TeamRules) -> void:
	rules = r
	center = Vector3(r.arena_center.x, 0.0, r.arena_center.y)
	Game.arena_rect = Rect2(r.arena_center - Vector2.ONE * r.arena_half, Vector2.ONE * r.arena_half * 2.0)


## Where `team` arrives in the arena (its own side), and where its exit portal stands.
## With three teams the sides are a third of a turn apart.
func spawn_point(team: int) -> Vector3:
	var off := rules.arena_half * 0.7
	if Game.team_count > 2 and Game.is_team(team):
		var d := Vector2(-1.0, 1.0).normalized().rotated(-TAU / 3.0 * team) * off
		return center + Vector3(d.x, 0.0, d.y)
	var s := -1.0 if team == Game.TEAM_BLUE else 1.0
	return center + Vector3(s * off, 0.0, -s * off)


## The Relay floor: a violet plate with rings, spokes and a pulse running out
## from the middle, darker toward the rim (a shallow pit) with a bright band
## just inside the edge. Used for the arena's floor and the Relay Gate pit on
## Relay Prime, so both read as "the Relay" and never as lane or jungle deck.
const FLOOR_SHADER := """
shader_type spatial;

uniform vec3 base_col : source_color;
uniform vec3 line_col : source_color;
uniform vec3 glow_col : source_color;
// Distance from the middle to the edge (square: half side; hex: corner).
uniform float half_size = 13.0;
// 0: square, 1: hexagon with corners on the z axis.
uniform int shape = 0;
varying vec3 local_pos;
#SURF

void vertex() {
	local_pos = VERTEX;
}

float line(float d, float w) {
	float fw = fwidth(d) + 0.0001;
	return 1.0 - smoothstep(w, w + fw * 1.5, d);
}

void fragment() {
	vec2 p = local_pos.xz;
	float r = length(p);
	float e = shape == 0 ? max(abs(p.x), abs(p.y)) : max(abs(p.x), abs(p.x) * 0.5 + abs(p.y) * 0.8660254) / 0.8660254;
	float t = clamp(e / half_size, 0.0, 1.2);
	float ang = atan(p.y, p.x);
	float ring = line(abs(fract(r / 2.4 + 0.5) - 0.5) * 2.4, 0.035);
	float seg = 6.2831853 / 12.0;
	float spoke = line(abs(fract(ang / seg + 0.5) - 0.5) * seg * r, 0.04) * step(1.6, r);
	float pulse_r = mod(TIME * 3.5, half_size * 1.4);
	float pulse = exp(-pow((r - pulse_r) * 0.9, 2.0));
	float core = line(abs(r - 1.6), 0.08);
	float edge = smoothstep(0.90, 0.975, t) * (1.0 - smoothstep(0.985, 1.0, t));
	float sink = mix(1.0, 0.5, smoothstep(0.55, 0.97, t));
	// Worn deck segments between the rings and spokes, no two alike.
	float id = fract(sin(floor(ang / seg + 0.5) * 12.9 + floor(r / 2.4 + 0.5) * 78.2) * 437.5);
	vec3 col = base_col * sink * (0.8 + 0.4 * id);
	vec2 tilt = vec2(0.0);
	lay(col, tilt, surf(SURF_PLATE, p, 6.0, id, dFdx(p), dFdy(p)), 1.0, base_col * 0.45, 0.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(tilt.x * 0.8, 1.0, tilt.y * 0.8, 0.0)).xyz);
	col = mix(col, line_col, (ring * 0.35 + spoke * 0.25) * sink);
	ALBEDO = col;
	ROUGHNESS = 0.45;
	METALLIC = 0.35;
	EMISSION = glow_col * ((ring * 0.16 + spoke * 0.09) * (0.6 + pulse * 2.0) + core * 1.2 + edge * 1.8);
}
"""

## How far the arena's edge wall stands outside the line movement there is
## clamped to (the arena's half size), and its size.
const LIP_INSET := 0.5
const LIP_THICK := 0.8
const LIP_HEIGHT := 1.2


## The Relay floor material for a square (`hex` false, `half_size` = half the
## side) or a hexagon (`hex` true, `half_size` = center to corner).
static func floor_material(half_size: float, hex := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = FLOOR_SHADER.replace("#SURF", MapPaint.GLSL)
	m.shader = s
	MapPaint.dress(m)
	m.set_shader_parameter("base_col", DarkRelay.VOID.lerp(DarkRelay.NEBULA, 0.22))
	m.set_shader_parameter("line_col", DarkRelay.NEBULA.lightened(0.15))
	m.set_shader_parameter("glow_col", ThreeLaneMap.PIT_GLOW)
	m.set_shader_parameter("half_size", half_size)
	m.set_shader_parameter("shape", 1 if hex else 0)
	return m


func _ready() -> void:
	var h := rules.arena_half
	# Deck: a slab in the map's wall paint with a soft glowing band under
	# its edge (Lit Hull: MapLook value ladder, glow under the cap).
	var deck := MeshInstance3D.new()
	deck.name = "ArenaDeck"
	var box := BoxMesh.new()
	var deck_half := h + LIP_INSET + LIP_THICK + 0.3
	box.size = Vector3(deck_half * 2.0, 0.6, deck_half * 2.0)
	deck.mesh = box
	deck.material_override = PropLook.body(MapLook.WALL, 0.03)
	add_child(deck)
	deck.global_position = center + Vector3(0, -0.31, 0)
	var rim := MeshInstance3D.new()
	var edge := BoxMesh.new()
	edge.size = Vector3(deck_half * 2.0 + 0.2, 0.08, deck_half * 2.0 + 0.2)
	rim.mesh = edge
	rim.material_override = PropLook.light(ThreeLaneMap.PIT_GLOW, 1.4)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rim)
	rim.global_position = center + Vector3(0, -0.6, 0)
	# Floor: the Relay plate, a shade above the deck.
	var floor_mi := MeshInstance3D.new()
	floor_mi.name = "ArenaFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(h + LIP_INSET, h + LIP_INSET) * 2.0
	floor_mi.mesh = plane
	floor_mi.material_override = floor_material(h + LIP_INSET)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)
	floor_mi.global_position = center + Vector3(0, 0.005, 0)
	_edge_wall(h)
	# Inner ring the creature hovers over.
	var ring_root := Node3D.new()
	add_child(ring_root)
	ring_root.global_position = center
	NpcCue.marker(ring_root, h * 0.55 + 0.15, Color(DarkRelay.NEBULA.lightened(0.15), 0.8), 10)
	var light := OmniLight3D.new()
	light.light_color = DarkRelay.NEBULA
	light.omni_range = h * 2.2
	light.light_energy = 1.4
	add_child(light)
	light.global_position = center + Vector3(0, 6, 0)
	for t in Game.teams():
		var p := spawn_point(t)
		var portal := NpcModels.relay_gate()
		portal.scale = Vector3.ONE * 0.45
		add_child(portal)
		portal.global_position = p
		portal.look_at(center, Vector3.UP, true)
		var l := Label3D.new()
		l.text = "EXIT (G)"
		l.font_size = 48
		l.modulate = Game.team_color(t).lightened(0.3)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		add_child(l)
		l.global_position = p + Vector3(0, 3.2, 0)


## The arena's edge: a raised lip of relay alloy (PropLook.OBJECTIVE, ink
## outlined) on all four sides with a lit top strip, its inner face just past
## where movement in the arena stops, and a trim pylon at each corner with a
## capped lamp and slow motes. Nobody walks in: the exit portals are the way
## out.
func _edge_wall(h: float) -> void:
	var wall := Node3D.new()
	wall.name = "ArenaEdge"
	add_child(wall)
	var body := PropLook.body(PropLook.OBJECTIVE[0].darkened(0.3), PropLook.OBJECTIVE[3])
	var top_mat := PropLook.light(ThreeLaneMap.PIT_GLOW)
	var mid := h + LIP_INSET + LIP_THICK * 0.5
	var len := (h + LIP_INSET + LIP_THICK) * 2.0
	for side in 4:
		var a := side * PI * 0.5
		var out := Vector3(sin(a), 0, cos(a))
		var w := MeshInstance3D.new()
		w.name = "Lip%d" % side
		var b := BoxMesh.new()
		b.size = Vector3(len, LIP_HEIGHT, LIP_THICK)
		w.mesh = b
		w.material_override = body
		w.rotation.y = a
		wall.add_child(w)
		w.global_position = center + out * mid + Vector3(0, LIP_HEIGHT * 0.5, 0)
		w.global_rotation.y = a
		var top := MeshInstance3D.new()
		var tb := BoxMesh.new()
		tb.size = Vector3(len, 0.06, 0.18)
		top.mesh = tb
		top.material_override = top_mat
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.add_child(top)
		top.global_position = center + out * (mid - LIP_THICK * 0.5 + 0.09) + Vector3(0, LIP_HEIGHT + 0.03, 0)
		top.global_rotation.y = a
	var pyl_mesh := CylinderMesh.new()
	pyl_mesh.radial_segments = 6
	pyl_mesh.top_radius = 0.4
	pyl_mesh.bottom_radius = 0.6
	pyl_mesh.height = LIP_HEIGHT + 1.0
	var tip_mesh := SphereMesh.new()
	tip_mesh.radius = 0.24
	tip_mesh.height = 0.48
	var pyl_mat := PropLook.trim(PropLook.OBJECTIVE[1], PropLook.OBJECTIVE[3])
	var tip_mat := PropLook.light(ThreeLaneMap.PIT_GLOW, ArtDirection.CORE_ENERGY)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var c := center + Vector3(sx * mid, 0, sz * mid)
			var pyl := MeshInstance3D.new()
			pyl.mesh = pyl_mesh
			pyl.material_override = pyl_mat
			wall.add_child(pyl)
			pyl.global_position = c + Vector3(0, (LIP_HEIGHT + 1.0) * 0.5, 0)
			var tip := MeshInstance3D.new()
			tip.mesh = tip_mesh
			tip.material_override = tip_mat
			tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			wall.add_child(tip)
			tip.global_position = c + Vector3(0, LIP_HEIGHT + 1.25, 0)
			if Game.presentation:
				PropLook.motes(tip, ThreeLaneMap.PIT_GLOW, {"sphere": 0.3, "amount": 6, "speed": 0.4, "life": 1.8})
	PropLook.soften(wall, PropLook.OBJECTIVE[2])
