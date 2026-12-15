class_name GeminiFx
extends RefCounted
## Gemini's own effects (Star Command, Voyager Test): two pilots, two
## colors. Gold is the Near pilot's blade, blue the Far pilot's launcher.
## Co-Pilot's extra hit (a blue bolt from Near, a gold slash from Far),
## Handoff's empowered hits, Crossover's swap flash (gold and blue trade
## places), Undock's split (a twin link between Gemini and the Far half),
## the half's bolts and Rejoin's blink.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (keyed on the recipe or the champion id "gemini"):
##   AbilityFx.cast     cast() for gemini:Q, gemini:W, gemini:E and gemini:R
##                      (E's "n" = the new form, 0 Near, 1 Far)
##   AbilityFx.passive  on_passive() for the kit's events (abilities/gemini_kit.gd):
##                      copilot (n 0 bolt / 1 slash), handoff (n), undock,
##                      rejoin (px/pz), twin_shot (target = "tgt"; the Far
##                      half's shots may arrive as passive:twin)

const GOLD := Color(1.0, 0.82, 0.35)
const BLUE := Color(0.36, 0.55, 1.0)
const WHITE := Color(0.95, 0.97, 1.0)
const UNDOCK_SECS := 6.0

## Undock links: Gemini's instance id -> link node, cleared on rejoin.
static var _links := {}


## True for a unit built from data/gemini.tres.
static func is_gemini(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "gemini"


static func _chest(u) -> Vector3:
	return u.global_position + Vector3(0, 1.0 * AbilityFx._scale(u), 0)


# ------------------------------------------------------------------ casts

## Draws gemini:Q/W/E/R. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	if not AbilityFx._ok(u):
		return false
	match str(ev.get("st", "")):
		"gemini:E":
			crossover(u, int(ev.get("n", 1)))
			return true
		"gemini:R":
			var root := AbilityFx.spawn_root(u.global_position, 1.0)
			if root != null:
				AbilityFx.flash(root, Vector3(0, 1.0, 0), WHITE, 2.0, 0.25)
				AbilityFx.shock_ring(root, Vector3.ZERO, GOLD, 1.6, 0.35, 0.08)
				AbilityFx.shock_ring(root, Vector3.ZERO, BLUE, 2.2, 0.45, 0.06)
				_stars(root, Vector3(0, 1.0, 0), GOLD, 12)
				_stars(root, Vector3(0, 1.0, 0), BLUE, 12)
			return true
	return false


## Crossover: the two pilots trade seats. Gold and blue rings spin past each
## other; the new form's color is the one that ends on top.
static func crossover(u, form: int) -> void:
	var root := AbilityFx.attach_root(u, 0.9)
	if root == null:
		return
	var now := BLUE if form == 1 else GOLD
	var was := GOLD if form == 1 else BLUE
	var a := AbilityFx._still_ring(root, Vector3(0, 0.0, 0), Color(was, 0.9), 0.9, 0.1)
	var b := AbilityFx._still_ring(root, Vector3(0, 0.0, 0), Color(now, 0.9), 0.5, 0.1)
	var tw := a.create_tween().set_parallel()
	tw.tween_property(a, "scale", Vector3(0.3, 1, 0.3), 0.3)
	tw.tween_property(a, "transparency", 1.0, 0.35)
	var tw2 := b.create_tween().set_parallel()
	tw2.tween_property(b, "scale", Vector3(1.3, 1, 1.3), 0.3)
	tw2.tween_property(b, "position:y", 1.2, 0.3)
	tw2.chain().tween_property(b, "transparency", 1.0, 0.3)
	AbilityFx.flash(root, Vector3(0, 1.0, 0), now, 1.2, 0.2)
	_stars(root, Vector3(0, 1.0, 0), now, 10)


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	var st := str(ev.get("st", ""))
	if st != "passive:gemini" and st != "passive:twin":
		return false
	var t = ev.get("tgt")
	match str(ev.get("pe", "")):
		"copilot":
			if AbilityFx._ok(u) and AbilityFx._ok(t):
				if int(ev.get("n", 0)) == 0:
					bolt(u, t, BLUE)
				else:
					slash(t, GOLD, 1.0)
		"handoff":
			if AbilityFx._ok(t):
				var col := BLUE if int(ev.get("n", 0)) == 1 else GOLD
				var root := AbilityFx.attach_root(t, 0.6)
				if root != null:
					AbilityFx.shock_ring(root, Vector3.ZERO, col, 1.0, 0.3, 0.08)
					AbilityFx.flash(root, Vector3(0, 1.0, 0), col, 1.0, 0.18)
		"undock":
			if AbilityFx._ok(u) and AbilityFx._ok(t):
				undock(u, t, float(ev.get("dur", UNDOCK_SECS)))
		"rejoin":
			rejoin(ev, u)
		"twin_shot":
			# From the Far half: the half Gemini's kit holds, else the event's
			# position (the kit sends it at the half).
			if not AbilityFx._ok(t):
				return true
			var half = null
			if AbilityFx._ok(u) and u.get("gemini") != null and AbilityFx._ok(u.gemini.half):
				half = u.gemini.half
			if half != null:
				bolt(half, t, BLUE)
				# The half's launcher kicks with each shot (offline and online).
				if half.get("model") != null and is_instance_valid(half.model):
					half.model.on_attack()
			elif ev.has("x") and ev.has("z"):
				var from := Vector3(float(ev.x), 0.8, float(ev.z))
				AbilityFx.beam(from, _chest(t), BLUE, 0.3, 0.08)
		_:
			return false
	return true


## A blue launcher bolt from `a` to `b`: a beam streak and a pop on the hit.
static func bolt(a, b, col: Color) -> void:
	AbilityFx.beam(_chest(a), _chest(b), col, 0.3, 0.08)
	var root := AbilityFx.attach_root(b, 0.5)
	if root != null:
		AbilityFx.flash(root, Vector3(0, 1.0 * AbilityFx._scale(b), 0), col, 1.2, 0.25)
		AbilityFx.shock_ring(root, Vector3.ZERO, col, 0.9, 0.3, 0.07)
		_stars(root, Vector3(0, 1.0, 0), col, 6)


## A gold blade slash across `t`: a crescent and sparks.
static func slash(t, col: Color, sc: float) -> void:
	var root := AbilityFx.attach_root(t, 0.5)
	if root == null:
		return
	var s := AbilityFx.sprite(col, 1.4 * sc, "slash", Vector3(0, 1.0 * AbilityFx._scale(t), 0))
	root.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "transparency", 1.0, 0.3)
	_stars(root, Vector3(0, 1.0, 0), col, 6)


