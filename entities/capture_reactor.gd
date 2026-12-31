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
## On The Spire it opens beside the team that is behind, and only that team
## gets the waves (ReactorRules.opens_by_trailing_team,
## waves_for_trailing_team_only).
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
## Which spot it stands on: a team's (`sites`), or -1 for its usual place.
var site := -1
## Where it goes for each team that falls behind, by team, and its usual place
## at -1 (the map fills it; ReactorRules.opens_by_trailing_team).
var sites := {}
## Captures per team this match.
var captures := [0, 0, 0]
## Per team: empowered minion waves still to spawn from a capture.
var waves_left := [0, 0, 0]
## True on an online client: never simulates, only shows apply_state().
var visual_only := false
## The opens_at the last opening_soon warning was for.
var _warned_for := -1.0

## Visuals (presentation only). The ring is an NpcCue marker while the
## objective is closed or held and a charge meter while it is open.
var _marker: MeshInstance3D = null
var _meter: MeshInstance3D = null
var _core_mat: StandardMaterial3D = null
var _core: MeshInstance3D = null
## Indicator lights (fin strips, floor conduits, halo pips) in the state color.
var _lights: Array[StandardMaterial3D] = []
var _motes: CPUParticles3D = null
var _label: Label3D = null
## The words step back while Voyagers fight at the objective: its ring and
## light already show who holds it.
var _label_fade := RingFade.new()
## Beacon look: the light beam that shines in the holder's color while it is held.
var _beam: MeshInstance3D = null
var _beam_mat: StandardMaterial3D = null
var _beam_motes: CPUParticles3D = null
## The state the visuals last showed ("" before the first refresh), so the
## open and capture moments play once on every machine that draws them.
var _shown_state := ""
## The colors and state the lights last showed (see _refresh_visuals).
var _shown_look: Array = []


func setup(r: ReactorRules) -> void:
	rules = r
	opens_at = r.open_seconds


func _ready() -> void:
	if Game.presentation:
		_build_visuals()
		_refresh_visuals()


## Presentation only: fades the words while Voyagers fight here.
func _process(delta: float) -> void:
	if _label != null:
		_label_fade.step(_label, rules.radius if rules != null else 6.0, delta)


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
				for u in Game.voyagers:
					if is_instance_valid(u) and u.team == last_captor:
						Game.award_gold(u, held * rules.gold_per_sec, false, "reactor")
			if rules.warning_seconds > 0.0 and _warned_for != opens_at and opens_at > Game.match_time \
					and opens_at - Game.match_time <= rules.warning_seconds:
				_warned_for = opens_at
				_pick_site()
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


## Moves to where it opens next (ReactorRules.opens_by_trailing_team).
func _pick_site() -> void:
	if rules.opens_by_trailing_team:
		_move_to(trailing_team())


## Stands on `to`'s spot (-1: its usual place). Rubble there makes way for it.
func _move_to(to: int) -> void:
	if to == site or not sites.has(to):
		return
	if Game.presentation and is_inside_tree():
		StructureDebris.show_near(get_tree(), global_position, true)
		StructureDebris.show_near(get_tree(), sites[to], false)
	site = to
	global_position = sites[to]
	if Game.map_info.has("pits"):
		Game.map_info["pits"]["reactor"] = global_position


## Towers `team` has lost, of the ones the map gave it.
static func towers_lost(team: int) -> int:
	var info: Dictionary = Game.map_info.get(team, {})
	var lost := 0
	# A destroyed tower is freed, and a freed one reads as null.
	for tower in ([info["outer"], info["inner"]] if info.has("inner") else []) + info.get("core_towers", []):
		if not is_instance_valid(tower) or not tower.alive:
			lost += 1
	return lost


## The team that has lost more towers than the other (two-team maps), or -1.
static func trailing_team() -> int:
	if Game.team_count != 2:
		return -1
	var gap := towers_lost(Game.TEAM_BLUE) - towers_lost(Game.TEAM_RED)
	return -1 if gap == 0 else (Game.TEAM_BLUE if gap > 0 else Game.TEAM_RED)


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
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.targetable and u.team == team \
				and Game.flat_dist(u.global_position, global_position) <= rules.radius + u.radius * 0.5:
			n += 1
	return n


## Teams (in Game.teams() order) with a living, targetable Voyager in the ring.
func teams_in_ring() -> Array:
	var out := []
	var r := rules.radius
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or not u.targetable:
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
	waves_left[t] = rules.waves if not rules.waves_for_trailing_team_only or trailing_team() == t else 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.team == t:
			Game.award_gold(u, rules.gold_each, false, "reactor")
			if u.stats != null:
				u.stats.objectives += 1
	if Game.pool != null:
		Game.pool.add(t, rules.pool_gold, "reactor")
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


