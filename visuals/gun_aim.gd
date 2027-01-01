class_name GunAim
extends RefCounted
## Keeps a Voyager's gun on target while it fires, and both hands on a gun
## that needs two. Ryan, December 21: every barrel points along the shot. The
## model script still poses everything; this turns the arm by whatever is
## missing, from the wind-up until the shot has left the muzzle, then lets go,
## so the kick plays right after the shot and not before it. A pose that
## already aims true is left as it is. The whole arm turns, never the gun in
## the fist, so a grip can't come loose.
## The table below says which guns, so a model script needs no code of its own.
## Presentation only: nothing here touches damage or timing.
##
## A row is {"guns": [gun, ...], "casts": {key: [ready, left]}}. `ready` is
## the seconds from the cast until the barrel must be on target and `left`
## when the shot is out. A gun holds:
##   "node":    the model script's variable for the gun ("_guns[1]" for one of
##              an array), and "barrel", the way its barrel points (gun space).
##   "arm":     the arm that holds it; left out for a gun that turns by itself.
##   "other":   the arm on the same gun: it follows, and the chest does the
##              sideways part, so both hands stay where they were on it.
## Row options:
##   "attack":  false when the basic attack doesn't fire the gun.
##   "when":    the model script's variable that says the gun is in use.
##   "stance":  a long gun held in both hands at all times: {"grip": where the
##              other hand holds it (gun space), "blade": how far the chest
##              turns side-on (radians), "level": 0..1, how much of the aim it
##              keeps at rest, "casts": the abilities that keep the hold,
##              "still": nodes on the chest that don't turn side-on with it}.
const FORWARD := Vector3(0, 0, 1)
const DOWN := Vector3(0, -1, 0)
const ROWS := {
	"photon": {
		"guns": [{"node": "_rifle", "barrel": FORWARD, "arm": "arm_r", "other": "arm_l"}],
		"casts": {"R": [0.12, 0.95]},
		"stance": {"grip": Vector3(0, -0.096, 0.115), "blade": -0.72, "level": 0.8, "casts": ["R"],
			"still": "_mirrors"},
	},
	"vela": {
		"guns": [{"node": "_rifle", "barrel": FORWARD, "arm": "arm_r"}],
		"casts": {"Q": [0.05, 0.1]},
	},
	"vesper": {
		"guns": [{"node": "_gun", "barrel": FORWARD}],
		"casts": {"Q": [0.05, 0.1], "R": [0.04, 0.11]},
	},
	# Her model puts both hands back on the cannon itself (hold_gun).
	"broadside": {
		"guns": [{"node": "_gun", "barrel": FORWARD}],
		"casts": {},
	},
	# Folded, its barrel always points ahead. Last Call aims for half a second.
	"hoo_ahn": {
		"guns": [{"node": "_cradle", "barrel": FORWARD}],
		"casts": {"Q": [0.35, 0.55]},
		"when": "_out",
	},
	"payload": {
		"guns": [{"node": "_rifle", "barrel": DOWN, "arm": "arm_r", "other": "arm_l"}],
		"casts": {"Q": [0.3, 0.45], "R": [0.3, 0.55]},
	},
	"goobler": {
		"guns": [{"node": "_launcher", "barrel": DOWN, "arm": "arm_r"}],
		"casts": {"Q": [0.07, 0.13]},
	},
	"truss": {
		"guns": [{"node": "_driver", "barrel": FORWARD}],
		"casts": {},
	},
	"drydock": {
		"guns": [{"node": "hand_r", "barrel": DOWN, "arm": "arm_r", "other": "arm_l"}],
		"casts": {"Q": [0.05, 0.1]},
		"attack": false,
	},
	"maser": {
		"guns": [{"node": "_fork", "barrel": FORWARD}],
		"casts": {"Q": [0.05, 0.1], "R": [0.12, 0.6]},
	},
	# Only the Far half shoots; in Near the launcher hangs at the side.
	"gemini": {
		"guns": [{"node": "_launcher", "barrel": FORWARD, "arm": "arm_l"}],
		"casts": {"Q": [0.05, 0.1]},
		"when": "_far",
	},
	"spall": {
		"guns": [{"node": "_gun", "barrel": FORWARD}],
		"casts": {"Q": [0.05, 0.1]},
	},
	"wingman": {
		"guns": [{"node": "_gun_r", "barrel": FORWARD}, {"node": "_gun_l", "barrel": FORWARD}],
		"casts": {"Q": [0.05, 0.3]},
	},
	"tachyon": {
		"guns": [
			{"node": "_guns[1]", "barrel": FORWARD, "arm": "arm_r"},
			{"node": "_guns[0]", "barrel": FORWARD, "arm": "arm_l"},
		],
		"casts": {"W": [0.05, 0.1]},
	},
	"strafe": {
		"guns": [
			{"node": "_gun_r", "barrel": DOWN, "arm": "arm_r"},
			{"node": "_gun_l", "barrel": DOWN, "arm": "arm_l"},
		],
		"casts": {"E": [0.06, 0.4]},
	},
}
## Seconds the barrel stays on target after a basic attack leaves, and how
## long it then takes to let go.
const HOLD := 0.05
const LET_GO := 0.08
## Seconds a stance takes to open for an ability that needs the hands, and to
## close again after it.
const STANCE_TIME := 0.07
## How far forward (-1..1) a barrel must point before an attack aims it at all,
## and in full.
const BACKWARD := -0.7
const SIDEWAYS := 0.4
## How far (m) the other arm's shoulder may give to reach its grip.
const GIVE := 0.07

