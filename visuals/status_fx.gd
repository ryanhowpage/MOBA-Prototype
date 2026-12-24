class_name StatusFx
extends Node3D
## Lasting status effects drawn on a unit for as long as they last: stun,
## slow, silence, stasis, shield, burn, wounds, jammed (deals less, takes
## more), haste, revealed, empowered, amplified, guarded, crowd-control
## immunity (System Purge), healing over time, blinded wards, leashed
## (Safety Tether), and for pets and their prey: frenzied (Solar Flare),
## hunted (Binary Lock) and enlarged (Red Giant), and Chorus's next chord
## being Dissonance (a pink ring as wide as it reaches), and rooted (Ballast
## Plating: cargo straps pinning the feet), and airborne (knocked up by
## Anchor Drop: thrown into the air over a dust ring). Each has its
## own look. Presentation only: it reads the unit's state and
## never changes it.
##
## FxDirector adds one to every unit that can carry a status. Online, the
## server packs the statuses the snapshot didn't already carry into its unit
## flags (extra_flags) and clients unpack them (apply_extra_flags), so a
## puppet shows exactly what the server's unit has.

## Every status this draws, in drawing order. Roadmap Voyagers: Causality
## Loop replaying Tachyon's attacks (looping), Quasar's full core (fed), and
## Solstice's Night and dual stances (night, dual).
const IDS := ["stun", "slow", "silence", "stasis", "shield", "burn", "wounds", "jammed", "haste",
	"revealed", "empowered", "amplified", "guarded", "immune", "regen", "blinded", "leashed",
	"sight_capped", "grounded", "shredded", "marked",
	"frenzied", "hunted", "enlarged", "flocked", "scattered", "dissonant", "rooted", "airborne", "spellblade", "charged"]

## Statuses that come in stacks: MarkFx draws them, with their count.
const MARKS := ["flocked", "shredded"]

## Looks made of solid pieces, which snap into place.
const SOLID := ["stun", "slow", "rooted", "haste", "grounded"]

## Statuses that also hang a sign beside the body (SignRack): status -> [the
## MarkMesh picture, 1 for what the unit suffers (right) or -1 for what helps
## it (left)], the most important first.
const SIGNS := {
	"silence": ["mute", 1],
	"marked": ["cross", 1],
	"revealed": ["eye", 1],
	"sight_capped": ["blind_eye", 1],
	"wounds": ["noheal", 1],
	"amplified": ["blade", -1],
}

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
## The BETA Voyagers' statuses (protocol 36+): Hush, Wane, Crucible, Spall
## and Vigil use bits 23-26.
const FLAG_SIGHT_CAPPED := 1 << 23
const FLAG_GROUNDED := 1 << 24
const FLAG_SHREDDED := 1 << 25
const FLAG_MARKED := 1 << 26
## A puppet only knows a sight cap is on, not how tight: fog is drawn at this.
const PUPPET_SIGHT_CAP := 4.0
## Pets (Goobler's Pickler) use bits 27-29.
const FLAG_FRENZIED := 1 << 27
const FLAG_HUNTED := 1 << 28
const FLAG_ENLARGED := 1 << 29
## Corvid: Flock Mark drones on a unit, and Corvid scattered into her flock.
## Bit 31 is the last one the u32 snapshot field holds.
const FLAG_FLOCKED := 1 << 30
const FLAG_SCATTERED := 1 << 31

