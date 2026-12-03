extends VBoxContainer

signal changed

const CATEGORIES := ["All", "Engage", "Warden", "Enchanter", "Mage", "Marksman", "Fighter", "Tank", "Assassin", "Ranged", "Melee"]

var search := LineEdit.new()
var category := "All"
var empty := DarkRelay.label("No Voyagers match.", 14)


func _init() -> void:
	search.placeholder_text = "Search Voyagers"
	search.clear_button_enabled = true
	add_child(search)
	search.text_changed.connect(func(_text: String) -> void: changed.emit())
	search.text_submitted.connect(func(_text: String) -> void: search.release_focus())
	var tabs := HFlowContainer.new()
	var group := ButtonGroup.new()
	add_child(tabs)
	for label_text: String in CATEGORIES:
		var tab := Button.new()
		tab.focus_mode = Control.FOCUS_NONE
		tab.text = label_text
		tab.toggle_mode = true
		tab.button_group = group
		tab.button_pressed = label_text == category
		tab.pressed.connect(_choose.bind(label_text))
		tabs.add_child(tab)
	add_child(empty)
	empty.hide()


func _input(event: InputEvent) -> void:
	if not search.has_focus():
		return
	if event.is_action_pressed("ui_cancel"):
		search.release_focus()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var click := search.make_input_local(event) as InputEventMouseButton
		if not Rect2(Vector2.ZERO, search.size).has_point(click.position):
			search.release_focus()


func _choose(value: String) -> void:
	category = value
	changed.emit()


func matches(d: ChampionData) -> bool:
	var query := search.text.strip_edges()
	if not query.is_empty() and not d.display_name.containsn(query):
		return false
	if category == "All":
		return true
	if category in ["Melee", "Ranged"]:
		return (category == "Melee") == (d.attack_range < 3.0)
	return category == d.champion_class or category == d.secondary_class
