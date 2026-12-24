class_name Projectile
extends Node3D
## Homing auto-attack projectile. Damage is dealt when it reaches the target,
## so travel time matters for last-hitting.

var source = null
var target = null
var damage := 0.0
## Unit.DMG_KINETIC, DMG_ENERGY or DMG_TRUE (the shooter's attack type).
var damage_type := Unit.DMG_KINETIC
## The attack was a critical hit (rolled when it was fired; damage already
## includes the multiplier).
var crit := false
var speed := 20.0
var color := Color.WHITE
## Online clients draw the shot but the server deals the damage.
var visual_only := false


func setup(s, t, dmg: float, spd: float, c: Color) -> void:
	source = s
	target = t
	damage = dmg
	speed = spd
	color = c


func _ready() -> void:
	# Online, puppet towers send no attack event: the bolt's visual copy kicks
	# the model and plays the shot sound.
	if visual_only and is_instance_valid(source) and source is Tower:
		Game.emit_fx("attack", source, null, {"target": target, "ranged": true})
		if source.puppet:
			source.play_strike()
	if not Game.presentation:
		return
	# Minion shots have their own look (the source is a puppet online, so
	# this needs nothing from the server).
	if source is Minion and is_instance_valid(source) and source.kind in ["caster", "cannon"]:
		_look = source.kind
		_build_minion_shot()
		return
	# Every Voyager's attack flies in its own look (visuals/attack_fx.gd).
	if source != null and is_instance_valid(source) and source.get("is_champion") == true:
		_visual = AttackFx.build_bolt(self, source, source.team)
		if _visual != null:
			_look = "voyager"
			_rec = AttackFx.look(source)
			GunShots.from_muzzle(self, _visual, source)
			return
	_build_bolt()
	if source != null and is_instance_valid(source) and source.get("is_champion") == true:
		GunShots.from_muzzle(self, _visual, source)


## Every other shot (towers, pets, dummies): a stretched slug with a
## white-hot core, flying nose first, with a spark trail, and hit sparks
## where it lands. Glow stays on the head only (the glow budget).
func _build_bolt() -> void:
	_look = "bolt"
	_visual = Node3D.new()
	add_child(_visual)
	var scl := 0.12 / 0.11
	_add_part(_shot_mesh("bolt", func(): return _sphere(0.11)), _shot_mat("slug", color, 2.4), Vector3.ZERO, Vector3(1, 1, 2.4) * scl)
	_add_part(_shot_mesh("core", func(): return _sphere(0.06)), _shot_mat("core", Color(1, 1, 1), 3.0),
		Vector3(0, 0, -0.1 * scl), Vector3(1, 1, 1.6) * scl)
	if AbilityFx.enabled():
		AbilityFx.particles(_visual, {"pos": Vector3(0, 0, 0.15), "col": Color(color.lightened(0.2), 0.9), "amount": 8,
			"life": 0.22, "speed": 0.4, "spread": 30.0, "dir": Vector3(0, 0, 1), "size": 0.08, "tex": "spark", "world": true})


## A Voyager attack's recipe (AttackFx.look), for its landing burst.
var _rec := {}
var _trailed := false
## "caster" or "cannon" for a minion's shot, "voyager" for a Voyager's own
## attack look, else "".
var _look := ""
## The drawn shot of a minion (lifted on an arc for the cannon's shell).
var _visual: Node3D = null
var _start_dist := -1.0
## Height of the cannon shell's lob at mid-flight, in meters.
const SHELL_ARC := 0.9
## Shared meshes and materials for minion shots, keyed by look and color.
static var _shot_cache := {}


## A caster's bolt (a stretched team-color dart with a white core) or a
## cannon's shell (a dark slug with a glowing team band and a hot tail).
## Built along -Z; the shot turns to face where it flies.
func _build_minion_shot() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	if _look == "caster":
		_add_part(_shot_mesh("bolt", func(): return _sphere(0.11)), _shot_mat("bolt", color, 3.5), Vector3.ZERO, Vector3(1, 1, 2.6))
		_add_part(_shot_mesh("core", func(): return _sphere(0.06)), _shot_mat("core", Color(1, 1, 1), 4.0), Vector3(0, 0, -0.08), Vector3(1, 1, 1.8))
	else:
		if not _shot_cache.has("shell"):
			# Lit Hull: the minions' fleet paint with an ink edge.
			var shell := ArtDirection.paint_mat(NpcLook.MINION[0])
			ArtDirection.add_ink(shell, 0.02)
			_shot_cache["shell"] = shell
		var shell_mesh := _shot_mesh("shell_mesh", func():
			var cap := CapsuleMesh.new()
			cap.radius = 0.13
			cap.height = 0.46
			cap.radial_segments = 10
			cap.rings = 2
			return cap)
		var band_mesh := _shot_mesh("band_mesh", func():
			var band := TorusMesh.new()
			band.inner_radius = 0.12
			band.outer_radius = 0.16
			band.rings = 12
			band.ring_segments = 6
			return band)
		_add_part(shell_mesh, _shot_cache["shell"], Vector3.ZERO, Vector3.ONE, Vector3(90, 0, 0))
		_add_part(band_mesh, _shot_mat("band", color, 3.0), Vector3(0, 0, -0.06), Vector3.ONE, Vector3(90, 0, 0))
		_add_part(_shot_mesh("tail", func(): return _sphere(0.12)), _shot_mat("tail", color.lightened(0.35), 4.0), Vector3(0, 0, 0.26), Vector3(0.8, 0.8, 1.8))


