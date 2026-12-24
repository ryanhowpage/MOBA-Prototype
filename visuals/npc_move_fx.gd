class_name NpcMoveFx
extends RefCounted
## Model poses for the Relay Leviathan's slam (entities/relay_beast.gd).
## Played by FxDirector from the "npc_move" (it winds up) and "npc_impact"
## (it lands) events, offline and online alike. Presentation only. The slam's
## ring and burst come from "beast_slam_windup" and "beast_slam".


## A move winds up: the model's pose.
static func move(ev: Dictionary) -> void:
	var a := _anim(ev)
	if a != null:
		a.move(str(ev.get("mv", "")), float(ev.get("dur", 1.0)))


## A move lands: the model's impact pose.
static func impact(ev: Dictionary) -> void:
	var a := _anim(ev)
	if a != null:
		a.impact(str(ev.get("mv", "")))


static func _anim(ev: Dictionary) -> LeviathanAnim:
	if not Game.presentation:
		return null
	return MonsterAnim.of(ev.get("unit")) as LeviathanAnim
