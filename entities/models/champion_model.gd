class_name ChampionModel
extends Node3D
## A champion's low-poly body in the game's style, built from primitive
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
## Model scripts of higher tier skins, by skin id: each extends its Voyager's
## and only adds pivots (last in _build()) or moves differently.
const SKIN_DIR := MODEL_DIR + "skins/"

## Signature tint from the champion data, and the team color for edges.
var tint := Color.WHITE
var team_color := Color.WHITE
## The Voyager's data file name ("beepis"), set by create(); picks its
## faction paint (ArtDirection). Empty for models made without data.
var voyager_id := ""
## The skin this model wears (data/voyager_skins.json), "" for the default
## look. Set by create(), before the model is built.
var skin_id := ""
## Which of its skin's forms it shows (SkinKit.forms), 1 for everyone else.
var form := 1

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
var _stun_blend := 0.0
var _stun_clock := 0.0

## Recall, for a model that acts its own out (`acts_recall`, set in _build();
## the higher tier skins do): Champion feeds it with set_recall(), so it plays
## the same offline and online. `recall_t` counts the seconds since it began
## and `recall_left` the seconds until it leaves: how long one takes varies.
## `recall_w` eases to 1 as it starts and back to 0 when it is broken off.
var acts_recall := false
var recalling := false
var recall_t := 0.0
var recall_left := 0.0
var recall_w := 0.0
## What its skin brings out for its own recall and death (SkinProps), by name;
## empty for everyone else. Hidden until _recall_pose() or _death_extra() shows it.
var props := {}

## Per-ability animations: ability key -> move, played over the cast pulse
## on top of the model's own pose (see _ability_pose for the moves). A move
## can name an arm: "throw:l" throws with the left arm. Keys not listed
## keep the model's own cast pose. Every Voyager's four abilities use four
## different moves, so each one reads apart.
var ability_anims := {}
## How long (seconds) the current cast pose plays: set by on_cast() from the
## key and kind. Ultimates play longer so they read bigger than Q/W/E, and
## held abilities (laser, long jump) keep their pose while they last.
var cast_len := CAST_LEN
const CAST_LEN := 0.45
const ULT_CAST_LEN := 0.75
## (Quasar's beam is posed by its model for the whole channel, so it isn't
## listed: its cast pose is the 0.75 s ultimate wind-up.)
const HELD_CAST_LEN := {"laser": 1.2, "long_jump": 1.5}
## Keys this model poses itself in _pose() (cast_key == "Q" ...), instead of
## a move from ability_anims. Listed so tests know every key is covered.
var custom_casts: Array = []

## How this Voyager carries its body: its own breathing, idle flourish,
## walk, attack follow-through and cast rhythm (see MotionStyle). Set it in
## _build() with motion_style(); null keeps the old shared motion.
var motion: MotionStyle
## For a model without humanoid() joints: the node the motion style moves
## (a hover mast, a drone hull). Required for such a model: the model's own
## root is moved by the champion, afterimages and tests, so the style never
## touches it (no style plays without this).
var motion_body: Node3D
## Most the hips sink (m) for a style's walk bounce and crouch.
const WALK_SINK := 0.006
## What _motion() last wrote on each node it moved, and what the node held
## before, so the next frame starts from the model script's own pose.
var _motion_nodes: Array[Node3D] = []
var _motion_base: Array[Transform3D] = []
var _motion_written: Array[Transform3D] = []

## Death: on_death() starts it, on_revive() puts the body back. It plays for
## DEATH_TIME seconds (the champion stays drawn that long, then hides).
## `death_style` picks the fall (see _death_pose): "back", "forward",
## "side", "kneel", "crumple", "spin", "topple" (stiff bodies tip over whole)
## or "power_down" (sags and tips; any body without humanoid joints that
## doesn't pick "topple"). `death_side` (1 or -1) mirrors side falls and twists.
const DEATH_TIME := 1.6
var dying := false
var death_t := 0.0
var death_style := "back"
## How far a "kneel" death tips forward (radians). A robe that would tear over
## the folded legs needs less (0.7).
var kneel_pitch := 1.1
var death_side := 1.0
## Glowing materials and their energies when death started (they fade out).
var _death_glow := {}

## Shared materials, made in setup() so every part of one model shares them.
var mat_hull: StandardMaterial3D   ## Faction-painted body with the ink outline.
var mat_trim: StandardMaterial3D   ## Faction trim without an outline (inner parts).
var mat_tint: StandardMaterial3D   ## Softly lit signature color.
var mat_core: StandardMaterial3D   ## Bright core light (eyes, visors, cells).
var mat_team: StandardMaterial3D   ## Team-colored glow strips.
## The baked one-piece body that replaces the main parts, if this Voyager has
## one (art/bodies/<id>.res); null otherwise.
var blended: BlendedBody
## The sculpted mesh (art/voyager_meshes/<id>.res, built in Blender) that
## replaces every part, if this Voyager has one; null otherwise. It wins over
## a blended body.
var sculpted: SculptedBody
## The light of a shot running through the open parts of this Voyager's gun
## (GunShots.ROWS); null for everyone else and on the server.
var gun_shots: GunShots
## Keeps the barrel along the shot while it fires, or null (GunAim).
var gun_aim: GunAim
## The fire, jets, gas and plasma this body gives off (ModelFxRows), if any.
var fx: ModelFx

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
## A long robe or coat skirt: a pivot on `hips` holding the cloth, hanging
## down -Y. When a model sets it, fit_robe() keeps the legs inside the cloth
## in every pose (kneels, lunges, crumpling deaths) instead of letting them
## poke out through it. The model's _pose may still set its own sway on
## `robe.rotation`; fit_robe() adds to that each frame and owns `robe.scale`.
var robe: Node3D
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
static func create(data: ChampionData, team_col: Color, skin_id := "") -> ChampionModel:
	var id := data.resource_path.get_file().get_basename()
	if id.is_empty():
		id = data.display_name.to_lower()
	var path := MODEL_DIR + id + ".gd"
	if not ResourceLoader.exists(path):
		return null
	if VoyagerSkins.entry(id, skin_id).is_empty():
		skin_id = ""
	elif ResourceLoader.exists(SKIN_DIR + skin_id + ".gd"):
		path = SKIN_DIR + skin_id + ".gd"
	var script: Script = load(path)
	var m: ChampionModel = script.new()
	m.voyager_id = id
	m.skin_id = skin_id
	m.setup(data.color_tint, team_col)
	return m