func _add_part(mesh: Mesh, mat: Material, pos: Vector3, scl := Vector3.ONE, rot_deg := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(mi)


static func _sphere(r: float) -> SphereMesh:
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0
	sp.radial_segments = 10
	sp.rings = 5
	return sp


static func _shot_mesh(key: String, make: Callable) -> Mesh:
	if not _shot_cache.has(key):
		_shot_cache[key] = make.call()
	return _shot_cache[key]


static func _shot_mat(key: String, c: Color, energy: float) -> Material:
	var k := "%s:%s" % [key, c.to_html()]
	if not _shot_cache.has(k):
		_shot_cache[k] = DarkRelay.glow_mat(c, energy)
	return _shot_cache[k]


## Turns the minion shot along its flight and lifts the cannon's shell on
## its arc. `d` is how far it still has to go.
func _pose_minion_shot(to: Vector3, d: float) -> void:
	if _start_dist < 0.0:
		_start_dist = maxf(d, 0.01)
	var lift := 0.0
	var slope := 0.0
	if _look == "cannon":
		var p := clampf(1.0 - d / _start_dist, 0.0, 1.0)
		lift = sin(PI * p) * SHELL_ARC
		slope = cos(PI * p) * PI * SHELL_ARC / _start_dist
	_visual.position = Vector3(0, lift, 0)
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length_squared() < 0.0001:
		return
	var dir := flat.normalized()
	dir.y = (to.y / maxf(flat.length(), 0.01)) + slope
	_visual.basis = Basis.looking_at(dir.normalized(), Vector3.UP)


func _process(delta: float) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		queue_free()
		return
	var aim: Vector3 = target.global_position + Vector3(0, 1.0, 0)
	var to := aim - global_position
	var d := to.length()
	var step := speed * delta
	if d <= step + 0.1:
		_hit_fx(to)
		if visual_only:
			queue_free()
			return
		var src = source if (source != null and is_instance_valid(source)) else null
		Unit.pending_crit = Crits.ATTACK if crit else Crits.NONE
		var dealt: float = target.take_damage(damage, src, damage_type)
		Unit.pending_crit = Crits.NONE
		if src != null:
			src._on_attack_landed(target, dealt)
		queue_free()
	else:
		_fly_fx(to, d)
		var before := global_position
		global_position += to / d * step
		# An enemy Scaffold Wall or Dry Dock ring stops the shot.
		if not Construct.barriers.is_empty() and source != null and is_instance_valid(source) and not source.is_structure \
				and Construct.blocks(source.team, before, global_position, visual_only):
			Construct.spark_at(global_position, color)
			queue_free()


## Visual only: poses the shot along its flight, and starts its trail once
## it has left the gun or the hand. `to` is what is left to fly, `d` its length.
func _fly_fx(to: Vector3, d: float) -> void:
	if _visual == null:
		return
	if not _trailed and not _rec.is_empty() and _visual.visible:
		_trailed = true
		AttackFx.trail(_visual, _rec)
		AttackFx.loosed(_rec, source, to)
	if _look == "voyager":
		if Vector2(to.x, to.z).length_squared() > 0.0001:
			_visual.basis = Basis.looking_at(-to.normalized(), Vector3.UP)
	else:
		_pose_minion_shot(to, d)


## Visual only: the burst where it lands.
func _hit_fx(to: Vector3) -> void:
	if _look == "voyager":
		AttackFx.hit(target, _rec, source if is_instance_valid(source) else null, to)
	elif _look == "bolt" and AbilityFx.enabled() and Game.world != null and AbilityFx.viewer_sees(target):
		NpcFx.hit(Game.world, target.global_position, color, 0.5)
