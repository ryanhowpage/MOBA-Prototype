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
## Where the last cast was aimed, in radians from where the body faces (left is
## positive), for a pose that has a side.
var cast_yaw := 0.0
## What a kit showed last besides its casts (VoyagerKit.moment: "shove",
## "recall"...), and the seconds since then. The same on every client.
var act := ""
var act_t := INF
## What a kit holds the body in right now ("door", "prone"; VoyagerKit.held_pose
## and KitZone.pose_of): its name, which stays while hold_w fades from 1 back to
## 0, and the seconds since it began.
var hold := ""
var hold_w := 0.0
var hold_t := 0.0
var _kit_holds := false
## Its entrance in Voyager select (VoyagerHero.enter): the pose it strikes once
## it has stepped in. `entrance_t` counts the seconds since it began striking
## it, and `entrance_w` eases to 1 and, before ENTRANCE_TIME is up, back to 0.
## A model with a pose of its own sets `acts_entrance` in _build() and poses in
## _entrance_pose(); everyone else strikes the pose of
## its ultimate, or of the ability in ENTRANCE_KEYS where that one would leave
## the picture or change its form.
var acts_entrance := false
const ENTRANCE_KEYS := {"corvid": "W", "drogue": "W", "lumen": "E", "parsec": "Q", "summit": "W", "truss": "W", "zerus": "W"}
var entrance_t := INF
var entrance_w := 0.0
const ENTRANCE_TIME := 1.6
const ENTRANCE_IN := 0.2
const ENTRANCE_OUT := 0.35
## The Voyager's own kit (abilities/kits/<id>_kit.gd) or null, for poses that
## follow a number it shows to everyone.
var kit: RefCounted = null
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

## How long (seconds) the current cast pose plays: set by on_cast() from the
## key and kind. Ultimates play longer so they read bigger than Q/W/E, and
## held abilities (laser, long jump) keep their pose while they last.
var cast_len := CAST_LEN
const CAST_LEN := 0.45
const ULT_CAST_LEN := 0.75
## (Quasar's beam is posed by its model for the whole channel, so it isn't
## listed: its cast pose is the 0.75 s ultimate wind-up.)
const HELD_CAST_LEN := {"laser": 1.2, "long_jump": 1.5}
## Keys this model poses itself in _pose() (cast_key == "Q" ...). Listed so
## tests know every key is covered.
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
## The flinch or stagger of a hit (HitReact), made by watch_hits(); null in
## menus and for anyone never fed.
var hits: HitReact
## The weight of its movement (MoveWeight), made by watch_walk(); null in
## menus and for anyone never fed.
var weight: MoveWeight
## What hangs loose on this body and swings with it (LooseParts), or null.
var loose: LooseParts
## The real time of this frame when paced() slowed it down, or -1.
var _real_delta := -1.0
## Where "ahead" is for a gun in hand, in radians from the model's front: not 0
## only while the upper body aims past the running legs.
var ahead := 0.0
## The turn MoveWeight left on the model itself, and what was there before.
var _lag_written := 0.0
var _lag_base := 0.0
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
const DeathFloor := preload("res://entities/models/death_floor_data.gd")
var _floor_curve: Array = []
var _land_on_pack := false
const PACK_FALL := ["salvor", "klaxon", "drogue", "astronaut", "vesper"]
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
## The sculpted mesh (art/voyager_meshes/<id>.res, built in Blender) that
## replaces every part, if this Voyager has one; null otherwise.
var sculpted: SculptedBody
## Dressed for a menu's close view (VoyagerFinish.close_up).
var close_view := false
## The see-through copies of a Voyager that leaves after-images, or null.
var after_images: AfterImages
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
	m._setup_attack(data)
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
	if sculpted == null:
		for mi in find_children("*", "MeshInstance3D", true, false):
			ArtDirection.add_lods(mi.mesh)
	if skin_id != "":
		VoyagerSkins.wear(self, skin_id)
	VoyagerFinish.wear(self)
	after_images = AfterImages.attach(self)
	gun_shots = GunShots.attach(self, voyager_id)
	gun_aim = GunAim.attach(self, voyager_id)
	fx = ModelFx.attach(self, voyager_id)
	props = SkinProps.add(self)
	loose = LooseParts.attach(self)


