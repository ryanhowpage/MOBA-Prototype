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
## Beacon look: the gimbal rings that spin round the mast, and the light beam
## that shines in the holder's color while it is held.
var _halos: Array[Node3D] = []
var _beam: MeshInstance3D = null
var _beam_mat: StandardMaterial3D = null
var _beam_motes: CPUParticles3D = null
var _spin := 0.0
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
	return KillFeed.title_case("The %s comes online %s in %d s: group up" % [r.display_name, r.where, int(r.warning_seconds)])


## Feed line when it opens.
static func open_notice(r: ReactorRules = null) -> String:
	var name := r.display_name if r != null else "Reactor"
	var where := r.where if r != null else "at the center"
	return KillFeed.title_case("The %s is online %s: hold its ring alone to capture it" % [name, where])


## Feed line when `t` captures it.
## Kept short so it fits on one line of the kill feed.
static func capture_notice(t: int, r: ReactorRules) -> String:
	return KillFeed.title_case("%s captured the %s (+%d gold)") % [Game.team_name(t), r.display_name, r.gold_each]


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

## Lit Hull look (visuals/prop_look.gd): a painted landing pad with an ink
## border, the ring as an NpcCue marker (closed or held) or a charge meter
## (open), and the Reactor column or Spire Beacon mast in weathered relay
## alloy with small state-colored lights.
func _build_visuals() -> void:
	var r := rules.radius if rules != null else 6.0
	var look: Array = PropLook.OBJECTIVE
	# Floor pad: deck plating a step lighter than the jungle floor, with a
	# trim border so the capture area reads as a built platform.
	var pad := PropLook.part(self, PropLook.cyl(r, r, 0.05, 6), PropLook.body(MapLook.DECK.lightened(0.12), 0.02), Vector3(0, 0.025, 0))
	pad.name = "Pad"
	pad.set_meta("sharp", true)
	# Border: a wider plate just under the pad, so only its rim shows.
	var border := PropLook.part(self, PropLook.cyl(r + 0.18, r + 0.24, 0.07, 6), PropLook.trim(look[1], 0.02), Vector3(0, 0.0, 0))
	border.set_meta("sharp", true)
	_marker = NpcCue.marker(self, r, Color(DarkRelay.NEBULA, 0.6), 10, 0.07, 0.1)
	_meter = NpcCue.meter(self, r - 0.05, Color(DarkRelay.NEBULA, 0.85), 0.08)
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


## The Delta's Reactor: three painted fins round a glowing core on a hex
## plinth, a cap frame over them, light strips on the fins' inner edges and
## three floor conduits running out to the ring, all in the state color.
func _build_column() -> void:
	var look: Array = PropLook.OBJECTIVE
	var paint := PropLook.body(look[0], look[3])
	var trim := PropLook.trim(look[1], look[3])
	var plinth := PropLook.part(self, PropLook.cyl(1.1, 1.5, 0.6, 6), trim, Vector3(0, 0.3, 0))
	plinth.set_meta("sharp", true)
	PropLook.part(self, PropLook.cyl(0.9, 1.05, 0.14, 6), paint, Vector3(0, 0.67, 0)).set_meta("sharp", true)
	var r := rules.radius if rules != null else 6.0
	for i in 3:
		var a := TAU * i / 3.0
		var out := Vector3(cos(a), 0, sin(a))
		var fin := Node3D.new()
		fin.position = out * 0.95 + Vector3(0, 1.65, 0)
		fin.rotation.y = -a
		add_child(fin)
		PropLook.part(fin, PropLook.box(Vector3(0.28, 2.3, 0.9)), paint)
		PropLook.part(fin, PropLook.box(Vector3(0.34, 0.16, 1.0)), trim, Vector3(0, 1.1, 0))
		PropLook.part(fin, PropLook.box(Vector3(0.34, 0.16, 1.0)), trim, Vector3(0, -1.1, 0))
		var strip := PropLook.light(DarkRelay.NEBULA)
		_lights.append(strip)
		PropLook.part(fin, PropLook.box(Vector3(0.06, 1.7, 0.08)), strip, Vector3(-0.15, 0, 0), Vector3.ZERO, false)
		# A floor conduit from the plinth out to the ring.
		var len := r - 1.9
		var conduit := PropLook.part(self, PropLook.box(Vector3(len, 0.04, 0.16)), strip, out * (1.55 + len * 0.5) + Vector3(0, 0.06, 0), Vector3(0, -rad_to_deg(a), 0), false)
		conduit.set_meta("sharp", true)
		PropLook.part(self, PropLook.box(Vector3(len + 0.2, 0.05, 0.36)), trim, out * (1.55 + len * 0.5) + Vector3(0, 0.04, 0), Vector3(0, -rad_to_deg(a), 0))
	# Cap frame tying the fins together over the core.
	PropLook.part(self, PropLook.cyl(0.75, 1.15, 0.22, 6), trim, Vector3(0, 2.95, 0)).set_meta("sharp", true)
	_core = PropLook.part(self, PropLook.ball(0.55), null, Vector3(0, 1.8, 0), Vector3.ZERO, false)
	_core.scale = Vector3(1.0, 1.3, 1.0)
	_core_mat = PropLook.light(DarkRelay.NEBULA, ArtDirection.CORE_ENERGY)
	_core.material_override = _core_mat
	_motes = PropLook.motes(self, DarkRelay.NEBULA, {"pos": Vector3(0, 0.8, 0), "ring": [0.4, 0.8], "amount": 12, "speed": 0.6, "life": 2.4, "size": 0.1})
	PropLook.soften(self, look[2])


