extends Node
## Smoke test for the NEW tooltip badges and the Discord button:
##   godot --headless --path . res://tests/new_content_smoke.tscn
## Checks data/new_content.json parses and every Voyager and item it names
## exists, an entry is NEW inside its window and not after it, tagged
## tooltip text strips back to the original, an engine-style tooltip label
## and a custom one (DarkRelay.tooltip) with the marker get a NEW badge, the Voyager hover card shows the badge
## for a new Voyager only, and the main menu has a Discord button that opens
## the Official Ryan's Relay invite.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_begin.call_deferred()


func _begin() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.create_timer(30.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	await _run()
	_finish()


func _run() -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string(NewContent.DATA_FILE))
	_check(typeof(raw) == TYPE_DICTIONARY and raw.get("entries", []).size() > 0, "data/new_content.json parses and has entries")
	if typeof(raw) != TYPE_DICTIONARY:
		return
	var voyagers := {}
	for d in ChampionSelect.find_champions():
		voyagers[d.display_name.to_lower()] = d
	var items := {}
	for it in Shop.all_items():
		items[it.display_name.to_lower()] = it
		items[it.id.to_lower()] = it
	var newest := 0.0
	var a_voyager: ChampionData = null
	var an_item: ItemData = null
	# When each entry was added: checks run inside that entry's own NEW
	# window, so an older entry can be checked after newer ones are added.
	var added_at := {}
	for e in raw["entries"]:
		var kind := str(e["kind"])
		var n := str(e["name"]).to_lower()
		_check(kind in ["voyager", "item", "feature"], "%s: kind %s is known" % [n, kind])
		_check(Time.get_unix_time_from_datetime_string(str(e["added"]) + "T00:00:00") > 0, "%s: date %s reads" % [n, e["added"]])
		newest = maxf(newest, Time.get_unix_time_from_datetime_string(str(e["added"]) + "T00:00:00"))
		added_at[kind + ":" + n] = Time.get_unix_time_from_datetime_string(str(e["added"]) + "T00:00:00")
		if kind == "voyager":
			_check(voyagers.has(n), "Voyager %s exists" % n)
			if voyagers.has(n):
				a_voyager = voyagers[n]
		elif kind == "item":
			_check(items.has(n), "item %s exists" % n)
			if items.has(n):
				an_item = items[n]

	# Every Voyager the DEV patch notes announce as new, inside the NEW
	# window, has a NEW badge entry.
	var badged := {}
	for e in raw["entries"]:
		if str(e["kind"]) == "voyager":
			badged[str(e["name"]).to_lower()] = true
	var window := float(raw.get("days", 14)) * 86400.0
	for e in PatchNotesScreen.load_entries(PatchNotesScreen.BETA_FILE):
		var title := str(e.get("title", ""))
		if not title.begins_with("New Voyager: "):
			continue
		var when := Time.get_unix_time_from_datetime_string(str(e.get("date", "")) + "T00:00:00")
		if when <= 0 or newest - when >= window:
			continue
		var who := title.trim_prefix("New Voyager: ").get_slice(",", 0).get_slice(" ", 0).to_lower()
		_check(badged.has(who), "new Voyager %s from the patch notes has a NEW badge" % who)

	for item_name in ["galvanic shard", "surge bracer", "snare dynamo"]:
		_check(added_at.get("item:" + item_name) == Time.get_unix_time_from_datetime_string("2026-12-15T00:00:00"), item_name + " badge starts on release day")
	_check(added_at.get("voyager:sharkbite") == Time.get_unix_time_from_datetime_string("2026-12-16T00:00:00"), "Sharkbite badge starts on release day")

	# Inside the window, then after it.
	NewContent.reload()
	var discord_at: float = added_at.get("feature:discord", newest)
	var voyager_at: float = added_at.get("voyager:" + a_voyager.display_name.to_lower(), newest) if a_voyager != null else newest
	NewContent.now_override = discord_at + 3600.0
	_check(NewContent.is_new("feature", "discord"), "the Discord button is NEW")
	if an_item != null:
		var item_at: float = added_at.get("item:" + an_item.display_name.to_lower(), added_at.get("item:" + an_item.id.to_lower(), newest))
		NewContent.now_override = item_at + 3600.0
		_check(NewContent.is_new_item(an_item), "%s is NEW" % an_item.display_name)
	NewContent.now_override = voyager_at + 3600.0
	if a_voyager != null:
		_check(NewContent.is_new_voyager(a_voyager), "%s is NEW" % a_voyager.display_name)
	_check(not NewContent.is_new("voyager", "no such voyager"), "an unlisted name is not NEW")
	var old_voyager: ChampionData = null
	for n in voyagers:
		if not NewContent.is_new_voyager(voyagers[n]):
			old_voyager = voyagers[n]
			break
	_check(old_voyager != null, "older Voyagers are not NEW")
	var raw_days := int(raw.get("days", NewContent.DEFAULT_DAYS))
	NewContent.now_override = newest + (raw_days + 1) * 86400.0
	_check(NewContent.new_names("voyager").is_empty() and NewContent.new_names("item").is_empty(), "nothing is NEW %d days later" % (raw_days + 1))
	NewContent.now_override = voyager_at + 3600.0

	# Tagging.
	var plain := "Phase Lens\n+20 NRG"
	var tagged := NewContent.tag(plain, true)
	_check(NewContent.has_tag(tagged) and NewContent.strip(tagged) == plain, "tag and strip round-trip")
	_check(NewContent.tag(plain, false) == plain, "untagged text is unchanged")
	_check(NewContent.tag(tagged, true) == tagged, "tagging twice adds one marker")

	# An engine tooltip label (a plain Label with the text) gets the badge.
	NewContent.install(get_tree())
	var l := Label.new()
	l.text = tagged
	add_child(l)
	await get_tree().process_frame
	await get_tree().process_frame
	var badge := l.get_node_or_null("NewBadge")
	_check(badge != null, "a tagged tooltip label gets a NEW badge")
	if badge != null:
		_check(badge.size.y <= l.get_line_height() + 2, "the badge fits the label's empty first line")
	var l2 := Label.new()
	l2.text = plain
	add_child(l2)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(l2.get_node_or_null("NewBadge") == null, "an untagged label gets no badge")

	# Custom tooltips (DarkRelay.tooltip: scoreboard items, HUD abilities).
	var custom := DarkRelay.tooltip(tagged)
	_check(custom.find_child("NewBadge", true, false) != null, "a custom tooltip gets the NEW badge")
	var bodies: Array = custom.find_children("*", "RichTextLabel", true, false).filter(func(x): return x.get_meta("plain_text", "") == plain)
	var inner: RichTextLabel = bodies.front() if not bodies.is_empty() else null
	_check(inner != null, "its text has no marker")
	custom.free()

	# The Voyager hover card.
	if a_voyager != null and old_voyager != null:
		var card := ChampionHoverCard.new()
		add_child(card)
		card.show_for(a_voyager, Rect2(100, 100, 50, 50))
		_check(card._new_row.visible, "the hover card shows NEW for %s" % a_voyager.display_name)
		card.show_for(old_voyager, Rect2(100, 100, 50, 50))
		_check(not card._new_row.visible, "the hover card hides NEW for %s" % old_voyager.display_name)
		card.queue_free()

	# The main menu's Discord button.
	NewContent.now_override = discord_at + 3600.0
	# The clip loading check needs the Fight Clips background.
	var old_bg := Display.menu_background
	Display.menu_background = Display.MENU_BG_CLIPS
	var menu = load("res://menu.tscn").instantiate()
	add_child(menu)
	Display.menu_background = old_bg
	_check(menu._art.clip_count() == 1, "only the first clip joins the rotation during menu setup")
	await get_tree().process_frame
	var discord: Button = menu.find_child("DiscordButton", true, false)
	_check(discord != null, "the main menu has a Discord button")
	if discord != null:
		_check(discord.icon != null and discord.text == "", "it is the Discord icon, no text")
		_check(discord.custom_minimum_size.x == discord.custom_minimum_size.y, "it is a square")
		var quit_b: Button = null
		for b in menu._main_box.find_children("*", "Button", true, false):
			if b.text == "Quit":
				quit_b = b
		await get_tree().process_frame
		_check(quit_b != null and quit_b.get_parent() == discord.get_parent() and quit_b.size.x > discord.size.x * 3.0,
			"Quit shares its row and is the wide button")
		if quit_b != null:
			var mid_quit := quit_b.get_global_rect().get_center().x
			var mid_box: float = menu._main_box.get_global_rect().get_center().x
			_check(absf(mid_quit - mid_box) <= 1.0, "Quit is centered with the buttons above (%.1f vs %.1f)" % [mid_quit, mid_box])
		_check(discord.tooltip_text.contains("Discord"), "its tooltip says Discord")
		var web: Button = menu.find_child("WebsiteButton", true, false)
		_check(web != null and web.icon != null and web.text == "", "the website button is an icon, no text")
		_check(RelayLogo.mark_texture(40) != null and RelayLogo.mark_texture(40).get_width() == 40, "the Relay logo mark rasterizes square")
		if web != null:
			_check(web.get_parent() == discord.get_parent() and web.get_index() == 0 and discord.get_index() == 2,
				"website, Quit and Discord share the last row, website on the left")
			_check(web.size == discord.size, "the website and Discord squares match")
		_check(menu.WEBSITE_URL == "https://relaymoba.com", "it opens relaymoba.com")
		_check(NewContent.has_tag(discord.tooltip_text), "its tooltip carries the NEW badge")
	_check(menu.DISCORD_INVITE == "https://discord.gg/hCCgKKyq9p", "it opens the Official Ryan's Relay invite")
	menu.queue_free()
	NewContent.now_override = 0.0


func _check(ok: bool, what: String) -> void:
	if ok:
		print("PASS: ", what)
	else:
		_failures += 1
		print("FAIL: ", what)


func _finish() -> void:
	print("new_content_smoke: %s (%d failures)" % ["OK" if _failures == 0 else "FAILED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
