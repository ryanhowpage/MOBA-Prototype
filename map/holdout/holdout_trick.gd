class_name HoldoutTrick
extends Node3D
## What makes one Holdout map its own: its walls, its look and the trick the
## team can use on it. Each map extends this in a file of its own
## (HoldoutMapData.trick), so a new map needs no change to the mode. Everything
## here has a harmless default: override what the map needs.
##
## Simulation runs in the match's order: HoldoutMap.build makes it (setup, then
## draw when there is a picture), HoldoutDirector calls the rest. Anything drawn
## must wait for Game.presentation.

## Something for the line under the wave plate ("Front Hatch Locked").
signal called(text: String, color: Color)
## The break window has to be built again.
signal changed

var map: HoldoutMapData = null


# --------------------------------------------------------------- building it

## Sets Game.walls (and Game.team_walls and Game.team_doors, where the players
## and the enemies don't walk the same way). `segs`: the rails at the edge.
func setup(layout: Dictionary, segs: PackedVector4Array, half: float) -> void:
	Game.walls = LaneWalls.new(segs, HoldoutMap.WALL_THICKNESS, PackedVector3Array(), half, HoldoutMap.polys(layout.blocks))


## The map's floor, sky and everything that doesn't move, under `root`.
func draw(_parent: Node3D, _root: Node3D, _layout: Dictionary) -> void:
	pass


## The towers, gates, Cores and landings stand (Game.map_info is complete).
func built(_info: Dictionary) -> void:
	pass


# --------------------------------------------------------------- the match

## Every physics step while the match runs.
func tick(_delta: float) -> void:
	pass


func wave_started(_wave: int) -> void:
	pass


func break_started(_next_wave: int) -> void:
	pass


## A boss fell; `wave` is the one it came with.
func boss_fell(_wave: int) -> void:
	pass


## The landings wave `w` uses, out of `at` (indexes into HoldoutDirector.landings).
## What the break window shows and what lands both follow it. Never empty.
func landings_used(_w: int, at: Array) -> Array:
	return at


## G (interact) from `champ`: why it can't, "" when it did something, or null
## when there is nothing of the map's here, so a ruin may answer instead.
func interact(_champ):
	return null


## A bot's turn to use the trick. True when it did or is on its way: the bot
## does nothing else this time. Only asked when nothing is more urgent.
func bot_turn(_bot: HoldoutBot, _director: HoldoutDirector) -> bool:
	return false


# --------------------------------------------------------------- the screens

## What the players call each Core, in map_info.cores' order, on a map with
## more than one ("Left Core").
func core_names() -> Array:
	return []


## A row of the card at the top left: [name, value], or nothing.
func side_row() -> Array:
	return []


## The landings the break window shows for wave `w` besides the ones that are
## used (a locked one): indexes.
func landings_shown(_w: int) -> Array:
	return []


## Something under landing `at` in the break window, such as a button, or null.
## Built again whenever `changed` is emitted.
func break_part(_w: int, _at: int) -> Control:
	return null


## Something for the whole break window (a choice after a boss), or null.
func break_panel(_w: int) -> Control:
	return null


## Places on the minimap: [position, color, filled] each.
func minimap_marks() -> Array:
	return []
