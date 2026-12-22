class_name JammerPickPanel
extends VBoxContainer
## The Jammer spot pick in Voyager select (5v5 Relay Prime). After the last
## Voyager locks, this panel takes the card grid's place: a top-down map of
## the team's five Jammer spots (ui/jammer_map_view.gd) with a card per spot
## beside it, a timer bar and a line on what the Jammer does.
##
## Roles:
## - CAPTAIN picks: click a ring or a card, or press 1-5; Enter (or the
##   screen's Place Jammer button) confirms. Hovers are reported so teammates
##   see them live.
## - TEAMMATE watches the captain's hover and pick; clicking a spot pings it.
## - SPECTATOR sees both captains' hovers and picks at once on one map, with
##   Fog Of War buttons (Off / Blue View / Red View) that show what one team
##   can see. The choice is the panel's own (`fog`); it never changes the
##   spectator's in-match vision.
##
## The panel only shows state and emits what the player did; the screen
## (offline champion_select, online lobby_screen) sends it to the draft.

signal spot_hovered(spot: int)
signal spot_chosen(spot: int)
signal spot_pinged(spot: int)
signal confirm_requested
## A spectator switched Fog Of War (`fog` is already set).
signal fog_changed

enum Role { CAPTAIN, TEAMMATE, SPECTATOR }

const RULES_PATH := "res://data/jammer_rules.tres"
## Used until data/jammer_rules.tres exists (blue-side x, z; same order as the rules).
const DEFAULT_SPOTS := [Vector2(-2.4, 36), Vector2(-60, 8), Vector2(-36, 2.4), Vector2(-20.3, 20.3), Vector2(-8, 60)]
const DEFAULT_NAMES := ["South Major Camp", "Top Jungle Hollow", "West Major Camp", "Mid T1-T2", "Bottom Jungle Hollow"]
## One line per spot on its card, by spot name (falls back to nothing).
const RED_NAMES := {
	"South Major Camp": "North Major Camp", "West Major Camp": "East Major Camp",
	"Top Jungle Hollow": "Bottom Jungle Hollow", "Bottom Jungle Hollow": "Top Jungle Hollow",
}
const NOTES := {
	"North Major Camp": "Ring around your north major camp. The camp keeps spawning inside it.",
	"East Major Camp": "Ring around your east major camp, near the river.",
	"South Major Camp": "Ring around your south major camp. The camp keeps spawning inside it.",
	"Top Jungle Hollow": "Open hollow beside your top lane, far from mid.",
	"West Major Camp": "Ring around your west major camp, near the river.",
	"Mid T1-T2": "On mid lane between your tier 1 and tier 2 towers.",
	"Bottom Jungle Hollow": "Open hollow beside your bottom lane, far from mid.",
}
const GOLD := DarkRelay.WARN
const BLUE := Color("3FB8F5")
const RED := Color("F05A5A")  # red team, not a status color
const PING_SECONDS := 0.9

var role: int = Role.CAPTAIN
var local_team := 0
var spot_names := PackedStringArray()
var pick_seconds := 15.0
## Per team: chosen spot, hovered spot (-1 = none), and whether it is final.
var picks := [-1, -1]
var hovers := [-1, -1]
var placed := false
## Captain names per team, for the spectator columns.
var captain_names := ["", ""]
## Spectators' Fog Of War: -1 shows both teams, 0 or 1 only that team's view.
var fog := -1

var map := JammerMapView.new()
var _side := VBoxContainer.new()
var _timer_bar := ProgressBar.new()
var _detail := DarkRelay.label("", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM)
var _ping_left := [0.0, 0.0]
var _built_for := -1


func _init() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	# The map takes a bit more than half the row and draws a square inside it.
	map.custom_minimum_size = Vector2(300, 300)
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_stretch_ratio = 1.25
	row.add_child(map)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.custom_minimum_size.x = 300
	_side.add_theme_constant_override("separation", 8)
	row.add_child(_side)
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size.y = 8
	_timer_bar.max_value = 1.0
	_timer_bar.step = 0.0
	var bg := StyleBoxFlat.new()
	bg.bg_color = VoyagerSelectLayout.CARD
	bg.set_corner_radius_all(DarkRelay.R_CHIP)
	bg.corner_detail = 1
	var fill := bg.duplicate()
	fill.bg_color = GOLD
	_timer_bar.add_theme_stylebox_override("background", bg)
	_timer_bar.add_theme_stylebox_override("fill", fill)
	add_child(_timer_bar)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_detail)
	map.ring_hovered.connect(_on_map_hover)
	map.ring_clicked.connect(_on_spot_clicked)
	_load_rules()


