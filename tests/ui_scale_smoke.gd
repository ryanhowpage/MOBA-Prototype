extends "res://tests/lobby_screenshot.gd"
## Headless layout checks in logical pixels, including live changes of scale.


class LayoutMenu extends MainMenu:
	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_build()

	func _make_background() -> Control:
		return MenuScene3D.new()


func _run() -> void:
	var menu := LayoutMenu.new()
	add_child(menu)
	var notes := PatchNotesScreen.new()
	add_child(notes)
	var entries := []
	for group in ["New", "Items", "Systems"]:
		entries.append({"group": group, "title": group})
	for d in ChampionSelect.find_champions().slice(0, 20):
		entries.append({"group": "Voyagers", "heading": d.display_name, "title": d.display_name})
	notes._show_hero({"entries": entries, "date": "2026-12-27", "section": "main", "sections": notes._day_sections(entries, false)})
	var lobby := _draft_fixture()
	lobby.net.draft_state.active.append([1, 2, 0])
	lobby._draw_teams(true)
	var collection := CollectionScreen.new()
	add_child(collection)
	collection.show_tab(CollectionScreen.VOYAGERS)
	var browser := collection.page(CollectionScreen.VOYAGERS) as ChampionBrowser
	browser.select(browser.champions().find(load("res://data/epoch.tres")))
	browser.show_page()
	browser.show_splash(true)
	var seat_card := LoadingCards.Seat.new()
	add_child(seat_card)
	for resolution in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3440, 1440)]:
		for percent in [90, 100, 150, 200]:
			print("Checking ", resolution, " at ", percent, "%")
			get_window().size = resolution
			get_window().content_scale_factor = percent / 100.0
			for frame in 5:
				await get_tree().process_frame
			var hero := notes._splash.get_parent() as Control
			var faces := notes._hero_faces
			var more := faces.get_child(-1) as Label
			_check(more != null and more.text == "+%d" % (20 - notes._face_cap(20))
					and notes._hero_kicker.global_position.y >= hero.global_position.y
					and faces.get_global_rect().end.x <= hero.get_global_rect().end.x
					and notes._hero_sub.get_global_rect().end.x <= hero.get_global_rect().end.x,
					"E89 banner summary and face count fit")
			var seats := lobby._stage.teams
			_check(seats[0].cards[0].tag == "Picking" and seats[0].cards[0].title.text == "Comet" and seats[1].cards[2].tag == "Banning"
					and lobby._voyagers.by_path[_path("cordon")].gone == "Taken",
					"E90 draft states show on the cards, and taken Voyagers say so")
			var view := lobby._stage.get_global_rect().grow(1.0)
			_check(seats.all(func(row: VoyagerTeamRow) -> bool: return not row.visible or view.encloses(row.get_global_rect())) and view.encloses(lobby._stage.bar_panel.get_global_rect())
					and view.encloses(lobby._stage.panel.get_global_rect()), "Voyager select fits the window")
			var front := menu._main_box
			var window := get_viewport().get_visible_rect()
			var parts: Array = [menu._version, front._news, front._plate, front._season, menu._bar.buttons[MenuTopBar.QUIT], menu._title]
			front._season.show()
			var clear := parts.all(func(c: Control) -> bool: return window.encloses(c.get_global_rect()))
			for i in parts.size():
				for j in i:
					clear = clear and not parts[i].get_global_rect().intersects(parts[j].get_global_rect())
			_check(clear, "E91 the front's panels, the version and the bar fit and never overlap")
			var shade := browser._splash.get_node_or_null("StatsShade") as TextureRect
			_check(shade != null and shade.global_position.x + shade.size.x * shade.texture.fill_from.x
					>= browser._stats.get_global_rect().end.x - 0.1,
					"E92 splash stays dark through the last stat")
			seat_card.unit_scale = get_viewport().get_visible_rect().size.y / 1080.0
			var px := maxi(9, roundi(11 * seat_card.unit_scale))
			var width := seat_card.get_theme_default_font().get_string_size("Marksman", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			_check(seat_card._chip_text_width("Marksman") == width,
					"E93 tag and spell widths use the drawn font size")
	lobby.net.free()
	print("UI scale failures: ", _failures)
	get_tree().quit(int(_failures > 0))