## Colors, one per status, picked to stay apart from each other and from the
## team colors.
const COLORS := {
	"stun": Color("FFE04A"),
	"slow": Color("3FD6E8"),
	"silence": Color("B07CFF"),
	"stasis": Color("FFD873"),
	"shield": Color("DDF3FF"),
	"burn": Color("FF9E1F"),
	"wounds": Color("B3125B"),
	"jammed": Color("FF3FD0"),
	"haste": Color("6CFFD0"),
	"revealed": Color("FFBE3D"),
	"empowered": Color("FFF2B0"),
	"amplified": Color("FF7AD9"),
	"guarded": Color("6FFFF5"),
	"immune": Color("FFFFFF"),
	"regen": Color("5CFFD6"),
	"blinded": Color("8A90B8"),
	"leashed": Color("FFB347"),
	"sight_capped": Color("5B3FD0"),
	"grounded": Color("FFDB3C"),
	"shredded": Color("C9A6FF"),
	"marked": Color("E8ECF4"),
	"frenzied": Color("FFC93C"),
	"hunted": Color("FF4F9F"),
	"enlarged": Color("FFD13A"),
	"flocked": Color("2B2F3A"),
	"scattered": Color("101218"),
	"dissonant": Color("FF73B3"),
	"rooted": Color("D9C27A"),
	"airborne": Color("9FF9FF"),
	"spellblade": Color("B39CFF"),
	"charged": Color("E9B8FF"),
}

var unit: Node3D
var _fx := {}
var _on := {}
var _sample := {}
## The unit's stacking marks (visuals/mark_fx.gd), from its first one on.
var _marks: MarkFx
var _signs: SignRack
const NPC_INTERVAL := 1.0 / 12.0
const MARK_INTERVAL := 0.05
static var _phase := 0
var _interval := 0.0
var _until_scan := 0.0
var _until_marks := 0.0


static func for_unit(u: Node3D) -> StatusFx:
	var s := StatusFx.new()
	s.name = "StatusFx"
	s.unit = u
	if u is Minion or u is Monster:
		s._interval = NPC_INTERVAL
		# A stride coprime with 17 spreads even a single small wave across the interval.
		s._until_scan = NPC_INTERVAL * _phase / 17.0
		_phase = (_phase + 7) % 17
	return s


func _process(delta: float) -> void:
	if unit == null or not is_instance_valid(unit):
		queue_free()
		return
	if _interval > 0.0 and Engine.time_scale > 0.0:
		_until_scan -= delta / Engine.time_scale
		if _until_scan > 0.0:
			return
		_until_scan = _interval - fposmod(-_until_scan, _interval)
	StatusFx.active(unit, _sample)
	# Counts change with hits, not frames: twenty looks a second are plenty.
	_until_marks -= maxf(delta, _interval)
	if _until_marks <= 0.0 or _sample != _on:
		_until_marks = MARK_INTERVAL
		var marks := MarkFx.shown(unit)
		if _marks == null and not marks.is_empty():
			_marks = MarkFx.for_unit(unit)
			add_child(_marks)
		if _marks != null:
			_marks.show_marks(marks)
		_hang_signs(MarkFx.signs(marks))
	if _sample == _on:
		return
	for id in IDS:
		if id in MARKS:
			continue
		var want: bool = _sample.has(id)
		if want == _on.get(id, false):
			continue
		if want and not _fx.has(id):
			_fx[id] = _build(id)
		if _fx.has(id):
			_show(_fx[id], want)
		if want and (unit is Champion) and Audio.STATUS_HITS.has(id):
			Audio.play_status(id, unit, unit.global_position)
	var previous := _on
	_on = _sample
	_sample = previous


## Hangs the signs of the statuses in _sample and of `marks` (MarkFx.signs).
func _hang_signs(marks: Array) -> void:
	var list := []
	for id in SIGNS:
		if _sample.has(id):
			list.append([id, SIGNS[id][0], SIGNS[id][1], COLORS[id], MarkFx.LASTS])
	list.append_array(marks)
	if _signs == null:
		if list.is_empty():
			return
		_signs = SignRack.for_unit(unit)
		add_child(_signs)
	elif list.is_empty() and _signs.bare():
		return
	_signs.show_signs(list)


