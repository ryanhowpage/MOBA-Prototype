class_name HawserFx
extends RefCounted
## Hawser's ropes and what they do (The Mooring Rigger): the laid rope itself,
## the Snag line, Yank and Reel, Hard Over's whirl and landings, the crack of
## a tip hit, and the faint tip-band ring her own player sees while an ability
## is ready. Her casts and the thrown grapnel are in
## visuals/fx_kits/hawser.gd. Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (all keyed on the recipe or the champion id "hawser"):
##   AbilityFx.passive  on_passive() for the kit's events: snag, snag_end,
##                      yank, reel, tip, hard_over_land
##   models/hawser.gd   TipRing on her own player's Voyager

const CYAN := Color(0.37, 0.83, 1.0)
const WHITE := Color(0.92, 0.98, 1.0)
const TEAL := Color("1F8E94")
const PALE := Color("BFE9E2")
const HARD_OVER_FLING := 5.0
const HARD_OVER_WINDUP := 0.5


# ------------------------------------------------------------------ parts

static var _strand: ArrayMesh


## One strand's turn in a laid rope: a fat bead lying aslant, so a row of them
## twists.
static func strand_mesh() -> ArrayMesh:
	if _strand == null:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 8
		ball.rings = 4
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(ball, 0, Transform3D(Basis(Vector3.RIGHT, 0.75) * Basis.from_scale(Vector3(1.0, 1.0, 0.72)), Vector3.ZERO))
		_strand = st.commit()
	return _strand


## Spray and dust thrown up off the deck.
static func spray(root: Node3D, count: int, r: float, size: float, out: float, up: float, life: float) -> void:
	PuffFx.burst(root, Color("4F6A70"), Color("DDF4F2"), PuffFx.ring(count, r, size, out, up), life, 0.5)


## A line cracking tight: a hard white star with sparks jumping off it.
static func crack(root: Node3D, at: Vector3, sc: float) -> void:
	var rays := []
	var face := Basis(Vector3.RIGHT, -0.7)
	for i in 7:
		var a := TAU * (i + 0.35 * RiseFx.odd(i * 3)) / 7.0
		var way := face * Vector3(cos(a), sin(a), 0)
		rays.append([at + way * 0.1 * sc, way * sc * (0.95 if i % 2 == 0 else 0.55), 0.18 * sc, 0.0])
	RayFx.light(root, StrandFx.tint(CYAN), rays, 0.24, {"taper": 0.8, "tip": 0.6})
	var arcs := []
	for i in 2:
		arcs.append([Transform3D(Basis(Vector3.UP, 1.3 * i) * Basis(Vector3.RIGHT, 0.9 - 1.8 * i) * Basis.from_scale(Vector3.ONE * 0.55 * sc), at), 0.02 * i, 0.17 * sc])
	StrandFx.up(root, StrandFx.arc(2.4), StrandFx.tint(CYAN), arcs, 0.36, {"swell": Vector2(0.5, 1.35), "taper": 0.0})
	AbilityFx.particles(root, {"tex": "spark", "col": WHITE, "pos": at, "amount": 12, "life": 0.4, "speed": 4.5 * sc, "dir": Vector3.UP,
		"spread": 80.0, "gravity": Vector3(0, -9, 0), "size": 0.09, "once": true})


## True when `c` is dead, stunned or being knocked about.
static func stopped(c) -> bool:
	return not AbilityFx._ok(c) or not c.get("alive") or (c.has_method("is_stunned") and c.is_stunned()) or c.get("knocked") == true


## True once Hard Over's windup (cast `t` seconds ago) has been cancelled:
## the caster died, got stunned or knocked, or the kit's windup ended early
## (online the windup arrives with the snapshot, so it counts only after it
## was seen running). `state` is any Object with a `_saw_windup` field.
static func windup_cancelled(c, t: float, state: Object) -> bool:
	if t >= HARD_OVER_WINDUP:
		return false
	if stopped(c):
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
	var rec := FxCatalog.recipe("passive:hawser", "", u)
	# Her ropes and what they do come out in the skin she wears.
	FxKit.script_for(rec)
	_happens(pe, ev, u, t, rec)
	SkinKit.painting = null
	return pe in ["snag", "snag_end", "yank", "reel", "tip", "hard_over_land"]


