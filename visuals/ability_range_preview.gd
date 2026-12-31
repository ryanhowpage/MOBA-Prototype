class_name AbilityRangePreview
extends Node3D
## Visual only: what an ability reaches, drawn on the ground around a
## Voyager while the player hovers its icon on the ability panel. A ring
## shows the cast range, and the ability's shape sits inside it, pointing the
## way the Voyager faces: a strip for skillshots, hooks, waves and corridors,
## a fan for cones, a circle at the far end for ground-targeted areas, and a
## circle around the Voyager for abilities centered on them.
##
## Lit Hull look (no bare circles): everything is drawn in the ability's own
## spell color (its recipe in visuals/fx_catalog.gd, kept 30 degrees off the
## team hues). The cast range is an NpcCue marker (dashed edge crawling
## slowly, inward chevrons, motes circling the rim); shapes get a faint fill
## that brightens toward a crisp ink-edged rim, and strips and fans carry
## chevrons flowing outward, the way the ability travels.
##
## Aiming (core/cast_aim.gd, Quick Cast With Indicator or Normal Cast): with
## `aim` set to a ground point, the shape points at it instead of the way
## the Voyager faces, and a ground area's circle sits on it, kept inside the
## cast range.

## Used when the ability has no recipe (shouldn't happen).
const COL_DEFAULT := Color("C9D3E0")

