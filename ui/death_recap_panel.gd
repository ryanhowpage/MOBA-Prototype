class_name DeathRecapPanel
extends Control
## What killed you, on the death screen (core/death_recap.gd). It opens as a
## short strip over the ability bar: the killer, the abilities they hit you
## with and who helped. The button on it (or the death_recap key) opens the
## full recap: a row for everyone who hurt you, and the damage by type.
## Hud places it and shows it only while you are dead.

const WIDTH := 700.0
const STRIP_H := 90.0
const HEADER_H := 44.0
const FOOTER_H := 34.0
## Rows get shorter, down to ROW_MIN, when many enemies took part.
const ROW_MAX := 70.0
const ROW_MIN := 52.0
const PAD := 14.0
const NAME_W := 240.0
const STRIP_TILES := 4
const STRIP_HELPERS := 4
const KINDS := ["kinetic", "energy", "true"]
const KIND_COLORS := [DarkRelay.KINETIC_TEXT, DarkRelay.ENERGY_TEXT, DarkRelay.TRUE_TEXT]

## The recap shown (see DeathRecap), {} for none.
var recap := {}
## True while the full recap is open.
var open := false:
	set(on):
		if open != on:
			open = on
			_refresh()

var _toggle := Button.new()
var _row_h := ROW_MAX
## Hover texts: [rect, text].
var _tips: Array = []


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group(SurrenderBanner.HUD_CLICK_GROUP)
	visible = false
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_toggle.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_toggle.pressed.connect(func(): open = not open)
	_toggle.draw.connect(_draw_toggle_key)
	add_child(_toggle)


## Shows `value`; redraws only when it changed.
func show_recap(value: Dictionary) -> void:
	if recap != value:
		recap = value
		_refresh()


## Height with rows `room` pixels tall in total available to the panel.
func height_for(room: float) -> float:
	if not open:
		return STRIP_H
	var n: int = recap.get("rows", []).size()
	_row_h = clampf(floorf((room - HEADER_H - FOOTER_H) / maxf(1.0, n)), ROW_MIN, ROW_MAX)
	return HEADER_H + FOOTER_H + _row_h * n


## Puts the panel at `pos` with height `h`, drawn at `k` times its size.
func place(pos: Vector2, h: float, k: float) -> void:
	var box := Vector2(WIDTH, h)
	if position == pos and size == box and scale == Vector2.ONE * k:
		return
	position = pos
	size = box
	scale = Vector2.ONE * k
	_refresh()


func _refresh() -> void:
	_toggle.text = "Close" if open else "Full Recap"
	var font := DarkRelay.ui_font(600)
	var key_w := _key_width()
	var w := 24.0 + font.get_string_size(_toggle.text, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL).x \
			+ (key_w + 8.0 if key_w > 0.0 else 0.0)
	_toggle.size = Vector2(ceilf(w) + 4.0, 28.0)
	_toggle.position = Vector2(WIDTH - PAD - _toggle.size.x, ((HEADER_H if open else STRIP_H) - 28.0) / 2.0)
	_toggle.queue_redraw()
	queue_redraw()


func _key_width() -> float:
	var key := Keybinds.label("death_recap")
	return 0.0 if key == "" else maxf(16.0, DarkRelay.ui_font(700).get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO).x + 10.0)


func _draw_toggle_key() -> void:
	var w := _key_width()
	if w <= 0.0:
		return
	var box := Rect2(_toggle.size.x - 10.0 - w, _toggle.size.y / 2.0 - 8.0, w, 16.0)
	_toggle.draw_rect(box, DarkRelay.VOID)
	_toggle.draw_rect(box, DarkRelay.HULL_EDGE, false, 1.0)
	_toggle.draw_string(DarkRelay.ui_font(700), box.position + Vector2(0, 12), Keybinds.label("death_recap"), HORIZONTAL_ALIGNMENT_CENTER, w, DarkRelay.FS_MICRO, DarkRelay.SIGNAL)


func _get_tooltip(at: Vector2) -> String:
	for t in _tips:
		if (t[0] as Rect2).has_point(at):
			return t[1]
	return ""


func _make_custom_tooltip(text: String) -> Object:
	return DarkRelay.tooltip(text)


# ------------------------------------------------------------ drawing

func _draw() -> void:
	_tips.clear()
	if recap.is_empty():
		return
	draw_style_box(DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL), Rect2(Vector2.ZERO, size))
	if open:
		_draw_full()
	else:
		_draw_strip()


