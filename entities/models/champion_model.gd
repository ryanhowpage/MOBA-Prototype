class_name ChampionModel
extends Node3D
## A champion's low-poly body in the Ryan's Relay style, built from primitive
## meshes in code, with simple procedural animation (idle, move, attack wind-up
## and release, cast). Presentation only: it reads the champion's state each
## frame and never changes the simulation.
##
## One script per champion lives next to this file, named after the
## champion's data file (`beepis.gd` for `data/beepis.tres`), so renaming a
## champion's display name keeps its model. It extends ChampionModel and overrides `_build()` to
## add parts and `_pose()` to move them. A champion without a model script
## keeps the plain capsule from Champion._build_visual().
##
## Local +Z is the front (Unit.face_point turns the champion that way).
## Height: about 2 m tall for a person, so the health bar at 2.7 m clears it.

const MODEL_DIR := "res://entities/models/"

## Signature tint from the champion data, and the team color for edges.
var tint := Color.WHITE
var team_color := Color.WHITE

## Animation inputs, set by update_state() every frame.
var time := 0.0
## 0 standing still, 1 moving at full speed; eases between the two.
var move_blend := 0.0
## True while an auto-attack winds up.
var winding_up := false
## 0..1 progress of the current wind-up (eases in while winding_up).
var windup_blend := 0.0
## Jumps to 1 when an attack releases, then decays to 0.
var attack_kick := 0.0
## Jumps to 1 when an ability is cast, then decays to 0.
var cast_pulse := 0.0
## Kind of the last ability cast ("dash", "shield", ...), for models that
## react differently per kind.
var cast_kind := ""
## Key of the last ability cast ("Q", "W", ...; "" for items and spells),
## set just before on_cast, for models whose spells share a kind.
var cast_key := ""
var stunned := false

## Shared materials, made in setup() so every part of one model shares them.
var mat_hull: StandardMaterial3D   ## Dark body with the glowing team edge.
var mat_trim: StandardMaterial3D   ## Dark body without an edge (inner parts).
var mat_tint: StandardMaterial3D   ## Softly lit signature color.
var mat_core: StandardMaterial3D   ## Bright core light (eyes, visors, cells).
var mat_team: StandardMaterial3D   ## Team-colored glow strips.

## Joints made by humanoid(), for two-legged champions. Arms hang down -Y from
## the shoulder: rotation.x = -PI/2 holds an arm straight forward, and a
## positive rotation.z swings the left arm (+X) outward. `hand_l`/`hand_r`
## sit at the end of each arm for held props.
var hips: Node3D
var torso: Node3D
var head: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var hand_l: Node3D
var hand_r: Node3D
## Walk settings read by pose_humanoid(). `hip_height` doubles as the leg
## length and `stride` is how far (radians) a leg swings at full walking
## speed; together they set how much ground one step covers, so the steps
## come faster or slower to keep the feet planted.
var hip_height := 0.95
var stride := 0.55
## How high a foot lifts while it swings forward, in meters at full speed.
var foot_lift := 0.07
## Multiplies the ground one step covers. Stubby-legged walkers set it above
## 1 so they take heavy, unhurried steps instead of frantic little ones (the
## feet slip a touch, which reads better than a blur of legs).
var step_scale := 1.0
## Unused since steps follow the distance walked; kept so older model
## scripts that still set it keep compiling.
var step_rate := 11.0
var arm_swing := 0.4
var lean := 0.16
## Current walk phase, -1..1 scaled by stride_scale (set by pose_humanoid()).
var step := 0.0

## Gait, set by update_state(). `gait_phase` (radians) advances with the
## distance actually walked, never with time: one full turn is two steps,
## and it stops dead when the champion stops. `gait_speed` is the smoothed
## ground speed in m/s. `stride_scale` is how much of the full stride is
## used, 0 standing to 1 at a normal walk (more when hasted); slower walks
## take both shorter and fewer steps, like people do.
var gait_phase := 0.0
var gait_speed := 0.0
var stride_scale := 0.0
## Typical Voyager base move speed (m/s): the speed that uses the full stride.
const WALK_REF_SPEED := 3.8
## Most steps a second at WALK_REF_SPEED (see walk_stride()).
const MAX_CADENCE := 4.4


## Returns the model for `data`, or null when that champion has no model yet.
static func create(data: ChampionData, team_col: Color) -> ChampionModel:
	var id := data.resource_path.get_file().get_basename()
	if id.is_empty():
		id = data.display_name.to_lower()
	var path := MODEL_DIR + id + ".gd"
	if not ResourceLoader.exists(path):
		return null
	var script: Script = load(path)
	var m: ChampionModel = script.new()
	m.setup(data.color_tint, team_col)
	return m


func setup(champion_tint: Color, team_col: Color) -> void:
	tint = champion_tint
	team_color = team_col
	mat_hull = DarkRelay.hull_mat(tint.darkened(0.72))
	DarkRelay.add_rim(mat_hull, team_color, 0.045, 2.4)
	mat_trim = DarkRelay.hull_mat(tint.darkened(0.55))
	mat_tint = DarkRelay.glow_mat(tint, 1.0)
	mat_core = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.7), 3.0)
	mat_team = DarkRelay.glow_mat(team_color, 2.6)
	_build()
	_pose(0.0)


