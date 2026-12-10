class_name Jammer
extends Node3D

static var RULES: JammerRules = preload("res://data/jammer_rules.tres")
const FOOTPRINT := JammerModel.BODY_RADIUS
var team := 0
var active := false
var progress := 0.0
var capturing := -1
var contested := false
var captured := false
var capture_time := -1.0
## True when the enemy team received its unlock, by capture or the fallback timer.
var enemy_unlocked := false

var _model: JammerModel
var _was_active := false
var _was_contested := false
var _last_progress := 0.0
var _tick_sound_at := 0.0

func _ready() -> void:
	_model = JammerModel.build(Game.team_color(team), RULES.ring_radius)
	add_child(_model)
	Game.jammers.append(self)
	Game.invalidate_walk_obstacles()
	update_visual()

func _exit_tree() -> void:
	Game.jammers.erase(self)
	Game.invalidate_walk_obstacles()

func update_visual() -> void:
	visible = active or enemy_unlocked or captured or Game.viewer_team() in [-1, team]
	if _model == null:
		return
	_model.set_state(active, progress, Game.team_color(1 - team), contested)
	if captured and not _model.is_captured():
		_model.play_captured()
		Audio.play_ui("jammer/jammer_captured")
	if active and not _was_active and team == 0:
		Audio.play_ui("jammer/jammer_online")
	if active and Audio.enabled and not $Hum.playing:
		$Hum.play()
	if (not active or not Audio.enabled) and $Hum.playing:
		$Hum.stop()
	if contested and not _was_contested:
		Audio.play_at("jammer/jammer_contested", global_position)
	if progress > _last_progress and active and Game.match_time >= _tick_sound_at:
		Audio.play_at("jammer/jammer_capture", global_position)
		_tick_sound_at = Game.match_time + 1.0
	_last_progress = progress
	_was_active = active
	_was_contested = contested

func tick(delta: float) -> bool:
	if not active or captured or enemy_unlocked:
		return false
	var attackers := 0
	var defenders := 0
	for u in Game.units:
		if not is_instance_valid(u) or not u.is_champion or not u.alive or not u.targetable:
			continue
		if Vector2(u.position.x - position.x, u.position.z - position.z).length_squared() > RULES.ring_radius ** 2:
			continue
		if u.team == team:
			defenders += 1
		elif u.team == 1 - team:
			attackers += 1
	contested = defenders > 0 and attackers > 0
	capturing = 1 - team if attackers > 0 else -1
	if defenders > 0:
		return false
	if attackers == 0:
		progress = maxf(0.0, progress - delta * RULES.decay_per_second)
	else:
		progress = minf(1.0, progress + delta / RULES.capture_seconds[mini(attackers, 3) - 1])
	if is_equal_approx(progress, 1.0):
		progress = 1.0
		captured = true
		active = false
		capturing = -1
		capture_time = Game.match_time
		return true
	return false

func snapshot() -> Dictionary:
	return {"team": team, "pos": position, "active": active, "progress": progress,
		"capturing": capturing, "contested": contested, "captured": captured, "unlocked": enemy_unlocked}

func apply_snapshot(row: Dictionary) -> void:
	var was_solid := active or captured or enemy_unlocked
	active = row.active
	progress = row.progress
	capturing = row.capturing
	contested = row.contested
	captured = row.captured
	enemy_unlocked = row.unlocked
	if was_solid != (active or captured or enemy_unlocked):
		Game.invalidate_walk_obstacles()
	update_visual()
