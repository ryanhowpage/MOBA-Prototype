class_name NextStepCard
extends PanelContainer
## The Next Step card of a new player's first match (ui/first_match_guide.gd):
## one thing to do now, how, how far along the match is, and what follows.

const WIDTH := 350.0
const STEPS := [
	{"title": "Learn An Ability", "text": "Press {key:level_ability_q} or click a gold arrow above your abilities.", "after": "learn an ability"},
	{"title": "Buy Your First Item", "text": "Press {key:toggle_shop}, or click *Buy Next* above your items.", "after": "buy your first item"},
	{"title": "Walk To The %s Lane", "text": "Right-click the ground to walk. Follow the gold line on the minimap.", "after": "walk to the %s lane"},
	{"title": "Get Three Last Hits", "text": "Right-click an enemy minion when its health is almost gone. The last hit gives you gold.", "after": "get three last hits"},
	{"title": "Go Back And Buy", "text": "When you are hurt or have enough gold, press {key:recall} to go home. Then buy your next item.", "after": "go back and buy"},
	{"title": "Break A Tower", "text": "Stay behind your minions and hit the tower with your team. Step away when it aims at you.", "after": "break a tower"},
	{"title": "Destroy The Enemy Core", "text": "Push a lane with your team. Break the towers on the way, then the core.", "after": "destroy the enemy core"},
]

var lane := "Top"
var step := -1
var _count := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
var _title := DarkRelay.label("", DarkRelay.FS_SUB)
var _text := HintLine.new()
var _after := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
var _parts: Array[ColorRect] = []
var _keys := -1


func _init() -> void:
	name = "NextStep"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.x = WIDTH
	var box := DarkRelay.window_style()
	box.set_content_margin_all(DarkRelay.SP_4)
	add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	add_child(column)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := DarkRelay.title_label("Next Step", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(_count)
	column.add_child(head)
	_title.add_theme_font_override("font", DarkRelay.ui_font(600))
	column.add_child(_title)
	column.add_child(_text)
	var strip := HBoxContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_constant_override("separation", DarkRelay.SP_1)
	strip.custom_minimum_size.y = 18
	column.add_child(strip)
	for i in STEPS.size():
		var part := ColorRect.new()
		part.custom_minimum_size.y = 5
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(part)
		_parts.append(part)
	column.add_child(_after)
	for l: Label in find_children("*", "Label", true, false):
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Shows step `n`; the segments of `done` steps are green.
func show_step(n: int, done: Array) -> void:
	for i in _parts.size():
		_parts[i].color = DarkRelay.GOLD if i == n else (DarkRelay.GOOD if done[i] else DarkRelay.HULL_EDGE)
	if n == step and _keys == Keybinds.version:
		return
	step = n
	_keys = Keybinds.version
	var s: Dictionary = STEPS[n]
	_count.text = "%d Of %d" % [n + 1, STEPS.size()]
	_title.text = s.title % lane if "%s" in s.title else s.title
	_text.show_text(s.text)
	_after.visible = n + 1 < STEPS.size()
	if _after.visible:
		var next: String = STEPS[n + 1].after
		_after.text = "After this: " + (next % lane.to_lower() if "%s" in next else next)
	reset_size.call_deferred()
