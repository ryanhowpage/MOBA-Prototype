extends "res://entities/models/quasar.gd"
## Spiral Arm, a skin for Quasar: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const GALAXY := preload("res://visuals/skins/quasar_spiral_arm.gdshader")
## Where the galaxy hangs behind her shoulders (torso space), and its size.
const GALAXY_AT := Vector3(0, 0.84, -0.47)
const GALAXY_R := 1.0

var _galaxy: Node3D  ## The galaxy behind her shoulders. It turns round its own Z.
var _crown: Node3D  ## The silver crown.
var _cape: Node3D  ## The cape.
var _disc: MeshInstance3D  ## The galaxy's light.
var _disc_mat: ShaderMaterial


func _build() -> void:
	super()
	_galaxy = pivot(GALAXY_AT, torso)
	_crown = pivot(Vector3(0, 0.14, 0), head)
	_cape = pivot(Vector3(0, 0.72, -0.24), torso)
	_disc_mat = ShaderMaterial.new()
	_disc_mat.shader = GALAXY
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * GALAXY_R * 2.0
	_disc = part(quad, _disc_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _galaxy)
	_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _pose(delta: float) -> void:
	super(delta)
	_place_galaxy()


## The galaxy goes where the default's rings go: a lens before her face for
## Lensing, and for Quasar tipped over in front of her, its core on the beam.
func _place_galaxy() -> void:
	var c = get_parent()
	var beam := 0.0
	if not dying and c != null and c.get("beam_channel_left") != null:
		beam = ease01(float(c.beam_channel_left) / 0.28)
	var lock := beam
	if cast_key == "R" and cast_pulse > 0.0:
		lock = ease01(cast_t() / 0.17) * maxf(cast_env(), beam)
	var lens := ease01(cast_t() / 0.17) * cast_env() if cast_key == "W" and cast_pulse > 0.0 else 0.0
	var tip := Vector3(deg_to_rad(-7.0), 0, 0)
	_galaxy.position = GALAXY_AT.lerp(Vector3(0, 0.9, 0.74), lens).lerp(Vector3(0, 0.52, 0.86), lock)
	_galaxy.rotation = tip.lerp(Vector3.ZERO, maxf(lens, lock))
	_galaxy.rotate_object_local(Vector3.BACK, -0.35 * _spin - 5.0 * lock * lock)
	_galaxy.scale = Vector3.ONE * (1.0 - 0.52 * lens - 0.42 * lock)
	_disc_mat.set_shader_parameter("power", _core_mat.emission_energy_multiplier / 3.0)
	_disc_mat.set_shader_parameter("lit", 1.0)


## Death: the galaxy's stars go out one after another, from its rim inward, and
## the last of them are drawn into its center.
func _death_extra(d: float) -> void:
	super(d)
	_disc_mat.set_shader_parameter("lit", 1.0 - smoothstep(0.15, 0.95, d))
	_galaxy.scale = Vector3.ONE * maxf(1.0 - ease01((d - 0.5) / 0.42), 0.001)
