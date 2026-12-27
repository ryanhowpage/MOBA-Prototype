class_name TeamBuffBar
extends Control
## Shared strip for offline and authoritative online calldown state.

signal pressed(index)

const ROW_H := 30.0
const SIZE := Vector2(ObjectiveTimersPanel.WIDTH, 4 * ROW_H + 26)

var champ = null
var choosing_lane := false

const GLYPHS := {"recon_satellite": "◎", "supply_pod": "✚", "rail_strike": "↯", "siege_walker": "▣"}
static var _icons := {}

static func icon_for(id: String) -> Texture2D:
	if not _icons.has(id):
		var path := "res://art/calldowns/%s.png" % id
		_icons[id] = load(path) if ResourceLoader.exists(path) else null
	return _icons[id]


var _panel: StyleBoxFlat
var _rate := RedrawRate.new(60.0)
var _drawn := []  # what the strip shows, so it draws again only when that changed


func _ready() -> void:
	_panel = DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.45), 1, 8)
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_delta: float) -> void:
	if _rate.due() and is_visible_in_tree():
		var st := _state()
		var now := [] if st.is_empty() else [st.rows, _pool_text(st), choosing_lane]
		if now != _drawn:
			_drawn = now
			queue_redraw()


func _pool_text(st: Dictionary) -> String:
	return "Pool %s g" % Scoreboard.fmt_gold(st.get("pool", Game.pool.available(champ.team) if Game.pool != null else 0))


func _state() -> Dictionary:
	if not is_instance_valid(champ):
		return {}
	if Game.team_systems != null:
		return Game.team_systems.calldown_state(champ)
	return champ.team_buffs if champ.get("team_buffs") is Dictionary else {}


func _gui_input(event: InputEvent) -> void:
	if choosing_lane and (event.is_action_pressed("main_menu") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT)):
		choosing_lane = false
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var row := floori((event.position.y - 22.0) / ROW_H)
		if row < 0 or row >= 4:
			return
		if row == 3 and choosing_lane:
			choosing_lane = false
			pressed.emit(4 + clampi(floori(event.position.x / (size.x / 3.0)), 0, 2))
		else:
			choosing_lane = false
			pressed.emit(row)
		accept_event()


func _draw() -> void:
	var st := _state()
	if st.is_empty():
		return
	var font := get_theme_default_font()
	draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	_text(font, Vector2(10, 16), "Ordnance", 13, DarkRelay.SIGNAL)
	draw_string(font, Vector2(0, 16), _pool_text(st), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 13, Scoreboard.COL_GOLD)
	for i in st.rows.size():
		var row: Dictionary = st.rows[i]
		var y: float = 22.0 + i * ROW_H
		if i == 3 and choosing_lane:
			for j in 3:
				_text(font, Vector2(8 + j * size.x / 3.0, y + 20), ["Top", "Mid", "Bot"][j], 14, Color.WHITE)
			continue
		var color: Color = row.color if row.why == "" else Color.GRAY
		var icon := icon_for(row.id)
		if icon != null:
			draw_texture_rect(icon, Rect2(8, y + 3, 22, 22), false, color)
		else:
			_text(font, Vector2(10, y + 18), GLYPHS[row.id], 14, color)
		_text(font, Vector2(36, y + 18), "%s  %d g" % [row.name, row.cost], 13, color)
		draw_string(font, Vector2(0, y + 18), row.state, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 13, color)


func _text(font: Font, pos: Vector2, s: String, fs: int, col: Color) -> void:
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
