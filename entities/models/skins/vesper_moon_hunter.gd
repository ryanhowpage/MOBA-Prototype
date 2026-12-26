extends "res://entities/models/vesper.gd"
## Moon Hunter (Flagship): Vesper with a bow round her cannon and a moon at her
## back. Pivots of its own, for the animators (_pose_bow, _pose_moon and the cape
## in _pose() move them already; build on that or replace it):
##   _moon    the moon, behind her shoulders. It leans back, so the game camera
##            sees its face and it doesn't stand in front of her from behind.
##   _nock    where the bowstring is held, on the cannon. Sliding it back along
##            the barrel (-Z) draws the bow; the string follows.
##   _limb_l  the bow's two blades, turning where they leave the clamp on the
##   _limb_r  barrel (rotation.y): they flex as the string comes back.
##   _cape    the cape, from under the mantle.
##   _shards  the ring of moon shards round the moon, from ultimate rank 3 on.

const MOON_AT := Vector3(0, 1.0, -0.56)
const MOON_LEAN := -0.36
const CAPE_AT := Vector3(0, 0.625, -0.205)
const LIMB_AT := Vector3(0.09, 0, 1.17)
const NOCK_AT := Vector3(0, 0.075, 0.42)
## How far the string comes back at full draw (m).
const DRAW := 0.27
const FLEX := 0.17
## The level the ultimate can reach rank 3 at.
const SHARDS_LEVEL := 18

var _moon: Node3D
var _nock: Node3D
var _limb_l: Node3D
var _limb_r: Node3D
var _cape: Node3D
var _shards: Node3D
var _moon_mat: ShaderMaterial
var _pull := 0.0
var _shard_size := 0.0


func _build() -> void:
	super()
	_moon_mat = ShaderMaterial.new()
	_moon_mat.shader = preload("res://visuals/skins/moon_hunter_moon.gdshader")
	_moon = pivot(MOON_AT, torso)
	_moon.rotation.x = MOON_LEAN
	_nock = pivot(NOCK_AT, _gun)
	_shards = pivot(Vector3.ZERO, _moon)
	_limb_l = pivot(LIMB_AT, _gun)
	_limb_r = pivot(LIMB_AT * Vector3(-1, 1, 1), _gun)
	_cape = pivot(CAPE_AT, torso)


func _pose(delta: float) -> void:
	super(delta)
	_pose_bow()
	_pose_moon(delta)
	# The cape swings the way her scarf does without the skin.
	_cape.rotation = _scarf.rotation


## The string comes back with the wind-up and snaps home on the release.
func _pose_bow() -> void:
	_pull = windup_blend * (1.0 - ease01(attack_kick))
	if cast_pulse > 0.0:
		var t := cast_t()
		match cast_key:
			"Q":
				_pull = 1.0 - ease01((t - 0.03) / 0.08) if t < 0.2 else 0.0
			"E":
				# Plucked again and again while she is up.
				_pull = 0.55 * absf(sin(t * 17.0)) * cast_env()
			"R":
				_pull = ease01(t / 0.1) * (1.0 - ease01((t - 0.115) / 0.05))
	# It shivers after it is let go.
	var ring := 0.05 * sin(time * 90.0) * attack_kick * attack_kick
	_nock.position = NOCK_AT + Vector3(0, 0, -DRAW * _pull + ring)
	var flex := FLEX * _pull - ring * 0.6
	_limb_l.rotation.y = flex
	_limb_r.rotation.y = -flex


## The moon hangs still in the air while she leans, and lines up behind the
## barrel for the ultimate.
func _pose_moon(delta: float) -> void:
	var lean := Vector3(MOON_LEAN - 0.7 * torso.rotation.x, -0.6 * torso.rotation.y, -torso.rotation.z)
	var spot := MOON_AT + Vector3(0, 0.02 * sin(time * 1.1), -0.10 * move_blend)
	var glow := 1.0 + 0.06 * sin(time * 1.6) + 0.35 * attack_kick
	if cast_pulse > 0.0 and cast_key == "R":
		var t := cast_t()
		var line := ease01((t - 0.2) / 0.3) * cast_env()
		lean.x = lerpf(lean.x, _gun.rotation.x, line)
		lean.y = lerpf(lean.y, _gun.rotation.y, line)
		spot = spot.lerp(Vector3(_gun.position.x, 0.72, MOON_AT.z - 0.02), line)
		glow += 0.9 * ease01(t / 0.12) * cast_env()
	_moon.position = spot
	_moon.rotation = lean
	_moon.scale = Vector3.ONE
	_moon_mat.set_shader_parameter("power", glow)
	var unit := get_parent()
	var full := unit != null and int(unit.get("level") if unit.get("level") != null else 0) >= SHARDS_LEVEL and form >= 3
	_shard_size = move_toward(_shard_size, 1.0 if full else 0.0, delta * 1.5)
	_shards.rotation.z = fmod(time * 0.35, TAU)
	# Full size at rest: the mesh is made in that pose.
	_shards.scale = Vector3.ONE * (maxf(_shard_size, 0.001) if time > 0.0 else 1.0)


## The moon sets: it sinks behind her as she goes down, and its light goes out.
func _death_extra(d: float) -> void:
	super(d)
	var ground := Transform3D(Basis(Vector3.UP, rotation.y), Vector3(position.x, 0.0, position.z))
	var set_ := ease01((d - 0.05) / 0.75)
	var from := transform * hips.transform * torso.transform
	# Upright behind where she stood, whatever the body does.
	var hang := ground * Transform3D(Basis(Vector3.RIGHT, MOON_LEAN), Vector3(0, lerpf(1.75, -0.75, set_), -0.62))
	_moon.transform = from.affine_inverse() * hang
	_moon_mat.set_shader_parameter("power", 1.0 - 0.75 * set_)
	_nock.position = NOCK_AT
	_cape.rotation = _scarf.rotation
