extends Node
## Headless test for the after-images of Redshift, Hush, Tachyon and Mirage
## (visuals/after_images.gd). Run from the project folder:
##   godot --headless --path . --fixed-fps 60 res://tests/after_images_smoke.tscn
## They are copies of the Voyager's own mesh, stand where the model script puts
## them, go with the body on death and come back after it. Skins with
## after-images of their own keep those.

var _failures := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _ready() -> void:
	AbilityFx.force = true
	for id: String in AfterImages.WHO:
		_copies_check(id, "")
	for skin in ["redshift_blueshift", "tachyon_before_the_bell", "mirage_moonlit_dunes"]:
		_copies_check(skin.get_slice("_", 0), skin)
	for skin in ["redshift_neon_ronin", "mirage_desert_fox"]:
		var m := ChampionModel.create(load("res://data/%s.tres" % skin.get_slice("_", 0)), Color(0.3, 0.55, 1.0), skin)
		add_child(m)
		_check(m.after_images == null, "%s keeps its own after-images" % skin)
		m.free()
	_forms_check("tachyon_before_the_bell")
	print("RESULT: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


## A skin that changes form puts a new body on: the copies must be of that one.
func _forms_check(skin: String) -> void:
	var m := ChampionModel.create(load("res://data/%s.tres" % skin.get_slice("_", 0)), Color(0.3, 0.55, 1.0), skin)
	add_child(m)
	for form in [2, 3]:
		m.set_form(form)
		for i in 5:
			m.update_state(1.0 / 60.0, 5.0, 5.0, false, false)
		_check(m.form == form and m.after_images != null and m.after_images._copies.all(func(c): return is_instance_valid(c) and c.mesh == m.sculpted.body.mesh),
			"%s: form %d has copies of its own body" % [skin, form])
	m.free()


func _copies_check(id: String, skin: String) -> void:
	var who := skin if skin != "" else id
	var m := ChampionModel.create(load("res://data/%s.tres" % id), Color(0.3, 0.55, 1.0), skin)
	add_child(m)
	_check(m.after_images != null, "%s has after-images" % who)
	if m.after_images == null:
		m.free()
		return
	var copies := m.after_images._copies
	_check(copies.all(func(c): return c.mesh == m.sculpted.body.mesh and c.skin == m.sculpted.body.skin),
		"%s: they are copies of the body (%d)" % [who, copies.size()])
	var shown := false
	for i in 90:
		m.update_state(1.0 / 60.0, 5.0, 5.0, false, false)
		shown = shown or copies.any(func(c): return c.visible)
	if id != "hush":
		_check(shown, "%s: they show while walking" % who)
	m.on_death()
	for i in 240:
		m.update_state(1.0 / 60.0, 0.0, 5.0, false, false)
	_check(not copies.any(func(c): return c.visible), "%s: they are gone once the body lies down" % who)
	m.on_revive()
	for i in 60:
		m.update_state(1.0 / 60.0, 5.0, 5.0, false, false)
	if id != "hush":
		_check(copies.any(func(c): return c.visible), "%s: they are back after the respawn" % who)
	m.free()
