class_name Keybinds
extends RefCounted
## Remappable key bindings. Game._setup_input() registers the default keys,
## then calls capture_defaults() and load_saved(), so the player's own keys
## (user://keybinds.cfg) replace them at startup. The Key bindings menu
## (ui/keybind_menu.gd, from Settings) edits them through bind() / clear() /
## reset_all(), which save straight away.
##
## Each action in ACTIONS has up to SLOTS bindings (primary and secondary).
## A binding is a key with modifiers (Ctrl, Shift, Alt) or a spare mouse
## button (middle, back, forward). Two actions in the same scope can't share a
## binding: bind() takes it off the other action and gives that action the key
## it replaced (a swap), or leaves it unbound.
##
## Input code checks actions with Keybinds.pressed(event, action) instead of
## event.is_action_pressed(action): a key with extra modifiers still counts
## (Shift + Q casts Q) unless another action is bound to exactly that combo
## (Ctrl + Q levels Q, Ctrl + 1 takes a talent instead of using item slot 1).

const SAVE_PATH := "user://keybinds.cfg"
const SLOTS := 2

## [action, label shown in the menu, group heading, scope]. Bindings only
## clash inside one scope: "match" is everything usable in a match, "post"
## only works once the match is over, so Restart can share R with the ult,
## and "spectate" is only read while spectating.
## Esc (main_menu) is fixed: it also closes menus and cancels a key capture.
const ACTIONS := [
	["ability_q", "Ability Q", "Abilities", "match"],
	["ability_w", "Ability W", "Abilities", "match"],
	["ability_e", "Ability E", "Abilities", "match"],
	["ability_r", "Ability R (Ultimate)", "Abilities", "match"],
	["level_ability_q", "Learn Rank: Q", "Leveling, Talents And Stats", "match"],
	["level_ability_w", "Learn Rank: W", "Leveling, Talents And Stats", "match"],
	["level_ability_e", "Learn Rank: E", "Leveling, Talents And Stats", "match"],
	["level_ability_r", "Learn Rank: R", "Leveling, Talents And Stats", "match"],
	["talent_1", "Talent Left / Stat 1", "Leveling, Talents And Stats", "match"],
	["talent_2", "Talent Right / Stat 2", "Leveling, Talents And Stats", "match"],
	["talent_3", "Stat 3", "Leveling, Talents And Stats", "match"],
	["talent_4", "Stat 4", "Leveling, Talents And Stats", "match"],
	["spell_1", "Utility Spell 1", "Spells And Items", "match"],
	["spell_2", "Utility Spell 2", "Spells And Items", "match"],
	["item_slot_1", "Item Slot 1", "Spells And Items", "match"],
	["item_slot_2", "Item Slot 2", "Spells And Items", "match"],
	["item_slot_3", "Item Slot 3", "Spells And Items", "match"],
	["item_slot_4", "Item Slot 4", "Spells And Items", "match"],
	["item_slot_5", "Item Slot 5", "Spells And Items", "match"],
	["item_slot_6", "Item Slot 6", "Spells And Items", "match"],
	["place_ward", "Place Ward", "Spells And Items", "match"],
	["relic_active", "Relic Active", "Spells And Items", "match"],
	["attack_move", "Attack-Move", "Movement And Actions", "match"],
	["stop", "Stop", "Movement And Actions", "match"],
	["target_champions_only", "Target Voyagers Only (Hold)", "Movement And Actions", "match"],
	["recall", "Recall", "Movement And Actions", "match"],
	["base_teleport", "Base Teleport", "Movement And Actions", "match"],
	["interact", "Recapture / Pick Up / Use", "Movement And Actions", "match"],
	["ping", "Ping (Hold For Wheel)", "Movement And Actions", "match"],
	["team_buff_1", "Ordnance 1", "Movement And Actions", "match"],
	["team_buff_2", "Ordnance 2", "Movement And Actions", "match"],
	["team_buff_3", "Ordnance 3", "Movement And Actions", "match"],
	["team_buff_4", "Ordnance 4", "Movement And Actions", "match"],
	["toggle_range", "Show Attack Range", "Movement And Actions", "match"],
	["toggle_last_hit_helper", "Last-Hit Helper", "Movement And Actions", "match"],
	["death_recap", "Open The Death Recap", "Movement And Actions", "match"],
	["center_camera", "Center Camera (Hold)", "Camera", "match"],
	["toggle_camera_lock", "Camera Lock", "Camera", "match"],
	["camera_ally_1", "Look At Ally 1 (Hold)", "Camera", "match"],
	["camera_ally_2", "Look At Ally 2 (Hold)", "Camera", "match"],
	["camera_ally_3", "Look At Ally 3 (Hold)", "Camera", "match"],
	["camera_ally_4", "Look At Ally 4 (Hold)", "Camera", "match"],
	["camera_alert", "Look At Newest Alert (Hold)", "Camera", "match"],
	["camera_pan_up", "Pan Camera Up", "Camera", "match"],
	["camera_pan_down", "Pan Camera Down", "Camera", "match"],
	["camera_pan_left", "Pan Camera Left", "Camera", "match"],
	["camera_pan_right", "Pan Camera Right", "Camera", "match"],
	["camera_drag", "Drag Camera (Hold And Move The Mouse)", "Camera", "match"],
	["toggle_shop", "Shop", "Interface", "match"],
	["scoreboard", "Scoreboard (Hold)", "Interface", "match"],
	["toggle_controls", "Controls Reminder", "Interface", "match"],
	["toggle_perf_counter", "FPS And Ping Counter", "Interface", "match"],
	["pause_match", "Pause / Resume (Online Tournament)", "Interface", "match"],
	["surrender", "Surrender: Start Vote / Vote Yes", "Interface", "match"],
	["surrender_no", "Surrender: Vote No", "Interface", "match"],
	["chat_team", "Team Chat", "Interface", "match"],
	["chat_all", "All Chat", "Interface", "match"],
	["playtest_note", "Playtest Note (With Screenshot)", "Interface", "match"],
	["practice_panel", "Practice Tool", "Practice Range", "match"],
	["practice_meter", "Damage Meter", "Practice Range", "match"],
	["practice_refill", "Refill Health And Mana", "Practice Range", "match"],
	["practice_teleport", "Teleport To Cursor", "Practice Range", "match"],
	["practice_place_dummy", "Place Dummy At Cursor", "Practice Range", "match"],
	["practice_spawn_wave", "Spawn Minion Wave", "Practice Range", "match"],
	["audio_settings", "Settings", "Interface", "match"],
	["toggle_fullscreen", "Fullscreen", "Interface", "match"],
	["champion_select", "Voyager Select (Single Player)", "Interface", "match"],
	["restart", "Restart (After The Match)", "Interface", "post"],
	# Spectate mode (ui/spectator_hud.gd, core/camera_rig.gd): its own scope,
	# so these never clash with (or follow) the player's match keys.
	["spectate_follow_1", "Follow Voyager 1", "Spectator", "spectate"],
	["spectate_follow_2", "Follow Voyager 2", "Spectator", "spectate"],
	["spectate_follow_3", "Follow Voyager 3", "Spectator", "spectate"],
	["spectate_follow_4", "Follow Voyager 4", "Spectator", "spectate"],
	["spectate_follow_5", "Follow Voyager 5", "Spectator", "spectate"],
	["spectate_follow_6", "Follow Voyager 6", "Spectator", "spectate"],
	["spectate_follow_7", "Follow Voyager 7", "Spectator", "spectate"],
	["spectate_follow_8", "Follow Voyager 8", "Spectator", "spectate"],
	["spectate_follow_9", "Follow Voyager 9", "Spectator", "spectate"],
	["spectate_follow_10", "Follow Voyager 10", "Spectator", "spectate"],
	["spectate_free_camera", "Free Camera", "Spectator", "spectate"],
	["spectate_pan_up", "Pan Camera Up", "Spectator", "spectate"],
	["spectate_pan_down", "Pan Camera Down", "Spectator", "spectate"],
	["spectate_pan_left", "Pan Camera Left", "Spectator", "spectate"],
	["spectate_pan_right", "Pan Camera Right", "Spectator", "spectate"],
	["spectate_director", "Auto Director", "Spectator", "spectate"],
	["spectate_vision", "Vision (All Teams / Each Team)", "Spectator", "spectate"],
	["spectate_gold_graph", "Gold Graph (Gold Story In The Relay Spectator)", "Spectator", "spectate"],
	["spectate_stats_team", "Team Stats (Relay Spectator)", "Spectator", "spectate"],
	["spectate_stats_player", "Player Card (Relay Spectator)", "Spectator", "spectate"],
	["spectate_stats_duel", "Head To Head (Relay Spectator)", "Spectator", "spectate"],
	["spectate_stats_damage", "Damage (Relay Spectator)", "Spectator", "spectate"],
	["spectate_stats_sources", "Gold Sources (Relay Spectator)", "Spectator", "spectate"],
	["spectate_stats_stands", "As It Stands (Relay Spectator)", "Spectator", "spectate"],
	["spectate_explain_tower", "How It Works: Buy Back A Tower (Relay Spectator)", "Spectator", "spectate"],
	["spectate_explain_ordnance", "How It Works: Team Ordnance (Relay Spectator)", "Spectator", "spectate"],
	["spectate_explain_pool", "How It Works: Team Gold Pool (Relay Spectator)", "Spectator", "spectate"],
	["spectate_explain_delta", "How It Works: The Delta (Relay Spectator)", "Spectator", "spectate"],
	["spectate_explain_draft", "How It Works: Pick And Ban (Relay Spectator)", "Spectator", "spectate"],
	["spectate_explain_voyagers", "Voyager Stats (Relay Spectator)", "Spectator", "spectate"],
	["spectate_camera_1", "Saved Camera 1", "Spectator", "spectate"],
	["spectate_camera_2", "Saved Camera 2", "Spectator", "spectate"],
	["spectate_camera_3", "Saved Camera 3", "Spectator", "spectate"],
	["spectate_camera_4", "Saved Camera 4", "Spectator", "spectate"],
	["spectate_replay_recent", "Replay The Last 10 Seconds (Relay Spectator)", "Spectator", "spectate"],
	["spectate_replay_kill", "Replay The Last Kill (Relay Spectator)", "Spectator", "spectate"],
	["spectate_live", "Back To Live (Relay Spectator)", "Spectator", "spectate"],
	["spectate_control", "Control Window (Relay Spectator)", "Spectator", "spectate"],
	["spectate_scoreboard", "Full Scoreboard (Hold)", "Spectator", "spectate"],
	["spectate_hide_hud", "Hide HUD", "Spectator", "spectate"],
	["spectate_broadcast", "Broadcast Overlay (Draft Board, Stream Bar)", "Spectator", "spectate"],
]