func setup(champion_tint: Color, team_col: Color) -> void:
	tint = champion_tint
	team_color = team_col
	# Lit Hull (ArtDirection): faction paint with a dark ink outline; team
	# color stays only in the glowing team strips (and the ground ring the
	# Champion adds), and body glow is kept low so abilities read first.
	mat_hull = ArtDirection.paint_mat(ArtDirection.paint(voyager_id, tint), ArtDirection.surface(voyager_id))
	ArtDirection.add_ink(mat_hull)
	mat_trim = ArtDirection.trim_mat(ArtDirection.trim(voyager_id))
	mat_tint = DarkRelay.glow_mat(tint, ArtDirection.TINT_ENERGY)
	mat_core = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.7), ArtDirection.CORE_ENERGY)
	mat_team = DarkRelay.glow_mat(team_color, ArtDirection.TEAM_ENERGY)
	var shared := [mat_hull, mat_trim, mat_tint, mat_core, mat_team]
	_build()
	ArtDirection.finish(self, voyager_id, team_color, tint, shared)
	_pose(0.0)
	var kit := SkinKit.of(skin_id)
	if kit != null:
		kit.relight(self)
	sculpted = SculptedBody.attach(self, VoyagerSkins.mesh_of(voyager_id, skin_id))
	if skin_id != "":
		VoyagerSkins.wear(self, skin_id)
	if sculpted == null:
		blended = BlendedBody.attach(self, voyager_id, mat_hull)
	gun_shots = GunShots.attach(self, voyager_id)
	gun_aim = GunAim.attach(self, voyager_id)
	fx = ModelFx.attach(self, voyager_id)
	props = SkinProps.add(self)


## Shows form `f` of a skin that has several (SkinKit.forms): another body on
## the same joints, so whatever it is doing carries on.
func set_form(f: int) -> void:
	var kit := SkinKit.of(skin_id)
	if kit == null or sculpted == null:
		return
	f = clampi(f, 1, kit.forms)
	if f == form or not SculptedBody.has_mesh(VoyagerSkins.mesh_of(voyager_id, skin_id, f)):
		return
	var old := sculpted
	var now := SculptedBody.attach(self, VoyagerSkins.mesh_of(voyager_id, skin_id, f), old)
	if now == null:
		return
	form = f
	sculpted = now
	old.skeleton.free()
	if fx != null:
		fx.free()
	if gun_shots != null:
		gun_shots.leave()
	gun_shots = GunShots.attach(self, voyager_id)
	gun_aim = GunAim.attach(self, voyager_id)
	fx = ModelFx.attach(self, voyager_id)
	VoyagerSkins.wear(self, skin_id, false)
	_on_form()


## For a skin's own model script: what else changes with `form`.
func _on_form() -> void:
	pass


## Full leg swing (radians) at a normal walk: `stride`, widened for short
## legs so no Voyager scurries along at more than MAX_CADENCE steps a second.
func walk_stride() -> float:
	var need := asin(clampf(WALK_REF_SPEED / (2.0 * MAX_CADENCE * hip_height * step_scale), 0.0, 1.0))
	return clampf(maxf(stride, need), 0.0, 0.75)


## Ground covered by one step (meters) at the current stride_scale: a leg of
## length hip_height swinging stride * stride_scale either side of straight
## down. Models with odd legs can override it.
func step_length() -> float:
	var swing := walk_stride() * minf(stride_scale, 1.3)
	return maxf(2.0 * hip_height * sin(swing) * step_scale, 0.0001)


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
		# Leaves and meets the ground at the speed the planted foot moves.
		back = 1.0 + 2.0 * v - 12.0 * v * v + 8.0 * v * v * v
		if step_scale > 1.0:
			# Long steps need a gentler reversal as the boot clears the floor.
			back += 6.0 * v * v * (1.0 - v) * (1.0 - v) * (1.0 - 2.0 * v)
		lift = pow(sin(PI * v), 2.0) * minf(stride_scale * 1.5, 1.0)
	return Vector2(asin(clampf(back * half / length, -1.0, 1.0)), lift)


## Hip height over planted feet for legs of `leg_len` (default hip_height):
## lowest with the legs spread at the start and end of a step, highest as a
## leg passes under the body.
func gait_hip(leg_len := -1.0) -> float:
	var length := hip_height if leg_len <= 0.0 else leg_len
	var half := sin(walk_stride() * minf(stride_scale, 1.3))
	# Join two parabolas with the same slope. Vertical speed reaches zero
	# both over the planted foot and at the handoff to the other leg.
	var u := absf(2.0 * fposmod(gait_phase + PI * 0.5, PI) / PI - 1.0)
	var low := sqrt(1.0 - half * half)
	var drop := length * (1.0 - low)
	var width := 0.29
	var depth := drop * 0.76
	if voyager_id in ["bulkhead", "monolith", "bivouac", "strafe", "regolith"]:
		# Straight boots have little give. Keep the roll under 21 mm and
		# follow their longer arc more closely at a sprint.
		depth = drop - minf(0.021, drop * 0.18)
		if step_scale == 1.0:
			width -= 0.05 * smoothstep(1.0, 1.14, stride_scale)
	var arc := u * u / (1.0 - width) if u < 1.0 - width else 1.0 - (1.0 - u) * (1.0 - u) / width
	return length - depth * arc


## Many poses sample this several times per update. Limit the transition
## once per model clock tick, leaving the planted gait's stride untouched.
var _idle_at := 0.0
var _idle_mix := 1.0


func idle_weight() -> float:
	if time != _idle_at:
		var dt := time - _idle_at
		_idle_at = time
		var target := maxf(0.0, 1.0 - _stun_blend - stride_scale)
		_idle_mix = move_toward(_idle_mix, target, 10.0 * dt) if dt > 0.0 else target
	return _idle_mix


## Called by the champion every frame with its current state.
func update_state(delta: float, speed: float, _max_speed: float, is_winding: bool, is_stunned: bool) -> void:
	time += delta
	if gun_aim != null:
		gun_aim.undo()
	if sculpted != null:
		sculpted.unbend()
	_motion_undo()
	# Stop travel and show the stun immediately. Give the idle and walk
	# poses a tenth of a second to settle so ornaments do not teleport.
	_stun_blend = move_toward(_stun_blend, 1.0 if is_stunned else 0.0, delta * 10.0)
	# Defer a phase wrap during either transition. Jungle Idol uses the
	# phase for a stone's position even while the flourish weight is zero.
	if _stun_blend > 0.0 and _stun_blend < 1.0 and motion != null:
		if motion.fidget_t(time) >= motion.fidget_t(_stun_clock):
			_stun_clock = time
	else:
		_stun_clock = time
	if dying:
		reset_gait()
	elif is_stunned:
		gait_speed = 0.0
		move_blend = move_toward(move_blend, 0.0, delta * 10.0)
		stride_scale = move_toward(stride_scale, 0.0, delta * 11.5)
	else:
		var rate := 32.0 if speed <= 0.01 else 12.0
		gait_speed = lerpf(gait_speed, maxf(speed, 0.0), 1.0 - exp(-delta * rate))
		if speed <= 0.01 and gait_speed < 0.01:
			gait_speed = 0.0
		move_blend = clampf(gait_speed / WALK_REF_SPEED, 0.0, 1.0) * (1.0 - _stun_blend)
		stride_scale = sqrt(clampf(gait_speed / WALK_REF_SPEED, 0.0, 1.3)) * (1.0 - _stun_blend)
		if speed > 0.01:
			gait_phase = fmod(gait_phase + PI * speed * delta / step_length(), TAU)
	winding_up = is_winding and not dying
	windup_blend = move_toward(windup_blend, 1.0 if is_winding else 0.0, delta * (8.0 if is_winding else 5.0))
	attack_kick = move_toward(attack_kick, 0.0, delta * (motion.atk_follow if motion != null else 4.0))
	cast_pulse = move_toward(cast_pulse, 0.0, delta / cast_len)
	stunned = is_stunned and not dying
	if dying:
		cast_pulse = 0.0
		attack_kick = 0.0
		windup_blend = 0.0
	_pose(delta)
	if stunned and hips != null and head != null:
		head.rotation.x += 0.24
		torso.rotation.x += 0.08
	if not dying and cast_pulse > 0.0 and ability_anims.has(cast_key):
		_ability_pose(str(ability_anims[cast_key]))
	if acts_recall:
		recall_w = 0.0 if dying else move_toward(recall_w, 1.0 if recalling else 0.0, delta * 4.0)
		_recall_pose(ease01(recall_w))
	if not dying:
		_motion()
	if gun_aim != null:
		gun_aim.apply(delta)
	if dying:
		death_t = minf(1.0, death_t + delta / DEATH_TIME)
		_death_pose(death_t)
		_fade_glow(1.0 - 0.85 * ease01(death_t / 0.8))
		_death_extra(death_t)
	fit_robe()
	if blended != null:
		blended.sync()
	if sculpted != null:
		sculpted.sync()
	if gun_shots != null:
		gun_shots.update(delta, winding_up)
	if fx != null:
		fx.update(delta)


