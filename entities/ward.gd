class_name Ward
extends Unit
## A placed ward: a small stationary unit that reveals the fog of war around
## it for its team until it expires. Its sight follows the terrain like any
## unit's (walls and rocks block it, and it sees into a static cloud only
## from inside it), so its ring on the ground shows the shape it really sees.
## Enemies only see it with true sight (Null Buoy, Sweep Flare, Sweeper Lens,
## Survey Drone), or within its reveal_radius if that is above 0 (0 by
## default), and it breaks after a few hits no matter how hard they are.
## Breaking it shows the breaker to the ward's team for kill_reveal seconds.
## Minions, towers and abilities ignore it.
## Numbers come from the ward-slot item's effect_params (effect "ward").

var owner_champ = null
var life := 90.0
var max_life := 90.0
## Seconds the champion who breaks this ward is shown to its team.
var kill_reveal := 1.5
var _ring: MeshInstance3D
var _orb_mat: StandardMaterial3D
## Seconds between sensor pings (visual only).
const PING_EVERY := 2.5
var _ping := 0.0


func configure(t: int, placer, item: ItemData) -> void:
	team = t
	owner_champ = placer
	unit_name = "Ward"
	is_ward = true
	max_life = item.param("duration", 90.0)
	life = max_life
	sight_radius = item.param("sight_radius", 9.0)
	stealthed = true
	reveal_radius = item.param("reveal_radius", 0.0)
	max_hp = item.param("hits_to_kill", 3.0)
	hp = max_hp
	gold_value = int(item.param("kill_gold", 15.0))
	kill_reveal = item.param("kill_reveal", 1.5)
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = 0.3
	bar_width = 0.6
	bar_height_offset = 1.4


## Each hit takes away one point, whatever its damage.
func take_damage(_amount: float, source, _kind: int = DMG_KINETIC) -> float:
	if not alive:
		return 0.0
	hp -= 1.0
	if hp <= 0.0:
		hp = 0.0
		die(source)
	return 1.0


func _simulate(delta: float) -> void:
	if not alive:
		return
	if blind_time > 0.0:
		blind_time = maxf(0.0, blind_time - delta)
	life -= delta
	if life <= 0.0:
		die(null)


## Ward body paint and trim: the pale station ceramic over gunmetal of the
## team structures (NpcLook.STRUCTURE), so wards read as team kit, not loot.
const PAINT := Color("AEB4BF")
const TRIM := Color("3A404C")
## Lens glow at rest and at the top of a sensor ping (team light, so it may
## reach ArtDirection.GLOW_CAP but never past it; buoys that reuse _orb_mat
## for a non-team lamp follow the same cap).
const LENS_REST := 1.1
## Seconds the sensor head takes for one full sweep.
const SWEEP_SECS := 6.0
## A ward this young (seconds since placed) plays its deploy when it appears:
## anything older is one that just came into sight, already standing.
const DEPLOY_WINDOW := 1.0

var _head: Node3D
var _model: Node3D
var _legs: Array = []
var _sight_mat: ShaderMaterial


## The Lit Hull sentry: three trim legs, a painted mast and sensor head with
## a dark ink outline, a team-lit lens that sweeps and flashes on each sensor
## ping, and a lit team ring at its foot. Team color only as light.
func _build_visual() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)
	var paint := ArtDirection.paint_mat(PAINT)
	ArtDirection.add_ink(paint, 0.014)
	var trim := ArtDirection.trim_mat(TRIM)
	ArtDirection.add_ink(trim, 0.012)
	# Three splayed legs around a hub.
	for k in 3:
		var pivot := Node3D.new()
		pivot.position.y = 0.36
		pivot.rotation.y = k * TAU / 3.0
		_model.add_child(pivot)
		var leg := MeshInstance3D.new()
		leg.mesh = ArtDirection.rounded_box(Vector3(0.06, 0.44, 0.06), 0.6)
		leg.material_override = trim
		leg.position = Vector3(0, -0.2, 0)
		pivot.add_child(leg)
		var foot := MeshInstance3D.new()
		foot.mesh = ArtDirection.rounded_box(Vector3(0.1, 0.04, 0.14), 0.6)
		foot.material_override = trim
		foot.position = Vector3(0, -0.42, 0.02)
		pivot.add_child(foot)
		pivot.rotation.x = deg_to_rad(28.0)
		_legs.append(pivot)
	var mast := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.045
	cyl.bottom_radius = 0.075
	cyl.height = 0.56
	cyl.radial_segments = 16
	mast.mesh = cyl
	mast.material_override = paint
	mast.position.y = 0.6
	_model.add_child(mast)
	var collar := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.1
	cc.bottom_radius = 0.12
	cc.height = 0.08
	cc.radial_segments = 16
	collar.mesh = cc
	collar.material_override = trim
	collar.position.y = 0.36
	_model.add_child(collar)
	# The sensor head, turning slowly: a painted pod with a lens up front and
	# a short antenna whose tip lets off a slow signal mote.
	_head = Node3D.new()
	_head.name = "Head"
	_head.position.y = 0.95
	_model.add_child(_head)
	var pod := MeshInstance3D.new()
	pod.mesh = ArtDirection.rounded_box(Vector3(0.3, 0.2, 0.26), 0.55)
	pod.material_override = paint
	_head.add_child(pod)
	var visor := MeshInstance3D.new()
	visor.mesh = ArtDirection.rounded_box(Vector3(0.24, 0.12, 0.05), 0.5)
	visor.material_override = trim
	visor.position = Vector3(0, 0.0, 0.13)
	_head.add_child(visor)
	var lens := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.055
	sph.height = 0.11
	lens.mesh = sph
	lens.position = Vector3(0, 0.0, 0.16)
	_orb_mat = DarkRelay.glow_mat(team_color, LENS_REST)
	lens.material_override = _orb_mat
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(lens)
	var ant := MeshInstance3D.new()
	var ac := CylinderMesh.new()
	ac.top_radius = 0.012
	ac.bottom_radius = 0.02
	ac.height = 0.22
	ac.radial_segments = 8
	ant.mesh = ac
	ant.material_override = trim
	ant.position = Vector3(-0.08, 0.2, -0.05)
	_head.add_child(ant)
	var tip := MeshInstance3D.new()
	var ts := SphereMesh.new()
	ts.radius = 0.025
	ts.height = 0.05
	tip.mesh = ts
	tip.material_override = DarkRelay.glow_mat(team_color, ArtDirection.GLOW_CAP * 0.7)
	tip.position = Vector3(-0.08, 0.32, -0.05)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(tip)
	AbilityFx.particles(_head, {"tex": "dot", "col": Color(team_color.lightened(0.35), 0.7), "amount": 2, "life": 2.4,
		"speed": 0.3, "dir": Vector3.UP, "spread": 12.0, "size": 0.08, "pos": Vector3(-0.08, 0.34, -0.05)}).name = "Signal"
	add_child(ArtDirection.team_ring(team, team_color, 0.3))

	# Your own team sees what the ward sees: its sight cut by the terrain.
	var p = Game.player
	if p != null and is_instance_valid(p) and p.team == team:
		_ring = MeshInstance3D.new()
		_ring.name = "SightCue"
		_ring.position.y = 0.09
		_sight_mat = SightCue.material(Color(team_color, 0.8), 0.0, 0.18)
		_ring.material_override = _sight_mat
		_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_ring)
		_shape_ring.call_deferred()
	if max_life - life < DEPLOY_WINDOW:
		_deploy()


