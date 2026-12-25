extends ChampionModel
## Stoker, Fighter: a broad furnace hand in a soot-black heat suit with copper
## plates, a sealed welder's helmet with one glowing slot and a leather apron.
## A round iron furnace with a barred door and two chimneys rides on his back,
## and he works with a coal shovel as long as he is tall, held in both hands
## (_hold bends the arms so the fists stay on the shaft in every pose).
##
## He stands with the blade up over his left shoulder and the grip at his right
## hip. An attack drops the blade back and swings it flat across the front
## (with Q Shovel Load it is wider and lower, and the cast is the heave before
## it); W Scatter Coals dips the blade and flings the load; E Full Steam hauls
## the whistle chain while the chimneys blow; R Burn The Pile throws the furnace
## door open and tips the coal scuttle in over his shoulder. On death he goes
## down on his front, the shovel falls ahead of him, and the furnace door swings
## open as the fire dies. The more Coal he has, the brighter the door glows; it
## goes dark while the furnace is cold after Burn The Pile.

## Where the hands sit on the shovel: its shaft runs along +Y to the blade.
const GRIP_R := -0.40
const GRIP_L := 0.14
## Length of an upper arm, and of a forearm to the palm.
const LIMB := 0.33
const ELBOW_R := Vector3(-1.0, -0.55, -0.7)
const ELBOW_L := Vector3(1.0, -0.8, -0.25)
## How fast the left elbow may swing round the arm (radians a second).
const ELBOW_RATE := 15.0
## The Coal count at which the door glows its brightest.
const FULL_GLOW := 150.0
## What burns in him: the slot, the furnace, the hot edge and the flames, by skin.
const HEAT := {
	"": [Color("FF9A2E"), Color("FF7A1F"), Color("FFB04A"), Color("FF8A24")],
	"stoker_snow_shovel": [Color("7FD2FF"), Color("4FB4FF"), Color("BFE9FF"), Color("5CBcFF")],
}

var _shovel: Node3D
var _shovel_edge: Node3D
var _load: Node3D
## The furnace, its barred door (hinged on his left), and the chimney mouths.
var _pack: Node3D
var _door: Node3D
var _stack_l: Node3D
var _stack_r: Node3D
var _fire: Node3D
var _apron: Node3D
var _scuttle: Node3D
var _whistle: Node3D
var _reach_r: Node3D
var _fore_r: Node3D
var _grip_r: Node3D
var _reach_l: Node3D
var _fore_l: Node3D
var _grip_l: Node3D
var _slot_mat: StandardMaterial3D
var _fire_mat: StandardMaterial3D
var _hot_mat: StandardMaterial3D
## The color of the chimney flames and the sparks (ModelFxRows).
var _flame_mat: StandardMaterial3D

