class_name AreaEffect
extends Node3D
## A circle on the ground that shows where it will land, then deals damage to
## every enemy minion and champion inside it after a short delay, applying
## its ability's stun or slow. AbilityFx draws it in its ability's own
## pattern; the rim stays yellow for stuns and orange otherwise, so it reads
## the same whoever cast it.

var caster = null
var team := 0
var damage := 0.0
var radius := 2.0
var delay := 0.6
var ability: AbilityData = null
## Which effect recipe draws it (FxCatalog key); see Skillshot.fx_style.
var fx_style := ""
## Only shows the flash (repulse uses it); deals no damage.
var visual_only := false
## A client's copy of a circle that really lands on the server, so it sounds
## its own landing (net/client_world.gd). Rings that are only drawn stay quiet.
var sounds_landing := false
## Transfer Orbit: the circle rides along with this unit (plus
## follow_offset) for its first follow_time seconds, then stays put.
var follow_unit = null
var follow_time := 0.0
var follow_offset := Vector3.ZERO
## Shown to every team, not only to those who can see the spot.
var show_all := false
## The caster resolves Red Alert after its interruptible windup.
var wait_for_result := false
## Waypoint's twin shockwaves share this: an enemy already in it takes
## repeat_share of the damage from the next circle that catches it.
var shared_hits = null
var repeat_share := 1.0
var _time := 0.0
var warning_lead := 0.0
var _warned := false
var _fired := false


func setup(c, dmg: float, r: float, d: float, ab: AbilityData = null) -> void:
	ability = ab
	warning_lead = ab.warning_lead if ab != null else 0.0
	caster = c
	team = c.team
	if ab != null and ab.follow_caster:
		follow_unit = c
		follow_time = d + 0.25
	damage = dmg
	radius = r
	delay = d


func _ready() -> void:
	if fx_style == "":
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		AbilityFx.dress_area(self)


func _process(delta: float) -> void:
	_time += delta
	if not _warned and warning_lead > 0.0 and _time < delay and delay - _time <= warning_lead:
		if Game.presentation and Audio.enabled and Game.viewer_sees_landing(team, global_position):
			_warned = Audio.play_landing_warning(fx_style, global_position, team) != null
	if follow_unit != null:
		if is_instance_valid(follow_unit) and (_time <= follow_time or (ability != null and ability.follow_caster and not _fired)):
			var p: Vector3 = follow_unit.global_position + follow_offset
			global_position = Vector3(p.x, 0.0, p.z)
		else:
			follow_unit = null
	if not _fired:
		if not visual_only and ability != null and ability.drag_speed > 0.0:
			_drag(delta)
		if _time >= delay and not wait_for_result:
			land()
	elif _time >= delay + 0.25:
		queue_free()


## Takes the circle away without it landing (a canceled Transfer Orbit).
func cancel() -> void:
	_fired = true
	visual_only = true
	queue_free()


func land() -> void:
	if _fired:
		return
	_fired = true
	var old_origin = AirlockKit.effect_origin
	AirlockKit.effect_origin = global_position
	_explode()
	AirlockKit.effect_origin = old_origin


func _explode() -> void:
	if AbilityFx.enabled():
		AbilityFx.area_land(self)
	if visual_only:
		# A client's copy never reports to Game.fx, so it sounds its own landing.
		if sounds_landing and warning_lead <= 0.0 and Game.viewer_sees_landing(team, global_position):
			Audio.play_landing(fx_style, global_position, team)
		return
	Game.emit_fx("area_land", caster if is_instance_valid(caster) else null, global_position, {"ability": ability, "team": team})
	var caught := []
	if ability != null and ability.display_name == "Anchor Drop":
		ability = LoreBondsB.anchor_drop(caster, global_position, ability)
	var inner := ability
	var outer := ability
	if ability != null and ability.inner_radius > 0.0:
		inner = ability.duplicate()
		inner.slow_pct = 0.0
		outer = ability.duplicate()
		outer.stun_duration = 0.0
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward or AirlockKit.separated(global_position, e.global_position):
			continue
		if ability != null and ability.arrival_burst and not AbilityRunner.arrival_clear(global_position, e.global_position):
			continue
		# Ferrite's Slam: only enemies its caster has magnetized.
		if ability != null and ability.magnetized_only and not Magnetize.is_on(e, caster):
			continue
		var reach: float = radius if inner != outer else radius + e.radius
		if Game.flat_dist(global_position, e.global_position) <= reach:
			var dmg: float = damage
			if shared_hits is Dictionary:
				if shared_hits.has(e):
					dmg *= repeat_share
				shared_hits[e] = true
			var impact := outer
			if inner != outer and Game.flat_dist(global_position, e.global_position) <= ability.inner_radius:
				impact = inner
			if not AbilityRunner.hit(caster, e, dmg, impact):
				continue
			if e.is_proc_target():
				caught.append(e)
	if ability != null and ability.land_pull > 0.0:
		_pull_toward_caster(caught)
	if ability != null and ability.slow_field_duration > 0.0 and is_instance_valid(caster):
		var lingering := ability.duplicate() as AbilityData
		lingering.delay = 0.0
		lingering.duration = ability.slow_field_duration
		lingering.stun_duration = 0.0
		if ability.land_field_slow > 0.0:
			lingering.slow_pct = ability.land_field_slow
			lingering.slow_duration = FieldEffect.TICK + 0.05
		var field := FieldEffect.new()
		field.setup(caster, 0.0, lingering)
		field.fx_style = fx_style + "/well"
		get_parent().add_child(field)
		field.global_position = global_position
		if fx_style == "monolith:Q":
			Game.emit_fx("monolith_cue", caster, global_position, {"fx_key": "q_hum"})
	if ability != null and ability.center_pull > 0.0:
		_pull_to_center(caught)
	if ability != null and ability.shockwave_radius > radius:
		_shockwave()


