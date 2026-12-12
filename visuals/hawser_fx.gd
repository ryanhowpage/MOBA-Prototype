class_name HawserFx
extends RefCounted
## Hawser's own effects (The Mooring Rigger, Voyager Test): Whipcrack's cable
## sweep with its bright tip band, Belay's deck anchor and tension line,
## Hard Over's cable swirl and landing rings, the Snag line,
## Yank/Reel snaps, the tip-hit spark and the faint tip-band ring her own
## player sees while an ability is ready. Steel cable with a cyan glow.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (all keyed on the recipe or the champion id "hawser"):
##   AbilityFx.cast     cast() for hawser:Q, hawser:E and hawser:R
##   AbilityFx.passive  on_passive() for the kit's events: snag, snag_end,
##                      yank, reel, tip, hard_over_land
##   models/hawser.gd   TipRing on her own player's Voyager

const CYAN := Color(0.37, 0.83, 1.0)
const STEEL := Color(0.78, 0.84, 0.9)
const WHITE := Color(0.92, 0.98, 1.0)
## Reaches from the design (used when the ability can't be read).
const WHIP_REACH := 4.5
const WHIP_ARC := 90.0
const HARD_OVER_REACH := 4.5
const HARD_OVER_FLING := 5.0
const HARD_OVER_WINDUP := 0.5


## True for a unit built from data/hawser.tres.
static func is_hawser(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "hawser"


## An ability's reach: the cast event's "rng" (the server's value, with
## Extra Cable), else the unit's own cast_range, else `fallback`.
static func _reach(ev: Dictionary, u, key: String, fallback: float) -> float:
	if float(ev.get("rng", 0.0)) > 0.0:
		return float(ev.rng)
	var a = AbilityFx._ability_of(u, key)
	if a != null and float(a.get("cast_range")) > 0.0:
		return float(a.cast_range)
	return fallback


static func _aim_dir(ev: Dictionary, u) -> Vector3:
	var o: Vector3 = u.global_position
	var d := Vector3(float(ev.get("px", o.x)) - o.x, 0.0, float(ev.get("pz", o.z)) - o.z)
	if d.length() < 0.05:
		d = -u.global_basis.z
		d.y = 0.0
	return d.normalized() if d.length() > 0.001 else Vector3.FORWARD


# ------------------------------------------------------------------ casts

## Draws hawser:Q/E/R. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	match str(ev.get("st", "")):
		"hawser:Q":
			whipcrack(u, _aim_dir(ev, u), rec, _reach(ev, u, "Q", WHIP_REACH))
			return true
		"hawser:E":
			belay(u, rec, float(ev.get("dur", 3.0)))
			return true
		"hawser:R":
			hard_over(u, _aim_dir(ev, u), rec, _reach(ev, u, "R", HARD_OVER_REACH))
			return true
	return false


## Whipcrack: the cable sweeps the 90 degree arc in a fan of fading strands,
## the outer metre (the tip band) lit brighter, and cracks with sparks at the
## far edge.
static func whipcrack(u, dir: Vector3, rec: Dictionary, reach: float) -> void:
	var o: Vector3 = u.global_position
	var root := AbilityFx.spawn_root(Vector3(o.x, 0.0, o.z), 1.2)
	if root == null:
		return
	AbilityFx.cast_form(root, rec, AbilityFx._scale(u))
	var steps := 7
	var hand := Vector3(o.x, 1.0, o.z)
	for i in steps:
		var f := float(i) / float(steps - 1)
		var ang := deg_to_rad(lerpf(WHIP_ARC * 0.5, -WHIP_ARC * 0.5, f))
		var d := dir.rotated(Vector3.UP, ang)
		var tip := Vector3(o.x, 0.55, o.z) + d * reach
		var band := Vector3(o.x, 0.6, o.z) + d * maxf(reach - 1.0, 0.0)
		var delay := 0.03 * i
		var tw := root.create_tween()
		tw.tween_interval(delay)
		tw.tween_callback(func() -> void:
			AbilityFx.beam(hand, band, STEEL.lerp(CYAN, 0.35), 0.22, 0.03)
			AbilityFx.beam(band, tip, CYAN.lightened(0.25), 0.3, 0.06))
	# The crack at the tip band: sparks along the far edge of the arc.
	var crack := root.create_tween()
	crack.tween_interval(0.18)
	crack.tween_callback(func() -> void:
		for k in 3:
			var ang := deg_to_rad(lerpf(WHIP_ARC * 0.35, -WHIP_ARC * 0.35, k / 2.0))
			var p := Vector3(0, 0.6, 0) + dir.rotated(Vector3.UP, ang) * (reach - 0.4)
			AbilityFx.burst(root, p, rec, 0.6)
			AbilityFx.flash(root, p, WHITE, 0.9, 0.18)
		_arc_band(root, dir, reach, rec))


## The tip band drawn on the deck as a short-lived bright arc (Whipcrack).
static func _arc_band(root: Node3D, dir: Vector3, reach: float, rec: Dictionary) -> void:
	var segs := 10
	var base: Vector3 = root.global_position + Vector3(0, 0.08, 0)
	for i in segs:
		var a0 := deg_to_rad(lerpf(WHIP_ARC * 0.5, -WHIP_ARC * 0.5, float(i) / segs))
		var a1 := deg_to_rad(lerpf(WHIP_ARC * 0.5, -WHIP_ARC * 0.5, float(i + 1) / segs))
		for r in [reach - 1.0, reach]:
			AbilityFx.beam(base + dir.rotated(Vector3.UP, a0) * r, base + dir.rotated(Vector3.UP, a1) * r, rec.accent, 0.4, 0.035)


## Belay: an anchor ring where she spikes the cable into the deck and a taut
## glowing line from it to her waist while it lasts (it follows her).
static func belay(u, rec: Dictionary, secs: float) -> void:
	var o: Vector3 = u.global_position
	var root := AbilityFx.spawn_root(Vector3(o.x, 0.0, o.z), secs + 0.6)
	if root == null:
		return
	AbilityFx.cast_form(root, rec, AbilityFx._scale(u))
	AbilityFx.shock_ring(root, Vector3(0, 0.06, 0), rec.accent, 1.6, 0.4, 0.08)
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, rec.accent, 0.7, 0.12)
	var inner := AbilityFx._still_ring(root, Vector3.ZERO, STEEL, 0.4, 0.08)
	var line := Tension.new()
	line.caster = u
	line.anchor = Vector3(o.x, 0.15, o.z)
	line.color = rec.accent
	line.remaining = secs
	line.rings = [ring, inner]
	AbilityFx.spawn_into_world(line, Vector3(o.x, 0.15, o.z))


