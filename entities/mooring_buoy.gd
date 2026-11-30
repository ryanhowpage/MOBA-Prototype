class_name MooringBuoy
extends Ward
## Lagrange's Mooring (Mooring Line, abilities/orbit_kit.gd): a small amber
## buoy left where the reel stops. It reveals the fog around it for its team
## like a ward, but enemies can always see it, so they can break it (a few
## hits, whatever their damage). Transfer Orbit can land beside it. Lasts
## `life` seconds; the oldest goes when Lagrange plants one too many.

const AMBER := Color(1.0, 0.72, 0.3)

var _ring_mat: StandardMaterial3D = null
var _spin: Node3D = null


func configure_mooring(t: int, placer, seconds: float, sight: float, hits: float) -> void:
	team = t
	owner_champ = placer
	unit_name = "Mooring"
	is_ward = true
	max_life = seconds
	life = seconds
	sight_radius = sight
	stealthed = false
	reveal_radius = 0.0
	max_hp = maxf(hits, 1.0)
	hp = max_hp
	gold_value = 10
	kill_reveal = 1.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 0.35
	bar_width = 0.7
	bar_height_offset = 1.5


func _build_visual() -> void:
	# A short mast with a floating amber buoy and a slowly turning ring.
	var mast := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.14
	cyl.height = 0.7
	mast.mesh = cyl
	mast.position.y = 0.35
	mast.material_override = DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
	add_child(mast)

	var orb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.22
	sph.height = 0.36
	orb.mesh = sph
	orb.position.y = 0.95
	_orb_mat = DarkRelay.glow_mat(AMBER, 2.0)
	orb.material_override = _orb_mat
	add_child(orb)

	_spin = Node3D.new()
	_spin.position.y = 0.95
	add_child(_spin)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.34
	tor.outer_radius = 0.4
	ring.mesh = tor
	ring.rotation.x = 1.2
	_ring_mat = DarkRelay.glow_mat(team_color.lerp(AMBER, 0.4), 1.6)
	ring.material_override = _ring_mat
	_spin.add_child(ring)

	var p = Game.player
	if p != null and is_instance_valid(p) and p.team == team:
		_ring = MeshInstance3D.new()
		_ring.position.y = 0.09
		var rm := make_ground_mat(Color(AMBER, 0.2))
		rm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ring.material_override = rm
		add_child(_ring)
		_shape_ring.call_deferred()


func _process(delta: float) -> void:
	super._process(delta)
	if _spin != null:
		_spin.rotation.y += delta * 1.4
		_spin.position.y = 0.95 + sin(Time.get_ticks_msec() / 400.0) * 0.05
