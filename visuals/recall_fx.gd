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
## center, a segmented progress ring in its team color lights up clockwise
## between eight steel posts that come up out of the deck and light one by one
## (PadPosts), and its champion's particles (the passive recipe in
## visuals/fx_catalog.gd) rise around it. On top of that each Voyager builds
## its own channel (VoyagerMoments.STYLES: a beam, a helix, things in orbit, a
## rain, hoops stacking up the body, a vortex, sonar pulses, a cage, a sun over
## the head, a shell, a fountain or arcs) out of its own matter, such as real
## flames, ice or steel (visuals/moment_kit.gd), which grows as the recall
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
## Height of the beam that marks where a teleport lands.
const BEAM_HEIGHT := 7.0

## The champion this rides on.
var champ
## True on an online client: play sounds here (see the class comment).
var online := false
## The champion's passive recipe (colors and particle motif).
var rec: Dictionary
## Its recall style (VoyagerMoments.style(): chan, out, death).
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
var _posts: PadPosts
var _motes: CPUParticles3D
## The Voyager's own channel layer.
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
	return FxCatalog.recipe("passive:" + FxCatalog.champion_id(c), "", c)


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
		_stop_particles()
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
	var was := _fade
	_fade = move_toward(_fade, target, FADE_RATE * delta)
	_delta = delta
	if _built and (_fade > 0.0 or was > 0.0):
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
	_posts = PadPosts.make(self, team_col, rec.color, 1.36 * sc, sc)
	# The Voyager's own channel (visuals/voyager_moments.gd). It is built when a
	# channel starts; one already under way (the loading screen's) starts here.
	_rite = VoyagerMoments.Rite.new()
	add_child(_rite)
	_rite.build(style.chan, rec, sc)
	if _on:
		_rite.set_running(true)
	# The champion's own particles drifting up (embers, petals, shards...).
	var m := AbilityFx.motif_spec(rec, "aura", sc)
	m["pos"] = Vector3(0, 0.15, 0)
	m["amount"] = 18
	_motes = AbilityFx.particles(self, m)
	_draw()


func _draw() -> void:
	var p := _progress
	var on := _fade > 0.0
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = on
	_rite.draw(p, _fade, _delta)
	# A Relay Transit stands in a gate of its own (visuals/teleport_marker.gd).
	_posts.draw(p, 0.0 if kind == "transit" else _fade)
	if not on:
		return
	_pad.set_shader_parameter("progress", 0.25 + 0.75 * p)
	_pad.set_shader_parameter("fade", _fade * 0.8)
	_ring.set_shader_parameter("progress", p)
	_ring.set_shader_parameter("alpha", _fade)


func _stop_sound() -> void:
	if _sound != null and is_instance_valid(_sound):
		_sound.queue_free()
	_sound = null


func _stop_particles() -> void:
	if _built:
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
	# What it had raised loses its hold and drops.
	var p := MomentKit.paint(rec)
	MomentKit.fling(root, p, 6, Vector3(0, 1.0 * _sc, 0), {"out": 1.1, "up": 0.8, "size": 0.26 * _sc, "life": 0.75, "ring": 0.8 * _sc, "heat": 0.2})
	MomentKit.hoops(root, p.glow, [[0.9 * _sc, 1.1 * _sc, 0.2, 0.0]], 0.35, {"swell": Vector2(1.0, 0.15), "climb": -1.6})
	MomentKit.puff(root, p, 0.7 * _sc, 0.6, 0.9, 0.7, 0.0, 0.45)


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
	var is_online := _online(r)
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
## sink into the deck, a launch, a bloom, a fold or a blink) and a hoop in its
## team color running out. `ev` is an FxDirector event
## (unit, x, z).
static func depart(ev: Dictionary) -> void:
	var u = ev.get("unit")
	var r := _of(u)
	if r != null:
		r._on_departed()
	var pos := Vector3(ev.get("x", 0.0), 0.0, ev.get("z", 0.0))
	var is_online := _online(r)
	if not _seen_at(u, pos, is_online):
		return
	var rec := recipe_for(u) if AbilityFx._ok(u) else FxCatalog.recipe("")
	var team_col: Color = Game.team_color(u.team) if AbilityFx._ok(u) else Color.WHITE
	var sc := AbilityFx._scale(u)
	var root := AbilityFx.spawn_root(pos, 1.6)
	if root == null:
		return
	root.name = "RecallDepart"
	var st: Dictionary = r.style if r != null and not r.style.is_empty() else VoyagerMoments.of(u if AbilityFx._ok(u) else null)
	root.set_meta("out", st.out)
	VoyagerMoments.depart(root, st.out, rec, sc)
	_team_hoop(root, team_col, sc)
	if is_online:
		Audio.play_recall(u, "out", pos, "recall_depart")


