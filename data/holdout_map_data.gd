class_name HoldoutMapData
extends Resource
## One Holdout map: its name, what the map screen says about it, and where its
## layout is. The numbers on the ground come from tools/holdout_maps/layouts.py.
## data/holdout/rules.tres lists the maps in the order they open.

## The match's map id is "holdout_" + this (MatchSetup.map_title knows it).
@export var id := "shell"
@export var display_name := "The Shell"
## One line under the name on the map screen.
@export var tagline := ""
## What the map is like to hold, for the map screen.
@export_multiline var about := ""
## The map's own trick, as a name and one sentence.
@export var gimmick_name := ""
@export_multiline var gimmick_text := ""
## The script behind it, a HoldoutTrick: the map's walls, its look and what the
## team can do there.
@export var trick: Script
@export_file("*.json") var layout_path := ""
## From which wave each landing of the layout (pads, then mids) is used.
@export var landing_from_wave := PackedInt32Array([1])
## What the players call each landing ("The Landing", "Halfway").
@export var landing_names := PackedStringArray(["The Landing"])
## The most landings one wave uses (0: all that are open), and with one or two
## players.
@export var landings_at_once := 0
@export var landings_at_once_small := 0
## Each Core's health.
@export var core_hp := 4000.0
@export var gate_hp := 1800.0
@export var gate_armor := 40.0
## The picture on the map screen.
@export var picture: Texture2D


func map_id() -> String:
	return "holdout_" + id


## False while the map is only announced on the map screen.
func built() -> bool:
	return layout_path != ""


func layout() -> Dictionary:
	var d = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	return d if d is Dictionary else {}