const REPLAY_KEYS := [KEY_K, KEY_J, KEY_L, KEY_BRACKETLEFT, KEY_BRACKETRIGHT]


static func replay_shortcut(ev: InputEventKey) -> bool:
	var code := ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
	return code in REPLAY_KEYS and not (ev.ctrl_pressed or ev.alt_pressed or ev.shift_pressed or ev.meta_pressed)


## The spectate follow actions, in list order (number keys 1-9, then 0).
const SPECTATE_FOLLOW := ["spectate_follow_1", "spectate_follow_2", "spectate_follow_3", "spectate_follow_4",
	"spectate_follow_5", "spectate_follow_6", "spectate_follow_7", "spectate_follow_8", "spectate_follow_9",
	"spectate_follow_10"]
const SPECTATE_CAMERAS := ["spectate_camera_1", "spectate_camera_2", "spectate_camera_3", "spectate_camera_4"]

## Shown in the menu but not editable.
const FIXED := {
	"main_menu": "Esc: settings in a match (with Leave Match and Quit To Desktop) / close menus",
	"spectate_zoom": "Mouse wheel: zoom the camera. Spectating, Ctrl+Shift+wheel zooms much further in and out",
}

## Keys that only modify another key; a capture waits for the real key.
const MODIFIER_KEYS := [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META]
## Mouse buttons that can be bound (left and right click move and attack).
const MOUSE_BINDABLE := [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]