## Undock: a flash where the Far half appears and a thin blue-gold link
## between the two halves for as long as they're apart.
static func undock(u, half, secs: float) -> void:
	_clear(u)
	var root := AbilityFx.attach_root(half, 0.8)
	if root != null:
		AbilityFx.flash(root, Vector3(0, 0.8, 0), BLUE, 1.6, 0.25)
		AbilityFx.shock_ring(root, Vector3.ZERO, BLUE, 1.4, 0.35, 0.08)
	var link := TwinLink.new()
	link.a = u
	link.b = half
	link.life = secs
	if AbilityFx.spawn_into_world(link, u.global_position):
		_links[u.get_instance_id()] = {"node": link, "half": half}


## Rejoin: Gemini blinks to the half; a gold-blue implosion where they meet.
static func rejoin(ev: Dictionary, u) -> void:
	var at := Vector3.ZERO
	if ev.has("px"):
		at = Vector3(float(ev.px), 0.0, float(ev.pz))
	elif AbilityFx._ok(u):
		at = u.global_position
	if AbilityFx._ok(u):
		_clear(u)
	var root := AbilityFx.spawn_root(Vector3(at.x, 0.0, at.z), 1.0)
	if root == null:
		return
	AbilityFx.collapse_ring(root, Vector3.ZERO, BLUE, 1.8, 0.3, 0.1)
	AbilityFx.collapse_ring(root, Vector3.ZERO, GOLD, 1.3, 0.3, 0.1)
	AbilityFx.flash(root, Vector3(0, 1.0, 0), WHITE, 1.6, 0.25)
	_stars(root, Vector3(0, 1.0, 0), GOLD, 10)


static func _clear(u) -> void:
	var d: Dictionary = _links.get(u.get_instance_id(), {})
	_links.erase(u.get_instance_id())
	if not d.is_empty() and is_instance_valid(d.get("node")):
		d.node.queue_free()


static func _stars(root: Node3D, pos: Vector3, col: Color, n: int) -> void:
	AbilityFx.particles(root, {"tex": "star", "col": col, "amount": n, "life": 0.5, "speed": 2.2,
		"dir": Vector3.UP, "spread": 180.0, "size": 0.16, "damping": 3.0, "once": true,
		"explosive": 1.0, "pos": pos})


## A thin dashed link between Gemini and its Far half, gold at Gemini's end
## and blue at the half's, redrawn each frame while both stand.
class TwinLink:
	extends Node3D
	var a
	var b
	var life := 6.0
	var _t := 0.0
	var _mi: MeshInstance3D
	var _mat: StandardMaterial3D

	func _ready() -> void:
		_mi = MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.025
		cyl.bottom_radius = 0.025
		cyl.height = 1.0
		cyl.radial_segments = 6
		_mi.mesh = cyl
		_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.albedo_color = Color(0.7, 0.75, 1.0, 0.6)
		_mi.material_override = _mat
		add_child(_mi)

	func _process(delta: float) -> void:
		_t += delta
		if _t > life or not AbilityFx._ok(a) or not AbilityFx._ok(b) or a.get("dead") == true or b.get("dead") == true:
			queue_free()
			return
		var pa: Vector3 = a.global_position + Vector3(0, 0.9, 0)
		var pb: Vector3 = b.global_position + Vector3(0, 0.7, 0)
		global_position = (pa + pb) * 0.5
		var len := pa.distance_to(pb)
		_mi.visible = len > 0.3 and a.visible and b.visible
		if not _mi.visible:
			return
		_mi.global_basis = AbilityFx._basis_along(pb - pa) * Basis.from_scale(Vector3(1.0, len, 1.0))
		var pulse := 0.5 + 0.5 * sin(_t * 6.0)
		_mat.albedo_color = GOLD.lerp(BLUE, pulse)
		_mat.albedo_color.a = 0.55 * minf(1.0, (life - _t) / 0.4)
