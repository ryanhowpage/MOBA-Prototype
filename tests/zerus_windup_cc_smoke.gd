extends Node3D
## Hard crowd control and stasis cancel Zerus's Phase Change and
## Crystallize wind-ups (N69).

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
	for k in ["Q", "W", "E"]:
		c.ranks[k] = 1
		c._refresh_ability(k)
	c.mana = c.max_mana
	var t := Champion.new()
	t.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(t)
	t.position = Vector3.RIGHT * 2

	var cc := {
		"stun": func(): c.apply_stun(1.0),
		"silence": func(): c.apply_silence(1.0),
		"knock-up": func(): c.knocked = true,
		"stasis": func(): c.enter_stasis(1.0),
	}
	for name in cc:
		clear(c)
		c.zerus.change_form(c, "shroud")
		check(c.cast("R", Vector3.ZERO), "Phase Change cast before " + name)
		cc[name].call()
		Game.match_time += c.abilities.R.delay + 0.01
		c.zerus.tick(c, 0)
		check(c.zerus_form == "shroud" and c.zerus.pending.is_empty(), name + " cancels the Phase Change wind-up")

	clear(c)
	c.zerus.change_form(c, "condensed")
	c.zerus.add_mark(c, t, c.abilities.E.shell_min_stacks)
	check(c.cast("E", Vector3.ZERO), "Crystallize cast")
	c.apply_stun(1.0)
	Game.match_time += c.abilities.E.delay + 0.01
	c.zerus.tick(c, 0)
	check(not c.zerus.shells.has(t) and c.zerus.pending.is_empty(), "a stun cancels the Crystallize wind-up")

	clear(c)
	c.zerus.change_form(c, "shroud")
	c.cooldowns.R = 0.0
	check(c.cast("R", Vector3.ZERO), "Phase Change cast without crowd control")
	Game.match_time += c.abilities.R.delay + 0.01
	c.zerus.tick(c, 0)
	check(c.zerus_form == "condensed", "an uninterrupted Phase Change still resolves")
	print("Zerus wind-up CC failures: ", failures)
	get_tree().quit(1 if failures else 0)

## No crowd control, cooldowns ready.
func clear(c: Champion) -> void:
	c.stun_time = 0.0
	c.silence_time = 0.0
	c.knocked = false
	if c.in_stasis():
		c.stasis_time = 0.0
		c.targetable = true
	c.zerus.pending.clear()
	for k in ["Q", "W", "E", "R"]:
		c.cooldowns[k] = 0.0
	c.mana = c.max_mana