## Where save() and load_saved() go by default (tests point it elsewhere).
static var save_path := SAVE_PATH
## Bumped whenever a binding changes, so HUD labels know to refresh.
static var version := 0
static var _defaults := {}  # action -> Array of InputEvent (copies)
static var _info := {}  # action -> ACTIONS row
static var _labels := {}  # "action:slot" -> String (cache)


## Remembers the keys Game._setup_input() registered as the defaults.
static func capture_defaults() -> void:
	_defaults.clear()
	_info.clear()
	for row in ACTIONS:
		_info[row[0]] = row
		if InputMap.has_action(row[0]):
			_defaults[row[0]] = _copy_events(InputMap.action_get_events(row[0]))
	_changed()


## The ACTIONS rows whose action is registered (a row for an action this
## build doesn't have yet is skipped everywhere).
static func rows() -> Array:
	return ACTIONS.filter(func(row): return InputMap.has_action(row[0]))


static func label_of(action: String) -> String:
	return _row(action)[1] if _row(action).size() > 1 else action


static func scope_of(action: String) -> String:
	return _row(action)[3] if _row(action).size() > 3 else "match"


static func _row(action: String) -> Array:
	if _info.is_empty():
		for row in ACTIONS:
			_info[row[0]] = row
	return _info.get(action, [])