## Grav Well: every enemy it hit is pulled up to land_pull meters in toward
## the caster (or the circle's center if the caster is gone), stopping at
## melee range.
func _pull_toward_caster(caught: Array) -> void:
	var has_caster: bool = caster != null and is_instance_valid(caster) and caster.alive
	var c: Vector3 = caster.global_position if has_caster else global_position
	for e in caught:
		if not is_instance_valid(e) or not e.alive or not e.targetable:
			continue
		var to := Vector3(c.x - e.global_position.x, 0.0, c.z - e.global_position.z)
		var stop: float = (caster.radius + e.radius + 0.3) if has_caster else 0.3
		var dist := minf(ability.land_pull, to.length() - stop)
		if dist <= 0.05:
			continue
		e.knock_to(e.global_position + to.normalized() * dist, maxf(dist / 0.18, 10.0))
		Game.emit_fx("hooked", e, null, {"ability": ability})


## Attract: every enemy it hit is pulled up to center_pull meters toward the
## circle's center.
func _pull_to_center(caught: Array) -> void:
	var pulled := []
	var c := Vector3(global_position.x, 0.0, global_position.z)
	for e in caught:
		if not is_instance_valid(e) or not e.alive or not e.targetable:
			continue
		var to := Vector3(c.x - e.global_position.x, 0.0, c.z - e.global_position.z)
		var dist := minf(ability.center_pull, to.length() - 0.3)
		if dist <= 0.05:
			continue
		var end: Vector3 = e.global_position + to.normalized() * dist
		e.knock_to(end, maxf(dist / 0.2, 10.0))
		if ability.display_name == "Attract" and e.knocked and e.cc_immune_time <= 0.0 and not e.in_stasis():
			pulled.append(e)
		Game.emit_fx("hooked", e, null, {"ability": ability})
	if not pulled.is_empty():
		LoreBondsB.attract(caster, pulled)


## Singularity: while it charges, enemies inside slide toward the center at
## drag_speed. Walking straight out still works from near the rim, but not
## from the middle. Units already being knocked, dashing, in stasis or immune
## to crowd control aren't dragged.
func _drag(delta: float) -> void:
	var c := Vector3(global_position.x, 0.0, global_position.z)
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or not e.alive or not e.is_proc_target() or not e.targetable or AirlockKit.separated(global_position, e.global_position):
			continue
		if e.knocked or e.get("dashing") == true or e.in_stasis() or e.cc_immune_time > 0.0 or e.belay_time > 0.0 or e.move_speed <= 0.0:
			continue
		var to := Vector3(c.x - e.global_position.x, 0.0, c.z - e.global_position.z)
		var d := to.length()
		if d > radius + e.radius or d < 0.4:
			continue
		var step := minf(ability.drag_speed * delta, d - 0.3)
		var dest: Vector3 = e.global_position + to / d * step
		dest = Game.clamp_near(e.global_position, dest)
		e.global_position = Game.slide_past_rocks(e.global_position, dest, e.radius)


## The slowing ring past the blast (Anchor Drop): slows enemies between
## radius and shockwave_radius, and shows its own ring.
func _shockwave() -> void:
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or not e.alive or not e.is_proc_target():
			continue
		var d := Game.flat_dist(global_position, e.global_position)
		if d <= radius + e.radius or d > ability.shockwave_radius + e.radius:
			continue
		e.apply_slow(ability.shockwave_slow_pct, ability.shockwave_slow_duration)
		e.mark_cc(caster, ability.shockwave_slow_duration, false)
	var ring := AreaEffect.new()
	# The visual ring only needs the team saved when Anchor Drop began.
	ring.team = team
	ring.radius = ability.shockwave_radius
	ring.delay = 0.0
	ring.fx_style = fx_style
	ring.visual_only = true
	get_parent().add_child(ring)
	ring.global_position = global_position
