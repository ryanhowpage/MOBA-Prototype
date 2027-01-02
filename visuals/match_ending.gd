class_name MatchEnding
extends CanvasLayer
## The end of a match, shown before the results: the camera goes to the losing
## team's core, the base comes down, then the winning team walks up in front
## of its own core with its names underneath. About seven seconds, and Space,
## Esc or the Skip button ends it at any time.
##
## Presentation only. The match is already over: the server has sent the
## result and its countdown runs on. The HUDs begin() it and show the results
## when it is finished. The winners are models of their own, so they stand
## there whoever was dead, far away or out of sight, and after a surrender.
##
## Not shown (wanted) with too little of the results' time left, to someone
## who joins after the end, or when a replay jumps past it.

## `results`: go on to the results. False when a replay went back instead.
signal finished(results: bool)

const GROUP := &"match_ending"
## Seconds: the camera reaches the core, the core bursts, the winners appear, the end.
const ARRIVE := 0.9
const BLAST := 1.0
const CUT := 3.7
const LENGTH := 7.0
## Each cut dips to black for this long on both sides.
const DIP := 0.22
## Presses this early were meant for the fight.
const SKIP_AFTER := 0.6
## The results must have at least this many seconds left on the server's clock.
const MIN_RESULTS := 15.0
## The losing team's buildings this close to the core fall with it (meters).
const BASE_REACH := 26.0
## Farther than this the camera cuts to the core instead of flying there.
const FLY := 40.0
## Units this close to where the winners stand are hidden while they do.
const CLEARING := 15.0
## The most Voyagers in the line, the space between them and how far in front
## of their core they stand.
const MOST := 5
const SPACING := 1.95
const IN_FRONT := 6.0
const WALK := 2.6
const WALK_TIME := 1.0

## Off in tests that look at the results right after the match (headless).
static var enabled := DisplayServer.get_name() != "headless"
## Set while a replay shows a moment after the end.
static var held_off := false
## The ending on screen, or null.
static var playing: MatchEnding = null

var winner := -1
var _t := 0.0
var _over := false
var _cam: Camera3D
var _from: Transform3D
var _flies := false
## The losing core's place, or null when the map has none left to show.
var _fall_at = null
var _loser := -1
var _stage_at := Vector3.ZERO
## Rubble waiting to fall: [seconds, StructureDebris or null for the core's own].
var _falls: Array = []
## Units that stay hidden from now on, and those hidden only under the winners.
var _gone: Array = []
var _cleared := {}
## Bars, name plates and prices in the world, hidden for the whole ending: node -> was shown.
var _plates := {}
## The winners' units, in the order they stand, and their models.
var _line: Array = []
var _models: Array = []
var _cheered := 0
var _staged := false
var _view: Control


## Whether the match that just ended gets an ending.
static func wanted(tree: SceneTree) -> bool:
	SpeedTest.stop()  # the match is over: the player's own switches decide
	if not enabled or not Display.effect("match_ending") or held_off or playing != null or Game.practice != null or tree.has_group(&"referee_match_replay"):
		return false
	if not is_instance_valid(Game.world) or not Game.world.get("_started") or not Game.camera is CameraRig:
		return false
	var player := tree.root.get_node_or_null(ReplayPlayer.NODE_NAME) as ReplayPlayer
	if player != null and player.is_landing():
		return false
	var net := tree.root.get_node_or_null(DedicatedServer.NODE_NAME) as DedicatedServer
	return net == null or net.replaying or net.winner_team < 0 or net.results_time >= MIN_RESULTS


## Starts it in the match world, or returns null when there is none to show.
static func begin(tree: SceneTree, winner_team: int) -> MatchEnding:
	if not wanted(tree):
		return null
	var e := MatchEnding.new()
	e.name = "MatchEnding"
	e.winner = winner_team
	playing = e
	Game.world.add_child(e)
	return e


func _ready() -> void:
	add_to_group(GROUP)
	layer = 24
	# After the units, the camera and the snapshots have had their turn.
	process_priority = 110
	var rig: CameraRig = Game.camera
	_from = rig.global_transform
	_find_fall()
	_line = _winners()
	_stage_at = _find_stage()
	_flies = _fall_at != null and Game.flat_dist(rig.looking_at(), _fall_at) < FLY
	rig.set_process(false)
	_cam = Camera3D.new()
	_cam.fov = rig.fov
	add_child(_cam)
	_cam.global_transform = _from
	_cam.make_current()
	FogOverlay.lifted = true
	if _fall_at == null:
		_t = CUT
	else:
		# The rig stays under the picture, so the sounds come from there.
		rig.look_at_point(_fall_at)
	_view = View.new()
	_view.ending = self
	add_child(_view)
	_hide_plates()