## The binding in `slot` (0 primary, 1 secondary), or null.
static func binding(action: String, slot := 0) -> InputEvent:
	if not InputMap.has_action(action):
		return null
	var evs := _bindable(InputMap.action_get_events(action))
	return evs[slot] if slot < evs.size() else null


## Every binding of `action`, primary first.
static func bindings(action: String) -> Array:
	if not InputMap.has_action(action):
		return []
	return _bindable(InputMap.action_get_events(action))


## Text for `action`'s binding in `slot`, e.g. "Ctrl+Q", or "" when unbound.
static func label(action: String, slot := 0) -> String:
	var k := "%s:%d" % [action, slot]
	if not _labels.has(k):
		_labels[k] = event_text(binding(action, slot))
	return _labels[k]


## A compact label for small HUD badges: "Q", "^Q" (Ctrl), "⇧Q" (Shift),
## "M4". Falls back to `fallback` when unbound.
static func short_label(action: String, fallback := "") -> String:
	var t := label(action)
	if t == "":
		return fallback
	t = t.replace("Ctrl+", "^").replace("Shift+", "⇧").replace("Alt+", "Alt").replace("Meta+", "⌘")
	return t.replace("Middle Mouse", "MM").replace("Mouse ", "M")


## Every binding of `action` joined with " / ", or "unbound".
static func labels(action: String) -> String:
	var parts := []
	for s in SLOTS:
		if label(action, s) != "":
			parts.append(label(action, s))
	return " / ".join(parts) if not parts.is_empty() else "unbound"


## "Ctrl+Shift+Q", "Mouse 4", or "" for null.
static func event_text(ev: InputEvent) -> String:
	if ev == null:
		return ""
	var mods := []
	if ev is InputEventWithModifiers:
		if ev.ctrl_pressed:
			mods.append("Ctrl")
		if ev.shift_pressed:
			mods.append("Shift")
		if ev.alt_pressed:
			mods.append("Alt")
		if ev.meta_pressed:
			mods.append("Meta")
	var base := ""
	if ev is InputEventKey:
		base = _key_name(ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode)
	elif ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_MIDDLE:
				base = "Middle Mouse"
			MOUSE_BUTTON_XBUTTON1:
				base = "Mouse 4"
			MOUSE_BUTTON_XBUTTON2:
				base = "Mouse 5"
			_:
				base = "Mouse %d" % ev.button_index
	mods.append(base)
	return "+".join(mods)


## Punctuation keys show the mark printed on them, not Godot's name for the
## key ("QuoteLeft").
const PRINTED_KEYS := {
	KEY_QUOTELEFT: "`", KEY_APOSTROPHE: "'", KEY_COMMA: ",", KEY_PERIOD: ".", KEY_SLASH: "/",
	KEY_BACKSLASH: "\\", KEY_SEMICOLON: ";", KEY_BRACKETLEFT: "[", KEY_BRACKETRIGHT: "]",
	KEY_EQUAL: "=", KEY_MINUS: "-",
}


## The key's name on the player's keyboard layout (physical keys are stored,
## so binds stay put when the layout changes, but show what's printed).
static func _key_name(physical: Key) -> String:
	var k := physical
	if DisplayServer.get_name() != "headless":
		var mapped := DisplayServer.keyboard_get_keycode_from_physical(physical)
		if mapped != KEY_NONE:
			k = mapped
	if PRINTED_KEYS.has(k):
		return PRINTED_KEYS[k]
	var s := OS.get_keycode_string(k)
	return s if s != "" else "Key %d" % physical


## True when `event` presses `action`. Extra modifiers still count unless
## another action in the same scope is bound to exactly this combination.
static func pressed(event: InputEvent, action: String, allow_echo := false) -> bool:
	if not InputMap.has_action(action) or not event.is_action_pressed(action, allow_echo):
		return false
	if event.is_action_pressed(action, allow_echo, true):
		return true
	var scope := scope_of(action)
	for row in ACTIONS:
		var other: String = row[0]
		if other != action and row[3] == scope and InputMap.has_action(other) \
				and event.is_action_pressed(other, allow_echo, true):
			return false
	return true


