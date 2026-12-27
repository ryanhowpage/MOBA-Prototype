class_name EpochClock
extends Node3D
## Epoch's Strike the Hour clock over an enemy: a small clock face (dark
## glass, brass rim, cyan ticks) whose ivory hand sweeps clockwise to twelve
## as the clock runs out, with one brass chime pip lit per chime (twelve,
## three, six, nine) and the chime count as a numeral (I to IV) under it.
## The face blinks through its last second. It is deliberately unlike
## Tachyon's DelayedStrike dial (a small ring that shrinks with one orbiting
## tick): a full, fixed-size face, higher up, with hands and numerals.
##
## Presentation only. It follows the passive events the simulation emits
## (Game.emit_fx("passive", epoch, target, {"effect": "clock", "n", "dur"})
## and {"effect": "strike"}), so online clients draw the same clock from the
## same events. One clock per Epoch per target; it counts down on its own
## between events and fades out if no strike ever comes.

## A full turn of the hand is the 6 s time cap: a 3 s clock starts at six.
const TIME_CAP := 6.0
const HEIGHT := 2.95
const SIZE := 0.95
const SHADER := preload("res://visuals/shaders/epoch_clock.gdshader")
const NUMERALS := ["", "I", "II", "III", "IV"]
const GROUP := "epoch_clocks"

## The Epoch whose clock this is (any unit; puppets online).
var source = null
var source_id := 0
var left := 3.0
var chimes := 1

var _mat: ShaderMaterial
var _label: Label3D
var _shown_angle := PI
var _pop := 0.0
var _set_pop := 1.0
var _t := 0.0
## Seconds past zero with no strike (a missed event): fade out after a beat.
var _over := 0.0
## Midnight: the hand swings to twelve over `_midnight_len` seconds.
var _midnight := -1.0
var _midnight_len := 1.0
var _fading := false


## The clock `source` keeps on `target`, made if it has none yet.
static func on(target, src, uid := 0) -> EpochClock:
	var have := find(target, src, uid)
	if have != null:
		have.source = src
		return have
	var c := EpochClock.new()
	c.name = "EpochClock"
	c.source = src
	c.source_id = uid
	c.add_to_group(GROUP)
	target.add_child(c)
	return c


## The clock `src` keeps on `target`, or null.
static func find(target, src, uid := 0) -> EpochClock:
	if target == null or not is_instance_valid(target):
		return null
	for ch in target.get_children():
		if ch is EpochClock and (ch.source_id == uid if uid > 0 else ch.source == src) and not ch._fading:
			return ch
	return null


## Every live clock `src` keeps, on any unit.
static func all_of(src) -> Array:
	var out := []
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return out
	var uid := int(src.get_meta("net_id", 0)) if is_instance_valid(src) else 0
	for c in tree.get_nodes_in_group(GROUP):
		if c is EpochClock and (c.source_id == uid if uid > 0 else c.source == src) and not c._fading:
			out.append(c)
	return out


func _ready() -> void:
	var host = get_parent()
	var sc := 1.0
	if host != null and host.get("radius") != null:
		sc = clampf(float(host.radius) / 0.5, 1.0, 2.2)
	# Two Epochs' clocks on one target sit side by side.
	var idx := 0
	for ch in host.get_children():
		if ch == self:
			break
		if ch is EpochClock:
			idx += 1
	position = Vector3(idx * 1.05, HEIGHT * minf(sc, 1.15), 0)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(SIZE, SIZE)
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.render_priority = 9
	EpochFx.dress_clock(_mat, source)
	mi.material_override = _mat
	add_child(mi)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 44
	_label.pixel_size = 0.007
	_label.outline_size = 12
	_label.modulate = Color("F4EBD0")
	_label.outline_modulate = Color(0.04, 0.07, 0.11, 0.9)
	_label.position = Vector3(0, -SIZE * 0.62, 0)
	_label.render_priority = 10
	add_child(_label)
	_shown_angle = _target_angle()
	_refresh()