## "at mid-lane", or "on Blue's side" from a team's spot (`at`, see `site`).
static func where_text(r: ReactorRules, at := -1) -> String:
	if Game.is_team(at):
		return "on %s's side" % Game.team_name(at)
	return r.where if r != null else "at the center"


## Feed line shortly before it opens.
static func soon_notice(r: ReactorRules, at := -1) -> String:
	return KillFeed.title_case("The %s comes online %s in %d s: group up" % [r.display_name, where_text(r, at), int(r.warning_seconds)])


## Feed line when it opens.
static func open_notice(r: ReactorRules = null, at := -1) -> String:
	var name := r.display_name if r != null else "Reactor"
	var where := where_text(r, at)
	return KillFeed.title_case("The %s is online %s: hold its ring alone to capture it" % [name, where])


## Feed line when `t` captures it.
## Kept short so it fits on one line of the kill feed. `waves`: it also got the
## stronger waves (said only where not every captor does).
static func capture_notice(t: int, r: ReactorRules, waves := false) -> String:
	var extra := ", stronger waves" if waves and r.waves_for_trailing_team_only else ""
	return KillFeed.title_case("%s captured the %s (+%d gold" + extra + ")") % [Game.team_name(t), r.display_name, r.gold_each]


static func _clock(t: float) -> String:
	var s := int(t)
	return "%d:%02d" % [s / 60, s % 60]


# ------------------------------------------------------------ online sync

## What a client needs to draw it (sent in the player's private state).
func state_dict() -> Dictionary:
	return {"s": state, "c": [snappedf(charge[0], 0.1), snappedf(charge[1], 0.1), snappedf(charge[2], 0.1)],
		"p": present.duplicate(), "at": opens_at, "last": last_captor, "site": site}


func apply_state(d: Dictionary) -> void:
	var was := state
	_move_to(int(d.get("site", site)))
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

## Lit Hull look: the sculpted Reactor or Spire Beacon on its deck
## (visuals/reactor_model.gd), its small lights in the state color, and the
## ring as an NpcCue marker (closed or held) or a charge meter (open).
func _build_visuals() -> void:
	var r := rules.radius if rules != null else 6.0
	var beacon := rules != null and rules.look == "beacon"
	var model := ReactorModel.build("spire_beacon" if beacon else "delta_reactor", r)
	add_child(model)
	_core = model.get_node("Core")
	_core_mat = _core.material_override
	_lights = ReactorModel.lights(model)
	_marker = NpcCue.marker(self, r, Color(DarkRelay.NEBULA, 0.6), 10, 0.07, 0.1)
	_meter = NpcCue.meter(self, r - 0.05, Color(DarkRelay.NEBULA, 0.85), 0.08)
	if beacon:
		_build_beam()
	else:
		_motes = PropLook.motes(self, DarkRelay.NEBULA, {"pos": Vector3(0, 0.8, 0), "ring": [0.4, 0.8], "amount": 12, "speed": 0.6, "life": 2.4, "size": 0.1})
	_label = Label3D.new()
	_label.font_size = 42
	_label.outline_size = 8
	_label.pixel_size = 0.01
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.position.y = 6.4 if beacon else 4.2
	add_child(_label)
	_label_fade.faint = 0.6


