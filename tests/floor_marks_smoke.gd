extends Node3D
## Big abilities mark the floor (visuals/floor_marks.gd): which ones do and
## what they leave, nothing for a landing the viewer can't see, limits on how
## many there are, and that they fade, sleep when over and go when a replay jumps.
var failures := 0


## Sight that hides everything past x = 0.
class HalfSeen:
	func point_seen(_team: int, p: Vector2) -> bool:
		return p.x <= 0.0

	func is_visible_to(_team: int, _u) -> bool:
		return true


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok:
		failures += 1


func _rec(key: String) -> Dictionary:
	return FxCatalog.recipe(key)


func _run() -> void:
	var saved_vision = Game.vision
	var red := Game.TEAM_RED
	FloorMarks.zone(_rec("flashpoint:R"), red, Vector3.ZERO, 3.0)
	FloorMarks.line(_rec("photon:R"), red, Vector3.ZERO, Vector3(9, 0, 0), 1.0)
	FloorMarks.clear()
	_check(true, "laying a mark without a match does nothing")

	var f := FloorMarks.new()
	add_child(f)
	f.set_process(false)
	Game.vision = null
	_check(not f.visible, "nothing is drawn while there are no marks")
	for row: Array in [["flashpoint:R", FloorMarks.SCORCH], ["corona:R", FloorMarks.SCORCH], ["monolith:R", FloorMarks.CRACKS],
			["rime:R", FloorMarks.FROST], ["lumen:R", -1], ["bloom:R", -1], ["chorus:R", -1]]:
		_check(FloorMarks.kind_of(_rec(row[0])) == row[1], "%s leaves the right mark" % row[0])
	for motif: String in FloorMarks.KINDS:
		_check(AbilityFx.MOTIFS.has(motif), "%s is a motif" % motif)

	FloorMarks.zone(_rec("flashpoint:Q"), red, Vector3.ZERO, 2.0)
	_check(f._marks.is_empty(), "a small zone leaves nothing")
	FloorMarks.zone(_rec("rivet:R"), red, Vector3.ZERO, 1.6)
	_check(f._marks.size() == 1 and f.visible, "an ultimate always does")
	FloorMarks.zone(_rec("bloom:R"), red, Vector3(20, 0, 0), 4.0)
	_check(f._marks.size() == 1, "healing leaves nothing")
	FloorMarks.clear()

	FloorMarks.zone(_rec("geyser:R"), red, Vector3.ZERO, 2.0)
	FloorMarks.zone(_rec("geyser:R"), red, Vector3.ZERO, 6.0)
	FloorMarks.zone(_rec("geyser:R"), red, Vector3.ZERO, 4.0)
	_check(f._marks.size() == 1 and is_equal_approx(f._marks[0].radius, FloorMarks.WIDEST), "rings of one landing share one mark, never wider than the limit")
	f._process(2.0)
	FloorMarks.zone(_rec("flashpoint:R"), red, Vector3.ZERO, 3.2)
	_check(f._marks.size() == 2 and is_equal_approx(f._marks[0].over() - f._now, FloorMarks.COVERED), "a covered mark fades out early")
	f._process(FloorMarks.COVERED + 0.01)
	_check(f._marks.size() == 1, "and is gone after that")
	f._process(FloorMarks.ULT_LIFE)
	_check(f._marks.is_empty() and not f.visible and not f.is_processing(), "marks go after a few seconds and the node sleeps")

	for i in 40:
		FloorMarks.zone(_rec("rime:R"), red, Vector3(i * 12.0, 0, 0), 3.0)
		f._now += 0.01
	var slots := {}
	for m in f._marks:
		slots[m.slot] = true
	_check(f._marks.size() == FloorMarks.MAX_MARKS and slots.size() == FloorMarks.MAX_MARKS, "there are never more than the limit, each in its own place")
	_check(is_equal_approx(f._marks.back().at.x, 39 * 12.0), "and the newest one always shows")
	FloorMarks.clear()
	_check(f._marks.is_empty() and not f.visible, "a replay jump clears them")

	# A reworked kit's own blows.
	for row: Array in [["regolith:W", "blast", 2.6, 1], ["ballast:R", "r_land", 2.4, 1], ["rime:E", "shatter", 3.0, 1], ["regolith:Q", "surface", 1.8, 0], ["bloom:R", "trampled", 6.0, 0]]:
		AbilityFx.kit_moment({"st": row[0], "pe": row[1], "r": row[2], "x": 4.0, "z": 0.0, "tm": red})
		_check(f._marks.size() == row[3], "%s's %s leaves %d" % [row[0], row[1], row[3]])
		FloorMarks.clear()

	# Fog.
	var saved_player = Game.player
	Game.vision = HalfSeen.new()
	var me := Champion.new()
	me.apply_data(load("res://data/rivet.tres"), Game.TEAM_BLUE)
	add_child(me)
	Game.player = me
	_check(Game.viewer_team() == Game.TEAM_BLUE, "the viewer is on the blue team")
	FloorMarks.zone(_rec("flashpoint:R"), red, Vector3(8, 0, 0), 3.2)
	_check(f._marks.is_empty(), "an enemy's landing in the fog leaves nothing to find")
	FloorMarks.zone(_rec("flashpoint:R"), red, Vector3(8, 0, 0), 3.2, true)
	_check(f._marks.size() == 1, "unless everyone is shown it")
	FloorMarks.clear()
	FloorMarks.zone(_rec("flashpoint:R"), Game.TEAM_BLUE, Vector3(8, 0, 0), 3.2)
	_check(f._marks.size() == 1, "your own team's landings always do")
	FloorMarks.clear()
	FloorMarks.line(_rec("photon:R"), red, Vector3(-6, 0, 0), Vector3(14, 0, 0), 1.4)
	var ok := f._marks.size() == 1
	if ok:
		var half: float = f._marks[0].half_length
		ok = f._marks[0].at.x + half < 0.51 and half > 2.0
	_check(ok, "an enemy's beam marks only the stretch you see")
	Game.vision = saved_vision
	Game.player = saved_player
	print("%s: %d failure(s)" % ["FAILED" if failures > 0 else "ALL PASSED", failures])
	get_tree().quit(1 if failures > 0 else 0)
