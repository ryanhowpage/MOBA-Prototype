extends Node
## Headless test for the places behind the skins (visuals/skin_stage.gd) and a
## new skin's reveal (ui/unlock_reveal.gd). Run from the project folder:
##   godot --headless --path . res://tests/skin_places_smoke.tscn
## 1. Every skin set has a place, and every place a picture and its light.
## 2. Every skin and every default look has its small picture (draw the missing
##    ones with tools/skin_places/README.md).
## 3. The stage shows a Voyager in its skin, at a size that fits.
## 4. The reveal plays through, a key skips it, and the next key doesn't.
## Exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _start() -> void:
	_places()
	await _stage()
	await _reveal()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _places() -> void:
	var data := SkinStage._catalog()
	var homeless := {}
	var bare := []
	var voyagers := {}
	for id: String in VoyagerSkins.every():
		var e: Dictionary = VoyagerSkins.every()[id]
		voyagers[e.voyager] = true
		if str(e.get("set", "")) != "" and not data.sets.has(e.set):
			homeless[e.set] = true
		if not ResourceLoader.exists(SkinStage.DIR + "cards/%s.jpg" % id):
			bare.append(id)
		if not data.looks.has(SkinStage.look_of(id)):
			homeless[id] = true
	_check(homeless.is_empty(), "every skin set has a place (%s)" % [homeless.keys()])
	_check(bare.is_empty(), "every skin has its small picture (%s)" % [bare])
	bare = voyagers.keys().filter(func(id: String) -> bool: return not ResourceLoader.exists(SkinStage.DIR + "cards/%s.jpg" % id))
	_check(bare.is_empty(), "and every default look (%s)" % [bare])
	bare = data.looks.keys().filter(func(look: String) -> bool: return not ResourceLoader.exists(SkinStage.DIR + look + ".jpg"))
	_check(bare.is_empty(), "every place has its picture (%s)" % [bare])
	_check(data.looks.values().all(func(l: Dictionary) -> bool: return l.has_all(["key", "energy", "turn", "ambient", "ambient_energy"])), "and its light")
	_check(SkinStage.look_of("rivet") == SkinStage.DOCK, "a default look stands in the dock")


func _stage() -> void:
	var stage := SkinStage.new()
	stage.size = Vector2(1280, 720)
	add_child(stage)
	var d: ChampionData = load("res://data/corona.tres")
	var skin := ""
	for id: String in VoyagerSkins.of("corona"):
		if str(VoyagerSkins.catalog()[id].get("set", "")) != "":
			skin = id
	stage.show_skin(d, skin)
	_check(stage._model != null and stage.look() == SkinStage.look_of(skin) and stage.look() != SkinStage.DOCK, "%s stands in its set's place (%s)" % [skin, stage.look()])
	var tall := VoyagerPedestal.bounds(stage._model, Transform3D.IDENTITY).end.y * stage._model.scale.y
	_check(tall > 1.0 and tall <= SkinStage.TALLEST + 0.01, "at a size that fits (%.2f m)" % tall)
	stage.show_skin(d)
	_check(stage.look() == SkinStage.DOCK, "without the skin it goes back to the dock")
	stage.show_skin(null)
	_check(stage._model == null, "and nobody leaves the place empty")
	stage.queue_free()
	await get_tree().process_frame


func _press(key: Key) -> void:
	for down in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = key
		ev.physical_keycode = key
		ev.pressed = down
		Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _reveal() -> void:
	var skin: String = VoyagerSkins.of("corona")[0]
	var closes := [0]
	for skips in [false, true]:
		var reveal := UnlockReveal.make(skin, "Back To The Shop")
		reveal.size = Vector2(1280, 720)
		reveal.closed.connect(func() -> void: closes[0] += 1)
		add_child(reveal)
		await get_tree().process_frame
		_check(reveal._stage.seen < 1.0 and not reveal.is_done(), "a reveal starts with only the outline")
		if skips:
			_press(KEY_SPACE)
			await get_tree().process_frame
			_check(closes[0] == 1, "a key skips to the end, and doesn't leave")
		else:
			reveal._t = UnlockReveal.LENGTH
			reveal._show()
			_press(KEY_ESCAPE)
			_check(closes[0] == 1, "Esc leaves once it is done")
		_check(reveal.is_done() and reveal._stage.seen == 1.0, "and the skin stands there in full")
		reveal.queue_free()
		await get_tree().process_frame
