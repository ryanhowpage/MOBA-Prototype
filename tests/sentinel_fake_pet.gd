extends Node3D
## Stand-in killer for tests/sentinel_camp_smoke.gd: not a Voyager, but owned
## by one (like a pet), so the Sentinel's buff goes to its owner.

var is_champion := false
var is_pet := true
var is_monster := false
var team := 0
var owner_champ = null
