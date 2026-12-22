class_name RecallFx
extends Node3D
## The recall (back-to-base) and teleport animations on one champion: recall
## (B), the base teleport (T in the fountain) and the Relay Transit spell.
## Presentation only: recall is Champion.start_recall() / cancel_recall() and
## teleports are Champion.start_channel() channels in the simulation, and
## nothing here touches them.
##
## All three share the look below, told apart by the relay pad's pattern:
## hex for recall, chevrons for the base teleport, a sigil for Relay Transit.
## Teleports also mark where they will land (visuals/teleport_marker.gd).
##
## While the champion channels, a relay pad glows under it and fills from the
## center, a segmented progress ring in its team color lights up clockwise,
## and its champion's particles (the passive recipe in visuals/fx_catalog.gd,
## so Flashpoint recalls in embers and Bloom in petals) rise around it. On
## top of that each Voyager builds its own channel (VoyagerMoments.STYLES:
## a relay beam, a helix of its glyphs, glyphs in orbit, a rain, rings
## stacking up the body, a vortex, sonar pulses, a cage of light, a seal
## over the head, a shell, a fountain or arcs), which grows as the recall
## charges. A canceled recall fizzles out. A finished one leaves the
## Voyager's own departure where it stood (depart()) and an arrival flash at
## the fountain (arrive()).
##
## Teleports start from a "teleport_start" event (teleport_begin()) and stop
## on "teleport_cancel" or the departure, counting their channel down here,
## so they work the same offline and online too.
##
## FxDirector.dress_unit() gives every champion one. The recall channel follows
## Champion.is_recalling() and recall_left, so it works the same offline and
## online: an online client's puppets get the recalling flag from snapshots,
## recall_left from the spawn message when they come into sight mid-recall,
## and count down locally (net/client_world.gd). The departure and arrival
## arrive as "recall_depart" and "recall_done" effect events, which the
## server only sends to teams that can see where they happen. Being a child
## of the champion, the channel hides with it in the fog of war.
##
## Sound: offline, Audio plays recall_start, recall_depart and recall_done
## from Game.fx. Online the client's puppets never emit Game.fx, so this node
## plays them itself.

## Seconds to wait, after the recalling flag drops, for a "recall_depart"
## event before calling it a cancel (online, the event and the snapshot can
## land in either order).
const GRACE := 0.3
## Relay pad pattern per channel kind (AbilityFx.GROUNDS).
const PATTERNS := {"recall": "hex", "base": "chevrons", "transit": "sigil", "orbit": "rings"}
## How fast the channel visuals fade in and out (per second).
const FADE_RATE := 5.0
## Height of the relay beam over the champion.
const BEAM_HEIGHT := 7.0

## The champion this rides on.
var champ
## True on an online client: play sounds here (see the class comment).
var online := false
## The champion's passive recipe (colors and particle motif).
var rec: Dictionary
## Its recall style (VoyagerMoments.style(): chan, out, death, glyph).
var style: Dictionary
var team_col := Color.WHITE

var _on := false
## The teleport channeling now ("base" or "transit"), or "" (none, or recall).
var _tele := ""
var _chan_left := -1.0
var _chan_time := 1.0
## What the channel showing now is: "recall", "base" or "transit".
var kind := "recall"
var _departed := false
var _end_left := -1.0
var _fade := 0.0
var _progress := 0.0
var _sc := 1.0
var _built := false
var _pad: ShaderMaterial
var _ring: ShaderMaterial
var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
var _core: MeshInstance3D
var _core_mat: ShaderMaterial
var _rings: CPUParticles3D
var _motes: CPUParticles3D
## The Voyager's own channel layer (null for the relay beam).
var _rite: VoyagerMoments.Rite
var _delta := 0.0
var _sound: Node


## A RecallFx for champion `c`, ready to add as its child.
static func for_champion(c, is_online := false) -> RecallFx:
	var r := RecallFx.new()
	r.name = "RecallFx"
	r.champ = c
	r.online = is_online
	return r


## The champion's recall recipe: its passive's colors and motif.
static func recipe_for(c) -> Dictionary:
	return FxCatalog.recipe("passive:" + FxCatalog.champion_id(c))


func _ready() -> void:
	rec = recipe_for(champ)
	style = VoyagerMoments.of(champ)
	team_col = Game.team_color(champ.team)
	_sc = AbilityFx._scale(champ)


## How far the recall or teleport has charged, 0 to 1 (0 when neither).
func progress() -> float:
	if _tele != "":
		return clampf(1.0 - _chan_left / _chan_time, 0.0, 1.0)
	if champ == null or not is_instance_valid(champ) or not champ.is_recalling():
		return 0.0
	return clampf(1.0 - champ.recall_left / maxf(champ.recall_duration(), 0.001), 0.0, 1.0)


