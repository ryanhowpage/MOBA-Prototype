extends ChampionModel
## Glass, Assassin: a slender, upright figure with sharp crystal shoulder
## plates and a faceted helmet, a fan of four orchid knives in the left hand
## and two more knives hovering beside the body. The knife hand flicks on an
## attack. Each spell has its own hand-made pose:
##   Q Phase Knife: turns side-on and flicks one knife off the fan, sidearm;
##                  a hovering knife shoots out along the throw.
##   W Slipstream: folds the fan shut and launches low and forward, arms
##                 swept back, both hovering knives trailing behind.
##   E Shatter: crouches tight, then bursts open, arms flung low and wide,
##              the fan splayed and the hovering knives blown outward.
##   R Thousand Edges: a deep stance, fan thrust forward, the right hand
##                     chops down to loose the volley; both hovering knives
##                     fan out in front, quivering.

var _fan: Node3D
var _blades: Array[Node3D] = []
var _hover: Array[Node3D] = []
var _orbit := 0.0
var _drape: Node3D   ## The torn half-skirt behind the right hip.
var _tether: Node3D  ## The coiled buoy line and tag on the left hip.


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	death_side = -1.0
	humanoid({"hip": 0.98, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.55, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.62})
	# Slender and upright: quick, shallow breaths, a gliding catwalk step
	# with the hips rolling and the head held level, rolling her neck while
	# she waits. Left-handed throws whip through and snap back at once.
	motion_style({
		"breath_rate": 3.0, "breath": 0.6, "sway_rate": 1.7, "sway": 0.5,
		"fidget": "stretch", "fidget_every": 5.5, "fidget_len": 1.7,
		"bounce": 0.1, "hip_roll": 0.5, "swagger": 0.8, "nod": -0.8, "crouch": 0.25,
		"atk_lean": 0.2, "atk_twist": -0.6, "atk_follow": 6.5,
		"cast_snap": 3.8, "cast_accent": "snap", "cast_amp": 0.8,
	})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["chest", "thighs", "bands"])
	# Faceted helmet: a low-poly sphere with a hard-edged visor.
	part(sphere(0.15, 6), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.15, 1), head)
	part(prism(0.16, 0.07, 0.04), mat_core, Vector3(0, -0.01, 0.13), Vector3(0, 0, 180), Vector3.ONE, head)
	# Angular crystal shoulders.
	for s in [-1.0, 1.0]:
		part(prism(0.22, 0.3, 0.2), mat_tint, Vector3(0.24 * s, 0.76, 0), Vector3(0, 0, -35 * s), Vector3.ONE, torso)
	part(box(0.37, 0.04, 0.23), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Fan of four knives in the left hand.
	_fan = pivot(Vector3(0, -0.05, 0.04), hand_l)
	for i in 4:
		var k := pivot(Vector3.ZERO, _fan)
		k.rotation.z = _blade_angle(i, 1.0)
		part(prism(0.06, 0.32, 0.02), mat_tint, Vector3(0, -0.2, 0), Vector3(0, 0, 180), Vector3.ONE, k)
		_blades.append(k)
	# Two knives hovering beside the body.
	for i in 2:
		var h := pivot(Vector3(0, 1.3, 0))
		part(prism(0.07, 0.34, 0.02), mat_tint, Vector3(0.55, 0, 0), Vector3(90, 0, 0), Vector3.ONE, h)
		_hover.append(h)
	# Loose parts of the sculpted body, free to swing.
	_drape = pivot(Vector3(-0.09, 0.125, -0.09), hips)
	_tether = pivot(Vector3(0.175, 0.13, 0.03), torso)


## Fan blade `i`'s spread angle; `open` 0 folds the fan shut, 1 is the rest
## spread, 2 splays it wide.
static func _blade_angle(i: int, open: float) -> float:
	return deg_to_rad((-30.0 + i * 20.0) * open)


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_l.rotation = Vector3(-0.5 - step * 0.2 - windup_blend * 1.1 + attack_kick * 1.2, 0, 0.3)
	_fan.rotation = Vector3(-0.6, 0, 0)
	_orbit += delta * (1.2 + cast_pulse * 3.0)
	var fan_open := 1.0
	for i in _hover.size():
		var h := _hover[i]
		h.rotation = Vector3(0.0, _orbit + PI * i, 0.0)
		h.position = Vector3(0.0, 1.3 + sin(time * 2.0 + i * PI) * 0.08, 0.0)
		h.scale = Vector3.ONE
	# Stretch flourish: the fan snaps half shut and open again and the
	# hovering knives spin up.
	var idle_f := (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	fan_open -= 0.6 * absf(sin(TAU * (motion.fidget_t(time) if motion != null else 0.0))) * idle_f
	for h in _hover:
		h.rotation.y += 2.0 * PI * ease01((motion.fidget_t(time) if motion != null else 0.0)) * idle_f
	if cast_pulse > 0.0:
		fan_open = _cast_pose()
	for i in _blades.size():
		_blades[i].rotation.z = _blade_angle(i, fan_open)


## The ability poses, over the walk and idle. Returns how far the fan is open.
func _cast_pose() -> float:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Phase Knife: side-on, the fan arm cocked across the chest whips
			# out flat toward the target; the right arm swings back.
			var cock := ease01(t / 0.06)
			var flick := ease01((t - 0.06) / 0.1)
			_arm(arm_l, Vector3(lerpf(-1.3, -1.6, flick), 0.0, lerpf(-0.9 * cock, 0.15, flick)), w)
			_arm(arm_r, Vector3(0.55, 0.0, -0.45), w)
			torso.rotation.y += lerpf(-0.55 * cock, 0.45, flick) * w
			head.rotation.y -= 0.35 * flick * w
			leg_l.rotation.x -= 0.3 * w
			leg_r.rotation.x += 0.2 * w
			_fan.rotation.x = lerpf(-0.6, -1.4, flick * w)
			# One hovering knife shoots straight out ahead.
			var h := _hover[0]
			h.rotation.y = lerp_angle(h.rotation.y, -PI * 0.5, w)
			h.position.y = lerpf(h.position.y, 1.35, w)
			var r := 1.0 + 1.6 * flick * w
			h.scale = Vector3(r, 1.0, r)
			return lerpf(1.0, 0.35, w)
		"W":
			# Slipstream: fan folds shut, body pitched low and forward in a
			# long stride, arms swept straight back; knives streak behind.
			var go := ease01(t / 0.12)
			hips.position.y -= 0.16 * go * w
			torso.rotation.x += 0.75 * go * w
			head.rotation.x -= 0.5 * go * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.85, go * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.75, go * w)
			_arm(arm_l, Vector3(1.0, 0.0, 0.25), go * w)
			_arm(arm_r, Vector3(1.0, 0.0, -0.25), go * w)
			for i in _hover.size():
				var h := _hover[i]
				h.rotation.y = lerp_angle(h.rotation.y, PI * 0.5 + (i - 0.5) * 0.35, w)
				h.position.y = lerpf(h.position.y, 1.0 + 0.15 * i, w)
				var r := 1.0 + 0.5 * go * w
				h.scale = Vector3(r, 1.0, r)
			return lerpf(1.0, 0.0, go * w)
		"E":
			# Shatter: a tight crouch for a blink, then everything bursts out.
			var tuck := ease01(t / 0.06) * (1.0 - ease01((t - 0.06) / 0.08))
			var burst := ease01((t - 0.06) / 0.1)
			hips.position.y -= (0.22 * tuck + 0.08 * burst) * w
			torso.rotation.x += (0.45 * tuck - 0.25 * burst) * w
			head.rotation.x -= 0.35 * burst * w
			leg_l.rotation.z = 0.2 * burst * w
			leg_r.rotation.z = -0.2 * burst * w
			_arm(arm_l, Vector3(lerpf(-1.2, -0.25, burst), 0.0, lerpf(-0.6, 1.45, burst)), w)
			_arm(arm_r, Vector3(lerpf(-1.2, -0.25, burst), 0.0, lerpf(0.6, -1.45, burst)), w)
			for i in _hover.size():
				var h := _hover[i]
				h.rotation.y += TAU * 0.5 * burst * w
				h.position.y -= 0.25 * burst * w
				var r := 1.0 + 1.3 * burst * w
				h.scale = Vector3(r, 1.0, r)
			return lerpf(1.0, 2.1, burst * w)
		"R":
			# Thousand Edges: deep stance, fan thrust out at the target, right
			# hand raised and chopped down to loose the volley; the hovering
			# knives fan out in front and quiver as the edges fly.
			var brace := ease01(t / 0.07)
			var chop := ease01((t - 0.07) / 0.09)
			hips.position.y -= 0.18 * brace * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.6, brace * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.55, brace * w)
			torso.rotation.x += (0.3 * chop - 0.15 * brace) * w
			torso.rotation.y += 0.3 * w
			_arm(arm_l, Vector3(-1.65, 0.0, 0.05), brace * w)
			_arm(arm_r, Vector3(lerpf(-3.0, -1.0, chop), 0.0, -0.2), brace * w)
			_fan.rotation.x = lerpf(-0.6, -1.5, brace * w)
			var quiver := sin(time * 55.0) * 0.12 * chop
			for i in _hover.size():
				var h := _hover[i]
				var side := -1.0 if i == 0 else 1.0
				h.rotation.y = lerp_angle(h.rotation.y, -PI * 0.5 + side * 0.4, w)
				h.position.y = lerpf(h.position.y, 1.55, w)
				var r := 1.0 + (0.9 + quiver) * brace * w
				h.scale = Vector3(r, 1.0, r)
			return lerpf(1.0, 2.0, brace * w)
	return 1.0
