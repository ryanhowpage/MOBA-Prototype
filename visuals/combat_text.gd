class_name CombatText
extends Node3D
## Floating combat text: damage numbers, heals, shields and "+N gold" on your
## last hits. Presentation only; one lives in each match world that has a
## display (core/main.gd adds it offline, net/client_world.gd online).
##
## Only what matters to the local player is shown, so teamfights stay
## readable:
## - damage you (or your pet) deal, on the target, colored by type: Kinetic
##   orange, Energy violet, true damage white. Crits are bigger, end in "!"
##   and pop (CritFx adds its flash and sound).
## - damage you take, smaller and red, on your Voyager.
## - heals and shields you receive, or give to an ally (green "+N" and a
##   pale blue "[+N]" for a shield).
## - "+N gold" and a coin sound whenever you land the last hit on anything
##   that pays gold (minion, monster, ward, pet, Voyager, structure).
## Hits on the same target that land within MERGE_WINDOW of each other add up
## into one number (damage over time, fast attacks, multi-hit spells), and
## at most MAX_POPUPS numbers float at once (the oldest go first).
##
## Offline it listens to Game.fx ("hit", "heal_gain", "shield_gain",
## "last_hit_gold"). Online the server sends each player only their own
## events (DedicatedServer.combat_text_received, packed by pack()) and the
## client calls show_event(). Both paths end in show_event().
## Toggles: Settings (F10) > Combat text (Display.damage_numbers and
## Display.gold_popups).

## Event kinds (also the low bits of the packed network code).
const KIND_DAMAGE := 0
const KIND_HEAL := 1
const KIND_SHIELD := 2
const KIND_GOLD := 3
## The Game.fx kinds this listens to offline.
const FX_KINDS := {"hit": KIND_DAMAGE, "heal_gain": KIND_HEAL, "shield_gain": KIND_SHIELD, "last_hit_gold": KIND_GOLD}

const LIFE := 0.95
const GOLD_LIFE := 1.4
## Hits on one target within this many seconds of the last merge into it.
const MERGE_WINDOW := 0.45
## Heals tick (potions, regen zones): they merge for longer.
const HEAL_MERGE_WINDOW := 1.0
const MAX_POPUPS := 24
## Numbers smaller than this are skipped (rounding dust, tiny ticks).
const MIN_AMOUNT := 1.0
const SIZE_DEALT := 46
const SIZE_CRIT := 64
const SIZE_TAKEN := 38
const SIZE_SUPPORT := 38
const SIZE_GOLD := 50
## World size of one font pixel: big enough to read at the match camera's
## height, above the name plates.
const PIXEL_SIZE := 0.011
## A new number over a unit that already has some rising (younger than
## STACK_WINDOW) goes ROW_STEP higher per number, up to three rows.
const STACK_WINDOW := 0.5
const ROW_STEP := 0.75

## True on an online client: events come from the server, not from Game.fx.
var online := false
## Every popup still on screen: {label, key, kind, amount, born, merged, life}.
var _popups: Array = []
## Merge key -> its popup.
var _open := {}


## Adds combat text to `world`, unless there is no display (headless).
static func attach(world: Node, is_online := false) -> CombatText:
	if not AbilityFx.enabled():
		return null
	var c := CombatText.new()
	c.name = "CombatText"
	c.online = is_online
	world.add_child(c)
	return c


func _ready() -> void:
	if not online:
		Game.fx.connect(_on_fx)


func _on_fx(kind: String, unit, pos: Vector3, info: Dictionary) -> void:
	if not FX_KINDS.has(kind):
		return
	var src = info.get("source")
	var k: int = FX_KINDS[kind]
	if k == KIND_GOLD:
		src = info.get("champ")
	if not relevant(k, unit, src, Game.player):
		return
	show_event(k, unit, pos, float(info.get("amount", 0.0)), int(info.get("damage_type", Unit.DMG_KINETIC)), int(info.get("crit", 0)))


## The champion a unit's damage counts for: a pet's owner, or the unit itself.
static func owner_of(u):
	if u == null or not is_instance_valid(u):
		return null
	if u.get("is_pet") == true:
		var o = u.get("owner_champ")
		return o if o != null and is_instance_valid(o) else null
	return u