## Shows form `f` of a skin that has several (SkinKit.forms): another body on
## the same joints, so whatever it is doing carries on.
func set_form(f: int) -> void:
	var kit := SkinKit.of(skin_id)
	if kit == null or sculpted == null:
		return
	f = clampi(f, 1, kit.forms)
	if f == form or not SculptedBody.has_mesh(VoyagerSkins.mesh_of(voyager_id, skin_id, f)):
		return
	if loose != null:
		loose.undo()
	if gun_aim != null:
		gun_aim.undo()
	var old := sculpted
	var now := SculptedBody.attach(self, VoyagerSkins.mesh_of(voyager_id, skin_id, f), old)
	if now == null:
		return
	form = f
	sculpted = now
	# The copies hang on the old skeleton and go with it.
	after_images = null
	old.skeleton.free()
	if fx != null:
		fx.free()
	if gun_shots != null:
		gun_shots.leave()
	gun_shots = GunShots.attach(self, voyager_id)
	gun_aim = GunAim.attach(self, voyager_id)
	fx = ModelFx.attach(self, voyager_id)
	VoyagerSkins.wear(self, skin_id, false)
	VoyagerFinish.wear(self)
	if close_view:
		VoyagerFinish.close_up(self)
	after_images = AfterImages.attach(self)
	if old.merged != null:
		MergedBody.wear(self)
	var swung := loose
	loose = LooseParts.attach(self)
	if loose != null:
		loose.take_after(swung)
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


func _setup_attack(data: ChampionData) -> void:
	if data.attack_style() == "Melee":
		melee_windup = data.windup_fraction / maxf(data.attack_speed, 0.01)


# Alternating models read the upcoming variant during the synthetic contact
# pose. Only a real attack event advances their committed sequence.
var _preview_hit := false


## Seconds from the rising edge to contact. Puppets only send a winding
## flag, so latch their period once. Local champions supply the real clock.
var melee_windup := 0.0
var melee_left := -1.0
var _swing_left := 0.0
var _swing_weight := 0.0
var _contact_hold := 0.0
var _swing_released := false
var _swing_returning := false
var _swing_joints: Array[Node3D] = []
var _swing_from: Array[Transform3D] = []
var _swing_posed: Array[Transform3D] = []


## Take one snapshot of the drawn pose. Interpolate joints, not attack_kick:
## many skins use intermediate kick values for the *return* trip.
func _capture_swing() -> void:
	_swing_joints.assign(find_children("*", "Node3D", true, false))
	_swing_from.resize(_swing_joints.size())
	_swing_posed.resize(_swing_joints.size())
	for i in _swing_joints.size():
		_swing_from[i] = _swing_joints[i].transform


func _advance_swing(delta: float, winding: bool) -> void:
	if not _swing_joints.is_empty():
		# Restore the unblended pose before _motion_undo and the next _pose.
		for i in _swing_joints.size():
			if is_instance_valid(_swing_joints[i]):
				var shown := _swing_joints[i].transform
				if not shown.is_equal_approx(_swing_posed[i]):
					_swing_joints[i].transform = _swing_posed[i]
				if not winding and not _swing_released and not _swing_returning:
					_swing_from[i] = shown
	if dying or melee_windup <= 0.0:
		_contact_hold = 0.0
		_swing_released = false
		_swing_returning = false
		_swing_weight = 0.0
		_swing_joints.clear()
		return
	var span := minf(0.1, melee_windup * 0.5)
	if winding and not winding_up:
		_swing_released = false
		_contact_hold = 0.0
		_swing_left = melee_windup
		_swing_returning = false
		_swing_weight = 0.0
		_swing_joints.clear()
	elif winding and not _swing_released:
		_swing_left -= delta
	if _swing_released:
		# An early event finishes the same stroke. Ignore stale winding
		# snapshots until the flag falls, even during follow-through.
		if _swing_weight < 1.0:
			_swing_weight = minf(1.0, _swing_weight + delta / span)
		elif not winding:
			_swing_released = false
			_swing_weight = 0.0
	elif winding:
		if melee_left >= 0.0:
			_swing_left = melee_left
		_swing_weight = clampf(1.0 - _swing_left / span, 0.0, 1.0)
		# A puppet's snapshot can clear the flag before its attack event.
		if melee_left < 0.0 and _swing_weight >= 0.7:
			_contact_hold = 0.05
	elif _swing_weight > 0.0:
		_contact_hold = maxf(0.0, _contact_hold - delta)
		if _contact_hold > 0.0:
			return
		if not _swing_returning:
			_swing_returning = true
			_swing_weight = 0.0
		_swing_weight = move_toward(_swing_weight, 1.0, delta / 0.14)
		if _swing_weight == 1.0:
			_swing_weight = 0.0
	if _swing_weight <= 0.0 or _swing_weight >= 1.0:
		_swing_joints.clear()
	elif _swing_joints.is_empty():
		_capture_swing()


