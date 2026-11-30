class_name CaptureReactor
extends Node3D
## The capture reactor at the center of The Delta (numbers in
## data/reactor_rules.tres). It is "closed" until ReactorRules.open_seconds,
## then "ready": a team with living Voyagers in the ring and no enemy there
## charges it; two or more teams in the ring contest it and every charge
## freezes; a team that isn't charging loses charge slowly. The first team to
## fill it captures it ("reforming" for reform_seconds, then "ready" again):
## every Voyager on that team gets gold, its pool gets gold and its next few
## minion waves come out stronger.
##
## TeamSystems ticks it in the simulation (offline and on the server). On an
## online client it is visual only: apply_state() takes the server's
## state_dict() from the player's private state.

## `team` captured the reactor (rewards already paid).
signal captured(team)
## The reactor opened (first time or after reforming).
signal opened()

var rules: ReactorRules
var state := "closed"
## Charge per team, 0 to rules.capture_seconds.
var charge := [0.0, 0.0, 0.0]
## Teams with living Voyagers in the ring at the last tick.
var present: Array = []
## Match time the reactor opens next (closed or reforming).
var opens_at := 0.0
## Last team to capture it (-1 before the first capture).
var last_captor := -1
## Captures per team this match.
var captures := [0, 0, 0]
## Per team: empowered minion waves still to spawn from a capture.
var waves_left := [0, 0, 0]
## True on an online client: never simulates, only shows apply_state().
var visual_only := false

var _ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _core_mat: StandardMaterial3D = null
var _core: MeshInstance3D = null
var _fill: MeshInstance3D = null
var _fill_mat: StandardMaterial3D = null
var _label: Label3D = null


func setup(r: ReactorRules) -> void:
	rules = r
	opens_at = r.open_seconds


func _ready() -> void:
	if Game.presentation:
		_build_visuals()
		_refresh_visuals()


# ------------------------------------------------------------ simulation

## One simulation step (TeamSystems._process).
func tick(delta: float) -> void:
	if visual_only or rules == null:
		return
	match state:
		"closed", "reforming":
			if Game.match_time >= opens_at:
				state = "ready"
				charge = [0.0, 0.0, 0.0]
				Game.emit_fx("reactor_open", null, global_position)
				opened.emit()
		"ready":
			_tick_capture(delta)
	if Game.presentation:
		_refresh_visuals()


func _tick_capture(delta: float) -> void:
	present = teams_in_ring()
	var charging := -1
	if present.size() == 1:
		charging = present[0]
	for t in Game.teams():
		if t == charging:
			charge[t] = minf(rules.capture_seconds, charge[t] + delta)
		elif present.size() < 2:
			# Nobody here, or another team charging alone: this team's charge leaks.
			charge[t] = maxf(0.0, charge[t] - rules.decay_per_second * delta)
	if charging >= 0 and charge[charging] >= rules.capture_seconds:
		_capture(charging)


## Teams (in Game.teams() order) with a living, targetable Voyager in the ring.
func teams_in_ring() -> Array:
	var out := []
	var r := rules.radius
	for u in Game.units:
		if not is_instance_valid(u) or not u.is_champion or not u.alive or not u.targetable:
			continue
		if not Game.is_team(u.team) or out.has(u.team) or Game.is_eliminated(u.team):
			continue
		if Game.flat_dist(u.global_position, global_position) <= r + u.radius * 0.5:
			out.append(u.team)
	out.sort()
	return out


func _capture(t: int) -> void:
	state = "reforming"
	opens_at = Game.match_time + rules.reform_seconds
	last_captor = t
	captures[t] += 1
	charge = [0.0, 0.0, 0.0]
	waves_left[t] = rules.waves
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == t:
			Game.award_gold(u, rules.gold_each, false)
			if u.stats != null:
				u.stats.objectives += 1
	if Game.pool != null:
		Game.pool.add(t, rules.pool_gold)
	Game.emit_fx("reactor_captured", null, global_position, {"team": t})
	captured.emit(t)


## Fills `mults` for `team`'s next wave if a capture still empowers it
## (main.gd asks through TeamSystems.take_reinforced_wave).
func take_wave(team: int, mults: Dictionary) -> bool:
	if not Game.is_team(team) or waves_left[team] <= 0:
		return false
	waves_left[team] -= 1
	mults["hp"] = rules.minion_hp_mult
	mults["damage"] = rules.minion_damage_mult
	return true


## Seconds until it opens (0 while ready).
func opens_in() -> float:
	return 0.0 if state == "ready" else maxf(0.0, opens_at - Game.match_time)


## The team charging it alone right now, or -1.
func charging_team() -> int:
	return present[0] if state == "ready" and present.size() == 1 else -1


## One or two lines for the label over the reactor and the HUD.
func status_text() -> String:
	var name := rules.display_name if rules != null else "Reactor"
	match state:
		"closed":
			return "%s\nopens at %s" % [name, _clock(opens_at)]
		"reforming":
			return "%s\nrecharges in %d s" % [name, ceili(opens_in())]
	if present.size() >= 2:
		return "%s contested" % name
	var lead := -1
	for t in Game.teams():
		if charge[t] > 0.0 and (lead < 0 or charge[t] > charge[lead]):
			lead = t
	if lead >= 0:
		return "%s %s %d%%" % [name, Game.team_name(lead).to_lower(), floori(100.0 * charge[lead] / rules.capture_seconds)]
	return "%s ready\nstand in the ring to capture" % name