static func _happens(pe: String, ev: Dictionary, u, t, rec: Dictionary) -> void:
	match pe:
		"snag":
			_clear_snag(u)
			if AbilityFx._ok(t):
				var line := RopeTie.new()
				line.name = "SnagLine"
				line.from = u
				line.to = t
				line.left = float(ev.get("dur", 2.0))
				u.add_child(line)
				var r := AbilityFx.attach_root(t, 0.7)
				if r != null:
					# The rope whips round whoever it caught.
					StrandFx.up(r, StrandFx.helix(1.6), StrandFx.tint(rec.accent), [
						[Transform3D(Basis.from_scale(Vector3(0.6, 0.6, 0.6)), Vector3(0, 0.65, 0)), 0.0, 0.26]], 0.6, {"draw_time": 0.16, "swell": Vector2(1.5, 1.0)})
					crack(r, Vector3(0, 1.0, 0), 0.8)
		"snag_end":
			_clear_snag(u)
		"yank", "reel":
			# The line stays up: with Double Snag the tether survives the
			# first recast, and snag_end clears it whenever the snag ends.
			if AbilityFx._ok(t):
				var line = u.get_node_or_null("SnagLine")
				if line != null:
					line.haul()
				else:
					line = RopeTie.new()
					line.from = u
					line.to = t
					line.left = 0.3
					u.add_child(line)
					line.haul()
				var who = u if pe == "reel" else t
				var p: Vector3 = who.global_position
				var r := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.0) if AbilityFx.viewer_sees(who) else null
				if r != null:
					spray(r, 9, 0.4, 0.7, 2.0, 0.6, 0.7)
					crack(r, Vector3(0, 1.0, 0), 1.0)
		"tip":
			if AbilityFx._ok(t):
				var r := AbilityFx.attach_root(t, 0.7)
				if r != null:
					crack(r, Vector3(0, 1.1, 0), 1.15)
		"hard_over_land":
			# Not where someone was thrown into the fog.
			if AbilityFx._ok(t) and AbilityFx.viewer_sees(t):
				var p: Vector3 = t.global_position
				var r := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.0)
				if r != null:
					var big: bool = ev.get("wall", false)
					var sc := 1.35 if big else 1.0
					RiseFx.up(r, RiseFx.slab(), Color("59637A"), CYAN, RiseFx.ring(9, 1.05 * sc, Vector3(0.6, 0.6, 0.55) * sc, 0.6), 0.75, 0.6, 0.86)
					spray(r, 13, 0.6 * sc, 1.0 * sc, 3.0, 1.1, 0.9)
					TossFx.fling(r, TossFx.shard(), Color("59637A"), CYAN, 8 if big else 5, Vector3(0, 0.3, 0), {"size": 0.3, "out": 3.0, "up": 4.0, "heat": 0.3})
					AbilityFx.burst(r, Vector3(0, 0.5, 0), rec, 1.2 if big else 0.8)
					if big:
						crack(r, Vector3(0, 0.9, 0), 1.5)


static func _clear_snag(u) -> void:
	if not AbilityFx._ok(u):
		return
	var old = u.get_node_or_null("SnagLine")
	if old != null:
		u.remove_child(old)
		old.queue_free()


# ------------------------------------------------------------ effect nodes

