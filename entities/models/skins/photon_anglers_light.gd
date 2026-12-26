extends "res://entities/models/photon.gd"
## Angler's Light, a skin for Photon: a drowned lighthouse keeper in a yellow
## slicker, with an anglerfish's lure over her sou'wester. Her two mirrors
## (_mirrors) are scallop shells.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The sou'wester with its coral, at its band.
## The lure is a chain: the stalk's lower half at the crown of the hat, its
## upper half from the bend, and the lamp hung from the tip. rotation.x swings
## each forward (positive) and back, rotation.z to the side.
var _lure: Node3D
var _lure_tip: Node3D
var _lamp: Node3D
## The slicker below the belt: front and back halves, hung at the waist.
## rotation.x swings one. The lower part also follows the legs.
var _skirt_f: Node3D
var _skirt_b: Node3D
## Weed trailing out from under it: right, middle (behind), left.
var _weed: Array[Node3D] = []


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.07, 0), head)
	_lure = pivot(Vector3(0, 0.28, -0.04), head)
	_lure_tip = pivot(Vector3(0, 0.40, 0.10), _lure)
	_lamp = pivot(Vector3(0, -0.02, 0.38), _lure_tip)
	_skirt_f = pivot(Vector3(0, 0.12, 0.10), hips)
	_skirt_b = pivot(Vector3(0, 0.12, -0.10), hips)
	_weed.append(pivot(Vector3(-0.22, -0.28, 0.02), hips))
	_weed.append(pivot(Vector3(0.05, -0.28, -0.20), hips))
	_weed.append(pivot(Vector3(0.22, -0.28, 0.02), hips))
	death_style = "crumple"
	acts_recall = true
	stride = 0.46
	foot_lift = 0.094
	motion_style({
		"breath_rate": 1.52, "breath": 0.9, "sway_rate": 1.06, "sway": 0.78,
		"fidget": "sigh", "fidget_every": 7.6, "fidget_len": 2.0,
		"bounce": 1.12, "hip_roll": 0.72, "swagger": 0.64, "nod": 0.35, "crouch": 0.28,
		"atk_lean": 0.1, "atk_recoil": 0.8, "atk_follow": 4.8,
		"cast_snap": 2.8, "cast_accent": "recoil", "cast_amp": 0.9,
	})


# The rifle's searchlight is _lamp_mat. Only the little sea-green heart
# of the lure should breathe with the water and pulse after the fall.
func _heart(strength: float) -> void:
	if sculpted == null:
		return
	for light in sculpted.lights:
		if light.emission.is_equal_approx(Color("4AD8C8")):
			light.emission_energy_multiplier = ArtDirection.CORE_ENERGY * strength