## A clock set or changed: `secs` left and `n` chimes. More chimes (Wind
## Up) ratchets the hand back a notch and pops the new pip.
func set_state(secs: float, n: int) -> void:
	if n > chimes:
		_pop = 1.0
	elif secs > left + 0.05:
		_pop = maxf(_pop, 0.6)
	left = clampf(secs, 0.0, TIME_CAP)
	chimes = clampi(n, 1, 4)
	_over = 0.0
	_midnight = -1.0
	if _label != null:
		_refresh()


## A skin's own light on the face.
func tint(light: Color) -> void:
	if _mat != null:
		_mat.set_shader_parameter("tick_color", light)


## Midnight: the hand swings up to twelve over `secs` (the delay). If no
## strike follows (the target got out of range), the clock goes on.
func swing_to_midnight(secs: float) -> void:
	_midnight = 0.0
	_midnight_len = maxf(secs, 0.05)


## The clock struck: it lights up, swells and fades away.
func strike() -> void:
	if _fading:
		return
	_fading = true
	remove_from_group(GROUP)
	_shown_angle = TAU
	if _mat == null:
		queue_free()
		return
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("flash", v), 1.0, 0.0, 0.35)
	tw.tween_property(self, "scale", Vector3.ONE * 1.6, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("alpha", v), 1.0, 0.0, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_property(_label, "modulate:a", 0.0, 0.2)
	tw.chain().tween_callback(queue_free)


## Clockwise from twelve: a full clock (6 s) points at twelve after one
## turn back, so the hand sweeps down to twelve as time runs out.
func _target_angle() -> float:
	return TAU * (1.0 - clampf(left, 0.0, TIME_CAP) / TIME_CAP)


func _process(delta: float) -> void:
	if _fading:
		return
	var host = get_parent()
	if host == null or host.get("alive") == false:
		strike_quietly()
		return
	_t += delta
	left = maxf(0.0, left - delta)
	if left <= 0.0:
		_over += delta
		if _over > 0.6:
			strike_quietly()
			return
	var want := _target_angle()
	if _midnight >= 0.0:
		_midnight += delta
		var f := clampf(_midnight / _midnight_len, 0.0, 1.0)
		want = lerpf(want, TAU, f * f * (3.0 - 2.0 * f))
		if _midnight > _midnight_len + 0.5:
			_midnight = -1.0
	# Ratchet: the hand snaps quickly toward where it should be.
	_shown_angle = lerpf(_shown_angle, want, clampf(delta * 14.0, 0.0, 1.0))
	_pop = maxf(0.0, _pop - delta * 2.5)
	_set_pop = maxf(0.0, _set_pop - delta * 4.0)
	_refresh()


## Fades out without a strike (the target died, or the event never came).
func strike_quietly() -> void:
	if _fading:
		return
	_fading = true
	remove_from_group(GROUP)
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "scale", Vector3.ONE * 0.6, 0.25)
	if _mat != null:
		tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("alpha", v), 1.0, 0.0, 0.25)
	tw.chain().tween_callback(queue_free)


func _refresh() -> void:
	var flash := 0.0
	if left < 1.0 and _midnight < 0.0:
		# Last second: the face blinks, faster as it nears zero.
		flash = 0.35 * (0.5 + 0.5 * sin(_t * lerpf(10.0, 24.0, 1.0 - left)))
	if _midnight >= 0.0:
		flash = 0.5 * clampf(_midnight / _midnight_len, 0.0, 1.0)
	flash = maxf(flash, _set_pop * 0.8)
	_mat.set_shader_parameter("hand_angle", _shown_angle)
	_mat.set_shader_parameter("chimes", float(chimes))
	_mat.set_shader_parameter("pop", _pop)
	_mat.set_shader_parameter("flash", flash)
	scale = Vector3.ONE * (1.0 + 0.25 * _set_pop + 0.12 * _pop)
	_label.text = NUMERALS[chimes]
	_label.scale = Vector3.ONE * (1.0 + 0.5 * _pop)
