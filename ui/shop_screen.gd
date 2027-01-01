class_name ShopScreen
extends AccountSideScreen
## The main menu's Shop for cosmetics: this week's picks, every skin on its
## model, and titles, banners, ward looks and map looks. Basic skins are bought
## with Credits, which are only earned by playing. Higher tiers cost money where
## they are sold, paid on PayPal's page in the browser. The in-match item shop
## is ui/shop_panel.gd, another thing.

signal collection_pressed

const TABS := [["Featured", "This week's skins", ""], ["Skins", "Every skin, on its model", ""],
	["Styles", "Titles, banners, ward looks and map looks", ""]]
const FEATURED := 0
const SKINS := 1
const STYLES := 2


func _screen_title() -> String:
	return "Shop"


func _tab_list() -> Array:
	return TABS


func _make_page(index: int) -> Control:
	match index:
		FEATURED:
			var front := ShopFeaturedPage.new()
			front.stage = stage()
			front.offer_picked.connect(open_offer)
			return front
		SKINS:
			return ShopBrowsePage.skins()
	return ShopBrowsePage.styles()


## Opens a skin in the Skins tab, and asks about buying it when `buy`.
func open_offer(offer: ShopOffer, buy := false) -> void:
	show_tab(SKINS)
	var all: ShopBrowsePage = page(SKINS)
	all.open_offer(offer.id)
	if buy:
		all.ask_to_buy()


func _fill_foot() -> void:
	var collection := _button("Collection", func() -> void: collection_pressed.emit())
	collection.name = "CollectionButton"
	collection.tooltip_text = "Everything you have, and your Voyagers"
	_side.add_child(collection)