## Where the left palm goes (torso space) when it leaves the shaft, and how
## far it has left it (0 on the shaft, 1 at `_free_at`).
var _free_at := Vector3.ZERO
var _free := 0.0
var _elbow_side := Vector3.ZERO
var _dt := 0.0
var _slide := 0.0
## How much of Shovel Load's bigger swing the attack uses (0 to 1).
var _big := 0.0


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	humanoid({"hip": 0.88, "hip_w": 0.15, "leg_w": 0.17, "torso_w": 0.6, "torso_h": 0.6, "torso_d": 0.36, "head_r": 0.15, "arm_w": 0.15, "arm_len": 0.62})
	livery(["shoulders", "shins"])
	stride = 0.46
	# Motion: heavy and unhurried, bent forward under the furnace. Between
	# swings he sinks a little and hitches the load up his back.
	motion_style({
		"breath_rate": 1.7, "breath": 1.5, "sway_rate": 0.8, "sway": 0.9,
		"fidget": "settle", "fidget_every": 7.0, "fidget_len": 1.8, "bounce": 0.7,
		"hip_roll": 0.5, "swagger": 1.0, "nod": 0.3, "tilt": 0.2, "atk_lean": 0.0,
		"atk_twist": 0.0, "atk_follow": 2.4, "cast_snap": 2.6, "cast_accent": "twist",
		"cast_amp": 0.3,
	})
	head.position += Vector3(0, 0.02, 0.05)
	var heat: Array = HEAT.get(skin_id, HEAT[""])
	_slot_mat = DarkRelay.glow_mat(heat[0], 2.0)
	_fire_mat = DarkRelay.glow_mat(heat[1], 1.4)
	_hot_mat = DarkRelay.glow_mat(heat[2], 1.3)
	_flame_mat = DarkRelay.glow_mat(heat[3], 1.0)
	part(box(0.18, 0.03, 0.04), _slot_mat, Vector3(0, 0.03, 0.15), Vector3.ZERO, Vector3.ONE, head)
	part(box(0.63, 0.05, 0.37), mat_team, Vector3(0, 0.14, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.4, 0.62, 0.03), accent_mat(Color("6B4327")), Vector3(0, 0.1, 0.2), Vector3.ZERO, Vector3.ONE, torso)
	# The furnace.
	_pack = pivot(Vector3(0, 0.50, -0.36), torso)
	part(cyl(0.29, 0.29, 0.34, 16), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _pack)
	_fire = pivot(Vector3(0, 0, -0.15), _pack)
	part(cyl(0.17, 0.17, 0.05, 16), _fire_mat, Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE, _fire)
	_door = pivot(Vector3(0.18, 0, -0.20), _pack)
	part(box(0.36, 0.03, 0.03), mat_trim, Vector3(-0.18, 0, 0), Vector3.ZERO, Vector3.ONE, _door)
	for side in [-1.0, 1.0]:
		part(cyl(0.05, 0.055, 0.5, 10), mat_trim, Vector3(0.16 * side, 0.42, 0.02), Vector3.ZERO, Vector3.ONE, _pack)
	_stack_l = pivot(Vector3(0.16, 0.68, 0.02), _pack)
	_stack_r = pivot(Vector3(-0.16, 0.68, 0.02), _pack)
	# The shovel.
	_shovel = pivot(Vector3(0.02, 0.36, 0.34), torso)
	part(cyl(0.02, 0.02, 1.24, 8), mat_trim, Vector3(0, 0, 0), Vector3.ZERO, Vector3.ONE, _shovel)
	part(box(0.3, 0.44, 0.03), mat_trim, Vector3(0, 0.88, 0), Vector3.ZERO, Vector3.ONE, _shovel)
	_shovel_edge = pivot(Vector3(0, 1.08, 0), _shovel)
	part(box(0.3, 0.03, 0.04), _hot_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _shovel_edge)
	_load = pivot(Vector3(0, 0.84, 0.05), _shovel)
	_apron = pivot(Vector3(0, 0.10, 0.19), hips)
	_scuttle = pivot(Vector3(0.33, 0.06, 0.02), hips)
	_whistle = pivot(Vector3(0.27, 0.30, 0.04), _pack)
	_reach_r = pivot(Vector3.ZERO, arm_r)
	_fore_r = pivot(Vector3(0, -LIMB, 0), _reach_r)
	_grip_r = pivot(Vector3(0, GRIP_R, 0), _shovel)
	_reach_l = pivot(Vector3.ZERO, arm_l)
	_fore_l = pivot(Vector3(0, -LIMB, 0), _reach_l)
	_grip_l = pivot(Vector3(0, GRIP_L, 0), _shovel)


## How much Coal the Voyager this model belongs to has (0 on a pedestal).
func _coal() -> int:
	var k := _kit()
	return k.coal if k != null else 0


func _kit() -> StokerKit:
	var c := get_parent()
	return c.kit as StokerKit if c is Champion else null


