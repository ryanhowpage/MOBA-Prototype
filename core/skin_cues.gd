class_name SkinCues
extends Node
## Small sounds of a higher tier skin that no ability makes. A child of Audio.
##
##   audio/sfx/skin_cues/<skin>_kill.wav    rings where its Voyager takes down an enemy Voyager
##   audio/sfx/skin_cues/<skin>_heart.wav   a heartbeat only its own player hears while a badly
##                                          hurt enemy Voyager is near and in sight
##
## A skin has a cue when the file exists (tools/sfx_gen/kits/skins/ makes it).
## It only reads what the screen shows already, so it needs no network messages
## and tells its player nothing the health bars don't.

const DIR := "skin_cues/"
## A heart is heard below this share of health, within this many meters.
const HURT := 0.25
const NEAR := 9.0
## Seconds from beat to beat, at HURT and at the last of the health.
const SLOW := 1.1
const FAST := 0.7
const KILL_DB := -7.0
const HEART_DB := -11.0

var _beat := 0.0


func _ready() -> void:
	Game.unit_died.connect(_on_unit_died)


## `skin`'s file for `cue`, or "".
static func file(skin: String, cue: String) -> String:
	var name := "%s%s_%s" % [DIR, skin, cue]
	return name if skin != "" and Audio._sfx(name) != null else ""


func _on_unit_died(u, killer) -> void:
	if not Audio.enabled or u == null or not is_instance_valid(u) or not u.is_champion:
		return
	if killer == null or not is_instance_valid(killer) or not killer.is_champion or killer == u or not Audio.hears(killer):
		return
	var cue := file(VoyagerSkins.worn(killer), "kill")
	if cue != "":
		Audio.play_at(cue, killer.global_position, KILL_DB)


func _process(delta: float) -> void:
	_beat = maxf(_beat - delta, 0.0)
	if _beat > 0.0 or not Audio.enabled:
		return
	_beat = 0.2
	var me = Game.player
	if me == null or not is_instance_valid(me) or not me.alive:
		return
	var cue := file(VoyagerSkins.worn(me), "heart")
	if cue == "":
		return
	var left := weakest(me)
	if left < HURT:
		Audio.play_ui(cue, HEART_DB)
		_beat = lerpf(FAST, SLOW, left / HURT)


## The smallest share of health among the enemy Voyagers near `me` that the
## viewer sees, or 1. A decoy or an afterimage counts like the Voyager it
## copies, or the silence would give it away.
static func weakest(me) -> float:
	var out := 1.0
	for u in Game.units:
		if is_instance_valid(u) and (u.is_champion or u is Decoy or u is Afterimage) and u.alive and u.team != me.team and u.hp / maxf(u.max_hp, 1.0) < minf(HURT, out) \
				and Game.flat_dist(u.global_position, me.global_position) <= NEAR and Audio.hears(u):
			out = u.hp / maxf(u.max_hp, 1.0)
	return out
