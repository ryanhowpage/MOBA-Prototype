class_name ResultsStage
extends Node
## The live scene behind the results' Summary (ui/results_summary.gd): one
## Voyager in front of its team's core with its teammates behind it, filmed
## in the match scene that is still open. The winning team's MVP stands there,
## or the player after a loss (their base has fallen, so the rubble is behind
## them).
##
## Presentation only, like MatchEnding: the Voyagers are models of their own,
## so it doesn't matter who was dead or out of sight, or that the Top Plays
## take the real ones away. It shows while open() and puts everything back on
## close().

## Meters in front of the core, and between the teammates.
const IN_FRONT := 7.0
const SPACING := 1.75
const MOST := 5
## Units this close are hidden while the scene shows.
const CLEARING := 16.0
const FOV := 32.0
## How much of the picture's height the one in front fills, and where the feet are.
const FILLS := 0.57
const FEET := 0.79
## The camera comes in over this many seconds, then drifts.
const ARRIVE := 2.6
const DRIFT_PERIOD := 26.0
const FLOURISH_EVERY := 9.0

## Off without a picture (headless), as in MatchEnding.
static var enabled := DisplayServer.get_name() != "headless"

## Who stands there, the one in front first: {"data", "skin", "team"}.
var _cast: Array = []
var _models: Array = []
var _at := Vector3.ZERO
var _tall := 2.0
var _cam: Camera3D
var _open := false
var _wanted := false
var _t := 0.0
var _flourish := 1.2
var _flourishes := 0
var _sweep := 0.0
## Everything hidden for the scene: node -> was shown.
var _hidden := {}


## The scene for these results, or null when there is none to show. `lead` is
## the row (MatchStats) of the one in front.
static func make(rows: Array, lead: Dictionary) -> ResultsStage:
	if not enabled or lead.is_empty() or not is_instance_valid(Game.world) or not Game.camera is CameraRig:
		return null
	var core: Node3D = null
	for n in Game.world.get_children():
		if n is CoreStructure and n.team == int(lead.team):
			core = n
	if core == null:
		return null
	var out := ResultsStage.new()
	out.name = "ResultsStage"
	out._at = Vector3(core.global_position.x, 0.0, core.global_position.z + IN_FRONT)
	var line := rows.filter(func(r: Dictionary) -> bool: return int(r.team) == int(lead.team) and r != lead)
	line.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.get("score", 0.0) > b.get("score", 0.0))
	line.push_front(lead)
	for r: Dictionary in line.slice(0, MOST):
		var d := PostGameScreen._voyager(str(r.get("champion", "")))
		if d != null:
			out._cast.append({"data": d, "skin": _skin_of(r), "team": int(r.team)})
	return out if not out._cast.is_empty() else null


## The skin a row's Voyager wore in the match.
static func _skin_of(r: Dictionary) -> String:
	for u in Game.units:
		if is_instance_valid(u) and u is Champion and int(u.get_meta("net_id", u.get_instance_id())) == int(r.id):
			return VoyagerSkins.worn(u)
	return ""


func _init() -> void:
	# After the units, the camera and the clips have had their turn.
	process_priority = 110
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_open() -> bool:
	return _open


func open() -> void:
	_wanted = true
	if _open or not is_instance_valid(Game.world):
		return
	_open = true
	_t = 0.0
	_sweep = 0.0
	_cam = Camera3D.new()
	_cam.fov = FOV
	Game.world.add_child(_cam)
	_aim()
	_cam.make_current()
	FogOverlay.lifted = true


func close() -> void:
	_wanted = false
	_put_back()


func _put_back() -> void:
	if not _open:
		return
	_open = false
	FogOverlay.lifted = false
	for m in _models:
		if is_instance_valid(m):
			m.queue_free()
	_models.clear()
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = _hidden[n]
	_hidden.clear()
	if is_instance_valid(_cam):
		_cam.queue_free()
	if is_instance_valid(Game.camera) and Game.camera.is_inside_tree():
		Game.camera.make_current()