## Hard Over: the cable swirling round her through the 0.5 s windup (the kit's
## own warning zone marks the 4.5 m reach for everyone), then a burst of
## strands out along the fling direction.
static func hard_over(u, dir: Vector3, rec: Dictionary, reach: float) -> void:
	var root := AbilityFx.attach_root(u, HARD_OVER_WINDUP + 1.2)
	if root == null:
		return
	AbilityFx.spiral(root, rec, AbilityFx._scale(u) * 1.6)
	var swirl := Swirl.new()
	swirl.champ = u
	swirl.dir = dir
	swirl.radius = reach - 0.6
	swirl.color = rec.accent
	swirl.life = HARD_OVER_WINDUP + 0.55
	root.add_child(swirl)


## True once Hard Over's windup (cast `t` seconds ago) has been cancelled:
## the caster died, got stunned or knocked, or the kit's windup ended early
## (online the windup arrives with the snapshot, so it counts only after it
## was seen running). `state` is any Object with a `_saw_windup` field.
static func windup_cancelled(c, t: float, state: Object) -> bool:
	if t >= HARD_OVER_WINDUP:
		return false
	if not AbilityFx._ok(c) or not c.get("alive"):
		return true
	if (c.has_method("is_stunned") and c.is_stunned()) or c.get("knocked"):
		return true
	if c.has_method("hard_over_winding"):
		if c.hard_over_winding():
			state.set("_saw_windup", true)
		elif state.get("_saw_windup") and t < HARD_OVER_WINDUP - 0.08:
			return true
	return false


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:hawser":
		return false
	var pe: String = ev.get("pe", "")
	var t = ev.get("tgt")
	var rec := FxCatalog.recipe("passive:hawser")
	match pe:
		"snag":
			_clear_snag(u)
			if AbilityFx._ok(t):
				var line = AbilityFx.Tether.new()
				line.name = "SnagLine"
				line.caster = u
				line.shot = t
				line.color = rec.accent
				line.held = true
				line.remaining = float(ev.get("dur", 2.0))
				u.add_child(line)
				var r := AbilityFx.attach_root(t, 0.6)
				if r != null:
					AbilityFx.shock_ring(r, Vector3(0, 1.0, 0), rec.accent, 0.8, 0.3, 0.06)
			return true
		"snag_end":
			_clear_snag(u)
			return true
		"yank", "reel":
			# The line stays up: with Double Snag the tether survives the
			# first recast, and snag_end clears it whenever the snag ends.
			if AbilityFx._ok(t):
				var a: Vector3 = u.global_position + Vector3(0, 1.0, 0)
				var b: Vector3 = t.global_position + Vector3(0, 1.0, 0)
				AbilityFx.beam(a, b, WHITE, 0.25, 0.07)
				var r := AbilityFx.attach_root(u if pe == "reel" else t, 0.6)
				if r != null:
					AbilityFx.burst(r, Vector3(0, 1.0, 0), rec, 0.7)
			return true
		"tip":
			if AbilityFx._ok(t):
				var r := AbilityFx.attach_root(t, 0.7)
				if r != null:
					AbilityFx.burst(r, Vector3(0, 1.1, 0), rec, 0.55)
					AbilityFx.flash(r, Vector3(0, 1.1, 0), WHITE, 0.7, 0.15)
					AbilityFx.shock_ring(r, Vector3(0, 1.1, 0), rec.accent, 0.6, 0.25, 0.05)
			return true
		"hard_over_land":
			if AbilityFx._ok(t):
				var p: Vector3 = t.global_position
				var r := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.0)
				if r != null:
					var big: bool = ev.get("wall", false)
					AbilityFx.shock_ring(r, Vector3(0, 0.06, 0), rec.accent, 1.8 if big else 1.2, 0.45, 0.1)
					AbilityFx.shock_ring(r, Vector3(0, 0.06, 0), WHITE, 1.0, 0.3, 0.06)
					AbilityFx.burst(r, Vector3(0, 0.5, 0), rec, 1.2 if big else 0.8)
					if big:
						AbilityFx.flash(r, Vector3(0, 0.8, 0), WHITE, 2.0, 0.25)
			return true
	return false