## Whether it is recalling now, with `left` of `total` seconds to go. Called by
## the champion every frame, before update_state().
func set_recall(on: bool, left: float, total: float) -> void:
	if on:
		recall_left = maxf(left, 0.0)
		recall_t = maxf(total - left, 0.0)
	elif recalling and recall_left < 0.35:
		# It left: whoever stands at the fountain now has nothing to put away.
		recall_w = 0.0
	recalling = on


func reset_gait() -> void:
	if sculpted != null:
		sculpted.unbend()
	gait_speed = 0.0
	move_blend = 0.0
	stride_scale = 0.0


## The auto-attack just released (the shot left or the hit landed).
func on_attack() -> void:
	attack_kick = 1.0
	if gun_shots != null:
		gun_shots.attacked()
	if gun_aim != null:
		gun_aim.attacked()


## An ability was cast. `kind` is AbilityData.kind.
func on_cast(kind: String) -> void:
	if dying:
		return
	cast_kind = kind
	cast_len = float(HELD_CAST_LEN.get(kind, ULT_CAST_LEN if cast_key == "R" else CAST_LEN))
	cast_pulse = 1.0
	if gun_shots != null:
		gun_shots.cast(cast_key)


## The champion died: play the death animation from the start.
func on_death() -> void:
	if dying:
		return
	dying = true
	reset_gait()
	death_t = 0.0
	if gun_shots != null:
		gun_shots.stop()
	_death_glow.clear()
	for m in _glow_materials(self) + [mat_core, mat_tint, mat_team] + (sculpted.lights if sculpted != null else []):
		if m != null and not _death_glow.has(m):
			_death_glow[m] = m.emission_energy_multiplier


## Back on its feet (respawn): undo the fall and the glow fade.
func on_revive() -> void:
	if not dying:
		return
	_fade_glow(1.0)
	dying = false
	if gun_aim != null:
		gun_aim.reset()
	reset_gait()
	gait_phase = 0.0
	cast_key = ""
	cast_kind = ""
	cast_pulse = 0.0
	cast_len = CAST_LEN
	attack_kick = 0.0
	winding_up = false
	windup_blend = 0.0
	stunned = false
	_stun_blend = 0.0
	_stun_clock = time
	recalling = false
	recall_w = 0.0
	death_t = 0.0
	_motion_undo()
	_motion_nodes.clear()
	position = Vector3.ZERO
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	_death_glow.clear()
	_pose(0.0)
	if gun_aim != null:
		gun_aim.apply(0.0)
	if blended != null:
		blended.sync()
	if sculpted != null:
		sculpted.sync()


# ------------------------------------------------------------ for subclasses

## Add the parts here.
func _build() -> void:
	pass


## Move the parts here from the animation inputs above.
func _pose(_delta: float) -> void:
	pass


## Act out the recall here, over the pose of this frame, `w` strong (0 to 1).
## Runs every frame with `acts_recall`, at 0 too, so props can be put away.
func _recall_pose(_w: float) -> void:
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


## Body sizes from the last humanoid() call, for livery().
var _hum := {}


## Two-tone livery over a humanoid() body, in the Voyager's second paint
## (ArtDirection.OWN) unless `mat` is given: `parts` lists any of "chest"
## (a plate on the chest), "back", "shoulders" (pads), "bands" (forearm
## cuffs), "thighs" and "shins" (guards). Lets a flat single-color body read
## in two tones without a hand-built part list.
func livery(parts: PackedStringArray, mat: Material = null) -> void:
	if _hum.is_empty():
		return
	if mat == null:
		mat = paint2()
	var h: float = _hum.hip
	var tw: float = _hum.torso_w
	var th: float = _hum.torso_h
	var td: float = _hum.torso_d
	var aw: float = _hum.arm_w
	var al: float = _hum.arm_len
	var lw: float = _hum.leg_w
	var mid := 0.16 + th * 0.5
	if "chest" in parts:
		part(box(tw * 0.78, th * 0.46, 0.05), mat, Vector3(0, mid + th * 0.18, td * 0.5 + 0.015), Vector3(-4, 0, 0), Vector3.ONE, torso)
	if "back" in parts:
		part(box(tw * 0.7, th * 0.6, 0.05), mat, Vector3(0, mid + th * 0.08, -td * 0.5 - 0.015), Vector3.ZERO, Vector3.ONE, torso)
	for arm in [arm_l, arm_r]:
		if arm == null:
			continue
		if "shoulders" in parts:
			part(box(aw * 1.7, 0.07, aw * 1.6), mat, Vector3(0, 0.03, 0), Vector3.ZERO, Vector3.ONE, arm)
		if "bands" in parts:
			part(box(aw * 1.2, al * 0.16, aw * 1.2), mat, Vector3(0, -al * 0.76, 0), Vector3.ZERO, Vector3.ONE, arm)
	for leg in [leg_l, leg_r]:
		if leg == null:
			continue
		if "thighs" in parts:
			part(box(lw * 1.12, h * 0.2, lw * 0.5), mat, Vector3(0, -h * 0.24, lw * 0.38), Vector3.ZERO, Vector3.ONE, leg)
		if "shins" in parts:
			part(box(lw * 1.05, h * 0.26, lw * 0.5), mat, Vector3(0, -h * 0.7, lw * 0.38), Vector3.ZERO, Vector3.ONE, leg)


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
	_hum = {"hip": h, "leg_w": leg_w, "torso_w": torso_w, "torso_h": torso_h, "torso_d": torso_d, "head_r": head_r, "arm_w": arm_w, "arm_len": arm_len}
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
	var still := idle_weight()
	var br_rate := 2.2 if motion == null else motion.breath_rate
	var br := 1.0 if motion == null else motion.breath
	var sw_rate := 1.1 if motion == null else motion.sway_rate
	var sw := 1.0 if motion == null else motion.sway
	var twist := 1.0 if motion == null else motion.swagger
	var breath := sin(time * br_rate) * still * br
	var l := leg_pose(0.0)
	var r := leg_pose(PI)
	# Feet stay on the ground: the hips ride over the planted foot, lowest
	# with the legs spread and highest as a leg passes under the body.
	# A deep breather swells the chest more, but the hips bob no more than
	# the old breath (a sculpted knee would bend to keep the boots down).
	hips.position.y = gait_hip() + breath / maxf(br, 1.0) * 0.012
	# Weight shifts over the planted foot.
	hips.position.x = cos(gait_phase) * 0.02 * minf(stride_scale, 1.0)
	hips.position.z = 0.0
	hips.rotation = Vector3(0.0, step * 0.06 * twist, 0.0)
	head.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(l.x, 0.0, 0.0)
	leg_r.rotation = Vector3(r.x, 0.0, 0.0)
	leg_l.position.y = l.y * foot_lift
	leg_r.position.y = r.y * foot_lift
	var sway := sin(time * sw_rate) * still * sw
	arm_l.rotation = Vector3(-step * arm_swing + breath * 0.03, 0, 0.06 + breath * 0.02)
	arm_r.rotation = Vector3(step * arm_swing + breath * 0.03, 0, -0.06 - breath * 0.02)
	# Shoulders turn against the hips; a slow idle weight shift when still.
	torso.rotation = Vector3(move_blend * lean - attack_kick * 0.06 + breath * 0.015, -step * 0.14 * twist, sway * 0.02)


