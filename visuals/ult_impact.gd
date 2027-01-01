class_name UltImpact
## The moment your own ultimate hits an enemy Voyager: a light camera kick along
## the hit, and the bodies in it hold still for a split second.
##
## Looks only. Nothing stops in the simulation: units keep moving, orders keep
## working and the mouse keeps aiming at the same ground (CameraRig.steady_ray).
## FxDirector.play() feeds it, so offline and online matches feel the same, and
## a hit you can't see never gives one. Spectators get none.
## Switched with Settings > Camera > Screen Impact.
##
## - Ultimates that hit again and again (a beam, a storm) kick once. The next
##   kick needs QUIET seconds without a hit, or a new cast.
## - A body that is doing something you must be able to read or feel (a wind-up,
##   a cast, a dash, your own walk) never holds.

## How long the bodies hold (seconds), and how far the camera goes (meters, at
## the default zoom; about 15 pixels of a 1080p screen at any zoom).
const HOLD := 0.07
const KICK := 0.26
## Nearer than this (a leap that lands on them) the kick goes the way you face.
const CLOSE := 2.5
## Each further Voyager hit within GATHER seconds makes the kick this much bigger.
const GROW := 1.15
const GATHER := 0.1
const QUIET := 1.2
## A cast closer than this to the last hit is that hit's own.
const SAME_CAST := 0.3


static func on_event(ev: Dictionary) -> void:
	var me = Game.player
	var rig := Game.camera as CameraRig if is_instance_valid(Game.camera) else null
	if rig == null or Game.spectating or not is_instance_valid(me) or not Display.camera_option("screen_impact"):
		return
	if ev.get("e") == "cast":
		if ev.get("unit") == me and is_ultimate(ev.get("st", "")) and rig.clock - rig.hit_at > SAME_CAST:
			rig.hit_at = -INF
		return
	var target = _struck(ev, me)
	if target == null or not rig.is_position_in_frustum(target.global_position):
		return
	var since := rig.clock - rig.hit_at
	rig.hit_at = rig.clock
	if since > QUIET:
		var way: Vector3 = target.global_position - me.global_position
		if Vector2(way.x, way.z).length() < CLOSE:
			way = me.global_basis.z
		rig.impact_at = rig.clock
		rig.kick(Vector2(way.x, -way.z).normalized() * KICK * rig.zoom)
		if _own_pose_holds(me):
			me.model.freeze(HOLD)
	elif rig.clock - rig.impact_at <= GATHER:
		rig.grow_kick(GROW)
	else:
		return
	if target.model != null and target.model.cast_pulse <= 0.0:
		target.model.freeze(HOLD)


## Whether recipe key `st` is an ultimate: "keel:R", "sharkbite:CR", "solstice:R/night".
static func is_ultimate(st: String) -> bool:
	return st.get_slice(":", 1).trim_prefix("C").begins_with("R") if ":" in st else false


## The enemy Voyager (or a copy of one, which must not give itself away) that
## `ev` says an ultimate of `me` just hit, or null.
static func _struck(ev: Dictionary, me) -> Node3D:
	var target = null
	match ev.get("e", ""):
		"ability_hit", "rooted":
			if ev.get("src") == me and is_ultimate(ev.get("st", "")):
				target = ev.get("unit")
		"passive":
			# Epoch's Midnight hits through her clocks' strikes.
			if ev.get("unit") == me and ev.get("pe") == "strike" and float(ev.get("mult", 1.0)) > 1.0:
				target = ev.get("tgt")
	if not is_instance_valid(target) or not (target is Champion or target is Decoy) or target.team == me.team:
		return null
	# "rooted" goes by the ground in a local match: nothing for a target that hides.
	if target.stealthed and not Game.can_see(me.team, target):
		return null
	return target


## Your own body holds only while it still shows the ultimate and stands still,
## so your walk never hitches.
static func _own_pose_holds(me) -> bool:
	return me.model != null and me.model.cast_pulse > 0.0 and is_ultimate(":" + me.model.cast_key) and me.model.gait_speed < 0.5
