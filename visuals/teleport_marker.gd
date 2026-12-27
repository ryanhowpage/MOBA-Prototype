class_name TeleportMarker
extends Node3D
## Where a teleport will land, while the champion channels it: a relay pad in
## the champion's colors (its passive recipe) rimmed in its team color,
## filling as the channel charges, with a progress ring, a column of light
## bearing down on it with hoops riding down inside, and the champion's
## particles drifting down into it.
## Presentation only.
##
## FxDirector makes one from a "teleport_start" event (offline from Game.fx,
## online from the server). A base teleport's marker shows to both teams
## (counterplay: the enemy can wait for you), so the server sends that event
## to everyone; a Relay Transit marker shows to the champion's team and to
## enemies who can see the spot. It goes when the channel ends: canceled, or
## the champion arrives (its RecallFx stops teleporting), or after the
## channel's time plus a moment if the champion isn't known here.
##
## Lit Hull look: around the pad an NpcCue marker in the team color (dashed
## edge crawling slowly, chevrons pointing in at the landing spot, motes
## circling it), so the spot reads as "something lands here" from afar.

## Seconds the marker outlives its channel's time at most.
const LINGER := 1.0

var champ = null
var team_color := Color.WHITE
## "base" or "transit".
var kind := "base"
## The channel's length in seconds.
var duration := 3.0
## The champion's recipe (FxCatalog.recipe), set by spawn().
var rec: Dictionary
var _t := 0.0
var _fall := 0.0
var _pad: ShaderMaterial
var _ring: ShaderMaterial
var _beam: RayFx.Rays
var _hoops: StrandFx.Strands
var _motes: CPUParticles3D
var _mark: MeshInstance3D
var _ending := false


## A marker for FxDirector event `ev` (unit, px/pz landing spot, dur, tk
## kind), added to the world. `is_online`: play its sound here (offline,
## Audio plays it from Game.fx). Returns null without a world.
static func spawn(ev: Dictionary, is_online := false) -> TeleportMarker:
	var u = ev.get("unit")
	var m := TeleportMarker.new()
	m.name = "TeleportMarker"
	m.champ = u
	m.kind = ev.get("tk", "base")
	m.duration = maxf(0.1, ev.get("dur", 3.0))
	var ok: bool = u != null and is_instance_valid(u)
	m.team_color = Game.team_color(u.team) if ok else Color.WHITE
	m.rec = RecallFx.recipe_for(u) if ok else FxCatalog.recipe(ev.get("st", ""))
	var pos := Vector3(ev.get("px", ev.get("x", 0.0)), 0.0, ev.get("pz", ev.get("z", 0.0)))
	if not AbilityFx.spawn_into_world(m, pos):
		return null
	if is_online:
		Audio.play_at("teleport_lock", pos)
	return m


func _ready() -> void:
	if rec.is_empty():
		rec = FxCatalog.recipe("")
	var pattern := "chevrons" if kind == "base" else "sigil"
	_pad = AbilityFx.ground_decal(self, Vector3.ZERO, rec, 1.4, team_color, pattern)
	_pad.set_shader_parameter("spin", 2.0)
	_pad.set_shader_parameter("progress", 0.0)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	mi.mesh = pm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring = ShaderMaterial.new()
	_ring.shader = preload("res://visuals/shaders/fx_progress_ring.gdshader")
	_ring.set_shader_parameter("color", team_color)
	_ring.set_shader_parameter("track_color", rec.color)
	_ring.set_shader_parameter("segments", 12.0 if kind == "base" else 8.0)
	mi.material_override = _ring
	mi.position = Vector3(0, 0.09, 0)
	mi.scale = Vector3(1.7, 1.0, 1.7)
	mi.name = "ProgressRing"
	add_child(mi)
	var light := StrandFx.tint(rec.color.lerp(team_color, 0.5))
	_beam = RayFx.light(self, light, [RayFx.column(Vector3.ZERO, 1.3, RecallFx.BEAM_HEIGHT + 4.0)], 600.0, {"flow": 6.0, "floor": 1.3})
	_beam.name = "Beam"
	_hoops = MomentKit.hoops(self, light, [[0.1, 1.0, 0.22, 0.0], [0.1, 1.0, 0.22, 0.0], [0.1, 1.0, 0.22, 0.0]], 600.0)
	_hoops.custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(4, 7, 4))
	# The champion's particles drifting down into the pad.
	var s := AbilityFx.motif_spec(rec, "aura", 1.0, true)
	s["ring"] = [0.4, 1.2]
	s["pos"] = Vector3(0, 3.0, 0)
	s["dir"] = Vector3.DOWN
	s["gravity"] = Vector3(0, -2.0, 0)
	s["speed"] = 1.5
	s["life"] = 1.2
	s["amount"] = 16
	_motes = AbilityFx.particles(self, s)
	MomentKit.hoops(self, StrandFx.tint(team_color), [[0.2, 1.8, 0.3, 0.0]], 0.45, {"swell": Vector2(0.2, 1.0)})
	if kind == "transit":
		var look := FxCatalog.recipe("spell:relay_transit")
		TransitGate.raise(self, champ, duration, look.color, look.accent)
	_mark = NpcCue.marker(self, 2.0, Color(team_color, 0.9), 8, 0.03, 0.12)
	_draw()


## 0 to 1: how far the channel has charged.
func progress() -> float:
	return clampf(_t / duration, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	if not _ending and (_t > duration + LINGER or _channel_over()):
		_end()
	_draw(delta)


func _channel_over() -> bool:
	if champ == null or not is_instance_valid(champ):
		return _t > duration + 0.2
	var r = champ.get_node_or_null("RecallFx")
	if r != null:
		return _t > 0.1 and not r.teleporting()
	# No RecallFx (shouldn't happen): follow the champion's own channel.
	return _t > 0.1 and not champ.is_channeling()


func _end() -> void:
	_ending = true
	_motes.emitting = false
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void:
		_pad.set_shader_parameter("fade", v)
		_ring.set_shader_parameter("alpha", v)
		_beam.power = v * 0.5
		_hoops.mat.set_shader_parameter("strength", v * 0.5)
		(_mark.material_override as ShaderMaterial).set_shader_parameter("col", Color(team_color, 0.9 * v)), 1.0, 0.0, 0.3)
	tw.tween_callback(queue_free)


func _draw(delta := 0.0) -> void:
	if _ending:
		return
	var p := progress()
	var pulse := 0.85 + 0.15 * sin(_t * 8.0)
	_pad.set_shader_parameter("progress", 0.2 + 0.8 * p)
	_pad.set_shader_parameter("fade", 0.8 * pulse)
	_ring.set_shader_parameter("progress", p)
	_ring.set_shader_parameter("alpha", 1.0)
	_beam.power = (0.2 + 0.6 * p) * pulse
	# The hoops fall faster and closer in as the landing nears.
	_fall += delta * (0.4 + 0.9 * p)
	_hoops.mat.set_shader_parameter("strength", 0.45 + 0.55 * p)
	for i in 3:
		var u := fposmod(_fall + i / 3.0, 1.0)
		var r := maxf((1.15 - 0.35 * p) * smoothstep(0.0, 0.15, u), 0.001)
		_hoops.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r, 1.0, r)), Vector3(0, 0.1 + 4.5 * (1.0 - u), 0)))
