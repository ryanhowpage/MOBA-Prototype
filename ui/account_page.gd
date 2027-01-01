class_name AccountPage
extends Control
## A screen or a page that shows what the account service answers
## (AccountProgress) and asks it to change something: open a Voyager, wear a
## skin, swap a mission. Subclasses draw the current state in `_show_state()`
## and call `_run()` for a change, which allows one at a time.

## The account changed from here, so other pages on screen should draw again.
signal changed
## A skin just became the player's here.
signal skin_opened(skin: String)

const LOADING := "Loading…"
const RETRYING := "The account service didn't answer. Trying again…"
const RETRY_MS := 5000

var loading_text := LOADING
var _busy := false
## Where the outcome of the last change shows.
var _status: Label


func _missing(guest: String) -> String:
	return loading_text if AccountSession.signed_in() else guest


func _show_state() -> void:
	pass


## Runs one AccountProgress call and shows how it went. True when it worked.
func _run(action: Callable) -> bool:
	if _busy:
		return false
	_busy = true
	_say("")
	_show_state()
	var why: String = await action.call()
	if not is_inside_tree():
		return false
	_busy = false
	_say(why)
	_show_state()
	changed.emit()
	return why == ""


func _say(text: String) -> void:
	if _status != null:
		_status.text = text
		_status.visible = text != ""


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = DarkRelay.H_MD
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	b.pressed.connect(action)
	return b


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var style := DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.35), 1, DarkRelay.R_PANEL)
	style.set_content_margin_all(DarkRelay.SP_4)
	p.add_theme_stylebox_override("panel", style)
	return p


func _wrapped(font_size: int, color := DarkRelay.SIGNAL) -> Label:
	var l := DarkRelay.label("", font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func _free_children(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
