extends Node3D
## Unit.preview_damage counts Bivouac's Pressurized cut, so Zerus's
## Crystallize lethal marker matches what the shatter really does (N17).

var failures := 0

func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1

func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := Champion.new()
	c.apply_data(load("res://data/zerus.tres"), Game.TEAM_BLUE)
	add_child(c)
	c.ranks.E = 1
	c._refresh_ability("E")
	c.zerus.change_form(c, "condensed")
	var b := Champion.new()
	b.apply_data(load("res://data/bivouac.tres"), Game.TEAM_RED)
	add_child(b)
	b.position = Vector3.RIGHT * 2
	b.energy_resist = 0
	check(b.passive_active, "Bivouac starts Pressurized")
	var before := b.hp
	var preview := b.preview_damage(100.0, c, Unit.DMG_ENERGY)
	b.take_damage(100.0, c, Unit.DMG_ENERGY)
	check(is_equal_approx(preview, before - b.hp), "preview matches damage taken while Pressurized")
	b.hp = b.max_hp * b.data.passive.threshold * 0.5
	check(not b.passive_active and is_equal_approx(b.preview_damage(100.0, c, Unit.DMG_ENERGY), 100.0), "no cut in the preview once Pressurized is off")
	# A target the shatter only kills without the cut gets no lethal marker.
	var crystal: AbilityData = c.abilities.E
	b.max_hp = 100000
	b.hp = b.max_hp * 0.99
	var hit: float = c.zerus.crystal_damage(c, b, crystal, 2) + c.amplify_bonus()
	b.hp = hit * 0.95
	b.max_hp = b.hp / 0.99
	check(b.passive_active and not c.zerus.lethal(c, b, crystal, 2), "no false Crystallize lethal marker on a Pressurized Bivouac")
	print("Pressurized preview failures: ", failures)
	get_tree().quit(1 if failures else 0)
