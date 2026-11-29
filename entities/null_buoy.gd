class_name NullBuoy
extends Ward
## Null Buoy: a visible counter-ward bought as a consumable. It stands until
## destroyed, reveals the fog around it for its team (following the terrain
## like any sight), and has true sight there: enemy wards and anyone hiding
## in a static cloud within its sight radius are seen if the line to them is
## clear. Enemy wards it can see are blinded (reveal nothing) while it
## stands. Enemies can always see it. Numbers come from the item's
## effect_params (effect "null_ward").

## Seconds of blindness given to each enemy ward in range, refreshed every
## frame so it lifts soon after the buoy falls.
const BLIND_REFRESH := 0.3


func configure(t: int, placer, item: ItemData) -> void:
	super.configure(t, placer, item)
	unit_name = "Null Buoy"
	stealthed = false
	reveal_radius = 0.0
	true_sight = true
	sight_radius = item.param("sight_radius", 8.0)
	max_life = INF
	life = INF
	kill_reveal = item.param("kill_reveal", 1.5)


func _simulate(delta: float) -> void:
	if not alive:
		return
	if blind_time > 0.0:
		blind_time = maxf(0.0, blind_time - delta)
	if blind_time > 0.0:
		return
	var o := Vector2(global_position.x, global_position.z)
	var blk := SightBlockers.current()
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or not u.is_ward or u.team == team or u is NullBuoy:
			continue
		var p := Vector2(u.global_position.x, u.global_position.z)
		if o.distance_to(p) <= sight_radius + u.radius and blk.can_see_point(o, p, u.radius):
			u.blind_time = maxf(u.blind_time, BLIND_REFRESH)


func _build_visual() -> void:
	super._build_visual()
	# A wide, slow halo so everyone can spot it from a distance.
	var halo := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.55
	ring.outer_radius = 0.7
	halo.mesh = ring
	halo.position.y = 0.95
	halo.rotation.x = PI / 2.0
	halo.material_override = DarkRelay.glow_mat(team_color, 2.5)
	add_child(halo)

