class_name ReactorPageOption
extends Resource
## One choice on a Reactor page (data/reactor_page.tres, core/reactor_page.gd): a tree
## node, a Module (the keystone) or a Strain (a drawback for extra points).
##
## Tree nodes sit in one of three trees (weapons, hull, systems), on row 0-3.
## Rows 0 and 2 take up to `max_points` points each, shared by the row's
## nodes up to the row's cap; rows 1 and 3 take one node with one point.
## A node's `stats` are given once per point it holds. Its effect, if any,
## lives in core/reactor_page_nodes.gd, keyed by `id`, and reads `values`.
##
## Modules belong to a class group (`group`, a champion class); any Voyager
## may take any Module. Effects live in core/reactor_page_modules_a.gd (Assassin,
## Fighter, Mage), _b.gd (Marksman, Tank, Engage) and _c.gd (Warden,
## Enchanter), keyed by `id`.
##
## Strains give `stats` once (usually negative) plus an effect in
## core/reactor_page_nodes.gd.

const KIND_NODE := "node"
const KIND_MODULE := "module"
const KIND_STRAIN := "strain"

## Stable id, saved in pages and sent over the network ("power_coil").
@export var id := ""
@export_enum("node", "module", "strain") var kind: String = "node"
## Player-facing name, Title Case.
@export var display_name := ""
## Tooltip text, sentence case, numbers written out.
@export_multiline var description := ""

@export_group("Tree node")
@export_enum("weapons", "hull", "systems") var tree: String = "weapons"
## 0-3, top to bottom.
@export var row := 0
## Most points this node can hold (4 on point rows, 1 on pick rows).
@export var max_points := 1

@export_group("Module")
## The champion class whose group the Module sits in.
@export var group := ""
## Seconds between triggers for Modules with a cooldown (0 = none). Shown as
## a ring on the HUD icon.
@export var cooldown := 0.0

@export_group("Numbers")
## Champion stat key -> amount per point (Strains and Modules: once). Keys are
## item stats (max_hp, ability_haste, attack_speed_pct, max_hp_pct, ...).
## "adaptive" gives NRG, or 60% as KIN, by the build (like relics).
@export var stats := {}
## Effect numbers by name, read by the effect code (ReactorPage.value).
## Per point for tree nodes.
@export var values := {}
## Glyph name for the icon (art/reactor/<id>.png when drawn).
@export var icon_hint := ""
## How much bots like it when building a page by hand (Recommended pages are
## set in data/reactor_page.tres, so this is only a tie-breaker).
@export var bot_weight := 0.0


func is_node() -> bool:
	return kind == KIND_NODE


func is_module() -> bool:
	return kind == KIND_MODULE


func is_strain() -> bool:
	return kind == KIND_STRAIN
