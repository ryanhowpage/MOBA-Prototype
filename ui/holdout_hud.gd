class_name HoldoutHud
extends Hud
## The match HUD in Holdout: the usual one, with the wave plate in place of the
## score bar (your Core, the wave, the enemies left), a card with what comes
## next in place of the objective timers, the boss's bar, the break window
## (ui/holdout_break.gd) and Holdout's own results (ui/holdout_results.gd).

## How often the numbers are read, in seconds.
const EVERY := 0.1
const CALL_SECONDS := 3.5
const BOSS_BAR := Vector2(600, 28)
const SIDE_WIDTH := 232.0

var director: HoldoutDirector = null

var _plate := PanelContainer.new()
var _wave_word := DarkRelay.title_label("", 28)
var _core_bars: Array[HoldoutBar] = []
var _right_word := DarkRelay.label("", 12, DarkRelay.TEXT_2)
var _right_value := DarkRelay.title_label("", 22)
var _boss := HoldoutBar.new(BOSS_BAR, DarkRelay.BAD)
var _move := DarkRelay.title_label("", 20, DarkRelay.WARN)
var _call := DarkRelay.title_label("", 22, DarkRelay.GOLD)
var _call_until := 0.0
var _side := PanelContainer.new()
var _side_rows := {}
var _break: HoldoutBreak = null
var _next_read := 0.0
## Each Core's share of its health at the last look.
var _core_shares := {}
var _core_warned := -100.0


func _ready() -> void:
	super()
	_top.hide()
	_objectives.hide()
	_build_plate()
	_build_side()
	_break = HoldoutBreak.new()
	_break.director = director
	_break.champ = champ
	add_child(_break)
	move_child(_break, _shop.get_index())
	_break.size_flags_changed.connect(_place_break)
	_break.resized.connect(_place_break)
	get_viewport().size_changed.connect(_place_break)
	_place_break()
	director.wave_landed.connect(_on_wave_landed)
	director.wave_over.connect(_on_wave_over)
	director.boss_landed.connect(_on_boss_landed)
	director.boss_fell.connect(func(b, _w: int) -> void: call_out("%s Destroyed" % b.unit_name))
	director.tower_lost.connect(func(_t) -> void: notice("A tower fell. Rebuild it from its ruin with %s." % _k("interact"), DarkRelay.WARN))
	var reactor: HoldoutReactor = Game.map_info.reactor
	reactor.opened.connect(func() -> void: call_out("The Reactor Is Open", DarkRelay.NEBULA.lightened(0.4)))
	director.trick().called.connect(call_out)
	reactor.captured.connect(func(_t: int) -> void: call_out("Reactor Captured: Core And Towers Repaired"))


func _build_plate() -> void:
	_plate.name = "WavePlate"
	_plate.add_theme_stylebox_override("panel", DarkRelay.card_style(DarkRelay.LAMP, 6))
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	move_child(_plate, 0)
	var bar := TopBar.bar_size()
	_anchor(_plate, 0.5, 0.0, 0.5, 0.0, -bar.x / 2.0, 0, bar.x / 2.0, bar.y)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(pad)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(row)
	var left := _column(row)
	left.add_child(DarkRelay.label("Your Core" if director.cores().size() == 1 else "Your Cores", 12, DarkRelay.TEXT_2))
	var bars := HBoxContainer.new()
	bars.add_theme_constant_override("separation", 6)
	left.add_child(bars)
	for i in director.cores().size():
		var b := HoldoutBar.new(Vector2(150.0 / director.cores().size() - 3.0, 14), Game.team_color(Game.TEAM_BLUE))
		bars.add_child(b)
		_core_bars.append(b)
	_wave_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wave_word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_wave_word)
	var right := _column(row)
	for l: Label in [_right_word, _right_value]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(l)
	right.add_theme_constant_override("separation", -4)
	add_child(_boss)
	_anchor(_boss, 0.5, 0.0, 0.5, 0.0, -BOSS_BAR.x / 2.0, bar.y + 8.0, BOSS_BAR.x / 2.0, bar.y + 8.0 + BOSS_BAR.y)
	_boss.hide()
	for l: Label in [_move, _call]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", DarkRelay.VOID)
		l.add_theme_constant_override("outline_size", 7)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
	_anchor(_move, 0.5, 0.0, 0.5, 0.0, -300, bar.y + 40.0, 300, bar.y + 66.0)
	_anchor(_call, 0.5, 0.0, 0.5, 0.0, -400, bar.y + 66.0, 400, bar.y + 96.0)


func _column(row: HBoxContainer) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 150
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	return col


func _build_side() -> void:
	_side.name = "NextCard"
	_side.add_theme_stylebox_override("panel", DarkRelay.card_style(DarkRelay.LAMP, 18))
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_side)
	move_child(_side, 0)
	_anchor(_side, 0.0, 0.0, 0.0, 0.0, 12, 8, 12 + SIDE_WIDTH, 8)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.add_child(grid)
	var rows := ["Next Wave", "Reactor", "Time"]
	if not director.trick().side_row().is_empty():
		rows.append(director.trick().side_row()[0])
	for key: String in rows:
		grid.add_child(DarkRelay.label(key, 14, DarkRelay.TEXT_2))
		var value := DarkRelay.label("", 14)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(value)
		_side_rows[key] = value


