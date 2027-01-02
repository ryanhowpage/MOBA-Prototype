class_name RamEffect
extends Node
## A charge that hits what it runs through (AbilityData kind "ram": Q.U.I.N.N.'s
## Ram, Accretor's Roll). It rides along with its caster while the caster
## dashes: every enemy within the ability's radius of the caster is hit once
## (damage and crowd control through AbilityRunner.hit) and knocked
## `knockback` meters, ahead along the charge or, with knock_aside, out to
## whichever side of the path it stood on. It ends when the dash does.
## Server and offline only: online clients see the dash (the caster moves),
## the cast's dash trail and each hit's impact, all from existing events.

var caster = null
var ability: AbilityData = null
var dir := Vector3.FORWARD
var damage := 0.0
var _hit := {}
var _started := false
var _age := 0.0


func setup(c, d: Vector3, dmg: float, a: AbilityData) -> void:
	caster = c
	dir = Vector3(d.x, 0.0, d.z).normalized()
	damage = dmg
	ability = a


func _process(delta: float) -> void:
	_age += delta
	if caster == null or not is_instance_valid(caster) or not caster.alive:
		queue_free()
		return
	if caster.dashing:
		_started = true
	_sweep()
	# The dash starts the frame after the cast; give it a moment, then stop
	# with it (or after a safety cap).
	if (_started and not caster.dashing) or (not _started and _age > 0.25) or _age > 3.0:
		queue_free()


func _sweep() -> void:
	var c: Vector3 = caster.global_position
	var r: float = ability.radius if ability != null else 1.2
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or not e.alive or e.is_structure or e.is_ward or not e.targetable or _hit.has(e):
			continue
		if Game.flat_dist(c, e.global_position) > r + e.radius:
			continue
		_hit[e] = true
		if not AbilityRunner.hit(caster, e, damage, ability):
			continue
		if ability != null and ability.refund_on_kill > 0.0 and e.counts_as_voyager() and caster.has_method("watch_refund"):
			# Salvage Cutter: a Voyager it hit dying soon after, to anyone, refunds it.
			caster.watch_refund(e, ability, 3.0)
		if not e.alive or ability == null or ability.knockback <= 0.0:
			continue
		var away := dir
		if ability.knock_aside:
			var rel := Vector3(e.global_position.x - c.x, 0.0, e.global_position.z - c.z)
			var side := signf(dir.x * rel.z - dir.z * rel.x)
			if side == 0.0:
				side = 1.0
			away = Vector3(-dir.z, 0.0, dir.x) * side
		e.knock_to(e.global_position + away * ability.knockback, maxf(ability.speed, 12.0))
