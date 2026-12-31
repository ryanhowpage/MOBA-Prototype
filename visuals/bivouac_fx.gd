class_name BivouacFx
extends RefCounted
## Bivouac's own effects, on top of the recipes in visuals/fx_catalog.gd.
## Presentation only: nothing here touches the simulation. AbilityFx calls in
## from its cast, impact, buff and passive_idle hooks (keys "bivouac:Q/W/E/R"
## and "passive:bivouac"), so the same synced effect events draw them online.
##   Q Burst Seal  foam_stream(): cream foam sprayed along a 6 m line;
##                 foam_crust(): a crust of set foam on each slowed enemy.
##   W Patch       patch_throw(): a spinning hex panel flies to the ally, then
##                 a HexShell that cracks as the shield drains.
##   E Bounce      bounce(): a take-off puff, a 2 m landing marker everyone
##                 sees (team band from AbilityFx.mark_zone), and a dust and
##                 canvas shockwave on landing.
##   R Inflate     DomeFx: a quilted canvas dome on inflated orange ribs, a red
##                 rim on the enemy side, a floating health bar, tears at 66%
##                 and 33% health, a burst into strips with a white ring to
##                 5 m when broken, and a quiet deflate on natural expiry.
##                 dress_dome(entity) binds one to the kit's dome entity,
##                 reading hp / max_hp and the popped / deflated signals
##                 (all guarded, so a dome without them still draws).
##   Passive       SeamGlow: seams glowing while Pressurized is on
##                 (champion.passive_active, else health above 60%), a hex
##                 ripple where each hit lands, and a hiss puff when it turns off.
## Colors stay in Bivouac's warm cream and amber hue with safety-orange tape.

## The soft things themselves: foam, cushions, jets of air.
const Kit := preload("res://visuals/fx_kits/bivouac.gd")

const CREAM := Color("FFF1CC")
const FOAM := Color("FFF8E8")
const TAPE := Color("FFCA3D")
const CANVAS := Color("FFE7A0")
const SOFT := Color("8A7A64")
## The rim the enemy side sees around the dome.
const ENEMY_RIM := Color(1.0, 0.25, 0.2)

const Q_LENGTH := 6.0
const Q_WIDTH := 1.2
const Q_SLOW := 1.5
const W_SHIELD := 2.5
const E_HOP := 5.0
const E_AIR := 0.45
const E_LAND := 2.0
const R_RADIUS := 5.0
const R_DELAY := 0.3
const R_LIFE := 5.0
## Health fractions where the canvas tears.
const TEARS := [0.66, 0.33]


## Lets the skin Bivouac wears draw `thing` itself (FxKit.dress): the dome, the
## patch shell, or {"what": "stream", "crust", "panel" or "landing"} with its
## sizes. True when it did, so the plain one stays away.
static func _skinned(thing, root: Node3D, rec: Dictionary) -> bool:
	return rec.has("skin") and FxKit.for_rec(rec) != null and FxKit.for_rec(rec).dress(thing, root, rec)


# ------------------------------------------------------------------- Q