## True while a teleport channels (from its start event until it is canceled,
## departs, or its time runs out).
func teleporting() -> bool:
	return _tele != "" and not _departed


## A teleport channel starts: `tk` "base" or "transit", for `seconds`.
func begin_teleport(tk: String, seconds: float) -> void:
	_tele = tk
	_chan_time = maxf(seconds, 0.1)
	_chan_left = _chan_time
	_departed = false
	if _on:
		# A recall can't be running (the simulation refuses), but restart cleanly.
		_on = false
		_stop_sound()


## The teleport was canceled: let it fizzle.
func cancel_teleport() -> void:
	_tele = ""
	_chan_left = -1.0


## True while the channel visuals are showing (fading in or on).
func showing() -> bool:
	return _built and _fade > 0.0


func _process(delta: float) -> void:
	if champ == null or not is_instance_valid(champ):
		return
	if _tele != "" and _chan_left > 0.0:
		_chan_left = maxf(0.0, _chan_left - delta)
	elif _tele != "" and not _on:
		_tele = ""
	var now: bool = champ.alive and (champ.is_recalling() or (_tele != "" and _chan_left > 0.0))
	if now and not _on:
		_start()
	elif not now and _on:
		_on = false
		_tele = ""
		_stop_sound()
		if _rite != null:
			_rite.set_running(false)
		if not _departed:
			_end_left = GRACE
	if _end_left >= 0.0:
		_end_left -= delta
		if _end_left < 0.0:
			_fizzle()
	if _on and not _departed:
		_progress = progress()
	var target := 1.0 if _on and not _departed else 0.0
	_fade = move_toward(_fade, target, FADE_RATE * delta)
	_delta = delta
	if _built:
		_draw()


func _start() -> void:
	_on = true
	_departed = false
	_end_left = -1.0
	_progress = progress()
	kind = _tele if _tele != "" else "recall"
	if not _built:
		_build()
	_pad.set_shader_parameter("pattern", AbilityFx.GROUNDS[PATTERNS[kind]])
	if _rings != null:
		_rings.emitting = true
	if _rite != null:
		_rite.set_running(true)
	_motes.emitting = true
	# A teleport's channel event may already have started it.
	if online and champ.visible and not Audio.has_channel(champ):
		_sound = Audio.play_recall(champ, "chan", champ.global_position, "recall_start")


func _build() -> void:
	_built = true
	var sc := _sc
	# The relay pad: the champion's color, rimmed in its team's, filling from
	# the center as the recall charges.
	_pad = AbilityFx.ground_decal(self, Vector3.ZERO, rec, 1.3 * sc, team_col, "hex")
	_pad.set_shader_parameter("spin", 1.2)
	# The progress ring around it.
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring = ShaderMaterial.new()
	_ring.shader = preload("res://visuals/shaders/fx_progress_ring.gdshader")
	_ring.set_shader_parameter("color", team_col)
	_ring.set_shader_parameter("track_color", rec.color)
	mi.material_override = _ring
	mi.position = Vector3(0, 0.08, 0)
	mi.scale = Vector3(1.6 * sc, 1.0, 1.6 * sc)
	mi.name = "ProgressRing"
	add_child(mi)
	if style.chan == "beam":
		# The relay beam coming down from above, and a tighter bright core.
		var beam_col: Color = rec.color.lerp(team_col, 0.35)
		_beam = _column(0.62 * sc, beam_col, 2.5)
		_beam_mat = _beam.material_override
		_core = _column(0.22 * sc, rec.accent, 5.0)
		_core_mat = _core.material_override
		# Charging rings rising around the body, in the champion's accent color.
		var s := AbilityFx.motif_spec(rec, "aura", sc, true)
		s["tex"] = "ring"
		s["ring"] = [0.75 * sc, 0.8 * sc]
		s["amount"] = 10
		s["speed"] = 1.4
		s["spread"] = 0.0
		s["life"] = 1.4
		s["add"] = true
		_rings = AbilityFx.particles(self, s)
	else:
		# The Voyager's own channel (visuals/voyager_moments.gd).
		_rite = VoyagerMoments.Rite.new()
		add_child(_rite)
		_rite.build(style.chan, rec, team_col, sc, style.glyph)
	# The champion's own particles drifting up (embers, petals, shards...).
	var m := AbilityFx.motif_spec(rec, "aura", sc)
	m["pos"] = Vector3(0, 0.15, 0)
	m["amount"] = 18
	_motes = AbilityFx.particles(self, m)
	_draw()