static func _clear_snag(u) -> void:
	if not AbilityFx._ok(u):
		return
	var old = u.get_node_or_null("SnagLine")
	if old != null:
		u.remove_child(old)
		old.queue_free()


# ------------------------------------------------------------ effect nodes

## Belay's tension line: from the anchor point to her waist, fading out as
## the anchor time runs down. Frees itself (and the anchor rings) at the end.
class Tension extends MeshInstance3D:
	var caster: Node3D
	var anchor := Vector3.ZERO
	var color := Color.WHITE
	var remaining := 3.0
	var rings: Array = []
	var _mat: ShaderMaterial

	func _ready() -> void:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.035
		cyl.bottom_radius = 0.035
		cyl.height = 1.0
		cyl.radial_segments = 6
		cyl.cap_top = false
		cyl.cap_bottom = false
		mesh = cyl
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mat = ShaderMaterial.new()
		_mat.shader = AbilityFx.BEAM_SHADER
		_mat.set_shader_parameter("color", color)
		_mat.set_shader_parameter("scroll", 1.5)
		material_override = _mat

	func _process(delta: float) -> void:
		if not Game.paused:
			remaining -= delta
		if remaining <= 0.0 or not is_instance_valid(caster) or not caster.get("alive"):
			for r in rings:
				if is_instance_valid(r):
					r.visible = false
			queue_free()
			return
		var seen := AbilityFx.viewer_sees(caster)
		for r in rings:
			if is_instance_valid(r):
				r.visible = seen
		var a := anchor
		var b: Vector3 = caster.global_position + Vector3(0, 0.95, 0)
		var len := a.distance_to(b)
		visible = seen and len > 0.15
		if not visible:
			return
		_mat.set_shader_parameter("alpha", clampf(remaining / 0.4, 0.0, 1.0))
		global_position = (a + b) * 0.5
		global_basis = AbilityFx._basis_along(b - a) * Basis.from_scale(Vector3(1.0, len, 1.0))