## Feed line when it opens.
static func open_notice() -> String:
	return "The Reactor is online at the center: hold its ring alone to capture it"


## Feed line when `t` captures it.
static func capture_notice(t: int, r: ReactorRules) -> String:
	return "%s captured the Reactor: +%d gold each and %d empowered waves" % [Game.team_name(t), r.gold_each, r.waves]


static func _clock(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


# ------------------------------------------------------------ online sync

## What a client needs to draw it (sent in the player's private state).
func state_dict() -> Dictionary:
	return {"s": state, "c": [snappedf(charge[0], 0.1), snappedf(charge[1], 0.1), snappedf(charge[2], 0.1)],
		"p": present.duplicate(), "at": opens_at, "last": last_captor}


func apply_state(d: Dictionary) -> void:
	state = d.get("s", state)
	var c: Array = d.get("c", charge)
	for i in mini(3, c.size()):
		charge[i] = float(c[i])
	present = d.get("p", [])
	opens_at = d.get("at", opens_at)
	last_captor = d.get("last", last_captor)
	if Game.presentation:
		_refresh_visuals()


# ------------------------------------------------------------ visuals

func _build_visuals() -> void:
	var r := rules.radius if rules != null else 6.0
	# Floor plate.
	var pad := MeshInstance3D.new()
	var hex := CylinderMesh.new()
	hex.radial_segments = 6
	hex.top_radius = r
	hex.bottom_radius = r
	hex.height = 0.04
	pad.mesh = hex
	pad.position.y = 0.02
	pad.material_override = Unit.make_ground_mat(Color(DarkRelay.HULL_EDGE, 0.85))
	add_child(pad)
	# Capture ring: neutral violet, turns the charging team's color.
	_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = r - 0.14
	ring.outer_radius = r + 0.06
	_ring.mesh = ring
	_ring.position.y = 0.06
	_ring.scale.y = 0.3
	_ring_mat = DarkRelay.glow_mat(DarkRelay.NEBULA, 2.4)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	# Charge disc: grows from the middle as the leading team charges.
	_fill = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = r - 0.2
	disc.bottom_radius = r - 0.2
	disc.height = 0.02
	_fill.mesh = disc
	_fill.position.y = 0.05
	_fill_mat = StandardMaterial3D.new()
	_fill_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill.material_override = _fill_mat
	_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fill)
	# The reactor: a hull column on a plinth with a glowing core and three fins.
	var plinth := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.radial_segments = 6
	pm.top_radius = 1.1
	pm.bottom_radius = 1.5
	pm.height = 0.6
	plinth.mesh = pm
	plinth.position.y = 0.3
	plinth.material_override = DarkRelay.add_rim(DarkRelay.hull_mat(DarkRelay.HULL), DarkRelay.NEBULA, 0.04, 1.6)
	add_child(plinth)
	for i in 3:
		var fin := MeshInstance3D.new()
		var fb := BoxMesh.new()
		fb.size = Vector3(0.25, 2.4, 0.9)
		fin.mesh = fb
		var a := TAU * i / 3.0
		fin.position = Vector3(cos(a) * 0.95, 1.6, sin(a) * 0.95)
		fin.rotation.y = -a
		fin.material_override = DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
		add_child(fin)
	_core = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.6
	sm.height = 1.5
	_core.mesh = sm
	_core.position.y = 1.8
	_core_mat = DarkRelay.glow_mat(DarkRelay.NEBULA, 3.0)
	_core.material_override = _core_mat
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	_label = Label3D.new()
	_label.font_size = 64
	_label.outline_size = 10
	_label.pixel_size = 0.01
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position.y = 4.2
	add_child(_label)


func _refresh_visuals() -> void:
	if _label == null:
		return
	_label.text = status_text()
	var col := DarkRelay.NEBULA
	var lead := -1
	for t in Game.teams():
		if charge[t] > 0.0 and (lead < 0 or charge[t] > charge[lead]):
			lead = t
	if state == "ready" and present.size() >= 2:
		col = DarkRelay.SIGNAL
	elif state == "ready" and lead >= 0:
		col = Game.team_color(lead)
	var dim := state != "ready"
	_ring_mat.albedo_color = col.darkened(0.5 if dim else 0.0)
	_ring_mat.emission = col
	_ring_mat.emission_energy_multiplier = 0.6 if dim else 2.4
	_core_mat.albedo_color = col
	_core_mat.emission = col
	_core_mat.emission_energy_multiplier = 0.8 if dim else 3.0
	_label.modulate = col.lightened(0.3)
	var f := 0.0
	if state == "ready" and lead >= 0 and rules != null:
		f = charge[lead] / rules.capture_seconds
	_fill.visible = f > 0.01
	_fill.scale = Vector3(maxf(f, 0.01), 1.0, maxf(f, 0.01))
	_fill_mat.albedo_color = Color(col, 0.28)