## Lays the shovel in torso space: `at` is the middle of the shaft, `along`
## the way to the blade and `face` the way the scoop looks.
func _lay(at: Vector3, along: Vector3, face: Vector3, w := 1.0) -> void:
	var y := along.normalized()
	var x := y.cross(face).normalized()
	var to := Transform3D(Basis(x, y, x.cross(y)), at)
	_shovel.transform = to if w >= 1.0 else _shovel.transform.interpolate_with(to, w)


# The shared player clears attack and cast weights before the first fall
# frame. Keep the outgoing pose for that transition and for interrupted casts.
var _last_cast := ""
var _last_pulse := 0.0
var _from_hips: Transform3D
var _from_torso: Transform3D
var _from_head: Basis
var _from_shovel: Transform3D
var _from_scuttle: Transform3D
var _from_door := 0.0
var _from_free := 0.0
var _from_hand: Vector3
var _from_slide := 0.0
var _from_leg_l: Basis
var _from_leg_r: Basis
var _cut := false
var _cold := 0.0


func _remember_pose() -> void:
	_from_hips = hips.transform
	_from_torso = torso.transform
	_from_head = head.basis
	_from_shovel = _shovel.transform
	_from_scuttle = _scuttle.transform
	_from_door = _door.rotation.y
	_from_free = _free
	_from_hand = _free_at
	_from_slide = _slide
	_from_leg_l = leg_l.basis
	_from_leg_r = leg_r.basis


func _blend_from(w: float) -> void:
	hips.transform = _from_hips.interpolate_with(hips.transform, w)
	torso.transform = _from_torso.interpolate_with(torso.transform, w)
	head.basis = _turn(_from_head, head.basis, w)
	_shovel.transform = _from_shovel.interpolate_with(_shovel.transform, w)
	_scuttle.transform = _from_scuttle.interpolate_with(_scuttle.transform, w)
	_door.rotation.y = lerpf(_from_door, _door.rotation.y, w)
	_free_at = _from_hand.lerp(_free_at, w)
	_free = lerpf(_from_free, _free, w)
	_slide = lerpf(_from_slide, _slide, w)
	leg_l.basis = _turn(_from_leg_l, leg_l.basis, w)
	leg_r.basis = _turn(_from_leg_r, leg_r.basis, w)


## Between two turns. Only plain turns blend, and a part may be stretched a hair.
static func _turn(from: Basis, to: Basis, w: float) -> Basis:
	return from.orthonormalized().slerp(to.orthonormalized(), w)