func _exit_tree() -> void:
	if playing == self:
		playing = null
		FogOverlay.lifted = false


# -------------------------------------------------------------- the picture

func _process(delta: float) -> void:
	for u in _gone:
		if is_instance_valid(u):
			u.visible = false
	if _over:
		return
	var player := get_tree().root.get_node_or_null(ReplayPlayer.NODE_NAME) as ReplayPlayer
	if player != null and player.ran_out():
		# The recording stops here, and time with it.
		finish()
		return
	# A slow frame doesn't skip the fall.
	_t += minf(delta, 0.1)
	# Holdout's waves win without a Voyager to show: the ending is the fall.
	if _t >= (CUT if _line.is_empty() else LENGTH):
		finish()
		return
	_keep_plates_off()
	while not _falls.is_empty() and _t >= _falls[0][0]:
		_fall(_falls.pop_front())
	# One model a frame, long before they are on screen.
	if _models.size() < _line.size():
		_models.append(_model_of(_line[_models.size()], _models.size()))
	if _t >= CUT:
		_show_winners(delta)
	else:
		_show_fall()
	_view.queue_redraw()


func _show_fall() -> void:
	var at: Vector3 = _fall_at
	var k := _t / CUT
	# From the match camera's side: the map is built to be seen from there.
	var off := Vector3(0, 11.0 - 2.0 * k, 17.0 - 3.0 * k).rotated(Vector3.UP, lerpf(-0.12, 0.16, k))
	var to := Transform3D(Basis.IDENTITY, at + off).looking_at(at + Vector3(0, 1.6, 0))
	if _flies and _t < ARRIVE:
		var e := smoothstep(0.0, ARRIVE, _t)
		to = Transform3D(Basis(_from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), e)), _from.origin.lerp(to.origin, e))
	# The ground shakes with the blast.
	var shake := clampf(1.0 - (_t - BLAST) / 0.7, 0.0, 1.0) if _t >= BLAST else 0.0
	to.origin += Vector3(sin(_t * 71.0), sin(_t * 83.0 + 1.0), 0.0) * 0.16 * shake * shake
	_cam.global_transform = to
	_cam.fov = 45.0


func _show_winners(delta: float) -> void:
	if not _staged:
		_staged = true
		Audio.play_result(winner)
		(Game.camera as CameraRig).look_at_point(_stage_at)
		_clear_stage()
	for u in _cleared:
		if is_instance_valid(u):
			u.visible = false
	var t := _t - CUT
	for i in _models.size():
		var m: ChampionModel = _models[i]
		if m == null:
			continue
		var walk := clampf(t / WALK_TIME, 0.0, 1.0)
		m.position = _place(i) - Vector3(0, 0, WALK * (1.0 - walk))
		m.update_state(delta, WALK / WALK_TIME if walk < 1.0 else 0.0, WALK / WALK_TIME, false, false)
	# One after the other, from the middle out.
	while _cheered < _models.size() and t >= WALK_TIME + 0.15 + 0.16 * _cheered:
		if _models[_cheered] != null:
			_models[_cheered].on_cast("")
		_cheered += 1
	var k := smoothstep(0.0, 1.0, t / (LENGTH - CUT))
	var wide := 0.88 + 0.12 * clampf(_line.size() / 5.0, 0.0, 1.0)
	var eye := _stage_at + Vector3(lerpf(-1.6, 0.5, k), 2.5, lerpf(9.8, 8.4, k) * wide)
	_cam.fov = 40.0
	_cam.look_at_from_position(eye, _stage_at + Vector3(0, 1.45, 0))


# -------------------------------------------------------------- the fall

## Finds the core that fell. After a surrender it still stands, and its
## buildings are on their way out: copies of them fall in the picture.
func _find_fall() -> void:
	var cores := []
	var around := []
	for n in Game.world.get_children():
		if not n is Unit or not n.is_structure or n.team == winner:
			continue
		if n is CoreStructure:
			cores.append(n)
		elif StructureDebris.kind_of(n) != "" and n.alive:
			around.append(n)
	if cores.is_empty():
		return
	# The Delta: the team that went out last.
	var core = cores[0]
	for c in cores:
		if not c.alive or (not Game.eliminated.is_empty() and c.team == Game.eliminated[-1]):
			core = c
	_fall_at = Vector3(core.global_position.x, 0.0, core.global_position.z)
	_loser = core.team
	_gone.append(core)
	var own := _rubble_at(_fall_at)
	if own == null:
		own = StructureDebris.crumble(Game.world, core, true)
	elif own != null:
		own.hold()
	_falls.append([BLAST, null])
	around = around.filter(func(u) -> bool: return u.team == core.team and Game.flat_dist(u.global_position, _fall_at) < BASE_REACH)
	around.sort_custom(func(a, b) -> bool:
		return Game.flat_dist(a.global_position, _fall_at) < Game.flat_dist(b.global_position, _fall_at))
	for i in around.size():
		_falls.append([BLAST + 0.3 + 0.2 * i, StructureDebris.crumble(Game.world, around[i], true)])
		_gone.append(around[i])


