class_name TripwireMine
extends Ward
## Truss's Tripwire: a mine thrown to a spot. It arms after `arm_time`
## seconds (at once inside his Keystone field) and then hides from enemies
## like a ward (true sight, Null Buoy and sweeps reveal it). An enemy Voyager
## or large monster within trigger_radius sets it off: a `radius` blast for
## the ability's damage and slow. Minions walk over it. One attack from an
## enemy who sees it breaks it (Ward.take_damage). It doesn't give vision
## beyond a small circle, and towers, minions and abilities ignore it.

const PLACEMENT_RADIUS := 0.35

var ability: AbilityData = null
var maker = null
var armed := false
var _arm_left := 1.0
var _look: Node3D = null


func setup(side: int, who, a: AbilityData, instant: bool) -> void:
	team = side
	owner_champ = who
	maker = who
	ability = a
	unit_name = "Tripwire"
	is_ward = true
	max_life = a.mine_life
	life = max_life
	sight_radius = 1.5
	stealthed = false
	reveal_radius = 0.0
	max_hp = 1.0
	hp = 1.0
	gold_value = 0
	xp_value = 0
	kill_reveal = 0.0
	attack_damage = 0.0
	attack_range = 0.0
	move_speed = 0.0
	radius = PLACEMENT_RADIUS
	bar_width = 0.5
	bar_height_offset = 0.9
	_arm_left = 0.0 if instant else a.arm_time
	if _arm_left <= 0.0:
		_arm()


func _arm() -> void:
	armed = true
	stealthed = true


func _simulate(delta: float) -> void:
	if not alive:
		return
	blind_time = maxf(0.0, blind_time - delta)
	life -= delta
	if life <= 0.0:
		die(null)
		return
	if not armed:
		_arm_left -= delta
		if _arm_left <= 0.0:
			_arm()
		return
	var reach := ability.trigger_radius if ability != null else 1.2
	for e in Game.units:
		if not is_instance_valid(e) or not (e.is_champion or e.is_monster) or not e.alive or not e.targetable or e.team == team:
			continue
		if not e.is_champion and not (e.has_method("is_lead") and e.is_lead()):
			continue
		if not AirlockKit.separated(global_position, e.global_position) and Game.flat_dist(e.global_position, global_position) <= reach + e.radius:
			TrussKit.mine_blast(self)
			return


## Inside the maker's Keystone field it can't be broken.
func take_damage(amount: float, source, kind: int = DMG_KINETIC) -> float:
	if TrussKit.in_field(maker, global_position):
		return 0.0
	return super.take_damage(amount, source, kind)


static func of(who) -> Array:
	var out := []
	for u in Game.units:
		if u is TripwireMine and is_instance_valid(u) and u.alive and u.maker == who:
			out.append(u)
	return out


func _build_visual() -> void:
	call_deferred("_dress")


func _dress() -> void:
	if is_inside_tree():
		_look = TrussFx.dress_mine(self)


## The bar would give the mine away: it has none.
func _build_bar() -> void:
	pass


func _update_bar() -> void:
	pass