func _pose(delta: float) -> void:
	_dt = delta
	if dying and death_t == 0.0:
		_remember_pose()
	elif cast_pulse > 0.0 and (cast_key != _last_cast or cast_pulse > _last_pulse):
		_cut = _last_pulse > 0.0
		if _cut:
			_remember_pose()
	_last_cast = cast_key
	_last_pulse = cast_pulse
	pose_humanoid()
	_pack.position = Vector3(0, 0.50, -0.36)
	_pack.rotation = Vector3.ZERO
	_scuttle.position = Vector3(0.33, 0.06, 0.02)
	_free = 0.0
	_free_at = Vector3.ZERO
	_slide = 0.0
	_lay(Vector3(0.03, 0.34, 0.36), Vector3(0.80, 0.62, 0.10), Vector3(-0.12, -0.05, 1.0))
	_door.rotation = Vector3.ZERO
	_apron.rotation = Vector3.ZERO
	_scuttle.rotation = Vector3.ZERO
	_whistle.rotation = Vector3.ZERO
	_load.scale = Vector3.ONE
	var glow := clampf(sqrt(_coal() / FULL_GLOW), 0.0, 1.0)
	var fire := 1.2 + 1.3 * glow + 0.12 * sin(time * 7.3) + 0.08 * sin(time * 12.1)
	var hot := 1.2 + 0.5 * glow
	_slot_mat.emission_energy_multiplier = 2.0
	if time == 0.0:
		_fire_mat.emission_energy_multiplier = 1.4
		_hot_mat.emission_energy_multiplier = 1.3
		_hold()
		return
	# Loaded or burning, the edge is white hot and he swings with all of it.
	var k := _kit()
	var hot_now := k != null and k.hot()
	if hot_now or attack_kick <= 0.0:
		_big = 1.0 if hot_now else 0.0
	if hot_now:
		hot += 2.2
	if k != null and k.burning > 0.0:
		fire += 2.5
	elif k != null and k.cold > 0.0:
		fire = 0.25
	_cold = move_toward(_cold, 1.0 if k != null and k.cold > 0.0 else 0.0, delta * 2.8)
	var pace := minf(stride_scale, 1.0)
	var roll := sin(gait_phase - 0.42) * pace
	var thump := sin(2.0 * gait_phase - 0.81) * pace
	var breath := sin(1.7 * time) * idle_weight() if not dying else 0.0
	var hitch := flourish() if not dying else 0.0
	var hoist := hitch * sin((flourish_t() - 0.30) * TAU)
	var sag := _cold * idle_weight() if not dying else 0.0
	torso.rotation.x += 0.07 + 0.10 * pace - 0.05 * breath - 0.17 * hoist + 0.23 * sag
	torso.rotation.z += 0.07 * roll - 0.10 * hitch
	head.rotation.x += -0.05 - 0.10 * pace + 0.12 * sag + 0.10 * hoist
	_pack.position.y += 0.10 * hoist + 0.015 * breath - 0.025 * thump
	_pack.rotation.z = -0.065 * roll + 0.08 * hitch
	_shovel.position += Vector3(0.015 * roll, 0.09 * pace + 0.014 * thump + 0.025 * breath + 0.05 * hoist - 0.06 * sag, -0.028 * pace)
	_shovel.rotation.z += 0.045 * roll + 0.045 * breath - 0.22 * hitch + 0.24 * sag
	_apron.rotation.z = 0.17 * roll
	_scuttle.rotation = Vector3(0.38 * sin(gait_phase - 0.9) * pace, 0.0, 0.06 + 0.10 * pace)

	# The swing: the blade drops back past his left hip on the wind-up and
	# comes round flat to his right as the hit lands.
	var cast_in := ease01(cast_t() / 0.16) * cast_env()
	var hit := ease01(attack_kick / 0.62)
	var back := windup_blend * (1.0 - hit)
	var swing := 1.0 - cast_in if cast_key != "Q" else 1.0
	_swing(back * swing, hit * swing, ease01((0.91 - attack_kick) / 0.40), _big)
	hot += 1.2 * back + 1.6 * hit

	var t := cast_t()
	var env := ease01(t / 0.10) * cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# The load catches: he heaves the blade back over his shoulder,
			# ready for the swing, which is the attack itself.
			var lift := env * (1.0 - hit) * (1.0 - back)
			var heave := ease01((t - 0.05) / 0.15)
			_lay(Vector3(0.11, 0.24 + 0.24 * heave, 0.32), Vector3(0.9, -0.20 + 0.62 * heave, -0.56 * heave), Vector3(0.32, 0.50, 1.0), lift)
			torso.rotation.y += (0.15 + 0.57 * heave) * lift
			torso.rotation.x += (0.32 - 0.46 * heave) * lift
			head.rotation.y -= 0.52 * lift
			_brace(lift * (1.0 - 0.52 * heave))
			hot += 3.0 * env
			fire += 0.8 * env
		"W":
			# Dig in, then heave: the blade comes up from the floor and stops
			# dead at chest height while the coals fly on.
			var fling := ease01((t - 0.09) / 0.11)
			var tip := ease01((t - 0.20) / 0.30)
			var at := Vector3(0.13, 0.31, 0.34).lerp(Vector3(0.04, 0.55 - 0.16 * tip, 0.50), fling)
			var along := Vector3(0.48, -0.54, 0.80).lerp(Vector3(0.15 - 0.52 * tip, 0.50 - 0.40 * tip, 1.0), fling)
			_lay(at, along, Vector3(0.0, 1.0, 0.25), env)
			_slide = lerpf(_slide, -0.17, env)
			torso.rotation.x += (0.43 - 0.55 * fling + 0.18 * tip) * env
			torso.rotation.y += (0.32 - 0.49 * fling - 0.22 * tip) * env
			head.rotation.y -= (0.22 - 0.32 * fling) * env
			_load.scale = Vector3.ONE * maxf(1.0 - ease01((t - 0.10) / 0.06) * minf(cast_pulse * 8.0, 1.0), 0.001)
			_brace(env)
			hot += 1.5 * env
		"E":
			# One haul on the whistle chain, elbow down, chest out.
			var pull := ease01((t - 0.08) / 0.12)
			var drive := ease01((t - 0.21) / 0.32)
			_free = env
			_free_at = Vector3(0.36, 0.85, -0.25).lerp(Vector3(0.56, 0.34, 0.12), pull)
			_lay(Vector3(-0.24, 0.45, 0.30), Vector3(-0.38, 0.87, 0.28), Vector3(-0.2, 0.0, 1.0), env)
			torso.rotation.x += (-0.10 - 0.20 * pull + 0.62 * drive) * env
			torso.rotation.z -= 0.20 * pull * env
			torso.rotation.y -= (0.34 - 0.56 * drive) * env
			head.rotation.x -= 0.16 * env
			_whistle.rotation.x = 0.5 * pull * env
			fire += 1.6 * env
		"R":
			# Door open, the scuttle tipped in over the shoulder, then the
			# shovel driven down as everything catches.
			var toss := ease01((t - 0.055) / 0.145)
			var slam := ease01((t - 0.31) / 0.22)
			var pour := toss * (1.0 - slam)
			_door.rotation.y = -2.15 * env * (1.0 - 0.32 * slam)
			_free = env * (1.0 - ease01((t - 0.53) / 0.17))
			torso.rotation.x += (-0.33 * toss + 0.74 * slam) * env
			torso.rotation.y += (0.55 * pour - 0.24 * slam) * env
			head.rotation.x -= 0.31 * pour * env
			var bucket := Vector3(0.33, 0.06, 0.02).lerp(torso.transform * Vector3(0.37, 1.04, -0.34), pour)
			bucket.x += 0.32 * sin(PI * pour)
			_scuttle.position = _scuttle.position.lerp(bucket, env)
			_scuttle.rotation.x -= 2.35 * ease01((pour - 0.52) / 0.48) * env
			_free_at = torso.transform.affine_inverse() * _scuttle.position + Vector3(0.05, 0.10, 0.04)
			_lay(Vector3(-0.28, 0.52, 0.34).lerp(Vector3(-0.08, 0.42, 0.34), slam),
				Vector3(-0.50, 0.82, 0.20).lerp(Vector3(0.46, 0.22, 0.9), slam), Vector3(-0.2, 0.0, 1.0), env)
			_brace(env * slam)
			fire += 4.0 * env
			hot += 3.0 * env * slam
	if _cut and cast_pulse > 0.0 and t < 0.14:
		_blend_from(ease01(t / 0.14))
	_fire_mat.emission_energy_multiplier = fire
	_hot_mat.emission_energy_multiplier = hot
	if dying:
		# The base pose keeps breathing after death. Give the fall a fixed
		# destination, independent of the clock and the last stride.
		hips.position = Vector3(0, hip_height, 0)
		hips.rotation = Vector3.ZERO
		torso.rotation = Vector3.ZERO
		leg_l.position.y = 0.0
		leg_r.position.y = 0.0
	_apron_on_legs()
	_hold()


