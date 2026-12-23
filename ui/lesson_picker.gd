class_name LessonPicker
extends CanvasLayer
## The Choose A Lesson window over the main menu (Play > Tutorial): a card for
## each lesson with its map, what it teaches and whether it is finished, and
## the eight Voyagers to play it with. Every lesson is open to everyone.

## The player pressed Start. `scene` and `caption` are what to load.
signal started(scene: String, caption: String, voyager: ChampionData)

## `id` is the lesson's key in PlayerProfile.LESSONS.
const LESSONS := [
	{"id": "basics", "title": "The Basics", "text": "Move, attack, shop, recall and push a lane.", "map": "spire",
		"scene": "res://tutorial.tscn", "steps": "res://data/tutorial_steps.json", "feature": ""},
	{"id": "delta", "title": "The Delta", "text": "Three teams, the Reactor, relay cells, talents and knocking out a team.", "map": "delta",
		"scene": "res://delta_tutorial.tscn", "steps": "res://data/delta_tutorial.json", "feature": "delta_tutorial"},
]
const CARD_WIDTH := 376.0
const PICTURE := Vector2(350, 170)
const FACE_WIDTH := 88.0

var lesson := 0
var voyager := ""
var start := Button.new()
var back := Button.new()
var cards: Array[Button] = []
var faces: Array[VoyagerCard] = []
var _box: PanelContainer
var _center: CenterContainer


func _ready() -> void:
	name = "LessonPicker"
	layer = 5
	var dim := ColorRect.new()
	dim.color = Color(DarkRelay.VOID, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_center = CenterContainer.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.theme = DarkRelay.ui_theme()
	add_child(_center)
	_box = PanelContainer.new()
	var style := DarkRelay.window_style()
	style.set_content_margin_all(DarkRelay.SP_5)
	_box.add_theme_stylebox_override("panel", style)
	_center.add_child(_box)
	var column := _column(DarkRelay.SP_4)
	_box.add_child(column)
	column.add_child(DarkRelay.title_label("Choose A Lesson", DarkRelay.FS_DISPLAY))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	column.add_child(row)
	for i in LESSONS.size():
		var card := _lesson_card(LESSONS[i])
		card.pressed.connect(pick_lesson.bind(i))
		cards.append(card)
		row.add_child(card)
	column.add_child(DarkRelay.label("Voyager", DarkRelay.FS_SUB, DarkRelay.TEXT_2))
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", DarkRelay.SP_2)
	column.add_child(strip)
	for id in Tutorial.VOYAGERS:
		var face := VoyagerCard.make(load("res://data/%s.tres" % id), false)
		face.set_width(FACE_WIDTH)
		face.pressed.connect(pick_voyager.bind(id))
		faces.append(face)
		strip.add_child(face)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_theme_constant_override("separation", DarkRelay.SP_2)
	column.add_child(foot)
	back.text = "Back"
	back.custom_minimum_size = Vector2(120, 44)
	back.pressed.connect(close)
	foot.add_child(back)
	start.custom_minimum_size = Vector2(200, 44)
	DarkRelay.make_primary(start)
	start.pressed.connect(_on_start)
	foot.add_child(start)
	# The first lesson you haven't finished, with the Voyager you last used.
	pick_lesson(1 if PlayerProfile.lesson_done("basics") else 0)
	var last := PlayerProfile.lesson_voyager()
	pick_voyager(last if last in Tutorial.VOYAGERS else Tutorial.VOYAGERS[0])
	get_viewport().size_changed.connect(_fit)
	_box.minimum_size_changed.connect(_fit)
	_fit.call_deferred()


func _column(gap: int) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


## Shrinks the window where the screen is too small for it.
func _fit() -> void:
	var view := _center.get_viewport_rect().size
	var want := _box.get_combined_minimum_size()
	var fit := minf(1.0, minf((view.x - 16.0) / want.x, (view.y - 16.0) / want.y))
	_center.pivot_offset = view / 2
	_center.scale = Vector2.ONE * fit


func _lesson_card(info: Dictionary) -> Button:
	var card := Button.new()
	card.name = "Lesson_" + info.id
	card.focus_mode = Control.FOCUS_NONE
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_3)
	card.add_child(pad)
	var column := _column(DarkRelay.SP_2)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(column)
	var picture := TextureRect.new()
	picture.texture = load("res://art/minimap/%s.png" % info.map)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.custom_minimum_size = PICTURE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(picture)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	var title := DarkRelay.title_label(info.title)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var state := DarkRelay.label(state_text(info), DarkRelay.FS_BODY, DarkRelay.GOOD if PlayerProfile.lesson_done(info.id) else DarkRelay.GOLD)
	state.name = "State"
	head.add_child(state)
	var text := DarkRelay.label(info.text, DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(PICTURE.x, 44)
	column.add_child(text)
	column.add_child(DarkRelay.label("%d Steps" % step_count(info), DarkRelay.FS_SMALL, DarkRelay.TEXT_3))
	# A Button doesn't grow with what's inside it.
	card.custom_minimum_size.x = CARD_WIDTH
	pad.minimum_size_changed.connect(func() -> void: card.custom_minimum_size.y = pad.get_combined_minimum_size().y)
	return card


## "✓ Finished", "New" while the lesson is, or nothing.
static func state_text(info: Dictionary) -> String:
	if PlayerProfile.lesson_done(info.id):
		return "✓ Finished"
	return "New" if info.feature != "" and NewContent.is_new("feature", info.feature) else ""


static func step_count(info: Dictionary) -> int:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(info.steps))
	return (data as Array).size() if data is Array else (data.steps as Array).size()


func pick_lesson(i: int) -> void:
	lesson = i
	for k in cards.size():
		var on := k == i
		for state in ["normal", "hover", "pressed"]:
			var line: Color = DarkRelay.UI_LINE if on else (DarkRelay.HULL_EDGE if state == "normal" else Color(DarkRelay.UI_LINE, 0.6))
			cards[k].add_theme_stylebox_override(state, DarkRelay.panel_style(line, 2 if on else 1))
	start.text = "Start " + LESSONS[i].title


func pick_voyager(id: String) -> void:
	voyager = id
	for i in faces.size():
		faces[i].show_picked(Tutorial.VOYAGERS[i] == id)


func _on_start() -> void:
	started.emit(LESSONS[lesson].scene, LESSONS[lesson].title, load("res://data/%s.tres" % voyager))


func close() -> void:
	queue_free()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