func _blend_swing() -> void:
	# The weapon gains reach as the arm extends. Ease the rotation out
	# slightly so the tip does not cover most of its arc in the last frame.
	var weight := _swing_weight
	if not _swing_returning:
		weight += 0.4 * weight * (1.0 - weight)
	for i in _swing_joints.size():
		var joint := _swing_joints[i]
		if not is_instance_valid(joint):
			continue
		var pose := joint.transform
		_swing_posed[i] = pose
		if pose.is_equal_approx(_swing_from[i]):
			continue
		if pose.basis.determinant() > 0.0 and _swing_from[i].basis.determinant() > 0.0:
			joint.transform = _swing_from[i].interpolate_with(pose, weight)


## Called by the champion every frame with its current state.
func update_state(delta: float, speed: float, _max_speed: float, is_winding: bool, is_stunned: bool) -> void:
	var real := _real_delta if _real_delta >= 0.0 else delta
	_real_delta = -1.0
	if hold == "collapsed" and _kit_holds and hold_w == 1.0 and not dying and not _collapse_base.is_empty():
		# Down in Mass Reboot: keep the exact pose, props and loose parts
		# included, until it lets go.
		act_t += delta
		hold_t += delta
		cast_pulse = 0.0
		attack_kick = 0.0
		windup_blend = 0.0
		return
	var previous_hold := hold_w
	time += delta
	if loose != null:
		loose.undo()
	if dying and not _death_restore.is_empty():
		_undo_death_blend()
	if not _collapse_base.is_empty():
		_undo_collapse()
	if gun_aim != null:
		gun_aim.undo()
	if sculpted != null:
		sculpted.unbend()
	if melee_windup > 0.0 or _swing_weight > 0.0 or _swing_released:
		_advance_swing(delta, is_winding)
	_motion_undo()
	_drop_lag()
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
	is_winding = winding_up and not _swing_released
	windup_blend = move_toward(windup_blend, 1.0 if is_winding else 0.0, delta * (8.0 if is_winding else 5.0))
	if not _swing_released or _swing_weight >= 1.0:
		attack_kick = move_toward(attack_kick, 0.0, delta * (motion.atk_follow if motion != null else 4.0))
	cast_pulse = move_toward(cast_pulse, 0.0, delta / cast_len)
	act_t += delta
	hold_t += delta
	hold_w = move_toward(hold_w, 1.0 if _kit_holds else 0.0, delta * 8.0)
	stunned = is_stunned and not dying
	if dying:
		cast_pulse = 0.0
		attack_kick = 0.0
		windup_blend = 0.0
	if hold == "collapsed" and not dying:
		# Reboot gets a slower descent and a 0.4 s rise.
		hold_w = move_toward(previous_hold, hold_w, delta * 2.5)
	var kick := attack_kick
	_preview_hit = (is_winding and _swing_weight > 0.0) or _contact_hold > 0.0
	if _preview_hit:
		attack_kick = 1.0
	_pose(delta)
	if stunned and hips != null and head != null:
		head.rotation.x += 0.24
		torso.rotation.x += 0.08
	if acts_recall:
		recall_w = 0.0 if dying else move_toward(recall_w, 1.0 if recalling else 0.0, delta * 4.0)
		_recall_pose(ease01(recall_w))
	if entrance_t < INF:
		_advance_entrance(delta)
	if not dying:
		_motion()
		if weight != null:
			_wear_lag()
	attack_kick = kick
	if not _swing_joints.is_empty():
		_blend_swing()
	if gun_aim != null:
		gun_aim.apply(delta)
	if dying:
		death_t = minf(1.0, death_t + delta / DEATH_TIME)
		_death_pose(death_t)
		_fade_glow(1.0 - 0.85 * ease01(death_t / 0.8))
		_death_extra(death_t)
		position.y += _floor_lift(death_t)
	if time > 0.0 and not dying and hold == "collapsed" and hold_w > 0.0:
		_collapse_pose(hold_w)
	fit_robe()
	if dying and not _death_from.is_empty():
		_blend_death()
	if loose != null:
		loose.swing(real)
	if sculpted != null:
		sculpted.sync()
	if after_images != null:
		after_images.sync()
	if gun_shots != null:
		gun_shots.update(delta, winding_up)
	if fx != null:
		fx.update(delta)


