class_name CollectionScreen
extends AccountSideScreen
## The main menu's Collection: one screen with a tab for the player's Voyagers
## (ChampionBrowser), Skins, Styles, Items And Builds and the Draft Tool, and
## their Voyager Keys, Credits, Profile and Back. Closing hides the screen, so
## the filters and the Voyager you picked stay, but frees the two pages that
## edit saved builds and plans: they load them again next time.

signal profile_pressed
signal history_pressed

const TABS := ["Voyagers", "Skins", "Styles", "Items And Builds", "Draft Tool"]
## Tooltip and new_content.json feature of each tab.
const TIPS := [["Every Voyager, which ones are yours, and their abilities, talents and bonds", ""], ["Every skin and how to get it", ""],
	["Titles, banners, ward looks and map looks", ""], ["Every item, and your own builds", "items_and_builds"],
	["Plan picks and bans, make tier lists and practice drafts", "draft_tool"]]
const VOYAGERS := 0
const SKINS := 1
const STYLES := 2
const ITEMS := 3
const DRAFT := 4

var _keys: Label


func _screen_title() -> String:
	return "Collection"


func _tab_list() -> Array:
	return range(TABS.size()).map(func(i: int) -> Array: return [TABS[i]] + TIPS[i])


func close() -> void:
	for index in [ITEMS, DRAFT]:
		if _pages.has(index):
			_pages[index].queue_free()
			_pages.erase(index)
	if _voyagers() != null:
		_voyagers().show_wall()
	super()


func _make_page(index: int) -> Control:
	match index:
		VOYAGERS:
			return ChampionBrowser.new()
		SKINS:
			var skins := SkinsPage.new()
			skins.look_picked.connect(_on_look_picked)
			return skins
		STYLES:
			return StylesPage.new()
		ITEMS:
			return ItemsScreen.new()
	return DraftTool.new()


func _add_page(index: int) -> Control:
	var made := super(index)
	if made is ChampionBrowser:
		made.backdrop.reparent(_behind, false)
	return made


func _on_look_picked(d: ChampionData, skin: String) -> void:
	show_tab(VOYAGERS)
	_voyagers().open_skin(d, skin)


## One step back: from a Voyager's page to the cards, else to the main menu.
func _on_back() -> void:
	if tab == VOYAGERS and _voyagers().on_page():
		_voyagers().show_wall()
	else:
		close()


## Pressing the open Voyagers tab goes back to the cards.
func _on_tab(index: int) -> void:
	if index == VOYAGERS and tab == VOYAGERS:
		_voyagers().show_wall()
	show_tab(index)


func _voyagers() -> ChampionBrowser:
	return _pages.get(VOYAGERS)


func _fill_wallet() -> void:
	_keys = _purse(DarkRelay.GOLD, "Every account level gives one Voyager Key. A Key opens one Voyager for good.")


func _fill_foot() -> void:
	var history := _button("Match History", func() -> void: history_pressed.emit())
	history.name = "MatchHistoryButton"
	history.tooltip_text = NewContent.tag_feature(MatchHistoryScreen.TIP, "match_history")
	_side.add_child(history)
	var profile := _button("Profile", func() -> void: profile_pressed.emit())
	profile.name = "ProfileButton"
	profile.tooltip_text = "Your account level, badges, missions and season"
	_side.add_child(profile)


func _show_state() -> void:
	_keys.text = ProfileChip.keys_text(int(AccountProgress.current().get("keys", 0)))
	super()
