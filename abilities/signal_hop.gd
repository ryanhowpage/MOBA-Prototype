class_name SignalHop
extends Node3D
## A homing bolt that flies from where it is to `target` and, on the server,
## calls `on_arrive(target)` when it gets there. Chains are built from hops:
## the callback can start the next hop from the target (Cadence's Carrier
## bouncing between allies and enemies), and single hops make homing shots
## (Orrery's planets firing on Align). A reusable system for any bouncing or
## homing ability.
##
## Online, each hop is its own effect ("hop": from, to, speed, style); clients
## build it with visual_only and it only flies.

var source = null
var target = null
var team := 0
var ability: AbilityData = null
var speed := 18.0
var fx_style := ""
## "hit" or "heal": only changes the look (green-white for heals).
var mode := "hit"
var visual_only := false
## Server only: called with the target once the bolt arrives.
var on_arrive := Callable()
var _col := Color.WHITE
var _accent := Color.WHITE
var _head: Node3D
var _lance := false
## A kit's own head (FxKit.head): its +Z is the nose.
var _aimed := false
## The Voyager's kit draws the shot, and its hit() the arrival.
var _own := false
var _life := 0.0
## A lance leaves its shooter's muzzle (GunShots) and flies level from there.
var _from_gun := false


## Starts a hop from `from` (a world point) to `to` (a unit).
static func launch(src, from: Vector3, to, ab: AbilityData, spd: float, arrive := Callable(), hop_mode := "hit", style := "") -> SignalHop:
	var h := SignalHop.new()
	h.source = src
	h.target = to
	h.team = src.team if src != null and is_instance_valid(src) else 0
	h.ability = ab
	h.speed = spd
	h.on_arrive = arrive
	h.mode = hop_mode
	h.fx_style = style
	Game.world.add_child(h)
	h.global_position = from
	return h


func _ready() -> void:
	if fx_style == "" and source != null and is_instance_valid(source) and ability != null:
		fx_style = FxCatalog.key_for(source, ability)
	_build_visual()


func _process(delta: float) -> void:
	if _lance and _life == 0.0:
		_leave_gun()
	_life += delta
	if target == null or not is_instance_valid(target) or not target.alive or _life > 4.0:
		queue_free()
		return
	var aim: Vector3 = target.global_position + Vector3(0, 1.0, 0)
	var to := aim - global_position
	var d := to.length()
	var step := speed * delta
	# An enemy Oort's orbiting shard stops it (and breaks), and a chain ends.
	if mode != "heal" and not OrbitBelt.old_rules and not OrbitBelt.belts.is_empty() \
			and OrbitBelt.blocks(team, global_position, aim if d <= step + 0.15 else global_position + to / d * step, 0.0, visual_only):
		queue_free()
		return
	if d <= step + 0.15:
		global_position = aim
		_pop()
		if not visual_only and on_arrive.is_valid():
			on_arrive.call(target)
		queue_free()
		return
	global_position += to / d * step
	if _head != null:
		if _aimed:
			if Vector2(to.x, to.z).length_squared() > 0.0001:
				_head.look_at(aim, Vector3.UP, true)
		elif _lance:
			# Point the slug down its path (its -Z is the nose).
			if Vector2(to.x, to.z).length_squared() > 0.0001:
				_head.look_at(_head.global_position + Vector3(to.x, 0.0, to.z) if _from_gun else aim, Vector3.UP)
		else:
			_head.rotation.y += delta * 9.0


# ------------------------------------------------------------ visuals

func _build_visual() -> void:
	if not AbilityFx.enabled():
		return
	var rec := FxCatalog.recipe(fx_style, "skillshot")
	_col = rec.color
	_accent = rec.accent
	if mode == "heal":
		_col = _col.lerp(Color(0.6, 1.0, 0.75), 0.5)
	_head = Node3D.new()
	add_child(_head)
	var kit := FxKit.of(rec.get("key", ""))
	if kit != null and rec.shape in kit.shapes:
		# The Voyager's own shot, nose first.
		_aimed = true
		rec.color = _col
		kit.head(_head, rec, kit.hop_size)
		if kit.hop_trail:
			AbilityFx.particles(self, AbilityFx.motif_spec(rec, "trail", 0.6))
		return
	if kit != null and kit.dress(self, _head, rec):
		# The kit turns its own shot.
		_head = null
		_own = true
		return
	if rec.get("shape", "") == "lance":
		_build_lance()
		var lspec := AbilityFx.motif_spec(rec, "trail", 1.0)
		AbilityFx.particles(_head, lspec)
		return
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.26
	core.mesh = sm
	core.material_override = DarkRelay.glow_mat(Color.WHITE.lerp(_col, 0.5), 4.0)
	_head.add_child(core)
	# Two carrier rings around the core, crossed.
	for i in 2:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.24
		ring.mesh = tm
		ring.material_override = DarkRelay.glow_mat(_col if i == 0 else _accent, 2.5)
		ring.rotation_degrees = Vector3(90, 0, 0) if i == 0 else Vector3(0, 0, 90)
		_head.add_child(ring)
	var spec := AbilityFx.motif_spec(rec, "trail", 0.8)
	AbilityFx.particles(self, spec)


## A rail slug for shots whose recipe shape is "lance" (Beepis's Long
## Haul): a long white-hot core in a colored sheath, pointed where it flies
## (_process turns it), with a ring at the tail.
func _build_lance() -> void:
	_lance = true
	var sheath := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.16
	cm.height = 1.1
	sheath.mesh = cm
	sheath.material_override = DarkRelay.glow_mat(_col, 3.0)
	sheath.rotation_degrees = Vector3(-90, 0, 0)
	_head.add_child(sheath)
	var core := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.02
	cc.bottom_radius = 0.07
	cc.height = 1.2
	core.mesh = cc
	core.material_override = DarkRelay.glow_mat(Color.WHITE, 5.0)
	core.rotation_degrees = Vector3(-90, 0, 0)
	_head.add_child(core)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.25
	ring.mesh = tm
	ring.material_override = DarkRelay.glow_mat(_accent, 2.5)
	ring.rotation_degrees = Vector3(90, 0, 0)
	ring.position = Vector3(0, 0, 0.5)
	_head.add_child(ring)


## On the first frame, once it is where it was fired: an online client isn't
## told who fired it.
func _leave_gun() -> void:
	var shooter: Variant = source if source != null else GunShots.shooter_at(fx_style, team, global_position, 2.5)
	if _head == null or not GunShots.has_gun(shooter):
		return
	_from_gun = true
	GunShots.from_muzzle(self, _head, shooter)


func _pop() -> void:
	if _own or not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(global_position, 0.5)
	if root != null:
		AbilityFx.flash(root, Vector3.ZERO, _col, 0.9)
		AbilityFx.shock_ring(root, Vector3.ZERO, _accent, 0.8, 0.35, 0.05)
