extends PassiveData

@export var crack_delay: float
@export var crust_cap_s: float
@export var ring_cap: int
@export var window_s: float
@export var window_max_s: float
## Thin Crust's eruption: damage (+ per level, + share of bonus health), radius and knock-up.
@export var crust_damage := 30.0
@export var crust_damage_per_level := 3.0
@export var crust_bonus_hp := 0.03
@export var crust_radius := 1.5
@export var crust_knockup := 0.5
