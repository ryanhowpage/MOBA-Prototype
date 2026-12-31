class_name BivouacKit
extends VoyagerKit
## Bivouac, the habitat tank. Patch puts a pressurized bubble on an ally: a
## shield, and Bivouac's own Pressurized for as long as they stay healthy. The
## rest of the kit runs by its own kinds. Numbers: data/bivouac.tres.


func cast(a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	var t: Champion = AbilityRunner.ally_target(c, point, a.cast_range)
	LoreBondsT.patched(c, t, a)
	var amount := a.num("shield") + a.num("shield_nrg") * c.ability_power + a.num("shield_health") * c.bonus_health()
	var given := AbilityRunner.ally_amount(c, t, amount)
	_shield(a, t, given)
	if t != c and a.num("own_share") > 0.0:
		_shield(a, c, given * a.num("own_share"))
	for z in KitZone.active.duplicate():
		if z is Bubble and not z.visual_only and z.host == t and z.team == c.team:
			z.finish()
	var b := Bubble.new()
	b.kind = "bubble"
	b.radius = t.radius
	b.patch = a
	b.host = t
	b.place(c, t.global_position, a.duration)


func _shield(a: AbilityData, u: Champion, amount: float) -> void:
	AbilityRunner._give_shield(u, amount, a.duration, c)
	Game.emit_fx("shielded", u, null, {"ability": a, "source": c})


## An ally under fire who is healthy enough to keep the bubble, then any ally
## under fire, then Bivouac.
func bot_support(ai) -> bool:
	if not c.can_cast("W"):
		return false
	var a: AbilityData = c.abilities.W
	var best: Champion = null
	var most := 0.0
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or not u.is_champion or u.team != c.team or u == c or u.in_stasis() \
				or Game.flat_dist(u.global_position, c.global_position) > a.cast_range:
			continue
		var after := 0
		for e in ai._visible_enemies():
			after += int(e.is_champion and e.attack_target == u)
		if after == 0 and not ai._under_fire(u):
			continue
		var share: float = u.hp / u.max_hp
		var worth: float = 1.0 + after + (2.0 if share > 0.65 else 1.0 - share)
		if worth > most:
			most = worth
			best = u
	if best != null:
		return c.cast("W", best.global_position)
	return ai._under_fire(c) and c.hp < c.max_hp * 0.9 and c.cast("W", c.global_position)


static func make_zone(what: String) -> KitZone:
	return Bubble.new() if what == "bubble" else KitZone.new()


## Patch's bubble on `host`. While it holds they take less damage; it pops the
## first time they are below the line, and it goes with the shield's time.
class Bubble extends KitZone:
	var patch: AbilityData

	func simulate(_delta: float) -> void:
		var cut := patch.num("cut")
		if host.hp <= host.max_hp * patch.num("above"):
			if is_equal_approx(host.damage_cut, cut):
				host.damage_cut_time = 0.0
			var k := kit()
			if k != null:
				k.moment("bubble_pop", "W", host)
			finish()
			return
		# Bivouac's own Pressurized already does this, and a bigger cut from
		# someone else must not be kept alive by this one.
		if not host.passive_active and (host.damage_cut_time <= 0.0 or host.damage_cut <= cut + 0.001):
			host.apply_damage_cut(cut, 0.1)

	func finish() -> void:
		if not visual_only and is_instance_valid(host) and is_equal_approx(host.damage_cut, patch.num("cut")):
			host.damage_cut_time = 0.0
		super()

	## Never a way to see a hidden ally.
	func seen_by(viewer: int) -> bool:
		return viewer < 0 or viewer == team or (is_instance_valid(host) and Game.can_see(viewer, host))

	func present(_delta: float) -> void:
		BivouacFx.bubble(self)
