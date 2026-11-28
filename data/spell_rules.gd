class_name SpellRules
extends Resource
## Which utility spells are in the pool, in pick-screen order, and the pair
## each champion class's bots take (also shown as a hint on the pick screen).
## Edit data/spell_rules.tres; nothing here needs a code change. The spells
## themselves are data/spells/<id>.tres (abilities/spells.gd).
## Positionless: a class pair is only a bot default and a hint, never a rule.

## Spell ids in the order the pick screen lists them. A spell file whose id is
## missing here is left out of the pool.
@export var pool := PackedStringArray()
## Champion class -> [D spell id, F spell id] for bots, and the pick-screen hint.
@export var bot_defaults := {}
## The pair for a class missing from bot_defaults.
@export var fallback := PackedStringArray(["jump_drive", "field_medkit"])
## How many spells each player takes.
@export var picks := 2