## True when an event of kind `k` on `target` from `source` concerns `me`
## (see the class comment). The server uses the same rule per player.
static func relevant(k: int, target, source, me) -> bool:
	if me == null or not is_instance_valid(me):
		return false
	# Fog of war: a number over a unit your team can't see (fog, a static
	# cloud, stealth, Oasis) would give away where it stands. Gold is yours.
	if k != KIND_GOLD and target != me and target != null and is_instance_valid(target) \
			and target.get("team") != null and not Game.can_see(me.team, target):
		return false
	match k:
		KIND_GOLD:
			return source == me
		KIND_DAMAGE:
			return target == me or (owner_of(source) == me and target != me)
		_:
			# Self-regen (no source) is skipped; heals and shields you get
			# or give are shown.
			if source == null or not is_instance_valid(source):
				return false
			return target == me or source == me
	return false


## Draws one event: `kind` (KIND_*) on `unit` (or at `pos` when the unit is
## gone), `amount`, damage type (Unit.DMG_*) and crit kind (Crits.*).
func show_event(kind: int, unit, pos: Vector3, amount: float, dmg_type := 0, crit := 0) -> void:
	if amount < MIN_AMOUNT and not (kind == KIND_GOLD and amount > 0.0):
		return
	if kind == KIND_GOLD:
		_coin_sound(unit)
		if not Display.gold_popups:
			return
	elif not Display.damage_numbers:
		return
	var alive_unit: bool = unit != null and is_instance_valid(unit) and unit.is_inside_tree()
	if alive_unit:
		pos = unit.global_position
	var me = Game.player
	var taken: bool = kind == KIND_DAMAGE and me != null and unit == me
	var key := "%d:%d:%d:%d" % [unit.get_instance_id() if alive_unit else 0, kind, dmg_type, 1 if taken else 0]
	if not alive_unit:
		key += ":%d:%d" % [roundi(pos.x * 4.0), roundi(pos.z * 4.0)]
	var now := Time.get_ticks_msec() / 1000.0
	var window := HEAL_MERGE_WINDOW if kind == KIND_HEAL or kind == KIND_SHIELD else MERGE_WINDOW
	var p = _open.get(key)
	if kind != KIND_GOLD and p != null and is_instance_valid(p.label) and now - float(p.merged) <= window:
		p.amount += amount
		p.merged = now
		p.crit = p.crit or crit != 0
		_style(p, kind, dmg_type, taken)
		_bump(p)
		return
	var h: float = 1.0
	if alive_unit:
		h = clampf(float(unit.get("radius") if unit.get("radius") != null else 0.55) / 0.55, 0.6, 2.5)
	var l := Label3D.new()
	l.name = "CombatNumber"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	l.pixel_size = PIXEL_SIZE
	l.render_priority = 9
	l.outline_size = 12
	# Design system: numbers you glance at are in the display face.
	l.font = DarkRelay.display_font(true)
	l.outline_modulate = Color(DarkRelay.VOID, 0.9)
	add_child(l)
	var side := 0.0
	if taken:
		side = -1.1
	elif kind == KIND_HEAL or kind == KIND_SHIELD:
		side = 1.1
	# Numbers already rising over this unit push a new one up a row, so
	# different damage types, heals and shields never sit on each other.
	var uid: int = unit.get_instance_id() if alive_unit else 0
	var row := 0
	for q in _popups:
		if uid != 0 and q.uid == uid and now - float(q.merged) < STACK_WINDOW:
			row += 1
	row = mini(row, 3)
	l.global_position = pos + Vector3(side + randf_range(-0.2, 0.2) + (0.35 if row % 2 == 1 else 0.0),
		2.8 * h + (0.4 if kind == KIND_GOLD else 0.0) + row * ROW_STEP, 0)
	p = {"label": l, "key": key, "kind": kind, "amount": amount, "born": now, "merged": now, "uid": uid,
		"crit": crit != 0, "life": GOLD_LIFE if kind == KIND_GOLD else LIFE, "y0": l.position.y}
	_style(p, kind, dmg_type, taken)
	_popups.append(p)
	_open[key] = p
	_bump(p)
	while _popups.size() > MAX_POPUPS:
		_drop(_popups[0], 0)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var i := 0
	while i < _popups.size():
		var p: Dictionary = _popups[i]
		var l = p.label
		if not is_instance_valid(l):
			_popups.remove_at(i)
			if _open.get(p.key) == p:
				_open.erase(p.key)
			continue
		# Age runs from the last merge, so a growing number stays up.
		var age: float = now - float(p.merged)
		var life: float = p.life
		if age >= life:
			_drop(p, i)
			continue
		var t: float = age / life
		l.position.y = float(p.y0) + (1.0 - pow(1.0 - t, 2.0)) * (1.6 if p.kind == KIND_GOLD else 1.2)
		var a: float = 1.0 if t < 0.55 else 1.0 - (t - 0.55) / 0.45
		l.modulate.a = a
		l.outline_modulate.a = 0.9 * a
		i += 1