## Full leg swing (radians) at a normal walk: `stride`, widened for short
## legs so no Voyager scurries along at more than MAX_CADENCE steps a second.
func walk_stride() -> float:
	var need := asin(clampf(WALK_REF_SPEED / (2.0 * MAX_CADENCE * hip_height * step_scale), 0.0, 1.0))
	return clampf(maxf(stride, need), 0.0, 0.75)


## Ground covered by one step (meters) at the current stride_scale: a leg of
## length hip_height swinging stride * stride_scale either side of straight
## down. Models with odd legs can override it.
func step_length() -> float:
	var swing := walk_stride() * clampf(stride_scale, 0.35, 1.3)
	return maxf(2.0 * hip_height * sin(swing) * step_scale, 0.12)


## -1..1 walk cycle, for arm swings and sways: sin of the gait phase, scaled
## by stride_scale so it eases to 0 when standing. +1 is when the left leg
## (the one leg_pose(0.0) drives) is furthest back.
func gait_wave(offset := 0.0) -> float:
	return sin(gait_phase + offset) * stride_scale


## Where a leg is in its step, for any model with legs. `offset` is 0 for one
## leg and PI for the other. Returns Vector2(angle, lift): the swing angle in
## radians for rotation.x on a leg hanging from its hip (positive swings the
## foot back), and 0..1 for how far the foot is lifted. On the ground the foot
## slides back at exactly the walking speed, so it stays planted while the
## body passes over it; then it lifts and swings forward to land ahead.
func leg_pose(offset := 0.0, leg_len := -1.0) -> Vector2:
	var length := hip_height if leg_len <= 0.0 else leg_len
	var half := sin(walk_stride() * minf(stride_scale, 1.3)) * length
	var p := fposmod(gait_phase + offset + PI * 0.5, TAU)
	var back: float
	var lift := 0.0
	if p < PI:
		back = -1.0 + 2.0 * p / PI
	else:
		var v := (p - PI) / PI
		back = 1.0 - 2.0 * ease01(v)
		lift = sin(PI * v) * minf(stride_scale * 1.5, 1.0)
	return Vector2(asin(clampf(back * half / length, -1.0, 1.0)), lift)


## Hip height over planted feet for legs of `leg_len` (default hip_height):
## lowest with the legs spread at the start and end of a step, highest as a
## leg passes under the body.
func gait_hip(leg_len := -1.0) -> float:
	var length := hip_height if leg_len <= 0.0 else leg_len
	var a := leg_pose(0.0, length)
	var b := leg_pose(PI, length)
	var planted := a.x if a.y <= b.y else b.x
	return length * cos(planted)


## Called by the champion every frame with its current state.
func update_state(delta: float, speed: float, max_speed: float, is_winding: bool, is_stunned: bool) -> void:
	time += delta
	# Smooth the measured speed: online it comes from puppet positions and
	# jitters frame to frame. Drop to zero fast once really stopped.
	gait_speed = lerpf(gait_speed, maxf(speed, 0.0), 1.0 - exp(-delta * 12.0))
	if speed <= 0.01 and gait_speed < 0.2:
		gait_speed = move_toward(gait_speed, 0.0, delta * 4.0)
	var target_move := clampf(speed / maxf(max_speed, 0.1), 0.0, 1.0)
	move_blend = move_toward(move_blend, target_move, delta * 6.0)
	stride_scale = sqrt(clampf(gait_speed / WALK_REF_SPEED, 0.0, 1.3))
	gait_phase = fmod(gait_phase + PI * gait_speed * delta / step_length(), TAU)
	winding_up = is_winding
	windup_blend = move_toward(windup_blend, 1.0 if is_winding else 0.0, delta * (8.0 if is_winding else 5.0))
	attack_kick = move_toward(attack_kick, 0.0, delta * 4.0)
	cast_pulse = move_toward(cast_pulse, 0.0, delta * 2.2)
	stunned = is_stunned
	_pose(delta)


## The auto-attack just released (the shot left or the hit landed).
func on_attack() -> void:
	attack_kick = 1.0


## An ability was cast. `kind` is AbilityData.kind.
func on_cast(kind: String) -> void:
	cast_kind = kind
	cast_pulse = 1.0


# ------------------------------------------------------------ for subclasses

## Add the parts here.
func _build() -> void:
	pass


## Move the parts here from the animation inputs above.
func _pose(_delta: float) -> void:
	pass


