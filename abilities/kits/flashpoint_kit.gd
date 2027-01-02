class_name FlashpointKit
extends VoyagerKit
## Flashpoint, the reactor technician. Every ability adds heat (Residual Heat),
## and heat makes all of them bigger. At full heat each one burns Flashpoint
## too, unless Heat Shield dumps it as a ring of steam. Vent Flare leaves a
## scorch mark that Plasma Bolt sets on fire. Numbers: data/flashpoint.tres.

const FULL := 100.0
## Abilities follow the heat in steps this big, so they aren't rebuilt each frame.
const STEP := 4.0
const BURN_TICK := 0.5
## Bots vent from this much heat on.
const BOT_VENT := 75.0

var heat := 0.0
## Seconds since the last cast.
var _idle := 99.0
## The heat (0 to 1) the abilities in the slots were last built with.
var _built := 0.0
## Plasma Bolts in flight -> where each was a frame ago.
var _bolts := {}
var _look := {}


## Heat from 0 to 1.
func share() -> float:
	return clampf(heat / FULL, 0.0, 1.0)


func overheated() -> bool:
	return heat >= FULL - 0.01


func _set_heat(to: float) -> void:
	heat = clampf(to, 0.0, FULL)
	var step := floorf(heat / STEP) * STEP
	if not is_equal_approx(step / FULL, _built):
		_built = step / FULL
		for key in c.ability_order:
			c._refresh_ability(key)


func tune(a: AbilityData) -> void:
	if a.is_kit():
		a.radius = lerpf(a.num("ring"), a.num("ring_hot"), _built)
		return
	var more := 1.0 + pnum("damage") * _built
	a.damage *= more
	a.ap_ratio *= more
	for n in ["burn", "burn_nrg"]:
		if a.kit_nums.has(n):
			a.kit_nums[n] *= more
	var wider := 1.0 + pnum("size") * _built
	a.radius *= wider
	a.width *= wider


# ----------------------------------------------------------------- casting

## Heat Shield adds none and costs no health: it is how the heat gets out.
func pay(a: AbilityData) -> void:
	_idle = 0.0
	if a.is_kit():
		return
	if overheated():
		c.hp = maxf(minf(c.hp, 1.0), c.hp * (1.0 - pnum("burnback")))
		moment("overheat", "passive", c)
	_set_heat(heat + pnum("gain"))
	if a.key == "W":
		# A bolt fired from inside a scorch mark passes over it too.
		_light_scorch(c.global_position, c.global_position, 0.0, a)


func cast(a: AbilityData, _point: Vector3, _dir: Vector3) -> void:
	var spent := share()
	var at := c.global_position
	var reach := lerpf(a.num("ring"), a.num("ring_hot"), spent)
	var push := lerpf(a.num("push"), a.num("push_hot"), spent)
	c.grant_shield(AbilityRunner.scaled_damage(c, a), a.duration, c)
	Relics.on_support(c, c, "shield")
	if a.move_speed_pct > 0.0:
		c.apply_haste(a.move_speed_pct, 0.0, a.buff_duration)
	if a.num("refund") > 0.0:
		c.cooldowns[a.key] = maxf(0.0, c.cooldowns[a.key] - a.num("refund") * spent)
	for u in Game.enemies_of(c.team).duplicate():
		if not is_instance_valid(u) or not u.alive or u.is_structure or u.is_ward or not u.targetable or Game.flat_dist(at, u.global_position) > reach + u.radius:
			continue
		var away := Vector3(u.global_position.x - at.x, 0.0, u.global_position.z - at.z)
		if away.length() < 0.05:
			away = Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))
		u.mark_cc(c, 0.3, false)
		u.knock_to(u.global_position + away.normalized() * push, 12.0)
	moment("steam", a.key, null, at, {"r": reach, "n": roundi(spent * 10.0)})
	_set_heat(0.0)


# ------------------------------------------------------ scorch marks and fire

func _landed(what: String, unit, at: Vector3, info: Dictionary) -> void:
	if what != "area_land" or unit != c or not info.get("ability") is AbilityData or info.ability.key != "Q":
		return
	var z := Scorch.new()
	z.kind = "scorch"
	z.radius = info.ability.radius
	for u in Game.enemies_of(c.team):
		if u.counts_as_voyager() and u.alive and z.radius + u.radius >= Game.flat_dist(at, u.global_position):
			z.caught = u
	z.place(c, at, pnum("scorch"))


func scorches() -> Array:
	return KitZone.active.filter(func(z): return z is Scorch and z.caster == c and not z.is_queued_for_deletion())


