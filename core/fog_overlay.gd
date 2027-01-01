class_name FogOverlay
extends MeshInstance3D
## Draws the fog of war for the player's team: the lights go out over ground
## the team can't see (it keeps its own paint, dark and cool, never tinted by a
## team) and come up softly where the team has sight. Sight follows the
## terrain like core/vision.gd. It is worked out once, into a small top-down
## picture of the map (SIGHT_GLSL); this overlay and every terrain shader
## (FOG_GLSL) only read that picture. The picture's shader walks from each
## ground point toward each sight source through a top-down map of the walls,
## blocks and rocks (SightBlockers.mask_texture) and leaves the point fogged if
## one is in the way, so walls cast shadows. Ground inside a static cloud stays fogged
## unless a source is in the same cloud, touching distance away, or has true
## sight. Structures see a plain circle. Presentation only; which units are
## hidden is decided by core/vision.gd.

const MAX_SOURCES := 128
## How dark unseen ground is (0 = no fog drawn, 1 = black). Terrain under the
## fog stays readable through it, so you can see where you can't see.
@export var fog_alpha := 0.84

## Texels along the longer side of the sight picture (0.2 to 0.3 m each).
const SIGHT_SIZE := 768
## Most often the sight picture is redrawn, in seconds.
const SIGHT_REFRESH := 1.0 / 60.0
## How long sight takes to open or close on screen, in seconds.
const SIGHT_FADE := 0.07

var _mat: ShaderMaterial
var _sight: SubViewport
var _sight_mat: ShaderMaterial
var _area := Vector4()
## Seconds since the sight picture was redrawn, and redraws left that replace
## it outright (a new match or a new viewer) instead of fading.
var _since := 0.0
var _snap := 3
var _viewer := -2
## Fog strength last sent, and the materials it was sent to.
var _sent_alpha := -1.0
var _sent_to: Array = []
var _mask_for: SightBlockers = null
## Materials of things that stand above the ground (rocks, scrap; see
## map/terrain.gd). They read the same sight picture so they darken in the fog
## too. Each includes FOG_GLSL.
static var tinted: Array = []
## No fog is drawn while the match ending shows both bases (visuals/match_ending.gd).
static var lifted := false
## How much of the fog is drawn, 0 to 1: it comes back softly after the match intro.
static var share := 1.0

## Works out what the team sees: fog_lit(p) is 1 where ground point p is in
## sight and 0 where it isn't. Runs once per refresh, for the sight picture
## (SIGHT_SHADER), never per screen pixel. fog_sources[i] = (x, z, radius,
## flags): flags = cloud number + 1 (0 = none), +256 with true sight, +512 for
## a structure (plain circle). The fractional part stores the source radius
## divided by 16 for brush touch distance. fog_mask_rect = (x, z of the mask's corner, its
## size, 1 if the map has walls).
const SIGHT_GLSL := """
uniform vec4 fog_sources[128];
uniform int fog_count = 0;
uniform vec3 fog_domes[32];
uniform int fog_dome_count = 0;
uniform vec2 koi_reach = vec2(0.0);
uniform bool fog_swept = false;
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
		int flags = int(s.w);
		if (flags < 512) {
			int src_cloud = flags % 256;
			bool true_sight = flags >= 256;
			if (here_cloud > 0 && here_cloud != src_cloud && !true_sight && d > fog_touch + fract(s.w) * 16.0) { continue; }
			if (walls && fog_blocked(p, s.xy)) { continue; }
		}
		lit = l;
		if (lit >= 1.0) { break; }
	}
	return lit;
}
"""

## Draws the sight picture. It is laid over the last one with a little
## transparency (see _refresh), so sight opens and closes softly.
const SIGHT_SHADER := """
shader_type canvas_item;
uniform vec4 fog_area;
uniform float fog_step = 1.0;
#SIGHT

void fragment() {
	COLOR = vec4(vec3(fog_lit(fog_area.xy + UV * fog_area.zw)), fog_step);
}
"""

## Fog of war, shared by the overlay and every terrain shader above the
## ground: fog_amount(p) is 0 where the team sees ground point p, up to
## fog_alpha where it doesn't, and fog_shade(col, fog) is that surface's color
## with the lights out.
const FOG_GLSL := """
uniform sampler2D fog_sight : hint_default_white, filter_linear, repeat_disable;
uniform vec4 fog_area = vec4(-60.0, -60.0, 120.0, 120.0);
uniform float fog_alpha = 0.0;
uniform vec3 fog_col = vec3(0.0, 0.02, 0.1);

float fog_seen(vec2 p) { return texture(fog_sight, (p - fog_area.xy) / fog_area.zw).r; }

// Sight around ground point p, averaged over a small disc: a soft edge, and
// no steps in the shadows behind walls.
float fog_soft(vec2 p) {
	float s = fog_seen(p) * 2.0;
	s += fog_seen(p + vec2(0.9, 0.0)) + fog_seen(p - vec2(0.9, 0.0));
	s += fog_seen(p + vec2(0.45, 0.78)) + fog_seen(p - vec2(0.45, 0.78));
	s += fog_seen(p + vec2(0.45, -0.78)) + fog_seen(p - vec2(0.45, -0.78));
	s += fog_seen(p + vec2(0.43, 0.25)) + fog_seen(p - vec2(0.43, 0.25));
	s += fog_seen(p + vec2(0.0, 0.5)) + fog_seen(p - vec2(0.0, 0.5));
	s += fog_seen(p + vec2(0.43, -0.25)) + fog_seen(p - vec2(0.43, -0.25));
	return smoothstep(0.08, 0.92, s / 14.0);
}

float fog_amount(vec2 p) {
	if (fog_alpha <= 0.0) { return 0.0; }
	return fog_alpha * (1.0 - fog_soft(p));
}

vec3 fog_shade(vec3 col, float fog) { return col * mix(vec3(1.0), fog_col, fog); }
"""

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mul, cull_disabled, depth_draw_never, shadows_disabled;

