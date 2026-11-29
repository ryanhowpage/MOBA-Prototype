class_name StatusFx
extends Node3D
## Lasting status effects drawn on a unit for as long as they last: stun,
## slow, silence, stasis, shield, burn, wounds, jammed (deals less, takes
## more), haste, revealed, empowered, amplified, guarded, crowd-control
## immunity (System Purge), healing over time, blinded wards, leashed
## (Safety Tether), Chorus's next chord being Dissonance (a pink ring as wide
## as it reaches), rooted (Ballast Plating: cargo straps pinning the feet) and
## airborne (knocked up by Anchor Drop). Each has its
## own look. Presentation only: it reads the unit's state every frame and
## never changes it.
##
## FxDirector adds one to every unit that can carry a status. Online, the
## server packs the statuses the snapshot didn't already carry into its unit
## flags (extra_flags) and clients unpack them (apply_extra_flags), so a
## puppet shows exactly what the server's unit has.

## Every status this draws, in drawing order.
const IDS := ["stun", "slow", "silence", "stasis", "shield", "burn", "wounds", "jammed", "haste",
	"revealed", "empowered", "amplified", "guarded", "immune", "regen", "blinded", "leashed",
	"dissonant", "rooted", "airborne", "charged"]

## Snapshot flag bits for statuses (DedicatedServer.FLAG_* use the bits below 2048).
const FLAG_HASTE := 1 << 11
const FLAG_JAMMED := 1 << 12
const FLAG_BURN := 1 << 13
const FLAG_WOUNDS := 1 << 14
const FLAG_REVEALED := 1 << 15
const FLAG_EMPOWERED := 1 << 16
const FLAG_AMPLIFIED := 1 << 17
const FLAG_GUARDED := 1 << 18
const FLAG_IMMUNE := 1 << 19
const FLAG_REGEN := 1 << 20
const FLAG_LEASHED := 1 << 21
## Coil's Polarity at full charges (protocol 33+).
const FLAG_CHARGED := 1 << 22

## Colors, one per status, picked to stay apart from each other and from the
## team colors.
const COLORS := {
	"stun": Color("FFE04A"), "slow": Color("3FD6E8"), "silence": Color("B07CFF"), "stasis": Color("FFD873"),
	"shield": Color("DDF3FF"), "burn": Color("FF6A1F"), "wounds": Color("B3122E"), "jammed": Color("FF3FD0"),
	"haste": Color("6CFFB4"), "revealed": Color("FF8A3D"), "empowered": Color("FFF2B0"), "amplified": Color("FF7AD9"),
	"guarded": Color("6FA8FF"), "immune": Color("FFFFFF"), "regen": Color("5CFF7A"), "blinded": Color("8A90B8"),
	"leashed": Color("FFB347"),
	"dissonant": Color("FF73B3"), "rooted": Color("D9C27A"), "airborne": Color("9FE8FF"),
	"charged": Color("E9B8FF"),
}

var unit: Node3D
var _fx := {}
var _on := {}


static func for_unit(u: Node3D) -> StatusFx:
	var s := StatusFx.new()
	s.name = "StatusFx"
	s.unit = u
	return s


func _process(_delta: float) -> void:
	if unit == null or not is_instance_valid(unit):
		queue_free()
		return
	var now := StatusFx.active(unit)
	for id in IDS:
		var want: bool = now.has(id)
		if want == _on.get(id, false):
			continue
		_on[id] = want
		if want and not _fx.has(id):
			_fx[id] = _build(id)
		if _fx.has(id):
			_show(_fx[id], want)