## Keeps the legs inside `robe` (if set): the cloth leans with the thighs
## when both go the same way (kneeling, crumpling) and flares wider when they
## split further than a walking stride (lunges, one-knee plants) or splay
## sideways. A normal walk is left alone, since the robes are cut for it.
func fit_robe() -> void:
	if robe == null or leg_l == null or leg_r == null:
		return
	var fwd := (leg_l.rotation.x + leg_r.rotation.x) * 0.5
	var spread := maxf(0.0, absf(leg_l.rotation.x - leg_r.rotation.x) - 2.0 * stride)
	var splay := absf(leg_l.rotation.z) + absf(leg_r.rotation.z)
	robe.rotation.x += fwd * 0.85
	robe.scale = Vector3(1.0 + splay * 0.7, 1.0, 1.0 + spread * 1.0)


## A painted body material in this Voyager's surface pattern with the ink
## outline: `c`, or its second paint (ArtDirection.OWN) by default. For the
## two-tone parts of a Voyager with its own palette.
func paint2(c := Color(0, 0, 0, 0)) -> StandardMaterial3D:
	if c.a == 0.0:
		c = ArtDirection.paint2(voyager_id, tint)
	var m := ArtDirection.paint_mat(c, ArtDirection.surface(voyager_id))
	ArtDirection.add_ink(m)
	return m


## Matte (unlit-glow-free) accent paint, for color marks that used to glow.
func accent_mat(c := Color(0, 0, 0, 0)) -> StandardMaterial3D:
	if c.a == 0.0:
		c = ArtDirection.accent(voyager_id)
	return ArtDirection.trim_mat(c)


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


# ------------------------------------------------------- ability animations

## 0 at the cast, 1 when the cast pulse has run out (cast_len: 0.45 s, 0.75 s
## for an ultimate, longer for held abilities).
func cast_t() -> float:
	return 1.0 - cast_pulse


## How much an ability move holds the body: in fast, out as the pulse fades.
func cast_env() -> float:
	return ease01(cast_pulse * (2.5 if motion == null else motion.cast_snap))


