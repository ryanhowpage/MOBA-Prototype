extends "res://entities/models/keel.gd"
## Drowned Admiral, a skin for Keel: the beard is alive. Its three bunches of
## tentacles sway out of step, trail behind a turn and splay on every order.
## The arms that creep out under the coat hang on _coat_l, _coat_r and _coat_b.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The hat, its badge and starfish.
var _beard: Array[Node3D] = []  ## The tentacles: right, middle, left.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.13, 0.0), head)
	for x in [-0.07, 0.0, 0.07]:
		_beard.append(pivot(Vector3(x, -0.075, 0.105), head))
	acts_recall = true
	death_style = "crumple"
	arm_swing = 0.32
	motion_style({
		"breath_rate": 1.35, "breath": 1.3, "sway_rate": 1.13, "sway": 1.0,
		"fidget": "scan", "fidget_every": 8.4, "fidget_len": 2.6,
		"bounce": 0.86, "hip_roll": 0.56, "swagger": 1.45, "tilt": 0.86,
		"atk_lean": 0.5, "atk_twist": 0.6, "atk_follow": 2.8,
		"cast_snap": 2.0, "cast_accent": "dip",
	})


func _pose(delta: float) -> void:
	# Undo the previous frame's waterline or collapse before Keel poses the grip.
	if time > 0.0:
		hips.scale = Vector3.ONE
		_hat.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.13, 0))
		arm_l.scale = Vector3.ONE
		leg_l.scale = Vector3.ONE
		leg_r.scale = Vector3.ONE
		_coat_l.scale = Vector3.ONE
		_coat_r.scale = Vector3.ONE
		_coat_b.scale = Vector3.ONE
		torso.scale = Vector3.ONE
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.34, death_t) if dying else 1.0
	var unoccupied := live * (1.0 - smoothstep(0.0, 0.36, maxf(windup_blend, maxf(attack_kick, cast_pulse))))
	var deck := time * 1.13
	var walk := minf(stride_scale, 1.0)
	var rest := idle_weight() * unoccupied
	var roll := cos(gait_phase - 0.32) * walk
	var watch := ease01(flourish() * 1.8) * unoccupied
	# The low shoulder rides the swell. His eyes hold the horizon.
	torso.rotation.z += (0.065 + 0.135 * sin(deck)) * rest + (0.095 * walk - 0.115 * roll) * unoccupied
	torso.rotation.y += 0.14 * cos(deck) * rest
	head.rotation.z += (-0.1 * sin(deck - 0.36) - 0.05) * rest + 0.085 * roll * unoccupied
	head.rotation.x += 0.07 * rest - 0.18 * watch
	arm_l.rotation.z += (0.24 - 0.14 * sin(deck - 0.5)) * rest + (0.21 * walk + 0.13 * roll) * unoccupied
	arm_l.rotation.x -= 0.23 * rest
	_brim(watch, -0.25)
	_hat.rotation.z = (0.055 * sin(deck - 0.8) + 0.09 * walk * cos(gait_phase - 1.1)) * live
	_hat.rotation.x = (0.063 * walk * sin(2.0 * gait_phase - 1.4) + 0.12 * attack_kick - 0.1 * cast_pulse) * live
	for i in 3:
		var side := i - 1.0
		var drift := sin(time * 1.85 + i * 1.73)
		_beard[i].rotation = Vector3(-0.14 + 0.13 * drift + 0.16 * walk * sin(gait_phase * 2.0 - 0.6 * i) - 0.22 * cast_pulse,
				0.1 * drift, 0.14 * sin(deck - 0.6 * i) + 0.22 * walk * sin(gait_phase - 0.85) + side * (0.13 + 0.24 * cast_pulse + 0.14 * attack_kick)) * live
	_coat_l.rotation *= 0.23 * live
	_coat_r.rotation *= 0.23 * live
	_coat_b.rotation *= 0.25 * live


# The sculpted arm straightens above shoulder level. Shorten its reach to
# bring the palm to the near corner of the bicorne, sweeping the elbow out.
func _brim(weight: float, outward: float) -> void:
	var arc := sin(PI * weight)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-2.66, outward, 0.21), weight)
	arm_l.rotation.z += 0.96 * arc
	arm_l.scale.y = 1.0 - 0.36 * weight


