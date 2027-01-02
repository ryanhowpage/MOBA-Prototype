class_name ChampionPanel
extends Control
## The player's panel at the bottom of the screen, drawn on the console's metal
## (MatchConsole): your Voyager's portrait in an XP ring with the level on a
## plate (a gold badge shows unspent skill points), the passive, the Q/W/E/R
## ability boxes with cooldowns and rank pips, the D and F utility spell
## boxes, health (with any shield) and mana bars, gold, CS, K/D and a compact
## stats grid, and a pet's health strip under the passive. Abilities, the passive and spells show their icons
## (AbilityIcons), or their names when they have none. Hover a spell for its numbers. Hover an ability or the
## passive for its numbers. An ability that can take a skill point shows a
## gold notch; clicking it (or Ctrl + its key) learns the next rank through
## Champion.order_level_ability. Otherwise it only reads game state.

## The stats grid sits left of the portrait; everything else is laid out from
## LEFT. The wells, the ring's seat and the plate under it all are in the
## console's picture: tools/match_console/bake.py holds the same numbers.
const LEFT := 124.0
const STATS_RECT := Rect2(7, 13, 122, 104)
const PANEL_SIZE := Vector2(LEFT + 564, 122)
const ABILITY_SIZE := 60.0
const ABILITY_GAP := 8.0
const ABILITY_X := LEFT + 144.0
const PASSIVE_RECT := Rect2(LEFT + 98, 6, 40, 60)
const LEVEL_CENTER := Vector2(LEFT + 51, 47)
## The XP ring's middle line, and the portrait inside it.
const XP_RADIUS := 34.5
const PORTRAIT_RADIUS := 31.5
## Utility spell boxes (D, F), right of R.
const SPELL_SIZE := 52.0
const SPELL_GAP := 6.0
const SPELL_X := ABILITY_X + 4 * (ABILITY_SIZE + ABILITY_GAP) + 4
## Reactor Module icon (ReactorPage), right of F, with a cooldown sweep.
const MODULE_RECT := Rect2(SPELL_X + 2 * (SPELL_SIZE + SPELL_GAP), 6, 24, 24)
## Left edge of the health and mana bars.
const BARS_X := LEFT + 98.0
const BARS_RIGHT := LEFT + 556.0
## Reserve the right end of the resource bars while Breach Surge is active.
const SURGE_RECT := Rect2(SPELL_X, 82, BARS_RIGHT - SPELL_X, 35)

const COL_HP := Color("4FD67A")
const COL_HP_TOP := Color("7BEBA0")
const COL_HP_BACK := Color("2A0F12")
const COL_SHIELD := Color(0.92, 0.92, 0.92)
const COL_MANA := Color("3FA6E0")
const COL_MANA_TOP := Color("8FE8FF")
const COL_XP := Color("C9A7FF")
const COL_GOLD := DarkRelay.GOLD
const COL_READY := Color(DarkRelay.UI_LINE, 0.65)
const COL_NO_MANA := Color(DarkRelay.MANA, 0.7)
const COL_IDLE := DarkRelay.HULL_EDGE
const COL_EMPOWER := Color(1.0, 0.8, 0.3)
const COL_LEARN := Color(1.0, 0.78, 0.2)
const COL_PASSIVE := Color(0.75, 0.55, 1.0)  ## Lighter than DarkRelay.NEBULA so it reads on the panel.
## Passives that alternate (Chorus): the first effect (a protective chord) and the alternate.
const COL_CHORD := DarkRelay.CRIT_SPELL
const COL_CHORD_ALT := Color(1.0, 0.45, 0.7)
## Polarity at full charges: the violet-white of the "charged" status look.
const COL_STACKS_FULL := Color("E9B8FF")
const COL_TEXT := Color(1, 1, 1)
const COL_DIM := DarkRelay.TEXT_2

# Hidden Swarm empowers the brood itself, represented by its spawn ability.
const CALLOUT_SLOTS := {"trust_your_gut": "W", "remote_drive": "Q", "marching_beat": "E",
	"model_and_clock": "E", "apprentices_tail": "R", "reading_the_light": "Q", "hidden_swarm": "R"}

var champ = null
var _level_plate := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, 6)
## Seconds an ability or spell box lights up for when it comes off cooldown,
## and how long it must have been unusable first (so a blip never flashes).
const READY_FLASH := 0.5
const READY_AFTER := 0.75
## Box ("Q", "spell0") -> seconds its flash has left, and how long it has been
## unusable. `_watched` is what sits in the box: a form swap isn't a cooldown.
var _flashes := {}
var _busy := {}
var _watched := {}
var _watched_champ = null
## The health just lost, draining off the bar.
var _drain := HealthDrain.new()
var _callout_slot := ""
var _callout_left := 0.0
## The icon shown beside the tooltip text (set by _get_tooltip).
var _tip_icon: Texture2D = null
## Match time the Module's cooldown ends (from its "reactor" cue).
var _module_ready_at := 0.0
var _rate := RedrawRate.new(60.0)
## What rarely changes, on a layer of its own under the rest: the portrait,
## the XP ring's base, the stats and the gold. It is drawn again only when
## _still_state() differs, and four times a second in case something else
## about it changed.
var _still := Control.new()
var _still_drawn := []
var _still_rate := RedrawRate.new(4.0)


func _init() -> void:
	_still.show_behind_parent = true
	_still.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_still.set_anchors_preset(Control.PRESET_FULL_RECT)
	_still.draw.connect(_draw_still)
	_still.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS  # the portrait
	_level_plate.bg_color = DarkRelay.INSET
	add_child(_still)


func _ready() -> void:
	add_to_group(StreamFeed.TIPS_GROUP)
	custom_minimum_size = PANEL_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	# A non-empty tooltip turns tooltips on; _get_tooltip picks the text.
	tooltip_text = " "
	Game.reactor_cue.connect(_on_reactor_cue)


## A Module trigger cue for this champion starts its HUD cooldown sweep.
func _on_reactor_cue(unit, module_id: String) -> void:
	if not _has_champ() or unit != champ:
		return
	var m := _module()
	if m != null and module_id == m.id and m.cooldown > 0.0:
		_module_ready_at = Game.match_time + m.cooldown


func _module_time_left() -> float:
	var deadline: float = champ.module_ready_at if champ is NetChampion else _module_ready_at
	return maxf(0.0, deadline - Game.match_time)


## The champion's Reactor Module (null if none).
func _module() -> ReactorPageOption:
	if not _has_champ():
		return null
	var page = champ.get("reactor_page")
	if not (page is Dictionary) or page.is_empty():
		return null
	var m := ReactorPage.rules().find(String(page.get("module", "")))
	return m if m != null and m.is_module() else null


func cue_callout(id: String, actor, partner) -> void:
	var recipient = actor if id == "apprentices_tail" else partner
	if is_instance_valid(champ) and champ == recipient and CALLOUT_SLOTS.has(id):
		_callout_slot = CALLOUT_SLOTS[id]
		_callout_left = BondFx.LIFE


func _process(delta: float) -> void:
	_callout_left = maxf(0.0, _callout_left - delta)
	_watch(delta)
	if _rate.due():
		queue_redraw()
		var state := _still_state()
		if state != _still_drawn or _still_rate.due():
			_still_drawn = state
			_still.queue_redraw()


## Follows the cooldowns and the health, to light up what just came back and to
## show what was just lost.
func _watch(delta: float) -> void:
	for box in _flashes.keys():
		_flashes[box] -= delta
		if _flashes[box] <= 0.0:
			_flashes.erase(box)
	if not _has_champ():
		return
	if not is_same(champ, _watched_champ):
		_watched_champ = champ
		_busy.clear()
		_watched.clear()
		_flashes.clear()
		_drain.reset()
	if not champ.alive:
		_drain.reset()
		return
	if Display.effect("lost_health"):
		_drain.step(champ.hp, champ.max_hp, delta)
	else:
		_drain.reset()
	if not Display.effect("ready_glow"):
		_watched.clear()
		_flashes.clear()
		return
	for key in champ.ability_order:
		var a: AbilityData = champ.abilities[key]
		_watch_box(key, a.resource_path if a.resource_path != "" else a.display_name, champ.ability_rank(key) <= 0 or _usable(key, a), delta)
	for i in champ.spells.size():
		var s: SpellData = champ.spells[i]
		if s != null:
			_watch_box("spell%d" % i, s.id, champ.spell_cooldown(i) <= 0.0 or (s.kind == "revive"), delta)


