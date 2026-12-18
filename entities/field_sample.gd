class_name FieldSample
extends Node3D
## One of Astronaut's field samples (PassiveData "Field samples"): a glowing
## vial that drifts down into place and floats there until its owner walks
## over it, which collects it for good (Champion.add_sample). Allies can't
## pick it up. Only the owner's team sees it. It is not a unit:
## nothing can attack it and it gives no vision.
##
## Online, the server keeps the real samples and sends each team only its
## own (DedicatedServer._props_for); the client draws visual_only copies.

const GROUP := "field_samples"
## Seconds the drift-in takes; it can't be collected until it lands.
const DRIFT := 1.2

## The champion whose passive made it, and its team.
var owner_champ = null
var team := 0
var visual_only := false
var _time := 0.0
var _body: Node3D


## Drops a new sample for `champ` at a random clear spot within `radius`
## meters of it. Returns the sample.
static func drop(champ, radius: float) -> FieldSample:
	var s := FieldSample.new()
	s.owner_champ = champ
	s.team = champ.team
	Game.world.add_child(s)
	s.global_position = spot_near(champ.global_position, radius)
	return s


## A random spot on the map within `radius` of `center`, clear of rocks and
## walls, out of the Relay gate arena.
static func spot_near(center: Vector3, radius: float) -> Vector3:
	var p := center
	for i in 8:
		var ang := randf() * TAU
		var dist := sqrt(randf()) * radius
		p = Vector3(center.x + cos(ang) * dist, 0.0, center.z + sin(ang) * dist)
		p = Game.clamp_near(center, p)
		p = Game.push_out_of_rocks(p, 0.6)
		if not Game.in_arena(p) or Game.in_arena(center):
			break
	return Vector3(p.x, 0.0, p.z)


## Samples on the ground that belong to `champ`.
static func count_for(champ) -> int:
	var n := 0
	for s in all():
		if s.owner_champ == champ:
			n += 1
	return n


## Every sample in the world.
static func all() -> Array:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return []
	return tree.get_nodes_in_group(GROUP).filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())


## Samples team `t` can see, as [x, z] pairs (for the online client).
static func positions_for(t: int) -> Array:
	var out := []
	for s in all():
		if s.team == t and not s.visual_only:
			out.append([s.global_position.x, s.global_position.z])
	return out


## Every team's samples as [x, z, team] (for spectators and replays).
static func positions_all() -> Array:
	var out := []
	for s in all():
		if not s.visual_only:
			out.append([s.global_position.x, s.global_position.z, s.team])
	return out


func _ready() -> void:
	add_to_group(GROUP)
	if AbilityFx.enabled():
		_build_visual()


func _process(delta: float) -> void:
	_time += delta
	_animate()
	if visual_only:
		return
	if owner_champ == null or not is_instance_valid(owner_champ):
		queue_free()
		return
	if _time < DRIFT:
		return
	var reach: float = owner_champ.data.passive.sample_pickup_radius if owner_champ.data != null and owner_champ.data.passive != null else 1.2
	var u = owner_champ
	if u.alive and Game.flat_dist(u.global_position, global_position) <= reach + u.radius:
		u.add_sample()
		queue_free()


## Only the owning team sees it (everyone when there is no local player).
func shown() -> bool:
	var p = Game.player
	if p != null and is_instance_valid(p):
		return p.team == team
	# A spectator sees every team's samples, or only the team it watches.
	var vt := Game.viewer_team()
	return vt < 0 or vt == team


## Lit Hull look: a clear vial with a glowing sample, painted end caps with
## an ink outline, slow motes rising off it, and an NpcCue marker on the
## ground so it reads from a distance (only the owner's team sees it).
func _build_visual() -> void:
	_body = Node3D.new()
	add_child(_body)
	var glow := Game.team_color(team).lerp(Color(0.6, 1.0, 0.9), 0.5)
	var vial := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.14
	cyl.bottom_radius = 0.14
	cyl.height = 0.5
	cyl.radial_segments = 20
	vial.mesh = cyl
	var glass := DarkRelay.glow_mat(Color(0.85, 0.95, 1.0), 0.3)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.3
	vial.material_override = glass
	vial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(vial)
	PropLook.part(_body, PropLook.ball(0.1), PropLook.light(glow, ArtDirection.CORE_ENERGY), Vector3.ZERO, Vector3.ZERO, false)
	var cap := PropLook.trim(PropLook.GEAR[1], 0.02)
	PropLook.part(_body, PropLook.cyl(0.16, 0.16, 0.08), cap, Vector3(0, 0.29, 0))
	PropLook.part(_body, PropLook.cyl(0.16, 0.13, 0.06), cap, Vector3(0, -0.28, 0))
	PropLook.part(_body, PropLook.cyl(0.165, 0.165, 0.03), PropLook.light(glow), Vector3(0, 0.235, 0), Vector3.ZERO, false)
	PropLook.motes(_body, glow, {"sphere": 0.2, "amount": 6, "speed": 0.3, "life": 1.4, "size": 0.07})
	NpcCue.marker(self, 0.6, Color(glow, 0.6), 0, 0.05, 0.15)


func _animate() -> void:
	visible = shown()
	if _body == null:
		return
	var land := clampf(_time / DRIFT, 0.0, 1.0)
	var drop_h := (1.0 - land * land) * 6.0
	_body.position.y = 0.9 + drop_h + sin(_time * 2.4) * 0.08
	_body.rotation.y = _time * 1.3
	_body.rotation.z = (1.0 - land) * 0.6 * sin(_time * 5.0)