## The flat swing at cock `back`, and at `hit` with the follow-through running
## from 0 to 1 (`go`). `big` 0 is an attack, 1 is Shovel Load.
func _swing(back: float, hit: float, go: float, big: float) -> void:
	if back > 0.0:
		_lay(Vector3(0.16, 0.30, 0.28), Vector3(1.0, 0.18 - 0.26 * big, -0.50), Vector3(0.35, 0.1, 1.0), back)
		hips.rotation.y += 0.18 * back
		torso.rotation.y += (0.36 + 0.22 * big) * back
		torso.rotation.x += 0.10 * back
		head.rotation.y -= (0.45 + 0.15 * big) * back
	if hit > 0.0:
		# Lead with the belt. Keep the cutting edge level through contact,
		# then let the blade carry the shoulders round past the other knee.
		var arc := (1.28 + 0.38 * big) * go
		var dip := 0.60 + 0.08 * big
		var pitch := lerpf(dip, 0.20, go)
		var turn := -0.17 - (0.48 + 0.17 * big) * go
		hips.rotation.y -= 0.17 * hit
		torso.rotation.y += (turn + 0.17) * hit
		torso.rotation.x = lerpf(torso.rotation.x, pitch, hit)
		head.rotation += Vector3(-0.65 * pitch, -0.78 * turn, 0) * hit
		var frame := Basis(Vector3.RIGHT, -pitch)
		var along := frame * Vector3(sin(-arc - turn), 0.02 - 0.10 * big, cos(-arc - turn))
		var at := frame * Vector3(0.16, 0.22 - 0.05 * big, 0.98)
		at = at.lerp(Vector3(-0.14, 0.43, 0.30), go)
		_lay(at, along, Vector3(-cos(arc + turn), 0.18, -sin(arc + turn)), hit)
		_slide = lerpf(-0.32, -0.12, go) * hit
	var plant := 0.34 * back + hit * (1.0 - 0.38 * go)
	hips.position.z += 0.40 * plant * (1.0 - move_blend)
	_brace(plant)


