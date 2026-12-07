class_name CaptureReactor
extends Node3D
## A capture objective: The Delta's Reactor at its center (numbers in
## data/reactor_rules.tres) and The Spire's Beacon at mid-lane
## (data/spire_beacon.tres, look "beacon"). It is "closed" until ReactorRules.open_seconds,
## then "ready": a team with living Voyagers in the ring and no enemy there
## charges it; two or more teams in the ring contest it and every charge
## freezes; a team that isn't charging loses charge slowly. The first team to
## fill it captures it ("reforming" for reform_seconds, then "ready" again):
## every Voyager on that team gets gold, its pool gets gold and its next few
## minion waves come out stronger.
##
## While a captor holds it, enemy units near it are revealed
## (ReactorRules.reveal_radius; The Spire's Beacon).
##
## TeamSystems ticks it in the simulation (offline and on the server; on The
## Spire, which has no team systems, Main does). On an online client it is
## visual only: apply_state() takes the server's state_dict() from the
## player's private state, and plays the open and capture sounds when the
## state changes.

## `team` captured the reactor (rewards already paid).
signal captured(team)
## The reactor opened (first time or after reforming).
signal opened()
## It opens in ReactorRules.warning_seconds (see soon_notice()).
signal opening_soon()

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
## The opens_at the last opening_soon warning was for.
var _warned_for := -1.0

var _ring: MeshInstance3D = null
var _ring_mat: StandardMaterial3D = null
var _core_mat: StandardMaterial3D = null
var _core: MeshInstance3D = null
var _fill: MeshInstance3D = null
var _fill_mat: StandardMaterial3D = null
var _label: Label3D = null
## Beacon look: the halo rings that spin round the mast, and the light beam
## that shines in the holder's color while it is held.
var _halos: Array[MeshInstance3D] = []
var _beam: MeshInstance3D = null
var _beam_mat: StandardMaterial3D = null
var _spin := 0.0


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
			if state == "reforming" and rules.gold_per_sec > 0.0 and Game.is_team(last_captor) and not Game.is_eliminated(last_captor):
				# Only the portion of this simulation step before the Reactor opens.
				var held := clampf(opens_at - (Game.match_time - delta), 0.0, delta)
				for u in Game.units:
					if is_instance_valid(u) and u.is_champion and u.team == last_captor:
						Game.award_gold(u, held * rules.gold_per_sec, false)
			if rules.warning_seconds > 0.0 and _warned_for != opens_at and opens_at > Game.match_time \
					and opens_at - Game.match_time <= rules.warning_seconds:
				_warned_for = opens_at
				opening_soon.emit()
			if Game.match_time >= opens_at:
				state = "ready"
				charge = [0.0, 0.0, 0.0]
				Game.emit_fx("reactor_open", null, global_position, {"sound": rules.open_sound})
				opened.emit()
		"ready":
			_tick_capture(delta)
	if state == "reforming":
		_reveal_near()
	if Game.presentation:
		_refresh_visuals()


func _tick_capture(delta: float) -> void:
	present = teams_in_ring()
	var charging := -1
	if present.size() == 1:
		charging = present[0]
	for t in Game.teams():
		if t == charging:
			charge[t] = minf(rules.capture_seconds, charge[t] + delta * charge_rate(voyagers_in_ring(t)))
		elif present.size() < 2:
			# Nobody here, or another team charging alone: this team's charge leaks.
			charge[t] = maxf(0.0, charge[t] - rules.decay_per_second * delta)
	if charging >= 0 and charge[charging] >= rules.capture_seconds:
		_capture(charging)


## Held (reforming after a capture): enemies of the captor within
## reveal_radius stay revealed to the holder (Unit.reveal_to).
func _reveal_near() -> void:
	if rules.reveal_radius <= 0.0 or not Game.is_team(last_captor):
		return
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.team != last_captor and not u.is_structure \
				and Game.flat_dist(u.global_position, global_position) <= rules.reveal_radius:
			u.reveal_to(last_captor, 0.6)


## How fast a team with `n` Voyagers alone in the ring charges it (1 for one
## Voyager; ReactorRules.charge_per_extra_voyager more for each extra one).
func charge_rate(n: int) -> float:
	return 1.0 + rules.charge_per_extra_voyager * maxi(0, n - 1)


## Living, targetable Voyagers of `team` in the ring.
func voyagers_in_ring(team: int) -> int:
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.alive and u.targetable and u.team == team \
				and Game.flat_dist(u.global_position, global_position) <= rules.radius + u.radius * 0.5:
			n += 1
	return n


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
	Game.emit_fx("reactor_captured", null, global_position, {"team": t, "sound": rules.captured_sound})
	captured.emit(t)


## True while `team` holds it (captured it and it hasn't reopened yet).
func holds(team: int) -> bool:
	return state == "reforming" and last_captor == team and Game.is_team(team) and not Game.is_eliminated(team)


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


## Feed line shortly before it opens.
static func soon_notice(r: ReactorRules) -> String:
	return "The %s comes online %s in %d s: group up" % [r.display_name, r.where, int(r.warning_seconds)]