func _rubble_at(at: Vector3) -> StructureDebris:
	for d in get_tree().get_nodes_in_group("structure_debris"):
		if d is StructureDebris and not d.is_queued_for_deletion() and Game.flat_dist(d.global_position, at) < 1.0:
			return d
	return null


func _fall(row: Array) -> void:
	if row[1] != null:
		if is_instance_valid(row[1]):
			row[1].release()
		return
	# Looked up now: online the core's own death can arrive a moment late.
	var d := _rubble_at(_fall_at)
	if d != null:
		d.release()
	if not AbilityFx.enabled():
		return
	var root := AbilityFx.spawn_root(_fall_at, 2.0)
	if root == null:
		return
	var col := Game.team_color(_loser)
	AbilityFx.pillar(root, Vector3.ZERO, col, 14.0, 2.2, 0.9)
	AbilityFx.flash(root, Vector3(0, 2.0, 0), col, 5.0, 0.4)
	AbilityFx.shock_ring(root, Vector3.ZERO, col, 11.0, 0.8, 0.12)


# -------------------------------------------------------------- the winners

## The winning team, the one to look at first: the player if they won, else
## the MVP.
func _winners() -> Array:
	var team := Game.units.filter(func(u) -> bool: return is_instance_valid(u) and u is Champion and u.team == winner and u.data != null)
	var net := get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME) as DedicatedServer
	var rows: Array = net.final_stats if net != null and not net.final_stats.is_empty() else MatchStats.summary_rows(winner)
	var mvp := int(MatchStats.mvp_of(rows).get("id", -1))
	var lead = null
	for c in team:
		if c == Game.player:
			lead = c
		elif lead == null and mvp == int(c.get_meta("net_id", c.get_instance_id())):
			lead = c
	if lead != null:
		team.erase(lead)
		team.push_front(lead)
	return team.slice(0, MOST)


func _model_of(c, i: int) -> ChampionModel:
	if not is_instance_valid(c):
		return null
	var m := ChampionModel.create(c.data, Game.team_color(winner), VoyagerSkins.worn(c))
	if m == null:
		return null
	Game.world.add_child(m)
	m.position = _place(i) - Vector3(0, 0, WALK)
	m.update_state(0.0, 0.0, 1.0, false, false)
	return m


## Where number `i` stands: the first in the middle and in front, the others
## to its left and right in turn, a step back each.
func _place(i: int) -> Vector3:
	var out := ceili(i / 2.0)
	var side := -1.0 if i % 2 == 1 else 1.0
	var x := side * out * SPACING
	if _line.size() % 2 == 0:
		x += SPACING * 0.5
	return _stage_at + Vector3(x, 0.0, -0.55 * out)


## In front of the winners' own core, seen from the match camera's side.
func _find_stage() -> Vector3:
	for n in Game.world.get_children():
		if n is CoreStructure and n.team == winner:
			return Vector3(n.global_position.x, 0.0, n.global_position.z + IN_FRONT)
	return Vector3.ZERO


func _clear_stage() -> void:
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		var near := Game.flat_dist(u.global_position, _stage_at) < CLEARING
		# Of the buildings, those between the camera and the line.
		if u.is_champion or (near and (not u.is_structure or u.global_position.z > _stage_at.z - 2.5)):
			_cleared[u] = u.visible


func _hide_plates() -> void:
	for u in Game.units:
		if not is_instance_valid(u):
			continue
		for key in ["_bar_root", "_name_label", "_cd_label", "_mana_root"]:
			var n = u.get(key)
			if n is Node3D and is_instance_valid(n):
				_plates[n] = n.visible
	for n in Game.world.find_children("*", "Label3D", true, false):
		_plates[n] = n.visible


func _keep_plates_off() -> void:
	for n in _plates:
		if is_instance_valid(n):
			n.visible = false


# -------------------------------------------------------------- the end of it

func _input(event: InputEvent) -> void:
	if _over or _t < SKIP_AFTER or Audio.settings_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	if event.physical_keycode == KEY_SPACE or event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		finish()


## Goes on to the results.
func finish() -> void:
	if _over:
		return
	while not _falls.is_empty():
		_fall(_falls.pop_front())
	if not _staged:
		Audio.play_result(winner)
	_stop()
	finished.emit(true)