## The statuses `u` has right now, as {id: true}.
static func active(u) -> Dictionary:
	var on := {}
	if u == null or not is_instance_valid(u) or not u.alive:
		return on
	if u.is_stunned():
		on["stun"] = true
	if u.is_slowed():
		on["slow"] = true
	if u.is_silenced():
		on["silence"] = true
	if u.in_stasis():
		on["stasis"] = true
	if u.shield > 0.0:
		on["shield"] = true
	if _num(u, "burn_time") > 0.0:
		on["burn"] = true
	if _num(u, "wounded_time") > 0.0:
		on["wounds"] = true
	if u.jam_time > 0.0:
		on["jammed"] = true
	if u.haste_time > 0.0:
		on["haste"] = true
	if u.revealed_until > Game.match_time:
		on["revealed"] = true
	if _num(u, "empower_time") > 0.0:
		on["empowered"] = true
	if _num(u, "amplify_time") > 0.0:
		on["amplified"] = true
	if u.guard_time > 0.0:
		on["guarded"] = true
	if u.cc_immune_time > 0.0:
		on["immune"] = true
	if _num(u, "hot_time") > 0.0:
		on["regen"] = true
	if u.blind_time > 0.0:
		on["blinded"] = true
	if _num(u, "leash_time") > 0.0:
		on["leashed"] = true
	# Chorus: her next chord is Dissonance. Online, puppets learn this from
	# her passive's effect events.
	if u.get("passive_alternate") == true:
		on["dissonant"] = true
	# Rooted and airborne are match times, so puppets show them from the
	# "rooted" and "knocked_up" effect events.
	if _num(u, "root_until") > Game.match_time:
		on["rooted"] = true
	if _num(u, "airborne_until") > Game.match_time:
		on["airborne"] = true
	# Coil's Polarity at full charges: every attack shocks the crowd.
	if _num(u, "passive_stacks") >= float(stack_cap(u)):
		on["charged"] = true
	return on


## How many attack stacks fill `u`'s passive (Coil's Polarity: 5). Units
## without an attack_stacks passive never build stacks; 5 keeps the look
## testable on them.
static func stack_cap(u) -> int:
	var d = u.get("data")
	if d != null and d.get("passive") != null and d.passive.trigger == "attack_stacks":
		return maxi(d.passive.count, 1)
	return 5


## Snapshot bits for the statuses the server's flags didn't carry before.
static func extra_flags(u) -> int:
	var on := active(u)
	var f := 0
	for pair in [["haste", FLAG_HASTE], ["jammed", FLAG_JAMMED], ["burn", FLAG_BURN], ["wounds", FLAG_WOUNDS],
			["revealed", FLAG_REVEALED], ["empowered", FLAG_EMPOWERED], ["amplified", FLAG_AMPLIFIED],
			["guarded", FLAG_GUARDED], ["immune", FLAG_IMMUNE], ["regen", FLAG_REGEN], ["leashed", FLAG_LEASHED],
			["charged", FLAG_CHARGED]]:
		if on.has(pair[0]):
			f |= pair[1]
	return f


## Sets a puppet's status timers from snapshot `flags` (client side). Only
## what StatusFx reads: puppets never simulate, so nothing ticks them down.
static func apply_extra_flags(u, flags: int) -> void:
	u.haste_time = 1.0 if flags & FLAG_HASTE else 0.0
	u.jam_time = 1.0 if flags & FLAG_JAMMED else 0.0
	u.revealed_until = 1.0e9 if flags & FLAG_REVEALED else 0.0
	u.guard_time = 1.0 if flags & FLAG_GUARDED else 0.0
	u.cc_immune_time = 1.0 if flags & FLAG_IMMUNE else 0.0
	u.leash_time = 1.0 if flags & FLAG_LEASHED else 0.0
	if "burn_time" in u:
		u.burn_time = 1.0 if flags & FLAG_BURN else 0.0
		u.wounded_time = 1.0 if flags & FLAG_WOUNDS else 0.0
		u.empower_time = 1.0 if flags & FLAG_EMPOWERED else 0.0
		u.amplify_time = 1.0 if flags & FLAG_AMPLIFIED else 0.0
		u.hot_time = 1.0 if flags & FLAG_REGEN else 0.0
	# Full or not; the player's own Voyager gets its exact count from its
	# private state, so a partial count is left alone.
	if "passive_stacks" in u:
		if flags & FLAG_CHARGED:
			u.passive_stacks = stack_cap(u)
		elif u.passive_stacks >= stack_cap(u):
			u.passive_stacks = 0


static func _num(u, field: String) -> float:
	var v = u.get(field)
	return float(v) if v != null else 0.0


func _show(n: Node3D, on: bool) -> void:
	n.set_meta("on", on)
	for c in n.get_children():
		if c is CPUParticles3D:
			c.emitting = on
		elif c is Node3D:
			c.visible = on


