class_name BlazeFx
extends RefCounted
## A Voyager on fire at speed: what a dash of the Fire group (Perihelion,
## Cinder, Drogue) wears and leaves behind. The flames stream straight back
## from the body and small fires stay standing along the way.


## Rides `u` while it dashes. Kits hang what it wears on this node: +Z is the
## way it is flying, and the origin is at its chest.
class Comet extends Node3D:
	const CHEST := 0.95
	var u: Node3D
	var colors: Array
	## Meters between the fires it leaves; 0 leaves none.
	var step := 0.8
	## How big those are.
	var size := 1.0
	var max_time := 1.5
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0
	var _last := Vector3.INF
	var _n := 0

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(u) or _t > max_time or (_dash_watch.over(u, _t)):
			queue_free()
			return
		var here := Vector3(u.global_position.x, 0, u.global_position.z)
		visible = AbilityFx.viewer_sees(u)
		if _last == Vector3.INF:
			_last = here
		global_position = here + Vector3(0, CHEST, 0)
		var way := here - _last
		if way.length() > 0.05:
			basis = Basis.looking_at(-way.normalized(), Vector3.UP)
		if step <= 0.0 or way.length() < step:
			return
		_last = here
		_n += 1
		# Leaves nothing where the viewer can't see.
		if not visible or not Game.viewer_sees_landing(int(u.get("team")), here - way * 0.5):
			return
		var root := AbilityFx.spawn_root(here - way * 0.6, 0.9)
		if root == null:
			return
		var side := way.normalized().cross(Vector3.UP) * (0.16 if _n % 2 == 0 else -0.16)
		FlameFx.light(root, colors, [[side, 0.55 * size, 0.85 * size, 0.0], [-side - way * 0.3, 0.42 * size, 0.55 * size, 0.05]], 0.55)


## Sets `u` alight for its dash, with a tail `tail` meters long. The caller
## adds the rest to the node it returns (null without a world).
static func comet(u, colors: Array, tail: float, wide := 0.8) -> Comet:
	var c := Comet.new()
	c.u = u
	c.colors = SkinKit.toned_all(colors)
	if not AbilityFx.spawn_into_world(c, u.global_position + Vector3(0, Comet.CHEST, 0)):
		return null
	# Before the first step it faces the way the body does.
	c.rotation.y = u.rotation.y
	var tongues := [[Vector3(0, 0, 0.35), wide * 1.5, tail, 0.0, Vector3.FORWARD]]
	for i in 5:
		var a := TAU * i / 5.0 + 0.3
		var off := Vector3(cos(a), sin(a) * 0.9, 0)
		tongues.append([off * wide * 0.42 + Vector3(0, 0, 0.2), wide, tail * (0.55 + 0.3 * RiseFx.odd(i)), 0.0,
			(Vector3.FORWARD + off * 0.16).normalized()])
	FlameFx.light(c, colors, tongues, 60.0)
	return c