func _load_rules() -> void:
	var spots := PackedVector2Array(DEFAULT_SPOTS)
	spot_names = PackedStringArray(DEFAULT_NAMES)
	if ResourceLoader.exists(RULES_PATH):
		var r = load(RULES_PATH)
		if r != null:
			if "spots" in r and r.spots.size() > 0:
				spots = PackedVector2Array(r.spots)
				for i in spots.size():
					var center: Vector3 = r.world(i, Game.TEAM_BLUE)
					spots[i] = Vector2(center.x, center.z)
			if "spot_names" in r and r.spot_names.size() == spots.size():
				spot_names = PackedStringArray(r.spot_names)
			if "pick_seconds" in r:
				pick_seconds = float(r.pick_seconds)
			if "ring_radius" in r:
				map.ring_radius = float(r.ring_radius)
	map.spots = spots


## Sets who is looking. Rebuilds the side column when the role changes.
func setup(new_role: int, team: int) -> void:
	role = new_role
	local_team = team
	_built_for = -1
	_refresh()


## Live state from the draft: `team`'s pick and hover (-1 = none).
func set_team_state(team: int, pick: int, hover: int) -> void:
	if team < 0 or team > 1:
		return
	if picks[team] == pick and hovers[team] == hover:
		return
	picks[team] = pick
	hovers[team] = hover
	_refresh()


func set_placed(done: bool) -> void:
	if placed != done:
		placed = done
		_refresh()


## Time left on the pick, in seconds.
func set_time_left(left: float) -> void:
	_timer_bar.value = clampf(left / maxf(pick_seconds, 0.01), 0.0, 1.0)


## A teammate's ping on `spot` (flashes for a moment).
func ping(team: int, spot: int) -> void:
	if team < 0 or team > 1:
		return
	map.pings[team] = spot
	_ping_left[team] = PING_SECONDS
	_refresh()


func _spot_label(i: int, team: int) -> String:
	var label := spot_names[i]
	return RED_NAMES.get(label, label) if team == Game.TEAM_RED else label


func spot_name(i: int, team := -1) -> String:
	return "%d · %s" % [i + 1, _spot_label(i, local_team if team < 0 else team)] if i >= 0 and i < spot_names.size() else ""


func _process(delta: float) -> void:
	for t in 2:
		if _ping_left[t] > 0.0:
			_ping_left[t] -= delta
			if _ping_left[t] <= 0.0:
				map.pings[t] = -1
				_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or role != Role.CAPTAIN or placed or not event.pressed or event.echo:
		return
	var k: int = event.keycode
	if k >= KEY_1 and k < KEY_1 + mini(9, spot_names.size()):
		_on_spot_clicked(k - KEY_1)
		get_viewport().set_input_as_handled()
	elif (k == KEY_ENTER or k == KEY_KP_ENTER) and picks[local_team] >= 0:
		confirm_requested.emit()
		get_viewport().set_input_as_handled()


func _on_map_hover(i: int) -> void:
	if role == Role.CAPTAIN and not placed:
		spot_hovered.emit(i)


func _on_spot_clicked(i: int) -> void:
	if placed:
		return
	if role == Role.CAPTAIN:
		spot_chosen.emit(i)
	elif role == Role.TEAMMATE:
		spot_pinged.emit(i)
		ping(local_team, i)


func _spectator_fog() -> int:
	return fog if fog in [0, 1] else -1


func _set_fog(team: int) -> void:
	fog = team
	_built_for = -1
	_refresh()
	fog_changed.emit()


