class_name AccretorKit
extends VoyagerKit
## Accretor: the debris he collects pays for his buttons. Dense packs the
## pieces he carries into resists, and Core Collapse drags in the pieces still
## lying around, which burst on arrival. Numbers: data/accretor.tres.

## A bot packs Dense while an enemy Voyager hit it this recently.
const BOT_UNDER_FIRE := 1.5

var _hit_at := -INF


func cast(a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	match a.key:
		"W":
			_dense(a, point)
		"R":
			_collapse(a)


# ------------------------------------------------------------------- Dense

func _dense(a: AbilityData, point: Vector3) -> void:
	var n := mini(c.passive_stacks, int(a.num("max_pieces")))
	if n > 0:
		c.passive_stacks -= n
		c.shield = maxf(0.0, c.shield - passive().amount_for(c) * n)
	var plating: AbilityData = a.duplicate()
	plating.kind = "fortify"
	plating.resist_buff += a.num("per_piece") * n
	AbilityRunner.execute(c, plating, point)


# ----------------------------------------------------------- Core Collapse

func _collapse(a: AbilityData) -> void:
	var pull: AbilityData = a.duplicate()
	pull.damage = 0.0
	pull.max_hp_ratio = 0.0
	pull.knockback = -a.num("pull")
	AbilityRunner._repulse(c, pull)
	var piece: AbilityData = a.duplicate()
	piece.stun_duration = 0.0
	for k: Pickup in Pickup.near(c.global_position, a.num("piece_range"), ["debris"], c).slice(0, int(a.num("max_pieces"))):
		k.apply = func(_u, _k): _burst(piece)
		k.pull_to(c, a.num("piece_speed"))


## A piece slammed into him: it bursts on everyone he holds.
func _burst(a: AbilityData) -> void:
	var r := a.num("burst_radius")
	moment("crush", "R", c, Vector3.INF, {"r": r})
	var was = Unit.pending_source
	Unit.pending_source = a
	for e in Game.enemies_of(c.team).duplicate():
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable:
			continue
		if Game.flat_dist(c.global_position, e.global_position) <= r + e.radius:
			AbilityRunner.hit(c, e, AbilityRunner.scaled_damage(c, a), a)
	Unit.pending_source = was


# -------------------------------------------------------------------- bots

func damaged(_amount: float, src) -> void:
	if src != null and is_instance_valid(src) and src.counts_as_voyager() and src.team != c.team:
		_hit_at = Game.match_time


func bot(ai, hp_ratio: float) -> bool:
	if c.can_cast("R") and _bot_collapse(ai, hp_ratio):
		return true
	# Three pieces make it strong. Hurt, he doesn't wait for that many.
	var wanted := 3 if hp_ratio > 0.6 else 1 if hp_ratio > 0.4 else 0
	if c.can_cast("W") and c.passive_stacks >= wanted and Game.match_time - _hit_at <= BOT_UNDER_FIRE:
		return c.cast("W", c.global_position)
	return false


## It drags in an enemy Voyager who isn't in melee yet. With four pieces or
## more lying around, one already beside him is worth it too.
func _bot_collapse(ai, hp_ratio: float) -> bool:
	var a: AbilityData = c.abilities["R"]
	var foes := bot_foes(ai, a.radius - 0.3)
	if foes.is_empty():
		return false
	var loaded := Pickup.near(c.global_position, a.num("piece_range"), ["debris"], c).size() >= 4
	var far: bool = foes.any(func(u) -> bool: return Game.flat_dist(c.global_position, u.global_position) > 2.5)
	if (far and hp_ratio > 0.5) or (loaded and hp_ratio > 0.25):
		return c.cast("R", c.global_position)
	return false