func _watch_box(box: String, what: String, usable: bool, delta: float) -> void:
	if _watched.get(box, "") != what:
		_watched[box] = what
		_busy[box] = 0.0
	if not usable:
		_busy[box] += delta
		return
	if _busy[box] >= READY_AFTER:
		_flashes[box] = READY_FLASH
	_busy[box] = 0.0


## Off cooldown, with a charge left, or with its recast open.
func _usable(key: String, a: AbilityData) -> bool:
	return champ.cooldowns[key] <= 0.0 or (a.charges > 1 and champ.charges_ready(key) > 0) \
			or champ._recast_until.get(key, 0.0) > Game.match_time


## Whether the ultimate in slot `key` can be cast right now.
func ultimate_ready(key: String) -> bool:
	var a: AbilityData = champ.abilities[key]
	return a.is_ultimate() and champ.alive and champ.ability_rank(key) > 0 and _usable(key, a) \
			and champ.mana >= champ.burst_mana_cost(key, a) \
			and not (a.kind == "inversion" and champ.zerus.blocked(champ, a, champ.global_position) != "")


## The box `r` just came off cooldown: it lights up, a band of light crosses it
## and a frame spreads out from it.
func _draw_ready_flash(r: Rect2, box: String) -> void:
	if not _flashes.has(box):
		return
	var left: float = _flashes[box] / READY_FLASH
	var t := 1.0 - left
	draw_rect(r, Color(DarkRelay.UI_LINE.lerp(Color.WHITE, 0.6), 0.5 * left * left))
	var at := lerpf(r.position.x - 24.0, r.end.x, t)
	var off := Color(1, 1, 1, 0)
	var on := Color(1, 1, 1, 0.75 * left)
	for half in [[at, at + 12.0, off, on], [at + 12.0, at + 24.0, on, off]]:
		var a := clampf(half[0], r.position.x, r.end.x)
		var b := clampf(half[1], r.position.x, r.end.x)
		if b > a:
			draw_primitive(PackedVector2Array([Vector2(a, r.position.y), Vector2(b, r.position.y), Vector2(b, r.end.y), Vector2(a, r.end.y)]),
				PackedColorArray([half[2], half[3], half[3], half[2]]), PackedVector2Array())
	DrawShapes.frame(self, r.grow(1.0 + 5.0 * t), Color(Color.WHITE.lerp(DarkRelay.UI_LINE, t), left), 2.0)


## The ultimate is ready: a soft glow in the Voyager's own color breathes
## around its box and two lights run along the edge.
func _draw_ultimate_glow(r: Rect2) -> void:
	var tint: Color = champ.data.color_tint
	var c := Color.from_hsv(tint.h, minf(tint.s, 0.7), 1.0)
	var now := Time.get_ticks_msec() / 1000.0
	var breath := 0.7 + 0.3 * sin(now * 2.6)
	for k in 3:
		DrawShapes.frame(self, r.grow(2.0 + 2.0 * k), Color(c, breath * [0.6, 0.34, 0.15][k]), 2.0)
	var edge := r.grow(2.0)
	var around := 2.0 * (edge.size.x + edge.size.y)
	for k in 2:
		_draw_runner(edge, fmod(now * 70.0 + k * around * 0.5, around), c.lerp(Color.WHITE, 0.7))


## A light of 12 pixels on the edge of `r`, `at` pixels clockwise from its top
## left corner, bending round the corners.
func _draw_runner(r: Rect2, at: float, c: Color) -> void:
	var around := 2.0 * (r.size.x + r.size.y)
	for k in 3:
		var p := fmod(at - k * 4.0 + around, around)
		var spot: Vector2
		if p < r.size.x:
			spot = r.position + Vector2(p, 0)
		elif p < r.size.x + r.size.y:
			spot = Vector2(r.end.x, r.position.y + p - r.size.x)
		elif p < 2.0 * r.size.x + r.size.y:
			spot = Vector2(r.end.x - (p - r.size.x - r.size.y), r.end.y)
		else:
			spot = Vector2(r.position.x, r.end.y - (p - 2.0 * r.size.x - r.size.y))
		draw_rect(Rect2(spot - Vector2(2, 2) + Vector2.ONE * k * 0.5, Vector2(4, 4) - Vector2.ONE * k), Color(c, 0.9 - 0.28 * k))


func _ability_rect(i: int) -> Rect2:
	return Rect2(ABILITY_X + i * (ABILITY_SIZE + ABILITY_GAP), 6, ABILITY_SIZE, ABILITY_SIZE)


func _spell_rect(i: int) -> Rect2:
	return Rect2(SPELL_X + i * (SPELL_SIZE + SPELL_GAP), 6, SPELL_SIZE, SPELL_SIZE)


func _get_tooltip(at_position: Vector2) -> String:
	_tip_icon = null
	if not _has_champ():
		return ""
	for i in champ.spells.size():
		if _spell_rect(i).has_point(at_position):
			_tip_icon = AbilityIcons.spell(champ.spells[i])
			return Spells.describe(champ.spells[i], champ.level, Spells.KEYS[i] if i < Spells.KEYS.size() else "")
	for i in champ.ability_order.size():
		if _ability_rect(i).has_point(at_position):
			_tip_icon = AbilityIcons.champion(champ.data, champ.abilities[champ.ability_order[i]])
			return _ability_tooltip(champ.abilities[champ.ability_order[i]])
	var m := _module()
	if m != null and MODULE_RECT.grow(2).has_point(at_position):
		_tip_icon = AbilityIcons.reactor(m)
		return "%s\nReactor: %s" % [ReactorPanel.describe(m), ReactorPage.summary(champ.reactor_page)]
	if PASSIVE_RECT.has_point(at_position):
		_tip_icon = AbilityIcons.champion(champ.data, champ.data.passive)
		return _passive_tooltip()
	if LEVEL_CENTER.distance_to(at_position) <= 40.0:
		return _level_tooltip()
	return ""


## The box under panel point `at` for a smart ping (SmartPings): {kind,
## index} for an ability or utility spell box, else {}.
func announce_at(at: Vector2) -> Dictionary:
	if not _has_champ():
		return {}
	for i in champ.spells.size():
		if _spell_rect(i).has_point(at):
			return {"kind": SmartPings.SPELL, "index": i}
	for i in champ.ability_order.size():
		if _ability_rect(i).grow_individual(0, 6, 0, 0).has_point(at):
			return {"kind": SmartPings.ABILITY, "index": i}
	return {}


## For stream viewers (core/stream_feed.gd): each ability, passive and utility
## spell box with the text its tooltip shows, as [slot, box, text].
func stream_tips() -> Array:
	var out := []
	if not _has_champ() or champ.data == null:
		return out
	if champ.data.passive != null:
		out.append(["passive", PASSIVE_RECT, _passive_tooltip()])
	for i in champ.ability_order.size():
		out.append([champ.ability_order[i], _ability_rect(i), _ability_tooltip(champ.abilities[champ.ability_order[i]])])
	for i in champ.spells.size():
		out.append(["spell%d" % (i + 1), _spell_rect(i), Spells.describe(champ.spells[i], champ.level)])
	return out


## The ability whose icon the mouse is over, or null (the HUD draws its
## range on the ground: AbilityRangePreview).
func hovered_ability() -> AbilityData:
	if not _has_champ() or not is_visible_in_tree():
		return null
	var at := get_local_mouse_position()
	if not Rect2(Vector2.ZERO, size).has_point(at):
		return null
	for i in champ.ability_order.size():
		if _ability_rect(i).has_point(at):
			return champ.abilities.get(champ.ability_order[i])
	return null