## A length of laid rope, teal and pale strands twisted together with cyan
## light in it. `lay()` runs it along any path.
class Rope extends MultiMeshInstance3D:
	const MOST := 110
	var thick := 0.068
	## A skin's own links instead of strands (SkinKit.strand): `thick` is then
	## how long each one is, and every second one stands on its side.
	var linked := false
	var mat: StandardMaterial3D

	func _init() -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var own: Mesh = SkinKit.painting.strand() if SkinKit.painting != null else null
		linked = own != null
		if linked:
			thick = 0.27
		mm.mesh = own if linked else HawserFx.strand_mesh()
		mm.instance_count = MOST
		for i in MOST:
			mm.set_instance_color(i, Color.WHITE if linked else SkinKit.toned(HawserFx.PALE if i % 3 == 0 else HawserFx.TEAL))
		mm.visible_instance_count = 0
		multimesh = mm
		mat = DarkRelay.hull_mat(Color.WHITE)
		mat.metallic = 0.0
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.emission_enabled = true
		mat.emission = SkinKit.toned(HawserFx.CYAN)
		mat.emission_energy_multiplier = 0.15
		material_override = mat

	func _ready() -> void:
		top_level = true

	## Runs it through `pts` (in the world). `hot` (0 to 1) flares it.
	func lay(pts: PackedVector3Array, hot := 0.0) -> void:
		var total := 0.0
		for i in range(1, pts.size()):
			total += pts[i].distance_to(pts[i - 1])
		visible = total > 0.1
		if not visible:
			return
		# Its points are in the world, wherever it was put down.
		global_transform = Transform3D.IDENTITY
		var step := maxf(thick * (0.62 if linked else 1.25), total / (MOST - 1))
		var box := AABB(pts[0], Vector3.ZERO)
		var n := 0
		var need := 0.0
		for i in range(1, pts.size()):
			var way := pts[i] - pts[i - 1]
			var span := way.length()
			box = box.expand(pts[i])
			if span < 0.001:
				continue
			way /= span
			var side := way.cross(Vector3.UP)
			side = side.normalized() if side.length_squared() > 0.001 else Vector3.RIGHT
			var face := Basis(side, side.cross(way) * -1.0, way) * Basis.from_scale(Vector3(thick, thick, maxf(thick, step * 0.8)))
			while need <= span and n < MOST:
				var turned := face * Basis(Vector3.BACK, PI * 0.5 * (n % 2) + 0.35) if linked else face
				multimesh.set_instance_transform(n, Transform3D(turned, pts[i - 1] + way * need))
				n += 1
				need += step
			need -= span
		multimesh.visible_instance_count = n
		custom_aabb = box.grow(0.5)
		mat.emission_energy_multiplier = 0.15 + 2.4 * hot


## A rope tied between two units, or a unit and a flying grapnel. Slack until
## something hauls on it. It goes after `left` seconds or with either end.
class RopeTie extends Rope:
	var from: Node3D
	var to: Node3D
	var left := 2.0
	var to_up := 1.0
	var sag := 0.35
	var _haul := 0.0
	var _t := 0.0

	func haul() -> void:
		_haul = 1.0

	func _process(delta: float) -> void:
		_t += delta
		left -= delta
		_haul = maxf(_haul - delta * 2.2, 0.0)
		if left <= 0.0 or not _held(from) or not _held(to):
			queue_free()
			return
		if not _seen(from) or not _seen(to):
			visible = false
			return
		var a := from.global_position + Vector3(0, 1.0, 0)
		var b := to.global_position + Vector3(0, to_up, 0)
		var way := b - a
		var side := way.cross(Vector3.UP).normalized()
		var droop := sag * (1.0 - clampf(way.length() / 9.0, 0.0, 1.0)) * (1.0 - _haul)
		var pts := PackedVector3Array()
		for i in 17:
			var u := i / 16.0
			# A hard pull sends one wave down the line.
			var hum := sin(u * 22.0 - _t * 60.0) * 0.12 * _haul * sin(PI * u)
			pts.append(a + way * u + side * hum - Vector3(0, droop * 4.0 * u * (1.0 - u), 0))
		lay(pts, maxf(_haul, 0.6 * (1.0 - clampf(_t / 0.25, 0.0, 1.0))))

	## A unit that dies lets go of its end.
	func _held(n) -> bool:
		return AbilityFx._ok(n) and (not n is Unit or n.alive)

	func _seen(n: Node3D) -> bool:
		return AbilityFx.viewer_sees(n) if n is Unit else n.is_visible_in_tree()