## The Spire Beacon: a slim tapered mast on a stepped octagonal base, a
## glowing crystal at its tip, two painted gimbal rings with lit pips that
## spin round it (faster while a team charges), and a light beam into the sky
## in the holder's color while it is held. Slim so it never hides the lane
## fight around it.
func _build_beacon() -> void:
	var look: Array = PropLook.OBJECTIVE
	var paint := PropLook.body(look[0], look[3])
	var trim := PropLook.trim(look[1], look[3])
	for i in 2:
		var step := PropLook.part(self, PropLook.cyl(1.25 - i * 0.45, 1.4 - i * 0.45, 0.3, 8), trim if i == 0 else paint, Vector3(0, 0.15 + i * 0.3, 0))
		step.set_meta("sharp", true)
	var mast := PropLook.part(self, PropLook.cyl(0.1, 0.32, 4.6, 8), paint, Vector3(0, 0.6 + 2.3, 0))
	mast.set_meta("sharp", true)
	# Collar under the crystal and a light strip running up the mast.
	PropLook.part(self, PropLook.cyl(0.32, 0.2, 0.3, 8), trim, Vector3(0, 4.95, 0)).set_meta("sharp", true)
	var strip := PropLook.light(DarkRelay.NEBULA)
	_lights.append(strip)
	for k in 4:
		# Four strips that follow the mast's taper.
		var pivot := Node3D.new()
		pivot.rotation.y = TAU * k / 4.0
		add_child(pivot)
		var lit := PropLook.part(pivot, PropLook.box(Vector3(0.05, 3.6, 0.05)), strip, Vector3(0.235, 2.9, 0), Vector3(0, 0, rad_to_deg(atan(0.22 / 4.6))), false)
		lit.set_meta("sharp", true)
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
	_core_mat = PropLook.light(DarkRelay.NEBULA, ArtDirection.CORE_ENERGY)
	_core.material_override = _core_mat
	tip.material_override = _core_mat
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	for i in 2:
		var halo := Node3D.new()
		halo.position.y = 2.6 + i * 1.3
		halo.rotation.x = 0.35 if i == 0 else -0.35
		add_child(halo)
		var tm := TorusMesh.new()
		tm.inner_radius = 0.76 + i * 0.3
		tm.outer_radius = 0.86 + i * 0.3
		tm.rings = 48
		tm.ring_segments = 10
		PropLook.part(halo, tm, paint)
		var pip_mat := PropLook.light(DarkRelay.NEBULA)
		_lights.append(pip_mat)
		for k in 3:
			var a := TAU * k / 3.0
			PropLook.part(halo, PropLook.ball(0.09, 12), pip_mat, Vector3(cos(a), 0, sin(a)) * (0.81 + i * 0.3), Vector3.ZERO, false)
		_halos.append(halo)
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
	PropLook.soften(self, look[2])


## Beacon look: spins the gimbal rings (visual only).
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