varying vec3 world_pos;
#FOG

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = fog_shade(vec3(1.0), fog_amount(world_pos.xz));
}
"""


func _ready() -> void:
	process_priority = 60
	var plane := PlaneMesh.new()
	# The Spire draws its fog on the deck only (map_info fog_size).
	plane.size = Game.map_info.get("fog_size", Game.floor_size)
	mesh = plane
	position.y = 0.08
	_area = Vector4(-plane.size.x * 0.5, -plane.size.y * 0.5, plane.size.x, plane.size.y)
	_make_sight(plane.size)
	var sh := Shader.new()
	sh.code = SHADER.replace("#FOG", FOG_GLSL)
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The offscreen picture of what the team sees, `size` meters of ground.
func _make_sight(size: Vector2) -> void:
	var px := SIGHT_SIZE / maxf(size.x, size.y)
	_sight = SubViewport.new()
	_sight.name = "Sight"
	_sight.size = Vector2i(maxi(1, roundi(size.x * px)), maxi(1, roundi(size.y * px)))
	_sight.disable_3d = true
	_sight.gui_disable_input = true
	# Each redraw is laid over the last one, which is what fades sight.
	_sight.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	_sight.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var sh := Shader.new()
	sh.code = SIGHT_SHADER.replace("#SIGHT", SIGHT_GLSL)
	_sight_mat = ShaderMaterial.new()
	_sight_mat.shader = sh
	_sight_mat.set_shader_parameter("fog_area", _area)
	var rect := ColorRect.new()
	rect.size = Vector2(_sight.size)
	rect.material = _sight_mat
	_sight.add_child(rect)
	add_child(_sight)


## Sight source flags for the shader (see SIGHT_GLSL).
static func source_flags(u, blk: SightBlockers) -> float:
	if u.is_structure:
		return 512.0
	var p := Vector2(u.global_position.x, u.global_position.z)
	var f := float(blk.cloud_at(p) + 1) if not blk.clouds.is_empty() else 0.0
	if u.true_sight:
		return f + 256.0
	return f + minf(u.radius / 16.0, 0.999)


## Points the sight picture at this map's blocker picture (once per map).
func _bind_mask(blk: SightBlockers) -> void:
	_mask_for = blk
	var r := blk.mask_rect
	_sight_mat.set_shader_parameter("fog_mask", blk.mask_texture())
	_sight_mat.set_shader_parameter("fog_mask_rect", Vector4(r.position.x, r.position.y, r.size.x, 1.0 if blk.has_walls() else 0.0))
	_sight_mat.set_shader_parameter("fog_touch", SightBlockers.CLOUD_TOUCH)


## Tells every fog material how strong the fog is and where the sight picture
## is. Only when one of them is new or the strength changed: the picture itself
## updates in place.
func _send(alpha: float) -> void:
	if alpha == _sent_alpha and tinted == _sent_to:
		return
	_sent_alpha = alpha
	_sent_to = tinted.duplicate()
	var tex := _sight.get_texture()
	for m in [_mat] + tinted:
		if is_instance_valid(m):
			m.set_shader_parameter("fog_sight", tex)
			m.set_shader_parameter("fog_area", _area)
			m.set_shader_parameter("fog_alpha", alpha)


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


func _process(delta: float) -> void:
	var vt := Game.viewer_team()
	if Game.vision == null or vt < 0 or lifted:
		_viewer = -2
		_send(0.0)
		return
	if vt != _viewer:
		_viewer = vt
		_snap = 3
	_send(fog_alpha * share)
	_since += delta
	if _since >= SIGHT_REFRESH or _snap > 0:
		_refresh(vt)


## Redraws the sight picture for team `vt`.
func _refresh(vt: int) -> void:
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
	var pts := FogOverlay.collect_sources(vt, blk, sources)
	if pts.size() > MAX_SOURCES:
		pts = _nearest_sources(pts, _view_center())
	var count := pts.size()
	pts.resize(MAX_SOURCES)
	_sight_mat.set_shader_parameter("fog_domes", discs)
	_sight_mat.set_shader_parameter("fog_dome_count", count_discs)
	_sight_mat.set_shader_parameter("fog_swept", swept)
	_sight_mat.set_shader_parameter("koi_reach", koi_reach)
	_sight_mat.set_shader_parameter("fog_sources", pts)
	_sight_mat.set_shader_parameter("fog_count", count)
	_sight_mat.set_shader_parameter("fog_step", 1.0 if _snap > 0 else 1.0 - exp(-_since / SIGHT_FADE))
	_sight.render_target_update_mode = SubViewport.UPDATE_ONCE
	_snap = maxi(0, _snap - 1)
	_since = 0.0
