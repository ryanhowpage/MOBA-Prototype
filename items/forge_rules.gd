class_name ForgeRules
extends Resource
## Forge Cores: late-game permanent stats. Once a Voyager's item slots hold
## `completed_needed` completed items, the shop sells Forge Cores. Each one
## costs `base_price` plus `price_step` for every Core bought before it, and
## offers two different stats drawn at random from `options` (a stat picked
## `max_per_stat` times stops showing up). Each offer has an
## `overcharge_chance` to be Overcharged (`overcharge_mult` x the value).
## The buyer takes one of the two; there is no reroll and no skipping. The
## Core takes no slot and, like every item, resets each match. Edit
## data/forge_rules.tres.

const PATH := "res://data/forge_rules.tres"
const ITEM_ID := "forge_core"

@export var options: Array = []
@export var base_price := 500
@export var price_step := 50
@export var max_per_stat := 5
@export var completed_needed := 6
@export var overcharge_chance := 0.15
@export var overcharge_mult := 1.5

static var _cached: ForgeRules = null


static func get_rules() -> ForgeRules:
	if _cached == null:
		_cached = load(PATH) as ForgeRules if ResourceLoader.exists(PATH) else null
		if _cached == null:
			_cached = ForgeRules.new()
	return _cached


func find(id: String) -> ForgeOption:
	for o in options:
		if o.id == id:
			return o
	return null


## How many times `champ` has picked option `id` (normal and Overcharged).
static func picks_of(champ, id: String) -> int:
	return int(champ.forge_picks.get(id, 0)) + int(champ.forge_over.get(id, 0))


## Options `champ` can still be offered.
func open_options(champ) -> Array:
	return options.filter(func(o): return max_per_stat <= 0 or picks_of(champ, o.id) < max_per_stat)


## Gold the next Core costs `champ`.
func price(champ) -> int:
	return base_price + price_step * int(champ.forge_bought)


## Completed items in `champ`'s item slots.
static func completed_count(champ) -> int:
	var n := 0
	for i in Inventory.ITEM_SLOTS:
		var it: ItemData = champ.inventory.slots[i]
		if it != null and it.tier == "completed":
			n += 1
	return n


## Why `champ` can't buy a Core now, or "" (shop and gold checks aside).
func why_not(champ) -> String:
	if not champ.forge_offer.is_empty():
		return "Pick a stat from your last Forge Core first"
	if completed_count(champ) < completed_needed:
		return "Needs %d completed items" % completed_needed
	if open_options(champ).size() < 2:
		return "Every stat is maxed"
	return ""


## Two different random offers: [{"id", "over"}, ...].
func roll(champ, rng: RandomNumberGenerator = null) -> Array:
	var pool := open_options(champ)
	var out := []
	for _i in 2:
		if pool.is_empty():
			break
		var at := rng.randi_range(0, pool.size() - 1) if rng != null else randi() % pool.size()
		var o: ForgeOption = pool[at]
		pool.remove_at(at)
		var over := (rng.randf() if rng != null else randf()) < overcharge_chance
		out.append({"id": o.id, "over": over})
	return out


## Adds every Forge pick of `champ` into the stat bonuses `b`.
func add_bonuses(champ, b: Dictionary) -> void:
	for o in options:
		var n := float(champ.forge_picks.get(o.id, 0)) + float(champ.forge_over.get(o.id, 0)) * overcharge_mult
		if n <= 0.0:
			continue
		for k in o.stats:
			b[k] = float(b.get(k, 0.0)) + float(o.stats[k]) * n