func _refresh() -> void:
	var spectating := role == Role.SPECTATOR
	var fog := _spectator_fog() if spectating else local_team
	map.clickable_team = local_team if role != Role.SPECTATOR and not placed else -1
	map.gold_pick = not spectating
	map.shown_teams = [0, 1] if spectating and fog < 0 else [fog]
	map.picks = picks.duplicate()
	map.hovers = hovers.duplicate()
	if spectating:
		map.half_labels = [
			"%s half" % Game.side_name(0) if map.shown_teams.has(0) else "Hidden from %s" % Game.side_name(1),
			"%s half" % Game.side_name(1) if map.shown_teams.has(1) else "Hidden from %s" % Game.side_name(0)]
		_detail.text = "Each team captures the other team's Jammer ring to unlock its Ordnance. Once per match, no respawn."
	else:
		map.half_labels = ["", ""]
		map.half_labels[local_team] = "Your half"
		map.half_labels[1 - local_team] = "Enemy half"
		_detail.text = "The enemy captures your Jammer's %d m ring to unlock their Ordnance. Once per match, no respawn." % int(map.ring_radius)
	map.queue_redraw()
	var key := role * 10 + (fog + 1)
	if key != _built_for:
		_built_for = key
		_build_side()
	_update_side()


# --- side column -----------------------------------------------------------

var _cards: Array = []
var _cols: Array = [[], []]
var _col_status: Array = [null, null]
var _fog_buttons: Array = []


func _build_side() -> void:
	for c in _side.get_children():
		c.queue_free()
	_cards.clear()
	_cols = [[], []]
	_col_status = [null, null]
	_fog_buttons.clear()
	if role == Role.SPECTATOR:
		_build_spectator_side()
		return
	_side.add_child(DarkRelay.label("Jammer spots on your half", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM))
	for i in spot_names.size():
		var card := Button.new()
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size.y = 78
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.mouse_entered.connect(func(): _on_map_hover(i))
		card.mouse_exited.connect(func(): _on_map_hover(-1))
		card.pressed.connect(func(): _on_spot_clicked(i))
		var row := HBoxContainer.new()
		row.set_anchors_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 12
		row.offset_right = -10
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		var num := _num_badge(i, BLUE if local_team == 0 else RED, 32)
		num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(num)
		var text := VBoxContainer.new()
		text.alignment = BoxContainer.ALIGNMENT_CENTER
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_constant_override("separation", 2)
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(text)
		text.add_child(DarkRelay.label(_spot_label(i, local_team), 16, VoyagerSelectLayout.TEXT))
		var note := DarkRelay.label(NOTES.get(_spot_label(i, local_team), ""), 13, VoyagerSelectLayout.DIM)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(note)
		_side.add_child(card)
		_cards.append({"button": card, "badge": num})