## Visual only: the ward being placed. It drops in with its legs folded,
## they snap open as it lands, dust kicks up, a team shock ring with sparks
## runs out, and its sight outline grows out from it. Shown only where the
## ward is: it is a child of the ward, so it hides with it in the fog.
func _deploy() -> void:
	_model.position.y = 0.7
	_model.scale = Vector3.ONE * 0.6
	for leg in _legs:
		leg.rotation.x = deg_to_rad(4.0)
	var tw := _model.create_tween().set_parallel()
	tw.tween_property(_model, "position:y", 0.0, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_model, "scale", Vector3.ONE, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	for leg in _legs:
		tw.tween_property(leg, "rotation:x", deg_to_rad(28.0), 0.16).set_delay(0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.chain().tween_callback(_landed)
	if _ring != null:
		_ring.scale = Vector3(0.05, 1.0, 0.05)
		_ring.create_tween().tween_property(_ring, "scale", Vector3.ONE, 0.55).set_delay(0.22) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _landed() -> void:
	if not Game.presentation or not is_inside_tree():
		return
	AbilityFx.particles(self, {"tex": "smoke", "col": Color(0.62, 0.64, 0.7, 0.45), "amount": 8, "life": 0.6, "once": true,
		"ring": [0.15, 0.3], "radial": 2.5, "speed": 0.3, "size": 0.3, "add": false, "grow": 1.6, "pos": Vector3(0, 0.05, 0)})
	AbilityFx.shock_ring(self, Vector3.ZERO, team_color, 1.3, 0.45, 0.08)
	_ping = 0.0


## Draws the sight outline along the edge of what this ward sees from where
## it stands (it never moves, so once is enough), with a few motes rising
## off it.
func _shape_ring() -> void:
	if _ring == null or not is_instance_valid(self):
		return
	var o := Vector2(global_position.x, global_position.z)
	var poly := SightBlockers.current().visibility_polygon(o, sight_radius)
	_ring.mesh = SightCue.mesh(poly, o)
	var col := team_color
	if not _ring.material_override is ShaderMaterial:
		# A subclass's own flat ring material (the Mooring Buoy's amber):
		# keep its color, drawn in the sight cue style.
		var flat := _ring.material_override as StandardMaterial3D
		if flat != null:
			col = Color(flat.albedo_color, 1.0)
		_ring.material_override = SightCue.material(Color(col, 0.8), 0.0, 0.18)
	SightCue.edge_motes(_ring, poly, o, col, 6)


## A thin flat band along `poly` (ground points), in local space around `o`,
## for sight shapes on the ground.
static func outline_mesh(poly: PackedVector2Array, o: Vector2, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := poly.size()
	for i in n:
		var a := poly[i] - o
		var b := poly[(i + 1) % n] - o
		var na := a.normalized() * width * 0.5
		var nb := b.normalized() * width * 0.5
		var q := [a - na, a + na, b + nb, b - nb]
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q[k].x, 0.0, q[k].y))
	return st.commit()


## Visual only: the sensor head sweeps and its lens flashes once every
## PING_EVERY seconds.
func _process(delta: float) -> void:
	super._process(delta)
	if _orb_mat == null:
		return
	_ping = fmod(_ping + delta, PING_EVERY)
	var flash := maxf(0.0, 1.0 - _ping / 0.35)
	_orb_mat.emission_energy_multiplier = LENS_REST + (ArtDirection.GLOW_CAP - LENS_REST) * flash
	if _head != null:
		_head.rotation.y = fmod(_head.rotation.y + delta * TAU / SWEEP_SECS, TAU)


## The health bar shows time left instead of hits left, since hits are few.
func _update_bar() -> void:
	super._update_bar()
	if _bar_fill != null and max_life > 0.0 and max_life < INF:
		var r := clampf(life / max_life, 0.0, 1.0)
		_bar_fill.scale.x = maxf(r, 0.001)
		_bar_fill.position.x = -(1.0 - r) * bar_width * 0.5