## Plays move `spec` ("name" or "name:l" / "name:r" for the arm) over the
## joints posed this frame. Humanoid moves need humanoid(); bodies without it
## get a whole-body version.
func _ability_pose(spec: String) -> void:
	var move := spec.get_slice(":", 0)
	var right := not spec.ends_with(":l")
	var t := cast_t()
	var w := cast_env()
	if hips == null:
		_body_move(move, t, w)
		return
	var a: Node3D = arm_r if right else arm_l
	var o: Node3D = arm_l if right else arm_r
	var side := 1.0 if right else -1.0   # +1: the moving arm is on the right (-X).
	match move:
		"throw":
			# Overhand throw: a quick cock behind the head, then the whip
			# forward lands as the shot leaves (casts are instant).
			var wind := ease01(t / 0.08)
			var strike := ease01((t - 0.08) / 0.18)
			_arm(a, Vector3(lerpf(lerpf(-0.4, -2.7, wind), -1.25, strike), 0, -0.25 * side), w)
			_arm(o, Vector3(-0.7, 0, 0.35 * side), w)
			torso.rotation.y += (0.45 * wind - 0.75 * strike) * side * w
			torso.rotation.x += (0.28 * strike - 0.1 * wind) * w
		"thrust":
			# Both palms drawn back, then shoved straight out.
			var wind := ease01(t / 0.07)
			var strike := ease01((t - 0.07) / 0.15)
			var x := lerpf(lerpf(-0.3, 0.35, wind), -1.55, strike)
			_arm(arm_l, Vector3(x, 0, lerpf(0.4, 0.1, strike)), w)
			_arm(arm_r, Vector3(x, 0, -lerpf(0.4, 0.1, strike)), w)
			torso.rotation.x += lerpf(-0.12, 0.3, strike) * w
			leg_l.rotation.x -= 0.35 * strike * w
			leg_r.rotation.x += 0.25 * strike * w
		"slam":
			# Both arms hoisted overhead, then driven into the floor in a crouch.
			var up := ease01(t / 0.12)
			var down := ease01((t - 0.14) / 0.12)
			var x := lerpf(lerpf(-0.5, -2.9, up), -0.7, down)
			_arm(arm_l, Vector3(x, 0, 0.2), w)
			_arm(arm_r, Vector3(x, 0, -0.2), w)
			torso.rotation.x += lerpf(-0.25 * up, 0.6, down) * w
			hips.position.y -= 0.2 * down * w
		"spin":
			# A full whirl with the arms flung wide.
			hips.rotation.y += TAU * ease01(t * 1.5) * side
			_arm(arm_l, Vector3(-1.4, 0, 1.3), w)
			_arm(arm_r, Vector3(-1.4, 0, -1.3), w)
			torso.rotation.z += 0.15 * w * side
		"raise":
			# Both arms lifted high, leaning back, hands trembling with power.
			var up := ease01(t * 2.5)
			var shake := sin(time * 38.0) * 0.05 * up
			_arm(arm_l, Vector3(-2.85 + shake, 0, 0.35), w * up)
			_arm(arm_r, Vector3(-2.85 - shake, 0, -0.35), w * up)
			torso.rotation.x -= 0.25 * up * w
			hips.position.y += 0.05 * up * w
			if head != null:
				head.rotation.x -= 0.35 * up * w
		"guard":
			# Forearms crossed in front of the chest, braced in a crouch.
			_arm(arm_l, Vector3(-1.45, 0, -0.65), w)
			_arm(arm_r, Vector3(-1.45, 0, 0.65), w)
			hips.position.y -= 0.12 * w
			torso.rotation.x += 0.18 * w
			leg_l.rotation.x -= 0.25 * w
			leg_r.rotation.x += 0.2 * w
		"bless":
			# One hand reaches up and out to an ally, palm open; the other
			# rests at the chest.
			var reach := ease01(t * 3.0)
			_arm(a, Vector3(-2.1, 0, -0.35 * side), w * reach)
			_arm(o, Vector3(-1.2, 0, -0.5 * side), w)
			torso.rotation.x -= 0.12 * w
			torso.rotation.y -= 0.25 * side * w
			if head != null:
				head.rotation.x -= 0.2 * w
		"aim":
			# Two-handed aim down the line, then the recoil kicks the arms up.
			# The recoil kicks as the shot fires, at the cast.
			var kick := ease01(t / 0.06) * (1.0 - ease01((t - 0.12) / 0.3))
			_arm(a, Vector3(-1.55 - 0.45 * kick, 0, 0.05 * side), w)
			_arm(o, Vector3(-1.45 - 0.4 * kick, 0, 0.4 * side), w)
			torso.rotation.y += 0.2 * side * w
			torso.rotation.x += (0.12 - 0.25 * kick) * w
		"lunge":
			# A deep lunge: front knee bent, back leg long, lead arm driving.
			var go := ease01(t * 3.0)
			leg_l.rotation.x -= 0.75 * go * w
			leg_r.rotation.x += 0.6 * go * w
			hips.position.y -= 0.17 * go * w
			torso.rotation.x += 0.42 * go * w
			_arm(a, Vector3(-1.65, 0, -0.1 * side), w * go)
			_arm(o, Vector3(0.55, 0, 0.25 * side), w * go)
		"leap":
			# Crouch, spring up with the knees tucked, land.
			var crouch := ease01(t / 0.2) * (1.0 - ease01((t - 0.2) / 0.1))
			var air := sin(PI * clampf((t - 0.2) / 0.55, 0.0, 1.0))
			hips.position.y += (0.55 * air - 0.22 * crouch) * w
			leg_l.rotation.x -= 0.6 * air * w
			leg_r.rotation.x -= 0.6 * air * w
			_arm(arm_l, Vector3(-2.4 * air - 0.3, 0, 0.5), w)
			_arm(arm_r, Vector3(-2.4 * air - 0.3, 0, -0.5), w)
		"stomp":
			# One knee lifted high, then stamped down with the arms thrown out.
			var lift := ease01(t / 0.08)
			var stamp := ease01((t - 0.08) / 0.08)
			var leg: Node3D = leg_r if right else leg_l
			leg.rotation.x -= 1.2 * lift * (1.0 - stamp) * w
			leg.position.y += 0.2 * lift * (1.0 - stamp) * w
			hips.position.y -= 0.15 * stamp * w
			torso.rotation.x += 0.3 * stamp * w
			_arm(arm_l, Vector3(-0.6, 0, 1.0 * stamp + 0.3), w)
			_arm(arm_r, Vector3(-0.6, 0, -1.0 * stamp - 0.3), w)
		"sweep":
			# The arm held out flat and swept across the body.
			var sw := ease01(t / 0.4)
			_arm(a, Vector3(-1.5, 0, -0.2 * side), w)
			_arm(o, Vector3(-0.4, 0, 0.5 * side), w)
			torso.rotation.y += lerpf(1.0, -0.9, sw) * side * w
			hips.position.y -= 0.08 * w
		"pull":
			# Reach out, grab, and haul back hard.
			var reach := ease01(t / 0.1)
			var haul := ease01((t - 0.3) / 0.18)
			_arm(a, Vector3(lerpf(-1.75 * reach, 0.45, haul), 0, -0.1 * side), w)
			_arm(o, Vector3(-0.5, 0, 0.4 * side), w)
			torso.rotation.x += lerpf(0.25 * reach, -0.3, haul) * w
			torso.rotation.y += 0.4 * haul * side * w
			leg_l.rotation.x += 0.2 * haul * w
		"summon":
			# Palms pressed down to the floor in a crouch, then drawn up as
			# whatever it builds rises.
			var down := ease01(t / 0.12)
			var rise := ease01((t - 0.15) / 0.25)
			var x := lerpf(lerpf(-0.6, -0.8, down), -2.3, rise)
			_arm(arm_l, Vector3(x, 0, 0.45), w)
			_arm(arm_r, Vector3(x, 0, -0.45), w)
			hips.position.y -= 0.26 * down * (1.0 - rise) * w
			torso.rotation.x += lerpf(0.55 * down, -0.1, rise) * w
		"power":
			# Fists pulled back and down, chest out, shaking as power builds.
			var shake := sin(time * 45.0) * 0.03
			_arm(arm_l, Vector3(0.35, 0, 0.55), w)
			_arm(arm_r, Vector3(0.35, 0, -0.55), w)
			torso.rotation.x += (-0.3 + shake) * w
			torso.rotation.z += shake * w
			hips.position.y -= 0.07 * w
			if head != null:
				head.rotation.x -= 0.25 * w
		"plant":
			# Drops to one knee and plants a hand on the ground.
			var go := ease01(t * 3.0)
			var knee: Node3D = leg_l if right else leg_r
			var foot: Node3D = leg_r if right else leg_l
			knee.rotation.x += 1.0 * go * w
			foot.rotation.x -= 0.9 * go * w
			hips.position.y -= 0.38 * go * w
			torso.rotation.x += 0.5 * go * w
			_arm(a, Vector3(-0.45, 0, -0.1 * side), w * go)
			_arm(o, Vector3(-1.0, 0, 0.3 * side), w * go)
			if head != null:
				head.rotation.x += 0.3 * go * w
		"vanish":
			# Folds in tight, arms wrapped around, and snaps a half turn.
			var fold := ease01(t / 0.2)
			hips.rotation.y += PI * ease01((t - 0.15) / 0.2) * side
			_arm(arm_l, Vector3(-1.2, 0, -0.9), w * fold)
			_arm(arm_r, Vector3(-1.2, 0, 0.9), w * fold)
			hips.position.y -= 0.2 * fold * (1.0 - ease01((t - 0.5) / 0.3)) * w
			torso.rotation.x += 0.35 * fold * w
		"uppercut":
			# Drops low, then drives the fist up past the face.
			var low := ease01(t / 0.08)
			var up := ease01((t - 0.08) / 0.12)
			_arm(a, Vector3(lerpf(0.3 * low, -2.6, up), 0, -0.15 * side), w)
			_arm(o, Vector3(-0.9, 0, 0.3 * side), w)
			hips.position.y += (0.12 * up - 0.2 * low * (1.0 - up)) * w
			torso.rotation.x += lerpf(0.35 * low, -0.3, up) * w
			torso.rotation.y += 0.3 * side * (1.0 - up) * w
		_:
			pass


