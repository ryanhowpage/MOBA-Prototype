class_name CometKit
extends VoyagerKit
## Comet: Tail Spin flings enemies the way he is flying, farther the more Coma
## he has built, and it works in the middle of Long Burn. Numbers:
## data/comet.tres.

## The direction he moves in (zero: standing still) and how much of Coma is
## built, 0 to 1. Taken before each cast, which spends the Coma.
var heading := Vector3.ZERO
var built := 0.0
## Online: the owner's client knows it from the server.
var _burning_there := false


## Long Burn is under way.
func burning() -> bool:
	return _burning_there if c.puppet else c.dashing and c.dash_step.is_valid()


func casts_in_dash(key: String) -> bool:
	return key == "E" and burning()


func tick(_delta: float) -> void:
	var v := Vector3(c.velocity.x, 0.0, c.velocity.z)
	if burning():
		v = Vector3(c._dash_target.x - c.global_position.x, 0.0, c._dash_target.z - c.global_position.z)
	heading = v.normalized() if v.length() > 0.5 else Vector3.ZERO
	built = 1.0 if c.coma_frost > 0.0 else clampf(c._coma_time / maxf(passive().build_time, 0.1), 0.0, 1.0)


func cast(a: AbilityData, _point: Vector3, dir: Vector3) -> void:
	if a.key != "E":
		return
	var way := heading if heading != Vector3.ZERO else dir
	var share := 1.0 if burning() else built if heading != Vector3.ZERO else 0.0
	var swing := ConeEffect.new()
	swing.setup(c, dir, AbilityRunner.scaled_damage(c, a), a)
	swing.fling = way * lerpf(a.num("fling"), a.num("fling_max"), share)
	Game.world.add_child(swing)
	swing.global_position = Vector3(c.global_position.x, 0.0, c.global_position.z)


# -------------------------------------------------------------------- bots

## In the middle of Long Burn it takes along whoever it passes.
func bot_urgent(_ai) -> bool:
	if not burning() or not c.can_cast("E"):
		return false
	for u in Game.enemies_of(c.team):
		if u.counts_as_voyager() and u.alive and u.targetable and _reaches(u):
			return c.cast("E", u.global_position)
	return false


func bot(ai, _hp_ratio: float) -> bool:
	if not c.can_cast("E"):
		return false
	for u in bot_foes(ai, c.abilities["E"].cast_range):
		for goal in _goals(u):
			if heading != Vector3.ZERO:
				if heading.dot(goal) > 0.3:
					return c.cast("E", u.global_position)
			else:
				# Standing still he flings them where he aims.
				var to := Vector3(u.global_position.x - c.global_position.x, 0.0, u.global_position.z - c.global_position.z).normalized()
				if to.dot(goal) > 0.0:
					return c.cast("E", c.global_position + (to + goal).normalized() * 3.0)
	return false


func _reaches(u) -> bool:
	return Game.flat_dist(c.global_position, u.global_position) <= c.abilities["E"].cast_range + u.radius


## Where the bot wants `u` to go: to its allies, and away from a hurt friend
## (or from itself when it is the one who is hurt).
func _goals(u) -> Array:
	var out := []
	for f in Game.voyagers:
		if not is_instance_valid(f) or not f.alive or f.team != c.team or Game.flat_dist(f.global_position, u.global_position) > 10.0:
			continue
		var to := Vector3(f.global_position.x - u.global_position.x, 0.0, f.global_position.z - u.global_position.z).normalized()
		if f.hp < f.max_hp * 0.5:
			out.append(-to)
		elif f != c:
			out.append(to)
	return out


# -------------------------------------------------------- shown on clients

func private_state() -> Dictionary:
	return {"burn": true} if burning() else {}


func apply_private(state: Dictionary) -> void:
	_burning_there = bool(state.get("burn", false))
