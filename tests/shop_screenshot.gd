extends Node
## Pictures of the Shop from a made-up account, no service needed. Needs a
## display, not --headless:
##   godot --path . --resolution 1600x900 res://tests/shop_screenshot.tscn -- /tmp/shots
## The last ones show a made-up skin of the top tier, which isn't in the game.

const Account := preload("res://tests/voyager_unlock_screenshot.gd")

var _dir := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _shot(file: String, frames := 6) -> void:
	for f in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var sz := get_viewport().get_visible_rect().size
	get_viewport().get_texture().get_image().save_png(_dir.path_join("%s_%dx%d.png" % [file, sz.x, sz.y]))


func _run() -> void:
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	Account.sign_in({"credits": 700.0})
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	await _shot("menu", 30)
	menu.open_shop()
	var shop := menu._shop
	await _shot("shop_featured", 20)
	shop.show_tab(ShopScreen.SKINS)
	var skins: ShopBrowsePage = shop.page(ShopScreen.SKINS)
	skins.open_offer("epoch_five_to_midnight")
	await _shot("shop_skins", 50)
	skins.ask_to_buy()
	await _shot("shop_buy")
	skins._prompt.show_bought()
	await _shot("shop_bought")
	skins._prompt.hide()
	Account.sign_in()
	shop.refresh()
	await _shot("shop_short")
	shop.show_tab(ShopScreen.STYLES)
	var styles: ShopBrowsePage = shop.page(ShopScreen.STYLES)
	await _shot("shop_styles_titles", 20)
	for id in ["comet_run", "lighthouse", "deep_nebula"]:
		styles.open_offer(id)
		await _shot("shop_styles_" + id, 20)
	for pick in [["banner", "corona_sun_king"], ["ward", "regolith_dragonworks"], ["title", "zerus_plague_doctor"]]:
		styles.open_offer(pick[1], pick[0])
		await _shot("shop_styles_skin_" + pick[0], 20)
	shop.queue_free()
	menu._shop = null
	VoyagerSkins.catalog()["epoch_five_to_midnight"].tier = 4
	VoyagerSkins.catalog()["rivet_first_light"].tier = 2
	menu.open_shop(ShopScreen.SKINS)
	(menu._shop.page(ShopScreen.SKINS) as ShopBrowsePage).open_offer("epoch_five_to_midnight")
	await _shot("shop_tier", 50)
	AccountProgress.state.store = {"cents": {"2": 1000.0, "4": 5000.0}, "test": true, "credits_per_dollar": 100.0, "return_days": 14.0}
	menu._shop.refresh()
	var sold: ShopBrowsePage = menu._shop.page(ShopScreen.SKINS)
	await _shot("shop_money")
	sold.ask_to_buy()
	await _shot("shop_money_ask")
	sold._prompt.show_waiting("")
	await _shot("shop_money_waiting")
	sold._prompt.hide()
	AccountProgress.state.skins.owned.append("epoch_five_to_midnight")
	AccountProgress.state.skins.returns = {"epoch_five_to_midnight": {"credits": 5000.0, "until": Time.get_unix_time_from_system() + 14 * 86400}}
	sold._show_state()
	await _shot("shop_return")
	sold._preview._return.pressed.emit()
	await _shot("shop_return_ask")
	get_tree().quit()
