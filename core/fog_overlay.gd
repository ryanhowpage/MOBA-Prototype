class_name FogOverlay
extends MeshInstance3D
## Draws the fog of war for the player's team: a dark space haze with
## slowly drifting dust over the ground (Lit Hull look: the darkest step of
## the map value ladder, MapLook.SPACE, cool and neutral, never tinted by a
## team or the old violet nebula), and clear areas (with soft edges)
## where the team has sight. Sight follows the terrain like core/vision.gd:
## the shader walks from each ground point toward each sight source through
## a top-down picture of the walls, blocks and rocks
## (SightBlockers.mask_texture) and leaves the point fogged if one is in the
## way, so walls cast shadows. Ground inside a static cloud stays fogged
## unless a source is in the same cloud, touching distance away, or has true
## sight. Structures see a plain circle. Presentation only; which units are
## hidden is decided by core/vision.gd.

const MAX_SOURCES := 128
## How dark unseen ground is (0 = no fog drawn, 1 = black). Terrain under the
## fog stays readable through it, so you can see where you can't see.
@export var fog_alpha := 0.8

var _mat: ShaderMaterial
var _mask_for: SightBlockers = null
## Materials of things that stand above the ground (rocks, scrap; see
## map/terrain.gd). They take the same sight sources and mask so they darken
## in the fog too. Each includes FOG_GLSL.
static var tinted: Array = []

## Fog of war, shared by the overlay and every terrain shader above the
## ground: fog_amount(p) is 0 where the team sees ground point p, up to
## fog_alpha where it doesn't. fog_sources[i] = (x, z, radius, flags):
## flags = cloud number + 1 (0 = none), +256 with true sight, +512 for a
## structure (plain circle). fog_mask_rect = (x, z of the mask's corner, its
## size, 1 if the map has walls).
const FOG_GLSL := """
uniform vec4 fog_sources[128];
uniform int fog_count = 0;
uniform vec3 fog_domes[32];
uniform int fog_dome_count = 0;
uniform vec2 koi_reach = vec2(0.0);
uniform bool fog_swept = false;
uniform float fog_alpha = 0.0;
uniform vec3 fog_col : source_color = vec3(0.04, 0.06, 0.1);
uniform sampler2D fog_mask : hint_default_black, filter_linear, repeat_disable;
uniform vec4 fog_mask_rect = vec4(-60.0, -60.0, 120.0, 0.0);
uniform float fog_touch = 2.5;

// How much a wall, block or rock covers ground point p (0-1, smoothed).
float fog_wall_at(vec2 p) {
	vec2 uv = (p - fog_mask_rect.xy) / fog_mask_rect.z;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) { return 0.0; }
	return texture(fog_mask, uv).r;
}

// The number + 1 of the static cloud at ground point p, or 0.
int fog_cloud_at(vec2 p) {
	vec2 uv = (p - fog_mask_rect.xy) / fog_mask_rect.z;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x >= 1.0 || uv.y >= 1.0) { return 0; }
	ivec2 size = textureSize(fog_mask, 0);
	return int(round(texelFetch(fog_mask, ivec2(uv * vec2(size)), 0).g * 255.0));
}

// True if a wall, block or rock stands between ground point p and the
// source at s. A point on or inside a blocker (a rock's or wall's surface)
// first walks out of it, so faces turned toward the source are lit.
bool fog_blocked(vec2 p, vec2 s) {
	vec2 dir = s - p;
	float len = length(dir);
	if (len < 0.3) { return false; }
	dir /= len;
	float t = 0.0;
	while (t < len && fog_wall_at(p + dir * t) > 0.5) { t += 0.25; }
	// Up to about 43 m: far enough for every sight source, and the loop
	// stops at the source anyway, so short sources cost no more.
	for (int i = 0; i < 96; i++) {
		t += 0.45;
		if (t >= len - 0.3) { return false; }
		if (fog_wall_at(p + dir * t) > 0.5) { return true; }
	}
	return false;
}

float fog_lit(vec2 p) {
	for (int i = 0; i < fog_dome_count; i++) {
		if (distance(p, fog_domes[i].xy) <= fog_domes[i].z) { return 0.0; }
	}
	if (fog_swept) { return 1.0; }
	int here_cloud = fog_cloud_at(p);
	float reach = p.x + p.y < 0.0 ? koi_reach.x : koi_reach.y;
	if (here_cloud == 0 && reach > 0.0 && abs(p.x - p.y) * 0.70710678 <= reach) { return 1.0; }
	bool walls = fog_mask_rect.w > 0.5;
	float lit = 0.0;
	for (int i = 0; i < fog_count; i++) {
		vec4 s = fog_sources[i];
		float d = distance(p, s.xy);
		if (d > s.z) { continue; }
		float l = 1.0 - smoothstep(s.z - 1.4, s.z, d);
		if (l <= lit) { continue; }
		int flags = int(s.w + 0.5);
		if (flags < 512) {
			int src_cloud = flags % 256;
			bool true_sight = flags >= 256;
			if (here_cloud > 0 && here_cloud != src_cloud && !true_sight && d > fog_touch) { continue; }
			if (walls && fog_blocked(p, s.xy)) { continue; }
		}
		lit = l;
		if (lit >= 1.0) { break; }
	}
	return lit;
}

float fog_amount(vec2 p) {
	if (fog_alpha <= 0.0) { return 0.0; }
	return fog_alpha * (1.0 - fog_lit(p));
}
"""