## A replay or the Top Plays go back to before the end: the base stands again.
func undo() -> void:
	var was_on := not _over
	if was_on:
		_stop()
	for u in _gone:
		if is_instance_valid(u) and u.alive:
			u.visible = true
	_gone.clear()
	queue_free()
	if was_on:
		finished.emit(false)


## The match camera and everything hidden come back. The node stays, to keep
## the fallen buildings hidden behind the results.
func _stop() -> void:
	_over = true
	playing = null
	FogOverlay.lifted = false
	for m in _models:
		if m != null:
			m.queue_free()
	_models.clear()
	for u in _cleared:
		if is_instance_valid(u):
			u.visible = _cleared[u]
	_cleared.clear()
	for n in _plates:
		if is_instance_valid(n):
			n.visible = _plates[n]
	_plates.clear()
	_view.queue_free()
	_cam.queue_free()
	if is_instance_valid(Game.camera) and Game.camera is CameraRig:
		Game.camera.set_process(true)
		Game.camera.make_current()


## The bars above and below, the winner's name, the Voyagers' names and Skip.
class View extends Control:
	var ending: MatchEnding
	var _skip: Button

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		theme = DarkRelay.ui_theme()
		# Clicks from the last fight land here and do nothing.
		mouse_filter = Control.MOUSE_FILTER_STOP
		_skip = Button.new()
		_skip.name = "SkipEnding"
		_skip.text = "Skip (Space)"
		_skip.focus_mode = Control.FOCUS_NONE
		_skip.pressed.connect(func() -> void: ending.finish())
		add_child(_skip)

	func _process(_delta: float) -> void:
		var s := size.y / 720.0
		_skip.visible = ending._t >= SKIP_AFTER
		_skip.position = size - _skip.size - Vector2(24.0, 12.0) * s
		if ending.get_tree().root.has_node(NodePath(ReplayPlayer.NODE_NAME)):
			_skip.position.y -= ReplayPlayer.STRIP_HEIGHT

	func _draw() -> void:
		var s := size.y / 720.0
		var t: float = ending._t
		var bar := 58.0 * s * smoothstep(0.0, 0.5, t if ending._fall_at != null else 1.0)
		draw_rect(Rect2(0, 0, size.x, bar), Color.BLACK)
		draw_rect(Rect2(0, size.y - bar, size.x, bar), Color.BLACK)
		var on := t - CUT
		if on > 0.0:
			_draw_winners(s, on)
		var dark := 1.0 - minf(absf(on), DIP) / DIP
		if ending._fall_at != null and not ending._flies:
			dark = maxf(dark, 1.0 - t / DIP)
		dark = maxf(dark, 1.0 - (LENGTH - t) / DIP)
		if dark > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(dark, 0.0, 1.0)))

	func _draw_winners(s: float, on: float) -> void:
		var col := Game.team_color(ending.winner).lightened(0.25)
		var font := DarkRelay.display_font(true)
		var show := smoothstep(0.35, 0.8, on)
		_line(font, Vector2(size.x * 0.5, 647.0 * s + 10.0 * s * (1.0 - show)), "%s Wins" % Game.team_name(ending.winner), roundi(46.0 * s), Color(col, show), 760.0 * s)
		var named := smoothstep(WALK_TIME, WALK_TIME + 0.4, on)
		if named <= 0.0:
			return
		var wide := ending._cam.unproject_position(ending._stage_at + Vector3(SPACING, 0, 0)).x - ending._cam.unproject_position(ending._stage_at).x
		for i in ending._models.size():
			var c = ending._line[i]
			if ending._models[i] == null or not is_instance_valid(c):
				continue
			# All on one line, however far back each stands.
			var x := ending._cam.unproject_position(ending._place(i)).x
			var y := ending._cam.unproject_position(ending._stage_at).y + 34.0 * s
			_line(DarkRelay.ui_font(700), Vector2(x, y), c.data.display_name, roundi(19.0 * s), Color(1, 1, 1, named), wide - 8.0 * s)
			if str(c.player_name) != "":
				_line(DarkRelay.ui_font(), Vector2(x, y + 20.0 * s), c.player_name, roundi(16.0 * s), Color(col.lightened(0.5), named), wide - 8.0 * s)

	## `text` centered on `at`, smaller if it is wider than `room`.
	func _line(font: Font, at: Vector2, text: String, px: int, col: Color, room: float) -> void:
		while px > 9 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
			px -= 1
		var from := at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, 0)
		draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(4, px / 5), Color(0, 0, 0, 0.75 * col.a))
		draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