## The HUD moves the results to a layer of their own once they are built.
func _enter_tree() -> void:
	if _wanted:
		open()


func _exit_tree() -> void:
	_put_back()


func _process(_delta: float) -> void:
	if not _open:
		return
	if not is_instance_valid(_cam) or not is_instance_valid(Game.world):
		close()
		return
	# The Top Plays change the speed of time; the scene isn't part of them.
	var delta := minf(_delta / maxf(Engine.time_scale, 0.01), 0.1)
	_t += delta
	_sweep -= delta
	if _sweep <= 0.0:
		_sweep = 0.5
		_find_clutter()
	for n in _hidden:
		if is_instance_valid(n):
			n.visible = false
	if _models.size() < _cast.size():
		_add_model()
	for m in _models:
		if m != null:
			m.update_state(delta, 0.0, 1.0, false, false)
	_flourish -= delta
	if _flourish <= 0.0:
		_flourish = FLOURISH_EVERY
		_flourishes += 1
		if _models[0] != null:
			if _flourishes % 2 == 1:
				_models[0].on_cast("")
			else:
				_models[0].on_attack()
	_aim()


## One model a frame, the one in front first. None in open() itself: building
## the results already takes that frame, and the HUD's move to another layer
## opens the scene twice.
func _add_model() -> void:
	var i := _models.size()
	var who: Dictionary = _cast[i]
	var m := ChampionModel.create(who.data, Game.team_color(who.team), who.skin)
	_models.append(m)
	if m == null:
		return
	Game.world.add_child(m)
	m.update_state(0.0, 0.0, 1.0, false, false)
	m.position = place(i)
	if i == 0:
		_tall = clampf(VoyagerPedestal.bounds(m, Transform3D.IDENTITY).end.y, 1.7, 3.2)
	else:
		# Turned a little to the one in front.
		m.rotation.y = -0.05 * (m.position.x - _at.x)


## Where number `i` stands: the first in front, the others behind it to the
## left and right in turn.
func place(i: int) -> Vector3:
	if i == 0:
		return _at
	var out := ceili(i / 2.0)
	var side := -1.0 if i % 2 == 1 else 1.0
	return _at + Vector3(side * out * SPACING, 0.0, -1.6 - 0.8 * out)


## The camera stands on the match camera's side, which the maps are built to
## be seen from. Low, and a little to the side as it drifts.
func _aim() -> void:
	var half := tan(deg_to_rad(FOV * 0.5))
	var far := _tall / FILLS / (2.0 * half)
	far *= 1.0 + 0.35 * (1.0 - ease(clampf(_t / ARRIVE, 0.0, 1.0), 0.3))
	var turn := 0.07 * sin(_t * TAU / DRIFT_PERIOD) - 0.16 * (1.0 - ease(clampf(_t / ARRIVE, 0.0, 1.0), 0.3))
	# The height that puts the feet at FEET of the picture.
	var mid := (FEET - 0.5) * 2.0 * half * far
	var eye := _at + Vector3(0, mid + 0.25, far).rotated(Vector3.UP, turn)
	_cam.look_at_from_position(eye, _at + Vector3(0, mid, 0))


## Units, bars and name plates around the scene, and the buildings between the
## camera and the line.
func _find_clutter() -> void:
	for u in Game.units:
		if not is_instance_valid(u) or _hidden.has(u):
			continue
		var near := Game.flat_dist(u.global_position, _at) < CLEARING
		if u.is_champion or (near and (not u.is_structure or u.global_position.z > _at.z - 3.5)):
			_hidden[u] = u.visible
	for n in Game.world.find_children("*", "Label3D", true, false):
		if not _hidden.has(n):
			_hidden[n] = n.visible
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		for key in ["_bar_root", "_name_label", "_cd_label", "_mana_root"]:
			var n = u.get(key)
			if n is Node3D and is_instance_valid(n) and not _hidden.has(n):
				_hidden[n] = n.visible