## Adds a mesh part. `parent` defaults to the model itself.
func part(mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot_deg := Vector3.ZERO, scl := Vector3.ONE, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	(parent if parent != null else self).add_child(mi)
	return mi


## An empty joint to animate a group of parts around.
func pivot(pos := Vector3.ZERO, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	(parent if parent != null else self).add_child(n)
	return n


static func box(w: float, h: float, d: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(w, h, d)
	return m


static func cyl(top: float, bottom: float, h: float, sides := 10) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	m.radial_segments = sides
	m.rings = 1
	return m


static func sphere(r: float, segs := 16) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = segs
	m.rings = segs / 2
	return m


static func torus(inner: float, outer: float, sides := 24) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = sides
	m.ring_segments = 6
	return m


static func prism(w: float, h: float, d: float) -> PrismMesh:
	var m := PrismMesh.new()
	m.size = Vector3(w, h, d)
	return m


## Builds a two-legged body with hips, legs, torso, head and arms, sized by
## `o` (all optional): hip, hip_w, leg_w, torso_w, torso_h, torso_d, head_r
## (0 for no head), arm_w, arm_len. Returns nothing; use the joint fields.
func humanoid(o := {}) -> void:
	hip_height = o.get("hip", 0.95)
	var hip_w: float = o.get("hip_w", 0.13)
	var leg_w: float = o.get("leg_w", 0.15)
	var torso_w: float = o.get("torso_w", 0.46)
	var torso_h: float = o.get("torso_h", 0.55)
	var torso_d: float = o.get("torso_d", 0.28)
	var head_r: float = o.get("head_r", 0.16)
	var arm_w: float = o.get("arm_w", 0.11)
	var arm_len: float = o.get("arm_len", 0.62)
	var h := hip_height
	hips = pivot(Vector3(0, h, 0))
	for side in [-1.0, 1.0]:
		var leg := pivot(Vector3(hip_w * side, 0, 0), hips)
		part(box(leg_w, h * 0.52, leg_w * 1.1), mat_hull, Vector3(0, -h * 0.26, 0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(leg_w * 0.85, h * 0.5, leg_w), mat_hull, Vector3(0, -h * 0.73, 0.01), Vector3.ZERO, Vector3.ONE, leg)
		part(box(leg_w * 1.05, 0.07, leg_w * 1.8), mat_trim, Vector3(0, -h + 0.035, leg_w * 0.35), Vector3.ZERO, Vector3.ONE, leg)
		if side > 0.0:
			leg_l = leg
		else:
			leg_r = leg
	torso = pivot(Vector3.ZERO, hips)
	part(box(torso_w * 0.85, 0.18, torso_d * 0.9), mat_trim, Vector3(0, 0.08, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(torso_w, torso_h, torso_d), mat_hull, Vector3(0, 0.16 + torso_h * 0.5, 0), Vector3.ZERO, Vector3.ONE, torso)
	var top := 0.16 + torso_h
	head = pivot(Vector3(0, top + head_r * 0.85, 0), torso)
	if head_r > 0.0:
		part(sphere(head_r, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for side in [-1.0, 1.0]:
		var arm := pivot(Vector3((torso_w * 0.5 + arm_w * 0.5) * side, top - 0.07, 0), torso)
		part(box(arm_w, arm_len, arm_w), mat_hull, Vector3(0, -arm_len * 0.5, 0), Vector3.ZERO, Vector3.ONE, arm)
		var hand := pivot(Vector3(0, -arm_len, 0), arm)
		if side > 0.0:
			arm_l = arm
			hand_l = hand
		else:
			arm_r = arm
			hand_r = hand


## Walk and idle for a humanoid() body: bobbing hips, swinging legs and arms,
## leaning into the move and rocking back on an attack. Call it first in
## _pose(), then override the joints a champion holds differently.
func pose_humanoid() -> void:
	step = gait_wave()
	var still := 1.0 - minf(stride_scale, 1.0)
	var breath := sin(time * 2.2) * still
	var l := leg_pose(0.0)
	var r := leg_pose(PI)
	# Feet stay on the ground: the hips ride over the planted foot, lowest
	# with the legs spread and highest as a leg passes under the body.
	hips.position.y = gait_hip() + breath * 0.012
	# Weight shifts over the planted foot.
	hips.position.x = cos(gait_phase) * 0.02 * minf(stride_scale, 1.0)
	hips.rotation.y = step * 0.06
	leg_l.rotation.x = l.x
	leg_r.rotation.x = r.x
	leg_l.position.y = l.y * foot_lift
	leg_r.position.y = r.y * foot_lift
	var sway := sin(time * 1.1) * still
	arm_l.rotation = Vector3(-step * arm_swing + breath * 0.03, 0, 0.06 + breath * 0.02)
	arm_r.rotation = Vector3(step * arm_swing + breath * 0.03, 0, -0.06 - breath * 0.02)
	# Shoulders turn against the hips; a slow idle weight shift when still.
	torso.rotation = Vector3(move_blend * lean - attack_kick * 0.06 + breath * 0.015, -step * 0.14, sway * 0.02)


## Glowing, see-through material for glass domes and helmets.
func glass_mat(c: Color, alpha := 0.3, energy := 0.6) -> StandardMaterial3D:
	var m := DarkRelay.glow_mat(c, energy)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = alpha
	return m


## Smooth 0..1 for a value that eases in and out.
static func ease01(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)