func _recall_pose(w: float) -> void:
	if not props.has("water"):
		return
	var water: Node3D = props["water"]
	# Carry the team light on the inner ripple after the belt goes under.
	var ripple := water.get_child(2) as MeshInstance3D
	ripple.material_overlay = mat_team if w > 0.0 else null
	water.visible = w > 0.0 and recall_left > 0.0
	var left := recall_left
	var rise := clampf(recall_t / maxf(0.1, recall_t + left - 1.8), 0.0, 1.0)
	var tide := sin(recall_t * 4.2)
	var under := 1.0 - smoothstep(1.18, 1.8, left)
	var drain := 1.0 - smoothstep(0.03, 1.15, left)
	var line := w * (0.04 + 1.56 * rise + 0.18 * under + 0.025 * tide) * (1.0 - drain)
	var gone := under * w
	leg_l.visible = line < 0.95 and gone < 0.9
	leg_r.visible = leg_l.visible
	_coat_l.visible = line < 1.14 and gone < 0.9
	_coat_r.visible = _coat_l.visible
	_coat_b.visible = _coat_l.visible
	_anchor.visible = gone < 0.72
	_hat.visible = w < 0.99 or left > 0.14
	hips.visible = gone < 0.99 or left > 0.14
	if fx != null:
		fx.visible = gone < 0.42
	if w <= 0.0:
		water.scale = Vector3.ONE
		return
	var radius := maxf(0.001, w * smoothstep(0.0, 0.4, left) * (0.98 + 0.035 * tide))
	water.scale = Vector3(radius, 1.0, radius)
	water.position.y = line
	var notice := smoothstep(0.0, 0.36, recall_t) * (1.0 - smoothstep(0.55, 0.94, recall_t))
	var salute := smoothstep(0.74, 1.18, recall_t)
	torso.rotation = torso.rotation.lerp(Vector3(0.32 * notice - 0.07 * salute, -0.24 * notice, 0.034 * tide), w)
	head.rotation = head.rotation.lerp(Vector3(0.53 * notice - 0.12 * salute, 0.14 * sin(recall_t * 1.8), 0), w)
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.54 * notice, 0, 0.16 + 0.62 * notice), w)
	_brim(salute * w, -0.39)
	# Fold the figure into the surface. Keep the bicorne in model space
	# so it is full sized even when the last of the coat has disappeared.
	var boot := clampf(1.0 - line / hip_height, 0.01, 1.0)
	leg_l.scale.y = boot
	leg_r.scale.y = boot
	var hem := clampf(1.0 - line / (hip_height + 0.2), 0.01, 1.0)
	_coat_l.scale.y = hem
	_coat_r.scale.y = hem
	_coat_b.scale.y = hem
	var cap := hips.transform * torso.transform * head.transform * _hat.transform
	var float_w := smoothstep(0.0, 0.64, gone)
	var sink := (1.0 - smoothstep(0.14, 0.57, left)) * w
	var afloat := Transform3D(Basis.from_euler(Vector3(0.15 * tide + 0.6 * sink, 2.8 * drain, 0.21 * cos(5.2 * left))),
			Vector3(0.21 * sin(PI * drain), line + 0.14 - 0.28 * sink, 0.13 * drain))
	# Raise the waist while keeping the collar level at the surface.
	var lift := clampf(line - hips.position.y, 0.0, 0.71)
	hips.position.y += lift
	torso.scale.y = 1.0 - lift / head.position.y
	hips.scale = Vector3.ONE * (1.0 - 0.997 * gone)
	hips.position.y = lerpf(hips.position.y, line, gone)
	_hat.transform = (hips.transform * torso.transform * head.transform).affine_inverse() * cap.interpolate_with(afloat, float_w)
	_hat.scale *= 1.0 - 0.98 * sink


func _death_extra(d: float) -> void:
	position.y = 0.0
	var fold := smoothstep(0.1, 0.51, d)
	var land := smoothstep(0.18, 0.64, d)
	var rebound := sin(PI * smoothstep(0.64, 0.76, d))
	hips.position = hips.position.lerp(Vector3(0, 0.14, 0), fold)
	hips.rotation = hips.rotation.lerp(Vector3.ZERO, fold)
	torso.rotation = torso.rotation.lerp(Vector3(0.94, -0.24, -0.22), fold)
	head.rotation = head.rotation.lerp(Vector3(0.42, 0, 0), fold)
	var chest := hips.transform * torso.transform
	var cap := chest * head.transform * _hat.transform
	super(d)
	var iron := chest * _anchor.transform
	hips.scale = Vector3(1.0 + 0.2 * fold, 1.0 - 0.72 * fold, 1.0)
	chest = hips.transform * torso.transform
	_anchor.transform = chest.affine_inverse() * iron
	var heap := Transform3D(Basis.from_euler(Vector3(0.16, -0.55, -0.24)), Vector3(0.08, 0.39, 0.36))
	cap = cap.interpolate_with(heap, land)
	cap.origin.y += 0.52 * sin(PI * land) + 0.09 * rebound
	_hat.transform = (chest * head.transform).affine_inverse() * cap
	if fx != null:
		fx.visible = fold < 0.7
	if not props.has("crab"):
		return
	var crab: Node3D = props["crab"]
	var scuttle := smoothstep(0.49, 0.88, d)
	var legs := sin(TAU * 4.0 * scuttle)
	crab.visible = d > 0.49
	crab.scale = Vector3.ONE * (1.45 * smoothstep(0.49, 0.59, d) + 0.001)
	crab.position = Vector3(0.13 + 0.85 * scuttle, 0.021 * absf(legs), 0.31 + 0.19 * scuttle)
	crab.rotation = Vector3(0, -0.24, 0.15 * legs)
	props["crab/claw_l"].rotation.x = -1.46 * smoothstep(0.78, 0.91, d)
	props["crab/claw_r"].rotation.x = -1.46 * smoothstep(0.83, 0.96, d)


func on_revive() -> void:
	super()
	if props.has("crab"):
		props["crab"].visible = false
		props["crab"].scale = Vector3.ONE
	_recall_pose(0.0)