var _model: ChampionModel
var _row: Dictionary
var _guns: Array[Node3D] = []
## Seconds since the last basic attack left, and the wind-up's own weight.
var _since := INF
var _wind := 0.0
## How much of the stance is held, and how much of the aim a stun leaves.
var _held := 1.0
var _awake := 1.0
## Every node turned last frame, with the transform its script had given it.
var _turned: Dictionary = {}
## Hot Mags fires independently of the walk. Store the direction at
## release, not the target node (it can disappear before the flash).
var shot_direction := Vector3.ZERO
var _turn_side := 1.0
var _check_motion := false


## The aim for model `m`, or null when it has no gun in the table.
static func attach(m: ChampionModel, id: String) -> GunAim:
	if not ROWS.has(id):
		return null
	var out := GunAim.new()
	out._model = m
	out._row = ROWS[id]
	for g in out._row.guns:
		var node := _node(m, g.node)
		if node == null:
			push_warning("GunAim: %s has no gun node %s" % [id, g.node])
			return null
		out._guns.append(node)
	return out


static func _node(m: ChampionModel, path: String) -> Node3D:
	if path.ends_with("]"):
		var list: Array = m.get(path.get_slice("[", 0))
		return list[int(path.get_slice("[", 1))]
	return m.get(path) as Node3D


func attacked() -> void:
	_since = 0.0
	_wind = 0.0
	shot_direction = Vector3.ZERO


func moving_shot(direction: Vector3, from_event := false) -> void:
	if _model.voyager_id != "strafe" or _model.dying or _model.stunned:
		return
	direction.y = 0.0
	# Online the attack can arrive before the first walking frame. Only
	# commit the turn if the puppet is walking now or on its next pose.
	_check_motion = from_event and _model.move_blend <= 0.01
	shot_direction = direction.normalized()
	var local := _model.global_basis.inverse() * shot_direction
	_turn_side = signf(local.x) if absf(local.x) > 0.001 else (-1.0 if _fires(0, false) else 1.0)


## Puts back what apply() turned, before the model poses again.
func undo() -> void:
	# Avoid a keys() allocation on every pose. Never advance the dictionary
	# iterator past a freed key, even if another part reused its address.
	for n in _turned:
		if not is_instance_valid(n):
			for part in _turned.keys():
				if is_instance_valid(part):
					part.transform = _turned[part]
			break
		n.transform = _turned[n]
	_turned.clear()
	if _model.sculpted != null:
		_model.sculpted.stiff.clear()


## Back on its feet: nothing turned, and nothing left of the last shot.
func reset() -> void:
	undo()
	shot_direction = Vector3.ZERO
	_since = INF
	_wind = 0.0
	_held = 1.0
	_awake = 1.0


