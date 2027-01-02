class_name HatchLock
extends HoldoutTrick
## The Freighter's trick: before every wave the team locks one of the hatches it
## would use, and its enemies board through the others. Raider ships dock at the
## hatches the wave uses; the rest stay shut behind a shutter.

## A bot locks a hatch with this much of the break left, when nobody has.
const BOT_LOCKS_AT := 9.0
## Seconds a ship takes to dock or leave, and a shutter to move.
const DOCK_SECONDS := 2.2
const SHUTTER := Vector2(9.0, 2.6)
## How far off a ship waits.
const AWAY := 46.0
## Enemies this near a hatch keep it open.
const CLEAR := 7.0

## The locked hatch (an index into HoldoutDirector.landings), or -1.
var locked := -1
## Somebody picked in this break, even if they picked none.
var picked := false
## The wave the lock is for.
var _wave := 1
## Wave -> the hatches it would use without a lock.
var _usual := {}
var _pads: Array = []
## Which hatches stand open, and what shows it.
var _open: Array[bool] = []
var _ships: Array[MeshInstance3D] = []
var _shutters: Array[MeshInstance3D] = []
var _moves: Array = []
var _look_in := 0.0


func setup(layout: Dictionary, segs: PackedVector4Array, half: float) -> void:
	super(layout, segs, half)
	_pads = layout.pads


func draw(parent: Node3D, root: Node3D, layout: Dictionary) -> void:
	FreighterLook.draw(parent, root, layout)
	var ship := FreighterLook.raider_ship()
	var shutter := FreighterLook.shutter(SHUTTER.x, SHUTTER.y)
	var paint := HoldoutLook.mat(HoldoutLook.SOLID)
	for i in _pads.size():
		var turn := Basis(Vector3.UP, -_out(i).angle())
		var door := HoldoutLook.add(self, shutter, paint, true)
		door.transform = Transform3D(turn, _rim(i, 0.0))
		_shutters.append(door)
		var s := HoldoutLook.add(self, ship, paint, true)
		s.transform = Transform3D(turn, _rim(i, AWAY))
		s.hide()
		_ships.append(s)


func built(_info: Dictionary) -> void:
	_open.resize(_pads.size())
	_open.fill(false)
	_moves.resize(_pads.size())


## Which way hatch `i` opens: away from the ship.
func _out(i: int) -> Vector2:
	return (HoldoutMap.v2(_pads[i]) - Vector2(_pads[i][2], _pads[i][3])).normalized()


## The ground `off` meters past the outer rim of hatch `i`.
func _rim(i: int, off: float) -> Vector3:
	var p := HoldoutMap.v2(_pads[i]) + _out(i) * ((7.3 if i == 0 else 4.9) + off)
	return Vector3(p.x, 0, p.y)


# --------------------------------------------------------------- the lock

func landings_used(w: int, at: Array) -> Array:
	_usual[w] = at
	# A wave that lands on top of the one before keeps the lock: no break, no new pick.
	if w < _wave or not can_lock(w, locked):
		return at
	return at.filter(func(i: int) -> bool: return i != locked)


## Whether hatch `i` can be locked for wave `w`: the wave uses it and has
## another way in.
func can_lock(w: int, i: int) -> bool:
	var usual: Array = _usual.get(w, [])
	return usual.size() > 1 and usual.has(i)


## Locks hatch `i` for the next wave (-1, or the locked one again: none).
func lock(i: int) -> void:
	var d: HoldoutDirector = Game.holdout
	if d == null or d.phase != "break" or (i >= 0 and not can_lock(_wave, i)):
		return
	picked = true
	locked = -1 if i == locked else i
	if locked >= 0:
		called.emit("%s Locked" % map.landing_names[locked], DarkRelay.GOLD)
	_look_in = 0.0
	changed.emit()


func break_started(next_wave: int) -> void:
	_next(next_wave)
	picked = false


func wave_started(wave: int) -> void:
	_look_in = 0.0
	if wave != _wave:
		_next(wave)


## The lock stays on from wave to wave while the next one uses that hatch too.
func _next(wave: int) -> void:
	_wave = wave
	Game.holdout.landings_of(wave)
	if not can_lock(wave, locked):
		locked = -1
	changed.emit()


## Nobody has picked: a bot shuts the hatch nearest to the Core.
func bot_turn(_bot: HoldoutBot, d: HoldoutDirector) -> bool:
	if picked or locked >= 0 or d.phase != "break" or d.break_left > BOT_LOCKS_AT:
		return false
	var best := -1
	for i: int in _usual.get(_wave, []):
		if can_lock(_wave, i) and (best < 0 or d.landings()[i][1] < d.landings()[best][1]):
			best = i
	if best >= 0:
		lock(best)
	return false


# --------------------------------------------------------------- what shows

func side_row() -> Array:
	return ["Hatch Locked", map.landing_names[locked].trim_suffix(" Hatch") if locked >= 0 else "None"]


func landings_shown(w: int) -> Array:
	return _usual.get(w, [])


func break_part(w: int, at: int) -> Control:
	if _usual.get(w, []).size() < 2:
		return null
	var col := VBoxContainer.new()
	if at == locked:
		var words := DarkRelay.label("Nobody boards here. Its enemies use the other hatches.", 13, DarkRelay.TEXT_2)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size = Vector2(150, 60)
		col.add_child(words)
	var b := Button.new()
	b.text = "Open It Again" if at == locked else "Lock This Hatch"
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 36
	b.pressed.connect(lock.bind(at))
	col.add_child(b)
	return col


func minimap_marks() -> Array:
	var out := []
	for i in _pads.size():
		out.append([HoldoutMap.v3(_pads[i]), Game.team_color(Game.TEAM_RED) if _open[i] else DarkRelay.TEXT_2, _open[i]])
	return out


func tick(delta: float) -> void:
	_look_in -= delta
	if _look_in > 0.0:
		return
	_look_in = 0.5
	var d: HoldoutDirector = Game.holdout
	var using := d.landings_of(mini(d.wave_count(), d.wave + 1 if d.phase == "break" else d.wave))
	for i in _pads.size():
		var busy := using.has(i) or not d.waiting(i).is_empty()
		if not busy and _open[i]:
			busy = d.foes.any(func(f) -> bool: return is_instance_valid(f) and Game.flat_dist(f.global_position, d.landings()[i][2]) < CLEAR)
		if busy != _open[i]:
			_open[i] = busy
			_show(i)


func _show(i: int) -> void:
	if not Game.presentation or _ships.is_empty():
		return
	var ship := _ships[i]
	var open := _open[i]
	if open:
		ship.show()
	if _moves[i] != null:
		_moves[i].kill()
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC)
	_moves[i] = t
	t.tween_property(ship, "position", _rim(i, 6.6 if open else AWAY), DOCK_SECONDS).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	t.tween_property(_shutters[i], "position:y", -SHUTTER.y - 0.3 if open else 0.0, DOCK_SECONDS * 0.5).set_ease(Tween.EASE_IN_OUT).set_delay(DOCK_SECONDS * 0.5 if open else 0.0)
	Audio.play_at("structures/core_open", _rim(i, 0.0))
	if not open:
		t.chain().tween_callback(func() -> void:
			if not _open[i]:
				ship.hide())