## Seconds the body still holds still (UltImpact), and the time it then makes up.
var _freeze_left := 0.0
var _freeze_owed := 0.0
## How much faster than usual a body moves while it makes up held time.
const FREEZE_CATCH_UP := 0.6


## Holds the body in its pose for `seconds`. Only the picture: the unit goes on.
func freeze(seconds: float) -> void:
	_freeze_left = seconds


## `delta` for update_state(): less while the body holds, then a little more
## until it has caught up. `act` ends a hold at once (an attack, a dash).
func paced(delta: float, act := false) -> float:
	_real_delta = delta
	if _freeze_left <= 0.0 and _freeze_owed <= 0.0:
		return delta
	if act:
		_freeze_left = 0.0
		_freeze_owed = 0.0
		return delta
	var still := minf(delta, _freeze_left)
	_freeze_left -= still
	_freeze_owed += still
	var back := minf(_freeze_owed, (delta - still) * FREEZE_CATCH_UP)
	_freeze_owed -= back
	return delta - still + back


## Mass Reboot is reversible. Save only the pivots it touches, after
## normal animation, so an interrupted rescue can also lead into real death.
var _collapse_base: Dictionary = {}


func _undo_collapse() -> void:
	for n in _collapse_base:
		if is_instance_valid(n):
			n.transform = _collapse_base[n]
	_collapse_base.clear()


func _collapse_pose(weight: float) -> void:
	var drop := ease01(weight / 0.82)
	var fold := ease01((weight - 0.18) / 0.82)
	if hips == null or torso == null or leg_l == null or leg_r == null:
		# An unjointed hull settles on its belly and noses down.
		var body := motion_body if motion_body != null else self
		_collapse_base[body] = body.transform
		body.position.y -= clampf(body.position.y - 0.54, 0.12, 0.75) * drop
		body.rotation.x += 0.48 * fold
		body.rotation.z -= 0.32 * fold
		return
	_collapse_base[hips] = hips.transform
	_collapse_base[torso] = torso.transform
	_collapse_base[leg_l] = leg_l.transform
	_collapse_base[leg_r] = leg_r.transform
	# Let the knees go first. The shoulders carry both arms and any
	# attached equipment together, with the chin following last.
	hips.position = hips.position.lerp(Vector3(0, hip_height * 0.4, 0), drop)
	var bend := sqrt(drop)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-1.22, 0, 0.36), bend)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-1.19, 0, -0.45), bend)
	torso.rotation = torso.rotation.lerp(Vector3(0.94, -0.12, 0.21), fold)
	if head != null:
		_collapse_base[head] = head.transform
		head.rotation = head.rotation.lerp(Vector3(0.48, 0, -0.13), ease01((weight - 0.4) / 0.6))


## Lets the body react to what hits `u`, the unit that wears this model.
## Called every frame before update_state().
func watch_hits(u: Unit, delta: float) -> void:
	if hits == null:
		hits = HitReact.new()
	hits.watch(u, self, delta)


## Gives the body weight while `u`, the unit that wears this model, moves.
## `walking` is false while anything but its own legs moves or holds it. Called
## every frame before update_state().
func watch_walk(u: Unit, delta: float, walking: bool) -> void:
	if weight == null:
		weight = MoveWeight.new()
	weight.watch(u, self, delta, walking)