## Every frame, after the model is posed.
func apply(delta: float) -> void:
	if shot_direction != Vector3.ZERO:
		var pin_down := _model.cast_key == "E" and _model.cast_pulse > 0.0 and _model.cast_t() * _model.cast_len < _since
		if _model.dying or _model.stunned or _model.winding_up or pin_down or _since >= HOLD + 0.20 or (_check_motion and _model.move_blend <= 0.01):
			shot_direction = Vector3.ZERO
		_check_motion = false
	if _model.dying:
		_since = INF
		_wind = 0.0
		return
	_awake = move_toward(_awake, 0.0 if _model.stunned else 1.0, delta / LET_GO)
	_wind = maxf(_model.windup_blend, _wind) if _model.winding_up else move_toward(_wind, 0.0, delta * 6.0)
	var stance: Dictionary = _row.get("stance", {})
	var hold := 0.0
	if not stance.is_empty():
		# cast_env() is full from a cast's first frame, so the stance opens
		# over a few frames of its own.
		var open := _model.cast_env() if _model.cast_pulse > 0.0 and not _model.cast_key in stance.casts else 0.0
		_held = move_toward(_held, 1.0 - open, delta / STANCE_TIME)
		hold = ChampionModel.ease01(_held)
	if hold > 0.0:
		_keep(_model.torso)
		_keep(_model.head)
		_model.torso.rotation.y += stance.blade * hold
		_model.head.rotation.y -= stance.blade * hold
		for n: Node3D in _model.get(stance.still):
			_keep(n)
			n.transform = Transform3D(Basis(Vector3.UP, -stance.blade * hold)) * n.transform
	if shot_direction != Vector3.ZERO:
		_moving_aim()
		_since += delta
		return
	for i in _guns.size():
		var w := _weight(i) * ChampionModel.ease01(_awake)
		if hold > 0.0:
			w = maxf(w, stance.level * hold * (1.0 - _model.attack_kick))
		if w > 0.0:
			_aim(i, w, not stance.is_empty())
	if hold > 0.0:
		var other: Node3D = _model.get(_row.guns[0].other)
		if _model.sculpted != null:
			_model.sculpted.stiff[other] = hold
		_reach(other, drawn(0) * stance.grip, hold, GIVE)
	_since += delta


## Split the turn across the chest, shoulder and wrist. The inside
## arm stays out in front of the chest, even on a shot straight back.
func _moving_aim() -> void:
	var w := 1.0 - ChampionModel.ease01((_since - HOLD) / 0.20)
	var target := (_model.global_basis.inverse() * shot_direction).normalized()
	var yaw := atan2(target.x, target.z)
	if absf(yaw) > PI * 0.85 and signf(yaw) != _turn_side:
		yaw += TAU * _turn_side
	var chest := clampf(yaw * 0.60, -1.52, 1.52)
	var facing := BlendedBody.model_xform(_model, _model.torso).basis.z
	var twist := chest - atan2(facing.x, facing.z)
	_turn(_model.torso, Quaternion(Vector3.UP, twist * w))
	_turn(_model.head, Quaternion(Vector3.UP, clampf(yaw - chest, -0.75, 0.75) * w))
	for i in 2:
		if not _fires(i, false):
			continue
		var arm := _model.arm_r if i == 0 else _model.arm_l
		var hand := _model.hand_r if i == 0 else _model.hand_l
		if _model.sculpted != null:
			_model.sculpted.stiff[arm] = w
		var inside := (i == 0) == (yaw > 0.0)
		var reach := clampf(yaw - chest, -0.54, 0.54) if inside else (yaw - chest) * 0.74
		var forward := FORWARD.rotated(Vector3.UP, chest * w + reach)
		var axis := (BlendedBody.model_xform(_model, arm).basis * DOWN).normalized()
		_turn(arm, Quaternion.IDENTITY.slerp(_between(axis, forward), w))
		var barrel := (drawn(i).basis * DOWN).normalized()
		_turn(hand, Quaternion.IDENTITY.slerp(_between(barrel, target), w))


## How much of the aim gun `i` holds right now, 0..1.
func _weight(i: int) -> float:
	var w := 0.0
	if _row.has("when") and not _model.get(_row.when):
		return w
	if _row.get("attack", true):
		if _wind > 0.0 and _fires(i, true):
			w = ChampionModel.ease01(_wind * 1.5)
		if _fires(i, false):
			w = maxf(w, 1.0 - ChampionModel.ease01((_since - HOLD) / LET_GO))
	if _model.cast_pulse > 0.0 and _row.casts.has(_model.cast_key):
		var times: Array = _row.casts[_model.cast_key]
		var t := _model.cast_t() * _model.cast_len
		w = maxf(w, ChampionModel.ease01(t / times[0]) * (1.0 - ChampionModel.ease01((t - times[1]) / LET_GO)))
	return w


## True when gun `i` fires the basic attack that is winding up (`next`) or
## that just left.
func _fires(i: int, next: bool) -> bool:
	match _model.voyager_id:
		"strafe":
			if _model.call("next_both") if next else _model.get("_last_both"):
				return true
			return bool(_model.get("_next_right" if next else "_last_right")) == (i == 0)
		"tachyon":
			# Causality Loop fires both pistols.
			var loop = _model.get_parent().get("loop_time") if _model.get_parent() != null else null
			return i == 0 or (loop != null and float(loop) > 0.0)
	return true


