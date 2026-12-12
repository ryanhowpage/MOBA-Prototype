extends RefCounted

## Drawbar only casts on a real linked enemy. Add a second endpoint in
## shared roster smokes whose match normally supplies just one opponent.
static func link_enemy(c, enemy) -> Champion:
	var other := Champion.new()
	other.apply_data(enemy.data, enemy.team)
	enemy.get_parent().add_child(other)
	other.global_position = enemy.global_position + Vector3.BACK * 1.5
	other.set_process(false)
	CouplerKit.add_link(c, enemy, other)
	return other