func _build_spectator_side() -> void:
	var fog_row := HBoxContainer.new()
	fog_row.add_theme_constant_override("separation", 6)
	fog_row.add_child(DarkRelay.label("Fog Of War", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM))
	for opt in [[-1, "Off"], [0, Game.side_name(0) + " View"], [1, Game.side_name(1) + " View"]]:
		var b := Button.new()
		b.text = opt[1]
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 34)
		var team: int = opt[0]
		b.pressed.connect(func(): _set_fog(team))
		fog_row.add_child(b)
		_fog_buttons.append([b, team])
	_side.add_child(fog_row)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(cols)
	var fog := _spectator_fog()
	for t in 2:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		cols.add_child(col)
		var team_col := BLUE if t == 0 else RED
		var who := ("Blue" if t == 0 else "Red") + (" · " + str(captain_names[t]) if str(captain_names[t]) != "" else "")
		col.add_child(DarkRelay.label(who, DarkRelay.FS_BODY, team_col))
		var status := DarkRelay.label("", DarkRelay.FS_SMALL, VoyagerSelectLayout.DIM)
		col.add_child(status)
		_col_status[t] = status
		if fog >= 0 and fog != t:
			var hidden := PanelContainer.new()
			hidden.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = VoyagerSelectLayout.BORDER
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(DarkRelay.R_CTL)
			sb.corner_detail = 1
			hidden.add_theme_stylebox_override("panel", sb)
			var l := DarkRelay.label("Hidden while viewing %s's fog" % ("Blue" if fog == 0 else "Red"), 14, VoyagerSelectLayout.DIM)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hidden.add_child(l)
			col.add_child(hidden)
			continue
		for i in spot_names.size():
			var row := PanelContainer.new()
			row.custom_minimum_size.y = 44
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			row.add_child(h)
			var badge := _num_badge(i, team_col, 24)
			badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(badge)
			var name_label := DarkRelay.label(_spot_label(i, t), 14, VoyagerSelectLayout.TEXT)
			name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(name_label)
			col.add_child(row)
			_cols[t].append({"row": row, "badge": badge})
	var note := DarkRelay.label("Players only see their own team's pick until the Jammers turn on at 8:30. Fog Of War shows what one team can see.", DarkRelay.FS_SMALL, VoyagerSelectLayout.DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side.add_child(note)


func _update_side() -> void:
	if role == Role.SPECTATOR:
		var fog := _spectator_fog()
		for fb in _fog_buttons:
			var b: Button = fb[0]
			var on: bool = fb[1] == fog
			b.set_pressed_no_signal(on)
			_style_pill(b, on)
		for t in 2:
			var team_col := BLUE if t == 0 else RED
			if _col_status[t] != null:
				_col_status[t].text = _status_text(t)
			for i in _cols[t].size():
				var chosen: bool = picks[t] == i
				var lit: bool = not chosen and hovers[t] == i
				_cols[t][i].row.add_theme_stylebox_override("panel", _card_style(team_col if chosen else (Color("4B5D86") if lit else VoyagerSelectLayout.BORDER), Color(team_col, 0.22) if chosen else (DarkRelay.HULL if lit else VoyagerSelectLayout.SEAT), 7))
				_cols[t][i].badge.set_meta("filled", chosen)
				_cols[t][i].badge.queue_redraw()
		return
	var mine: int = picks[local_team]
	var hov: int = hovers[local_team]
	for i in _cards.size():
		var b: Button = _cards[i].button
		var chosen: bool = mine == i
		var lit: bool = not chosen and (hov == i or map.pings[local_team] == i)
		var border: Color = GOLD if chosen else (BLUE if lit else VoyagerSelectLayout.BORDER)
		var fill: Color = Color("2A2614") if chosen else (Color("17284A") if lit else VoyagerSelectLayout.SEAT)
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			var f := fill
			if state == "hover" and not chosen and role == Role.CAPTAIN and not placed:
				f = fill.lightened(0.05)
			b.add_theme_stylebox_override(state, _card_style(border, f, 8))
		b.disabled = placed or role == Role.SPECTATOR
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not b.disabled else Control.CURSOR_ARROW
		var badge: Control = _cards[i].badge
		badge.set_meta("color", GOLD if chosen else (BLUE if local_team == 0 else RED))
		badge.queue_redraw()


func _status_text(t: int) -> String:
	if picks[t] >= 0:
		# A spot only exists once it's placed (or picked at random when time ran out).
		return "Placed"
	if hovers[t] >= 0:
		return "Hovering %d" % (hovers[t] + 1)
	return "Choosing…"


static func _card_style(border: Color, fill: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(2 if border != VoyagerSelectLayout.BORDER else 1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func _style_pill(b: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(17)
		sb.set_border_width_all(1)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.bg_color = GOLD if on else (VoyagerSelectLayout.CARD.lightened(0.06) if state == "hover" else VoyagerSelectLayout.CARD)
		sb.border_color = GOLD if on else VoyagerSelectLayout.BORDER
		b.add_theme_stylebox_override(state, sb)
	var fg := Color("1B1606") if on else VoyagerSelectLayout.TEXT
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(c, fg)
	b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)


## A round numbered badge drawn in code (outline, or filled when meta "filled").
func _num_badge(i: int, col: Color, d: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(d, d)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta("color", col)
	c.set_meta("filled", false)
	c.draw.connect(func():
		var cc: Color = c.get_meta("color")
		var filled: bool = c.get_meta("filled")
		var r := d * 0.5
		if filled:
			c.draw_circle(Vector2(r, r), r, cc)
		c.draw_arc(Vector2(r, r), r - 1.0, 0.0, TAU, 32, cc, 2.0, true)
		var font := ThemeDB.fallback_font
		var fs := int(d * 0.47)
		var s := font.get_string_size(str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		c.draw_string(font, Vector2(r - s.x * 0.5, r + fs * 0.36), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, VoyagerSelectLayout.BG if filled else cc))
	return c