func _style(p: Dictionary, kind: int, dmg_type: int, taken: bool) -> void:
	var l: Label3D = p.label
	var n := int(round(float(p.amount)))
	match kind:
		KIND_GOLD:
			l.text = "+%d gold" % n
			l.modulate = DarkRelay.GOLD_TEXT
			l.font_size = SIZE_GOLD
		KIND_HEAL:
			l.text = "+%d" % n
			l.modulate = DarkRelay.HEAL_TEXT
			l.font_size = SIZE_SUPPORT
		KIND_SHIELD:
			l.text = "[+%d]" % n
			l.modulate = DarkRelay.SHIELD_TEXT
			l.font_size = SIZE_SUPPORT
		_:
			if taken:
				l.text = ("-%d!" if p.crit else "-%d") % n
				l.modulate = DarkRelay.HURT_TEXT
				l.font_size = SIZE_TAKEN
			else:
				l.text = ("%d!" if p.crit else "%d") % n
				l.modulate = damage_color(dmg_type)
				l.font_size = SIZE_CRIT if p.crit else SIZE_DEALT
	l.modulate.a = 1.0
	l.outline_modulate.a = 0.9


## The color of a damage number of type `dmg_type` (Unit.DMG_*).
static func damage_color(dmg_type: int) -> Color:
	match dmg_type:
		Unit.DMG_ENERGY:
			return DarkRelay.ENERGY_TEXT
		Unit.DMG_TRUE:
			return DarkRelay.TRUE_TEXT
	return DarkRelay.KINETIC_TEXT


func _bump(p: Dictionary) -> void:
	var l: Label3D = p.label
	var big: float = 1.3 if p.crit or p.kind == KIND_GOLD else 1.12
	var tw := l.create_tween()
	l.scale = Vector3.ONE * 0.6
	tw.tween_property(l, "scale", Vector3.ONE * big, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, 0.08)


func _drop(p: Dictionary, index := -1) -> void:
	if index >= 0:
		_popups.remove_at(index)
	else:
		_popups.erase(p)
	if _open.get(p.key) == p:
		_open.erase(p.key)
	if is_instance_valid(p.label):
		p.label.queue_free()


func _coin_sound(unit) -> void:
	# A Voyager takedown already plays gold_big (core/audio.gd).
	if unit != null and is_instance_valid(unit) and unit.get("is_champion") == true:
		return
	Audio.play_ui("last_hit_coin")


## How many numbers are on screen (tests).
func popup_count() -> int:
	return _popups.size()


## The texts on screen, oldest first (tests).
func texts() -> Array:
	var out := []
	for p in _popups:
		if is_instance_valid(p.label):
			out.append(p.label.text)
	return out


# ------------------------------------------------------------- network

## Server side: one event packed as 4 ints for DedicatedServer's combat text
## message: code (kind | damage type << 4 | crit << 8), target net id,
## rounded amount, and the target's position in decimeters (x and z share one
## int: x + 32768, z + 32768, 16 bits each) for when the client lost the unit.
static func pack(out: PackedInt32Array, kind: int, dmg_type: int, crit: int, target_id: int, amount: float, pos: Vector3) -> void:
	out.append(kind | (dmg_type << 4) | (crit << 8))
	out.append(target_id)
	out.append(maxi(1, roundi(amount)) if amount > 0.0 else 0)
	var x := clampi(roundi(pos.x * 10.0) + 32768, 0, 65535)
	var z := clampi(roundi(pos.z * 10.0) + 32768, 0, 65535)
	out.append((x << 16) | z)


## Client side: draws every event in `data` (from pack()); `unit_of` maps a
## net id to the client's unit or null.
func show_packed(data: PackedInt32Array, unit_of: Callable) -> void:
	var i := 0
	while i + 3 < data.size():
		var code := data[i]
		var u = unit_of.call(data[i + 1])
		var xz := data[i + 3]
		var pos := Vector3(float(((xz >> 16) & 0xFFFF) - 32768) / 10.0, 0.0, float((xz & 0xFFFF) - 32768) / 10.0)
		show_event(code & 0xF, u, pos, float(data[i + 2]), (code >> 4) & 0xF, (code >> 8) & 0xF)
		i += 4