## Burst Seal: foam sprayed from `u` toward `aim` along a `length` m line,
## leaving blobs of setting foam that fade with the slow.
static func foam_stream(u, aim: Vector3, rec: Dictionary, length := Q_LENGTH, width := Q_WIDTH) -> Node3D:
	if not AbilityFx._ok(u):
		return null
	var from := Vector3(u.global_position.x, 0.0, u.global_position.z)
	var dir := Vector3(aim.x - from.x, 0.0, aim.z - from.z)
	if dir.length() < 0.05:
		dir = -u.global_transform.basis.z
		dir.y = 0.0
	dir = dir.normalized()
	var root := AbilityFx.spawn_root(from, Q_SLOW + 1.0)
	if root == null:
		return null
	root.name = "BurstSeal"
	# Root's local +Z points along the spray.
	root.look_at(root.global_position - dir, Vector3.UP)
	if _skinned({"what": "stream", "length": length, "width": width, "secs": Q_SLOW}, root, rec):
		return root
	# The stream: a fat wet jet of foam racing down the line, plus orange specks.
	Kit.spray(root, length, width)
	AbilityFx.particles(root, {"tex": "dot", "col": TAPE, "amount": 16, "life": 0.4, "once": true,
		"pos": Vector3(0, 0.9, 0.5), "dir": Vector3(0, -0.1, 1), "spread": 10.0, "speed": length / 0.4,
		"size": 0.08, "explosive": 0.5})
	# A ground streak the width of the line, setting from wet to dull.
	var strip := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, length)
	strip.mesh = pm
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := _flat_mat(Color(rec.color, 0.0), AbilityFx.tex("streak"))
	strip.material_override = sm
	strip.position = Vector3(0, 0.05, length * 0.5)
	root.add_child(strip)
	var tw := strip.create_tween()
	tw.tween_property(sm, "albedo_color:a", 0.4, 0.3)
	tw.tween_property(sm, "albedo_color", Color(CREAM.darkened(0.15), 0.0), Q_SLOW).set_ease(Tween.EASE_IN)
	# Foam blobs that swell along the line as the spray reaches them.
	var n := int(length / 0.32)
	for i in n:
		var t := (i + 0.5) / n
		var side := randf_range(-0.42, 0.42) * width
		var blob := _foam_blob(root, Vector3(side, 0.06, t * length), randf_range(0.2, 0.42))
		blob.scale = Vector3.ONE * 0.01
		var bt := blob.create_tween()
		bt.tween_interval(t * 0.4)
		bt.tween_property(blob, "scale", Vector3(1.0, 0.8, 1.0), 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		bt.tween_interval(Q_SLOW * 0.6)
		bt.tween_property(blob, "scale", Vector3(0.6, 0.05, 0.6), Q_SLOW * 0.4).set_ease(Tween.EASE_IN)
	return root


## A crust of set foam on the feet of an enemy Burst Seal slowed, for `secs`.
static func foam_crust(target, secs := Q_SLOW, rec := {}) -> Node3D:
	if not AbilityFx._ok(target):
		return null
	var old: Node = target.get_node_or_null("FoamCrust")
	if old != null:
		old.name = "FoamCrustOld"
		old.queue_free()
	var sc := AbilityFx._scale(target)
	var root := Node3D.new()
	root.name = "FoamCrust"
	root.add_to_group("ability_fx")
	target.add_child(root)
	if _skinned({"what": "crust", "sc": sc, "secs": secs}, root, rec):
		root.create_tween().tween_callback(root.queue_free).set_delay(secs + 0.1)
		return root
	for i in 13:
		var a := i * 2.4 + randf_range(-0.2, 0.2)
		var r := (0.30 + 0.24 * RiseFx.odd(i)) * sc
		_foam_blob(root, Vector3(cos(a) * r, 0.1 * sc, sin(a) * r), randf_range(0.15, 0.27) * sc)
	root.scale = Vector3.ONE * 0.3
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(maxf(secs - 0.45, 0.1))
	tw.tween_property(root, "scale", Vector3(1.1, 0.05, 1.1), 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)
	return root


# ------------------------------------------------------------------- W

## Patch: a spinning hex panel flies from `src` to `target` and snaps on,
## then a hex shell holds round the ally while the shield lasts.
static func patch_throw(src, target, rec: Dictionary, secs := W_SHIELD) -> void:
	if not AbilityFx._ok(target):
		return
	var sc := AbilityFx._scale(target)
	var to: Vector3 = target.global_position + Vector3(0, 1.0 * sc, 0)
	var from := to
	if AbilityFx.viewer_sees(src) and src != target:
		from = src.global_position + Vector3(0.35, 1.2, 0)
	var fly := 0.0 if from.distance_to(to) < 0.3 else clampf(from.distance_to(to) / 22.0, 0.12, 0.32)
	var root := AbilityFx.spawn_root(from, fly + 0.5)
	if root == null:
		return
	var recipient: WeakRef = weakref(target)
	var initial = target.get("shield")
	var peak := [float(initial) if initial != null else 0.0]
	var panel := Node3D.new()
	root.add_child(panel)
	if not _skinned({"what": "panel"}, panel, rec):
		root.remove_child(panel)
		panel.free()
		panel = hex_panel(0.36, rec.color)
		root.add_child(panel)
	panel.name = "PatchPanel"
	panel.add_child(AbilityFx.sprite(TAPE, 0.6, "hex", Vector3.ZERO))
	var tw := root.create_tween().set_parallel()
	# Online, the shield can first appear and then break during flight.
	tw.tween_method(func(_t: float) -> void:
		var unit = recipient.get_ref()
		if unit != null and unit.get("shield") != null:
			peak[0] = maxf(peak[0], unit.shield), 0.0, 1.0, maxf(fly, 0.05))
	tw.tween_property(root, "global_position", to, maxf(fly, 0.05)).set_trans(Tween.TRANS_SINE)
	tw.tween_property(panel, "rotation:y", TAU * 3.0, maxf(fly, 0.05))
	tw.tween_property(panel, "rotation:x", PI * 0.5, maxf(fly, 0.05))
	tw.chain().tween_callback(func() -> void:
		panel.visible = false
		var ally = recipient.get_ref()
		if AbilityFx._ok(ally):
			var snap := AbilityFx.attach_root(ally, 0.6)
			if snap != null:
				AbilityFx.flash(snap, Vector3(0, 1.0 * sc, 0), CREAM, 0.9 * sc, 0.2)
				Kit.vent(snap, 10, 0.6 * sc, 0.5 * sc, 1.8, 1.0)
			if peak[0] > 0.0 and ally.shield <= 0.0:
				return
			var shell := HexShell.new()
			shell._start = peak[0]
			shell.target = ally
			shell.secs = secs
			shell.color = rec.color
			shell.rec = rec
			ally.add_child(shell))


## The bubble Patch puts round an ally: a clear skin under pressure that is there
## exactly while they take less damage. The panels over it are the shield.
static func bubble(z: BivouacKit.Bubble) -> void:
	if z.host == null:
		return
	if not z.has_meta("look"):
		var rec := FxCatalog.recipe("bivouac:W", "", z)
		FxKit.script_for(rec)
		var skin := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 32
		ball.rings = 16
		skin.mesh = ball
		skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = _bubble_shader()
		m.set_shader_parameter("skin", SkinKit.toned(rec.color))
		m.set_shader_parameter("seam", SkinKit.toned(rec.accent))
		SkinKit.painting = null
		skin.material_override = m
		z.add_child(skin)
		z.set_meta("look", skin)
	var sc := AbilityFx._scale(z.host)
	var t := z.total - z.left
	var grown := clampf(t / 0.25, 0.05, 1.0)
	var wobble := 0.03 * sin(t * 7.0)
	var look: MeshInstance3D = z.get_meta("look")
	look.position.y = 0.98 * sc
	look.scale = Vector3(1.02 + wobble, 1.12 - wobble, 1.02 + wobble) * sc * grown


static var _bubble_code: Shader

static func _bubble_shader() -> Shader:
	if _bubble_code == null:
		_bubble_code = Shader.new()
		_bubble_code.code = """shader_type spatial;
// Patch's bubble: clear in the middle, thick at the rim, with four seams.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
uniform vec4 skin : source_color;
uniform vec4 seam : source_color;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float line = 1.0 - smoothstep(0.0, 0.035, abs(fract(UV.x * 4.0) - 0.5) * sin(UV.y * 3.14159));
	float shine = smoothstep(0.93, 0.98, dot(NORMAL, normalize(vec3(-0.45, 0.6, 0.65))));
	ALBEDO = mix(skin.rgb, seam.rgb, line * 0.8) + shine;
	ALPHA = clamp(rim * 0.75 + line * 0.22 + shine * 0.8 + 0.05, 0.0, 0.9);
}
"""
	return _bubble_code


## A flat hexagonal patch panel with an orange tape cross (Patch's card).
static func hex_panel(radius: float, col: Color) -> Node3D:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = radius * 0.16
	c.radial_segments = 6
	c.rings = 1
	body.mesh = c
	body.material_override = _solid_mat(col.lerp(CREAM, 0.4), 0.6)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(body)
	for a in [45.0, -45.0]:
		var tape := MeshInstance3D.new()
		tape.mesh = AbilityFx._box(Vector3(radius * 1.5, radius * 0.2, radius * 0.24))
		tape.material_override = _solid_mat(TAPE, 1.2)
		tape.rotation_degrees = Vector3(0, a, 0)
		tape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(tape)
	return n


# ------------------------------------------------------------------- E

## Bounce: a puff ring as `u` takes off, a `land_r` m landing marker at
## `dest` everyone can read for the `air` seconds of the hop (with the
## caster's team band). The dust and canvas shockwave (landing_shock) comes
## from the landing zone through AbilityFx.area_land(), only if it lands.
static func bounce(u, dest: Vector3, rec: Dictionary, air := E_AIR, land_r := E_LAND, ability = null) -> void:
	if not AbilityFx._ok(u):
		return
	var sc := AbilityFx._scale(u)
	var team: int = u.team
	var viewer := Game.viewer_team()
	var start := AbilityFx.spawn_root(Vector3(u.global_position.x, 0.0, u.global_position.z), 1.2) if viewer < 0 or Game.can_see(viewer, u) else null
	if start != null:
		Kit.vent(start, 14, 0.4 * sc, 0.8 * sc, 3.2, 0.6)
	# The landing shockwave is drawn by AbilityFx.area_land() when the hop's
	# landing zone actually lands, so an interrupted hop shows none.
	landing_marker(dest, team, rec, air, land_r, ability)


## The landing marker: a ring and the recipe's ground pattern, banded in
## `team`'s color (thick with teeth for enemies).
static func landing_marker(dest: Vector3, team: int, rec: Dictionary, air := E_AIR, land_r := E_LAND, ability = null) -> Node3D:
	if not Game.viewer_sees_landing(team, dest):
		return null
	var root := AbilityFx.spawn_root(Vector3(dest.x, 0.0, dest.z), air + 0.2)
	if root == null:
		return null
	root.name = "BounceMarker"
	var m := AbilityFx.ground_decal(root, Vector3.ZERO, rec, land_r, TAPE, rec.ground if rec.ground != "" else "rings")
	AbilityFx.mark_zone(m, team, ability)
	if ability == null:
		# Bounce knocks up: read as hard crowd control even without its data.
		m.set_shader_parameter("edge_color", AbilityFx.STUN_EDGE)
		m.set_shader_parameter("rim_style", 1)
	m.set_shader_parameter("intensity", 0.9)
	return root


## The landing: a crash mat bursts open under him, cushions all around, and the
## air goes out of it `land_r` wide.
static func landing_shock(dest: Vector3, rec: Dictionary, land_r := E_LAND) -> void:
	var root := AbilityFx.spawn_root(Vector3(dest.x, 0.0, dest.z), 1.4)
	if root == null:
		return
	root.name = "BounceLand"
	if _skinned({"what": "landing", "radius": land_r}, root, rec):
		return
	Kit.cushions(root, 10, land_r * 0.62, Vector3(1.05, 0.62, 0.8), 0.8)
	Kit.cushions(root, 6, land_r * 0.3, Vector3(0.75, 0.34, 0.65), 0.7, 0.03)
	Kit.vent(root, 18, land_r * 0.6, 0.95, 3.0, 0.6, 0.05)
	Kit.vent(root, 12, land_r * 0.7, 0.7, 2.0, 0.9, 0.45)
	# Canvas scraps flicked up by the squash.
	var scraps := AbilityFx.particles(root, {"tex": "frame", "col": CANVAS, "amount": 12, "life": 0.7, "once": true,
		"pos": Vector3(0, 0.2, 0), "dir": Vector3.UP, "spread": 60.0, "speed": 4.0, "size": 0.2,
		"gravity": Vector3(0, -12, 0), "explosive": 0.8})
	scraps.angle_max = 360.0
	scraps.angular_velocity_min = -300.0
	scraps.angular_velocity_max = 300.0
	AbilityFx.flash(root, Vector3(0, 0.4, 0), CREAM, land_r * 0.8, 0.2)


# ------------------------------------------------------------------- R

## Inflate's ripcord: a burst of canvas out of the canister on `u`.
static func ripcord(u, rec: Dictionary) -> void:
	var root := AbilityFx.attach_root(u, 1.0)
	if root == null:
		return
	var sc := AbilityFx._scale(u)
	AbilityFx.flash(root, Vector3(0, 1.4 * sc, -0.3), CREAM, 1.4 * sc, 0.25)
	AbilityFx.particles(root, {"tex": "frame", "col": CANVAS, "amount": 16, "life": 0.5, "once": true,
		"pos": Vector3(0, 1.6 * sc, -0.3), "dir": Vector3.UP, "spread": 70.0, "speed": 3.5, "size": 0.22 * sc,
		"gravity": Vector3(0, -4, 0), "explosive": 0.9})
	AbilityFx.particles(root, {"tex": "dot", "col": TAPE, "amount": 8, "life": 0.4, "once": true,
		"pos": Vector3(0, 1.6 * sc, -0.3), "spread": 180.0, "speed": 2.5, "size": 0.08, "explosive": 0.9})


## Dresses the kit's dome entity: binds an unbound dome drawn by the cast
## (if one stands within a meter) or builds a new one on it.
static func dress_dome(entity, radius := R_RADIUS) -> DomeFx:
	if not AbilityFx.enabled() or entity == null or not is_instance_valid(entity):
		return null
	var w = Game.world
	if w == null or not is_instance_valid(w):
		return null
	for d in w.get_tree().get_nodes_in_group("bivouac_dome_fx"):
		if d is DomeFx and d.entity == null and not d.finished \
				and Game.flat_dist(d.global_position, entity.global_position) < 1.0:
			d.bind(entity)
			return d
	var team: int = entity.get("team") if entity.get("team") != null else Game.TEAM_BLUE
	var dome := DomeFx.new()
	dome.team = team
	dome.radius = float(entity.get("dome_radius")) if entity.get("dome_radius") != null else radius
	if not AbilityFx.spawn_into_world(dome, Vector3(entity.global_position.x, 0.0, entity.global_position.z)):
		return null
	dome.bind(entity)
	return dome


## A dome with no entity behind it yet: drawn by the cast after the 0.3 s
## ripcord delay, so the shape shows even before (or without) the kit's
## dome entity; dress_dome() adopts it when the entity turns up. Unbound,
## it deflates after `life` seconds.
static func dome_at(pos: Vector3, team: int, radius := R_RADIUS, life := R_LIFE) -> DomeFx:
	var dome := DomeFx.new()
	dome.team = team
	dome.radius = radius
	dome.life = life
	if not AbilityFx.spawn_into_world(dome, Vector3(pos.x, 0.0, pos.z)):
		return null
	return dome


## The tear stage for a health fraction: 0 whole, 1 below 66%, 2 below 33%.
static func tear_stage(frac: float) -> int:
	var s := 0
	for t in TEARS:
		if frac <= t:
			s += 1
	return s


# ------------------------------------------------------------- helpers

static func _foam_blob(parent: Node3D, pos: Vector3, r: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	mi.mesh = s
	mi.material_override = _solid_mat(FOAM.lerp(CREAM, randf()), 0.12)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
	return mi


## A soft-lit solid material with a little glow of its own.
static func _solid_mat(col: Color, glow := 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = glow
	return m


## Canvas you can see the wearer through, still shaded like cloth.
static func _quilt_mat(col: Color) -> StandardMaterial3D:
	var m := _solid_mat(col, 0.1)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


## An unshaded, alpha-blended flat material (decals, tears).
static func _flat_mat(col: Color, texture: Texture2D = null, additive := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = col
	if texture != null:
		m.albedo_texture = texture
	return m


# --------------------------------------------------------------- nodes

## Patch's shield shell: a ring of hex plates round the ally that cracks
## as the shield drains (from the unit's shield, read each frame) and
## shatters when it is gone or after `secs`.
class HexShell extends Node3D:
	var target: Node3D
	var secs := 2.5
	var color := CANVAS
	var rec := {}
	var cracks := 0
	var _t := 0.0
	var _start := 0.0
	var _plates: Array[MeshInstance3D] = []
	var _crack_nodes: Array[Node3D] = []
	var _done := false
	const PLATE_ALPHA := 0.55

	func _ready() -> void:
		name = "PatchShell"
		add_to_group("ability_fx")
		var sc := AbilityFx._scale(target)
		var s = target.get("shield")
		if s != null:
			_start = maxf(_start, float(s))
		var tw := create_tween()
		scale = Vector3.ONE * 0.6
		tw.tween_property(self, "scale", Vector3.ONE, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		if BivouacFx._skinned(self, self, rec):
			return
		# Two staggered rings of six quilted hex patches, facing out.
		var seams := []
		for row in 2:
			for i in 6:
				var a := TAU * (i + 0.5 * row) / 6.0
				var p := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = 0.24 * sc
				c.bottom_radius = 0.33 * sc
				c.height = 0.09 * sc
				c.radial_segments = 6
				c.rings = 1
				p.mesh = c
				p.material_override = BivouacFx._quilt_mat(Color(color.lerp(CREAM, 0.4), PLATE_ALPHA))
				p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var r := 0.7 * sc
				var out := Vector3(cos(a), 0, sin(a))
				# The plate's flat face (cylinder axis, local Y) points outward.
				p.transform = Transform3D(Basis.looking_at(-out, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5),
					out * r + Vector3(0, (0.65 + 0.5 * row) * sc, 0))
				add_child(p)
				_plates.append(p)
				seams.append([Transform3D(Basis.looking_at(-out, Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.6 * sc),
					out * (r + 0.06 * sc) + Vector3(0, (0.65 + 0.5 * row) * sc, 0)), 0.02 * i, 0.12 * sc])
		# Every patch is sealed with a line of hot tape.
		StrandFx.up(self, StrandFx.sign_of("patch", [Vector2(0, 0.5), Vector2(0.43, 0.25), Vector2(0.43, -0.25), Vector2(0, -0.5), Vector2(-0.43, -0.25), Vector2(-0.43, 0.25)]),
			StrandFx.tint(TAPE), seams, secs + 0.6, {"taper": 0.0, "draw_time": 0.35, "strength": 0.7})

	func _process(delta: float) -> void:
		if _done:
			return
		_t += delta
		rotation.y += delta * 0.6
		var frac := 1.0 - clampf(_t / maxf(secs, 0.1), 0.0, 1.0)
		if is_instance_valid(target):
			var s = target.get("shield")
			# Online the grant can arrive in a snapshot after the panel.
			if s != null and _start <= 0.0:
				_start = float(s)
			if s != null and _start > 0.0:
				frac = clampf(float(s) / _start, 0.0, 1.0)
		# A crack every quarter of the shield spent.
		var want := clampi(int((1.0 - frac) * 4.0), 0, 3)
		while cracks < want:
			_crack()
		if frac <= 0.0 or _t >= secs + 0.1:
			_shatter()

	func _crack() -> void:
		cracks += 1
		var p: MeshInstance3D = _plates[(cracks * 5) % _plates.size()]
		var line := AbilityFx.sprite(Color.WHITE, 0.5, "slash", p.position * 1.02)
		add_child(line)
		_crack_nodes.append(line)
		for q in _plates:
			var m := q.material_override as StandardMaterial3D
			m.albedo_color.a = PLATE_ALPHA - 0.1 * cracks

	func _shatter() -> void:
		_done = true
		# Nothing where the viewer can't see: it would give the wearer away.
		var root := AbilityFx.spawn_root(global_position, 0.8) if AbilityFx.viewer_sees(target) else null
		if root != null:
			Kit.vent(root, 10, 0.6, 0.55, 2.2, 1.2)
			AbilityFx.particles(root, {"tex": "hex", "col": Color(color.lerp(Color.WHITE, 0.4), 0.9), "amount": 14,
				"life": 0.45, "once": true, "pos": Vector3(0, 1.0, 0), "sphere": 0.6, "spread": 180.0, "speed": 2.4,
				"size": 0.2, "gravity": Vector3(0, -6, 0), "explosive": 0.9})
		queue_free()


## The passive's seam glow on Bivouac: air under pressure running round the
## suit's seams while Pressurized is on, with a wisp off the valves now and
## then, a hex ripple where each hit lands, and two jets when it turns off. Reads champ.passive_active when the kit has it, else health
## above 60%. Works on puppets too (health and the flag come from the server).
class SeamGlow extends Node3D:
	var champ: Node3D
	var rec := {}
	var on := true
	var _hp := -1.0
	var _ripple_cd := 0.0
	var _glow := 1.0
	var _seams: StrandFx.Strands
	var _next_wisp := 1.0

	func _ready() -> void:
		name = "SeamGlow"
		var sc := AbilityFx._scale(champ)
		var col: Color = rec.get("color", CREAM)
		var hoops := []
		for h in [0.62, 1.22]:
			hoops.append([Transform3D(Basis.from_scale(Vector3.ONE * 0.52 * sc), Vector3(0, h * sc, 0)), 0.0, 0.13 * sc])
		_seams = StrandFx.up(self, StrandFx.hoop(), StrandFx.tint(col.lerp(TAPE, 0.35)), hoops, 1e6,
			{"taper": 0.0, "beads": 3.0, "bead_speed": 0.5, "bead_power": 1.0})
		on = _is_on()

	func _is_on() -> bool:
		if not is_instance_valid(champ):
			return false
		var pa = champ.get("passive_active")
		if pa != null:
			return bool(pa)
		var mh = champ.get("max_hp")
		var hp = champ.get("hp")
		if mh == null or hp == null or float(mh) <= 0.0:
			return true
		return float(hp) / float(mh) > 0.6

	func _process(delta: float) -> void:
		if not is_instance_valid(champ):
			return
		var alive = champ.get("alive")
		var now := _is_on() and (alive == null or bool(alive))
		if on and not now:
			hiss()
		on = now
		_glow = move_toward(_glow, 1.0 if on else 0.0, delta / 0.3)
		_seams.mat.set_shader_parameter("strength", 0.6 * _glow)
		visible = _glow > 0.01
		_next_wisp -= delta
		if _next_wisp <= 0.0 and on and is_visible_in_tree():
			_next_wisp = 2.4
			wisp()
		_ripple_cd -= delta
		var hp = champ.get("hp")
		if hp != null:
			if _hp >= 0.0 and float(hp) < _hp - 0.5 and on and _ripple_cd <= 0.0:
				ripple()
				_ripple_cd = 0.12
			_hp = float(hp)

	## A breath of air off the shoulder valves.
	func wisp() -> void:
		var sc := AbilityFx._scale(champ)
		var root := AbilityFx.attach_root(champ, 1.2)
		if root != null:
			PuffFx.burst(root, Kit.AIR[0], Kit.AIR[1], [[Vector3(0.3, 1.5, 0) * sc, Vector3(0.8, 1.2, 0), 0.22 * sc, 0.0],
				[Vector3(-0.3, 1.5, 0) * sc, Vector3(-0.8, 1.2, 0), 0.22 * sc, 0.1], [Vector3(0.32, 1.52, 0) * sc, Vector3(1.1, 1.5, 0), 0.16 * sc, 0.12]], 0.8, 0.4)

	## A hex ripple where a hit lands on the suit.
	func ripple() -> void:
		var sc := AbilityFx._scale(champ)
		var a := randf() * TAU
		var pos := Vector3(cos(a) * 0.45 * sc, randf_range(0.7, 1.5) * sc, sin(a) * 0.45 * sc)
		var r := FxCatalog.recipe("passive:bivouac/ripple")
		var root := AbilityFx.attach_root(champ, 0.6)
		if root == null:
			return
		root.name = "SeamRipple"
		StrandFx.up(root, StrandFx.sign_of("dent", [Vector2(0, 0.5), Vector2(0.43, 0.25), Vector2(0.43, -0.25), Vector2(0, -0.5), Vector2(-0.43, -0.25), Vector2(-0.43, 0.25)]),
			StrandFx.tint(r.accent), [[Transform3D(Basis.looking_at(-pos * Vector3(1, 0, 1), Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.5 * sc), pos), 0.0, 0.14 * sc],
			[Transform3D(Basis.looking_at(-pos * Vector3(1, 0, 1), Vector3.UP) * Basis.from_scale(Vector3.ONE * 0.8 * sc), pos), 0.07, 0.1 * sc]], 0.4, {"taper": 0.0})

	## The suit losing pressure: both shoulder valves blow.
	func hiss() -> void:
		var root := AbilityFx.attach_root(champ, 1.0)
		if root == null:
			return
		root.name = "SeamHiss"
		var sc := AbilityFx._scale(champ)
		for x in [-1.0, 1.0]:
			Kit.jet(root, Vector3(0.35 * x, 1.5, 0) * sc, Vector3(x, 0.6, 0.1), 0.42 * sc, 0.5)


## Inflate's dome: a cream canvas hemisphere with orange tape ribs and a
## soft inner light; a thick red rim when seen by the enemy side, a thin
## cream one for allies; the team band on the ground from mark_zone; a
## health bar floating over the top; tears at 66% and 33% health. pop()
## bursts it into strips with a white ring out to its edge; deflate() sags
## it quietly into nothing. Bound to the kit's dome entity, it follows its
## hp / max_hp and its popped / deflated signals, and when the entity goes
## without either it pops at zero health or deflates otherwise.
class DomeFx extends Node3D:
	var team := 0
	var radius := R_RADIUS
	## Seconds an unbound dome stands before it deflates (0: until told).
	var life := 0.0
	var entity: Node = null
	var frac := 1.0
	var tears := 0
	var finished := false
	var popped := false
	var _t := 0.0
	var _canvas: Node3D
	var _canvas_mat: ShaderMaterial
	var _rim_mat: StandardMaterial3D
	var _bar: Node3D
	var _bar_fill: MeshInstance3D
	var _tear_nodes: Array[Node3D] = []

	const BAR_W := 2.2

	func _ready() -> void:
		name = "BivouacDome"
		add_to_group("bivouac_dome_fx")
		_build()
		# Balloon up from the canister.
		_canvas.scale = Vector3(0.12, 0.05, 0.12)
		var tw := create_tween()
		tw.tween_property(_canvas, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		# On the dome itself: it is put in its place only after this.
		Kit.vent(self, 26, radius * 0.7, 0.9, 0.5, 0.7, 0.18)

	func bind(e: Node) -> void:
		entity = e
		life = 0.0
		for s in ["popped", "dome_popped"]:
			_hook(e, s, pop)
		for s in ["deflated", "dome_deflated", "expired"]:
			_hook(e, s, deflate)
		_read()

	## Connects `e`'s signal `sig` (whatever it carries) to `f`.
	func _hook(e: Node, sig: String, f: Callable) -> void:
		if not e.has_signal(sig):
			return
		var n := 0
		for d in e.get_signal_list():
			if d.name == sig:
				n = d.args.size()
		var c := f.unbind(n) if n > 0 else f
		if not e.is_connected(sig, c):
			e.connect(sig, c)

	func _build() -> void:
		var hostile := AbilityFx.is_hostile(team)
		var rec := FxCatalog.recipe("bivouac:R", "", self)
		_canvas = Node3D.new()
		_canvas.name = "Canvas"
		add_child(_canvas)
		var shell := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = radius
		sm.height = radius
		sm.is_hemisphere = true
		sm.radial_segments = 48
		sm.rings = 16
		shell.mesh = sm
		_canvas_mat = ShaderMaterial.new()
		_canvas_mat.shader = _canvas_shader()
		_canvas_mat.set_shader_parameter("canvas", CREAM)
		_canvas_mat.set_shader_parameter("rim", ENEMY_RIM if hostile else CREAM)
		_canvas_mat.set_shader_parameter("rim_power", 1.4 if hostile else 0.7)
		shell.material_override = _canvas_mat
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_canvas.add_child(shell)
		# Orange seal-tape ribs over the top, and a tape band round the base.
		var ribs := MeshInstance3D.new()
		ribs.name = "Ribs"
		ribs.mesh = _rib_mesh(radius * 1.004, 8, 0.11)
		ribs.material_override = BivouacFx._solid_mat(TAPE, 0.35)
		ribs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_canvas.add_child(ribs)
		# Fat canvas bolsters hold the skirt down all the way round.
		var bolsters := []
		var own := BivouacFx._skinned(self, _canvas, rec)
		for i in 0 if own else 32:
			var a := TAU * i / 32.0
			var here := Vector3(cos(a), 0, sin(a)) * (radius - 0.18)
			bolsters.append([Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.42, 0.34, 1.05)), here), 0.16 + 0.005 * i])
		if not own:
			RiseFx.up(_canvas, Kit.cushion(), Kit.FOLD, Kit.CANVAS, bolsters, 1e4, 0.08)
		# The rim on the ground: thick red for the enemy side, thin cream for allies.
		var rim := MeshInstance3D.new()
		rim.name = "Rim"
		var t := TorusMesh.new()
		var w := 0.16 if hostile else 0.06
		t.inner_radius = radius - w
		t.outer_radius = radius + w
		t.rings = 64
		t.ring_segments = 6
		rim.mesh = t
		rim.scale = Vector3(1, 0.4, 1)
		rim.position = Vector3(0, 0.05, 0)
		_rim_mat = BivouacFx._flat_mat(Color(ENEMY_RIM if hostile else CREAM, 0.95), null, true)
		rim.material_override = _rim_mat
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rim)
		var gm := AbilityFx.ground_decal(self, Vector3.ZERO, rec, radius, TAPE, "canvas")
		AbilityFx.mark_zone(gm, team, null)
		gm.set_shader_parameter("edge_color", TAPE)
		gm.set_shader_parameter("intensity", 0.35)
		# A soft light inside the canvas.
		var lamp := OmniLight3D.new()
		lamp.light_color = CREAM
		lamp.light_energy = 0.8
		lamp.omni_range = radius * 1.1
		lamp.position = Vector3(0, radius * 0.4, 0)
		_canvas.add_child(lamp)
		# The floating health bar.
		_bar = Node3D.new()
		_bar.name = "HealthBar"
		_bar.position = Vector3(0, radius + 0.7, 0)
		add_child(_bar)
		var back := MeshInstance3D.new()
		var bq := QuadMesh.new()
		bq.size = Vector2(BAR_W + 0.08, 0.26)
		back.mesh = bq
		back.material_override = _bar_mat(Color(0.05, 0.06, 0.1, 0.85), 0)
		_bar.add_child(back)
		_bar_fill = MeshInstance3D.new()
		_bar_fill.name = "Fill"
		_bar_fill.mesh = QuadMesh.new()
		_bar_fill.material_override = _bar_mat(ENEMY_RIM if hostile else CANVAS, 1)
		_bar.add_child(_bar_fill)
		_set_bar(1.0)

	func _bar_mat(col: Color, prio: int) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.no_depth_test = true
		m.render_priority = 10 + prio
		m.albedo_color = col
		return m

	func _set_bar(f: float) -> void:
		var q := _bar_fill.mesh as QuadMesh
		var w := maxf(BAR_W * f, 0.001)
		q.size = Vector2(w, 0.18)
		q.center_offset = Vector3(-(BAR_W - w) * 0.5, 0, 0)

	func _process(delta: float) -> void:
		if finished:
			return
		_t += delta
		if entity != null:
			if not is_instance_valid(entity) or (entity.get("alive") != null and not bool(entity.alive)):
				var last := frac
				entity = null
				if last <= 0.01:
					pop()
				else:
					deflate()
				return
			global_position = Vector3(entity.global_position.x, 0.0, entity.global_position.z)
			_read()
		elif life > 0.0 and _t >= life:
			deflate()
		_canvas_mat.set_shader_parameter("time", _t)

	func _read() -> void:
		var hp = entity.get("hp")
		var mh = entity.get("max_hp")
		if hp != null and mh != null and float(mh) > 0.0:
			set_health(float(hp) / float(mh))

	## Shows `f` of the dome's health: the bar, and the tears at 66% and 33%.
	func set_health(f: float) -> void:
		frac = clampf(f, 0.0, 1.0)
		_set_bar(frac)
		var want := BivouacFx.tear_stage(frac)
		while tears < want:
			_tear()
		_canvas_mat.set_shader_parameter("damage", 1.0 - frac)

	## A patch-tear on the canvas: a dark rip with an orange tape cross.
	func _tear() -> void:
		tears += 1
		var spots := [[0.4, 0.5], [2.6, 0.35], [4.4, 0.75], [1.5, 0.25], [3.5, 0.6], [5.5, 0.4]]
		for k in 3:
			var s: Array = spots[(tears - 1) * 3 + k]
			var az: float = s[0]
			var el: float = s[1]
			var n := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az))
			var tear := Node3D.new()
			tear.name = "Tear"
			_canvas.add_child(tear)
			# Facing out of the canvas (the quads face local +Z).
			tear.transform = Transform3D(Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.95 else Vector3.FORWARD), n * radius * 1.01)
			var rip := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.8, 1.8)
			rip.mesh = q
			rip.material_override = BivouacFx._flat_mat(Color(0.18, 0.12, 0.08, 0.95), AbilityFx.tex("slash"))
			rip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			tear.add_child(rip)
			for a in [40.0, -40.0]:
				var tape := MeshInstance3D.new()
				var tq := QuadMesh.new()
				tq.size = Vector2(1.5, 0.2)
				tape.mesh = tq
				tape.material_override = BivouacFx._flat_mat(TAPE)
				tape.rotation_degrees = Vector3(0, 0, a)
				tape.position = Vector3(0, 0, 0.01)
				tear.add_child(tape)
			_tear_nodes.append(tear)
		var root := AbilityFx.spawn_root(global_position, 0.6)
		if root != null:
			AbilityFx.particles(root, {"tex": "frame", "col": CANVAS, "amount": 6, "life": 0.5, "once": true,
				"pos": Vector3(0, radius * 0.6, 0), "sphere": radius * 0.5, "spread": 180.0, "speed": 1.5,
				"size": 0.2, "gravity": Vector3(0, -5, 0)})

	## Broken: the canvas bursts out in strips with a white ring to the edge.
	func pop() -> void:
		if finished:
			return
		finished = true
		popped = true
		set_health(0.0)
		var root := AbilityFx.spawn_root(global_position, 1.6)
		if root != null:
			root.name = "DomePop"
			AbilityFx.shock_ring(root, Vector3.ZERO, Color.WHITE, radius / 0.95, 0.55, 0.14)
			AbilityFx.flash(root, Vector3(0, radius * 0.4, 0), Color.WHITE, radius * 1.1, 0.2)
			Kit.vent(root, 24, radius * 0.48, 1.3, 4.5, 1.6)
			Kit.vent(root, 14, radius * 0.3, 1.3, 3.0, 2.6)
			for i in 18:
				var a := TAU * i / 18.0 + randf_range(-0.1, 0.1)
				var el := randf_range(0.15, 1.2)
				var n := Vector3(cos(el) * cos(a), sin(el), cos(el) * sin(a))
				var strip := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(0.4, randf_range(1.4, 2.4))
				strip.mesh = q
				strip.material_override = BivouacFx._flat_mat(TAPE if i % 4 == 0 else CANVAS)
				strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(strip)
				strip.position = n * radius * 0.95
				strip.rotation = Vector3(randf() * TAU, a, randf() * TAU)
				var out := n * radius * 0.5 + Vector3(n.x, 0.0, n.z).normalized() * radius * 0.5
				var tw := strip.create_tween().set_parallel()
				tw.tween_property(strip, "position", strip.position + out + Vector3(0, 1.0, 0), 0.5).set_ease(Tween.EASE_OUT)
				tw.tween_property(strip, "rotation", strip.rotation + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), 1.0)
				tw.chain().tween_property(strip, "position:y", 0.05, 0.5).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(strip.material_override, "albedo_color:a", 0.0, 0.5)
		queue_free()

	## Ran its full time: the canvas sags and folds away, quietly.
	func deflate() -> void:
		if finished:
			return
		finished = true
		_bar.visible = false
		_rim_mat.albedo_color.a = 0.4
		var tw := create_tween().set_parallel()
		tw.tween_property(_canvas, "scale", Vector3(0.18, 0.03, 0.18), 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_method(func(v: float) -> void: _canvas_mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
		tw.tween_property(_rim_mat, "albedo_color:a", 0.0, 0.9)
		tw.chain().tween_callback(queue_free)
		Kit.vent(self, 22, radius * 0.62, 0.8, 1.6, 0.4)

	## Inflated tubes from the base to the crown along `n` meridians, `w` thick.
	static func _rib_mesh(r: float, n: int, w: float) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var steps := 16
		var sides := 6
		for k in n:
			var az := TAU * k / n
			var side := Vector3(-sin(az), 0, cos(az))
			var rows := []
			for i in steps + 1:
				var e := PI * 0.5 * i / steps
				var out := Vector3(cos(e) * cos(az), sin(e), cos(e) * sin(az))
				var row := []
				# Thinner toward the crown so the ribs meet cleanly.
				var fat := w * (1.0 - 0.55 * i / steps)
				for q in sides:
					var b := TAU * q / sides
					var way := side * cos(b) + out * sin(b)
					row.append([out * r + way * fat, way])
				rows.append(row)
			for i in steps:
				for q in sides:
					var p := (q + 1) % sides
					for v: Array in [rows[i][q], rows[i + 1][p], rows[i][p], rows[i][q], rows[i + 1][q], rows[i + 1][p]]:
						st.set_normal(v[1])
						st.add_vertex(v[0])
		return st.commit()

	## One shared Shader, so the loading screen's warm-up compiles the same one.
	static var _canvas_cache: Shader

	static func _canvas_shader() -> Shader:
		if _canvas_cache != null:
			return _canvas_cache
		var s := Shader.new()
		s.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
uniform vec4 canvas : source_color;
uniform vec4 rim : source_color;
uniform float rim_power = 1.0;
uniform float damage = 0.0;
uniform float fade = 1.0;
uniform float time = 0.0;
varying vec3 lp;
varying vec3 ln;
void vertex() { lp = VERTEX; ln = NORMAL; }
void fragment() {
	// The hemisphere's flat underside would flicker against the deck.
	if (ln.y < -0.5) {
		discard;
	}
	float fres = pow(max(1.0 - abs(dot(NORMAL, VIEW)), 0.00001), 2.2);
	float size = length(lp);
	// Quilted panels: each cell bulges with the air behind it, and the seams
	// between them are drawn in and stitched.
	float az = atan(lp.z, lp.x) / 6.2831853 * 24.0;
	float el = asin(clamp(lp.y / size, 0.0, 1.0)) / 1.5708 * 6.0;
	vec2 cell = vec2(fract(az), fract(el)) - 0.5;
	float across = cos(el / 6.0 * 1.5708) + 0.02;
	float seam = min((0.5 - abs(cell.x)) * across * 2.0, 0.5 - abs(cell.y));
	float puff = smoothstep(0.0, 0.30, seam);
	float thread = (1.0 - smoothstep(0.02, 0.05, abs(seam - 0.10))) * step(0.5, fract(az * 9.0 + el * 9.0));
	// Lit from above and to the side like the rest of the match, each cell
	// with its own bright shoulder and shaded foot.
	float sun = 0.62 + 0.38 * clamp(dot(ln, normalize(vec3(-0.45, 0.8, 0.35))), 0.0, 1.0);
	float breathe = 0.02 * sin(time * 2.6);
	float shade = sun * mix(0.62, 1.0, puff) * (1.0 + 0.16 * cell.y);
	vec3 col = canvas.rgb * mix(vec3(0.86, 0.72, 0.50), vec3(1.0), puff) * shade * (1.0 - 0.3 * damage);
	col = mix(col, rim.rgb * 1.4, clamp(fres * rim_power, 0.0, 1.0));
	// Lamplight on the lower wall.
	col += canvas.rgb * vec3(0.20, 0.14, 0.05) * (1.0 - clamp(lp.y / size * 1.6, 0.0, 1.0));
	ALBEDO = col;
	// The side toward the camera is thin enough to follow the fight inside; the
	// far wall is real cloth.
	float near = 0.10 + 0.16 * (1.0 - puff) + 0.12 * thread + 0.42 * fres;
	float far = 0.62 + 0.18 * (1.0 - puff);
	ALPHA = clamp((FRONT_FACING ? near : far) + breathe + 0.08 * damage, 0.0, 0.9) * fade;
}
"""
		_canvas_cache = s
		return s