## The statuses `u` has right now, as {id: true}.
static func active(u, on: Dictionary = {}) -> Dictionary:
	on.clear()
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
	# Vigil's Fixation charge. Puppets learn it from the passive's effect
	# events (FxDirector.play keeps a "spellblade_until" match time on them).
	if _num(u, "spellblade_time") > 0.0 or (u.has_meta("spellblade_until") and float(u.get_meta("spellblade_until")) > Game.match_time):
		on["spellblade"] = true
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
	if _num(u, "sight_cap_time") > 0.0:
		on["sight_capped"] = true
	if _num(u, "grounded_time") > 0.0:
		on["grounded"] = true
	if _num(u, "shred_time") > 0.0:
		on["shredded"] = true
	if _num(u, "mark_time") > 0.0:
		on["marked"] = true
	if _num(u, "flock_stacks") > 0.0:
		on["flocked"] = true
	if _num(u, "scatter_time") > 0.0:
		on["scattered"] = true
	if _num(u, "frenzy_time") > 0.0:
		on["frenzied"] = true
	if _num(u, "hunted_time") > 0.0:
		on["hunted"] = true
	if _num(u, "grow_time") > 0.0:
		on["enlarged"] = true
	# Chorus: her next chord is Dissonance (it hurts enemies close to her).
	# Online, puppets learn this from her passive's effect events.
	if u.get("passive_alternate") == true:
		on["dissonant"] = true
	# Rooted is a match time, so puppets show it from the "rooted" effect event.
	if _num(u, "root_until") > Game.match_time:
		on["rooted"] = true
	# Airborne too: puppets show it from the "knocked_up" effect event.
	if _num(u, "airborne_until") > Game.match_time:
		on["airborne"] = true
	# Coil's Polarity at full charges: every attack shocks the crowd.
	# Puppets (online): from FLAG_CHARGED, and the passive's effect events.
	if _num(u, "passive_stacks") >= float(stack_cap(u)) or _num(u, "charged_until") > Game.match_time:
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
			["sight_capped", FLAG_SIGHT_CAPPED], ["grounded", FLAG_GROUNDED], ["shredded", FLAG_SHREDDED],
			["marked", FLAG_MARKED], ["charged", FLAG_CHARGED],
			["frenzied", FLAG_FRENZIED], ["hunted", FLAG_HUNTED], ["enlarged", FLAG_ENLARGED],
			["flocked", FLAG_FLOCKED], ["scattered", FLAG_SCATTERED]]:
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
	u.sight_cap_time = 1.0 if flags & FLAG_SIGHT_CAPPED else 0.0
	u.sight_cap = PUPPET_SIGHT_CAP
	u.grounded_time = 1.0 if flags & FLAG_GROUNDED else 0.0
	u.shred_time = 1.0 if flags & FLAG_SHREDDED else 0.0
	u.shred_stacks = 1 if flags & FLAG_SHREDDED else 0
	u.mark_time = 1.0 if flags & FLAG_MARKED else 0.0
	u.hunted_time = 1.0 if flags & FLAG_HUNTED else 0.0
	u.flock_stacks = 1 if flags & FLAG_FLOCKED else 0
	u.scatter_time = 1.0 if flags & FLAG_SCATTERED else 0.0
	if u is Pet:
		u.frenzy_time = 1.0 if flags & FLAG_FRENZIED else 0.0
		u.grow_time = 1.0 if flags & FLAG_ENLARGED else 0.0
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
	if on and n.name in SOLID:
		# Solid pieces snap into place.
		n.scale = Vector3(1.5, 0.05, 1.5)
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if n.name == "scattered" and unit != null and is_instance_valid(unit):
		# Scatter: the body is gone, only the flock shows.
		var m = unit.get("model")
		if m != null and is_instance_valid(m):
			m.visible = not on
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
			# Gold stars reeling round the head, just under the health bar, and
			# sparks jumping between them. The far side dips so the bar stays clear.
			var tilt := Node3D.new()
			tilt.position = Vector3(0, minf(1.55 * sc, top - 1.05), 0)
			tilt.rotation.x = 0.42
			n.add_child(tilt)
			var spin := AbilityFx.Spin.new()
			spin.rate = 4.2
			tilt.add_child(spin)
			var at := []
			for i in 4:
				var a := TAU * i / 4.0
				at.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.46 * sc), Vector3(sin(a), 0, cos(a)) * 0.74 * sc))
			spin.add_child(MarkFx.pieces("star", at, Color("C98A12"), Color("FFE98A"), c, {"glow": 1.1, "face": 1.0, "rim": 0.1}))
			_emit(n, {"tex": "bolt", "col": c.lightened(0.35), "ring": [0.66 * sc, 0.72 * sc], "pos": tilt.position, "amount": 5,
				"life": 0.14, "speed": 0.0, "size": 0.30, "spin": true})
		"slow":
			# Thick cyan gel clinging to the feet, and drips dragging behind.
			var at := []
			for i in 7:
				var a := TAU * (i + 0.4 * RiseFx.odd(i)) / 7.0
				var big := (0.34 + 0.20 * RiseFx.odd(i + 3)) * sc
				at.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(big, big * 1.1, big)), Vector3(sin(a), 0, cos(a)) * (0.42 + 0.16 * RiseFx.odd(i + 9)) * sc))
			n.add_child(MarkFx.pieces("glob", at, c.lightened(0.1), c.lightened(0.7), c, {"glow": 1.5, "rim": 0.6, "rough": 0.45, "flap": 0.10, "flap_rate": 3.0}))
			_emit(n, {"tex": "dot", "col": c, "ring": [0.35 * sc, 0.6 * sc], "pos": Vector3(0, 0.12, 0), "amount": 12,
				"life": 0.9, "speed": 0.1, "gravity": Vector3(0, -0.1, 0), "size": 0.24, "world": true})
		"silence":
			# No abilities: the crossed-out speaker hangs in SIGNS.
			_emit(n, {"tex": "ring", "col": Color(c, 0.8), "pos": Vector3(0, 1.45 * sc, 0), "amount": 2, "life": 0.7,
				"speed": 0.0, "size": 0.45})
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
			_emit(n, {"tex": "plus", "col": c, "box": Vector3(0.4 * sc, 0.2, 0.4 * sc), "pos": chest + Vector3(0, 0.3 * sc, 0), "amount": 8,
				"life": 1.2, "speed": 0.3, "dir": Vector3.DOWN, "gravity": Vector3(0, -0.8, 0), "size": 0.36, "spin": true})
		"jammed":
			# Glitch pixels flickering around the body, and a spinning static ring.
			_emit(n, {"tex": "square", "col": c, "box": Vector3(0.45, 0.6, 0.45) * sc, "pos": chest, "amount": 18,
				"life": 0.18, "speed": 0.0, "size": 0.22})
			_emit(n, {"tex": "bolt", "col": c.lightened(0.3), "ring": [0.7 * sc, 0.75 * sc], "pos": Vector3(0, 0.3, 0),
				"amount": 8, "life": 0.15, "speed": 0.0, "size": 0.5, "spin": true})
		"haste":
			# Little wings beating at the ankles, and streaks left behind.
			var wings := []
			for side: float in [1.0, -1.0]:
				for back: float in [0.0, 1.0]:
					wings.append(Transform3D(Basis(Vector3.UP, (0.5 + back * 0.9) * side + (PI if side > 0.0 else 0.0)).scaled(Vector3.ONE * (0.62 - 0.12 * back) * sc),
						Vector3((unit.radius * 0.55 + 0.05) * side, 0.16 * sc, 0.12 - 0.25 * back)))
			n.add_child(MarkFx.pieces("wing", wings, c.darkened(0.45), c.lightened(0.6), c, {"glow": 0.9, "rim": 0.1, "flap": 0.16, "flap_rate": 13.0}))
			_emit(n, {"tex": "spark", "col": c.lightened(0.2), "box": Vector3(0.3, 0.3, 0.3) * sc, "pos": Vector3(0, 0.3 * sc, 0), "amount": 16,
				"life": 0.45, "speed": 0.1, "size": 0.14, "world": true})
		"revealed":
			# The enemy can see you: sweeping motes under the eye in SIGNS.
			_emit(n, {"tex": "ring", "col": Color(c, 0.6), "pos": Vector3(0, 0.08, 0), "amount": 2, "life": 1.2,
				"speed": 0.0, "size": 1.3 * sc, "grow_out": true})
		"empowered":
			# Bright sparks circling at hand height: the next attack hits harder.
			var p := _emit(n, {"tex": "spark", "col": c, "ring": [0.55 * sc, 0.6 * sc], "pos": chest, "amount": 20,
				"life": 0.5, "speed": 0.0, "size": 0.24})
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
		"frenzied":
			# Solar Flare: a pulsing golden corona round the body, flares licking up.
			var pulse := MeshInstance3D.new()
			var pt := TorusMesh.new()
			pt.inner_radius = unit.radius + 0.05
			pt.outer_radius = unit.radius + 0.16
			pulse.mesh = pt
			pulse.material_override = DarkRelay.glow_mat(c, 3.0)
			pulse.position.y = 0.55 * sc
			pulse.scale.y = 0.3
			n.add_child(pulse)
			_emit(n, {"tex": "spark", "col": c, "ring": [0.35 * sc, 0.45 * sc], "pos": Vector3(0, 0.4 * sc, 0), "amount": 16,
				"life": 0.5, "speed": 1.6, "dir": Vector3.UP, "spread": 12.0, "size": 0.22})
		"hunted":
			# Binary Lock: two crimson reticle rings orbit the target in step.
			var spin := AbilityFx.Spin.new()
			spin.rate = -2.4
			n.add_child(spin)
			for i in 2:
				var r := MeshInstance3D.new()
				var rt := TorusMesh.new()
				rt.inner_radius = 0.16
				rt.outer_radius = 0.21
				r.mesh = rt
				r.material_override = DarkRelay.glow_mat(c, 2.6)
				var ang := PI * i
				r.position = Vector3(cos(ang) * (unit.radius + 0.35), 1.6 * sc, sin(ang) * (unit.radius + 0.35))
				r.rotation_degrees.x = 90.0
				spin.add_child(r)
			_emit(n, {"tex": "ring", "col": c, "ring": [0.3 * sc, 0.32 * sc], "pos": Vector3(0, 0.05, 0), "amount": 6,
				"life": 0.9, "speed": 0.0, "size": 0.5})
		"scattered":
			# Scatter: a tight cloud of dark drones where the body was.
			var spin := AbilityFx.Spin.new()
			spin.rate = 6.0
			n.add_child(spin)
			for i in 10:
				var dr := KitProps.build("corvid_drone", Color(1.0, 0.3, 0.62), Game.team_color(unit.team))
				var ang := TAU * i / 10.0
				var rr := 0.35 + 0.25 * float(i % 3)
				dr.scale = Vector3.ONE * 0.85
				dr.position = Vector3(cos(ang) * rr, (0.5 + 0.35 * float(i % 4)) * sc, sin(ang) * rr)
				dr.rotation = Vector3(0, PI - ang, -0.35)
				spin.add_child(dr)
			_emit(n, {"tex": "smoke", "col": Color(0.1, 0.1, 0.14, 0.5), "sphere": 0.6 * sc, "pos": chest, "amount": 10,
				"life": 0.5, "speed": 0.8, "size": 0.5})
		"enlarged":
			# Red Giant: a slow red-orange heat haze rising off the body.
			_emit(n, {"tex": "smoke", "col": Color(c, 0.55), "sphere": 0.5 * sc, "pos": chest, "amount": 12,
				"life": 1.2, "speed": 0.6, "dir": Vector3.UP, "size": 0.7, "grow": 1.8})
			_emit(n, {"tex": "spark", "col": c.lightened(0.25), "ring": [0.6 * sc, 0.7 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 12, "life": 0.7, "speed": 1.2, "dir": Vector3.UP, "spread": 20.0, "size": 0.12})
		"blinded":
			_emit(n, {"tex": "smoke", "col": Color(c, 0.7), "sphere": 0.4 * sc, "pos": chest, "amount": 10,
				"life": 1.4, "speed": 0.2, "size": 0.8, "grow": 1.6})
		"sight_capped":
			# Dark violet motes drifting close around the head: the dark closes in.
			var p := _emit(n, {"tex": "dot", "col": c, "ring": [0.35 * sc, 0.45 * sc], "pos": head, "amount": 12,
				"life": 1.2, "speed": 0.05, "size": 0.16})
			p.tangential_accel_min = 1.5
			p.tangential_accel_max = 1.5
		"grounded":
			# A cast iron weight dragging on a short chain: no dashing.
			n.add_child(MarkFx.pieces("weight", [Transform3D(Basis.from_scale(Vector3.ONE * 0.62 * sc), Vector3(0.62, 0.0, 0.62) * (unit.radius + 0.45 * sc))],
				Color("23252C"), Color("6E7280"), c, {"glow": 0.12, "rim": 0.12}))
			n.add_child(MarkFx.pieces("chain", [Transform3D(Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(Vector3(1.5 * sc, 1.5 * sc, (unit.radius + 0.45 * sc) * 0.88)),
				Vector3(0.62, 0.22 * sc, 0.62) * Vector3(unit.radius + 0.45 * sc, 1.6, unit.radius + 0.45 * sc))], Color("4A443A"), Color("E8D28A"), c, {"glow": 0.7, "rim": 0.1}))
			_emit(n, {"tex": "ring", "col": Color(c, 0.7), "pos": Vector3(0, 0.06, 0), "amount": 2, "life": 1.0,
				"speed": 0.0, "size": 1.2 * sc})
		"marked":
			# Vigil has chosen you: cold glints close in under the crosshair.
			_emit(n, {"tex": "spark", "col": c, "ring": [0.9 * sc, 1.0 * sc], "pos": Vector3(0, 0.2, 0), "amount": 10,
				"life": 0.6, "speed": 0.0, "size": 0.18, "radial": -4.0})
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
			# Four steel claws bite the deck round the feet and haul their chains
			# tight: can't walk or dash.
			var claws := []
			var chains := []
			for i in 4:
				var a := TAU * (i + 0.5) / 4.0
				var turn := Basis(Vector3.UP, a)
				var far: float = unit.radius + 0.42 * sc
				claws.append(Transform3D(turn.scaled(Vector3.ONE) * Basis.from_scale(Vector3(0.62, 0.62, 0.62) * sc), Vector3(sin(a), 0, cos(a)) * far))
				chains.append(Transform3D(turn * Basis.from_scale(Vector3(1.5 * sc, 1.5 * sc, far)), Vector3(sin(a) * far, 0.26 * sc, cos(a) * far)))
			n.add_child(MarkFx.pieces("claw", claws, Color("3D3A38"), Color("C9A95A"), c, {"glow": 1.3, "rim": 0.1}))
			n.add_child(MarkFx.pieces("chain", chains, Color("4A443A"), Color("E8D28A"), c, {"glow": 0.9, "rim": 0.1}))
			_emit(n, {"tex": "smoke", "col": Color(c.darkened(0.4), 0.35), "ring": [0.5 * sc, 0.9 * sc], "pos": Vector3(0, 0.1, 0),
				"amount": 6, "life": 0.9, "speed": 0.1, "size": 0.4})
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
		"spellblade":
			# Fixation charged: violet glass shards orbit the arm and a blade
			# of light hangs off the hand, so everyone sees the next hit is loaded.
			var p := _emit(n, {"tex": "shard", "col": c, "ring": [0.45 * sc, 0.5 * sc], "pos": chest, "amount": 10,
				"life": 0.7, "speed": 0.0, "size": 0.2})
			p.tangential_accel_min = 7.0
			p.tangential_accel_max = 7.0
			_emit(n, {"tex": "flake", "col": Color(1, 1, 1, 0.8), "box": Vector3(0.12, 0.35, 0.12) * sc,
				"pos": chest + Vector3(0.45 * sc, -0.2 * sc, 0), "amount": 8, "life": 0.4, "speed": 0.2, "size": 0.12})
		"dissonant":
			# Chorus's next chord hurts: a pink ring on the floor as wide as
			# Dissonance reaches, pulsing, with sour notes jittering around her.
			var reach := 1.4 * sc
			var d = unit.get("data")
			if d != null and d.passive != null and d.passive.alternate_radius > 0.0:
				reach = d.passive.alternate_radius
			n.add_child(ReachRing.make(c, reach))
			_emit(n, {"tex": "dot", "col": c, "ring": [0.55 * sc, 0.65 * sc], "pos": chest, "amount": 8,
				"life": 0.5, "speed": 0.4, "spread": 180.0, "size": 0.12})
			n.add_child(Pulse.new())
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


## Parsec Jump: flies the unit's model up out of sight while the status is
## on and drops it back when it ends. Presentation only.
class Launch extends Node:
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
			m.position.y = 14.0 * ease(clampf(_t / 0.45, 0.0, 1.0), 0.4)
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


## A thin, crisp ring on the floor at exactly the reach a status has. The line
## stays put, so it can be read as a border; `roll` adds two fainter lines that
## travel out to it (1) or close in from it (-1).
class ReachRing extends Node3D:
	const SEGMENTS := 96
	const PERIOD := 1.6
	## The line's profile, in meters from its middle: ink, color, color, ink.
	const PROFILE := [[-0.13, 0.0], [-0.075, 0.55], [-0.045, 1.0], [0.045, 1.0], [0.075, 0.55], [0.13, 0.0]]
	var _roll := 0.0
	var _t := 0.0
	var _rollers := []

	static func make(c: Color, reach: float, roll := 0.0) -> ReachRing:
		var r := ReachRing.new()
		r.name = "ReachRing"
		r.position.y = 0.08
		r._roll = roll
		r._line(c, reach, 0.8)
		if roll != 0.0:
			for i in 2:
				r._rollers.append(r._line(c, reach, 0.4))
		return r

	func _line(c: Color, reach: float, alpha: float) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = _hoop(reach)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = Color(c, alpha)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("alpha", alpha)
		add_child(mi)
		return mi

	static func _hoop(reach: float) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in SEGMENTS + 1:
			var a := TAU * i / SEGMENTS
			for p in PROFILE:
				# The edges are ink, so the line reads on a pale deck too.
				var lit: float = 1.0 if p[1] == 1.0 else 0.0
				st.set_color(Color(lit, lit, lit, p[1]))
				st.add_vertex(Vector3(sin(a), 0, cos(a)) * (reach + p[0]))
		var n := PROFILE.size()
		for i in SEGMENTS:
			for j in n - 1:
				var v := i * n + j
				for k in [v, v + 1, v + n, v + 1, v + n + 1, v + n]:
					st.add_index(k)
		return st.commit()

	func _process(delta: float) -> void:
		_t += delta
		for i in _rollers.size():
			var k := fposmod(_t / PERIOD + 0.5 * i, 1.0)
			var out := k if _roll > 0.0 else 1.0 - k
			var mi: MeshInstance3D = _rollers[i]
			mi.scale = Vector3.ONE * maxf(out, 0.02)
			mi.material_override.albedo_color.a = float(mi.get_meta("alpha")) * sin(PI * k)
