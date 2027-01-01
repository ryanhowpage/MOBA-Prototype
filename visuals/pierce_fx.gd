class_name PierceFx
extends RefCounted
## What a skillshot that flies through its targets looks like. A shot that
## pierces thanks to a talent wears more than its usual head (dress): a needle
## of light drilling ahead, shock hoops swept back off it, a long wake, and one
## thing of its Voyager's own (FORMS). It is all drawn in the shot's recipe
## colors, so it follows every skin. And any shot that pierces, by talent or
## not, bursts out of the far side of each enemy it goes through (Punch).

## Recipe key -> [what its talent adds, how big].
const FORMS := {
	"beepis:Q": ["rails", 1.0],      # Quick Reload: rail coils it is still riding
	"chorus:E": ["ripples", 1.0],    # Distortion: feedback ringing out sideways
	"comet:Q": ["shards", 1.0],      # Hailstorm: a crown of hail
	"crucible:E": ["blades", 1.0],   # Through and Through: quenched glass drill
	"flashpoint:W": ["jet", 1.0],    # Superheated Bolt: a white-hot torch
	"ion:Q": ["bolts", 1.0],         # Arc Chain: lightning wound round its path
	"kite:Q": ["wings", 1.0],        # Piercing Volley: one long wedge of light
	"lodestar:Q": ["twin", 1.0],     # Twin Line: the second star on the line
	"lumen:Q": ["prism", 1.0],       # Prism Glint: the light split in a fan
	"rime:Q": ["shards", 1.35],      # Glacial Lance: a longer, barbed lance
	"strafe:E": ["rails", 0.8],      # Bolt Cutter: both rounds bored through
	"vesper:Q": ["rails", 1.3],      # Rail Pierce: a full rail discharge
	"vigil:E": ["blades", 1.2],      # Shard Spray: shards flying in formation
	"wane:Q": ["crescents", 1.0],    # Piercing Dark: dark blades either side
}
const LIFE := 60.0


## [outer glow, body, heart] of recipe `rec`, for the effect tools.
static func colors(rec: Dictionary) -> Array:
	return [rec.color.darkened(0.25), rec.color.lerp(rec.accent, 0.35), rec.accent.lerp(Color.WHITE, 0.6)]


## Adds the piercing look to a shot's head. +Z is the way it flies, and `w`
## how wide it is.
static func dress(look: Node3D, rec: Dictionary, w: float) -> void:
	var root := Node3D.new()
	root.name = "Pierce"
	look.add_child(root)
	w = clampf(w, 0.45, 1.1)
	var glow := colors(rec)
	var ahead := Vector3.BACK
	RayFx.light(root, glow, [
		[-ahead * w * 0.4, ahead * (w * 1.1 + 0.8), w * 0.62, 0.0],
		[-ahead * 0.1, -ahead * 5.2, w * 0.7, 0.0],
	], LIFE, {"tip": 0.95, "taper": 0.92, "flow": 16.0, "foot": 0.05, "boil": 0.4, "power": 1.25})
	var across := Basis(Vector3.RIGHT, PI / 2.0)
	var hoops := []
	for i in 3:
		var r := w * (0.62 + 0.3 * i)
		hoops.append([Transform3D(across * Basis.from_scale(Vector3(r, 1.0, r)), -ahead * (0.1 + 0.62 * i)), 0.0, 0.17 - 0.035 * i])
	StrandFx.up(root, StrandFx.hoop(), glow, hoops, LIFE, {"spin": 7.0, "wisp": 0.35, "strength": 1.25})
	var form: Array = FORMS.get(rec.key, ["rails", 1.0])
	_form(root, form[0], glow, w * float(form[1]), ahead)