## A recall or teleport landing: a beam slams down from above, the Voyager's
## matter bursts up around it and its things fly, with the pad pattern flashing
## out on the ground and a hoop in its team color. `ev` is an FxDirector event (unit, x, z).
static func arrive(ev: Dictionary) -> void:
	var u = ev.get("unit")
	var r := _of(u)
	if r != null:
		r._on_departed()
	var pos := Vector3(ev.get("x", 0.0), 0.0, ev.get("z", 0.0))
	var is_online := _online(r)
	if not _seen_at(u, pos, is_online):
		return
	var rec := recipe_for(u) if AbilityFx._ok(u) else FxCatalog.recipe("")
	var team_col: Color = Game.team_color(u.team) if AbilityFx._ok(u) else Color.WHITE
	var sc := AbilityFx._scale(u)
	var root := AbilityFx.spawn_root(pos, 1.8)
	if root == null:
		return
	root.name = "RecallArrive"
	var p := MomentKit.paint(rec)
	RayFx.light(root, p.glow, [RayFx.column(Vector3.ZERO, 2.4 * sc, BEAM_HEIGHT + 4.0)], 0.65, {"flow": 9.0, "floor": 1.6 * sc})
	var pad := AbilityFx.ground_decal(root, Vector3.ZERO, rec, 2.2 * sc, team_col, "hex")
	pad.set_shader_parameter("spin", 3.0)
	var tw := root.create_tween()
	tw.tween_method(func(v: float) -> void: pad.set_shader_parameter("fade", v), 1.0, 0.0, 0.9).set_ease(Tween.EASE_IN)
	_team_hoop(root, team_col, sc)
	MomentKit.burst(root, p, 1.05 * sc, 1.2 * sc, 0.85, 10, 0.05)
	MomentKit.fling(root, p, 9, Vector3(0, 0.4, 0), {"out": 3.4 * sc, "up": 4.6, "size": 0.32 * sc, "ring": 0.5 * sc})
	MomentKit.puff(root, p, 0.9 * sc, 1.0, 3.0, 1.0)
	# Hoops falling in with the beam.
	MomentKit.hoops(root, p.glow, [[3.4 * sc, 0.7 * sc, 0.24, 0.0], [3.4 * sc, 0.85 * sc, 0.24, 0.07], [3.4 * sc, 1.0 * sc, 0.24, 0.14]], 0.34, {"climb": -9.5 * sc})
	if is_online:
		Audio.play_at("recall_done", pos)


## A hoop of the team's light running out over the deck: whose Voyager it was.
static func _team_hoop(root: Node3D, col: Color, sc: float) -> void:
	MomentKit.hoops(root, StrandFx.tint(col), [[0.2, 2.5 * sc, 0.36, 0.0]], 0.6, {"swell": Vector2(0.2, 1.0)})


## The RecallFx riding on `u`, or null.
static func _of(u) -> RecallFx:
	if u == null or not is_instance_valid(u):
		return null
	return u.get_node_or_null("RecallFx") as RecallFx


## Whether this client plays the sounds itself: a caster it doesn't know has no
## RecallFx to say so, and spectators and replays use the offline vision.
static func _online(r: RecallFx) -> bool:
	return Game.vision is ClientVision or (r != null and r.online)


