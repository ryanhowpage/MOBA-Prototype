class_name LoopTally
extends Label3D
## Causality Loop's queue counter: a small "×N" over a target with replayed
## attacks still waiting to land on it (DelayedStrike.queued_on). It grows
## with each new replay, ticks down as they land and frees itself once none
## are left, so it clears when the loop resolves. Visual only: on the server
## and offline it counts the real strikes; online clients count their
## visual_only copies, which carry the "loop" flag in the "dstrike" effect.

## Height over the unit's origin: above the health bar and the echo dial.
const HEIGHT := 3.05
const NODE_NAME := "LoopTally"

var _count := -1
var _pop := 0.0


## Puts a tally over `t` if it has none yet, in the recipe `fx_style`'s hue.
static func track(t, fx_style := "") -> LoopTally:
	if t == null or not is_instance_valid(t):
		return null
	var have = t.get_node_or_null(NODE_NAME)
	if have is LoopTally:
		return have
	var l := LoopTally.new()
	l.name = NODE_NAME
	var rec := FxCatalog.recipe(fx_style if fx_style != "" else "tachyon:R", "replay")
	l.modulate = rec.accent
	l.outline_modulate = Color(rec.color.darkened(0.6), 0.9)
	t.add_child(l)
	return l


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	fixed_size = false
	font_size = 56
	pixel_size = 0.008
	outline_size = 14
	position = Vector3(0, HEIGHT, 0)
	render_priority = 10
	_refresh()


func _process(delta: float) -> void:
	_pop = maxf(0.0, _pop - delta * 4.0)
	_refresh()


## Attacks queued on the unit this tally sits over.
func count() -> int:
	return _count


func _refresh() -> void:
	var n := DelayedStrike.queued_on(get_parent())
	if n <= 0:
		_count = 0
		queue_free()
		return
	if n > _count:
		_pop = 1.0
	if n != _count:
		_count = n
		text = "×%d" % n
	scale = Vector3.ONE * (1.0 + 0.35 * _pop)
