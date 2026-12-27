extends FxKit
## What Sapper's skins with blasts of their own share (Siege Engineer, Issue
## Number One). Each of his casts and events (visuals/sapper_fx.gd) goes to one
## function here for a skin to fill in, with the form it is in. What stands
## until a later event (his charge, his mat, his burning hammer, Controlled
## Demolition) is kept and cleaned up here, so a skin only draws it.

## [what, who it is for] -> its root.
static var _standing := {}


func own(ev: Dictionary, u, rec: Dictionary) -> bool:
	var f := clampi(int(rec.get("skin_form", 1)), 1, 3)
	var t = ev.get("tgt")
	var on: bool = AbilityFx._ok(u)
	match str(ev.get("st", "")):
		"sapper:Q":
			if on:
				var d := SapperFx._dir(u, SapperFx._ground(ev, u))
				var at := SapperFx._ground({}, u) + d * SapperFx.PLANT_REACH
				_keep("plant", u, _planted(at, d, SapperFx.PLANT_FUSE, f))
			return true
		"sapper:W":
			if on:
				_jump(u, f)
			return true
		"sapper:E":
			if on:
				var root := AbilityFx.attach_root(u, SapperFx.MAT_SECS + 0.1)
				_keep("mat", u, root)
				if root != null:
					GearFx.tie(root)
					_mat(root, AbilityFx._scale(u), f)
			return true
		"sapper:R":
			var root := AbilityFx.attach_root(u, 0.8) if on else null
			if root != null:
				_slap(root, f)
			return true
		"passive:sapper":
			pass
		_:
			return false
	match str(ev.get("pe", "")):
		"hammer_ready":
			var secs := float(ev.get("dur", SapperFx.HAMMER_WINDOW))
			var root := AbilityFx.attach_root(u, secs) if on else null
			_keep("hammer", u, root)
			if root != null:
				GearFx.tie(root)
				var head_ := SapperFx.HammerFire.new()
				head_.of = u
				root.add_child(head_)
				_primed(head_, secs, f)
		"hammer":
			_keep("hammer", u, null)
			if AbilityFx._ok(t):
				var root := AbilityFx.spawn_root(SapperFx._ground({}, t), 1.1)
				if root != null:
					_blow(root, SapperFx._dir(u, t.global_position) if on else Vector3.FORWARD, AbilityFx._scale(t), f)
		"charge_stuck":
			if AbilityFx._ok(t):
				var fuse := float(ev.get("dur", SapperFx.STUCK_FUSE))
				var root := AbilityFx.attach_root(t, fuse + 0.05)
				if root != null:
					GearFx.tie(root)
					var sc := AbilityFx._scale(t)
					var c := _charge(fuse, 0.8 * sc, f)
					c.position = Vector3(0.3, 1.15, 0.3) * sc
					c.rotation = Vector3(0.3, 0.75, 0.12)
					root.add_child(c)
		"charge_blow":
			var root := AbilityFx.spawn_root(SapperFx._ground(ev, t if AbilityFx._ok(t) else u), 1.3)
			if root != null:
				_pop(root, AbilityFx._scale(t), f)
		"cone_blow":
			_keep("plant", u, null)
			var at := SapperFx._ground(ev, u)
			_cone(at, SapperFx._blast_way(ev, u, at), float(ev.get("r", SapperFx.CONE_R)), f)
		"blast_jump_land":
			_boom(SapperFx._ground(ev, u), float(ev.get("r", SapperFx.JUMP_R)), 0.75, f)
		"mat_blow":
			_keep("mat", u, null)
			var at := SapperFx._ground(ev, u)
			var d := SapperFx._blast_way(ev, u, at)
			_cone(at, d, float(ev.get("r", SapperFx.MAT_R)), f)
			_throw_mat(at, d, f)
		"demo_plant":
			if AbilityFx._ok(t):
				_demolish(t, float(ev.get("dur", SapperFx.DEMO_FUSE)), f)
		"demo_tick":
			var root = _standing.get(["demo", t.get_instance_id()]) if AbilityFx._ok(t) else null
			if root != null and is_instance_valid(root):
				var left := float(ev.get("dur", 0.0))
				root.get_node("Ring").cut_to(left)
				root.get_node("Charge").left = left
				_tick(root, root.get_node("Charge").position, f)
		"demo_drop":
			_keep("demo", t, null)
			var fuse := maxf(float(ev.get("dur", 0.5)), 0.05)
			_planted(SapperFx._ground(ev, null), Vector3.ZERO, fuse, f)
		"demo_blow":
			_keep("demo", t, null)
			_boom(SapperFx._ground(ev, t if AbilityFx._ok(t) and not ev.has("px") else u), float(ev.get("r", SapperFx.DEMO_SPLASH)), 1.6, f)
		_:
			return false
	return true


## Puts `root` in place of what stood as `what` for `who`; null only ends that.
static func _keep(what: String, who, root) -> void:
	if who == null or not is_instance_valid(who):
		return
	var key := [what, who.get_instance_id()]
	var was = _standing.get(key)
	_standing.erase(key)
	if was != null and is_instance_valid(was):
		was.queue_free()
	if root != null:
		_standing[key] = root


## A charge on the deck until its fuse is out, facing `d` (none for one that
## fell off somebody).
func _planted(at: Vector3, d: Vector3, fuse: float, f: int) -> Node3D:
	var root := AbilityFx.spawn_root(at, fuse + 0.05)
	if root == null:
		return null
	if d != Vector3.ZERO:
		SapperFx._turn(root, d)
		_slam(root, f)
	root.add_child(_charge(fuse, 1.25, f))
	return root


