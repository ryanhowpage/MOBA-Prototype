class_name LoreBondsW1
extends Node
## Voyager Test wave 1 triggers. Nobody Saw Her uses Synergies' generic rival reward.

var syn: Synergies


func _ready() -> void:
	syn = get_parent()
	syn.ability_cast.connect(_cast)
	syn.ability_hit.connect(_hit)
	syn.rescue_ready.connect(_rescue)


func _cast(c, a: AbilityData) -> void:
	if a == null or a.key != "R" or a.kind != "red_alert":
		return
	var b := LoreBondsA._bond("doors_shut", c)
	if not b.is_empty() and c == b.a and LoreBondsA._near(c, b.b, b.data.params.range_m) and syn.fire(b, c, b.b):
		syn.refresh_ability(b.b, "Seal Off")


func _hit(c, target, a: AbilityData) -> void:
	if a == null or a.display_name != "Provoke" or not is_instance_valid(c) or not is_instance_valid(target):
		return
	if not target.is_champion or target.team == c.team:
		return
	var b := LoreBondsA._bond("stowed_in_the_hold", c)
	if not b.is_empty() and c == b.a and b.b.alive:
		LoreBondsA.arm_followup(b, c, b.b, target, "Jump Ship")


static func core_drill_stun(c, target) -> void:
	var b := LoreBondsA._bond("deep_bore", c)
	if not b.is_empty() and c == b.a and b.b.alive and target.is_champion and target.alive and target.team != c.team:
		LoreBondsA.arm_followup(b, c, b.b, target, "Spanner Swing")


func _rescue(b: Dictionary, hurt, rescuer) -> void:
	if b.data.bond_id != "everyone_out" or hurt != b.b or not syn.fire(b, rescuer, hurt):
		return
	syn.refresh_ability(rescuer, "All Hands")
	syn.arm(rescuer, "All Hands", "everyone_out", INF)
	syn.rescue_order(rescuer, hurt, "All Hands", INF, b.data.params.range_m)