## Ability, passive and spell tooltips show the icon beside the text, wrapped
## (DarkRelay.tooltip); others (the level badge) use the default tooltip.
func _make_custom_tooltip(for_text: String) -> Object:
	if _tip_icon == null:
		return null
	return DarkRelay.tooltip(for_text, _tip_icon)


## Left-click an ability with a gold notch (or the notch) to learn its next rank.
func _gui_input(event: InputEvent) -> void:
	if not _has_champ() or not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in champ.ability_order.size():
		# The hit area reaches up over the gold notch above the slot.
		if _ability_rect(i).grow_individual(0, 6, 0, 0).has_point(event.position):
			if champ.order_level_ability(champ.ability_order[i]):
				accept_event()
			return


func _passive_tooltip() -> String:
	var p: PassiveData = champ.data.passive
	if p == null:
		return "No Passive"
	var lines := PackedStringArray()
	lines.append("[Passive] %s" % p.display_name)
	var body := AbilityText.passive_text(p, champ)
	if body != "":
		lines.append(body)
	if p.effect == "flywheel":
		lines.append("Stored spin: %d / %d" % [roundi(champ.spin), roundi(TorqueKit.cap(champ))])
	elif p.effect in ["pressurized", "hive_tending", "equal_measure", "tip_weight", "drawn_fire", "station_keeping", "dash_guard", "proximity_damage", "feed_core"]:
		lines.append("Now: %s%%" % AbilityText._n(100.0 * champ.passive_value("amount")))
	elif p.effect == "scrap_plating":
		lines.append("Now: +%s Kinetic Resist and Energy Resist" % AbilityText._n(ScrapPlating.resist(champ)))
	elif p.effect == "focal_length":
		pass  # its description has the numbers
	elif p.effect != "stats" and p.effect != "cooldown_refund" and p.amount_for(champ) > 0.0:
		lines.append("Now: %d" % int(p.amount_for(champ)))
	if p.cooldown > 0.0:
		lines.append("Cooldown %.0fs" % champ.passive_value("cooldown"))
	if p.effect == "right_of_way":
		lines.append("Ram ready" if RightOfWay.ready(champ) else "Ram ready after %.1f s of moving" % (p.ram_ready_time - champ.way_time))
	if p.effect == "high_orbit":
		lines.append("High Orbit ready" if DrogueKit.orbit_ready(champ) else "High Orbit charging")
	elif p.effect == "tidal_tithe":
		lines.append("Tidal Mass: %d / %d" % [roundi(champ.roche_bank), roundi(RocheKit.bank_cap(champ))])
	if p.effect == "twin_rhythm":
		lines.append("Tally %d/%d (+%.1f KIN, +%.1f%% attack speed). Next gun: %s." % [champ.strafe_tally, p.tally_cap, champ.strafe_tally * p.tally_kin, champ.strafe_tally * p.tally_as * 100.0, StrafeKit.next_gun(champ).capitalize()])
		lines.append("Right: +%d%% KIN. Left: %d%% shred, up to %d stacks for %s s." % [roundi(champ.passive_value("right_kin") * 100), roundi(p.shred_pct * 100), int(champ.passive_value("shred_max_stacks")), str(p.duration)])
		lines.append("At %d Tally: Right adds %d%% of target max health as true damage against non-structures." % [p.tally_unlock, roundi(p.tally_true * 100)])
	if p.sample_interval > 0.0:
		var next := ""
		for at in p.milestone_counts():
			if champ.samples_collected < at:
				next = " (next unlock at %d)" % at
				break
		lines.append("Samples collected: %d%s" % [champ.samples_collected, next])
		if p.sample_rush_move_pct > 0.0 and champ.sample_rush_stacks > 0 and champ.sample_rush_left > 0.0:
			lines.append("Sample Rush: %d stack%s, +%d%% move speed, %.1fs left" % [champ.sample_rush_stacks,
				"" if champ.sample_rush_stacks == 1 else "s", roundi(champ.sample_rush_move_pct() * 100.0), champ.sample_rush_left])
	return "\n".join(lines)


func _level_tooltip() -> String:
	var lines := PackedStringArray()
	if champ.level < Champion.max_level():
		lines.append("Level %d   XP %d / %d" % [champ.level, int(champ.xp), int(champ.xp_to_next())])
	else:
		lines.append("Level %d (max)" % champ.level)
	lines.append(champ.data.display_name + " · " + champ.data.class_and_style())
	if champ.has_leftover_point():
		lines.append("%d stat point%s: %s or pick one bottom left" % [champ.skill_points, "" if champ.skill_points == 1 else "s", Hud._ks(["talent_1", "talent_2", "talent_3", "talent_4"])])
	elif champ.ability_points() > 0:
		lines.append("%d skill point%s: %s or click a gold notch" % [champ.ability_points(), "" if champ.ability_points() == 1 else "s", Hud._ks(["level_ability_q", "level_ability_w", "level_ability_e", "level_ability_r"])])
	var tier: TalentTier = champ.open_talent_tier()
	if tier != null:
		lines.append("Talent point saved (level %d): %s" % [tier.level, Hud._ks(["talent_1", "talent_2"])])
	for t in champ.talent_tiers():
		if champ.talent_picks.has(t.level):
			var opt: TalentOption = t.options[champ.talent_picks[t.level]]
			lines.append("Lv %d talent: %s" % [t.level, opt.display_name])
			if opt.description != "":
				lines.append("    " + opt.description)
	for sp in StatPointRules.get_rules().options:
		var n: int = champ.stat_point_picks.get(sp.id, 0)
		if n > 0:
			lines.append("Stat points: %s x%d" % [sp.display_name, n])
	return "\n".join(lines)


func _ability_tooltip(a: AbilityData) -> String:
	var base: AbilityData = champ.base_abilities.get(a.key, a)
	var shared := base.form_variant != null
	if shared and champ.in_second_form():
		base = base.form_variant
	var text := AbilityText.describe(base, champ, champ.ability_rank(a.key))
	if shared:
		text += "\nRank shared between forms."
	if champ.has_method("talents_for"):
		for opt in champ.talents_for(a.key):
			text += "\n" + AbilityText.wrap_text("Talent %s: %s" % [opt.display_name, opt.text()])
	return text

func _has_champ() -> bool:
	return champ != null and is_instance_valid(champ)


## The numbers _draw_still shows.
func _still_state() -> Array:
	if not _has_champ():
		return []
	return [champ, champ.attack_damage, champ.ability_power, champ.armor, champ.energy_resist, champ.attack_speed, champ.ability_haste,
		champ.move_speed, Crits.attack_chance(champ), champ.kills, champ.deaths, champ.assists, champ.cs, champ.gold,
		champ.inventory.item_passive_gold() if champ.inventory != null else 0.0,
		champ.spell_crit_chance, champ.crit_damage, champ.spell_crit_damage, champ.lifesteal, champ.armor_pen, champ.energy_pen,
		champ.flat_armor_pen, champ.flat_energy_pen, champ.tenacity, _starless_ready(champ),
		champ.pace() if champ.has_method("uses_pace") and champ.uses_pace() else 0.0]


func _draw_still() -> void:
	if not _has_champ():
		return
	var font := get_theme_default_font()
	_still.draw_arc(LEVEL_CENTER, XP_RADIUS, 0.0, TAU, 48, DarkRelay.HULL_EDGE, 5.0, true)
	_draw_portrait()
	_draw_economy(font)
	_draw_stats(font)


## Your Voyager's portrait, cut round to sit inside the XP ring.
func _draw_portrait() -> void:
	var face := AbilityIcons.small(AbilityIcons.portrait(champ.data), int(PORTRAIT_RADIUS * 2.0))
	if face == null:
		return
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 48:
		var d := Vector2.from_angle(TAU * i / 48.0)
		points.append(LEVEL_CENTER + d * PORTRAIT_RADIUS)
		uvs.append(Vector2(0.5, 0.5) + d * 0.5)
	_still.draw_colored_polygon(points, Color.WHITE, uvs, face)
	_still.draw_arc(LEVEL_CENTER, PORTRAIT_RADIUS, 0.0, TAU, 48, DarkRelay.VOID, 1.5, true)