## Feed line when it opens.
static func open_notice(r: ReactorRules = null) -> String:
	var name := r.display_name if r != null else "Reactor"
	var where := r.where if r != null else "at the center"
	return "The %s is online %s: hold its ring alone to capture it" % [name, where]


## Feed line when `t` captures it.
static func capture_notice(t: int, r: ReactorRules) -> String:
	var text := "%s captured the %s: +%d gold each and %d empowered waves" % [Game.team_name(t), r.display_name, r.gold_each, r.waves]
	if r.gold_per_sec > 0.0:
		text += ", +%s gold/s each until reform" % str(r.gold_per_sec).trim_suffix(".0")
	if r.structure_damage_bonus > 0.0:
		text += ", +%d%% structure damage until it reopens" % roundi(r.structure_damage_bonus * 100.0)
	if r.reveal_radius > 0.0:
		text += ", and it reveals enemies near it"
	return text


static func _clock(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


# ------------------------------------------------------------ online sync

## What a client needs to draw it (sent in the player's private state).
func state_dict() -> Dictionary:
	return {"s": state, "c": [snappedf(charge[0], 0.1), snappedf(charge[1], 0.1), snappedf(charge[2], 0.1)],
		"p": present.duplicate(), "at": opens_at, "last": last_captor}


func apply_state(d: Dictionary) -> void:
	var was := state
	state = d.get("s", state)
	# The server's open and capture sounds don't travel; play them here.
	if visual_only and rules != null and state != was:
		if state == "ready":
			Game.emit_fx("reactor_open", null, global_position, {"sound": rules.open_sound})
		elif state == "reforming" and was == "ready":
			Game.emit_fx("reactor_captured", null, global_position, {"team": int(d.get("last", -1)), "sound": rules.captured_sound})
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
	if rules != null and rules.look == "beacon":
		_build_beacon()
	else:
		_build_column()
	_label = Label3D.new()
	_label.font_size = 64
	_label.outline_size = 10
	_label.pixel_size = 0.01
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position.y = 6.4 if rules != null and rules.look == "beacon" else 4.2
	add_child(_label)


## The Delta's Reactor: a hull column on a plinth with a glowing core and
## three fins.
func _build_column() -> void:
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


## The Spire Beacon: a slim tapered mast on a stepped octagonal base, a
## glowing crystal at its tip, two halo rings that spin round it (faster while
## a team charges), and a light beam into the sky in the holder's color while
## it is held. Slim so it never hides the lane fight around it.
func _build_beacon() -> void:
	for i in 2:
		var step := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.radial_segments = 8
		sm.top_radius = 1.25 - i * 0.45
		sm.bottom_radius = 1.4 - i * 0.45
		sm.height = 0.3
		step.mesh = sm
		step.position.y = 0.15 + i * 0.3
		step.material_override = DarkRelay.add_rim(DarkRelay.hull_mat(DarkRelay.HULL), DarkRelay.NEBULA, 0.03, 1.4)
		add_child(step)
	var mast := MeshInstance3D.new()
	var mm := CylinderMesh.new()
	mm.radial_segments = 8
	mm.top_radius = 0.1
	mm.bottom_radius = 0.32
	mm.height = 4.6
	mast.mesh = mm
	mast.position.y = 0.6 + 2.3
	mast.material_override = DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
	add_child(mast)
	_core = MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(0.7, 0.9, 0.7)
	_core.mesh = pm
	_core.position.y = 5.55
	_core.rotation.z = PI
	var tip := MeshInstance3D.new()
	tip.mesh = pm
	tip.position.y = 0.9
	tip.rotation.z = PI
	_core.add_child(tip)
	_core_mat = DarkRelay.glow_mat(DarkRelay.NEBULA, 3.0)
	_core.material_override = _core_mat
	tip.material_override = _core_mat
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	for i in 2:
		var halo := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.75 + i * 0.3
		tm.outer_radius = 0.85 + i * 0.3
		halo.mesh = tm
		halo.position.y = 2.6 + i * 1.3
		halo.rotation.x = 0.35 if i == 0 else -0.35
		halo.material_override = _ring_mat
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(halo)
		_halos.append(halo)
	_beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.5
	bm.bottom_radius = 0.22
	bm.height = 24.0
	bm.cap_top = false
	bm.cap_bottom = false
	_beam.mesh = bm
	_beam.position.y = 6.0 + 12.0
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.visible = false
	add_child(_beam)


## Beacon look: spins the halo rings (visual only).
func _process(delta: float) -> void:
	if _halos.is_empty():
		return
	var fast := state == "ready" and present.size() == 1
	_spin += delta * (2.4 if fast else (0.8 if state == "ready" else 0.25))
	for i in _halos.size():
		_halos[i].rotation.y = _spin * (1.0 if i == 0 else -1.3)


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
	# Beacon: the holder's light beam while it is held, and its crystal glows
	# in the holder's color instead of going dim.
	if _beam != null:
		var held := state == "reforming" and Game.is_team(last_captor)
		_beam.visible = held
		if held:
			var tc := Game.team_color(last_captor)
			_beam_mat.albedo_color = Color(tc, 0.35)
			_core_mat.albedo_color = tc
			_core_mat.emission = tc
			_core_mat.emission_energy_multiplier = 2.2
