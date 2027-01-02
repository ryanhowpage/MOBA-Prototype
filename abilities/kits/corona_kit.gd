class_name CoronaKit
extends VoyagerKit
## Corona, the solar physicist. Afterglow lights up an enemy Voyager hit by two
## of her abilities, and Flux Shield flares when it ends or breaks. Sunspot,
## Coronal Drop and Supernova are plain. Numbers: data/corona.tres.

## Afterglow on one enemy Voyager: when each ability last hit them, until when
## they glow, and whether the bonus damage is still to come.
class Glow:
	var hits := {}
	var until := -INF
	var loaded := false

	func on() -> bool:
		return Game.match_time < until


## Enemy Voyager -> Glow. A client only has the ones it is sent.
var glows := {}
## Voyagers who wear the glow on this screen.
var _lit := {}


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, _point: Vector3, _dir: Vector3) -> void:
	if a.key != "E":
		return
	var old := shield_zone()
	if old != null:
		old.finish()
	var amount := AbilityRunner.scaled_damage(c, a)
	var before := c.shield
	AbilityRunner._give_shield(c, amount, a.duration, c)
	Game.emit_fx("shielded", c, null, {"ability": a, "source": c})
	if a.move_speed_pct > 0.0:
		c.apply_haste(a.move_speed_pct, 0.0, a.buff_duration)
		Game.emit_fx("buffed", c, null, {"ability": a, "source": c})
	var z := Flux.new()
	z.kind = "flux"
	z.host = c
	z.radius = a.radius
	z.order = a
	z.holding = minf(amount, c.shield)
	z.own = maxf(0.0, c.shield - before)
	z.flare_damage = a.num("flare") + a.num("flare_nrg") * c.ability_power
	z.share = a.num("soak_share")
	z.place(c, c.global_position, a.duration)
	open_recast("E", a.duration)


func recast(a: AbilityData, _point: Vector3) -> bool:
	var z := shield_zone()
	if a.key != "E" or z == null:
		return false
	z.flare()
	return true


## The Flux Shield she has up, or null.
func shield_zone() -> Flux:
	for z in KitZone.active:
		if z is Flux and not z.visual_only and z.caster == c and not z.is_queued_for_deletion():
			return z
	return null


func shield_took(amount: float) -> void:
	var z := shield_zone()
	if z != null:
		z.soak(amount)


func died(_killer) -> void:
	var z := shield_zone()
	if z != null:
		z.finish()


# --------------------------------------------------------------- Afterglow

func ability_hit(t) -> void:
	var a = Unit.pending_hit_ability
	if not a is AbilityData or not t.counts_as_voyager() or t.team == c.team:
		return
	var g: Glow = glows.get(t)
	if g == null:
		g = Glow.new()
		glows[t] = g
	if g.on():
		if g.loaded:
			g.loaded = false
			_sear(t)
		return
	g.hits[a.key] = Game.match_time
	for k in g.hits.keys():
		if Game.match_time - g.hits[k] > pnum("window"):
			g.hits.erase(k)
	if g.hits.size() >= 2 and t.alive:
		g.hits.clear()
		g.until = Game.match_time + pnum("glow")
		g.loaded = true
		t.reveal_to(c.team, pnum("glow"))
		moment("glow", "P", t)


func _sear(t) -> void:
	var p := passive()
	Game.emit_fx("passive", c, null, {"target": t})
	t.take_damage_as(p, pnum("damage") + pnum("nrg") * c.ability_power, c, p.damage_type_id())


func tick(_delta: float) -> void:
	for t in glows.keys():
		if not is_instance_valid(t) or not t.alive:
			glows.erase(t)


## True while `t` glows and her next ability on them would sear.
func primed(t) -> bool:
	var g: Glow = glows.get(t)
	return g != null and g.on() and g.loaded


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	return _bot_flare(ai) or _bot_shield(ai)


## Follows up on whoever glows first.
func bot(ai, _hp_ratio: float) -> bool:
	for t in ai._visible_enemies():
		if not primed(t):
			continue
		var v: Vector3 = t.get("velocity") if t.get("velocity") is Vector3 else Vector3.ZERO
		var d := Game.flat_dist(c.global_position, t.global_position)
		for k in ["Q", "W"]:
			var a: AbilityData = c.abilities[k]
			if c.can_cast(k) and d <= a.cast_range + a.radius * 0.5 and c.cast(k, t.global_position + v * a.delay * 0.6):
				return true
	return false