func _pose(delta: float) -> void:
	if time > 0.0:
		position.y = 0.0
		torso.scale = Vector3.ONE
		_rifle.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -0.1, 0.05))
	super(delta)
	if time <= 0.0:
		return
	var live := 0.0 if dying else 1.0
	var free := (1.0 - cast_env()) * (1.0 - attack_kick) * (1.0 - windup_blend) * live
	var walk := move_blend * live
	var pier := sin(time * 1.06) * idle_weight() * free
	var swell := sin(time * 1.52) * live
	var lead := gait_wave(0.79) * live
	var drag := gait_wave(-0.91) * live
	var tug := sin(2.0 * gait_phase + 0.83) * walk
	var recoil := (0.32 * attack_kick + 0.21 * cast_env()) * live
	# The forehand stays on the rifle. Raise the cupped palm to catch
	# the lamp as the stalk bows, linger, then let the tip spring back.
	var cup := ease01(flourish() / 0.83) * live
	var release := sin(PI * ease01((flourish_t() - 0.77) / 0.23)) * cup
	hips.position.x += 0.061 * pier
	leg_l.rotation.z -= 0.061 * pier
	leg_r.rotation.z -= 0.061 * pier
	torso.rotation.x += (0.21 + 0.13 * walk - 0.14 * cup) * free
	torso.rotation.z -= 0.13 * pier + 0.082 * lead * free
	head.rotation.x += (-0.31 + 0.39 * cup + 0.062 * swell) * free
	head.rotation.y -= 0.24 * pier + 0.14 * lead * free + 0.55 * cup
	arm_r.rotation.x += (0.57 + 0.1 * drag - 0.88 * cup) * free
	var bow := 0.15 + 0.13 * swell + 0.24 * tug + 0.17 * walk + recoil
	_lure.rotation = Vector3(lerpf(bow, 1.1, cup) - 0.27 * release, 0, (0.28 * pier + 0.17 * lead) * (1.0 - cup) - 0.09 * cup)
	_lure_tip.rotation = Vector3(lerpf(0.12 * swell + 0.18 * lead + recoil, -0.58, cup), 0.14 * pier * (1.0 - cup), 0.08 * drag)
	_lamp.rotation = Vector3(lerpf(-0.23 * swell - 0.28 * tug - recoil, -0.85, cup), 0, -0.32 * pier - 0.21 * drag)
	_hat.rotation.z = 0.05 * drag + 0.036 * pier
	_skirt_f.rotation = Vector3(-0.055 - 0.17 * walk - 0.08 * absf(drag), 0, 0.044 * drag)
	_skirt_b.rotation = Vector3(0.08 + 0.32 * walk + 0.064 * swell + recoil, 0, -0.06 * lead)
	for i in 3:
		var late := gait_wave(-0.72 - 0.36 * i) * live
		_weed[i].rotation = Vector3(0.54 * walk + 0.21 * late + 0.11 * sin(time * 1.9 + i) * live + recoil,
				0.12 * late, 0.16 * sin(time * 1.4 + i * 2.1) * live + 0.18 * late)
	_heart(1.0 + 0.84 * cup)


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var water: Node3D = props["water"]
	water.visible = w > 0.0
	hips.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		water.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var reach := ease01(t / 0.79)
	var watch := ease01((t - 0.32) / 0.96)
	var pace := ease01((t - 1.38) / 1.18)
	var step_up := sin(PI * pace)
	var tide := sin(t * 2.24)
	var sink := ease01((1.5 - recall_left) / 1.16)
	var last := ease01((0.45 - recall_left) / 0.42)
	var pull := (1.98 * sink + 0.58 * last) * w
	var still := 1.0 - sink
	# One step after the light. The trailing boot stays where she started.
	hips.position.z += 0.26 * pace * w
	hips.position.y -= (0.028 * pace + 0.04 * step_up) * w
	leg_l.rotation.x -= 0.27 * pace * w
	leg_r.rotation.x += 0.26 * pace * w
	leg_l.position.y += 0.15 * step_up * w
	torso.rotation = torso.rotation.lerp(Vector3(0.16 + 0.21 * watch * still, 0, 0.045 * tide), w)
	head.rotation = head.rotation.lerp(Vector3(-0.4 + 0.43 * watch - 0.32 * sink, 0.24 * sin(t * 1.3), 0.06 * tide), w)
	_arm(arm_r, Vector3(-0.78 + 0.34 * watch, 0.72, -0.12), w)
	_lure.rotation = _lure.rotation.lerp(Vector3((0.52 * reach + 0.24 * tide) * still, 0, 0.28 * sin(t * 1.3 + 0.45)), w)
	_lure_tip.rotation = _lure_tip.rotation.lerp(Vector3(0.21 * watch * still - 0.41 * sink, 0, 0.11 * tide), w)
	_lamp.rotation = _lamp.rotation.lerp(Vector3(-1.29 * watch * still + 0.48 * sink, 0, -0.17 * tide), w)
	for i in 2:
		var m := _mirrors[i]
		m.position = m.position.lerp(Vector3(0.55 - i * 1.1, -0.92, 0), w * watch)
		m.scale = Vector3.ONE * (1.0 - 0.99 * watch * w)
		m.visible = watch * w < 0.99
	# Keep the surface fixed while the coat, hood and finally lamp pass it.
	position.y = -pull
	water.position = Vector3(0, pull, 0.07 * w)
	water.scale = Vector3.ONE * maxf(0.001, w * (0.16 + 0.82 * ease01(t / 1.72) + 0.022 * tide))
	hips.visible = last * w < 0.97
	if fx != null:
		fx.visible = sink * w < 0.35
	_heart(1.0 + w * reach * (2.6 + 0.85 * tide + 1.7 * sink))


func _death_extra(d: float) -> void:
	super(d)
	var droop := ease01(d / 0.24)
	var fold := ease01((d - 0.14) / 0.48)
	var empty := ease01((d - 0.38) / 0.34)
	var pulse := sin(PI * ease01((d - 0.69) / 0.3))
	position.y = 0.0
	hips.position.y = 1.0 - 0.65 * fold - 0.055 * empty
	torso.rotation = Vector3(0.26 + 0.91 * fold, -0.32 * fold, 0.09 * fold)
	torso.scale = Vector3.ONE.lerp(Vector3(0.7, 0.7, 0.7), empty)
	head.rotation = Vector3(-0.25 + 0.29 * fold, 0, -0.15 * fold)
	_arm(arm_r, Vector3(-1.18, 0.73, -0.31), fold)
	_arm(arm_l, Vector3(-1.16, 0, 0.47), fold)
	# Let the stock slip from her fingers before her shoulder folds over.
	# Land in model space so the shrinking coat cannot drag the barrel under.
	var wrist := hips.transform * torso.transform * arm_r.transform * hand_r.transform
	var rifle := wrist * _rifle.transform
	var land := ease01((d - 0.05) / 0.38)
	var flat := Basis(Vector3.UP, -0.51) * Basis(Vector3.BACK, PI / 2)
	rifle.basis = rifle.basis.orthonormalized().slerp(flat, land)
	rifle.origin = rifle.origin.lerp(Vector3(-0.52, 0.12, 0.27), land)
	rifle.origin.y += maxf(0.115 - (rifle * Vector3(0, 0, 0.89)).y, 0.0)
	_rifle.transform = wrist.affine_inverse() * rifle
	_skirt_f.rotation.x = -0.055 - 0.96 * fold
	_skirt_b.rotation.x = 0.08 + 1.02 * fold
	for i in 3:
		_weed[i].rotation = Vector3(1.09 * fold, 0, (i - 1) * 0.64 * fold)
	_lure.rotation = Vector3(0.15 + 1.17 * droop - 0.31 * fold, 0, -0.33 * droop)
	_lure_tip.rotation = Vector3(0.42 * droop - 1.37 * fold, 0, 0.09 * fold)
	_lamp.rotation = Vector3(-1.76 * droop + 0.56 * fold, 0, 0.32 * fold)
	_heart(1.0 - 0.88 * fold + 0.72 * pulse)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
	_heart(1.0)