## How much of a stun the body shows, 0..1.
func stun_blend() -> float:
	return _stun_blend


## Turns the model by what the body still trails the unit's facing, on top of
## any turn its own script gave it.
func _wear_lag() -> void:
	ahead = weight.gun
	if weight.lag != 0.0:
		_lag_base = rotation.y
		rotation.y += weight.lag
		_lag_written = rotation.y


func _drop_lag() -> void:
	if _lag_written != 0.0:
		if is_equal_approx(rotation.y, _lag_written):
			rotation.y = _lag_base
		_lag_written = 0.0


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


## Strikes its entrance pose (see `entrance_t`).
func on_entrance() -> void:
	if dying:
		return
	if acts_entrance:
		cast_pulse = 0.0
		attack_kick = 0.0
		entrance_t = 0.0
		entrance_w = 0.0
	else:
		cast_key = ENTRANCE_KEYS.get(voyager_id, "R")
		on_cast("")


func _advance_entrance(delta: float) -> void:
	entrance_t += delta
	entrance_w = 0.0 if dying else ease01(entrance_t / ENTRANCE_IN) * ease01((ENTRANCE_TIME - entrance_t) / ENTRANCE_OUT)
	_entrance_pose(entrance_w)
	# The last call was at 0, which puts everything back.
	if dying or entrance_t >= ENTRANCE_TIME:
		entrance_t = INF


func reset_gait() -> void:
	if sculpted != null:
		sculpted.unbend()
	gait_speed = 0.0
	move_blend = 0.0
	stride_scale = 0.0


## The auto-attack just released (the shot left or the hit landed).
func on_attack() -> void:
	_preview_hit = false
	if melee_windup > 0.0 and (winding_up or _contact_hold > 0.0):
		_contact_hold = 0.0
		_swing_released = true
	attack_kick = 1.0
	if weight != null:
		weight.attacked()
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
	_freeze_left = 0.0
	_freeze_owed = 0.0
	if gun_shots != null:
		gun_shots.cast(cast_key)


## The cast of `a` went from `from` to `point`: the upper body aims there while
## the legs run on.
func aim_cast(a: AbilityData, from: Vector3, point: Vector3) -> void:
	var way := Vector2(point.x - from.x, point.z - from.z)
	if weight != null and not dying and way.length() > 0.05 and MoveWeight.aims(voyager_id, a):
		weight.cast_to(atan2(way.x, way.y))


## The kit showed something of its own (see `act`).
func on_act(what: String) -> void:
	if not dying:
		act = what
		act_t = 0.0


## Called every frame before update_state with what the kit holds the body in, or
## "" for nothing.
func set_hold(what: String) -> void:
	_kit_holds = what != "" and not dying
	if _kit_holds and what != hold and hold_w > 0.0:
		# Out of the old pose first: a new name at full weight would snap.
		_kit_holds = false
	if _kit_holds and (what != hold or hold_w <= 0.0):
		hold = what
		hold_t = 0.0


const DEATH_BLEND_SECONDS := 0.21
# Untyped keys: a part that is freed in mid blend may still be in here, and
# a typed dictionary stops the whole loop at a freed key.
var _death_from = {}
var _death_offset = {}
var _death_restore = {}


# Save local joints, before reset_gait and the action resets. Kept props
# get their elbow bend again in sync(), so start with the unbent pose.
func _capture_death_pose() -> void:
	if stride_scale <= 0.0 and windup_blend <= 0.0 and attack_kick <= 0.0 and cast_pulse <= 0.0 and _collapse_base.is_empty() and (hits == null or not hits.active()):
		return
	if loose != null:
		loose.undo()
	if sculpted != null:
		sculpted.unbend()
	for n: Node3D in find_children("*", "Node3D", true, false):
		if n.get_class() == "Node3D" or n is MeshInstance3D:
			_death_from[n] = n.transform


# Undo before aim and additive poses read last frame's transforms.
func _undo_death_blend() -> void:
	if sculpted != null:
		sculpted.unbend()
	for n in _death_restore:
		if is_instance_valid(n):
			n.transform = _death_restore[n]
	_death_restore.clear()