## Up when she is being hit or about to be.
func _bot_shield(ai) -> bool:
	if not c.can_cast("E") or shield_zone() != null or not ai._enemy_champion_near(c, 9.0):
		return false
	return (ai._under_fire(c) or ai._shot_incoming(3.5)) and c.cast("E", c.global_position)


## Flares before an enemy Voyager gets out of the circle, unless another is
## staying in it.
func _bot_flare(ai) -> bool:
	var z := shield_zone()
	if z == null or not c.can_cast("E"):
		return false
	var leaving := false
	for e in ai._visible_enemies():
		if not e.counts_as_voyager() or not z.holds(e):
			continue
		var v: Vector3 = e.get("velocity") if e.get("velocity") is Vector3 else Vector3.ZERO
		if Game.flat_dist(e.global_position + v * 0.35, c.global_position) <= z.radius + e.radius:
			return false
		leaving = true
	return leaving and c.cast("E", c.global_position)


# ------------------------------------------------------------------ clients

func public_state(team: int, id_of: Callable) -> Dictionary:
	var rows := []
	for t in glows:
		if is_instance_valid(t) and glows[t].on() and (team < 0 or t.team == team or Game.can_see(team, t)):
			rows.append([id_of.call(t), snappedf(glows[t].until - Game.match_time, 0.1), glows[t].loaded])
	return {"g": rows} if not rows.is_empty() else {}


func apply_public(state: Dictionary, unit_of: Callable) -> void:
	glows.clear()
	for row in state.get("g", []):
		var t = unit_of.call(row[0])
		if t != null:
			var g := Glow.new()
			g.until = Game.match_time + row[1]
			g.loaded = row[2]
			glows[t] = g


func present(_delta: float) -> void:
	for t in glows:
		if _lit.has(t) or not is_instance_valid(t) or not _shows(t):
			continue
		_lit[t] = true
		var secs: float = glows[t].until - Game.match_time + 0.5
		var rec := FxCatalog.recipe("passive:corona", "", c)
		FxKit.script_for(rec).glow_look(OrbitFx.wear(t, "Afterglow", secs), secs, AbilityFx._scale(t), rec)
		SkinKit.painting = null
	for t in _lit.keys():
		if not is_instance_valid(t):
			_lit.erase(t)
		elif not _shows(t):
			_lit.erase(t)
			OrbitFx.take_off(t, "Afterglow")


func _shows(t) -> bool:
	return primed(t) and t.alive and AbilityFx.viewer_sees(t)


static func make_zone(_what: String) -> KitZone:
	return Flux.new()


## Flux Shield on her: soaks damage, then flares over `radius` m when its time
## is up, when it breaks, or when she presses the key again.
class Flux extends KitZone:
	var order: AbilityData = null
	## What is left of the shield, and what it has taken.
	var holding := 0.0
	## What it added: a bigger shield she already had isn't its own.
	var own := 0.0
	var soaked := 0.0
	var flare_damage := 0.0
	var share := 0.5
	var _broke := false

	func soak(amount: float) -> void:
		var took := minf(amount, holding)
		holding -= took
		soaked += took
		_broke = _broke or holding <= 0.01

	func simulate(_delta: float) -> void:
		if _broke or left <= 0.0:
			flare()

	func flare() -> void:
		if is_queued_for_deletion() or not is_instance_valid(caster):
			return
		finish()
		caster.kit.close_recast("E")
		# Pressed early: what is left of it goes with it.
		if holding > 0.0 and left > 0.0:
			caster.shield = maxf(0.0, caster.shield - minf(holding, own))
		var amount := flare_damage + soaked * share
		caster.kit.moment("flare", "E", caster, caster.global_position, {"soak": roundi(soaked), "r": radius})
		for e in Game.enemies_of(team):
			if is_instance_valid(e) and not e.is_structure and not e.is_ward and e.alive and e.targetable and holds(e):
				AbilityRunner.hit(caster, e, amount, order)

	func finish() -> void:
		if Game.presentation and is_instance_valid(host):
			OrbitFx.take_off(host, "FluxShield")
		super.finish()

	func seen_by(viewer: int) -> bool:
		return host_seen_by(viewer)

	func present(delta: float) -> void:
		var rec := FxCatalog.recipe("corona:E", "", self)
		FxKit.script_for(rec).flux_look(self, rec, delta)
		SkinKit.painting = null
