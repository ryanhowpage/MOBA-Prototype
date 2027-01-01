class_name VoyagerGrid
extends VBoxContainer
## The right panel of Voyager select while you choose: the search box and
## filters over every Voyager, ten in a row, so the whole roster shows without
## scrolling. The screen says which ones are taken and what a click does.

## A Voyager was clicked; `twice` for a double-click.
signal clicked(d: ChampionData, twice: bool)
## The filters or the search changed what is shown.
signal filtered

const COLUMNS := 10

var filter := preload("res://ui/voyager_filter.gd").new()
var scroll := ScrollContainer.new()
var grid := GridContainer.new()
var tiles: Array[VoyagerTile] = []
## The same tiles by the Voyager's path.
var by_path := {}


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(filter)
	filter.changed.connect(apply)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	scroll.add_child(grid)


func setup(champions: Array) -> void:
	for d: ChampionData in champions:
		var tile := VoyagerTile.make(d)
		tile.gui_input.connect(_on_tile_input.bind(tile))
		if NewContent.is_new_voyager(d):
			tile.note = "New"
		grid.add_child(tile)
		tiles.append(tile)
		by_path[d.resource_path] = tile
	apply()


func _on_tile_input(event: InputEvent, tile: VoyagerTile) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(tile.voyager, event.double_click)


## Takes the sizes of Voyager select's two layouts.
func fit(sizes: Dictionary, small: bool) -> void:
	add_theme_constant_override("separation", sizes.gap)
	filter.set_small(small)
	for tile in tiles:
		tile.custom_minimum_size.y = sizes.tile
		tile.set_font_size(sizes.tile_font)


func apply() -> void:
	var count := 0
	for tile in tiles:
		tile.visible = filter.matches(tile.voyager)
		count += int(tile.visible)
	filter.show_count(count, tiles.size())
	filtered.emit()


func choose(path: String) -> void:
	for tile in tiles:
		tile.on = tile.voyager.resource_path == path


func shown() -> Array[VoyagerTile]:
	return tiles.filter(func(t: VoyagerTile) -> bool: return t.visible)


## The Voyager `step` places on from `path` among those shown, or null.
func stepped(path: String, step: int) -> ChampionData:
	var list := shown()
	if list.is_empty():
		return null
	var at := -1
	for i in list.size():
		if list[i].voyager.resource_path == path:
			at = i
	if at < 0 and step < 0:
		at = 0
	return list[wrapi(at + step, 0, list.size())].voyager


## Brings a tile into view when there are more rows than room.
func reveal(path: String) -> void:
	if by_path.has(path) and is_inside_tree():
		scroll.ensure_control_visible(by_path[path])


## The step for an arrow key, or 0.
static func arrow(key: Key) -> int:
	return {KEY_LEFT: -1, KEY_RIGHT: 1, KEY_UP: -COLUMNS, KEY_DOWN: COLUMNS}.get(key, 0)
