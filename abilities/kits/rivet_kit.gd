class_name RivetKit
extends VoyagerKit
## Rivet: the rivets he drives in stay in, and at three of them his next dash
## into that target nails it down. Overtime lasts as long as he keeps hitting
## Voyagers, and a long one ends in a break. Numbers: data/rivet.tres.

const MARK := "driven"
const BREAK := "overtime_break"
## Seconds of steam in one puff of Overtime's effect.
const VENT := 2.0

## Seconds of Overtime left (0: it isn't running) and how long it has run.
var overtime_left := 0.0
var overtime_run := 0.0
var _overtime: AbilityData = null
var _vent_at := 0.0
## Rivets the swing on its way drives in.
var _loaded := 0


func cast(a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	if a.key != "E":
		return
	_overtime = a
	overtime_left = a.duration
	overtime_run = 0.0
	_vent_at = VENT
	var shift: AbilityData = a.duplicate()
	shift.kind = "haste"
	AbilityRunner.execute(c, shift, point)


# ------------------------------------------------------------------ rivets

func attack_released(t) -> void:
	_loaded = 0
	if not is_instance_valid(t) or t.team == c.team or t.is_structure or t.is_ward:
		return
	if c._empower_shot_pending:
		_loaded += 1
	# The count just started over: this is Work Hardened's blow.
	if c.attack_counter == 0:
		_loaded += 1


func attack_landed(t, amount: float) -> void:
	var n := _loaded
	_loaded = 0
	if amount <= 0.0 or t.team == c.team or not t.alive:
		return
	if n > 0:
		var q: AbilityData = c.abilities["Q"]
		var full := int(q.num("rivets"))
		set_marks(t, MARK, mini(marks_on(t, MARK) + n, full), full, q.num("rivet_time"))
	if t.counts_as_voyager():
		_stretch()


func ability_hit(t) -> void:
	var a = Unit.pending_hit_ability
	if a == null or not a.key in ["W", "R"] or a.display_name != c.abilities[a.key].display_name:
		return
	var q: AbilityData = c.abilities["Q"]
	if not t.alive or marks_on(t, MARK) < int(q.num("rivets")):
		return
	set_marks(t, MARK, 0, 0, 0.0)
	# It holds on from where the dash's own stun lets go.
	var hold: float = q.num("hold") + a.stun_duration
	var walled := by_wall(t, q.num("wall"))
	if walled:
		t.apply_stun(hold)
	else:
		t.apply_root(hold)
	t.mark_cc(c, hold, walled)
	moment("nail", "Q", t, Vector3.INF, {"dur": hold, "n": int(walled)})


## True when a wall, a rock or the edge of the map is within `reach` of `t`.
static func by_wall(t, reach: float) -> bool:
	var at := Vector3(t.global_position.x, 0.0, t.global_position.z)
	if Skillshot._hits_wall(at, t.radius + reach):
		return true
	for i in 16:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 16.0)
		if Skillshot._hits_wall(at + way * (t.radius + reach), 0.0) or Skillshot._hits_wall(at + way * (t.radius + reach * 0.5), 0.0):
			return true
	return false


func unit_died(u, _killer, _by_us: bool) -> void:
	set_marks(u, MARK, 0, 0, 0.0)


# ---------------------------------------------------------------- Overtime

func _stretch() -> void:
	if overtime_left <= 0.0:
		return
	overtime_left = minf(overtime_left + _overtime.num("extend"), maxf(_overtime.num("max_time") - overtime_run, overtime_left))
	c.apply_haste(_overtime.move_speed_pct, _overtime.attack_speed_pct, overtime_left)


func tick(delta: float) -> void:
	if overtime_left <= 0.0:
		return
	overtime_left -= delta
	overtime_run += delta
	if overtime_left > 0.0:
		if overtime_run >= _vent_at:
			_vent_at += VENT
			moment("vent", "E", c, Vector3.INF, {"dur": minf(overtime_left, VENT)})
		return
	overtime_left = 0.0
	if overtime_run + delta >= _overtime.num("break_after") and _overtime.num("break_pct") > 0.001:
		c.add_timed_stats(BREAK, {"attack_speed_pct": -_overtime.num("break_pct")}, _overtime.num("break_time"))
		moment("break", "E", c)


func died(_killer) -> void:
	overtime_left = 0.0
	_loaded = 0


# -------------------------------------------------------------------- bots

func bot_keeps(ai, key: String) -> bool:
	return key == "W" and ai._enemy_valid() and ai.enemy.counts_as_voyager() and c.in_attack_range(ai.enemy) and marks_on(ai.enemy, MARK) < 3


func bot(ai, _hp_ratio: float) -> bool:
	if c.can_cast("E") and overtime_left <= 0.0 and bot_foes(ai, c.attack_range + c.radius).size() > 0:
		return c.cast("E", c.global_position)
	if c.can_cast("W"):
		for u in bot_foes(ai, c.abilities["W"].cast_range):
			if marks_on(u, MARK) >= 3:
				return c.cast("W", u.global_position)
	return false