## Under the wave plate and over the console, as tall as it needs. On a small
## window it steps aside for a talent or stat choice.
func _place_break() -> void:
	if _break == null:
		return
	var screen := get_viewport().get_visible_rect().size
	var want := _break.get_combined_minimum_size()
	_break.size = want
	var spot := Rect2(Vector2(roundf((screen.x - want.x) * 0.5), TopBar.bar_size().y + 46.0), want)
	for picker: Control in [_talents, _stat_points]:
		var taken := picker.get_global_rect()
		if picker.visible and spot.intersects(taken):
			spot.position.x = roundf(taken.end.x + 8.0 if taken.get_center().x < screen.x * 0.5 else taken.position.x - want.x - 8.0)
	spot.position.x = clampf(spot.position.x, 8.0, maxf(8.0, screen.x - want.x - 8.0))
	_break.position = spot.position


func _refresh_side_panels() -> void:
	super()
	_objectives.hide()
	_side.visible = not _overlay_open


func _process(delta: float) -> void:
	super(delta)
	_next_read -= delta
	if _next_read > 0.0 or Game.game_over:
		return
	_next_read = EVERY
	_read()


static func clock(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func _say(l: Label, text: String) -> void:
	if l.text != text:
		l.text = text


func _read() -> void:
	var d := director
	var cores := d.cores()
	var lost := 0.001
	var hurt := -1
	for i in cores.size():
		var share: float = cores[i].hp / cores[i].max_hp if is_instance_valid(cores[i]) and cores[i].alive else 0.0
		_core_bars[i].color = DarkRelay.BAD if share < 0.3 else Game.team_color(Game.TEAM_BLUE)
		_core_bars[i].show_share(share)
		if _core_shares.get(i, 1.0) - share > lost:
			lost = _core_shares.get(i, 1.0) - share
			hurt = i
		_core_shares[i] = share
	if hurt >= 0 and _core_shares[hurt] > 0.0 and Game.match_time - _core_warned > 8.0:
		_core_warned = Game.match_time
		var names := d.trick().core_names()
		call_out("%s Is Under Attack" % (names[hurt] if hurt < names.size() else "Your Core"), DarkRelay.BAD)
	var resting := d.phase == "break"
	_say(_wave_word, "Wave %d" % d.wave if not resting else "Wave %d Cleared" % d.wave if d.wave > 0 else "Get Ready")
	_say(_right_word, "Next Wave In" if resting else "Enemies Left")
	_say(_right_value, clock(d.break_left) if resting else str(d.left()))
	var next := d.next_in()
	_say(_side_rows["Next Wave"], "In " + clock(d.break_left) if resting else "Last Wave" if d.wave >= d.wave_count() else "In " + clock(next) if next >= 0.0 else "After The Boss")
	_say(_side_rows["Time"], clock(floorf(Game.match_time)))
	var reactor: HoldoutReactor = Game.map_info.reactor
	_say(_side_rows["Reactor"], "Open, %s Left" % clock(reactor.closes_at - Game.match_time) if reactor.state == "ready" else "Opens On Wave %d" % reactor.next_wave if reactor.next_wave > 0 else "No More")
	var own := d.trick().side_row()
	if not own.is_empty() and _side_rows.has(own[0]):
		_say(_side_rows[own[0]], own[1])
	_boss.visible = d.boss_alive()
	var coming := {}
	if _boss.visible:
		_boss.show_share(d.boss.hp / d.boss.max_hp, d.boss.unit_name)
		coming = d.boss.coming_move()
	_say(_move, "%s In %.1f" % [coming.name, coming.left] if not coming.is_empty() else "")
	if _call.text != "" and Game.match_time >= _call_until:
		_call.text = ""
	var wanted: bool = (resting or d.offers.has(champ)) and not _shop.visible and not _overlay_open
	if _break.visible != wanted:
		_break.visible = wanted
	if wanted:
		_break.refresh()
		_place_break()


## A line in the middle under the plate for a few seconds.
func call_out(text: String, col := DarkRelay.GOLD) -> void:
	_call.text = text
	_call.add_theme_color_override("font_color", col)
	_call_until = Game.match_time + CALL_SECONDS


func _on_wave_landed(wave: int) -> void:
	if director.rules.boss(wave) == "":
		var from := director.landings_of(wave)
		for i in from:
			if director.map.landing_from_wave[i] == wave and wave > 1:
				call_out("Wave %d: %s Opens" % [wave, director.map.landing_names[i]], DarkRelay.WARN)
				return
		call_out("Wave %d Lands" % wave, DarkRelay.WARN)


func _on_wave_over(wave: int) -> void:
	call_out("+%d Gold" % director.rules.gold_for(wave))


func _on_boss_landed(b) -> void:
	call_out("%s Lands" % b.unit_name, DarkRelay.BAD)
	if b is HoldoutBeast and b.foe == "major":
		b.split.connect(func(_at: Vector3) -> void:
			call_out("%d Scrap Mites Crawl Out" % director.rules.crawler_mites, DarkRelay.WARN))


func _show_post_game(winner_team: int) -> void:
	var layer_over := CanvasLayer.new()
	layer_over.name = "Results"
	layer_over.layer = layer + 1
	get_parent().add_child(layer_over)
	var results := HoldoutResults.new()
	results.match_scene = get_parent()
	results.won = winner_team == Game.TEAM_BLUE
	layer_over.add_child(results)
	hide()


func _on_match_ended(winner_team: int) -> void:
	_shop.hide()
	_help_box.hide()
	_break.hide()
	_ending = MatchEnding.begin(get_tree(), winner_team)
	if _ending == null:
		_show_post_game(winner_team)
		return
	hide()
	_ending.finished.connect(func(_results: bool) -> void:
		_ending = null
		_show_post_game(winner_team))
