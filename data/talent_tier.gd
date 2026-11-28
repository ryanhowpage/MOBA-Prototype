class_name TalentTier
extends Resource
## A talent choice that opens at `level`: spend a skill point to take one of
## `options` (TalentOption, normally two). The choice lasts the whole match.

@export var level := 10
@export var options: Array = []
