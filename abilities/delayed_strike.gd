class_name DelayedStrike
extends Node3D
## A hit that lands a set time after it was fired: shots that arrive "a beat
## late". Reusable for any Voyager whose attacks or abilities land later than
## they are fired (Tachyon's Lead Shot, Echo Round and Causality Loop).
##
## Two modes:
##   point: lands on a spot (global_position) after `delay`, hitting every
##          enemy within `radius` with AbilityRunner.hit (the ability's slows
##          and stuns too), and reveals each enemy it hits for reveal_duration.
##          A shrinking ring on the ground shows when and where it lands.
##   unit:  follows `target` and hits only it after `delay`, for a flat
##          `damage` of `damage_type` (an echo or replay of an auto-attack).
##          A small clock ring ticks down over the target until it lands.
## Either way, when it lands a tracer streaks in from `origin` (where it was
## fired from), so the late hit reads as the shot that was fired earlier.
## Online clients get a visual_only copy that only draws (the server deals
## the damage); DedicatedServer._collect_effects describes it as "dstrike".
## Causality Loop replays are flagged `loop`: a LoopTally over each target
## counts how many are still queued on it (synced as "loop" in "dstrike").

## Group of unit strikes that replay a Causality Loop attack.
const LOOP_GROUP := "loop_strikes"

## Seconds the node stays after landing so AbilityFx can draw the hit.
const LINGER := 0.35
## unit mode: seconds after a leaping target lands before a held strike hits.
const LAND_GRACE := 0.1
## A held strike is only pushed back (and resent) when it moves by more than this.
const RESYNC_SLACK := 0.02

var caster = null
var team := 0
var mode := "point"
var target = null
var origin := Vector3.ZERO
var damage := 0.0
var damage_type := Unit.DMG_KINETIC
var radius := 1.5
var delay := 1.0
var ability: AbilityData = null
## Which effect recipe draws it (FxCatalog key); see Skillshot.fx_style.
var fx_style := ""
## A Causality Loop replay (ability kind "replay"): counted by LoopTally.
var loop := false
var visual_only := false
## point mode: a client's copy of a strike that really lands on the server, so
## it sounds its own landing (net/client_world.gd), like AreaEffect.
var sounds_landing := false
## unit mode: hit through AbilityRunner.hit, so it counts as ability damage
## (Payload's Laser Designator).
var as_ability := false
## point mode: the Paint cast (PayloadKit) this spot belongs to, or -1.
var paint_cast := -1
## Overwatch (PayloadKit.strike_cut) already took its time off this strike.
var _cut := false
var _time := 0.0
var _landed := false


## A strike on the ground at the node's position (set it after add_child).
func setup_point(c, dmg: float, a: AbilityData) -> void:
	caster = c
	team = c.team
	mode = "point"
	ability = a
	damage = dmg
	damage_type = AbilityRunner.damage_type_of(a)
	radius = a.radius
	delay = a.delay
	origin = c.global_position


## A strike that follows `t` and hits it alone, `dmg` after `secs` seconds.
## `a` (optional) names the recipe and carries no crowd control here.
func setup_unit(c, t, dmg: float, kind: int, secs: float, a: AbilityData = null) -> void:
	caster = c
	team = c.team
	mode = "unit"
	target = t
	ability = a
	damage = dmg
	damage_type = kind
	delay = secs
	radius = 0.6
	origin = c.global_position
	loop = a != null and a.kind == "replay"


func _ready() -> void:
	if fx_style == "" and caster != null and ability != null:
		fx_style = FxCatalog.key_for(caster, ability)
	if loop and mode == "unit":
		add_to_group(LOOP_GROUP)
		if AbilityFx.enabled() and target != null and is_instance_valid(target):
			LoopTally.track(target, fx_style)
	if AbilityFx.enabled():
		BeamFx.dress_delayed.call_deferred(self)


## Causality Loop replays still waiting to land on `t`.
static func queued_on(t) -> int:
	if t == null or not is_instance_valid(t) or not t.is_inside_tree():
		return 0
	var n := 0
	for s in t.get_tree().get_nodes_in_group(LOOP_GROUP):
		if s.target == t and not s._landed and not s.is_queued_for_deletion():
			n += 1
	return n


## Set when Overwatch shortened a pending strike: the server sends it again
## (same "sid") so clients move their warning to the new impact time.
var resync := false


## Seconds left before it lands (0 once it has).
func time_left() -> float:
	return maxf(0.0, delay - _time)


func _process(delta: float) -> void:
	_time += delta
	if not _cut and not visual_only and not _landed:
		var cut: float = PayloadKit.strike_cut(caster)
		if cut > 0.0:
			_cut = true
			delay = maxf(_time, delay - cut)
			resync = true
	if mode == "unit":
		if target != null and is_instance_valid(target) and target.alive:
			global_position = Vector3(target.global_position.x, 0.0, target.global_position.z)
		elif not _landed:
			# The target died or left: the echo fizzles.
			queue_free()
			return
	if mode == "unit" and not visual_only and not _landed:
		# The target is mid long jump (Summit's Peak Drop, Drogue's Drop,
		# Parsec Jump) and would still be in the air when this lands: it
		# can't be hit there, so the strike waits and lands on it where it
		# touches down. Pushed back as soon as the jump starts, so clients
		# get the new time (resync) well before their copy would land.
		var air = target.get("jump_time")
		if air != null and float(air) > 0.0 and _time + float(air) + LAND_GRACE > delay + RESYNC_SLACK:
			delay = _time + float(air) + LAND_GRACE
			resync = true
	if not _landed and _time >= delay:
		_landed = true
		if loop:
			remove_from_group(LOOP_GROUP)
		if AbilityFx.enabled():
			BeamFx.delayed_land(self)
		if not visual_only:
			_land()
		elif sounds_landing and Game.viewer_sees_landing(team, global_position):
			# A client's copy never reports to Game.fx, so it sounds its own landing.
			Audio.play_landing(fx_style, global_position, team)
	if _landed and _time >= delay + LINGER:
		queue_free()


func _land() -> void:
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = global_position
	_land_at_origin()
	AirlockKit.effect_origin = previous


func _land_at_origin() -> void:
	var src = caster if (caster != null and is_instance_valid(caster)) else null
	if mode == "unit":
		if target == null or not is_instance_valid(target) or not target.alive or target.team == team:
			return
		if as_ability and ability != null:
			if src != null:
				Game.emit_fx("passive", src, null, {"target": target, "effect": "strike"})
			AbilityRunner.hit(src, target, damage, ability)
			return
		var was_source = Unit.pending_source
		if ability != null:
			Unit.pending_source = ability
		target.take_damage(damage, src, damage_type)
		Unit.pending_source = was_source
		if ability != null:
			Game.emit_fx("ability_hit", target, null, {"ability": ability, "source": src})
		return
	if src != null:
		Game.emit_fx("area_land", src, global_position, {"ability": ability})
	var c := global_position
	for e in Game.enemies_of(team):
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive or not e.targetable:
			continue
		if Game.flat_dist(c, e.global_position) > radius + e.radius:
			continue
		var share := 1.0
		if paint_cast >= 0:
			share = PayloadKit.paint_share(src, e, paint_cast, ability)
			if share <= 0.0:
				continue
		AbilityRunner.hit(src, e, damage * share, ability)
		if ability != null and ability.reveal_duration > 0.0 and is_instance_valid(e) and e.alive:
			e.reveal_to(src.team if src != null and is_instance_valid(src) else team, ability.reveal_duration)
	if paint_cast >= 0:
		PayloadKit.spot_resolved(src, paint_cast)