func _demolish(t, fuse: float, f: int) -> void:
	# Hits only ever shorten it.
	var root := AbilityFx.attach_root(t, fuse + 0.3)
	_keep("demo", t, root)
	if root == null:
		return
	GearFx.tie(root)
	var sc := AbilityFx._scale(t)
	var c := _charge(fuse, 1.3 * sc, f)
	c.name = "Charge"
	c.position = Vector3(0, 1.0, 0.42) * sc
	root.add_child(c)
	var ring := _ring(f)
	ring.name = "Ring"
	ring.fuse = fuse
	ring.r = 1.18 * sc
	root.add_child(ring)
	_tick(root, c.position, f)


# --------------------------------------------- what a skin draws, by form `f`

## A charge `size` big with `fuse` seconds to go, standing on its own origin.
func _charge(_fuse: float, _size: float, _f: int) -> Charge:
	return Charge.new()


## Controlled Demolition's ring on the floor.
func _ring(_f: int) -> FuseRing:
	return FuseRing.new()


## The hammer drives the charge into the deck.
func _slam(_root: Node3D, _f: int) -> void:
	pass


func _jump(_u, _f: int) -> void:
	pass


## The mat in front of him (+Z of `root`), for SapperFx.MAT_SECS.
func _mat(_root: Node3D, _sc: float, _f: int) -> void:
	pass


func _throw_mat(_at: Vector3, _d: Vector3, _f: int) -> void:
	pass


func _slap(_root: Node3D, _f: int) -> void:
	pass


## Rides on the head of his hammer while it is primed.
func _primed(_head: Node3D, _secs: float, _f: int) -> void:
	pass


## The primed blow landing on somebody at `root`, away from him along `d`.
func _blow(_root: Node3D, _d: Vector3, _sc: float, _f: int) -> void:
	pass


func _pop(_root: Node3D, _sc: float, _f: int) -> void:
	pass


func _cone(_at: Vector3, _d: Vector3, _r: float, _f: int) -> void:
	pass


func _boom(_at: Vector3, _r: float, _sc: float, _f: int) -> void:
	pass


func _tick(_root: Node3D, _at: Vector3, _f: int) -> void:
	pass


# ----------------------------------------------------------------- pieces

## A painted prop (PropFx.made) that stands still under `root`.
static func solid(root: Node3D, mesh: Mesh, place := Transform3D.IDENTITY, look := {}) -> MeshInstance3D:
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	for k: String in look:
		mat.set_shader_parameter(k, look[k])
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = mat
	out.transform = place
	root.add_child(out)
	return out


## A charge with its fuse running: the light on it blinks faster and faster, as
## on the usual one.
class Charge extends Node3D:
	var fuse := 1.5
	var left := -1.0
	## Where the fuse burns, and the color of its light.
	var tip := Vector3(0, 0.4, 0)
	var light := Color(1.9, 1.35, 0.5)
	var _phase := 0.0
	var _halo: MeshInstance3D
	var _core: MeshInstance3D

	func _ready() -> void:
		if left < 0.0:
			left = fuse
		_halo = AbilityFx.sprite(light, 0.62, "dot", tip)
		_core = AbilityFx.sprite(Color(2.2, 2.0, 1.6), 0.2, "dot", tip)
		add_child(_halo)
		add_child(_core)

	func _process(delta: float) -> void:
		left = maxf(left - delta, 0.0)
		_phase += delta * lerpf(11.0, 2.5, clampf(left / maxf(fuse, 0.05), 0.0, 1.0))
		var lit := pow(0.5 + 0.5 * cos(_phase * TAU), 4.0)
		_halo.transparency = 1.0 - 0.8 * lit
		_core.transparency = 0.5 - 0.5 * lit


## A fuse laid in a ring round the target, burning from one end. What is left of
## it is the time left.
class FuseRing extends Node3D:
	var fuse := 3.0
	var r := 1.0
	## One link, a unit long along X, and how many go round.
	var mesh: Mesh
	var beads := 40
	var thick := 1.0
	## Lights the end that burns: lit.call(node, seconds).
	var lit := Callable()
	var _left := -1.0
	var _shown := 1.0
	var _cord: MultiMesh
	var _spark: Node3D

	func _ready() -> void:
		_left = fuse
		_cord = MultiMesh.new()
		_cord.transform_format = MultiMesh.TRANSFORM_3D
		_cord.mesh = mesh
		_cord.instance_count = beads
		var long := TAU * r / beads * 1.06
		for i in beads:
			var a := PI + (i + 0.5) / beads * TAU
			_cord.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(long, thick, thick)), Vector3(sin(a) * r, 0.06, cos(a) * r)))
		var drawn := MultiMeshInstance3D.new()
		drawn.multimesh = _cord
		var mat := ShaderMaterial.new()
		mat.shader = PropFx.SHADER
		mat.set_shader_parameter("rough", 0.8)
		drawn.material_override = mat
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drawn)
		_spark = Node3D.new()
		add_child(_spark)
		if lit.is_valid():
			lit.call(_spark, fuse * 1.3)
		_place()

	## The fuse now ends in `left` seconds: it burns down to that fast.
	func cut_to(left: float) -> void:
		_left = left

	func _place() -> void:
		_cord.visible_instance_count = clampi(ceili(_shown * beads), 0, beads)
		var a := PI + _shown * TAU
		_spark.position = Vector3(sin(a) * r, 0.1, cos(a) * r)

	func _process(delta: float) -> void:
		# The ring stays put while the target turns.
		global_basis = Basis()
		_left = maxf(_left - delta, 0.0)
		# A hit burns off its length in a rush, not in one frame.
		_shown = maxf(_left / maxf(fuse, 0.05), _shown - delta * 1.6)
		_place()