static func _form(root: Node3D, form: String, glow: Array, w: float, ahead: Vector3) -> void:
	var fly := Basis(Vector3.RIGHT, PI / 2.0)
	match form:
		"rails":
			# Two spirals of charge wound back along its path.
			var coils := []
			for i in 2:
				coils.append([Transform3D(Basis(ahead, PI * i) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(w * 0.62, 3.6, w * 0.62)), ahead * 0.3), 0.0, 0.15])
			StrandFx.up(root, StrandFx.helix(3.0, 0.45), glow, coils, LIFE, {"spin": -14.0, "strength": 1.4})
		"ripples":
			var arcs := []
			for side in [-1.0, 1.0]:
				for i in 3:
					var r := w * (0.9 + 0.35 * i)
					arcs.append([Transform3D(Basis(Vector3.UP, side * PI / 2.0) * Basis.from_scale(Vector3(r, 1.0, r)), -ahead * (0.25 + 0.55 * i)), 0.0, 0.17 - 0.03 * i])
			StrandFx.up(root, StrandFx.arc(1.5), glow, arcs, LIFE, {"wriggle": 0.08, "wriggle_size": 7.0, "strength": 1.3})
		"shards", "blades":
			# A drill of crystal turning round the shot: barbs that lean back,
			# or long blades that point the way it flies.
			var barbs := form == "shards"
			var spin := AbilityFx.Spin.new()
			spin.axis = ahead
			spin.rate = 7.0 if barbs else 12.0
			root.add_child(spin)
			var pieces := []
			var n := 6 if barbs else 5
			for i in n:
				var a := TAU * i / n
				var out := Vector3(cos(a), sin(a), 0)
				var lean := 0.75 if barbs else 0.28
				var way := Basis(out.cross(ahead).normalized(), lean if not barbs else -lean) * fly
				var long := w * (1.0 if barbs else 1.35)
				var at := out * w * (0.38 if barbs else 0.55) - ahead * w * (0.2 if barbs else 0.6)
				pieces.append([Transform3D(way * Basis.from_scale(Vector3(w * 0.26, long, w * 0.26)), at), 0.0])
			pieces.append([Transform3D(fly * Basis.from_scale(Vector3(w * 0.34, w * 1.15, w * 0.34)), Vector3.ZERO), 0.0])
			RiseFx.up(spin, RiseFx.crystal(), glow[0].darkened(0.35), glow[1], pieces, LIFE, 0.7)
		"jet":
			FlameFx.light(root, glow, [[ahead * w * 0.5, w * 1.3, w * 3.2, 0.0, -ahead], [ahead * w * 0.2, w * 2.0, w * 5.2, 0.0, -ahead]], LIFE)
			RayFx.light(root, glow, [[-ahead * 0.2, ahead * (w * 1.5 + 0.5), w * 1.1, 0.0]], LIFE, {"tip": 0.9, "taper": 0.85, "flow": 20.0})
		"bolts":
			var arcs := []
			for i in 10:
				var a := TAU * i / 5.0
				var b := TAU * (i + 1) / 5.0
				arcs.append([Vector3(cos(a), sin(a), 0) * w * 0.7 + ahead * (0.5 - 0.34 * i), Vector3(cos(b), sin(b), 0) * w * 0.7 + ahead * (0.16 - 0.34 * i), w * 0.5])
			ArcFx.strike(root, glow, arcs, LIFE, 0.12)
		"wings":
			var rays := []
			for side in [-1.0, 1.0]:
				rays.append([ahead * (w + 0.35), Vector3(side * w * 1.35, 0, -w * 2.9), w * 0.4, 0.0])
				rays.append([ahead * (w * 0.4), Vector3(side * w * 1.0, 0.1, -w * 2.9), w * 0.26, 0.0])
			RayFx.light(root, glow, rays, LIFE, {"tip": 0.8, "taper": 0.6, "flow": 12.0})
		"twin", "prism":
			# Stars of light, or a prism's rays spread round the shot.
			var star := form == "twin"
			for k in (2 if star else 1):
				var spin := AbilityFx.Spin.new()
				spin.axis = ahead
				spin.rate = 5.0 if k == 0 else -5.0
				spin.position = -ahead * (0.0 if k == 0 else 1.5)
				root.add_child(spin)
				var rays := []
				var n := 4 if star else 7
				for i in n:
					var a := TAU * i / n
					var out := Vector3(cos(a), sin(a), 0)
					rays.append([out * w * 0.1, (out - ahead * (0.0 if star else 1.1)) * w * (1.9 if star else 1.5), w * (0.34 if star else 0.3), 0.0])
				RayFx.light(spin, glow, rays, LIFE, {"tip": 0.9, "taper": 0.85})
			if star:
				root.add_child(AbilityFx.sprite(Color(glow[2], 0.9), w * 1.3, "dot", -ahead * 1.5))
		"crescents":
			var arcs := []
			for i in 4:
				var r := w * (1.15 + 0.3 * (i / 2))
				arcs.append([Transform3D(Basis(ahead, PI / 2.0 * i) * Basis.from_scale(Vector3(r, 1.0, r * 1.5)), -ahead * (r * 0.9 + 0.1)), 0.0, 0.24])
			StrandFx.up(root, StrandFx.arc(1.9), glow, arcs, LIFE, {"strength": 1.5, "taper": 1.0})


