class_name ReactorPageRules
extends Resource
## The Reactor (the pre-match point page; not the Delta Reactor objective,
## which is ReactorRules): every player sets a page in Voyager select
## (core/reactor_page.gd). Spend `base_points` across three trees whose rows
## open top to bottom; once any tree holds `module_gate` points, take one
## Module for `module_cost`. One optional Strain adds `strain_points`. Pages
## are saved per player (up to `page_slots`); each Voyager remembers the last
## page used and always has a Recommended page (also the page bots use).
## Edit data/reactor_page.tres; nothing here needs a code change.

const PATH := "res://data/reactor_page.tres"
const TREES := ["weapons", "hull", "systems"]

@export var base_points := 21
@export var strain_points := 2
## Points a row holds when full, top to bottom (index = row).
@export var row_caps := PackedInt32Array([4, 1, 4, 1])
## Points one tree needs before a Module can be taken.
@export var module_gate := 10
@export var module_cost := 1
@export var max_strains := 1
@export var page_slots := 10
## Every node, Module and Strain (ReactorPageOption).
@export var options: Array = []
## Champion class -> page {"nodes": {id: points}, "module": id, "strain": id}.
## Recommended pages for players and the page every bot uses.
@export var recommended := {}

static var _cached: ReactorPageRules = null
## Options find() has looked up, by id, and the `options` list they came from.
var _found := {}
var _found_in: Array = []


static func get_rules() -> ReactorPageRules:
	if _cached == null:
		_cached = load(PATH) as ReactorPageRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = ReactorPageRules.new()
	return _cached


func find(id: String) -> ReactorPageOption:
	# Asked dozens of times a frame, so the option found for each id is kept.
	var known: ReactorPageOption = _found.get(id)
	if known != null and known.id == id and is_same(_found_in, options):
		return known
	if not is_same(_found_in, options):
		_found.clear()
		_found_in = options
	for o in options:
		if o.id == id:
			_found[id] = o
			return o
	return null


## Nodes on `tree`, row `row`, in data order.
func row_nodes(tree: String, row: int) -> Array:
	return options.filter(func(o): return o.is_node() and o.tree == tree and o.row == row)


## Modules in class group `group`, in data order.
func modules_in(group: String) -> Array:
	return options.filter(func(o): return o.is_module() and o.group == group)


func strains() -> Array:
	return options.filter(func(o): return o.is_strain())


## Class groups in display order.
func groups() -> Array:
	var out := []
	for o in options:
		if o.is_module() and not out.has(o.group):
			out.append(o.group)
	return out
