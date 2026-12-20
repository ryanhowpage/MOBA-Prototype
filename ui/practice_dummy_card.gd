class_name PracticeDummyCard
extends PanelContainer
## One training dummy's settings in the Practice Range (ui/practice_panel.gd):
## level, health, Kinetic Resist, Energy Resist and walk speed sliders, Casts
## and Walks switches, and Refill, Copy To All and Remove. Opened from the
## Dummies tab's list or by Alt+clicking a dummy on the deck; it sits left of
## the damage meter and closes with X (or when the dummy is removed).
## Changes go through PracticeRange.set_dummy_settings.

signal closed

## [settings key, caption, default, min, max, step] for each slider. The
## panel's New Dummy Settings uses the same rows.
const SLIDERS := [
	["level", "Level", 1.0, 1.0, 18.0, 1.0],
	["hp", "Health", 3000.0, 100.0, 20000.0, 100.0],
	["k_res", "K.Res", 0.0, 0.0, 300.0, 5.0],
	["e_res", "E.Res", 0.0, 0.0, 300.0, 5.0],
	["move_speed", "Walk", TrainingDummy.STRAFE, 1.0, 8.0, 0.1],
]
const WIDTH := 300.0
const SETTLE := 0.35

var practice = null
var dummy = null
var _rows := {}
var _casts: CheckBox
var _walks: CheckBox
var _title: Label
var _sub: Label
var _pending := -1.0


func _ready() -> void:
	name = "PracticeDummyCard"
	add_theme_stylebox_override("panel", DarkRelay.window_style(DarkRelay.R_CTL))
	custom_minimum_size.x = WIDTH
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_3)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_1)
	margin.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var names := VBoxContainer.new()
	names.add_theme_constant_override("separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(names)
	_title = DarkRelay.title_label("", DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	names.add_child(_title)
	_sub = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	names.add_child(_sub)
	var x := _button("X", close)
	x.size_flags_horizontal = Control.SIZE_SHRINK_END
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(x)

	var s := _settings()
	for spec in SLIDERS:
		var key: String = spec[0]
		var row := slider_row(spec, float(s.get(key, spec[2])), func(v: float) -> void:
			_rows[key].value_label.text = value_text(key, v)
			_pending = SETTLE)
		_rows[key] = row
		col.add_child(row.box)
	var flags := GridContainer.new()
	flags.columns = 2
	flags.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	col.add_child(flags)
	_casts = _check("Casts At You", bool(s.get("casts", false)), "Fires its Training Bolt at enemy Voyagers in range")
	if dummy.kind == TrainingDummy.Kind.FIGHTER:
		_casts.set_pressed_no_signal(true)
		_casts.disabled = true
	flags.add_child(_casts)
	_walks = _check("Walks", bool(s.get("walks", false)), "Strafes side to side")
	flags.add_child(_walks)
	var buttons := GridContainer.new()
	buttons.columns = 3
	buttons.add_theme_constant_override("h_separation", DarkRelay.SP_1)
	col.add_child(buttons)
	buttons.add_child(_button("Refill", func() -> void: _call("refill_dummy", [dummy])))
	buttons.add_child(_button("Copy To All", func() -> void:
		_apply_now()
		_call("copy_settings_to_all", [_settings()])))
	var remove := _button("Remove", func() -> void:
		_call("remove_dummy", [dummy])
		close())
	remove.add_theme_color_override("font_color", Color("FFB0AB"))
	buttons.add_child(remove)
	_show_head()
	_place()
	get_viewport().size_changed.connect(_place)


## Sits left of the damage meter (or at the right edge when it's hidden).
func _place() -> void:
	var w := get_viewport().get_visible_rect().size.x
	var right := 10.0 + (PracticeMeter.WIDTH + 10.0 if PracticeMeter.shown else 0.0)
	reset_size()
	position = Vector2(w - right - size.x, 108)


func _process(delta: float) -> void:
	if dummy == null or not is_instance_valid(dummy) or dummy.is_queued_for_deletion():
		close()
		return
	if _pending >= 0.0:
		_pending -= delta
		if _pending < 0.0:
			_apply_now()


func close() -> void:
	if is_queued_for_deletion():
		return
	# An edit still waiting out the settle delay is applied, not dropped.
	if _pending >= 0.0 and dummy != null and is_instance_valid(dummy) and not dummy.is_queued_for_deletion():
		_apply_now()
	closed.emit()
	queue_free()


func _show_head() -> void:
	if dummy == null or not is_instance_valid(dummy):
		return
	_title.text = "Dummy: %s" % PracticePanel.dummy_name(dummy.kind)
	_sub.text = ("Ally" if dummy.team == Game.TEAM_BLUE else "Enemy") + " dummy"


## The dummy's settings (PracticeRange.dummy_settings), or what can be read
## off it when the range has no such method.
func _settings() -> Dictionary:
	if practice != null and practice.has_method("dummy_settings") and dummy != null and is_instance_valid(dummy):
		return practice.dummy_settings(dummy)
	if dummy == null or not is_instance_valid(dummy):
		return {}
	return {"kind": dummy.kind, "team": dummy.team, "level": dummy.level, "hp": dummy.max_hp,
		"k_res": dummy.armor, "e_res": dummy.energy_resist}


func _apply_now() -> void:
	_pending = -1.0
	var s := _settings()
	for key in _rows:
		s[key] = int(_rows[key].slider.value) if key == "level" else _rows[key].slider.value
	if not _casts.disabled:
		s["casts"] = _casts.button_pressed
	s["walks"] = _walks.button_pressed
	_call("set_dummy_settings", [dummy, s])
	_show_head()


func _call(method: String, args: Array) -> void:
	if practice != null and practice.has_method(method):
		practice.callv(method, args)


func _check(text: String, on: bool, tip: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.focus_mode = Control.FOCUS_NONE
	c.tooltip_text = tip
	c.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	c.toggled.connect(func(_on: bool) -> void: _pending = 0.01)
	return c


## Tooltips by button label (kept out of the button calls, where the Title
## Case check reads every string as a label).
const TIPS := {
	"X": "Close",
	"Refill": "Full health and shield again",
	"Copy To All": "Every dummy on the deck gets this level, health, resists and walk settings",
	"Remove": "Take this dummy off the deck",
}


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = TIPS.get(text, "")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = DarkRelay.H_SM
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.pressed.connect(cb)
	return b


## A captioned slider with its value at the right: {box, slider, value_label}.
## `on_change` gets the new value on every step.
static func slider_row(spec: Array, value: float, on_change: Callable) -> Dictionary:
	var key: String = spec[0]
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", DarkRelay.SP_2)
	var cap := DarkRelay.label(spec[1], DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	cap.custom_minimum_size.x = 52
	box.add_child(cap)
	var s := HSlider.new()
	s.min_value = spec[3]
	s.max_value = float(Champion.max_level()) if key == "level" else spec[4]
	s.step = spec[5]
	s.value = value
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size = Vector2(0, 20)
	box.add_child(s)
	var v := DarkRelay.label(value_text(key, value), DarkRelay.FS_SMALL, DarkRelay.SIGNAL)
	v.custom_minimum_size.x = 52
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(v)
	s.value_changed.connect(on_change)
	return {"box": box, "slider": s, "value_label": v}


static func value_text(key: String, v: float) -> String:
	match key:
		"level":
			return str(int(v))
		"hp":
			return PracticePanel._thousands(roundi(v))
		"move_speed":
			return "%.1f" % v
	return str(roundi(v))
