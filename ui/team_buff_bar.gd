class_name TeamBuffBar
extends Control
## 5v5: the four team buffs down the left edge, one row each with its key
## (F5..F8), cost and state: running (time left), on cooldown, blocked
## because another buff is running, or ready. Clicking a row asks for that
## buff through `pressed`; the HUD passes it on to the player controller.
## Read-only otherwise. Online it draws the state the server sends
## (NetChampion.team_buffs, from DedicatedServer._buff_state).

signal pressed(index)

const ROW_H := 30.0
const SIZE := Vector2(230, 4 * ROW_H + 26)

var champ = null


func _ready() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(_delta: float) -> void:
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := int((event.position.y - 22.0) / ROW_H)
		if i >= 0 and i < 4:
			pressed.emit(i)
			accept_event()


func _draw() -> void:
	if champ == null or not is_instance_valid(champ):
		return
	var ts = Game.team_systems
	if ts == null:
		var st = champ.get("team_buffs")
		if st is Dictionary and not st.is_empty():
			_draw_rows(st)
		return
	var font := get_theme_default_font()
	draw_style_box(DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.45), 1, 8), Rect2(Vector2.ZERO, size))
	var t: int = champ.team
	_text(font, Vector2(10, 16), "Team buffs  (%d g each)" % Game.rules.buff_cost, 12, Color(DarkRelay.SIGNAL, 0.8))
	# What your team's shared pool holds (other teams' stay hidden).
	var pool_text := "pool %s g" % Scoreboard.fmt_gold(Game.pool.available(t))
	draw_string_outline(font, Vector2(0, 16), pool_text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 12, 4, Color(0, 0, 0))
	draw_string(font, Vector2(0, 16), pool_text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 12, Scoreboard.COL_GOLD)
	var running = ts.active_buff[t]
	var afford: bool = Game.pool.can_afford(champ, Game.rules.buff_cost)
	for i in mini(4, ts.buffs.size()):
		var b: TeamBuffData = ts.buffs[i]
		var y := 22.0 + i * ROW_H
		var state := ""
		var col := b.color
		if running == b:
			state = "%d s" % ceili(ts.buff_time_left(t))
			draw_rect(Rect2(4, y + 2, size.x - 8, ROW_H - 4), Color(b.color, 0.22))
		elif ts.buff_cooldown_left(t, b) > 0.0:
			var cd := ceili(ts.buff_cooldown_left(t, b))
			state = "%d:%02d" % [cd / 60, cd % 60]
			col = Color(b.color, 0.4)
		elif running != null or not afford:
			col = Color(b.color, 0.4)
			state = "-" if running != null else "gold"
		else:
			state = "ready"
		_text(font, Vector2(10, y + 20), Keybinds.short_label("team_buff_%d" % (i + 1)), 12, Color(DarkRelay.SIGNAL, 0.6))
		_text(font, Vector2(38, y + 20), b.display_name, 15, col)
		draw_string(font, Vector2(size.x - 70, y + 20), state, HORIZONTAL_ALIGNMENT_RIGHT, 60, 13, col)
	# Enemy buffs, so their power spikes are readable (3v3v3: the first running one).
	for o in Game.enemy_teams(t):
		var enemy = ts.active_buff[o]
		if enemy != null:
			var who := "Enemy" if Game.team_count == 2 else Game.team_name(o)
			_text(font, Vector2(10, size.y - 6), "%s: %s %d s" % [who, enemy.display_name, ceili(ts.buff_time_left(o))], 12, Game.team_color(o).lightened(0.2))
			break


## Same rows, from the server's buff state (online): rows of
## [name, color, running seconds, cooldown seconds].
func _draw_rows(st: Dictionary) -> void:
	var font := get_theme_default_font()
	draw_style_box(DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.45), 1, 8), Rect2(Vector2.ZERO, size))
	_text(font, Vector2(10, 16), "Team buffs  (%d g each)" % int(st.get("cost", 0)), 12, Color(DarkRelay.SIGNAL, 0.8))
	var pool_text := "pool %s g" % Scoreboard.fmt_gold(st.get("pool", 0.0))
	draw_string_outline(font, Vector2(0, 16), pool_text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 12, 4, Color(0, 0, 0))
	draw_string(font, Vector2(0, 16), pool_text, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 12, Scoreboard.COL_GOLD)
	var busy: bool = st.get("busy", false)
	var afford: bool = st.get("afford", false)
	var rows: Array = st.get("rows", [])
	for i in mini(4, rows.size()):
		var row: Array = rows[i]
		var y := 22.0 + i * ROW_H
		var base: Color = row[1]
		var col := base
		var state := "ready"
		if int(row[2]) > 0:
			state = "%d s" % int(row[2])
			draw_rect(Rect2(4, y + 2, size.x - 8, ROW_H - 4), Color(base, 0.22))
		elif int(row[3]) > 0:
			var cd := int(row[3])
			state = "%d:%02d" % [cd / 60, cd % 60]
			col = Color(base, 0.4)
		elif busy or not afford:
			col = Color(base, 0.4)
			state = "-" if busy else "gold"
		_text(font, Vector2(10, y + 20), Keybinds.short_label("team_buff_%d" % (i + 1)), 12, Color(DarkRelay.SIGNAL, 0.6))
		_text(font, Vector2(38, y + 20), row[0], 15, col)
		draw_string(font, Vector2(size.x - 70, y + 20), state, HORIZONTAL_ALIGNMENT_RIGHT, 60, 13, col)
	var enemy: Array = st.get("enemy", [])
	if enemy.size() == 3:
		var o: int = enemy[1]
		var who := "Enemy" if Game.team_count == 2 else Game.team_name(o)
		_text(font, Vector2(10, size.y - 6), "%s: %s %d s" % [who, enemy[0], int(enemy[2])], 12, Game.team_color(o).lightened(0.2))


func _text(font: Font, pos: Vector2, s: String, fs: int, col: Color) -> void:
	draw_string_outline(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0))
	draw_string(font, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