## Builds the look of status `id` under a new child node.
func _build(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = id
	add_child(n)
	var c: Color = COLORS[id]
	var sc: float = clampf(unit.radius / 0.55, 0.6, 2.5)
	var top: float = maxf(unit.get("bar_height_offset") if unit.get("bar_height_offset") != null else 2.0, 1.2)
	var head := Vector3(0, top - 0.25, 0)
	var chest := Vector3(0, 1.0 * sc, 0)
	match id:
		"stun":
			# Stars circling over the head.
			var p := _emit(n, {"tex": "star", "col": c, "ring": [0.45 * sc, 0.5 * sc], "pos": head, "amount": 6,
				"life": 0.9, "speed": 0.0, "size": 0.34, "spin": true})
			p.tangential_accel_min = 6.0
			p.tangential_accel_max = 6.0
			p.scale_amount_curve = null
		"slow":
			# Heavy teal drips sliding off the body and a ring dragging at the feet.
			_emit(n, {"tex": "dot", "col": c, "box": Vector3(0.35 * sc, 0.4 * sc, 0.35 * sc), "pos": chest, "amount": 16,
				"life": 0.9, "speed": 0.2, "dir": Vector3.DOWN, "gravity": Vector3(0, -2.5, 0), "size": 0.22})
			_emit(n, {"tex": "ring", "col": Color(c, 0.6), "pos": Vector3(0, 0.08, 0), "amount": 3, "life": 1.2,
				"speed": 0.0, "size": 1.4 * sc, "grow_out": true})
		"silence":
			# A struck-out circle over the head.
			var s := AbilityFx.sprite(c, 0.7, "slash", head + Vector3(0, 0.2, 0))
			n.add_child(s)
			n.add_child(Pulse.new())
		"stasis":
			# Gold motes and hexes orbiting the shell.
			var p := _emit(n, {"tex": "hex", "col": c, "ring": [0.85 * sc, 0.9 * sc], "pos": chest, "amount": 10,
				"life": 1.4, "speed": 0.3, "dir": Vector3.UP, "size": 0.32})
			p.tangential_accel_min = 4.0
			p.tangential_accel_max = 4.0
			_emit(n, {"tex": "dot", "col": c.lightened(0.3), "sphere": 0.9 * sc, "pos": chest, "amount": 14,
				"life": 1.0, "speed": 0.1, "size": 0.08})
		"shield":
			# A thin hex-lined shell.
			var mi := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = unit.radius + 0.35
			sph.height = (unit.radius + 0.35) * 2.0
			sph.radial_segments = 24
			sph.rings = 12
			mi.mesh = sph
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := ShaderMaterial.new()
			m.shader = AbilityFx.BUBBLE_SHADER
			m.set_shader_parameter("color", c)
			m.set_shader_parameter("alpha", 0.55)
			m.set_shader_parameter("hex", 0.8)
			m.set_shader_parameter("power", 3.0)
			mi.material_override = m
			mi.position = Vector3(0, 0.95 * sc, 0)
			n.add_child(mi)
		"burn":
			_emit(n, {"tex": "dot", "col": c, "box": Vector3(0.3 * sc, 0.5 * sc, 0.3 * sc), "pos": chest, "amount": 28,
				"life": 0.7, "speed": 0.8, "dir": Vector3.UP, "gravity": Vector3(0, 1.5, 0), "size": 0.38, "world": true})
			_emit(n, {"tex": "spark", "col": Color("FFD060"), "box": Vector3(0.3, 0.4, 0.3) * sc, "pos": chest, "amount": 10,
				"life": 0.5, "speed": 1.6, "dir": Vector3.UP, "spread": 25.0, "size": 0.09, "world": true})
			_emit(n, {"tex": "smoke", "col": Color(0.12, 0.08, 0.06, 0.55), "add": false, "box": Vector3(0.25, 0.2, 0.25) * sc,
				"pos": chest + Vector3(0, 0.5, 0), "amount": 8, "life": 1.2, "speed": 0.7, "dir": Vector3.UP, "size": 0.55, "grow": 2.0, "world": true})
		"wounds":
			# Broken crosses sinking: healing is cut.
			_emit(n, {"tex": "plus", "col": c, "box": Vector3(0.4 * sc, 0.2, 0.4 * sc), "pos": head, "amount": 7,
				"life": 1.2, "speed": 0.3, "dir": Vector3.DOWN, "gravity": Vector3(0, -0.8, 0), "size": 0.36, "spin": true})
		"jammed":
			# Glitch pixels flickering around the body, and a spinning static ring.
			_emit(n, {"tex": "square", "col": c, "box": Vector3(0.45, 0.6, 0.45) * sc, "pos": chest, "amount": 18,
				"life": 0.18, "speed": 0.0, "size": 0.22})
			_emit(n, {"tex": "bolt", "col": c.lightened(0.3), "ring": [0.7 * sc, 0.75 * sc], "pos": Vector3(0, 0.3, 0),
				"amount": 8, "life": 0.15, "speed": 0.0, "size": 0.5, "spin": true})
		"haste":
			# Chevrons and streaks left behind at the feet.
			_emit(n, {"tex": "chevron", "col": c, "box": Vector3(0.3, 0.05, 0.3) * sc, "pos": Vector3(0, 0.2, 0), "amount": 12,
				"life": 0.6, "speed": 0.3, "dir": Vector3.UP, "size": 0.5, "world": true})
			_emit(n, {"tex": "spark", "col": c.lightened(0.2), "box": Vector3(0.3, 0.5, 0.3) * sc, "pos": chest, "amount": 16,
				"life": 0.4, "speed": 0.1, "size": 0.1, "world": true})
		"revealed":
			# An eye over the head: the enemy can see you.
			n.add_child(AbilityFx.sprite(c, 0.8, "eye", head + Vector3(0, 0.5, 0)))
			n.add_child(Pulse.new())
		"empowered":
			# Bright sparks circling at hand height: the next attack hits harder.
			var p := _emit(n, {"tex": "spark", "col": c, "ring": [0.55 * sc, 0.6 * sc], "pos": chest, "amount": 20,
				"life": 0.5, "speed": 0.0, "size": 0.15})
			p.tangential_accel_min = 9.0
			p.tangential_accel_max = 9.0
		"amplified":
			_emit(n, {"tex": "ring", "col": c, "pos": Vector3(0, 0.2, 0), "amount": 4, "life": 1.0, "speed": 1.6,
				"dir": Vector3.UP, "spread": 0.0, "size": 1.4 * sc})
		"guarded":
			var p := _emit(n, {"tex": "hex", "col": c, "ring": [0.7 * sc, 0.75 * sc], "pos": chest, "amount": 6,
				"life": 1.2, "speed": 0.0, "size": 0.38})
			p.tangential_accel_min = 2.5
			p.tangential_accel_max = 2.5
			p.scale_amount_curve = null
		"immune":
			# A white ring spinning at the feet with glints rising: nothing sticks.
			var spin := AbilityFx.Spin.new()
			spin.rate = 4.0
			n.add_child(spin)
			var ring := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = unit.radius + 0.3
			t.outer_radius = unit.radius + 0.38
			ring.mesh = t
			ring.material_override = DarkRelay.glow_mat(c, 2.5)
			ring.position.y = 0.1
			ring.scale.y = 0.2
			spin.add_child(ring)
			_emit(n, {"tex": "spark", "col": c, "ring": [0.5 * sc, 0.6 * sc], "pos": Vector3(0, 0.1, 0), "amount": 14,
				"life": 0.6, "speed": 2.0, "dir": Vector3.UP, "spread": 5.0, "size": 0.1})
		"regen":
			_emit(n, {"tex": "plus", "col": c, "box": Vector3(0.4, 0.3, 0.4) * sc, "pos": chest, "amount": 12, "life": 1.0,
				"speed": 0.8, "dir": Vector3.UP, "size": 0.5})
		"leashed":
			# A loop of tether line cinched round the waist, with amber links
			# slowly turning: stray too far and it snaps.
			var spin := AbilityFx.Spin.new()
			spin.rate = 1.6
			n.add_child(spin)
			var loop := MeshInstance3D.new()
			var lt := TorusMesh.new()
			lt.inner_radius = unit.radius + 0.12
			lt.outer_radius = unit.radius + 0.18
			loop.mesh = lt
			loop.material_override = DarkRelay.glow_mat(c, 2.2)
			loop.position.y = 0.9 * sc
			loop.scale.y = 0.35
			spin.add_child(loop)
			_emit(n, {"tex": "ring", "col": c.lightened(0.2), "ring": [0.5 * sc, 0.55 * sc], "pos": Vector3(0, 0.9 * sc, 0),
				"amount": 8, "life": 0.8, "speed": 0.0, "size": 0.16})
		"blinded":
			_emit(n, {"tex": "smoke", "col": Color(c, 0.7), "sphere": 0.4 * sc, "pos": chest, "amount": 10,
				"life": 1.4, "speed": 0.2, "size": 0.8, "grow": 1.6})
		"dissonant":
			# Chorus's next chord hurts: a pink ring on the floor as wide as
			# Dissonance reaches, pulsing, with sour notes jittering around her.
			var reach := 1.4 * sc
			var d = unit.get("data")
			if d != null and d.passive != null and d.passive.alternate_radius > 0.0:
				reach = d.passive.alternate_radius
			_emit(n, {"tex": "ring", "col": Color(c, 0.45), "pos": Vector3(0, 0.07, 0), "amount": 2, "life": 1.1,
				"speed": 0.0, "size": reach * 2.0})
			_emit(n, {"tex": "dot", "col": c, "ring": [0.55 * sc, 0.65 * sc], "pos": chest, "amount": 8,
				"life": 0.5, "speed": 0.4, "spread": 180.0, "size": 0.12})
		"charged":
			# Coil's Polarity at 5 charges: violet-white sparks crackle up and
			# down both arms and a thin arc ring hums around the waist.
			var p := _emit(n, {"tex": "spark", "col": c, "ring": [0.35 * sc, 0.5 * sc], "pos": chest, "amount": 18,
				"life": 0.25, "speed": 1.4, "spread": 180.0, "size": 0.14})
			p.tangential_accel_min = 14.0
			p.tangential_accel_max = 14.0
			_emit(n, {"tex": "bolt", "col": Color(c.lightened(0.3), 0.9), "sphere": 0.45 * sc, "pos": chest, "amount": 6,
				"life": 0.12, "speed": 0.0, "size": 0.3})
			_emit(n, {"tex": "ring", "col": Color(c, 0.5), "pos": Vector3(0, 0.9 * sc, 0), "amount": 3, "life": 0.4,
				"speed": 0.0, "size": 1.2 * sc})
		"rooted":
			# Sand-gold cargo straps cinched round the ankles, a heavy ring
			# pressed into the floor and dust settling: can't walk or dash.
			var p := _emit(n, {"tex": "link", "col": c, "ring": [0.4 * sc, 0.45 * sc], "pos": Vector3(0, 0.3 * sc, 0),
				"amount": 10, "life": 0.7, "speed": 0.0, "size": 0.26})
			p.tangential_accel_min = -2.0
			p.tangential_accel_max = -2.0
			_emit(n, {"tex": "ring", "col": Color(c, 0.85), "pos": Vector3(0, 0.05, 0), "amount": 2, "life": 0.8,
				"speed": 0.0, "size": 0.9 * sc})
			_emit(n, {"tex": "smoke", "col": Color(c.darkened(0.4), 0.45), "ring": [0.3 * sc, 0.5 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 6, "life": 0.9, "speed": 0.1, "dir": Vector3.DOWN, "size": 0.45})
		"airborne":
			# Thrown into the air: the body hops up and drops back, over a
			# pale ring of kicked-up dust with streaks rushing past.
			_emit(n, {"tex": "ring", "col": Color(c, 0.6), "pos": Vector3(0, 0.05, 0), "amount": 2, "life": 0.6,
				"speed": 0.0, "size": 1.3 * sc, "grow_out": true})
			_emit(n, {"tex": "smoke", "col": Color(c.darkened(0.5), 0.4), "ring": [0.4 * sc, 0.6 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 8, "life": 0.7, "speed": 0.8, "dir": Vector3.UP, "spread": 40.0, "size": 0.5})
			_emit(n, {"tex": "spark", "col": c, "box": Vector3(0.3, 0.6, 0.3) * sc, "pos": chest, "amount": 8,
				"life": 0.4, "speed": 2.5, "dir": Vector3.DOWN, "size": 0.14})
			n.add_child(Lift.new())
	return n


func _emit(parent: Node3D, s: Dictionary) -> CPUParticles3D:
	return AbilityFx.particles(parent, s)


## Lifts the unit's model while its status is on (airborne) and sets it
## back down when it ends. Presentation only.
class Lift extends Node:
	var _t := 0.0
	var _was_on := false

	func _process(delta: float) -> void:
		var st := get_parent()
		var sfx: Node = st.get_parent() if st != null else null
		var u = sfx.get("unit") if sfx != null else null
		if u == null or not is_instance_valid(u):
			return
		var m = u.get("model")
		if m == null or not is_instance_valid(m):
			return
		var on: bool = st.get_meta("on", false)
		if on:
			_t += delta
			# Up fast and back down over about a second.
			m.position.y = 1.1 * sin(clampf(_t / 0.9, 0.0, 1.0) * PI)
			_was_on = true
		elif _was_on:
			_was_on = false
			_t = 0.0
			m.position.y = 0.0


## Gently pulses its sibling sprites (silence, revealed) so they catch the eye.
class Pulse extends Node:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var k := 1.0 + 0.12 * sin(_t * 6.0)
		for c in get_parent().get_children():
			if c is MeshInstance3D:
				c.scale = Vector3.ONE * k