func _draw_strip() -> void:
	var by: Array = recap.by
	var rows: Array = recap.rows
	var killer := {}
	var helpers: Array = []
	for r in rows:
		if killer.is_empty() and [r.name, r.team, r.voyager] == by:
			killer = r
		else:
			helpers.append(r)
	var col := _bright(by[1])
	_portrait(Rect2(PAD, 16, 58, 58), by[2], by[0], by[1])
	var font := DarkRelay.ui_font()
	var x := PAD + 58.0 + 12.0
	draw_string(font, Vector2(x, 28), "Killed By", HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_fit(DarkRelay.display_font(true), Vector2(x, 51), by[0], 156, DarkRelay.FS_TITLE, col)
	var sub := "%s damage" % commas(recap.total)
	if not killer.is_empty() and killer.total < recap.total:
		sub = "%s of %s damage" % [commas(killer.total), commas(recap.total)]
	_fit(font, Vector2(x, 71), sub, 156, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	x += 166.0
	# The killer's own hits; everyone else's are in the full recap.
	var sources: Array = killer.get("sources", [])
	for i in mini(sources.size(), STRIP_TILES):
		_tile(Vector2(x, 15), 48.0, 36.0, sources[i])
		x += 48.0
	if helpers.is_empty():
		return
	x += 14.0
	draw_string(font, Vector2(x, 32), "Helped By", HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	var fit := mini(STRIP_HELPERS, floori((_toggle.position.x - 8.0 - x) / 34.0))
	var shown := helpers.size() if helpers.size() <= fit else fit - 1
	for i in shown:
		_portrait(Rect2(x, 40, 30, 30), helpers[i].voyager, helpers[i].name, helpers[i].team)
		_tips.append([Rect2(x, 40, 30, 30), "%s\n%s damage" % [helpers[i].name, commas(helpers[i].total)]])
		x += 34.0
	if shown < helpers.size():
		draw_string(DarkRelay.ui_font(700), Vector2(x + 2, 60), "+%d" % (helpers.size() - shown), HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL, DarkRelay.SIGNAL)


func _draw_full() -> void:
	var title := DarkRelay.display_font(true)
	draw_string(title, Vector2(PAD, 30), "Death Recap", HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_TITLE, DarkRelay.SIGNAL)
	var after := PAD + title.get_string_size("Death Recap", HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_TITLE).x + 12.0
	var sum := "%s damage" % commas(recap.total)
	if recap.seconds >= 0.1:
		sum += " in %.1f s" % recap.seconds
	draw_string(DarkRelay.ui_font(), Vector2(after, 28), sum, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	var most := 1
	for r in recap.rows:
		most = maxi(most, r.total)
	var y := HEADER_H
	for r in recap.rows:
		_draw_row(r, y, most)
		y += _row_h
	draw_line(Vector2(1, y), Vector2(WIDTH - 1, y), DarkRelay.HULL)
	var x := PAD
	for k in 3:
		draw_rect(Rect2(x, y + 13, 9, 9), KIND_COLORS[k])
		x += 15.0
		var label: String = KINDS[k].capitalize()
		draw_string(DarkRelay.ui_font(), Vector2(x, y + 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
		x += DarkRelay.ui_font().get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL).x + 6.0
		var n := commas(recap.kinds[k])
		draw_string(DarkRelay.ui_font(700), Vector2(x, y + 22), n, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
		x += DarkRelay.ui_font(700).get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SMALL).x + 22.0


func _draw_row(r: Dictionary, y: float, most: int) -> void:
	draw_line(Vector2(1, y), Vector2(WIDTH - 1, y), DarkRelay.HULL)
	var mid := y + _row_h / 2.0
	var side := minf(46.0, _row_h - 12.0)
	_portrait(Rect2(PAD, mid - side / 2.0, side, side), r.voyager, r.name, r.team)
	var x := PAD + 46.0 + 12.0
	var bold := DarkRelay.ui_font(700)
	var total := commas(r.total)
	var total_w := bold.get_string_size(total, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY).x
	draw_string(bold, Vector2(x + NAME_W - total_w, mid), total, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	var name_room := NAME_W - total_w - 10.0
	var tag := "Killing Blow · Executed" if recap.get("executed", false) else "Killing Blow"
	var tag_w := bold.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO).x + 12.0
	if r.last:
		name_room -= tag_w + 8.0
	var name_w := _fit(bold, Vector2(x, mid), r.name, name_room, DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	if r.last:
		var box := Rect2(x + name_w + 8.0, mid - 13.0, tag_w, 16)
		draw_rect(box, DarkRelay.BAD)
		draw_string(bold, box.position + Vector2(0, 12), tag, HORIZONTAL_ALIGNMENT_CENTER, tag_w, DarkRelay.FS_MICRO, DarkRelay.VOID)
	# The row's share of the biggest one, split by damage type.
	var bar := Rect2(x, mid + 9.0, NAME_W, 6.0)
	draw_rect(bar, DarkRelay.INSET)
	var by_kind := [0, 0, 0]
	for s in r.sources:
		by_kind[s[4]] += s[3]
	if r.sources.is_empty():
		by_kind[2] = r.total
	var at := bar.position.x
	for k in 3:
		var w: float = NAME_W * by_kind[k] / most
		draw_rect(Rect2(at, bar.position.y, w, bar.size.y), KIND_COLORS[k])
		at += w
	x += NAME_W + 14.0
	var step := minf(52.0, (WIDTH - PAD - x) / maxf(1.0, r.sources.size()))
	var icon := minf(36.0, _row_h - 26.0)
	for s in r.sources:
		if s[1] == DeathRecap.PLAIN_ATTACKS:
			continue  # a tower or minion has nothing else to tell apart
		_tile(Vector2(x, mid - (icon + 17.0) / 2.0), step, icon, s)
		x += step


## One source: its icon with the key and hit count, and its damage under it.
func _tile(at: Vector2, w: float, side: float, s: Array) -> void:
	var box := Rect2(at.x + (w - side) / 2.0, at.y, side, side)
	var bold := DarkRelay.ui_font(700)
	var tex := source_icon(s[0])
	draw_rect(box, DarkRelay.INSET)
	if tex != null:
		draw_texture_rect(AbilityIcons.small(tex, 36), box, false)
	else:
		# No picture: "ATK" for basic attacks, else the initials of its name.
		draw_string(bold, Vector2(box.position.x, box.get_center().y + 4), "ATK" if s[0] == DeathRecap.ATTACK else _initials(s[1]),
				HORIZONTAL_ALIGNMENT_CENTER, side, DarkRelay.FS_MICRO, DarkRelay.TEXT_2)
	draw_rect(box, DarkRelay.HULL_EDGE, false, 1.0)
	if s[2] != "":
		_chip(box.position + Vector2(-3, -3), s[2], false)
	if s[5] > 1:
		_chip(box.end + Vector2(3, -13), "x%d" % s[5], true)
	draw_string(bold, Vector2(at.x, box.end.y + 14), commas(s[3]), HORIZONTAL_ALIGNMENT_CENTER, w, DarkRelay.FS_SMALL, KIND_COLORS[s[4]])
	_tips.append([Rect2(at.x, at.y, w, side + 17.0), "%s\n%s %s damage, %d hit%s" % [s[1], commas(s[3]), KINDS[s[4]], s[5], "" if s[5] == 1 else "s"]])


## A tiny text chip whose top left (or, with `to_left`, top right) is `at`.
func _chip(at: Vector2, text: String, to_left: bool) -> void:
	var font := DarkRelay.ui_font(700)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO).x + 6.0
	var box := Rect2(at - Vector2(w if to_left else 0.0, 0), Vector2(w, 14))
	draw_rect(box, DarkRelay.VOID)
	draw_string(font, box.position + Vector2(3, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_MICRO, DarkRelay.SIGNAL)


## A Voyager's portrait in a team-colored frame, or the initials of anything else.
func _portrait(r: Rect2, voyager: String, who: String, team: int) -> void:
	draw_rect(r, DarkRelay.INSET)
	var d: ChampionData = null
	if voyager != "" and ResourceLoader.exists("res://data/%s.tres" % voyager):
		d = load("res://data/%s.tres" % voyager)
	if d != null:
		draw_texture_rect(AbilityIcons.small(AbilityIcons.portrait(d), 58), r, false)
	elif who.contains("Tower") or who.contains("Turret"):
		_draw_tower(r)
	else:
		draw_string(DarkRelay.ui_font(700), Vector2(r.position.x, r.get_center().y + 5), _initials(who), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	draw_rect(r, _bright(team), false, 2.0)


## A small tower sign centered in `r`.
func _draw_tower(r: Rect2) -> void:
	var u := r.size.y / 46.0
	var c := r.get_center()
	for part in [Rect2(-10, -13, 4, 6), Rect2(-2, -13, 4, 6), Rect2(6, -13, 4, 6), Rect2(-10, -8, 20, 6)]:
		draw_rect(Rect2(c + part.position * u, part.size * u), DarkRelay.TEXT_2)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -2) * u, c + Vector2(6, -2) * u, c + Vector2(9, 13) * u, c + Vector2(-9, 13) * u]), DarkRelay.TEXT_2)


## Draws `text` from `at`, shrunk until it is at most `width` wide. Returns its width.
func _fit(font: Font, at: Vector2, text: String, width: float, fs: int, col: Color) -> float:
	while fs > DarkRelay.FS_MICRO and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 1
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, fs, col)
	return minf(width, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)


static func _bright(team: int) -> Color:
	return Game.team_color(team).lightened(0.15)


static func _initials(text: String) -> String:
	var out := ""
	for word in text.split(" ", false):
		out += word[0].to_upper()
	return out.left(3)


## The picture for a DeathRecap icon id, or null.
static func source_icon(id: String) -> Texture2D:
	if id == DeathRecap.OTHER or id == DeathRecap.ATTACK:
		return null
	if id.begins_with("item:"):
		var it := Shop.get_item(id.trim_prefix("item:"))
		return it.icon if it != null else null
	if id.begins_with("relic:"):
		return AbilityIcons.relic(Relics.by_id(id.trim_prefix("relic:")))
	if id.begins_with("reactor:"):
		return AbilityIcons.reactor(ReactorPage.rules().find(id.trim_prefix("reactor:")))
	return AbilityIcons.by_id(id)


static func commas(n: int) -> String:
	var s := str(n)
	for i in range(s.length() - 3, 0, -3):
		s = s.insert(i, ",")
	return s
