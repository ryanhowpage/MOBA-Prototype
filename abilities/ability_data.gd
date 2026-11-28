class_name AbilityData
extends Resource
## One ability. `kind` picks the behaviour; the other fields tune it.
## skillshot: a straight projectile that hits the first enemy unit it touches.
## dash:      moves the caster toward the cursor, up to cast_range.
## area:      a circle at the cursor that deals damage after `delay` seconds.
## empower:   the next auto-attack within `duration` seconds deals bonus damage.
## shield:    absorbs damage for `duration` seconds (caster only).
## ally_shield: shields the allied champion nearest the cursor within
##             cast_range (or the caster if none), for `duration` seconds.
## ally_heal:  heals the allied champion nearest the cursor within cast_range
##             (or the caster). Wounds reduce it.
## engage_dash: dashes toward the cursor, up to cast_range, then hits every
##             enemy within `radius` of where it lands.
##
## Any ability that hits enemies (skillshot, area, engage_dash) also applies
## `stun_duration` and `slow_pct` / `slow_duration` to each enemy it hits.
## With cast_range 0, an area lands on the caster itself.

@export var key := "Q"
@export var display_name := "Ability"
@export_enum("skillshot", "dash", "area", "empower", "shield", "ally_shield", "ally_heal", "engage_dash") var kind: String = "skillshot"
@export var cooldown := 6.0
@export var mana_cost := 40.0
## Base damage (or shield or heal amount). Grows 8% per champion level.
@export var damage := 50.0
## Extra damage as a share of the caster's attack damage.
@export var ad_ratio := 0.0
## Extra damage (or shield) as a share of the caster's ability power (from items).
@export var ap_ratio := 0.0
@export var cast_range := 8.0
@export var speed := 20.0
@export var width := 0.6
@export var radius := 2.0
@export var delay := 0.0
@export var duration := 0.0

@export_group("Crowd control and allies")
## Seconds each enemy hit can't move, attack or cast.
@export var stun_duration := 0.0
## Movement slow on each enemy hit, as a share: 0.3 means 30% slower.
@export var slow_pct := 0.0
@export var slow_duration := 0.0
## ally_shield / ally_heal: the caster also gets it when it targets someone else.
@export var also_caster := false