## Knees bent, left foot ahead, the feet kept on the floor.
func _brace(w: float) -> void:
	w *= 1.0 - move_blend
	hips.position.y -= 0.07 * w
	leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.42, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.40, w)


## The skirt hangs in front of the legs. Standing, the leading thigh pushes it
## out; walking, it rides ahead of both with a small flap in step.
func _apron_on_legs() -> void:
	var lead := maxf(-minf(leg_l.rotation.x, leg_r.rotation.x), 0.0) * 0.85
	var flap := minf(stride_scale, 1.0) * (0.34 - 0.06 * cos(2.0 * gait_phase))
	_apron.rotation.x = -lerpf(lead, flap, move_blend)


func _motion() -> void:
	super()
	_hold()


## Puts both fists where they hold the shovel, whatever the pose did with it.
func _hold() -> void:
	if _grip_l == null:
		return
	# A low carry can put the rear palm just beyond full extension.
	# Draw the handle in with the shoulder instead of losing the grip.
	if time > 0.0 and not dying:
		var reach := _shovel.transform * Vector3(0, GRIP_R, 0) - arm_r.position
		_shovel.position += reach.limit_length(LIMB * 1.985 + 0.045) - reach
	var shaft := _shovel.transform
	_bend(arm_r, _reach_r, _fore_r, _grip_r, shaft * Vector3(0, GRIP_R, 0), ELBOW_R)
	_bend(arm_l, _reach_l, _fore_l, _grip_l, (shaft * Vector3(0, GRIP_L + _slide, 0)).lerp(_free_at, _free), ELBOW_L)


