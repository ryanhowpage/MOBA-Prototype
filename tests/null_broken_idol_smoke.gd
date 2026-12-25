extends Node
## Broken Idol, Null's Flagship skin: its own sounds play in place of his
## (Event Void's recasts and Void Cut's deep strip too), the last form's
## strikes ring, its tears are its own colors while plain Null keeps his, the
## stars come at level 18, Void Edge's strip follows the blade, and the kill
## effect covers the screen.

const SKIN := "null_broken_idol"

var failed := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failed += 1


func _null(skin: String) -> Champion:
	var c := Champion.new()
	if skin != "":
		c.set_meta("skin", skin)
	c.apply_data(load("res://data/null.tres"), Game.TEAM_BLUE)
	add_child(c)
	SkinKit.joined(c)
	return c


func _run() -> void:
	SkinKit.clear_match()
	var plain := _null("")
	_check(Audio.champion_sound(plain, "r") == "champions/null_r", "plain Null keeps his own sounds")
	_check(NullFx._hole(false, FxCatalog.recipe("null:R", "", plain))[1] == "A62AE8", "plain Null keeps his own tears")
	SkinKit.clear_match()
	var u := _null(SKIN)
	await get_tree().process_frame
	for slot in ["q", "w", "e", "r", "r_recast", "r_quick", "r_final", "passive", "fall", "attack"]:
		_check(Audio.champion_sound(u, slot) == "skins/%s_%s" % [SKIN, slot], "%s has its own sound" % slot)
	for part in [["null:E", "band"], ["null:R", "land"], ["null:W", "impact"]]:
		_check(Audio._ability_part(part[0], part[1], u) == "skins/%s_%s_%s" % [SKIN, part[0].get_slice(":", 1).to_lower(), part[1]], "%s %s has its own sound" % part)
	var rec := FxCatalog.recipe("null:R", "", u)
	for quick in [false, true]:
		_check(NullFx._hole(quick, rec)[1] == ["8C9CFF", "FFC85A"][int(quick)], "its tears are its own, Quick Collapse %s" % quick)
	for at in [[1, 1], [6, 2], [12, 3], [18, 3]]:
		u.level = at[0]
		SkinKit.grow(u)
		await get_tree().process_frame
		u.model._drift_stars()
		_check(u.model.form == at[1], "level %d shows form %d" % at)
		var stars = u.model._low_stars
		_check((stars != null and stars.visible) == (at[0] == 18), "level %d %s stars at the feet" % [at[0], "has" if at[0] == 18 else "has no"])
	_check(Audio.champion_sound(u, "attack") == "skins/%s_3_attack" % SKIN, "the last form's strikes ring")
	_check(Audio.champion_sound(u, "q") == "skins/%s_q" % SKIN, "its spells sound the same in every form")
	# Void Edge's strip of night lies on the blade as the mesh draws it.
	var strip = load("res://visuals/fx_kits/skins/%s.gd" % SKIN).Strip.new()
	u.add_child(strip)
	await get_tree().process_frame
	var m: ChampionModel = u.model
	_check(strip.get_child_count() == 1 and strip.global_position.distance_to((m.global_transform * m.sculpted.drawn_xform(m.get("_blade"))).origin) < 0.2, "the strip lies on the blade")
	var flash := KillFlash.new()
	add_child(flash)
	flash.play(SkinKit.of(SKIN).kill)
	_check(flash.visible and flash.size.is_equal_approx(get_viewport().get_visible_rect().size), "the kill effect covers the screen (%s)" % flash.size)
	await get_tree().create_timer(1.2).timeout
	_check(not flash.visible, "and is gone a second later")
	print("Broken Idol: %d failure(s)" % failed)
	get_tree().quit(1 if failed else 0)
