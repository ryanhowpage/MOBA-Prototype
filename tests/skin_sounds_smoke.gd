extends Node3D
## Headless test for the higher tier skins' own sounds (audio/sfx/skins/):
##   godot --headless --path . res://tests/skin_sounds_smoke.tscn
## Checks that every file belongs to a skin, one of its Voyager's sounds and one
## of its forms, that a Flagship's voice changes with its form, and that the
## other team's Voyager in no skin keeps its usual sounds.
## Exits 1 on any failure.

const DIR := "res://audio/sfx/skins/"
## Sounds a skin can add to a Voyager that has none (or keeps it elsewhere):
## most passives are quiet, and Quasar's charges and most hums are a skin's own.
const EXTRA := ["attack", "hit", "loop", "passive", "passive_feed_core"]

var _failures := 0


func _ready() -> void:
	Game.reset()
	Game.world = self
	var slots := {}
	for f in ResourceLoader.list_directory(DIR):
		var name := f.get_basename()
		var skin := ""
		for id: String in VoyagerSkins.catalog():
			if name.begins_with(id + "_") and id.length() > skin.length():
				skin = id
		_check(skin != "" and SkinKit.of(skin) != null, name + " belongs to a skin")
		if skin == "" or SkinKit.of(skin) == null:
			continue
		var parts := name.trim_prefix(skin + "_").split("_")
		if parts[-1].begins_with("v") and parts[-1].substr(1).is_valid_int():
			_check(ResourceLoader.exists(DIR + "_".join(name.split("_").slice(0, -1)) + ".wav"), name + " has a first take")
			parts.resize(parts.size() - 1)
		# A number is a form, unless the Voyager's own sound ends in one (Monolith's horizon_tick_1).
		var own := "res://audio/sfx/champions/%s_%s.wav" % [VoyagerSkins.catalog()[skin].voyager, "_".join(parts)]
		if parts.size() > 1 and parts[-1].is_valid_int() and not ResourceLoader.exists(own):
			_check(parts[-1].to_int() in range(2, SkinKit.of(skin).forms + 1), name + " is for a form it has")
			parts.resize(parts.size() - 1)
		var slot := "_".join(parts)
		var id: String = VoyagerSkins.catalog()[skin].voyager
		_check(slot in EXTRA or ResourceLoader.exists("res://audio/sfx/champions/%s_%s.wav" % [id, slot]), "%s stands in for one of %s's sounds" % [name, id])
		if not slots.has(skin):
			slots[skin] = {}
		slots[skin][slot] = true
	for skin: String in slots:
		_plays(skin, slots[skin].keys())
	print("SKIN SOUNDS SMOKE: %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


## Each of `skin`'s sounds, as its Voyager wears it at each form's level.
func _plays(skin: String, slots: Array) -> void:
	SkinKit.clear_match()
	var id: String = VoyagerSkins.catalog()[skin].voyager
	var c := _voyager(id, Game.TEAM_BLUE, skin)
	var foe := _voyager(id, Game.TEAM_RED, "")
	for form in range(1, SkinKit.of(skin).forms + 1):
		c.level = 1 if form == 1 else SkinKit.FORM_LEVELS[form - 2]
		SkinKit.grow(c)
		for slot: String in slots:
			var want := ""
			for f in range(1, form + 1):
				var file := "skins/%s_%s%s" % [skin, slot, "" if f == 1 else "_%d" % f]
				want = file if ResourceLoader.exists("res://audio/sfx/%s.wav" % file) else want
			if want == "":
				continue
			_check(Audio.champion_sound(c, slot) == want, "form %d plays %s" % [form, want])
			_check(Audio._ability_part("%s:%s" % [id, slot], "", c) == want, "form %d's builds and marks play %s" % [form, want])
			_check(not Audio.champion_sound(foe, slot).begins_with("skins/"), "the foe in no skin keeps its own " + slot)
			var part := slot.get_slice("_", 1)
			# Drogue's "land" is his jump's (Audio.play_duel_event), not an ability's part.
			if slot.get_slice_count("_") == 2 and part in ["land", "impact", "stun", "heal", "trail"]:
				var st := "%s:%s" % [id, slot.get_slice("_", 0).to_upper()]
				_check(Audio._ability_part(st, part, c) == want and Audio._ability_part(st, part, null, c.team) == want, "form %d's %s lands with %s" % [form, st, want])
				_check(not Audio._ability_part(st, part, foe).begins_with("skins/") and not Audio._ability_part(st, part, null, foe.team).begins_with("skins/"), "and the foe's doesn't")
	c.free()
	foe.free()


func _voyager(id: String, team: int, skin: String) -> Champion:
	var c := Champion.new()
	if skin != "":
		c.set_meta("skin", skin)
	c.apply_data(load("res://data/%s.tres" % id), team)
	add_child(c)
	return c


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("  FAIL ", what)
