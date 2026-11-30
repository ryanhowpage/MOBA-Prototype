class_name LeavePrompt
extends CanvasLayer
## The in-match Esc menu: Leave Match (back to the main menu), Quit to
## Desktop and Stay. Emits `confirmed` on Leave Match; the match scene does
## the leaving and calls `fail()` if it couldn't (the menu wouldn't load), so
## the box stays up with Quit to Desktop instead of stranding the player.
## Quit to Desktop runs `quit_action` (the match scene sets it to disconnect
## first) or just closes the game. Stay or Esc closes the box. Never changes
## game state itself.
##
## The main menu scene is loaded in the background when a match starts
## (`preload_menu`) and kept, so leaving still works if the game's files are
## replaced on disk mid-match (a new BETA build copied over the running one).

signal confirmed

## The main menu scene. Tests point it at a missing file to play out a
## build that changed on disk.
static var menu_path := "res://menu.tscn"

var message := "Leave the match?"
## Called by Quit to Desktop before the game closes (disconnect, stop a hosted
## server). Optional.
var quit_action := Callable()

static var _menu: PackedScene = null

var _label: Label
var _leave_btn: Button
var _quit_btn: Button
var _failed := false


## Starts loading the main menu in the background so `menu_scene()` never has
## to read the game files at the moment the player leaves.
static func preload_menu() -> void:
	if _menu != null or not ResourceLoader.exists(menu_path):
		return
	if ResourceLoader.load_threaded_request(menu_path, "PackedScene") != OK:
		_menu = ResourceLoader.load(menu_path) as PackedScene


## The main menu scene, or null when it can't be loaded (its file is missing
## or the game's files changed under it).
static func menu_scene() -> PackedScene:
	if _menu != null and _menu.resource_path == menu_path:
		return _menu
	_menu = null
	var status := ResourceLoader.load_threaded_get_status(menu_path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS or status == ResourceLoader.THREAD_LOAD_LOADED:
		_menu = ResourceLoader.load_threaded_get(menu_path) as PackedScene
	if _menu == null and ResourceLoader.exists(menu_path):
		_menu = ResourceLoader.load(menu_path) as PackedScene
	return _menu


## Changes to the main menu. Returns false (and changes nothing) if the menu
## can't be loaded, so the caller can keep the player connected and say so.
static func go_to_menu(tree: SceneTree) -> bool:
	var menu := menu_scene()
	if menu == null:
		return false
	tree.change_scene_to_packed.call_deferred(menu)
	return true


## What the player sees when the menu can't be loaded.
const FAIL_TEXT := "The main menu couldn't be loaded.\nThe game's files probably changed while it was running (a new build was copied in).\nQuit to Desktop and start the game again."


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var box := DarkRelay.panel_style(DarkRelay.UI_LINE, 2, 14)
	box.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", box)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)
	_label = Label.new()
	_label.text = message
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 20)
	col.add_child(_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	_leave_btn = _button("Leave Match", row)
	_leave_btn.name = "LeaveMatch"
	_leave_btn.pressed.connect(func() -> void:
		confirmed.emit()
		if not _failed:
			queue_free())
	_quit_btn = _button("Quit to Desktop", row)
	_quit_btn.name = "QuitToDesktop"
	_quit_btn.pressed.connect(quit_to_desktop)
	var stay := _button("Stay", row)
	stay.name = "Stay"
	stay.pressed.connect(queue_free)
	stay.grab_focus.call_deferred()
	if _failed:
		fail(_label.text)


func _button(text: String, row: Control) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(160, 40)
	row.add_child(b)
	return b


## Leaving didn't work: say why and leave only Quit to Desktop and Stay.
func fail(text := FAIL_TEXT) -> void:
	_failed = true
	message = text
	if _label == null:
		return
	_label.text = text
	_leave_btn.visible = false
	_quit_btn.grab_focus.call_deferred()


func quit_to_desktop() -> void:
	if quit_action.is_valid():
		quit_action.call()
	get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		queue_free()