## Ability moves for bodies without humanoid joints: the whole model bobs,
## leans, spins or squats. Kept small so the body never leaves its spot.
func _body_move(move: String, t: float, w: float) -> void:
	match move:
		"spin":
			rotation.y = TAU * ease01(t * 1.5) * w
		"leap", "raise":
			position.y = 0.5 * sin(PI * clampf(t / 0.7, 0.0, 1.0)) * w
		"slam", "stomp", "plant", "summon":
			scale = Vector3(1.0 + 0.12 * w, 1.0 - 0.18 * w * ease01(t * 3.0), 1.0 + 0.12 * w)
		"lunge", "thrust", "throw", "aim", "pull":
			rotation.x = 0.3 * w * sin(PI * clampf(t / 0.5, 0.0, 1.0))
		_:
			rotation.z = 0.15 * w * sin(t * TAU * 2.0)


## Turns `arm` so the way its hand points (-Y) runs at `target`, a point in
## the arm's parent's space, blended in by `w`. Keeps a hand on a held
## weapon that the pose moves around.
func reach_for(arm: Node3D, target: Vector3, w := 1.0) -> void:
	if arm == null or w <= 0.0:
		return
	var d := target - arm.position
	if d.length() < 0.001:
		return
	var aim := Quaternion(Vector3.DOWN, d.normalized())
	if w < 1.0:
		# Blend along the shortest arc; Euler angles can wrap past PI.
		aim = Quaternion.from_euler(arm.rotation).slerp(aim, w)
	arm.rotation = aim.get_euler()


## The point on a held gun's underside (gun-local y = `y`, z between `z0`
## and `z1`) that sits closest to one straight arm's length from `shoulder`,
## in the gun's parent's space: where a hand on a stiff arm can grab it.
static func grip_on(gun: Node3D, shoulder: Vector3, length: float, y: float, z0: float, z1: float) -> Vector3:
	var best := gun.transform * Vector3(0, y, z0)
	var miss := INF
	for i in 17:
		var p := gun.transform * Vector3(0, y, lerpf(z0, z1, i / 16.0))
		var m := absf((p - shoulder).length() - length)
		if m < miss:
			miss = m
			best = p
	return best


## Blends arm `arm` toward rotation `to` by `w` (0 keeps the model's pose).
func _arm(arm: Node3D, to: Vector3, w: float) -> void:
	if arm != null:
		arm.rotation = arm.rotation.lerp(to, clampf(w, 0.0, 1.0))


# ---------------------------------------------------------- motion style

## Gives this model its own way of moving (see MotionStyle for the fields).
## Call it in _build().
func motion_style(o: Dictionary) -> void:
	motion = MotionStyle.from(o)


## 0..1 weight of this Voyager's idle flourish right now (0 while moving,
## winding up, attacking or casting, and with no style), for a model's own
## prop or arm touch tied to the flourish in _pose().
func flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	return motion.fidget_env(_stun_clock if _stun_blend > 0.0 else time) * idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick) * (1.0 - recall_w)


## 0..1 progress through the current idle flourish (0 with no style).
func flourish_t() -> float:
	return 0.0 if motion == null else motion.fidget_t(_stun_clock if _stun_blend > 0.0 else time)


## Puts every node _motion() moved last frame back where the model script
## left it, unless the script has set it again since.
func _motion_undo() -> void:
	for i in _motion_nodes.size():
		var n := _motion_nodes[i]
		if is_instance_valid(n) and n.transform.is_equal_approx(_motion_written[i]):
			n.transform = _motion_base[i]
	_motion_nodes.clear()


## Plays the motion style over the pose the model script set this frame:
## walk character, idle flourish, the body behind the attack and the cast
## beat. Moves the hips, torso, head and legs of a humanoid() body (never
## the arms, which models pose themselves to hold their props), or
## `motion_body` for any other body.
func _motion() -> void:
	if motion == null:
		return
	var nodes: Array[Node3D] = []
	if hips != null:
		nodes = [hips, torso, leg_l, leg_r]
		if head != null:
			nodes.append(head)
	elif motion_body != null:
		nodes = [motion_body]
	else:
		return
	_motion_nodes = nodes
	_motion_base.resize(nodes.size())
	_motion_written.resize(nodes.size())
	for i in nodes.size():
		_motion_base[i] = nodes[i].transform
	var s := motion
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	# Flourishes only while standing calm: no walking, wind-up, attack or cast.
	var fe := flourish()
	var ft := flourish_t()
	var sc := minf(stride_scale, 1.0)
	# Peaks just after each footfall (the feet land at sin(gait_phase) = +-1).
	var strike := pow(absf(sin(gait_phase - 0.3)), 6.0) * sc
	var roll := sin(gait_phase) * sc
	var kick := attack_kick
	var wind := windup_blend * (1.0 - kick)
	var t := cast_t()
	var e := sin(PI * clampf(t / 0.4, 0.0, 1.0)) * s.cast_amp if cast_pulse > 0.0 else 0.0
	if hips != null:
		_motion_rig(s, fe, ft, sc, strike, roll, wind, kick, t, e)
	else:
		_motion_whole(nodes[0], s, fe, ft, strike, roll, wind, kick, t, e)
	for i in nodes.size():
		_motion_written[i] = nodes[i].transform