func _column(radius: float, col: Color, scroll: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius * 0.7
	cyl.bottom_radius = radius
	cyl.height = BEAM_HEIGHT
	cyl.radial_segments = 16
	cyl.cap_top = false
	cyl.cap_bottom = false
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = AbilityFx.BEAM_SHADER
	m.set_shader_parameter("color", col)
	m.set_shader_parameter("scroll", -scroll)
	mi.material_override = m
	mi.position = Vector3(0, BEAM_HEIGHT * 0.5, 0)
	mi.name = "Beam"
	add_child(mi)
	return mi


func _draw() -> void:
	var p := _progress
	var on := _fade > 0.0
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = on
	if _rite != null:
		_rite.draw(p, _fade, _delta)
	if not on:
		return
	_pad.set_shader_parameter("progress", 0.25 + 0.75 * p)
	_pad.set_shader_parameter("fade", _fade * 0.8)
	_ring.set_shader_parameter("progress", p)
	_ring.set_shader_parameter("alpha", _fade)
	if _beam == null:
		return
	# The beam builds up as the recall charges and pulses near the end.
	var pulse := 1.0 + (0.25 * sin(Time.get_ticks_msec() * 0.02) if p > 0.8 else 0.0)
	_beam_mat.set_shader_parameter("alpha", _fade * (0.15 + 0.6 * p * p) * pulse)
	_core_mat.set_shader_parameter("alpha", _fade * smoothstep(0.35, 1.0, p) * pulse)
	var w := 1.0 - 0.45 * p
	_beam.scale = Vector3(w, 1.0, w)
	_rings.speed_scale = 1.0 + 1.5 * p


## How strongly the Voyager's own channel shows now (the beam's brightness,
## or its Rite's level), 0 to 1.
func channel_level() -> float:
	if not _built or _fade <= 0.0:
		return 0.0
	if _beam != null:
		return float(_beam_mat.get_shader_parameter("alpha"))
	return _rite.level


## True while the Voyager's own channel layer is drawn.
func channel_shown() -> bool:
	if not _built:
		return false
	return _beam.visible if _beam != null else _rite.visible


func _stop_sound() -> void:
	if _sound != null and is_instance_valid(_sound):
		_sound.queue_free()
	_sound = null


func _stop_particles() -> void:
	if _built:
		if _rings != null:
			_rings.emitting = false
		if _rite != null:
			_rite.set_running(false)
		_motes.emitting = false


## A canceled recall: the pad's energy collapses inward and fades.
func _fizzle() -> void:
	_stop_particles()
	if not champ.visible:
		return
	var root := AbilityFx.spawn_root(Vector3(champ.global_position.x, 0.0, champ.global_position.z), 0.9)
	if root == null:
		return
	var s := {"tex": "ring", "col": Color(rec.color, 0.8), "amount": 8, "life": 0.4, "speed": 0.2,
		"size": 0.35 * _sc, "once": true, "ring": [0.9 * _sc, 1.0 * _sc], "radial": -6.0,
		"pos": Vector3(0, 0.3, 0)}
	AbilityFx.particles(root, s)
	AbilityFx.flash(root, Vector3(0, 0.9 * _sc, 0), rec.color.darkened(0.3), 0.8 * _sc, 0.2)


## Called when the champion leaves: the channel visuals vanish at once.
func _on_departed() -> void:
	_departed = true
	_tele = ""
	_chan_left = -1.0
	_end_left = -1.0
	_fade = 0.0
	_stop_particles()
	_stop_sound()
	if _built:
		_draw()


# ------------------------------------------------------------ teleport events

## A base teleport or Relay Transit starting (FxDirector event: unit, tk,
## dur, px/pz): the channel on the champion and the marker where it lands.
static func teleport_start(ev: Dictionary) -> void:
	var u = ev.get("unit")
	var r := _of(u)
	var is_online: bool = r != null and r.online
	if r != null:
		r.begin_teleport(ev.get("tk", "base"), ev.get("dur", 3.0))
	var land := Vector3(ev.get("px", ev.get("x", 0.0)), 0.0, ev.get("pz", ev.get("z", 0.0)))
	# Transfer Orbit (Lagrange): its landing ring is an AreaEffect everyone sees.
	if ev.get("tk", "base") == "orbit":
		return
	# A base teleport's landing shows to everyone; a Relay Transit's only to
	# the champion's team and to enemies who can see the spot.
	if ev.get("tk", "base") != "base" and not _seen_point(u, land):
		return
	TeleportMarker.spawn(ev, is_online)


## A teleport canceled (damage, moving, stuns, death).
static func teleport_cancel(ev: Dictionary) -> void:
	var r := _of(ev.get("unit"))
	if r != null:
		r.cancel_teleport()


## A finished recall or teleport leaving where the champion stood: its own
## departure (VoyagerMoments.depart(): a pillar, an implosion, a shatter, a
## sink into the deck, a launch, a bloom, a fold or a blink), a ring in its
## team color, and its particles bursting out. `ev` is an FxDirector event
## (unit, x, z).
static func depart(ev: Dictionary) -> void:
	var u = ev.get("unit")
	var r := _of(u)
	if r != null:
		r._on_departed()
	var pos := Vector3(ev.get("x", 0.0), 0.0, ev.get("z", 0.0))
	var is_online: bool = r != null and r.online
	if not _seen_at(u, pos, is_online):
		return
	var rec := recipe_for(u) if AbilityFx._ok(u) else FxCatalog.recipe("")
	var team_col: Color = Game.team_color(u.team) if AbilityFx._ok(u) else Color.WHITE
	var sc := AbilityFx._scale(u)
	var root := AbilityFx.spawn_root(pos, 1.6)
	if root == null:
		return
	root.name = "RecallDepart"
	var st: Dictionary = r.style if r != null and not r.style.is_empty() else VoyagerMoments.style(FxCatalog.champion_id(u) if AbilityFx._ok(u) else "", rec)
	root.set_meta("out", st.out)
	var chest := Vector3(0, 1.0 * sc, 0)
	VoyagerMoments.depart(root, st.out, rec, team_col, sc, st.glyph)
	AbilityFx.shock_ring(root, Vector3.ZERO, team_col, 2.6 * sc, 0.5)
	AbilityFx.burst(root, chest, rec, 1.0 * sc)
	if is_online:
		Audio.play_recall(u, "out", pos, "recall_depart")


## A recall or teleport landing: a beam slamming down from above,
## the pad pattern flashing out on the ground, a shock ring and the
## champion's particles. `ev` is an FxDirector event (unit, x, z).
static func arrive(ev: Dictionary) -> void:
	var u = ev.get("unit")
	var r := _of(u)
	if r != null:
		r._on_departed()
	var pos := Vector3(ev.get("x", 0.0), 0.0, ev.get("z", 0.0))
	var is_online: bool = r != null and r.online
	if not _seen_at(u, pos, is_online):
		return
	var rec := recipe_for(u) if AbilityFx._ok(u) else FxCatalog.recipe("")
	var team_col: Color = Game.team_color(u.team) if AbilityFx._ok(u) else Color.WHITE
	var sc := AbilityFx._scale(u)
	var root := AbilityFx.spawn_root(pos, 1.8)
	if root == null:
		return
	root.name = "RecallArrive"
	var chest := Vector3(0, 1.0 * sc, 0)
	AbilityFx.pillar(root, Vector3.ZERO, rec.accent, BEAM_HEIGHT + 2.0, 1.1 * sc, 0.6)
	var pad := AbilityFx.ground_decal(root, Vector3.ZERO, rec, 2.2 * sc, team_col, "hex")
	pad.set_shader_parameter("spin", 3.0)
	var tw := root.create_tween()
	tw.tween_method(func(v: float) -> void: pad.set_shader_parameter("fade", v), 1.0, 0.0, 0.9).set_ease(Tween.EASE_IN)
	AbilityFx.shock_ring(root, Vector3.ZERO, team_col, 3.0 * sc, 0.55)
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 1.8 * sc, 0.4)
	AbilityFx.flash(root, chest, rec.color, 2.2 * sc, 0.3)
	AbilityFx.burst(root, chest, rec, 1.0 * sc)
	# Sparks falling in with the beam.
	AbilityFx.particles(root, {"tex": "spark", "col": rec.accent, "amount": 20, "life": 0.45, "speed": 9.0,
		"size": 0.1 * sc, "once": true, "ring": [0.3 * sc, 0.9 * sc], "dir": Vector3.DOWN, "spread": 6.0,
		"pos": Vector3(0, 4.0, 0)})
	if is_online:
		Audio.play_at("recall_done", pos)


## The RecallFx riding on `u`, or null.
static func _of(u) -> RecallFx:
	if u == null or not is_instance_valid(u):
		return null
	return u.get_node_or_null("RecallFx") as RecallFx


## Whether the local player's team can see `pos`. Online the server already
## left out what the team can't see, so anything that arrives is seen.
static func _seen_at(u, pos: Vector3, is_online: bool) -> bool:
	return is_online or _seen_point(u, pos)


## Whether the local player's team can see `pos` (always, for `u`'s team).
## Online this uses the client's own fog (net/client_vision.gd).
static func _seen_point(u, pos: Vector3) -> bool:
	var team := Game.viewer_team()
	if team < 0 or Game.vision == null or (is_instance_valid(u) and u.team == team):
		return true
	return Game.vision.point_seen(team, Vector2(pos.x, pos.z))