const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 void_col : source_color;
uniform vec3 haze_col : source_color;
// A thin pale line where your team's sight ends, so the edge of vision
// reads on any ground: neutral steel, not a team hue, with a faint ink
// shade just outside it so it stays crisp on the light lanes.
uniform vec3 edge_col : source_color = vec3(0.79, 0.83, 0.88);
uniform vec3 ink_col : source_color = vec3(0.03, 0.035, 0.05);
varying vec3 world_pos;
#FOG

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float lit = fog_alpha > 0.0 ? fog_lit(world_pos.xz) : 1.0;
	// Two layers of dust drifting in different directions.
	vec2 p = world_pos.xz * 0.18;
	float t = TIME * 0.05;
	float dust = noise(p + vec2(t, t * 0.4)) * 0.6 + noise(p * 2.3 - vec2(t * 0.7, -t)) * 0.4;
	float on = fog_alpha > 0.0 ? 1.0 : 0.0;
	float edge = on * smoothstep(0.16, 0.26, lit) * (1.0 - smoothstep(0.3, 0.45, lit));
	float ink = on * smoothstep(0.02, 0.08, lit) * (1.0 - smoothstep(0.1, 0.18, lit));
	vec3 c = mix(void_col, haze_col, dust * 0.5);
	c = mix(c, ink_col, ink);
	ALBEDO = mix(c, edge_col, edge);
	ALPHA = max(max(fog_alpha * (0.88 + 0.18 * dust) * (1.0 - lit), edge * 0.5), ink * 0.6);
}
"""


func _ready() -> void:
	process_priority = 60
	var plane := PlaneMesh.new()
	# The Spire draws its fog on the deck only (map_info fog_size).
	plane.size = Game.map_info.get("fog_size", Game.floor_size)
	mesh = plane
	position.y = 0.08
	var sh := Shader.new()
	sh.code = SHADER.replace("#FOG", FOG_GLSL)
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("fog_alpha", fog_alpha)
	_mat.set_shader_parameter("void_col", MapLook.SPACE)
	_mat.set_shader_parameter("haze_col", MapLook.WALL.darkened(0.35))
	_mat.set_shader_parameter("edge_col", Color("C9D3E0"))
	_mat.set_shader_parameter("ink_col", ArtDirection.INK)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Sight source flags for the shader (see FOG_GLSL).
static func source_flags(u, blk: SightBlockers) -> float:
	if u.is_structure:
		return 512.0
	var p := Vector2(u.global_position.x, u.global_position.z)
	var f := float(blk.cloud_at(p) + 1) if not blk.clouds.is_empty() else 0.0
	if u.true_sight:
		f += 256.0
	return f


## Points every fog material at this map's blocker picture (once per map).
func _bind_mask(blk: SightBlockers) -> void:
	_mask_for = blk
	var tex := blk.mask_texture()
	var r := blk.mask_rect
	var rect := Vector4(r.position.x, r.position.y, r.size.x, 1.0 if blk.has_walls() else 0.0)
	for m in [_mat] + tinted:
		if m is ShaderMaterial and is_instance_valid(m):
			m.set_shader_parameter("fog_mask", tex)
			m.set_shader_parameter("fog_mask_rect", rect)
			m.set_shader_parameter("fog_touch", SightBlockers.CLOUD_TOUCH)
			m.set_shader_parameter("fog_col", MapLook.SPACE)


## Every sight source of `team` as the shader takes them: (x, z, radius,
## flags). Also used by the minimap's fog.
static func collect_sources(team: int, blk: SightBlockers, sources = null) -> PackedVector4Array:
	var pts := PackedVector4Array()
	if Game.vision == null:
		return pts
	# The held Spire Beacon reveals through walls, including concealed units.
	var reactor = Game.reactor()
	if reactor != null and reactor.rules != null and reactor.state == "reforming" and reactor.last_captor == team and reactor.rules.reveal_radius > 0.0:
		pts.append(Vector4(reactor.global_position.x, reactor.global_position.z, reactor.rules.reveal_radius, 512.0))
	if sources == null:
		sources = Game.vision.sight_sources(team)
	for u in sources:
		pts.append(Vector4(u.global_position.x, u.global_position.z, u.effective_sight(), source_flags(u, blk)))
	return pts


## The MAX_SOURCES sources whose circles come closest to `c` (the ground
## under the middle of the screen), so a crowded late game drops sources far
## off screen instead of whichever came last in the registry.
static func _nearest_sources(pts: PackedVector4Array, c: Vector2) -> PackedVector4Array:
	var order := []
	for i in pts.size():
		var s := pts[i]
		order.append([Vector2(s.x, s.y).distance_to(c) - s.z, i])
	order.sort_custom(func(a, b): return a[0] < b[0])
	var out := PackedVector4Array()
	for k in MAX_SOURCES:
		out.append(pts[order[k][1]])
	return out


## The ground point under the middle of the screen (the camera's focus).
func _view_center() -> Vector2:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		var vt = Game.player
		return Vector2(vt.global_position.x, vt.global_position.z) if vt != null and is_instance_valid(vt) else Vector2.ZERO
	var o := cam.global_position
	var d := -cam.global_transform.basis.z
	if absf(d.y) < 0.01:
		return Vector2(o.x, o.z)
	var t := -o.y / d.y
	return Vector2(o.x + d.x * t, o.z + d.z * t)


func _process(_delta: float) -> void:
	var vt := Game.viewer_team()
	if Game.vision == null or vt < 0:
		_mat.set_shader_parameter("fog_count", 0)
		_mat.set_shader_parameter("fog_alpha", 0.0)
		for m in tinted:
			if is_instance_valid(m):
				m.set_shader_parameter("fog_alpha", 0.0)
		return
	var blk := SightBlockers.current()
	if blk != _mask_for:
		_bind_mask(blk)
	var sources: Array = Game.vision.sight_sources(vt)
	var discs := VisionDome.hidden_discs(vt, sources)
	var count_discs := mini(32, discs.size())
	discs.resize(32)
	var koi_reach := Vector2.ZERO
	for camp in Game.map_info.get("koi", []):
		if camp.owner_team == vt and Game.match_time < camp.beacon_until:
			koi_reach[0 if camp.position.x < 0 else 1] = camp.river_width * 0.5
	var swept: bool = "reveal_all_until" in Game.vision and Game.match_time < Game.vision.reveal_all_until[vt]
	for material in [_mat] + tinted:
		if is_instance_valid(material):
			material.set_shader_parameter("fog_domes", discs)
			material.set_shader_parameter("fog_dome_count", count_discs)
			material.set_shader_parameter("fog_swept", swept)
			material.set_shader_parameter("koi_reach", koi_reach)
	var pts := FogOverlay.collect_sources(vt, blk, sources)
	if pts.size() > MAX_SOURCES:
		pts = _nearest_sources(pts, _view_center())
	var count := pts.size()
	pts.resize(MAX_SOURCES)
	_mat.set_shader_parameter("fog_sources", pts)
	_mat.set_shader_parameter("fog_count", count)
	_mat.set_shader_parameter("fog_alpha", fog_alpha)
	for m in tinted:
		if is_instance_valid(m):
			m.set_shader_parameter("fog_sources", pts)
			m.set_shader_parameter("fog_count", count)
			m.set_shader_parameter("fog_alpha", fog_alpha)