func _draw() -> void:
	if not _has_champ():
		return
	var font := get_theme_default_font()
	_draw_level(font)
	_draw_passive(font)
	for i in champ.ability_order.size():
		_draw_ability(font, i)
	if _callout_left > 0.0:
		var slot: int = champ.ability_order.find(_callout_slot)
		if slot >= 0:
			var rect := _ability_rect(slot)
			DrawShapes.frame(self, rect.grow(-2.0), Color(BondBar.TEMPLATE_COLORS.callout, _callout_left / BondFx.LIFE), 3.0)
	for i in mini(champ.spells.size(), Spells.KEYS.size()):
		_draw_spell(font, i)
	_draw_module()
	_draw_bars(font)
	_draw_pet(font)
	if not champ.alive:
		# Only what sits on the metal goes dark, not the ground around it.
		var gray := Color(0.1, 0.1, 0.1, 0.55)
		draw_rect(STATS_RECT, gray)
		draw_circle(LEVEL_CENTER, 38.0, gray)
		draw_rect(Rect2(BARS_X - 2.0, 4.0, BARS_RIGHT - BARS_X + 4.0, PANEL_SIZE.y - 4.0), gray)
		# Revive still works while dead: draw its box again on top.
		for i in mini(champ.spells.size(), Spells.KEYS.size()):
			if champ.spells[i] != null and champ.spells[i].kind == "revive":
				_draw_spell(font, i)