## Turns gun `i` toward straight ahead by share `w`. `arms`: the arm does all
## of it, because the other hand reaches for the gun afterward.
func _aim(i: int, w: float, arms: bool) -> void:
	var g: Dictionary = _row.guns[i]
	var arm: Node3D = _model.get(g.arm) if g.has("arm") else _guns[i]
	var other: Node3D = _model.get(g.other) if g.has("other") and not arms else null
	# While the legs run on, "ahead" is where the upper body aims.
	var ahead := Basis(Vector3.UP, _model.ahead)
	var from := (drawn(i).basis * (g.barrel as Vector3)).normalized()
	var seen := from * ahead
	# A barrel that points backward for a moment (a roll, a full turn) comes
	# round by itself; forcing it forward would whip the arm around. The
	# abilities in the table fire the gun, so those always aim.
	if not (_model.cast_pulse > 0.0 and _row.casts.has(_model.cast_key)):
		w *= smoothstep(BACKWARD, SIDEWAYS, seen.z)
	if w <= 0.0:
		return
	var at := Vector3.ZERO
	if other != null:
		# Where the other hand holds the gun, to keep it there. Its elbow
		# straightens by `w`, so what counts goes from the straight arm's
		# hand to the drawn one.
		var hand: Node3D = _model.hand_l if other == _model.arm_l else _model.hand_r
		at = BlendedBody.model_xform(_model, hand).origin
		if _model.sculpted != null:
			at = at.lerp(_model.sculpted.drawn(hand).origin, w)
		at = drawn(i).affine_inverse() * at
		# The chest turns only for a barrel that is roughly forward already.
		_turn(_model.torso, Quaternion(Vector3.UP, -atan2(seen.x, seen.z) * w * smoothstep(0.0, 0.4, seen.z)))
	if _model.sculpted != null:
		for a in [arm, other]:
			if a != null:
				_model.sculpted.stiff[a] = w
	# Twice at most: the elbow gives a little when the arm is only partly held.
	from = (drawn(i).basis * (g.barrel as Vector3)).normalized()
	var to := ahead * Vector3(0, 0, 1)
	if w < 1.0:
		to = Quaternion.IDENTITY.slerp(_between(from, to), w) * from
	for pass_n in 2:
		if pass_n > 0:
			from = (drawn(i).basis * (g.barrel as Vector3)).normalized()
		if from.dot(to) > 0.99999:
			break
		var q := _between(from, to)
		_turn(arm, q)
		if other != null:
			_turn(other, q)
	if other != null:
		_reach(other, drawn(i) * at, 1.0, 0.0)
	if not g.has("arm") and _model.has_method("hold_gun"):
		_keep(_model.arm_l)
		_keep(_model.arm_r)
		_model.call("hold_gun")


## Gun `i` as it is drawn, in model space: a sculpted mesh bends the elbows,
## so a gun in a hand is not quite where its own node says.
func drawn(i: int) -> Transform3D:
	if _model.sculpted != null:
		return _model.sculpted.drawn(_guns[i])
	return BlendedBody.model_xform(_model, _guns[i])


## The turn from direction `from` to `to` (unit vectors). Opposite ones have no
## shortest way, so those go over the top.
static func _between(from: Vector3, to: Vector3) -> Quaternion:
	if from.dot(to) < -0.999:
		var axis := Vector3.RIGHT - to * to.x
		return Quaternion((axis if axis.length() > 0.1 else Vector3.UP).normalized(), PI)
	return Quaternion(from, to)


## Turns `n` in place by `q` (model space).
func _turn(n: Node3D, q: Quaternion) -> void:
	_keep(n)
	var up := BlendedBody.model_xform(_model, n.get_parent()).basis.orthonormalized()
	n.basis = up.inverse() * Basis(q) * up * n.basis


## Swings `arm` so its hand is at `target` (model space); the shoulder gives
## up to `give` when that is nearer or farther than the arm is long.
func _reach(arm: Node3D, target: Vector3, w: float, give: float) -> void:
	_keep(arm)
	var hand: Node3D = _model.hand_l if arm == _model.arm_l else _model.hand_r
	var up := BlendedBody.model_xform(_model, arm.get_parent())
	var t := up.affine_inverse() * target
	var gap := t - arm.position
	var length := hand.position.length()
	if gap.length() < 0.001 or length < 0.001:
		return
	var aim := _between((arm.basis * hand.position).normalized(), gap.normalized())
	arm.basis = Basis(Quaternion.IDENTITY.slerp(aim, w)) * arm.basis
	arm.position += gap.normalized() * clampf(gap.length() - length, -give, give) * w


func _keep(n: Node3D) -> void:
	if not _turned.has(n):
		_turned[n] = n.transform
