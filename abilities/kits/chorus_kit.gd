class_name ChorusKit
extends VoyagerKit
## Chorus, the comms mast that sings. Patch Note follows the chord that is up
## (Champion.passive_alternate): on Resonance it heals, on Dissonance it leaves a
## harsh note on the ally that hurts whoever hits them. The rest of the kit runs
## by its own kinds. Numbers: data/chorus.tres.

## Hits of one attacker closer together than this are one hit.
const SAME_HIT := 0.1

## Harsh notes that were set off this frame: [note, the attacker, the note's
## ability]. The note is gone by then when that hit was its host's last.
var _echoes: Array = []


func cast(a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	var t: Champion = AbilityRunner.ally_target(c, point, a.cast_range)
	if a.cleanses:
		t.cleanse(0.0)
	var mult := LoreBondsC.patch_note(c, t, 1.0)
	if c.passive_alternate:
		_leave_note(a, t, mult)
		return
	_give(t, (a.num("heal") + a.num("heal_nrg") * c.ability_power) * mult)
	Game.emit_fx("buffed", t, null, {"ability": a, "source": c})
	moment("mend", "W", t)


func _give(u: Champion, amount: float) -> void:
	u.heal(AbilityRunner.ally_amount(c, u, amount), c)
	Relics.on_support(c, u, "heal")


func _leave_note(a: AbilityData, on: Champion, mult: float) -> void:
	for z in _notes(on):
		z.finish()
	var z := Harsh.new()
	z.kind = "note"
	z.radius = on.radius
	z.patch = a
	z.mult = mult
	z.host = on
	z.info = {"n": int(a.num("hits"))}
	z.place(c, on.global_position, a.num("note_time"))
	moment("harsh", "W", on)


## Chorus's own harsh notes, all of them or those on `on`.
func _notes(on = null) -> Array:
	return KitZone.active.filter(func(z): return z is Harsh and not z.visual_only and z.caster == c and not z.is_queued_for_deletion() and (on == null or z.host == on))


func ally_hit(ally: Champion, by: Unit, _amount: float) -> void:
	_struck(ally, by)


func damaged(_amount: float, src) -> void:
	if src is Unit and src.counts_as_voyager() and src.team != c.team:
		_struck(c, src)


## Damage over time, reflected damage and another Patch Note's echo aren't hits.
func _struck(u: Champion, by: Unit) -> void:
	var from = Unit.pending_source
	if (from is String and from in ["dot", "item_dot", "reflect"]) or (from is AbilityData and from.display_name == "Patch Note"):
		return
	for z in _notes(u):
		if z.take(by):
			_echoes.append([z, by, z.patch])


## The echoes sound after the hit that set them off is over.
func tick(_delta: float) -> void:
	if _echoes.is_empty():
		return
	var due := _echoes
	_echoes = []
	for row in due:
		var z = row[0]
		var by = row[1]
		var patch: AbilityData = row[2]
		var amount: float = patch.num("echo") + patch.num("echo_nrg") * c.ability_power
		if is_instance_valid(by) and by.alive:
			moment("echo", "W", by)
			AbilityRunner.hit(c, by, amount, patch)
		if not is_instance_valid(z) or z.is_queued_for_deletion():
			continue
		if is_instance_valid(z.host) and z.host.alive:
			_give(z.host, amount * patch.num("echo_heal") * z.mult)
			Game.emit_fx("buffed", z.host, null, {"ability": patch, "source": c})
		if z.info.n <= 0:
			z.finish()


func died(_killer) -> void:
	_echoes.clear()
	for z in _notes():
		z.finish()


## The other half of Patch Note has a picture of its own.
func icon_now(key: String) -> String:
	return "chorus_w_harsh" if key == "W" and c.passive_alternate else ""


# -------------------------------------------------------------------- bots

func bot_support(ai) -> bool:
	if not c.can_cast("W"):
		return false
	var a: AbilityData = c.abilities.W
	var best: Champion = null
	var most := 0.0
	for u in Game.voyagers:
		if not is_instance_valid(u) or not u.alive or not u.counts_as_voyager() or u.team != c.team or u.in_stasis() \
				or Game.flat_dist(u.global_position, c.global_position) > a.cast_range:
			continue
		var share: float = u.hp / u.max_hp
		var worth := 0.0
		if c.passive_alternate:
			# Whoever the enemy is hitting right now.
			for e in ai._visible_enemies():
				worth += float(e.counts_as_voyager() and e.attack_target == u)
			if worth > 0.0:
				worth += 0.9 - share * 0.5
			if not _notes(u).is_empty():
				worth = 0.0
		elif share < 0.75:
			worth = 1.0 - share + (0.1 if ai._under_fire(u) else 0.0)
		if worth > most:
			most = worth
			best = u
	return best != null and c.cast("W", best.global_position)


static func make_zone(what: String) -> KitZone:
	return Harsh.new() if what == "note" else KitZone.new()


## The harsh note on `host`: info.n is how many hits it still answers.
class Harsh extends KitZone:
	var patch: AbilityData
	var mult := 1.0
	var _last := {}

	## An enemy Voyager hit the host. False when this isn't a new hit.
	func take(by: Unit) -> bool:
		if info.n <= 0 or Game.match_time - float(_last.get(by, -INF)) < SAME_HIT:
			return false
		_last[by] = Game.match_time
		info["n"] = int(info.n) - 1
		return true

	## Never a way to see a hidden ally.
	func seen_by(viewer: int) -> bool:
		return viewer < 0 or viewer == team or (is_instance_valid(host) and Game.can_see(viewer, host))

	func present(delta: float) -> void:
		ChorusFx.note(self, delta)
