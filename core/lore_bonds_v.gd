class_name LoreBondsV
extends Node

@onready var syn: Synergies = get_parent()


func _ready() -> void:
	syn.ability_cast.connect(_on_cast)
	syn.crossfire.connect(_on_crossfire)


func _on_cast(c, a) -> void:
	if a == null or a.kind != "go_for_launch" or not c is Champion or c.puppet:
		return
	var b := syn.find_bond(c, "twin_launch")
	if b.is_empty() or b.a != c or not b.b.alive:
		return
	if Game.flat_dist(c.global_position, b.b.global_position) <= b.data.params.range_m and syn.fire(b, c, b.b):
		syn.refresh_ability(b.b, "Undock")


func _on_crossfire(b: Dictionary, target) -> void:
	if b.data.bond_id == "blast_and_bore" and syn.fire(b, b.a, b.b, target):
		target.set_meta("cracked_pct", b.data.params.damage_taken_pct)
		syn.mark(target, "cracked", b.data.params.duration_s)


static func pad_landed(c, rider) -> void:
	if not is_instance_valid(Game.synergies) or rider.flyby == null or rider.puppet or not rider.alive:
		return
	var b: Dictionary = Game.synergies.find_bond(rider, "slingshot")
	if not b.is_empty() and b.a == c and b.b == rider and Game.synergies.fire(b, c, rider):
		rider.flyby.prime_assist(rider)


static func taunted(c, target) -> void:
	if not is_instance_valid(Game.synergies) or c.puppet or not target.is_champion or target.team == c.team:
		return
	var b: Dictionary = Game.synergies.find_bond(c, "cold_open")
	if not b.is_empty() and b.a == c and b.b.alive and Game.match_time >= float(b.ready_at):
		Game.synergies.mark(target, "cold_open:%d" % b.b.get_instance_id(), b.data.params.window_s)


static func pressure_cut_bonus(c, target) -> float:
	if not is_instance_valid(Game.synergies) or c.puppet or not target.is_champion or target.in_stasis() or target.can_parry_hit(c):
		return 0.0
	# One bond pays for one cut: Klaxon's taunt, or else Compactor's doors.
	for id in ["cold_open", "both_doors"]:
		var p := LoreBondsT.claim(c, target, id)
		if not p.is_empty():
			return float(p.bonus_damage_pct) / 100.0
	return 0.0