## Hard Over's whirl: three ropes that wind out round her through the windup
## with wind dragged along behind them, then one full turn that flings them out
## along the throw. If the windup is cancelled (CC), it vanishes and nothing is
## flung.
class Swirl extends Node3D:
	var champ: Node3D
	var dir := Vector3.FORWARD
	var radius := 3.9
	var color := Color.WHITE
	var life := 0.95
	var _t := 0.0
	var _ropes: Array[Rope] = []
	var _wind: StrandFx.Strands
	var _flung := false
	var _saw_windup := false

	func _ready() -> void:
		for k in 3:
			var rope := Rope.new()
			rope.thick = 0.07
			add_child(rope)
			_ropes.append(rope)
		var out := []
		for k in 3:
			for ring in 2:
				var turn := Basis(Vector3.UP, TAU * k / 3.0 - 0.15) * Basis.from_scale(Vector3.ONE * radius * (0.97 - 0.33 * ring))
				out.append([Transform3D(turn, Vector3(0, 0.95 - 0.1 * ring, 0)), 0.0, 0.42 - 0.12 * ring])
		_wind = StrandFx.up(self, StrandFx.arc(1.25), StrandFx.tint(HawserFx.CYAN), out, 600.0, {"wisp": 0.4})
		_wind.custom_aabb = AABB(Vector3(-5, -1, -5), Vector3(10, 4, 10))
		_wind.mat.set_shader_parameter("strength", 0.0)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= life or not AbilityFx._ok(champ) or HawserFx.windup_cancelled(champ, _t, self):
			queue_free()
			return
		if not _flung and _t >= HawserFx.HARD_OVER_WINDUP:
			# Stopped on the very last frame of the windup: nothing is thrown.
			if HawserFx.stopped(champ):
				queue_free()
				return
			_flung = true
			_let_go()
		var seen := AbilityFx.viewer_sees(champ)
		_wind.visible = seen
		if not seen:
			for rope in _ropes:
				rope.visible = false
			return
		var out := smoothstep(0.0, 0.32, _t) * (1.0 - smoothstep(0.62, life, _t))
		# Faster and faster through the windup.
		var spin := 5.0 * _t + 14.0 * _t * _t
		var at := champ.global_position + Vector3(0, 0.95, 0)
		for k in _ropes.size():
			var pts := PackedVector3Array()
			for i in 13:
				var u := i / 12.0
				# The far end lags behind her hand.
				var a := spin + TAU * k / 3.0 - u * u * 0.9
				pts.append(at + Vector3(sin(a), 0, cos(a)) * radius * out * u + Vector3(0, 0.12 * sin(_t * 18.0 + k * 2.0) * u, 0))
			_ropes[k].lay(pts, 0.25 + 0.6 * clampf(_t / 0.5, 0.0, 1.0))
		_wind.global_rotation = Vector3(0, spin - 0.9, 0)
		_wind.scale = Vector3.ONE * maxf(out, 0.01)
		_wind.mat.set_shader_parameter("strength", out * clampf(_t / 0.3, 0.0, 1.0))

	## The ropes snap out along the throw.
	func _let_go() -> void:
		if not AbilityFx.viewer_sees(champ):
			return
		var o := champ.global_position
		var root := AbilityFx.spawn_root(Vector3(o.x, 0, o.z), 1.0)
		if root == null:
			return
		HawserFx.spray(root, 14, 1.0, 1.0, 4.0, 0.8, 0.8)
		var lines := []
		for i in 5:
			var d := dir.rotated(Vector3.UP, 0.16 * (i - 2))
			var lie := Basis(Quaternion(Vector3.UP, (d * HawserFx.HARD_OVER_FLING + Vector3(0, 0.5, 0)).normalized()))
			lines.append([Transform3D(lie * Basis.from_scale(Vector3(1, HawserFx.HARD_OVER_FLING * (1.0 - 0.12 * absf(i - 2)), 1)), Vector3(0, 0.7 + 0.2 * (i % 2), 0)), 0.015 * absf(i - 2), 0.34])
		StrandFx.up(root, StrandFx.line(), StrandFx.tint(HawserFx.CYAN), lines, 0.5, {"draw_time": 0.14, "wriggle": 0.08, "wisp": 0.35})


## The faint ring at the tip band (the outer metre of her attack reach),
## shown to her own player while she has an ability ready. Rides on her
## Voyager (not the model, so the model's size doesn't scale it).
class TipRing extends Node3D:
	var champ: Node3D
	var _ring: MeshInstance3D
	var _inner: MeshInstance3D

	func _ready() -> void:
		var kit := SkinKit.of(VoyagerSkins.worn(champ))
		var col: Color = kit.tone(HawserFx.CYAN) if kit != null else HawserFx.CYAN
		_ring = AbilityFx._still_ring(self, Vector3.ZERO, Color(col, 0.35), 3.0, 0.02)
		_inner = AbilityFx._still_ring(self, Vector3.ZERO, Color(col, 0.18), 2.0, 0.02)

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