## Out of the far side of an enemy the shot just went through: a jet the way it
## flies, a hoop left standing in the air and splinters of its motif.
static func burst(at: Vector3, dir: Vector3, rec: Dictionary, w: float) -> void:
	w = clampf(w, 0.45, 1.0)
	var root := AbilityFx.spawn_root(at, 0.7)
	if root == null:
		return
	var glow := colors(rec)
	var side := dir.cross(Vector3.UP).normalized()
	RayFx.light(root, glow, [
		[Vector3.ZERO, dir * (w * 1.8 + 0.7), w * 1.1, 0.0],
		[Vector3.ZERO, (dir + side * 0.45 + Vector3.UP * 0.2) * w * 1.7, w * 0.42, 0.02],
		[Vector3.ZERO, (dir - side * 0.45 + Vector3.UP * 0.12) * w * 1.7, w * 0.42, 0.02],
	], 0.26, {"tip": 0.95, "taper": 0.7, "flow": 18.0})
	RayFx.hoop(root, dir * 0.1, dir, glow[1], w * 1.25, 0.32, 0.12)
	var bits := AbilityFx.motif_spec(rec, "burst", 0.9)
	bits["dir"] = dir
	bits["spread"] = 32.0
	bits["amount"] = 10
	bits["speed"] = 5.0
	AbilityFx.particles(root, bits)


## Watches a piercing shot and bursts out of each enemy it passes through that
## the viewer can see. Looks only: online the server decides who is hit.
class Punch extends Node:
	var rec: Dictionary
	var _was: Vector3
	var _through := {}

	func _ready() -> void:
		var shot := get_parent() as Skillshot
		_was = shot.global_position - shot.dir * shot._traveled

	func _process(_delta: float) -> void:
		var shot := get_parent() as Skillshot
		if shot == null or shot.is_queued_for_deletion():
			return
		var now := shot.global_position
		var from := _was
		_was = now
		var crossed := []
		for e in Game.enemies_of(shot.team):
			if shot.voyager_targets_only and not e.is_champion:
				continue
			if e.is_structure or e.is_ward or _through.has(e.get_instance_id()):
				continue
			if e.get("ghost_time") != null and e.ghost_time > 0.0:
				continue
			var to: Vector3 = e.global_position - now
			to.y = 0.0
			var past := -to.dot(shot.dir)
			# Behind its middle now, and it was not a frame ago.
			if past < 0.0 or past > from.distance_to(now) + 0.3 or (to + shot.dir * past).length() > shot.width * 0.5 + e.radius:
				continue
			crossed.append(e)
		if crossed.size() > 1:
			crossed.sort_custom(func(a, b): return (a.global_position - b.global_position).dot(shot.dir) < 0.0)
		for e in crossed:
			_through[e.get_instance_id()] = true
			if _through.size() >= shot.hits and shot.hits < Skillshot.EVERY:
				return
			if AbilityFx.viewer_sees(e):
				PierceFx.burst(Vector3(e.global_position.x, now.y, e.global_position.z) + shot.dir * e.radius * 0.7, shot.dir, rec, shot.width)