## The Beacon's motes and the light beam that climbs from its crystal in the
## holder's color while it is held.
func _build_beam() -> void:
	_motes = PropLook.motes(self, DarkRelay.NEBULA, {"pos": Vector3(0, 5.2, 0), "sphere": 0.5, "amount": 10, "speed": 0.4, "life": 1.6, "size": 0.08})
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
	# Motes riding up the held beam.
	_beam_motes = PropLook.motes(_beam, DarkRelay.NEBULA, {"pos": Vector3(0, -11.0, 0), "sphere": 0.3, "amount": 14, "speed": 4.0, "life": 2.2, "size": 0.12, "spread": 4.0})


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
	var held := state == "reforming" and Game.is_team(last_captor)
	var open := state == "ready"
	# Held: the holder's light; it charges back up in their color.
	if held:
		col = Game.team_color(last_captor)
	var f := 0.0
	if open and lead >= 0 and rules != null:
		f = charge[lead] / rules.capture_seconds
	NpcCue.set_meter(_meter, f, Color(col, 0.9))
	# Colors only change with the state or the leading team: skip the
	# material and particle ramp updates (new Gradients) on other ticks.
	var look_key := [col, state, open and lead >= 0]
	if look_key != _shown_look:
		_shown_look = look_key
		_marker.visible = not open
		_meter.visible = open
		NpcCue.set_marker_color(_marker, Color(col, 0.55 if held else 0.35))
		for m in _lights:
			m.albedo_color = col
			m.emission = col
			m.emission_energy_multiplier = PropLook.LIGHT_ENERGY if open or held else PropLook.DIM_ENERGY
		_core_mat.albedo_color = col
		_core_mat.emission = col
		_core_mat.emission_energy_multiplier = ArtDirection.CORE_ENERGY if open else (1.2 if held else 0.5)
		PropLook.set_motes_color(_motes, col)
		if _motes != null:
			_motes.speed_scale = 2.0 if open and lead >= 0 else (1.0 if open or held else 0.4)
		_label.modulate = col.lightened(0.3)
		# Beacon: the holder's light beam while it is held.
		if _beam != null:
			_beam.visible = held
			if held:
				_beam_mat.albedo_color = Color(col, 0.35)
				PropLook.set_motes_color(_beam_motes, col.lightened(0.3))
	# The open and capture moments (sound alone before; every machine that
	# draws the objective sees them as its state changes).
	if _shown_state != "" and _shown_state != state:
		if open:
			_play_open()
		elif state == "reforming" and _shown_state == "ready" and Game.is_team(last_captor):
			_play_captured(last_captor)
	_shown_state = state


## Coming online: a violet shock ring rolls out to the rim, a column of light
## climbs off the core, motes lift from the whole ring and the core flares.
func _play_open() -> void:
	if not AbilityFx.enabled() or not is_inside_tree():
		return
	var r := rules.radius if rules != null else 6.0
	var col := DarkRelay.NEBULA.lightened(0.25)
	var root := AbilityFx.spawn_root(global_position, 2.4)
	if root == null:
		return
	var core_y := _core.position.y if _core != null else 1.8
	AbilityFx.shock_ring(root, Vector3.ZERO, col, r, 0.8, 0.12)
	AbilityFx.shock_ring(root, Vector3.ZERO, DarkRelay.SIGNAL, r * 0.55, 0.5, 0.08)
	AbilityFx.pillar(root, Vector3.ZERO, col, 14.0, 0.55, 0.9)
	AbilityFx.flash(root, Vector3(0, core_y, 0), col, AbilityFx.MAX_FLASH, 0.35)
	NpcFx._emit(root, {"pos": Vector3(0, 0.1, 0), "col": col, "amount": 36, "once": true, "life": 1.4,
		"ring": [r * 0.85, r], "dir": Vector3.UP, "spread": 8.0, "speed": 3.5, "size": 0.14, "damping": 1.5, "tex": "spark"})
	_punch_core()


## Captured: motes pulled in to the core, then a burst in the captor's color,
## a tall column of their light, a shock ring out past the rim and sparks.
func _play_captured(team: int) -> void:
	if not AbilityFx.enabled() or not is_inside_tree():
		return
	var r := rules.radius if rules != null else 6.0
	var col := Game.team_color(team)
	var root := AbilityFx.spawn_root(global_position, 2.6)
	if root == null:
		return
	var core_y := _core.position.y if _core != null else 1.8
	AbilityFx.collapse_ring(root, Vector3.ZERO, col, r, 0.35, 0.1)
	AbilityFx.shock_ring(root, Vector3.ZERO, col, r * 1.35, 0.9, 0.14)
	AbilityFx.pillar(root, Vector3.ZERO, col, 18.0, 0.6, 1.1)
	AbilityFx.nova(root, Vector3(0, core_y, 0), col, 2.2, 0.5)
	AbilityFx.flash(root, Vector3(0, core_y, 0), col.lightened(0.4), AbilityFx.MAX_FLASH, 0.4)
	NpcFx._emit(root, {"pos": Vector3(0, core_y, 0), "col": col.lightened(0.3), "amount": 40, "once": true, "life": 1.0,
		"sphere": 0.4, "spread": 180.0, "speed": 7.0, "size": 0.12, "damping": 3.0, "tex": "spark"})
	NpcFx._emit(root, {"pos": Vector3(0, 0.1, 0), "col": col, "amount": 30, "once": true, "life": 0.6,
		"ring": [r * 0.9, r], "radial": -r * 3.0, "speed": 0.0, "size": 0.12, "tex": "spark"})
	_punch_core()


## The core swells and settles (open and capture).
func _punch_core() -> void:
	if _core == null:
		return
	var base := _core.scale
	var tw := _core.create_tween()
	tw.tween_property(_core, "scale", base * 1.45, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(_core, "scale", base, 0.5).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_BACK)