func _draw_level(font: Font) -> void:
	var c := LEVEL_CENTER
	var frac := 1.0
	if champ.level < Champion.max_level():
		frac = clampf(champ.xp / maxf(champ.xp_to_next(), 1.0), 0.0, 1.0)
	if frac > 0.0:
		draw_arc(c, XP_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, COL_XP, 5.0, true)
	draw_style_box(_level_plate, Rect2(c.x - 20, c.y + 19, 40, 25))
	_text(DarkRelay.display_font(true), Vector2(c.x - 20, c.y + 39), str(champ.level), 22, COL_TEXT, 40, HORIZONTAL_ALIGNMENT_CENTER)
	var form_label := ""
	if champ.shark != null:
		form_label = "Jarvis" if champ.shark_form == "jarvis" else "On Foot"
	elif champ.zerus != null:
		form_label = champ.zerus_form.capitalize()
	elif champ.kit != null:
		form_label = champ.kit.form_text()
	if form_label != "":
		_text(font, Vector2(c.x - 46, 102), form_label, 10, COL_PASSIVE, 92, HORIZONTAL_ALIGNMENT_CENTER)
	_text(font, Vector2(c.x - 46, 115), champ.unit_name, DarkRelay.FS_SMALL, COL_DIM, 92, HORIZONTAL_ALIGNMENT_CENTER)
	# Unspent skill points: a gold badge on the ring.
	if champ.skill_points > 0:
		var b := c + Vector2(28, -31)
		var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 160.0)
		DrawShapes.circle(self, b, 12.0, Color(COL_LEARN, pulse))
		draw_arc(b, 12.0, 0.0, TAU, 24, DarkRelay.VOID, 2.0, true)
		_text(font, b + Vector2(-12, 6), "+%d" % champ.skill_points, 14, Color(0.1, 0.07, 0), 24, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_passive(font: Font) -> void:
	var r := PASSIVE_RECT
	var p: PassiveData = champ.data.passive
	draw_rect(r, DarkRelay.INSET)
	if p == null:
		DrawShapes.frame(self, r, Color(0.3, 0.3, 0.35), 1.0)
		return
	var icon := AbilityIcons.champion(champ.data, p)
	if icon != null:
		# Square icon in the tall box, under the P badge and above the attack pips.
		draw_texture_rect(icon, Rect2(r.position.x, r.position.y + (r.size.y - r.size.x) / 2.0, r.size.x, r.size.x), false)
	else:
		var name_h := font.get_multiline_string_size(p.display_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4, 10).y
		_text(font, Vector2(r.position.x + 2, r.position.y + (r.size.y - name_h) / 2.0 + 14), p.display_name, 10, COL_TEXT, r.size.x - 4, HORIZONTAL_ALIGNMENT_CENTER, true)
	var left: float = champ.passive_cooldown_left
	var border := COL_PASSIVE
	var cooldown: float = champ.passive_value("cooldown")
	if left > 0.0 and cooldown > 0.0:
		var shade_h: float = r.size.y * clampf(left / cooldown, 0.0, 1.0)
		draw_rect(Rect2(r.position, Vector2(r.size.x, shade_h)), Color(0, 0, 0, 0.65))
		_text(DarkRelay.display_font(true), Vector2(r.position.x, r.position.y + 40), str(int(ceilf(left))), 18, COL_TEXT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		border = COL_IDLE
	elif p.effect in ["high_orbit", "tidal_tithe"]:
		var label: String
		if p.effect == "high_orbit":
			label = "Ready" if DrogueKit.orbit_ready(champ) else "Charging"
		else:
			label = "%d / %d" % [roundi(champ.roche_bank), roundi(RocheKit.bank_cap(champ))]
		draw_rect(Rect2(r.position.x + 1, r.end.y - 17, r.size.x - 2, 15), Color(0, 0, 0, 0.75))
		_text(font, Vector2(r.position.x, r.end.y - 5), label, 10, COL_TEXT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif p.effect == "twin_rhythm":
		var fill := float(champ.strafe_tally) / p.tally_cap
		var width := r.size.x - 6.0
		var origin := Vector2(r.position.x + 3, r.end.y - 5)
		draw_rect(Rect2(origin, Vector2(width, 3)), Color(0.2, 0.2, 0.2))
		draw_rect(Rect2(origin, Vector2(width * fill, 3)), COL_PASSIVE)
		draw_rect(Rect2(origin + Vector2(width * p.tally_unlock / p.tally_cap, 0), Vector2(1, 3)), Color.WHITE)
		draw_rect(Rect2(r.position.x + 1, r.end.y - 19, r.size.x - 2, 14), Color(0, 0, 0, 0.75))
		_text(font, Vector2(r.position.x, r.end.y - 7), "%d %s" % [champ.strafe_tally, StrafeKit.next_gun(champ).capitalize()], 10, COL_TEXT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	elif p.trigger == "attack_count":
		# Pips fill toward the empowered attack.
		var n := maxi(p.count, 1)
		for i in n:
			var px := r.position.x + 4 + i * (r.size.x - 8) / n
			draw_rect(Rect2(px, r.end.y - 7, (r.size.x - 8) / n - 2, 4), COL_PASSIVE if i < champ.attack_counter else Color(0.25, 0.22, 0.32))
	elif p.trigger in ["attack_stacks", "flux"] or p.effect in ["feed_core", "accrete", "scrap_plating"]:
		# Charges built by attacks (Coil's Polarity), Quasar's Feed charges
		# Accretor's debris pieces and Salvor's plates: pips plus the count, both bright at
		# full charge, and a bar for the time left on them.
		var n := maxi(p.count, 1)
		var full: bool = champ.passive_stacks >= n
		for i in n:
			var px := r.position.x + 4 + i * (r.size.x - 8) / n
			draw_rect(Rect2(px, r.end.y - 7, (r.size.x - 8) / n - 2, 4), (COL_STACKS_FULL if full else COL_PASSIVE) if i < champ.passive_stacks else Color(0.25, 0.22, 0.32))
		if champ.passive_stacks > 0:
			draw_rect(Rect2(r.end - Vector2(22, 24), Vector2(20, 14)), Color(0, 0, 0, 0.75))
			_text(font, r.end - Vector2(22, 12), str(champ.passive_stacks), 12, COL_STACKS_FULL if full else COL_TEXT, 20, HORIZONTAL_ALIGNMENT_CENTER)
			# Accretor's pieces last the shield's duration, not stack_duration.
			var span: float = p.duration if p.effect == "accrete" else p.stack_duration
			if span > 0.0 and champ.passive_stack_left > 0.0:
				draw_rect(Rect2(r.position.x + 4, r.end.y - 10, (r.size.x - 8) * clampf(champ.passive_stack_left / span, 0.0, 1.0), 2), COL_PASSIVE)
		if full:
			border = COL_STACKS_FULL
	if p.effect == "right_of_way":
		# Fills as he moves; bright once the ram is ready.
		var fill := clampf(champ.way_time / maxf(p.ram_ready_time, 0.1), 0.0, 1.0)
		var bar := Rect2(r.position.x + 4, r.end.y - 7, r.size.x - 8, 4)
		draw_rect(bar, Color(0.25, 0.22, 0.32))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, 4)), COL_STACKS_FULL if fill >= 1.0 else COL_PASSIVE)
		if fill >= 1.0:
			border = COL_STACKS_FULL
	var counter: String = champ.kit.counter_text() if champ.kit != null else ""
	if counter != "":
		draw_rect(Rect2(r.end - Vector2(26, 18), Vector2(24, 14)), Color(0, 0, 0, 0.75))
		_text(font, r.end - Vector2(26, 6), counter, 12, COL_TEXT, 24, HORIZONTAL_ALIGNMENT_CENTER)
	if p.has_alternate():
		# Which of the two alternating effects fires next (Chorus's chords),
		# as a colored tab under the icon with its name.
		var alt: bool = champ.passive_alternate
		var tab := Rect2(r.position.x, r.end.y + 2, 64.0, 12)
		draw_rect(tab, Color(0, 0, 0, 0.8))
		draw_rect(Rect2(tab.position, Vector2(3, tab.size.y)), COL_CHORD_ALT if alt else COL_CHORD)
		_text(font, tab.position + Vector2(3, 10), p.alternate_label if alt else p.effect_label, 9, COL_CHORD_ALT if alt else COL_CHORD, tab.size.x - 3, HORIZONTAL_ALIGNMENT_CENTER)
	if p.effect == "supply_cycle":
		# Which crate Capcom's next single drop holds (Manifest cycles
		# Heal, Shield, Speed), as a colored tab under the icon.
		var ck: String = Pickup.KINDS[clampi(champ.supply_next, 0, 2)]
		var ccol: Color = Pickup.kind_color(ck, COL_PASSIVE)
		var ctab := Rect2(r.position.x, r.end.y + 2, 64.0, 12)
		draw_rect(ctab, Color(0, 0, 0, 0.8))
		draw_rect(Rect2(ctab.position, Vector2(3, ctab.size.y)), ccol)
		_text(font, ctab.position + Vector2(3, 10), ["Heal", "Shield", "Speed"][clampi(champ.supply_next, 0, 2)], 9, ccol, ctab.size.x - 3, HORIZONTAL_ALIGNMENT_CENTER)
	if p.sample_interval > 0.0:
		# Field samples collected, bottom right.
		draw_rect(Rect2(r.end - Vector2(22, 16), Vector2(20, 14)), Color(0, 0, 0, 0.75))
		_text(font, r.end - Vector2(22, 4), str(champ.samples_collected), 12, COL_TEXT, 20, HORIZONTAL_ALIGNMENT_CENTER)
		if p.sample_rush_move_pct > 0.0 and champ.sample_rush_stacks > 0 and champ.sample_rush_left > 0.0:
			# Sample Rush: a pip per stack along the top, the stack count top
			# right and a bar for the time left before it wears off.
			var rn := maxi(p.sample_rush_max_stacks, 1)
			for i in rn:
				var rx := r.position.x + 18 + i * (r.size.x - 22) / rn
				draw_rect(Rect2(rx, r.position.y + 4, (r.size.x - 22) / rn - 2, 4), COL_STACKS_FULL if i < champ.sample_rush_stacks else Color(0.25, 0.22, 0.32))
			draw_rect(Rect2(Vector2(r.end.x - 22, r.position.y + 10), Vector2(20, 14)), Color(0, 0, 0, 0.75))
			_text(font, Vector2(r.end.x - 22, r.position.y + 22), "x%d" % champ.sample_rush_stacks, 11, COL_STACKS_FULL, 20, HORIZONTAL_ALIGNMENT_CENTER)
			var cap := maxf(p.sample_rush_time_cap, p.sample_rush_duration)
			draw_rect(Rect2(r.position.x + 4, r.end.y - 4, (r.size.x - 8) * clampf(champ.sample_rush_left / cap, 0.0, 1.0), 2), COL_STACKS_FULL)
	DrawShapes.frame(self, r.grow(1.0), border, 2.0)
	_keycap(font, r.position + Vector2(-4, -3), "P", COL_PASSIVE)


func _draw_ability(font: Font, i: int) -> void:
	var r := _ability_rect(i)
	var key: String = champ.ability_order[i]
	var a: AbilityData = champ.abilities[key]
	var left: float = champ.cooldowns[key]
	var full: float = maxf(champ.cooldown_after_haste(a), 0.01)
	var no_mana: bool = champ.mana < champ.burst_mana_cost(key, a)
	var empowered: bool = a.kind == "empower" and champ.empower_time > 0.0
	var rank: int = champ.ability_rank(key)
	var learnable: bool = champ.can_level_ability(key)
	# Abilities with charges stay usable while one is left.
	var charged: bool = a.charges > 1
	var ready_charges: int = champ.charges_ready(key) if charged else 0

	if Display.effect("ready_glow") and ultimate_ready(key):
		_draw_ultimate_glow(r)
	draw_rect(r, DarkRelay.INSET if not a.is_ultimate() else DarkRelay.INSET.lerp(COL_PASSIVE, 0.12))
	var recast_open: bool = champ._recast_until.get(key, 0.0) > Game.match_time
	var icon := AbilityIcons.champion_recast(champ.data, a) if recast_open else AbilityIcons.champion(champ.data, a)
	var own: String = champ.kit.icon_now(key) if champ.kit != null else ""
	if own != "" and AbilityIcons.by_id(own) != null:
		icon = AbilityIcons.by_id(own)
	if icon != null:
		draw_texture_rect(icon, r, false)
	else:
		# Name centered in the box (one or two lines), under the key badge.
		var name_h := font.get_multiline_string_size(a.display_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 6, 11).y
		_text(font, Vector2(r.position.x + 3, r.position.y + (r.size.y - name_h) / 2.0 + 16), a.display_name, 11, COL_TEXT, r.size.x - 6, HORIZONTAL_ALIGNMENT_CENTER, true)
	_draw_rank_pips(r, key, rank, learnable)
	if shows_inactive_dot(champ, key):
		var inactive: float = champ.inactive_cooldowns[key]
		var shade := COL_READY if inactive <= 0.0 else COL_DIM
		DrawShapes.circle(self, Vector2(r.get_center().x, r.end.y + 12), 2.5, shade)
		if inactive > 0.0:
			_text(font, Vector2(r.get_center().x + 5, r.end.y + 15), str(ceili(inactive)), 9, shade, 20, HORIZONTAL_ALIGNMENT_LEFT)

	var border := COL_READY
	if rank <= 0 and a.kind != "brood_shift":
		# Not learned yet: dimmed, with the level it unlocks at.
		draw_rect(r, Color(0.02, 0.03, 0.06, 0.45 if learnable else 0.7))
		var need: int = champ.next_rank_level(key)
		if not learnable and need > 0:
			_text(font, Vector2(r.position.x, r.position.y + 36), "Lv %d" % need, DarkRelay.FS_SMALL, COL_DIM, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		border = COL_IDLE
	elif left > 0.0 and charged and ready_charges > 0:
		# A charge is coming back: a thin bar fills along the bottom.
		draw_rect(Rect2(r.position.x, r.end.y - 4, r.size.x * (1.0 - clampf(left / full, 0.0, 1.0)), 4), Color(COL_READY, 0.8))
	elif left > 0.0 and champ._recast_until.get(key, 0.0) > Game.match_time:
		# A recast is open (Paint's next spot): ready, with a bar for the window.
		border = COL_READY
	elif left > 0.0:
		# A dark sweep that unwinds clockwise as the cooldown runs out.
		_draw_sweep(r, clampf(left / full, 0.0, 1.0))
		var t := ("%.1f" % maxf(left, 0.1)) if left < 1.0 else str(int(ceilf(left)))
		_text(DarkRelay.display_font(true), Vector2(r.position.x, r.position.y + 40), t, 24, COL_TEXT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		border = COL_IDLE
	elif a.kind == "inversion" and champ.zerus.blocked(champ, a, champ.global_position) != "":
		draw_rect(r, Color(0, 0, 0, 0.6))
		border = COL_DIM
	elif no_mana:
		draw_rect(r, Color(0.05, 0.25, 0.45, 0.5))
		border = COL_NO_MANA
	if a.blink_land_hit:
		var flash_left := int(champ.get_meta("signal_jump_flash_until", 0)) - Time.get_ticks_msec()
		if flash_left > 0:
			draw_rect(r, Color(Color("#B39CFF"), 0.6 * flash_left / 350.0))
	if a.is_burst() and champ.is_burst_recast(key):
		if champ.burst_gap_left(key) > 0.0:
			draw_rect(r, Color(0, 0, 0, 0.45))
		var arc: float = TAU * champ.burst_window_left(key) / a.burst_window
		draw_arc(r.get_center(), r.size.x * 0.36, -PI / 2, -PI / 2 + arc, 40, COL_READY, 2.0, true)
	if empowered:
		border = COL_EMPOWER
	_draw_ready_flash(r, key)
	# The state ring sits just outside the icon art (which has its own frame).
	DrawShapes.frame(self, r.grow(1.0), border, 3.0 if empowered else 2.0)
	if learnable:
		# A gold notch above the slot: a rank can be learned (click or Ctrl + key).
		var pulse := 0.7 + 0.3 * sin(Time.get_ticks_msec() / 160.0)
		var cx := r.get_center().x
		var notch := PackedVector2Array([Vector2(cx - 10, r.position.y + 6), Vector2(cx + 10, r.position.y + 6), Vector2(cx, r.position.y - 5)])
		DrawShapes.corners(self, notch, Color(COL_LEARN, pulse))
		DrawShapes.frame(self, r.grow(1.0), Color(COL_LEARN, 0.35 * pulse), 2.0)

	_keycap(font, r.position + Vector2(-4, -3), Keybinds.short_label("ability_" + key.to_lower(), key))
	if charged and rank > 0 and not learnable:
		# Charges ready, top right (where the learn "+" goes).
		var badge := Rect2(r.end.x - 18, r.position.y + 2, 16, 16)
		draw_rect(badge, Color(DarkRelay.VOID, 0.85))
		_text(font, badge.position + Vector2(0, 13), str(ready_charges), 13, COL_READY if ready_charges > 0 else COL_DIM, 16, HORIZONTAL_ALIGNMENT_CENTER)
	if a.cost_label != "" and rank > 0:
		# The number only ("4%"); the tooltip has the rest.
		_text(font, r.position + Vector2(4.0, r.size.y - 4), VoyagerKit.cost_of(a).get_slice(" ", 0), 11,
			COL_TEXT if champ.kit == null or champ.kit.can_pay(a) else Color(1.0, 0.5, 0.45), 40, HORIZONTAL_ALIGNMENT_LEFT)
	elif a.mana_cost > 0.0 and rank > 0:
		# Bottom left over an icon, whose damage badge sits bottom right.
		var mana_x := 4.0 if icon != null else r.size.x - 44.0
		_text(font, r.position + Vector2(mana_x, r.size.y - 4), str(int(a.mana_cost)), 11,
			Color(0.6, 0.75, 1.0) if not no_mana else Color(1.0, 0.5, 0.45), 40,
			HORIZONTAL_ALIGNMENT_LEFT if icon != null else HORIZONTAL_ALIGNMENT_RIGHT)


## A utility spell box: its key, short name and a fixed cooldown that drains
## like an ability's. Spells that unlock later show the unlock time.
func _draw_spell(font: Font, i: int) -> void:
	var r := _spell_rect(i)
	var s: SpellData = champ.spells[i]
	if s == null:
		return
	var left: float = champ.spell_cooldown(i)
	draw_rect(r, DarkRelay.INSET.lerp(s.color, 0.12))
	var icon := AbilityIcons.spell(s)
	if icon != null:
		draw_texture_rect(icon, r, false)
	else:
		var name_h := font.get_multiline_string_size(s.short_name, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 4, 11).y
		_text(font, Vector2(r.position.x + 2, r.position.y + (r.size.y - name_h) / 2.0 + 18), s.short_name, 11, COL_TEXT, r.size.x - 4, HORIZONTAL_ALIGNMENT_CENTER, true)
	var border := COL_READY
	var locked: float = s.usable_from - Game.match_time
	var unusable: bool = (s.kind == "revive") == champ.alive
	if left > 0.0:
		_draw_sweep(r, clampf(left / maxf(s.cooldown, 0.01), 0.0, 1.0))
		_text(DarkRelay.display_font(true), Vector2(r.position.x, r.position.y + 35), str(int(ceilf(left))), 20, COL_TEXT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		border = COL_IDLE
	elif locked > 0.0:
		draw_rect(r, Color(0, 0, 0, 0.6))
		_text(font, Vector2(r.position.x, r.position.y + 46), "%d:%02d" % [int(s.usable_from) / 60, int(s.usable_from) % 60], 12, COL_DIM, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		border = COL_IDLE
	elif unusable:
		draw_rect(r, Color(0, 0, 0, 0.45))
		border = COL_IDLE
	_draw_ready_flash(r, "spell%d" % i)
	DrawShapes.frame(self, r.grow(1.0), border, 2.0)
	_keycap(font, r.position + Vector2(-4, -3), Keybinds.short_label("spell_%d" % (i + 1), Spells.KEYS[i]))


## The Reactor Module icon with a sweep while its cooldown runs.
func _draw_module() -> void:
	var m := _module()
	if m == null:
		return
	var r := MODULE_RECT
	draw_rect(r, DarkRelay.INSET)
	var icon := AbilityIcons.reactor(m)
	if icon != null:
		draw_texture_rect(icon, r, false)
	var left := _module_time_left()
	if left > 0.0 and m.cooldown > 0.0:
		_draw_sweep(r, clampf(left / m.cooldown, 0.0, 1.0))
	DrawShapes.frame(self, r.grow(1.0), Color(ReactorPanel.option_color(m), 0.35 if left > 0.0 else 0.9), 1.5)


## One pip per rank under the box: gold when learned, outlined when the
## next rank can be learned now.
## True when the slot `key` draws the small dot for its other-form ability
## (Zerus's Shroud/Condensed swap): only once the slot has a rank, since an
## unlearned ability is not Ready in either form.
static func shows_inactive_dot(c, key: String) -> bool:
	return c.inactive_cooldowns.has(key) and c.ability_rank(key) > 0


func _draw_rank_pips(r: Rect2, key: String, rank: int, learnable: bool) -> void:
	var n: int = champ.max_rank(key)
	if n <= 0:
		return
	var w := (r.size.x - 4) / n
	for i in n:
		var pip := Rect2(r.position.x + 2 + i * w, r.end.y + 4, w - 3, 4)
		if i < rank:
			draw_rect(pip, DarkRelay.UI_LINE)
		else:
			draw_rect(pip, DarkRelay.HULL_EDGE)
			if i == rank and learnable:
				DrawShapes.frame(self, pip, COL_LEARN, 1.0)


func _draw_bars(font: Font) -> void:
	var x0 := BARS_X
	var w := BARS_RIGHT - x0
	if not champ.breach_surge_ends.is_empty():
		w = SURGE_RECT.position.x - x0 - 4
		var left := maxf(0.0, champ.breach_surge_ends[0] - Game.match_time)
		var baseline := SURGE_RECT.get_center().y + (font.get_ascent(11) - font.get_descent(11)) * 0.5
		_text(font, Vector2(SURGE_RECT.position.x, baseline), "Breach Surge ×%d  %.1f s" % [champ.breach_surge_ends.size(), left], 11, COL_EMPOWER, SURGE_RECT.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	# Health, with any shield drawn as a white segment after it.
	var hp_r := Rect2(x0, 81, w, 20)
	draw_rect(hp_r, COL_HP_BACK)
	var shield: float = champ.shield if champ.shield_time > 0.0 else 0.0
	var total: float = maxf(champ.max_hp, champ.hp + shield)
	var hp_w: float = w * clampf(champ.hp / total, 0.0, 1.0)
	draw_rect(Rect2(hp_r.position, Vector2(hp_w, hp_r.size.y)), COL_HP)
	draw_rect(Rect2(hp_r.position, Vector2(hp_w, hp_r.size.y * 0.4)), Color(COL_HP_TOP, 0.55))
	if _drain.shown > champ.hp:
		var lost_w: float = w * clampf(_drain.shown / total, 0.0, 1.0) - hp_w
		draw_rect(Rect2(hp_r.position + Vector2(hp_w, 0), Vector2(maxf(lost_w, 0.0), hp_r.size.y)), _drain.color())
	var owed_w: float = w * clampf(champ.owed_health(), 0.0, champ.hp) / total
	if owed_w > 0.0:
		draw_rect(Rect2(hp_r.position + Vector2(hp_w - owed_w, 0), Vector2(owed_w, hp_r.size.y)), Color(0, 0, 0, 0.55))
	if shield > 0.0:
		var sh_w: float = w * clampf(shield / total, 0.0, 1.0)
		draw_rect(Rect2(hp_r.position + Vector2(hp_w, 0), Vector2(sh_w, hp_r.size.y)), COL_SHIELD)
	_ticks(hp_r, total)
	DrawShapes.frame(self, hp_r, Color(0, 0, 0, 0.8), 1.0)
	var hp_text := "%d / %d" % [int(ceilf(champ.hp)), int(ceilf(champ.max_hp))]
	if shield > 0.0:
		hp_text += "  (+%d)" % int(shield)
	_text(DarkRelay.ui_font(700), Vector2(x0, 96), hp_text, DarkRelay.FS_SMALL, COL_TEXT, w, HORIZONTAL_ALIGNMENT_CENTER)

	# Resource bar. A kit's own meter (VoyagerKit.gauge) takes its right third.
	var mp_r := Rect2(x0, 104, w, 13)
	var gauge: Array = champ.kit.gauge() if champ.kit != null else []
	if not gauge.is_empty():
		w = roundf(w * 0.64)
		mp_r.size.x = w
		var g_r := Rect2(x0 + w + 4, 104, BARS_RIGHT - x0 - w - 4, 13)
		var g_w := g_r.size.x * clampf(gauge[0], 0.0, 1.0)
		draw_rect(g_r, Color("0A1426"))
		draw_rect(Rect2(g_r.position, Vector2(g_w, g_r.size.y)), gauge[1])
		draw_rect(Rect2(g_r.position, Vector2(g_w, g_r.size.y * 0.4)), Color(1, 1, 1, 0.22))
		DrawShapes.frame(self, g_r, Color(0, 0, 0, 0.8), 1.0)
		_text(DarkRelay.ui_font(600), Vector2(g_r.position.x, 115), gauge[2], 11, COL_TEXT, g_r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(mp_r, Color("0A1426"))
	if champ.max_mana > 0.0:
		var mp_w := w * clampf(champ.mana / champ.max_mana, 0.0, 1.0)
		draw_rect(Rect2(mp_r.position, Vector2(mp_w, mp_r.size.y)), SharkbiteKit.BAR_COLOR if champ.shark != null else COL_MANA)
		if champ.shark == null:
			draw_rect(Rect2(mp_r.position, Vector2(mp_w, mp_r.size.y * 0.4)), Color(COL_MANA_TOP, 0.45))
	DrawShapes.frame(self, mp_r, Color(0, 0, 0, 0.8), 1.0)
	var resource_label := "Shark Bar  " if champ.shark != null else ""
	if champ.max_mana > 0.0:
		_text(DarkRelay.ui_font(600), Vector2(x0, 115), resource_label + "%d / %d" % [int(champ.mana), int(champ.max_mana)], 11, COL_TEXT, w, HORIZONTAL_ALIGNMENT_CENTER)


## A pet (Goobler's Pickler): a thin health strip under the passive, or the
## reboot countdown while it is down.
func _draw_pet(font: Font) -> void:
	var p = champ.get("pet")
	if p == null or not is_instance_valid(p):
		return
	var r := Rect2(PASSIVE_RECT.position.x, PASSIVE_RECT.end.y + 3, PASSIVE_RECT.size.x, 8)
	draw_rect(r, COL_HP_BACK)
	if p.is_up():
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(p.hp / maxf(p.max_hp, 1.0), 0.0, 1.0), r.size.y)), COL_HP)
		if p.shield > 0.0:
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x * clampf(p.shield / maxf(p.max_hp, 1.0), 0.0, 1.0), 2), COL_SHIELD)
	elif champ.alive and p.respawn_left > 0.0:
		var total: float = maxf(p.reboot_time(), 0.1)
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(1.0 - p.respawn_left / total, 0.0, 1.0), r.size.y)), Color(1.0, 0.6, 0.25, 0.6))
		# The seconds left sit at the foot of the passive box.
		draw_rect(Rect2(r.position.x + 8, PASSIVE_RECT.end.y - 15, r.size.x - 16, 14), Color(0, 0, 0, 0.75))
		_text(font, Vector2(r.position.x, PASSIVE_RECT.end.y - 3), str(int(ceilf(p.respawn_left))), 12, Color(1.0, 0.7, 0.4), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	DrawShapes.frame(self, r, Color(0, 0, 0, 0.8), 1.0)


## Faint marks every 100 health so the bar reads at a glance.
func _ticks(r: Rect2, total: float) -> void:
	if total <= 0.0:
		return
	var step := 100.0
	var x := step
	while x < total:
		var px: float = r.position.x + r.size.x * (x / total)
		var big := int(x) % 1000 == 0
		draw_line(Vector2(px, r.position.y), Vector2(px, r.position.y + (r.size.y if big else r.size.y * 0.45)), Color(0, 0, 0, 0.5), 1.0)
		x += step


## Gold under the spell boxes; CS and K/D in the stats column (_draw_stats).
func _draw_economy(font: Font) -> void:
	var x := SPELL_X
	var w := BARS_RIGHT - x
	var gold_text := str(champ.gold)
	# A coin, then the amount in the display font.
	_still.draw_circle(Vector2(x + 7, 70), 7.0, Color("E0A920"))
	_still.draw_circle(Vector2(x + 6, 69), 4.5, Color("FFE27A"))
	var dfont := DarkRelay.display_font(true)
	_text_on(_still, dfont, Vector2(x + 18, 77), gold_text, 20, COL_GOLD, w - 18, HORIZONTAL_ALIGNMENT_LEFT)
	var gx := 18.0 + dfont.get_string_size(gold_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 8.0
	# Passive income per interval, base plus items (the utility quest starter).
	var r := Shop.rules()
	if r.passive_gold_interval > 0.0:
		var bonus: float = champ.inventory.item_passive_gold() if champ.inventory != null else 0.0
		var rate := (r.passive_gold if Game.holdout == null else 0.0) + bonus
		if rate > 0.0:
			var amount: String = str(int(rate)) if is_equal_approx(rate, roundf(rate)) else "%.1f" % rate
			var txt := "+%s / %d s" % [amount, int(r.passive_gold_interval)]
			# Five-digit gold leaves less room: keep the amount, drop the interval.
			if font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x > w - gx:
				txt = "+" + amount
			_text_on(_still, font, Vector2(x + gx, 76), txt, 12, DarkRelay.TEXT_2 if bonus <= 0.0 else Color(1.0, 0.95, 0.6), maxf(w - gx, 1.0), HORIZONTAL_ALIGNMENT_LEFT)


func _draw_stats(font: Font) -> void:
	var box := STATS_RECT.grow_individual(-4.0, 0.0, -4.0, 0.0)
	var x := box.position.x
	var rows := [
		["KIN", str(int(champ.attack_damage))], ["NRG", str(int(champ.ability_power))],
		["K.Res", str(int(champ.armor))], ["E.Res", str(int(champ.energy_resist))],
		["AS", "%.2f" % champ.attack_speed], ["Haste", str(int(champ.ability_haste))],
		["Move", "%.1f" % champ.move_speed], ["Crit", "%d%%" % roundi(Crits.attack_chance(champ) * 100.0)],
	]
	var extra := _wrap_stats(_extra_stats(), font, box.size.x)
	# The rows share what the lines under them leave.
	var top := box.position.y + 22.0
	var pitch: float = (box.end.y - top - [2.0, 14.0, 25.0][extra.size()]) / 4.0
	var half := (box.size.x - 6.0) / 2.0
	for i in rows.size():
		var p := Vector2(x + (i % 2) * (half + 6.0), roundf(top + pitch * (i / 2 + 0.5) + 4.5))
		var vcol := COL_TEXT
		if i == 0:
			vcol = DarkRelay.KINETIC_TEXT
		elif i == 1:
			vcol = DarkRelay.ENERGY_TEXT
		_text_on(_still, font, p, rows[i][0], 10, DarkRelay.TEXT_3, 34, HORIZONTAL_ALIGNMENT_LEFT)
		_text_on(_still, DarkRelay.ui_font(600), p, rows[i][1], 12, vcol, half, HORIZONTAL_ALIGNMENT_RIGHT)
	for i in extra.size():
		_text_on(_still, font, Vector2(x, box.end.y - 4.0 - 11.0 * (extra.size() - 1 - i)), extra[i], 10, COL_DIM, box.size.x, HORIZONTAL_ALIGNMENT_LEFT)
	_text_on(_still, DarkRelay.display_font(true), Vector2(x, box.position.y + 16.0), "%d/%d/%d" % [champ.kills, champ.deaths, champ.assists], 14, COL_TEXT, 70, HORIZONTAL_ALIGNMENT_LEFT)
	_text_on(_still, font, Vector2(x, box.position.y + 16.0), "CS %d" % champ.cs, 12, DarkRelay.TEXT_2, box.size.x, HORIZONTAL_ALIGNMENT_RIGHT)
	_still.draw_line(Vector2(x, top), Vector2(box.end.x, top), DarkRelay.HULL_EDGE, 1.0)


## The stats that only some builds have, under the grid.
func _extra_stats() -> PackedStringArray:
	# Spell crit chance, and crit multipliers once items raise them (the
	# attack crit chance is in the grid above).
	var pace_on: bool = champ.has_method("uses_pace") and champ.uses_pace()
	var extra := PackedStringArray()
	# Pace (Meridian): bonus move speed as points, 1 per 0.01 m/s.
	if pace_on:
		extra.append("Pace %d" % roundi(champ.pace()))
	if champ.spell_crit_chance > 0.0:
		extra.append("SCrit %d%%" % roundi(Crits.spell_chance(champ) * 100.0))
	if champ.crit_damage > 0.0:
		extra.append("Crit x%.2f" % Crits.attack_mult(champ))
	if champ.spell_crit_damage > 0.0:
		extra.append("SCrit x%.2f" % Crits.spell_mult(champ))
	if champ.lifesteal > 0.0:
		extra.append("LS %d%%" % int(champ.lifesteal * 100.0))
	if champ.armor_pen > 0.0 or champ.flat_armor_pen > 0.0:
		extra.append("Pen " + _pen_text(champ.armor_pen, champ.flat_armor_pen))
	if champ.energy_pen > 0.0 or champ.flat_energy_pen > 0.0:
		extra.append("EPen " + _pen_text(champ.energy_pen, champ.flat_energy_pen))
	if champ.tenacity > 0.0:
		extra.append("Ten %d%%" % roundi(champ.tenacity * 100.0))
	if _starless_ready(champ):
		extra.append("STARLESS")
	return extra


## `parts` over at most two lines `width` wide; what doesn't fit runs off the second.
func _wrap_stats(parts: PackedStringArray, font: Font, width: float) -> PackedStringArray:
	var lines := PackedStringArray()
	for part in parts:
		var joined := part if lines.is_empty() else lines[-1] + "  " + part
		if lines.is_empty() or (lines.size() < 2 and font.get_string_size(joined, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x > width):
			lines.append(part)
		else:
			lines[-1] = joined
	return lines


## True when a Nebula-Touched item's Starless hit is ready (offline: the
## inventory lives on this machine).
func _starless_ready(champ) -> bool:
	return champ.inventory != null and champ.inventory.has_method("starless_ready") and champ.inventory.starless_ready()


## "30%", "12" or "30%+12": percent pen, flat pen or both.
func _pen_text(pct: float, flat: float) -> String:
	var parts := PackedStringArray()
	if pct > 0.0:
		parts.append("%d%%" % int(pct * 100.0))
	if flat > 0.0:
		parts.append(str(int(flat)))
	return "+".join(parts)


## Outlined text. `pos` is the baseline-left of a box `width` wide.
func _text(font: Font, pos: Vector2, s: String, font_size: int, col: Color, width: float, align: HorizontalAlignment, wrap := false) -> void:
	if wrap:
		draw_multiline_string_outline(font, pos - Vector2(0, font_size), s, align, width, font_size, 2, 4, Color(0, 0, 0))
		draw_multiline_string(font, pos - Vector2(0, font_size), s, align, width, font_size, 2, col)
		return
	_text_on(self, font, pos, s, font_size, col, width, align)


static func _text_on(on: CanvasItem, font: Font, pos: Vector2, s: String, font_size: int, col: Color, width: float, align: HorizontalAlignment) -> void:
	on.draw_string_outline(font, pos, s, align, width, font_size, 4, Color(0, 0, 0))
	on.draw_string(font, pos, s, align, width, font_size, col)


## A keycap chip (Q, W, D, P...) on the top-left corner of a slot, just
## outside the icon art.
func _keycap(font: Font, at: Vector2, key: String, col := COL_TEXT) -> void:
	var fs := DarkRelay.FS_MICRO
	var w := maxf(16.0, font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0)
	var box := Rect2(at, Vector2(w, 16))
	draw_rect(box, DarkRelay.VOID)
	DrawShapes.frame(self, box, DarkRelay.HULL_EDGE, 1.0)
	draw_string(DarkRelay.ui_font(700), Vector2(at.x, at.y + 12), key, HORIZONTAL_ALIGNMENT_CENTER, w, fs, col)


## A cooldown sweep over the square `r`: the `frac` of the box still on cooldown,
## shaded as a pie that unwinds clockwise from 12 o'clock.
func _draw_sweep(r: Rect2, frac: float) -> void:
	draw_rect(r, Color(0, 0, 0, 0.2))
	if frac <= 0.0:
		return
	if frac >= 0.995:
		draw_rect(r, Color(0.02, 0.04, 0.08, 0.72))
		return
	var c := r.get_center()
	var a0 := -PI / 2.0 + TAU * (1.0 - frac)
	var a1 := -PI / 2.0 + TAU
	# One triangle from the middle to each stretch of the box's edge: it bends
	# only at the corners.
	var from := c + _to_edge(r, a0)
	for k in 5:
		var corner := -PI / 4.0 + PI / 2.0 * k
		if k < 4 and corner <= a0:
			continue
		var to := c + _to_edge(r, corner if k < 4 else a1)
		DrawShapes.corners(self, PackedVector2Array([c, from, to]), Color(0.02, 0.04, 0.08, 0.72))
		from = to


## From the middle of the box `r` to its edge in the direction `a`.
static func _to_edge(r: Rect2, a: float) -> Vector2:
	var d := Vector2(cos(a), sin(a))
	return d * minf((r.size.x * 0.5) / maxf(absf(d.x), 0.0001), (r.size.y * 0.5) / maxf(absf(d.y), 0.0001))