## Trust a known online caster's filtered event. Anonymous moments and
## team spectators still require sight of the event position.
static func _seen_at(u, pos: Vector3, is_online: bool) -> bool:
	return (is_online and not Game.spectating and is_instance_valid(u)) or _seen_point(u, pos)


## Whether the local player's team can see `pos` (always, for `u`'s team).
## Online this uses the client's own fog (net/client_vision.gd).
static func _seen_point(u, pos: Vector3) -> bool:
	var team := Game.viewer_team()
	if team < 0 or Game.vision == null or (is_instance_valid(u) and u.team == team):
		return true
	return Game.vision.point_seen(team, Vector2(pos.x, pos.z))


## The eight steel posts around the relay pad: they come up out of the deck as
## the channel starts and their lamps light one by one with its charge, in the
## team's color. One draw.
class PadPosts extends MultiMeshInstance3D:
	const COUNT := 8
	const SHADER := preload("res://visuals/shaders/fx_pad_post.gdshader")
	static var _post: ArrayMesh
	var _mat: ShaderMaterial

	static func make(parent: Node3D, team: Color, own: Color, r: float, sc: float) -> PadPosts:
		var out := PadPosts.new()
		out.name = "PadPosts"
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _mesh()
		mm.instance_count = COUNT
		for i in COUNT:
			# In the order the progress ring fills: clockwise from the far side.
			var a := PI - TAU * (i + 0.5) / COUNT
			var turn := Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.82 * sc)
			mm.set_instance_transform(i, Transform3D(turn, Vector3(sin(a), 0, cos(a)) * r))
			mm.set_instance_custom_data(i, Color((i + 1.0) / COUNT, RiseFx.odd(i), 0, 0))
		out.multimesh = mm
		out.custom_aabb = AABB(Vector3(-r - 0.5, -0.1, -r - 0.5), Vector3(r * 2.0 + 1.0, sc, r * 2.0 + 1.0))
		out._mat = ShaderMaterial.new()
		out._mat.shader = SHADER
		out._mat.set_shader_parameter("lamp", team)
		out._mat.set_shader_parameter("steel", Color(0.30, 0.33, 0.40).lerp(own, 0.12))
		out.material_override = out._mat
		out.visible = false
		parent.add_child(out)
		return out

	func draw(p: float, fade: float) -> void:
		visible = fade > 0.0
		_mat.set_shader_parameter("progress", p)
		_mat.set_shader_parameter("raised", fade)

	## A squat post leaning in over the pad with a lamp in its head (UV.x 1).
	static func _mesh() -> ArrayMesh:
		if _post == null:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for part: Array in [[Vector3(0.30, 0.10, 0.26), Vector3(0, 0.05, 0), 0.0, 0.0], [Vector3(0.17, 0.42, 0.14), Vector3(0, 0.26, -0.03), -0.28, 0.0],
					[Vector3(0.24, 0.09, 0.20), Vector3(0, 0.49, -0.09), -0.28, 0.0], [Vector3(0.15, 0.13, 0.15), Vector3(0, 0.585, -0.115), -0.28, 1.0]]:
				_box(st, part[0], Transform3D(Basis(Vector3.RIGHT, part[2]), part[1]), part[3])
			_post = st.commit()
		return _post

	static func _box(st: SurfaceTool, size: Vector3, at: Transform3D, lit: float) -> void:
		st.set_uv(Vector2(lit, 0))
		for axis in 3:
			for side: float in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[axis] = side
				var u := Vector3.ZERO
				u[(axis + 1) % 3] = 1.0
				var v := n.cross(u)
				var f := []
				for c: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
					f.append(at * ((n + u * c.x + v * c.y) * size * 0.5))
				if (f[2] - f[0]).cross(f[1] - f[0]).dot(at.basis * n) < 0.0:
					f.reverse()
				RiseFx._face(st, f)