## Shape shader. UV is the PlaneMesh's for strips (kind 0) and NpcCue's
## polar UVs for discs (1) and fans (2); `size` is (width, length) of a strip
## or (radius, angle in radians) of a disc or fan, so edge widths are in
## meters on any shape.
const SHAPE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 col : source_color = vec4(1.0);
uniform vec3 ink : source_color = vec3(0.03, 0.035, 0.05);
uniform int kind = 0;
uniform vec2 size = vec2(1.0);
void fragment() {
	float d;
	float along;
	float across;
	if (kind == 0) {
		d = min(min(UV.x, 1.0 - UV.x) * size.x, min(UV.y, 1.0 - UV.y) * size.y);
		along = UV.y * size.y;
		across = (UV.x - 0.5) * size.x;
	} else if (kind == 1 || kind == 3) {
		d = (1.0 - UV.x) * size.x;
		along = UV.x * size.x;
		across = 0.0;
	} else {
		along = UV.x * size.x;
		across = (UV.y - 0.5) * size.y * along;
		d = min((1.0 - UV.x) * size.x, min(UV.y, 1.0 - UV.y) * size.y * along);
	}
	float rim = 1.0 - smoothstep(0.05, 0.08, d);
	float inkm = smoothstep(0.06, 0.08, d) * (1.0 - smoothstep(0.12, 0.17, d));
	float fill = 0.08 + 0.14 * exp(-d * 1.6);
	float chev = 0.0;
	if (kind == 3) {
		// The cast range: a thin dashed rim crawling slowly, a soft glow just
		// inside it and four chevrons pointing in, no fill.
		float around = UV.y * 6.2831853 * size.x;
		rim *= 0.45 + 0.55 * step(0.35, fract(around / 0.9 - TIME * 0.15));
		fill = 0.16 * exp(-d * 3.0);
		float dd = abs(fract(UV.y * 4.0 + 0.125) - 0.5) * 1.5707963 * size.x;
		chev = (1.0 - smoothstep(0.03, 0.06, abs(d - (0.2 + dd * 0.9)))) * step(dd, 0.32) * 0.9;
	} else if (kind != 1) {
		float v = fract((along + abs(across) * 0.7) / 1.1 - TIME * 0.7);
		chev = smoothstep(0.78, 0.86, v) * (1.0 - smoothstep(0.92, 1.0, v)) * 0.22 * smoothstep(0.18, 0.4, d);
	}
	vec3 c = col.rgb;
	float a = fill + chev;
	c = mix(c, ink, inkm);
	a = max(a, inkm * 0.55);
	c = mix(c, mix(col.rgb, vec3(1.0), 0.35), rim);
	a = max(a, rim * 0.95);
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0) * col.a;
}
"""

## Kinds drawn as a strip from the Voyager out to cast_range.
const LINE_KINDS := ["skillshot", "hook", "grapple", "pin_shot", "wave", "corridor", "dash", "engage_dash", "blink", "slide_step", "pin_down", "ram", "pod_spike", "ripcord", "evac", "siren_pulse", "all_hands",
	"laser", "beam", "channel_beam", "crackline"]
const GROUND_KINDS := ["area", "cryovolcano", "long_jump", "delayed_shot",
	"dust_bank", "veil_ring", "lock_point", "beacon", "keystone", "paint", "dome"]
## Kinds that hit around the Voyager (radius, or ally_radius for team buffs).
const SELF_KINDS := ["repulse", "field", "team_shield", "guard_allies", "scatter", "burn", "jammer", "reveal", "midnight",
	"red_alert", "red_light", "dock_ring", "roche_limit", "shield", "redline", "inversion", "belt_grow"]
const NO_SHAPE_KINDS := ["hot_mags", "twin_overclock", "empower", "brood_shift", "solar_sail", "radar_blackout", "phase_change", "parry",
	"overwatch", "unfurl", "clutch", "flashover",
	"fortify", "mirror_plate", "scatter", "pet_frenzy", "pet_heel", "co_orbit", "planet_spin",
	"grand_orrery", "image_swap", "dual_stance", "replay", "global_sight_cap"]

var champ = null
var ability: AbilityData = null
var _shape: Node3D
## Ground point the shape points at (cursor while aiming), or null to point
## the way the Voyager faces.
var aim = null
## A ground area's circle (moves to the aim point inside the cast range).
var _area_disc: MeshInstance3D = null
var _reach := 0.0
## The ability's spell color.
var _col := COL_DEFAULT

static var _shape_shader: Shader


func setup(c, a: AbilityData) -> void:
	champ = c
	ability = a


func _ready() -> void:
	top_level = true
	_build()


func _process(_delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or not champ.alive:
		visible = false
		return
	visible = true
	if ability != null and ability.kind in ["pod_spike", "ripcord"] and _reach != DrogueKit.cast_range(champ, ability.key, ability):
		for child in get_children():
			remove_child(child)
			child.queue_free()
		_build()
	var p: Vector3 = champ.global_position
	global_position = Vector3(p.x, 0.04, p.z)
	if _shape != null:
		if aim is Vector3:
			var d := Vector3(aim.x - p.x, 0.0, aim.z - p.z)
			if d.length() > 0.01:
				_shape.rotation.y = atan2(d.x, d.z)
			if _area_disc != null:
				_area_disc.position.z = clampf(d.length(), 0.0, _reach) if _reach > 0.0 else 0.0
		else:
			_shape.rotation.y = champ.rotation.y


func _build() -> void:
	_area_disc = null
	var a := ability
	if a == null:
		return
	if DroneDruidKit.is_spawn(a) or a.kind in NO_SHAPE_KINDS:
		return
	# Ballast roots around his shield. Ranged haste targets an ally or a zone.
	if (a.kind == "shield" and a.root_duration <= 0.0) or (a.kind == "haste" and a.cast_range <= 0.0):
		return
	var reach := DrogueKit.cast_range(champ, a.key, a)
	_reach = reach
	var key := FxCatalog.key_for(champ, a)
	_col = FxCatalog.recipe(key, "", champ).color if key != "" else COL_DEFAULT
	# A field with a cast range is placed on the ground like an area.
	var placed_field := a.kind == "field" and reach > 0.0
	if reach > 0.0 and (not a.kind in SELF_KINDS or placed_field):
		_range_ring(self, reach)
	_shape = Node3D.new()
	add_child(_shape)
	if a.is_kit():
		_kit_shape(a, reach)
	elif a.kind in ["cone", "spanner_swing"] and a.rectangle_width <= 0.0:
		_shape.add_child(_fan(reach, a.cone_angle))
	elif a.kind in LINE_KINDS or a.rectangle_width > 0.0:
		var w := a.rectangle_width if a.rectangle_width > 0.0 else maxf(a.width, 0.4)
		if a.kind == "ram":
			w = a.radius * 2.0
		var strip := _plane(Vector2(w, reach))
		strip.position = Vector3(0, 0, reach * 0.5)
		_shape.add_child(strip)
	elif (a.kind in GROUND_KINDS and reach > 0.0) or placed_field:
		var disc := _disc(a.radius)
		disc.position = Vector3(0, 0, reach)
		_shape.add_child(disc)
		_area_disc = disc
	elif a.kind == "transfer_orbit":
		_mooring_rings()
		_shape.add_child(_disc(a.radius))
	elif a.kind in SELF_KINDS or reach <= 0.0:
		var r := a.ally_radius if a.ally_radius > 0.0 else a.radius
		if a.kind == "belt_grow":
			r = a.belt_radius
		if r > 0.0:
			_shape.add_child(_disc(r))


## A kit ability's shape, from its kit_flags: "aim_line" is a strip as wide as
## `width` (or twice `radius`), "aim_cone" a fan of cone_angle, "at_cursor" a
## circle at the aim point; "aim_back" turns a strip or fan around. With none of
## them, a circle of `radius` around the Voyager.
func _kit_shape(a: AbilityData, reach: float) -> void:
	var shapes: Array = champ.kit.aim_shapes(a) if champ.kit != null else []
	for s in shapes:
		var size: Vector2 = s.size
		var turn := Node3D.new()
		turn.rotation.y = float(s.get("yaw", 0.0))
		_shape.add_child(turn)
		var at := float(s.get("at", 0.0))
		var part: MeshInstance3D
		match str(s.shape):
			"strip":
				part = _plane(size)
				if at < 0.0:
					_area_disc = part
					at = reach
				else:
					at += size.y * 0.5
			"fan":
				part = _fan(size.y, size.x)
			_:
				part = _disc(size.x)
				if at < 0.0:
					_area_disc = part
					at = reach
		part.position.z = at
		turn.add_child(part)
	if not shapes.is_empty():
		return
	var holder := Node3D.new()
	_shape.add_child(holder)
	if "aim_cone" in a.kit_flags or "cone" in a.kit_flags:
		holder.add_child(_fan(reach if reach > 0.0 else a.radius, a.cone_angle))
	elif "aim_line" in a.kit_flags or "line" in a.kit_flags:
		var strip := _plane(Vector2(a.width if a.width > 0.0 else maxf(a.radius * 2.0, 0.4), reach))
		strip.position.z = reach * 0.5
		holder.add_child(strip)
	elif "at_cursor" in a.kit_flags and a.radius > 0.0:
		_area_disc = _disc(a.radius)
		_area_disc.position.z = reach
		_shape.add_child(_area_disc)
	elif a.radius > 0.0:
		holder.add_child(_disc(a.radius))
	if "aim_back" in a.kit_flags:
		holder.rotation.y = PI


## Transfer Orbit: each of the Voyager's Moorings gets a filled circle of its
## sight radius, where the ultimate can land anywhere. Drawn in world space
## (the buoys don't move). Online the client's puppet buoys carry no owner,
## so a buoy of the Voyager's team with no owner counts as its own.
func _mooring_rings() -> void:
	var holder := Node3D.new()
	holder.top_level = true
	add_child(holder)
	for u in Game.units:
		if not is_instance_valid(u) or not u is MooringBuoy or not u.alive or u.team != champ.team:
			continue
		if u.owner_champ != null and u.owner_champ != champ:
			continue
		var at := Vector3(u.global_position.x, 0.04, u.global_position.z)
		var disc := _disc(u.sight_radius)
		disc.position = at
		holder.add_child(disc)


## The cast range in a pale tint of the spell color: a thin dashed rim with
## an ink edge, chevrons pointing in and motes circling it (meter-wide parts,
## so a long range doesn't get a thick band the way a scaled marker would).
func _range_ring(parent: Node3D, r: float) -> MeshInstance3D:
	var col := _col.lerp(Color.WHITE, 0.35)
	var mi := MeshInstance3D.new()
	mi.name = "RangeRing"
	mi.mesh = NpcCue._disc(r, maxf(0.0, 1.0 - 0.9 / r))
	mi.material_override = _shape_mat(3, Vector2(r, TAU))
	(mi.material_override as ShaderMaterial).set_shader_parameter("col", Color(col, 0.85))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if Game.presentation:
		var p := AbilityFx.particles(mi, {"tex": "dot", "col": Color(col, 0.7), "amount": clampi(int(r * 1.5), 6, 16), "life": 1.4,
			"ring": [r - 0.12, r], "speed": 0.15, "dir": Vector3.UP, "spread": 10.0, "size": 0.1, "pos": Vector3(0, 0.03, 0)})
		p.tangential_accel_min = 0.3
		p.tangential_accel_max = 0.45
		p.name = "RangeMotes"
	return mi


static func shape_shader() -> Shader:
	if _shape_shader == null:
		_shape_shader = Shader.new()
		_shape_shader.code = SHAPE_SHADER
	return _shape_shader


func _shape_mat(kind: int, size: Vector2) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shape_shader()
	m.set_shader_parameter("col", Color(_col, 0.9))
	m.set_shader_parameter("ink", ArtDirection.INK)
	m.set_shader_parameter("kind", kind)
	m.set_shader_parameter("size", size)
	return m


## A filled circle of radius `r` with an ink-edged rim.
func _disc(r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = NpcCue._disc(r, 0.0)
	mi.material_override = _shape_mat(1, Vector2(r, TAU))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position.y = 0.01
	return mi


## A strip `size.x` wide and `size.y` long, centered on the node.
func _plane(size: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = _shape_mat(0, size)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A flat fan `length` long and `angle_deg` wide, pointing along +Z.
func _fan(length: float, angle_deg: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = NpcCue._cone(length, angle_deg)
	mi.material_override = _shape_mat(2, Vector2(length, deg_to_rad(angle_deg)))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
