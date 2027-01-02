class_name HoldoutSelect
extends ChampionSelect
## Voyager select for Holdout: your team alone, one to five Voyagers, and the
## bots on it. Everything else is ChampionSelect's.

var map: HoldoutMapData = null


func _map_id() -> String:
	return map.map_id()


func _three() -> bool:
	return false


func _teams() -> Array:
	return [Game.TEAM_BLUE]


func _uses_relics() -> bool:
	return true


func _all_random() -> bool:
	return false


func _build_modes() -> void:
	_mode_pick.opens = true
	_mode_pick.tooltip_text = "Team size"
	for n in range(1, HoldoutMatch.TEAM_MAX + 1):
		_mode_pick.add_item(_size_text(n))
		_mode_pick.set_item_metadata(n - 1, n)
	_mode_pick.item_selected.connect(_on_mode_pick)


static func _size_text(n: int) -> String:
	return "You Alone" if n == 1 else "You And %d Bot%s" % [n - 1, "" if n == 2 else "s"]


func _on_mode_pick(i: int) -> void:
	_team_size = i + 1
	_rebuild_mode()


func _draw_mode(_map: String) -> void:
	_mode_pick.show_mode(_size_text(_team_size), "%s%s" % [map.display_name, " · Hard" if Game.picked_holdout_hard else ""])
	_mode_pick.select(_team_size - 1)


## Bots you didn't choose for are random.
func _lineups(pick: ChampionData) -> Array:
	var row: Array = bot_champions[Game.TEAM_BLUE].slice(0, _team_size)
	row[0] = pick
	return [row, [], []]


func _refresh() -> void:
	super()
	for box: Control in [_enemy_cd_box, _random_box, _trained_box]:
		box.hide()
