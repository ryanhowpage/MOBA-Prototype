extends Node
## Headless test: HUD prompts follow remapped keys instead of hardcoded
## defaults (team buff strip, talent and stat point pickers, champion panel
## level-up hints, the Relay gate notice).
## Run from the project folder:
##   godot --headless --path . res://tests/hud_keybind_labels_smoke.tscn
## 1. Defaults still read as before ("Ctrl+1", "Ctrl + 1-4", "F5").
## 2. After remapping, every prompt shows the new key.
## 3. No hardcoded key text is left in those HUD scripts.
## Saves go to a scratch file, never the player's own keybinds.cfg.
## Exits 1 on any failure.

const TEST_PATH := "user://hud_keybind_labels_test.cfg"

## HUD scripts and the hardcoded key text each one used to show.
const NO_HARDCODED := {
	"res://ui/team_buff_bar.gd": ["\"F%d\" % (5 + i)"],
	"res://ui/talent_picker.gd": ["\"Ctrl+%d"],
	"res://ui/stat_point_picker.gd": ["\"Ctrl+%d"],
	"res://ui/pick_card.gd": ["\"Ctrl+"],
	"res://ui/champion_panel.gd": ["Ctrl + 1-4 or", "Ctrl + Q/W/E/R or", "Ctrl+1 / Ctrl+2\""],
	"res://ui/hud.gd": ["G at the gate"],
}

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	Keybinds.save_path = TEST_PATH
	Keybinds.reset_all(false)
	_run()
	Keybinds.reset_all(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _ev(k: Key, alt := false) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = k
	ev.keycode = k
	ev.alt_pressed = alt
	return ev


func _run() -> void:
	print("\n== Defaults")
	var card := PickCard.new()
	card.action = "talent_1"
	_check(card.key_text() == "Ctrl+1", "talent card: %s" % card.key_text())
	_check(Hud._ks(["talent_1", "talent_2", "talent_3", "talent_4"]) == "Ctrl + 1-4", "stat point hint: %s" % Hud._ks(["talent_1", "talent_2", "talent_3", "talent_4"]))
	_check(Hud._ks(["level_ability_q", "level_ability_w", "level_ability_e", "level_ability_r"]) == "Ctrl + Q W E R", "skill point hint: %s" % Hud._ks(["level_ability_q", "level_ability_w", "level_ability_e", "level_ability_r"]))
	_check(Keybinds.short_label("team_buff_1") == "" and Keybinds.short_label("team_buff_4") == "", "calldowns are unbound by default")
	_check(Hud._k("interact") == "G", "gate notice key: %s" % Hud._k("interact"))

	print("\n== Remapped")
	Keybinds.bind("talent_1", 0, _ev(KEY_1, true), false)
	Keybinds.bind("talent_2", 0, _ev(KEY_2, true), false)
	Keybinds.bind("level_ability_q", 0, _ev(KEY_Q, true), false)
	Keybinds.bind("team_buff_1", 0, _ev(KEY_F9), false)
	Keybinds.bind("interact", 0, _ev(KEY_J), false)
	_check(card.key_text() == "Alt+1", "talent card: %s" % card.key_text())
	_check(Hud._ks(["talent_1", "talent_2"]) == "Alt + 1/2", "talent open hint: %s" % Hud._ks(["talent_1", "talent_2"]))
	var lvl := Hud._ks(["level_ability_q", "level_ability_w", "level_ability_e", "level_ability_r"])
	_check(lvl.begins_with("Alt+Q"), "skill point hint: %s" % lvl)
	_check(Keybinds.short_label("team_buff_1") == "F9", "team buff strip: %s" % Keybinds.short_label("team_buff_1"))
	_check(Hud._k("interact") == "J", "gate notice key: %s" % Hud._k("interact"))
	Keybinds.clear("talent_3", 0, false)
	Keybinds.clear("talent_3", 1, false)
	card.action = "talent_3"
	_check(card.key_text() == "", "an unbound stat card shows no key")
	card.free()
	var shop := ShopPanel.new()
	add_child(shop)
	shop.hide()
	Keybinds.bind("toggle_shop", 0, _ev(KEY_K, true), false)
	shop.show()
	var found := false
	for button in shop.find_children("*", "Button", true, false):
		if button.text == "X" and button.tooltip_text.contains("Alt+K"):
			found = true
	_check(found, "V52 shop close hint uses the remapped key")
	shop.free()
	for path in ["res://ui/post_game_screen.gd", "res://ui/spectator_hud.gd"]:
		var source := FileAccess.get_file_as_string(path)
		_check(source.contains("Esc opens the menu"), "V54 menu hint in " + path)

	print("\n== No hardcoded keys left")
	for path in NO_HARDCODED:
		var src := FileAccess.get_file_as_string(path)
		for bad in NO_HARDCODED[path]:
			_check(src != "" and not src.contains(bad), "%s: no %s" % [path.get_file(), bad])
