class_name ProfileChip
extends Button
## The signed-in player on the main menu's top right: badge, name, account
## level with its XP bar, and Voyager Keys to spend. Opens the Profile screen.
## Hidden until the account service has answered.

const WIDTH := 300.0
## Only the badge and the level, where the logo needs the room.
const COMPACT_WIDTH := 150.0
const TINY_WIDTH := 68.0

var _badge := BadgeIcon.make("", 44)
var _name := DarkRelay.label("", DarkRelay.FS_SUB, DarkRelay.SIGNAL)
var _level := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
var _keys := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.GOLD)
var _bar := XpBar.new()
var _col := VBoxContainer.new()
var _space := INF
## The account shows no level.
var _hidden := false
var _level_text := ""


func _init() -> void:
	name = "ProfileChip"
	custom_minimum_size = Vector2(WIDTH, 72)
	hide()
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_2 if side in ["top", "bottom"] else DarkRelay.SP_3)
	add_child(margin)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	margin.add_child(row)
	row.add_child(_badge)
	var col := _col
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_name)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_level.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_level)
	line.add_child(_keys)
	col.add_child(line)
	col.add_child(_bar)


## Takes less room when `space` pixels aren't enough for all of it: without
## the name and Keys first, then only the badge (or the level without one).
func fit(space: float) -> void:
	_space = space
	var width := WIDTH if space >= WIDTH else COMPACT_WIDTH if space >= COMPACT_WIDTH else TINY_WIDTH
	var tiny := width == TINY_WIDTH
	_name.visible = width == WIDTH
	_keys.visible = width == WIDTH
	_col.visible = not (tiny and _badge.visible)
	_bar.visible = not tiny and not _hidden
	_level.text = _level_text.trim_prefix("Level ") if tiny else _level_text
	custom_minimum_size.x = width
	offset_left = offset_right - width


func show_state(state: Dictionary) -> void:
	visible = not state.is_empty()
	if state.is_empty():
		return
	var worn: String = state.badge.get("id", "")
	_badge.badge = worn
	_badge.visible = BadgeIcon.known(worn)
	_name.text = AccountSession.display_name()
	var hidden: bool = state.get("no_level", false)
	_level_text = BadgeIcon.title(worn, state.badge.get("note", "")) if hidden else "Level %d" % state.level
	_keys.text = keys_text(int(state.keys)) if state.keys > 0 and not hidden else ""
	_bar.visible = not hidden
	_bar.show_state(state)
	_hidden = hidden
	fit(_space)
	tooltip_text = "Your Profile" if hidden else "Your Profile: %d Of %d XP To Level %d" % [state.into, state.need, int(state.level) + 1]


static func keys_text(keys: int) -> String:
	return "%d Voyager Key%s" % [keys, "" if keys == 1 else "s"]