## Hard Over's cable swirl: a ring of glowing strand marks spinning round
## her through the windup and swing, then fading. At the end of the windup it
## throws an arrow of strands out along the fling direction. If the windup is
## cancelled (CC), it vanishes and nothing is flung.
class Swirl extends Node3D:
	var champ: Node3D
	var dir := Vector3.FORWARD
	var radius := 3.9
	var color := Color.WHITE
	var life := 1.05
	var _t := 0.0
	var _marks: Array = []
	var _flung := false
	var _saw_windup := false

	func _ready() -> void:
		for k in 3:
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.05
			cyl.bottom_radius = 0.05
			cyl.height = radius
			cyl.radial_segments = 6
			mi.mesh = cyl
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := ShaderMaterial.new()
			m.shader = AbilityFx.BEAM_SHADER
			m.set_shader_parameter("color", color if k == 0 else Color(color, 0.5 - 0.15 * k))
			m.set_shader_parameter("scroll", 3.0)
			mi.material_override = m
			add_child(mi)
			_marks.append(mi)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life or HawserFx.windup_cancelled(champ, _t, self):
			queue_free()
			return
		if not _flung and _t >= HawserFx.HARD_OVER_WINDUP:
			_flung = true
			var o: Vector3 = champ.global_position
			for s in [-0.25, 0.0, 0.25]:
				var d := dir.rotated(Vector3.UP, s)
				AbilityFx.beam(Vector3(o.x, 1.0, o.z), Vector3(o.x, 0.4, o.z) + d * HawserFx.HARD_OVER_FLING, HawserFx.CYAN.lightened(0.2), 0.35, 0.05)
		# Spins up through the windup, a full fast turn on the swing.
		var spin := _t * 5.0 + pow(clampf((_t - 0.45) / 0.5, 0.0, 1.0), 2.0) * TAU
		for k in _marks.size():
			var mi: MeshInstance3D = _marks[k]
			var ang := spin - 0.35 * k
			var d := Vector3(sin(ang), 0.0, cos(ang))
			mi.position = Vector3(0, 0.9, 0) + d * radius * 0.5
			mi.basis = AbilityFx._basis_along(d)
			(mi.material_override as ShaderMaterial).set_shader_parameter("alpha", clampf((life - _t) / 0.25, 0.0, 1.0))


## The faint ring at the tip band (the outer metre of her attack reach),
## shown to her own player while she has an ability ready. Rides on her
## Voyager (not the model, so the model's size doesn't scale it).
class TipRing extends Node3D:
	var champ: Node3D
	var _ring: MeshInstance3D
	var _inner: MeshInstance3D

	func _ready() -> void:
		_ring = AbilityFx._still_ring(self, Vector3.ZERO, Color(HawserFx.CYAN, 0.35), 3.0, 0.02)
		_inner = AbilityFx._still_ring(self, Vector3.ZERO, Color(HawserFx.CYAN, 0.18), 2.0, 0.02)

	func _process(_delta: float) -> void:
		if not is_instance_valid(champ):
			queue_free()
			return
		var ready := false
		if champ.get("alive") and Game.player == champ:
			var ranks = champ.get("ranks")
			var cds = champ.get("cooldowns")
			if ranks is Dictionary and cds is Dictionary:
				for key in ["Q", "W", "E", "R"]:
					if int(ranks.get(key, 0)) > 0 and float(cds.get(key, 1.0)) <= 0.0:
						ready = true
						break
		visible = ready
		if not ready:
			return
		var outer := float(champ.get("attack_range")) + float(champ.get("radius"))
		if champ.has_method("attack_reach_bonus"):
			outer += float(champ.attack_reach_bonus())
		_ring.scale = Vector3(outer, 1.0, outer)
		_inner.scale = Vector3(maxf(outer - 1.0, 0.2), 1.0, maxf(outer - 1.0, 0.2))
		global_rotation = Vector3.ZERO