func _motion_rig(s: MotionStyle, fe: float, ft: float, sc: float, strike: float, roll: float, wind: float, kick: float, t: float, e: float) -> void:
	# Walk: heel-strike dip, hip roll (the legs kept plumb), waddle, nod, crouch.
	# The hips may only sink a few millimeters while walking (a sculpted knee
	# can't fold fast enough between steps to keep the boot above the floor),
	# so weight and crouch show in the torso: it drops onto each footfall and
	# hunches forward.
	hips.position.y -= minf(WALK_SINK * (s.bounce * strike + s.crouch * move_blend), WALK_SINK)
	torso.rotation.x += s.bounce * 0.07 * strike
	var r := s.hip_roll * 0.1 * roll
	hips.rotation.z += r
	leg_l.rotation.z -= r
	leg_r.rotation.z -= r
	torso.rotation.z += -s.hip_roll * 0.08 * roll + s.tilt * 0.12 * roll
	torso.rotation.x += s.crouch * 0.2 * move_blend
	if head != null:
		head.rotation.x += s.nod * (0.07 * strike + 0.15 * move_blend)
	# Attack: lean in, coil and whip through, recoil.
	torso.rotation.x += s.atk_lean * (0.12 * wind + 0.14 * kick) - s.atk_recoil * 0.12 * kick
	torso.rotation.y += s.atk_twist * (-0.3 * wind + 0.4 * kick)
	hips.position.z -= s.atk_recoil * 0.05 * kick
	# Cast beat.
	match s.cast_accent:
		"dip":
			hips.position.y -= 0.05 * e
			torso.rotation.x += 0.08 * e
		"rise":
			hips.position.y += 0.03 * e
			torso.rotation.x -= 0.1 * e
			if head != null:
				head.rotation.x -= 0.12 * e
		"brace":
			hips.position.y -= 0.04 * e
			leg_l.rotation.z += 0.12 * e
			leg_r.rotation.z -= 0.12 * e
		"hop":
			var hop := sin(PI * clampf(t / 0.3, 0.0, 1.0)) * s.cast_amp
			hips.position.y += 0.07 * hop
			leg_l.rotation.x -= 0.15 * hop
			leg_r.rotation.x -= 0.15 * hop
		"snap":
			var e2 := sin(PI * clampf(t / 0.2, 0.0, 1.0)) * s.cast_amp
			torso.rotation.x += 0.12 * e2
			if head != null:
				head.rotation.x += 0.22 * e2
		"lean":
			torso.rotation.x += 0.18 * e
			hips.position.z += 0.04 * e
		"recoil":
			hips.position.z -= 0.06 * e
			torso.rotation.x -= 0.14 * e
			if head != null:
				head.rotation.x -= 0.1 * e
		"twist":
			torso.rotation.y += 0.32 * sin(TAU * clampf(t / 0.5, 0.0, 1.0)) * s.cast_amp
			hips.rotation.y -= 0.1 * sin(TAU * clampf(t / 0.5, 0.0, 1.0)) * s.cast_amp
		"sway":
			torso.rotation.z += 0.14 * e
			hips.position.x += 0.03 * e
	if fe <= 0.0:
		return
	# Idle flourish. `fa` holds full strength through the middle of it.
	var fa := ease01(fe * 2.0)
	match s.fidget:
		"look":
			if head != null:
				head.rotation.y += 0.55 * sin(TAU * ft) * fa
		"scan":
			torso.rotation.y -= 0.15 * cos(PI * ft) * fa
			if head != null:
				head.rotation.y -= 0.4 * cos(PI * ft) * fa
		"tilt":
			if head != null:
				head.rotation.z += 0.28 * fa
				head.rotation.y += 0.1 * fa
		"nod":
			if head != null:
				head.rotation.x += 0.18 * pow(maxf(0.0, sin(TAU * 2.0 * ft)), 2.0) * fa
		"shift":
			hips.position.x += 0.035 * fa
			hips.rotation.z += 0.06 * fa
			leg_l.rotation.z -= 0.06 * fa
			leg_r.rotation.z -= 0.06 * fa
			leg_r.rotation.x -= 0.08 * fa
			hips.position.y -= 0.015 * fa
			torso.rotation.z -= 0.09 * fa
		"bounce":
			hips.position.y -= 0.035 * pow(sin(TAU * 3.0 * ft), 2.0) * fa
			torso.rotation.x += 0.04 * fa
		"stretch":
			if head != null:
				head.rotation.x += 0.25 * sin(TAU * ft) * fa
				head.rotation.z += 0.25 * cos(TAU * ft) * fa
		"chest":
			torso.rotation.x -= 0.14 * fa
			hips.position.y += 0.01 * fa
			if head != null:
				head.rotation.x -= 0.1 * fa
		"tap":
			var tap := pow(maxf(0.0, sin(TAU * 3.0 * ft)), 2.0) * fa
			leg_l.position.y += 0.045 * tap
			leg_l.rotation.x -= 0.1 * tap
		"rock":
			hips.position.z += 0.03 * sin(TAU * 2.0 * ft) * fa
			torso.rotation.x += 0.06 * sin(TAU * 2.0 * ft) * fa
		"glance":
			torso.rotation.y += 0.4 * fa
			if head != null:
				head.rotation.y += 0.7 * fa
		"hunch":
			torso.rotation.x += 0.25 * fa
			hips.position.y -= 0.03 * fa
			if head != null:
				head.rotation.x -= 0.2 * fa
		"sigh":
			var up := sin(PI * ease01(ft / 0.6))
			var down := sin(PI * ease01((ft - 0.55) / 0.45))
			torso.rotation.x += (-0.1 * up + 0.08 * down) * fa
			hips.position.y += (0.012 * up - 0.02 * down) * fa
			if head != null:
				head.rotation.x += 0.12 * down * fa
		"twitch":
			if head != null:
				# Quick glances with a short pause at either side.
				var glance := sin(TAU * 4.0 * ft)
				head.rotation.y += 0.15 * glance * (1.35 - 0.35 * glance * glance) * fa
				head.rotation.x += 0.08 * sin(TAU * 3.0 * ft + 1.0) * fa
		"settle":
			hips.position.y -= 0.06 * fa
			torso.rotation.x += 0.12 * fa
			leg_l.rotation.z += 0.06 * fa
			leg_r.rotation.z -= 0.06 * fa
		"sway":
			hips.position.x += 0.035 * sin(TAU * ft) * fa
			torso.rotation.z -= 0.06 * sin(TAU * ft) * fa
			if head != null:
				head.rotation.z += 0.05 * sin(TAU * ft) * fa


## The motion style on a body without humanoid joints: `n` bobs, leans,
## rolls and twists for the walk, attack and cast, and plays the flourish.
func _motion_whole(n: Node3D, s: MotionStyle, fe: float, ft: float, strike: float, roll: float, wind: float, kick: float, t: float, e: float) -> void:
	var still := idle_weight()
	n.position.y += 0.012 * s.breath * sin(time * s.breath_rate) * still
	n.rotation.z += 0.02 * s.sway * sin(time * s.sway_rate) * still
	n.position.y -= s.bounce * 0.04 * strike
	n.rotation.z += (s.hip_roll + s.tilt) * 0.08 * roll
	n.rotation.y += (s.swagger - 1.0) * 0.08 * gait_wave()
	n.rotation.x += s.crouch * 0.12 * move_blend + s.nod * 0.05 * strike
	n.rotation.x += s.atk_lean * (0.1 * wind + 0.12 * kick) - s.atk_recoil * 0.12 * kick
	n.rotation.y += s.atk_twist * (-0.25 * wind + 0.35 * kick)
	n.position.z -= s.atk_recoil * 0.05 * kick
	match s.cast_accent:
		"dip":
			n.position.y -= 0.06 * e
		"rise":
			n.position.y += 0.08 * e
		"brace":
			n.scale *= Vector3(1.0 + 0.06 * e, 1.0 - 0.08 * e, 1.0 + 0.06 * e)
		"hop":
			n.position.y += 0.1 * sin(PI * clampf(t / 0.3, 0.0, 1.0)) * s.cast_amp
		"snap":
			n.rotation.x += 0.2 * sin(PI * clampf(t / 0.2, 0.0, 1.0)) * s.cast_amp
		"lean":
			n.rotation.x += 0.15 * e
		"recoil":
			n.rotation.x -= 0.15 * e
			n.position.z -= 0.05 * e
		"twist":
			n.rotation.y += 0.4 * sin(TAU * clampf(t / 0.5, 0.0, 1.0)) * s.cast_amp
		"sway":
			n.rotation.z += 0.15 * e
	if fe > 0.0:
		_motion_body_fidget(n, s.fidget, ease01(fe * 2.0), ft)


