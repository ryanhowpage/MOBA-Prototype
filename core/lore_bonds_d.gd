class_name LoreBondsD
extends Node


func _ready() -> void:
	get_parent().ability_hit.connect(_hit)


func _hit(c, target, ability) -> void:
	if ability != null and ability.display_name == "Snag":
		setup(c, target, "tied_off", "Sail Shot")


static func setup(c, target, id: String, follow: String) -> void:
	if not target.counts_as_voyager() or not is_instance_valid(c) or c.team == target.team:
		return
	var bond := LoreBondsC.bond(c, id)
	if bond.is_empty() or c != bond.a or not bond.b.alive or not Game.synergies.fire(bond, c, bond.b, target):
		return
	Game.synergies.mark(target, id + ":" + str(bond.b.get_instance_id()), bond.data.params.window_s)
	Game.synergies.arm(bond.b, follow, id, bond.data.params.window_s)
	if id == "escort_chain":
		Game.synergies.refresh_ability(bond.b, follow)


static func follow_params(c, target, id: String, ability: String) -> Dictionary:
	var bond := LoreBondsC.bond(c, id)
	if bond.is_empty() or c != bond.b or not Game.synergies.has_mark(target, id + ":" + str(c.get_instance_id())):
		return {}
	if not Game.synergies.consume_armed(c, ability, id):
		return {}
	return bond.data.params


static func eruption(c, pos: Vector3) -> Dictionary:
	var bond := LoreBondsC.bond(c, "sleepers_spring")
	if bond.is_empty() or c != bond.b or Game.match_time < bond.ready_at:
		return {}
	if LoreBondsB.zone_at(bond.a, "Cryo Field", pos) != null and Game.synergies.fire(bond, c, bond.a):
		return bond.data.params
	return {}