## Bends one arm so its palm meets `target` (torso space): both halves are
## LIMB long and the elbow points toward `out`. The fist turns round the shaft
## so its wrist faces the forearm.
func _bend(arm: Node3D, reach: Node3D, fore: Node3D, grip: Node3D, target: Vector3, out: Vector3) -> void:
	var from := arm.position
	var full := LIMB * 1.985
	var d := maxf(from.distance_to(target), 0.12)
	var dir := (target - from) / d
	if d > full:
		from += dir * minf(d - full, 0.05)
		d = full
	var palm := from + dir * d
	var side := (out - dir * out.dot(dir)).normalized()
	if arm == arm_l:
		side = _ease_elbow(dir, side)
	var elbow := from + dir * d * 0.5 + side * sqrt(maxf(LIMB * LIMB - d * d * 0.25, 0.0))
	arm.rotation = Vector3.ZERO
	var upper := Transform3D(_limb_basis(from - elbow, side), from)
	reach.transform = arm.transform.affine_inverse() * upper
	fore.transform = upper.affine_inverse() * Transform3D(_limb_basis(elbow - palm, side), elbow)
	var held := _shovel.transform.affine_inverse()
	var wrist := held.basis * (elbow - palm)
	wrist.y = 0.0
	wrist = wrist.normalized() if wrist.length() > 0.01 else Vector3.BACK
	grip.transform = Transform3D(Basis(Vector3.UP.cross(wrist), Vector3.UP, wrist), held * palm)


## The left hand passes right over the way its elbow points (whistle, scuttle),
## where that way flips. Carry the last one along and turn it at a set rate.
func _ease_elbow(way: Vector3, side: Vector3) -> Vector3:
	var dir := way.normalized()
	var last := _elbow_side - dir * _elbow_side.dot(dir)
	if time > 0.0 and last.length() > 0.05 and dir != Vector3.ZERO:
		last = last.normalized()
		var turn := last.signed_angle_to(side, dir)
		side = last.rotated(dir, clampf(turn, -ELBOW_RATE * _dt, ELBOW_RATE * _dt))
	_elbow_side = side
	return side


## +Y up the limb, +Z toward the side the elbow points to.
static func _limb_basis(up: Vector3, side: Vector3) -> Basis:
	var y := up.normalized()
	var x := y.cross(side).normalized()
	return Basis(x, y, x.cross(y))


## The shovel leaves his hands as he goes, and rocks once on the deck.
func _death_extra(d: float) -> void:
	var down := ease01((d - 0.25) / 0.45)
	# The mask is proud of the chest: chin up, and room for the apron and belt.
	head.rotation.x = -0.55 * down
	position.y += 0.07 * down
	var release := ease01(d / 0.32)
	_blend_from(release)
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var chest := body * hips.transform * torso.transform
	var fall := ease01((d - 0.10) / 0.42)
	var rest := Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(-0.94, 0.0, 0.34), Vector3(0.0, 1.0, 0.0)).orthonormalized(), Vector3(-0.35, 0.05, 2.05))
	var at := (chest * _shovel.transform).interpolate_with(rest, fall)
	at.origin.y += 0.22 * sin(PI * fall) + 0.05 * sin(PI * clampf((d - 0.52) / 0.12, 0.0, 1.0))
	_shovel.transform = chest.affine_inverse() * at
	_load.scale = Vector3.ONE * maxf(1.0 - ease01((d - 0.35) / 0.15), 0.001)
	_door.rotation.y -= 1.85 * ease01((d - 0.52) / 0.16) - 0.15 * sin(PI * clampf((d - 0.68) / 0.12, 0.0, 1.0))
	var spread := ease01((d - 0.08) / 0.3)
	var palm := (_shovel.transform * Vector3(0, GRIP_L + _slide, 0)).lerp(_free_at, _free)
	_bend(arm_l, _reach_l, _fore_l, _grip_l, palm.lerp(Vector3(0.66, 1.00, 0.10), spread), ELBOW_L)
	_bend(arm_r, _reach_r, _fore_r, _grip_r, (_shovel.transform * Vector3(0, GRIP_R, 0)).lerp(Vector3(-0.60, 1.08, 0.10), spread), ELBOW_R)
	_apron.rotation.x = 0.0
	_hot_mat.emission_energy_multiplier = 1.3 * (1.0 - down)
	_fire_mat.emission_energy_multiplier = 1.4 * (1.0 - ease01((d - 0.3) / 0.6))
	_slot_mat.emission_energy_multiplier = 2.0 * (1.0 - ease01((d - 0.5) / 0.4))