## Turns a raw input event into a binding (a fresh event with only the parts
## that matter), or null if it can't be bound: modifier keys alone, Esc,
## left / right click, the wheel, releases.
static func make_binding(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		if not event.pressed or event.echo:
			return null
		var k: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		if k == KEY_NONE or k == KEY_ESCAPE or MODIFIER_KEYS.has(k):
			return null
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		_copy_mods(event, ev)
		return ev
	if event is InputEventMouseButton:
		if not event.pressed or not MOUSE_BINDABLE.has(event.button_index):
			return null
		var mb := InputEventMouseButton.new()
		mb.button_index = event.button_index
		_copy_mods(event, mb)
		return mb
	return null


static func _copy_mods(from: InputEventWithModifiers, to: InputEventWithModifiers) -> void:
	to.ctrl_pressed = from.ctrl_pressed
	to.shift_pressed = from.shift_pressed
	to.alt_pressed = from.alt_pressed
	to.meta_pressed = from.meta_pressed


## True when two bindings are the same input with the same modifiers.
static func same(a: InputEvent, b: InputEvent) -> bool:
	if a == null or b == null:
		return false
	if a is InputEventKey and b is InputEventKey:
		var ka: Key = a.physical_keycode if a.physical_keycode != KEY_NONE else a.keycode
		var kb: Key = b.physical_keycode if b.physical_keycode != KEY_NONE else b.keycode
		return ka == kb and _same_mods(a, b)
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return a.button_index == b.button_index and _same_mods(a, b)
	return false


static func _same_mods(a: InputEventWithModifiers, b: InputEventWithModifiers) -> bool:
	return a.ctrl_pressed == b.ctrl_pressed and a.shift_pressed == b.shift_pressed \
			and a.alt_pressed == b.alt_pressed and a.meta_pressed == b.meta_pressed


## The other action (same scope as `action`) already bound to `ev`, or "".
static func conflict(action: String, ev: InputEvent) -> String:
	var scope := scope_of(action)
	for row in ACTIONS:
		if row[0] == action or row[3] != scope:
			continue
		for b in bindings(row[0]):
			if same(b, ev):
				return row[0]
	return ""


## Binds `ev` to `action` in `slot`. If another action had it, that action
## gets the key this slot held before (a swap), or loses it when there was
## none. Returns a sentence saying what moved, "" when nothing else changed.
static func bind(action: String, slot: int, ev: InputEvent, save_now := true) -> String:
	if ev == null or _row(action).is_empty():
		return ""
	if scope_of(action) == "spectate" and ev is InputEventKey and replay_shortcut(ev):
		return "%s is reserved for replay controls." % event_text(ev)
	var evs := _slots(action)
	var old: InputEvent = evs[slot]
	var note := ""
	# Already in this action's other slot: just move it.
	for s in SLOTS:
		if s != slot and same(evs[s], ev):
			evs[s] = old
	var other := conflict(action, ev)
	if other != "":
		var oevs := _slots(other)
		for s in SLOTS:
			if same(oevs[s], ev):
				oevs[s] = old
		_apply(other, oevs)
		if old != null:
			note = "%s was on %s, which now uses %s." % [event_text(ev), label_of(other), event_text(old)]
		else:
			note = "%s was on %s, which is now unbound." % [event_text(ev), label_of(other)]
	evs[slot] = ev
	_apply(action, evs)
	if save_now:
		save()
	return note


## Removes `action`'s binding in `slot`.
static func clear(action: String, slot: int, save_now := true) -> void:
	var evs := _slots(action)
	evs[slot] = null
	_apply(action, evs)
	if save_now:
		save()


## Puts `action` back on its default keys. Returns notes for any other
## action that lost a key to it (and is now unbound in that slot).
static func reset_action(action: String, save_now := true) -> String:
	var notes := []
	var defs: Array = _defaults.get(action, [])
	_apply(action, [])
	for i in mini(defs.size(), SLOTS):
		var n := bind(action, i, (defs[i] as InputEvent).duplicate(), false)
		if n != "":
			notes.append(n)
	if save_now:
		save()
	return " ".join(notes)


## Every action back on its default keys; deletes the saved file's binds.
static func reset_all(save_now := true) -> void:
	for row in ACTIONS:
		if _defaults.has(row[0]):
			_apply(row[0], _copy_events(_defaults[row[0]]))
	if save_now:
		save()


## True when `action` has no binding at all.
static func is_unbound(action: String) -> bool:
	return bindings(action).is_empty()


## True when any action differs from its defaults.
static func is_customized(action: String) -> bool:
	var cur := bindings(action)
	var defs: Array = _bindable(_defaults.get(action, []))
	if cur.size() != defs.size():
		return true
	for i in cur.size():
		if not same(cur[i], defs[i]):
			return true
	return false


# ------------------------------------------------------------ save / load

## Writes the actions that differ from the defaults to `path`.
static func save(path := "") -> void:
	if path == "":
		path = save_path
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", 1)
	for row in ACTIONS:
		var action: String = row[0]
		if InputMap.has_action(action) and is_customized(action):
			var list := []
			for ev in bindings(action):
				list.append(_to_dict(ev))
			cfg.set_value("bindings", action, list)
	cfg.save(path)


## Applies the binds saved in `path` on top of the current ones. Unknown
## actions and broken entries are skipped. Returns true if the file loaded.
static func load_saved(path := "") -> bool:
	if path == "":
		path = save_path
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return false
	if not cfg.has_section("bindings"):
		return true
	var saved := {}
	for action in cfg.get_section_keys("bindings"):
		if _row(action).is_empty() or not InputMap.has_action(action):
			continue
		var list = cfg.get_value("bindings", action, [])
		if not list is Array:
			continue
		var evs := []
		for d in list:
			var ev := _from_dict(d)
			if ev != null and evs.size() < SLOTS:
				evs.append(ev)
		_apply(action, evs)
		saved[action] = evs
	# New defaults must yield to older custom binds in the same input scope.
	for row in ACTIONS:
		var action: String = row[0]
		if saved.has(action) or not InputMap.has_action(action) or is_customized(action):
			continue
		var keep := bindings(action).duplicate()
		for other in saved:
			if scope_of(other) != row[3]:
				continue
			for ev in saved[other]:
				keep = keep.filter(func(b): return not same(b, ev))
		if keep.size() != bindings(action).size():
			_apply(action, keep)
	return true


static func _to_dict(ev: InputEvent) -> Dictionary:
	var d := {}
	if ev is InputEventKey:
		d["key"] = int(ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode)
	elif ev is InputEventMouseButton:
		d["mouse"] = int(ev.button_index)
	if ev is InputEventWithModifiers:
		d["ctrl"] = ev.ctrl_pressed
		d["shift"] = ev.shift_pressed
		d["alt"] = ev.alt_pressed
		d["meta"] = ev.meta_pressed
	return d


static func _from_dict(d) -> InputEvent:
	if not d is Dictionary:
		return null
	var ev: InputEventWithModifiers = null
	if d.has("key"):
		var k := InputEventKey.new()
		k.physical_keycode = int(d["key"]) as Key
		if k.physical_keycode == KEY_NONE:
			return null
		ev = k
	elif d.has("mouse") and MOUSE_BINDABLE.has(int(d["mouse"])):
		var mb := InputEventMouseButton.new()
		mb.button_index = int(d["mouse"]) as MouseButton
		ev = mb
	else:
		return null
	ev.ctrl_pressed = bool(d.get("ctrl", false))
	ev.shift_pressed = bool(d.get("shift", false))
	ev.alt_pressed = bool(d.get("alt", false))
	ev.meta_pressed = bool(d.get("meta", false))
	return ev


# --------------------------------------------------------------- helpers

## `action`'s bindings as exactly SLOTS entries (null where empty).
static func _slots(action: String) -> Array:
	var evs: Array = bindings(action).duplicate()
	evs.resize(SLOTS)
	return evs


## Replaces `action`'s key / mouse events with `evs` (nulls skipped). Other
## kinds of event (none today, joypads later) are left alone.
static func _apply(action: String, evs: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for old in InputMap.action_get_events(action):
		if old is InputEventKey or old is InputEventMouseButton:
			InputMap.action_erase_event(action, old)
	for ev in evs:
		if ev != null:
			InputMap.action_add_event(action, ev)
	_changed()


static func _bindable(evs: Array) -> Array:
	return evs.filter(func(e): return e is InputEventKey or e is InputEventMouseButton)


static func _copy_events(evs: Array) -> Array:
	return evs.map(func(e): return (e as InputEvent).duplicate())


static func _changed() -> void:
	_labels.clear()
	version += 1