## A whole-body flourish (MotionStyle.BODY_FIDGETS) on node `n`.
func _motion_body_fidget(n: Node3D, f: String, fa: float, ft: float) -> void:
	match f:
		"bob":
			n.position.y += 0.06 * pow(sin(TAU * ft), 2.0) * fa
		"spin":
			n.rotation.y += 0.9 * sin(TAU * ft) * fa
		"tilt":
			n.rotation.z += 0.2 * fa
		"wobble":
			n.rotation.z += 0.12 * sin(TAU * 3.0 * ft) * fa
			n.rotation.x += 0.08 * cos(TAU * 3.0 * ft) * fa
		"dip":
			n.position.y -= 0.08 * fa
			n.rotation.x += 0.12 * fa
		"scan":
			n.rotation.y -= 0.6 * cos(PI * ft) * fa
		"rock":
			n.rotation.x += 0.12 * sin(TAU * 2.0 * ft) * fa
		"pulse":
			n.scale *= 1.0 + 0.08 * sin(TAU * 3.0 * ft) * fa


# ------------------------------------------------------------------ death

## Poses the fall at progress `d` (0..1) over whatever _pose set this frame.
## The model pivots on its feet (its origin), so falls land on the floor.
## Override for a Voyager whose body falls in its own way.
func _death_pose(d: float) -> void:
	var a := ease01(d / 0.4)            # knees give, body sags
	var b := ease01((d - 0.25) / 0.45)  # the fall
	var c := ease01((d - 0.8) / 0.2)    # settles and sinks a little
	position.y = -0.05 * c
	if death_style == "topple":
		# Stiff bodies tip over whole, forward (death_side 1) or back (-1),
		# with a little bounce as they land.
		var land := sin(PI * clampf((d - 0.7) / 0.2, 0.0, 1.0)) * 0.06
		scale = Vector3(1.0, 1.0 - 0.08 * a, 1.0)
		rotation.x = (1.45 * b - land) * death_side
		return
	if hips == null or death_style == "power_down":
		# Systems fail: the body sags, tips over and settles.
		scale = Vector3(1.0, 1.0 - 0.25 * a, 1.0)
		rotation.x = 0.35 * b
		rotation.z = 0.25 * b * death_side
		position.y = -0.25 * b - 0.1 * c
		return
	match death_style:
		"forward":
			# Unfold as the chest comes down. With the root face down, a
			# forward-reaching limb would otherwise point through the floor.
			var depth := float(_hum.get("torso_d", 0.28))
			var tuck := a * (1.0 - b)
			hips.position.y -= 0.3 * tuck
			leg_l.rotation.x = -0.9 * tuck - 0.04 * b
			leg_r.rotation.x = -0.9 * tuck - 0.04 * b
			torso.rotation.x = 0.5 * tuck
			_arm(arm_l, Vector3(-0.1, 0, 1.02), b)
			_arm(arm_r, Vector3(-0.1, 0, -1.02), b)
			rotation.x = PI * 0.5 * b
			position.y = (maxf(0.14, depth * 0.5) + 0.025 * (1.0 - c)) * b
		"side":
			hips.position.y -= 0.25 * a
			hips.rotation.y = 0.6 * a * (1.0 - b) * death_side
			leg_l.rotation.x = -0.4 * a
			leg_r.rotation.x = 0.3 * a
			# Bring the lower arm around in front instead of under the body.
			_arm(arm_l, Vector3(-1.1, 0, -0.38), b)
			_arm(arm_r, Vector3(-1.1, 0, 0.38), b)
			rotation.z = PI * 0.5 * b * death_side
			position.y = float(_hum.get("torso_w", 0.46)) * 0.56 * b
		"kneel":
			# Drops to both knees, sways, then slumps forward.
			hips.position.y -= hip_height * 0.45 * a
			var slump := ease01((d - 0.5) / 0.4)
			rotation.x = kneel_pitch * slump
			# A deep slump leaves the folded legs in place as the shoulders roll
			# forward, so the shins don't go through the floor.
			var deep := clampf((kneel_pitch - 0.36) / 0.74, 0.0, 1.0)
			leg_l.rotation.x = -1.35 * a - rotation.x * deep
			leg_r.rotation.x = -1.35 * a - rotation.x * deep
			torso.rotation.x = 0.35 * a + 0.4 * b - 0.19 * slump * deep
			torso.rotation.z = sin(d * 9.0) * 0.08 * (1.0 - b)
			_arm(arm_l, Vector3(0.1, 0, 0.15), a)
			_arm(arm_r, Vector3(0.1, 0, -0.15), a)
			if head != null:
				head.rotation.x = 0.5 * a
			position.y = lerpf(0.065, 0.085, deep) * slump
		"crumple":
			# The legs fold and the body drops straight down in a heap.
			hips.position.y -= hip_height * 0.7 * a
			leg_l.rotation = Vector3(-1.2 * a, 0, 0.5 * a)
			leg_r.rotation = Vector3(-1.2 * a, 0, -0.5 * a)
			torso.rotation.x = 0.8 * b
			torso.rotation.z = 0.3 * b * death_side
			_arm(arm_l, Vector3(0.2, 0, 0.6), b)
			_arm(arm_r, Vector3(0.2, 0, -0.6), b)
			if head != null:
				head.rotation.x = 0.6 * b
		"spin":
			# Spun round by the killing blow, then falls sideways.
			hips.position.y -= 0.2 * a
			rotation.y = PI * 0.75 * a * death_side
			_arm(arm_l, Vector3(-0.8, 0, 1.4), a)
			_arm(arm_r, Vector3(-0.8, 0, -1.4), a)
			# Let the outstretched arms fold in before the side hits.
			_arm(arm_l, Vector3(-0.92, 0, -0.36), b)
			_arm(arm_r, Vector3(-0.92, 0, 0.36), b)
			rotation.z = PI * 0.5 * b * death_side
			position.y = float(_hum.get("torso_w", 0.46)) * 0.56 * b
		_:
			# "back": knees buckle, arms fly out, falls flat on the back.
			hips.position.y -= 0.25 * a
			leg_l.rotation.x = -0.5 * a
			leg_r.rotation.x = -0.35 * a
			torso.rotation.x = -0.4 * b
			_arm(arm_l, Vector3(-2.2, 0, 1.0), b)
			_arm(arm_r, Vector3(-2.2, 0, -1.0), b)
			if head != null:
				head.rotation.x = -0.4 * b
			rotation.x = -1.4 * b


## A Voyager's own flourish while it dies (sparks out, cracks, drops a part).
func _death_extra(_d: float) -> void:
	pass


## Every glowing material on the model (emission on), once each.
static func _glow_materials(n: Node) -> Array:
	var out := []
	for c in n.get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			var m: StandardMaterial3D = c.material_override
			if m.emission_enabled and not out.has(m):
				out.append(m)
		for m2 in _glow_materials(c):
			if not out.has(m2):
				out.append(m2)
	return out


## Sets every glowing material to `k` times its energy when death began.
func _fade_glow(k: float) -> void:
	for m in _death_glow.keys():
		if is_instance_valid(m):
			m.emission_energy_multiplier = _death_glow[m] * k
