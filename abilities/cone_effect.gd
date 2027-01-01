class_name ConeEffect
extends Node3D
## An instant cone (Ion's Static Fan): the moment it is added to the world it
## hits every enemy minion and Voyager within `length` meters of the caster and
## inside an `angle`-degree wedge around `dir`, applying its ability's slow or
## stun, then lingers briefly so AbilityFx can draw the blast. With
## `shield_hp_per_champion_hit` the caster is shielded for a share of its max
## health per enemy Voyager hit. With a knockback each enemy hit is blown that
## far straight away from the caster (Gyre's Squall). Online clients get a visual_only copy that
## only draws; the server decides hits.

## Seconds the node stays around for its effects after the hit.
const LINGER := 0.45

var caster = null
var team := 0
var damage := 0.0
var band_amount := 0.0
var dir := Vector3.FORWARD
var length := 6.0
var angle := 60.0
var ability: AbilityData = null
## Everyone hit is flung this way and this far, instead of straight away by the
## ability's knockback (Comet's Tail Spin).
var fling := Vector3.ZERO
## Which effect recipe draws it (FxCatalog key); see Skillshot.fx_style.
var fx_style := ""
var visual_only := false
var _time := 0.0
var _fired := false


func setup(c, d: Vector3, dmg: float, a: AbilityData) -> void:
	caster = c
	team = c.team
	ability = a
	damage = dmg
	if a.band_width > 0.0:
		band_amount = a.band_true_damage + a.band_true_ad_ratio * c.attack_damage
	var flat := Vector3(d.x, 0.0, d.z)
	dir = flat.normalized() if flat.length() > 0.001 else Vector3.FORWARD
	length = a.cast_range
	angle = a.cone_angle


func _ready() -> void:
	rotation.y = atan2(dir.x, dir.z)
	if fx_style == "" and caster != null:
		fx_style = FxCatalog.key_for(caster, ability)
	if AbilityFx.enabled():
		# Once the caster has placed it (right after add_child).
		AbilityFx.dress_cone.call_deferred(self)


func _process(delta: float) -> void:
	_time += delta
	var delay := ability.delay if ability != null and ability.rectangle_width > 0.0 else 0.0
	if not _fired and not visual_only and delay > 0.0:
		if not is_instance_valid(caster) or not caster.alive or caster.is_stunned() or caster.is_silenced() \
				or caster.in_stasis() or caster.knocked:
			queue_free()
			return
	if not _fired and delay > 0.0 and is_instance_valid(caster):
		# The strike lands where the caster is (Axe Drop's glint rides on
		# Summit), not where the wind-up started.
		global_position = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
	if not _fired and _time >= delay:
		_fired = true
		if not visual_only:
			_strike()
	if _time >= delay + LINGER:
		queue_free()


## True if a unit at `p` with radius `r` is inside the cone from `origin`.
static func covers(origin: Vector3, d: Vector3, len: float, angle_deg: float, p: Vector3, r: float) -> bool:
	var to := Vector3(p.x - origin.x, 0.0, p.z - origin.z)
	var dist := to.length()
	if dist > len + r:
		return false
	if dist <= r + 0.3:
		return true  # standing on the caster
	var half := deg_to_rad(angle_deg * 0.5)
	var off := absf(d.signed_angle_to(to, Vector3.UP))
	if off <= half:
		return true
	# The unit's body can poke into the wedge past its edge.
	return off <= half + PI * 0.5 and dist * sin(off - half) <= r


static func in_band(origin: Vector3, d: Vector3, len: float, half_w: float, p: Vector3, r: float) -> bool:
	var delta := p - origin
	var along := delta.dot(d)
	return along >= 0.0 and along <= len + r and absf(delta.dot(Vector3(-d.z, 0.0, d.x))) <= half_w


func _strike() -> void:
	var previous = AirlockKit.effect_origin
	AirlockKit.effect_origin = global_position
	_strike_at_origin()
	AirlockKit.effect_origin = previous


func _strike_at_origin() -> void:
	if not is_instance_valid(caster) or not caster.alive:
		return
	var origin := global_position
	if fx_style == "summit:W":
		Game.emit_fx("axe_drop_strike", caster, origin, {"ability": ability, "source": caster, "point": origin + dir})
	var champs := 0
	for e in Game.enemies_of(team):
		if e.is_structure or e.is_ward or not is_instance_valid(e) or not e.alive:
			continue
		if ability != null and ability.rectangle_width > 0.0:
			var offset: Vector3 = e.global_position - origin
			var along := offset.dot(dir)
			var across := absf(offset.dot(Vector3(-dir.z, 0.0, dir.x)))
			var past_end := along - clampf(along, 0.0, length)
			var past_side := maxf(0.0, across - ability.rectangle_width * 0.5)
			if past_end * past_end + past_side * past_side > e.radius * e.radius:
				continue
		elif not covers(origin, dir, length, angle, e.global_position, e.radius):
			continue
		if not AbilityRunner.hit(caster, e, damage, ability):
			continue
		if ability != null and ability.band_width > 0.0 and is_instance_valid(e) and e.alive:
			if in_band(origin, dir, length, ability.band_width * 0.5, e.global_position, e.radius):
				AbilityRunner.true_hit(caster, e, band_amount, ability)
		if fling != Vector3.ZERO and e.alive:
			e.knock_to(e.global_position + fling, maxf(ability.speed, 12.0))
		elif ability != null and ability.knockback > 0.0 and e.alive:
			# Gyre's Squall: blown straight away from the caster.
			var away := Vector3(e.global_position.x - origin.x, 0.0, e.global_position.z - origin.z)
			if away.length() < 0.05:
				away = dir
			e.knock_to(e.global_position + away.normalized() * ability.knockback, maxf(ability.speed, 12.0))
		if e.is_champion:
			champs += 1
	if ability != null and ability.shield_hp_per_champion_hit > 0.0 and champs > 0 \
			and caster != null and is_instance_valid(caster) and caster.alive:
		caster.grant_shield(caster.max_hp * ability.shield_hp_per_champion_hit * champs, 2.5, caster)
		Game.emit_fx("shielded", caster, null, {"ability": ability, "source": caster})
