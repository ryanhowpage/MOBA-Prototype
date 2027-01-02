class_name GlassKit
extends VoyagerKit
## Glass: a knife that hits stays where it is, in an enemy or a wall. Slipping
## through it pulls it out, which cuts everyone round it and brings Slipstream
## straight back. Numbers: data/glass.tres.

const KNIFE := "knife"

var _last := Vector3.ZERO
var _was_slipping := false


## The knife that is out, or null.
func knife() -> Knife:
	for z in KitZone.active:
		if z is Knife and z.caster == c and not z.visual_only and not z.is_queued_for_deletion():
			return z
	return null


func shot_hit(shot: Skillshot, t) -> void:
	var a := shot.ability
	if a == null or a.key != "Q" or shot.caster != c or shot.team != c.team or not c.alive or a.num("stay") <= 0.0:
		return
	var old := knife()
	if old != null:
		old.finish()
	var k := Knife.new()
	k.kind = KNIFE
	k.radius = a.num("burst")
	k.cut = a
	k.dir = shot.dir
	var at := shot.global_position
	if t == null:
		# It sticks out of the wall instead of vanishing inside it.
		at -= shot.dir * 0.6
	else:
		at = t.global_position
		k.host = t if t.alive else null
	k.place(c, at, a.num("stay"))


func tick(_delta: float) -> void:
	var here := c.global_position
	var slipping: bool = c.dashing and c._dash_hit != null
	if slipping or _was_slipping:
		var k := knife()
		if k != null:
			var body: float = k.host.radius if k.host != null and is_instance_valid(k.host) else 0.0
			if AbilityRunner._seg_dist(_last, here, k.global_position) <= c.abilities["W"].width * 0.5 + maxf(c.radius, body):
				_pull(k)
	_last = here
	_was_slipping = slipping


func died(_killer) -> void:
	_was_slipping = false
	var k := knife()
	if k != null:
		k.finish()


func _pull(k: Knife) -> void:
	var a: AbilityData = k.cut.duplicate()
	var at := k.global_position
	k.finish()
	a.set_meta(&"fx_key", "glass:Q")
	a.missing_hp_ratio *= a.num("burst_share")
	var dmg := AbilityRunner.scaled_damage(c, a) * a.num("burst_share")
	moment("pull", "Q", null, at, {"r": k.radius})
	for u in Game.enemies_of(c.team).duplicate():
		if is_instance_valid(u) and u.alive and u.targetable and not u.is_structure and not u.is_ward and Game.flat_dist(at, u.global_position) <= k.radius + u.radius:
			AbilityRunner.hit(c, u, dmg, a)
	if not c.alive:
		return
	c.cooldowns["W"] = 0.0
	c._tick_charges()
	if a.num("back") > 0.0:
		c.refund_cooldown_share(c.abilities["Q"], a.num("back"))


# -------------------------------------------------------------------- bots

## Wall between it and the target: the knife would stop there.
func bot_keeps(ai, key: String) -> bool:
	if key != "Q" or not is_instance_valid(ai.enemy):
		return false
	var to: Vector3 = ai.enemy.global_position - c.global_position
	to.y = 0.0
	for i in range(1, int(to.length() / 0.5)):
		if Skillshot._hits_wall(c.global_position + to.normalized() * 0.5 * i, 0.0):
			return true
	return false


func bot(ai, hp_ratio: float) -> bool:
	var k := knife()
	if k == null or not c.can_cast("W") or c.is_rooted():
		return false
	var w: AbilityData = c.abilities["W"]
	if Game.flat_dist(c.global_position, k.global_position) > w.cast_range:
		return false
	var held: bool = k.host != null and is_instance_valid(k.host)
	# Nobody by it: the knife isn't worth a slip.
	var near: Array = bot_foes(ai, w.cast_range + k.radius).filter(func(u) -> bool:
		return Game.flat_dist(u.global_position, k.global_position) <= k.radius + u.radius)
	if near.is_empty() or (held and k.host.counts_as_voyager() and not near.has(k.host)):
		return false
	var way: Vector3 = k.global_position - c.global_position
	way.y = 0.0
	way = way.normalized() if way.length() > 0.05 else k.dir
	var exit := AbilityRunner.dash_landing(c, c.global_position + way * w.cast_range)
	if not exit_safe(ai, exit, near, hp_ratio):
		return false
	return c.cast("W", c.global_position + way * w.cast_range)


## No enemy tower there, no crowd, and healthy enough unless the target is about
## to fall.
func exit_safe(ai, exit: Vector3, near: Array, hp_ratio: float) -> bool:
	if ai._in_enemy_tower_range(exit, 1.0):
		return false
	if hp_ratio < 0.35 and near[0].hp > near[0].max_hp * 0.25:
		return false
	var foes := 0
	var friends := 1
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or u == c or Game.flat_dist(exit, u.global_position) > 7.0:
			continue
		if u.team == c.team:
			friends += 1
		elif Game.can_see(c.team, u):
			foes += 1
	return foes <= friends + 1


# ----------------------------------------------------------------- the knife

static func make_zone(_kind: String) -> KitZone:
	return Knife.new()


## The knife, in the deck or in someone.
class Knife extends KitZone:
	var cut: AbilityData = null

	func _process(delta: float) -> void:
		# Whoever it was in is gone: it lies where they fell.
		if not visual_only and host != null and (not is_instance_valid(host) or not host.alive):
			host = null
		super._process(delta)

	## It doesn't give away an enemy that walks off into the fog with it.
	func seen_by(viewer: int) -> bool:
		if host != null and is_instance_valid(host):
			return viewer < 0 or viewer == host.team or Game.can_see(viewer, host)
		return super.seen_by(viewer)

	func present(_delta: float) -> void:
		if not has_meta("rec"):
			set_meta("rec", FxCatalog.recipe("glass:Q", "", self))
			var kit := FxKit.script_for(get_meta("rec"))
			kit.knife_look(self, get_meta("rec"))
			SkinKit.painting = null
		visible = not visual_only or host == null or not is_instance_valid(host) or host.visible