## Sets every scorch mark on the way from `from` to `to` on fire.
func _light_scorch(from: Vector3, to: Vector3, half: float, a: AbilityData) -> void:
	for z in scorches():
		if AbilityRunner._seg_dist(from, to, z.global_position) > z.radius + half:
			continue
		var fire := Blaze.new()
		fire.kind = "blaze"
		fire.radius = z.radius
		fire.ability = a
		fire.place(c, z.global_position, a.num("burn_time"))
		moment("ignite", "W", null, z.global_position, {"r": z.radius})
		z.finish()


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	if is_guest():
		return
	if not Game.fx.is_connected(_landed):
		Game.fx.connect(_landed)
	_idle += delta
	if heat > 0.0 and _idle > pnum("hold"):
		_set_heat(heat - pnum("fade") * delta)
	_follow_bolts()


func _follow_bolts() -> void:
	var now := {}
	for s in Skillshot.live:
		if not is_instance_valid(s) or s.caster != c or s.ability == null or s.ability.key != "W":
			continue
		now[s] = s.global_position
		_light_scorch(_bolts.get(s, s.global_position), s.global_position, s.width * 0.5, s.ability)
	_bolts = now


func died(_killer) -> void:
	_set_heat(0.0)


# -------------------------------------------------------------------- bots

func bot(ai, hp_ratio: float) -> bool:
	return _bot_vent(ai) or _bot_through_scorch(ai) or _bot_wait_for_flare(ai, hp_ratio)


func _bot_vent(ai) -> bool:
	if not c.can_cast("E"):
		return false
	return ai._enemy_champion_count_near(c.global_position, 5.0 if heat >= BOT_VENT else 3.0) > 0 and c.cast("E", c.global_position)


## A flare that caught someone: fire over its mark at the same Voyager.
func _bot_through_scorch(ai) -> bool:
	if not c.can_cast("W"):
		return false
	var a: AbilityData = c.abilities.W
	for z in scorches():
		var foe = z.caught
		if not is_instance_valid(foe) or not foe.alive or not Game.can_see(c.team, foe):
			continue
		var d := Game.flat_dist(c.global_position, foe.global_position)
		var at: Vector3 = foe.global_position + foe.velocity * (d / a.speed)
		if d <= a.cast_range and AbilityRunner._seg_dist(c.global_position, at, z.global_position) <= z.radius:
			return c.cast("W", at)
	return false


## With a flare about to land near them, keeps the bolt for its mark and
## attacks meanwhile.
func _bot_wait_for_flare(ai, hp_ratio: float) -> bool:
	if hp_ratio < 0.45 or not c.can_cast("W") or not ai._enemy_valid() or not ai.enemy.counts_as_voyager() or not c.in_attack_range(ai.enemy):
		return false
	for z in c.get_parent().get_children():
		if z is AreaEffect and z.caster == c and not z.visual_only and not z._fired and z.ability != null and z.ability.key == "Q" \
				and Game.flat_dist(z.global_position, ai.enemy.global_position) <= z.radius + 1.0:
			c.order_attack(ai.enemy)
			return true
	return false


# -------------------------------------------------------- shown on clients

func public_state(_team: int, _id_of: Callable) -> Dictionary:
	return {} if is_guest() else {"h": floori(heat + 0.01)}


func apply_public(state: Dictionary, _unit_of: Callable) -> void:
	if state.is_empty() or int(state.h) == int(heat):
		return
	_set_heat(state.h)


func gauge() -> Array:
	return [] if is_guest() else [share(), Color("FF5A1F") if overheated() else Color("FFB52E"), "Overheated" if overheated() else "Heat %d" % int(heat)]


## The health the next ability burns.
func owed_health() -> float:
	return c.hp * pnum("burnback") if overheated() and not is_guest() else 0.0


func present(_delta: float) -> void:
	if not is_guest() and AbilityFx.enabled():
		FlashpointFx.heat(c, share(), _look)


static func make_zone(what: String) -> KitZone:
	return Blaze.new() if what == "blaze" else Scorch.new()


## Where a Vent Flare went off. A Plasma Bolt over it sets it on fire.
class Scorch extends KitZone:
	## The enemy Voyager the flare hit, for bots.
	var caught = null

	func present(delta: float) -> void:
		FlashpointFx.scorch(self, delta)


## Burning ground.
class Blaze extends KitZone:
	var ability: AbilityData = null
	var _wait := 0.0
	var _ticks := 0

	func simulate(delta: float) -> void:
		if not is_instance_valid(caster):
			finish()
			return
		_wait -= delta
		if _wait > 0.0 or _ticks >= roundi(total / BURN_TICK):
			return
		_wait += BURN_TICK
		_ticks += 1
		var burn: float = (ability.num("burn") + ability.num("burn_nrg") * caster.ability_power) * BURN_TICK
		var was = Unit.pending_source
		Unit.pending_source = "dot"
		for u in Game.enemies_of(team).duplicate():
			if is_instance_valid(u) and u.alive and not u.is_structure and not u.is_ward and u.targetable and holds(u):
				u.take_damage_as(ability, burn, caster, Unit.DMG_ENERGY)
		Unit.pending_source = was

	func present(delta: float) -> void:
		FlashpointFx.blaze(self, delta)