func _blend_death() -> void:
	var t := death_t * DEATH_TIME / DEATH_BLEND_SECONDS
	if t >= 1.0:
		_death_from.clear()
		_death_offset.clear()
		return
	for n in _death_from:
		if not is_instance_valid(n):
			continue
		var a: Transform3D = _death_from[n]
		var b: Transform3D = n.transform
		if a.is_equal_approx(b) and not _death_offset.has(n):
			continue
		_death_restore[n] = b
		# Scale is also a visibility switch. Keep the destination scale
		# and avoid extracting a rotation from a collapsed joint.
		if absf(a.basis.determinant()) > 0.000001 and absf(b.basis.determinant()) > 0.000001:
			# Fade a fixed correction. Recomputing the shortest arc each
			# frame flips spinning parts (Astronaut's spool) at half a turn.
			var target := b.basis.orthonormalized().get_rotation_quaternion()
			if not _death_offset.has(n):
				var live := a.basis.orthonormalized().get_rotation_quaternion()
				_death_offset[n] = target.inverse() * live
			var offset: Quaternion = _death_offset[n]
			var correction := offset.slerp(Quaternion.IDENTITY, t)
			b.basis = Basis(target * correction) * Basis.from_scale(b.basis.get_scale())
		b.origin = a.origin.lerp(b.origin, t)
		n.transform = b


## The champion died: play the death animation from the start.
func on_death() -> void:
	if dying:
		return
	_capture_death_pose()
	_undo_collapse()
	if hits != null:
		hits.clear()
	_drop_lag()
	ahead = 0.0
	if weight != null:
		weight.clear()
	dying = true
	act = ""
	act_t = INF
	_kit_holds = false
	hold_w = 0.0

	var look := VoyagerSkins.mesh_of(voyager_id, skin_id, form)
	_floor_curve = DeathFloor.MM.get(look, DeathFloor.EMPTY)
	_land_on_pack = voyager_id in PACK_FALL and VoyagerSkins.entry(voyager_id, skin_id).get("tier", 0) < 3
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
	if loose != null:
		# Standing up at once is no push.
		loose.undo()
		loose.clear()
	_undo_death_blend()
	_death_from.clear()
	_death_offset.clear()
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
	if hits != null:
		hits.clear()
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


## For a model with `acts_entrance`: poses the entrance over what _pose() set
## this frame, `w` (0..1) of the way from there. `entrance_t` has the seconds
## for anything that moves. At `w` 0 everything must be where it was.
func _entrance_pose(_w: float) -> void:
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
	return motion.fidget_env(_stun_clock if _stun_blend > 0.0 else time) * idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick) * (1.0 - recall_w) * (1.0 - entrance_w)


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
	var heavy := weight != null and weight.active()
	if heavy:
		MoveWeightPose.walk(self, weight)
	if hips != null:
		_motion_rig(s, fe, ft, strike, roll, wind, kick, t, e)
	else:
		_motion_whole(nodes[0], s, fe, ft, strike, roll, wind, kick, t, e)
	if heavy:
		MoveWeightPose.play(self, weight)
	if hits != null and hits.active():
		hits.pose(self)
	for i in nodes.size():
		_motion_written[i] = nodes[i].transform


func _motion_rig(s: MotionStyle, fe: float, ft: float, strike: float, roll: float, wind: float, kick: float, t: float, e: float) -> void:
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

## Millimetres measured on the posed mesh offline. The root starts at its
## authored height every frame in _death_pose, so seeking never accumulates lift.
func _floor_lift(d: float) -> float:
	if _floor_curve.is_empty():
		return 0.0
	var f := d * (_floor_curve.size() - 1)
	var i := mini(int(f), _floor_curve.size() - 2)
	return lerpf(_floor_curve[i], _floor_curve[i + 1], f - i) * 0.001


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
			# Packs, horns and the open parachute hold these shoulders up.
			# Roll onto the load with the heels trailing down, not skyward.
			if _land_on_pack:
				leg_l.rotation.x += 0.86 * b
				leg_r.rotation.x += 0.81 * b
				torso.rotation.x = 0.17 * b
				head.rotation.x = 0.22 * b
				rotation.x = -1.31 * b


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
