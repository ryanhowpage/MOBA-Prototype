extends Node
## The cosmetics Shop with a made-up account: weekly picks, filters, prices,
## the purchase window and what every kind of owned or unowned thing offers.
## Run: godot --headless --path . res://tests/shop_smoke.tscn

const Account := preload("res://tests/voyager_unlock_screenshot.gd")
const SKIN := "epoch_five_to_midnight"

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	_failures += int(not ok)


func _settle(frames := 4) -> void:
	for i in frames:
		await get_tree().process_frame


func _shown(p: ShopBrowsePage) -> Array:
	return p._cards.filter(func(c: ShopCard) -> bool: return c.visible)


func _action(p: ShopBrowsePage) -> Button:
	return p._preview._action


func _press_esc(shop: ShopScreen) -> void:
	var esc := InputEventAction.new()
	esc.action = "main_menu"
	esc.pressed = true
	shop.get_viewport().push_input(esc)


func _fits(c: Control) -> bool:
	return c.is_visible_in_tree() and get_viewport().get_visible_rect().grow(1).encloses(c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size))


func _run() -> void:
	OS.set_environment("RELAY_ACCOUNTS_URL", "http://127.0.0.1:1")
	Account.sign_in({"credits": 700.0})
	_check_picks()
	var menu: MainMenu = load("res://menu.tscn").instantiate()
	add_child(menu)
	await _settle()
	menu._shop_button.pressed.emit()
	await _settle()
	var shop := menu._shop
	_check(shop != null and shop.visible and not menu._art.visible, "Shop opens over the menu")
	_check(shop._credits.text == "700 Credits", "the Shop shows your Credits")
	var front: ShopFeaturedPage = shop.page(ShopScreen.FEATURED)
	_check(front._cards.size() == ShopOffer.FEATURED and front._cards[0]._on and shop.stage().is_visible_in_tree() and shop.stage().skin() == front._picks[0].id, "the front page has this week's picks, the first one in its place")
	front._cards[1].picked.emit()
	_check(front._title.text == front._picks[1].title() and shop.stage().skin() == front._picks[1].id, "another pick takes the stage")
	front.pick(0)
	(front.find_child("SeeHero", true, false) as Button).pressed.emit()
	await _settle()
	var skins: ShopBrowsePage = shop.page(ShopScreen.SKINS)
	_check(shop.tab == ShopScreen.SKINS and skins._picked.offer.id == front._picks[0].id, "a pick opens in the Skins tab")
	_check(not shop.stage().visible, "the stage is only behind the front page")
	await _check_sizes(shop)
	await _check_skins(shop, skins)
	await _check_buying(shop, skins)
	await _check_styles(shop)
	await _check_tiers(menu)
	_check_signed_out(menu)
	menu._shop.close()
	_check(menu._menu_center.visible and menu._art.visible, "closing the Shop shows the menu again")
	menu.open_shop()
	(menu._shop.find_child("CollectionButton", true, false) as Button).pressed.emit()
	await _settle()
	_check(menu._collection.visible and not menu._shop.visible and not menu._art.visible, "Collection opens from the Shop")
	menu.open_shop()
	_check(menu._shop.visible and not menu._collection.visible, "opening the Shop closes the Collection")
	# What accepting a friend's draft invite does (Social.join_draft).
	menu.open_collection(CollectionScreen.DRAFT)
	await _settle()
	_check(menu._collection.visible and not menu._shop.visible and not menu._art.visible and not menu._menu_center.visible, "a draft invite replaces the open Shop")
	_press_esc(menu._shop)
	await _settle()
	_check(not menu._collection.visible and not menu._shop.visible and menu._menu_center.visible, "Esc then goes back to the menu")
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(int(_failures > 0))


func _check_picks() -> void:
	var state := AccountProgress.current()
	var seen := {}
	var ok := true
	var pool := ShopOffer.all_skins().filter(func(o: ShopOffer) -> bool: return o.tier() == 0 and not ShopOffer.is_season_skin(o.id, state)).size()
	for week in range(2900, 2900 + ceili(ShopOffer.all_skins().size() / float(ShopOffer.FEATURED))):
		var picks := ShopOffer.featured(week, state)
		ok = ok and picks.size() == ShopOffer.FEATURED and picks.all(func(o: ShopOffer) -> bool: return o.status(state).kind != "season")
		ok = ok and str(picks.map(func(o: ShopOffer) -> String: return o.id)) == str(ShopOffer.featured(week, {}).map(func(o: ShopOffer) -> String: return o.id))
		for o in picks:
			seen[o.id] = true
	_check(ok, "each week has %d picks, no season rewards, the same signed out" % ShopOffer.FEATURED)
	_check(seen.size() == pool, "every basic skin gets its week (%d of %d)" % [seen.size(), pool])
	# Monday 28 December 2026, 9:00 UTC.
	var monday := 1798448400.0
	_check(ShopOffer.week(monday) == ShopOffer.week(monday - 1) + 1 and ShopOffer.week_ends(monday - 1) == monday, "weeks turn over on Monday at 9:00 UTC")


func _check_sizes(shop: ShopScreen) -> void:
	for view in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(960, 540)]:
		get_window().size = view
		for tab in ShopScreen.TABS.size():
			shop.show_tab(tab)
			await _settle()
			var fits := (shop.under_bar() or _fits(shop.find_child("BackButton", true, false))) and _fits(shop._tab_buttons[2])
			if tab == ShopScreen.FEATURED:
				var front: ShopFeaturedPage = shop.page(tab)
				fits = fits and _fits(front._words) and _fits(front._act) and front._cards.all(_fits) and _fits(front.find_child("SeeHero", true, false))
			else:
				var p: ShopBrowsePage = shop.page(tab)
				fits = fits and _fits(p._preview) and _fits(_action(p)) and p._chip_buttons.all(_fits) and p._preview._stage.size.y > 100
			_check(fits, "%s fits %s" % [ShopScreen.TABS[tab][0], view])
	get_window().size = Vector2i(1280, 720)
	# Under the main menu's bar, which has the way back.
	shop.offset_top = 72.0
	shop.show_tab(ShopScreen.FEATURED)
	await _settle()
	var page: ShopFeaturedPage = shop.page(ShopScreen.FEATURED)
	_check(not shop.find_child("BackButton", true, false).visible and shop._wallet.visible and _fits(shop._wallet) and page._cards.all(_fits) and page._words.get_combined_minimum_size().y <= page._words.size.y + 1.0 and page.get_global_rect().position.y >= 72.0 and shop._margin.scale.x == 1.0, "Featured fits under the top bar")
	shop.show_tab(ShopScreen.SKINS)
	var browse: ShopBrowsePage = shop.page(ShopScreen.SKINS)
	var costly: String = VoyagerSkins.catalog().keys().filter(func(id: String) -> bool: return int(VoyagerSkins.catalog()[id].get("tier", 0)) == 2)[0]
	browse.open_offer(costly)
	await _settle()
	_check(_fits(_action(browse)) and browse._preview._stage.size.y >= 130.0, "a paid skin keeps a big picture under the top bar (%d)" % browse._preview._stage.size.y)
	shop.offset_top = 0.0
	shop.show_tab(ShopScreen.SKINS)


func _check_skins(shop: ShopScreen, p: ShopBrowsePage) -> void:
	_check(_shown(p).size() == VoyagerSkins.catalog().size(), "every skin is in the Shop")
	p.set_chip(1)
	_check(_shown(p).all(func(c: ShopCard) -> bool: return c._price.text == "500 Credits"), "For Sale shows only what Credits buy")
	p.set_chip(3)
	_check(not _shown(p).is_empty() and _shown(p).all(func(c: ShopCard) -> bool: return c._price.text.begins_with("Season Tier")), "season skins name their tier")
	p.set_chip(0)
	p._search.text = "epoch"
	p._refilter()
	_check(_shown(p).size() == VoyagerSkins.of("epoch").size(), "search finds a Voyager's skin")
	p._search.text = "zzz"
	p._refilter()
	_check(p._empty.visible, "an empty search says so")
	p.open_offer(VoyagerSkins.of("photon")[0])
	_check(_action(p).text == "Wearing" and _action(p).disabled, "the worn skin says so")
	p.open_offer("rime_first_light")
	_check(_action(p).text == "Wear" and not _action(p).disabled, "an owned skin can be worn")
	p.open_offer("corona_first_light")
	_check(_action(p).text.begins_with("Season Tier") and _action(p).disabled, "a season skin isn't for sale")
	p._preview._compare.button_pressed = true
	_check(p._preview._model._skin == "", "the switch shows the default look")
	await _settle()


func _check_buying(shop: ShopScreen, p: ShopBrowsePage) -> void:
	p.open_offer(SKIN)
	_check(p._preview._model._skin == SKIN and not p._preview._compare.button_pressed, "the next skin starts in its own look")
	_check(_action(p).text == "Buy For 500 Credits" and not _action(p).disabled, "a skin has its price")
	_action(p).pressed.emit()
	await _settle()
	_check(p._prompt.is_visible_in_tree() and int(AccountProgress.current().credits) == 700, "buying asks first")
	_check(p._prompt._sums.get_children().any(func(l: Label) -> bool: return l.text == "200 Credits"), "it shows what is left after")
	_press_esc(shop)
	await _settle()
	_check(not p._prompt.visible and shop.visible, "Esc closes the question, not the Shop")
	# Nothing answers here: the window stays and says why.
	_action(p).pressed.emit()
	await p._buy()
	_check(p._prompt.visible and p._prompt._error.visible and not p._prompt._yes.disabled and p._prompt._yes.text == "Buy", "a failed purchase says why and can be tried again")
	# The answer was lost, but the skin is there now.
	AccountProgress.state.skins.owned.append(SKIN)
	p._show_bought(p._prompt.offer)
	p._show_state()
	await _settle()
	var show: UnlockReveal = shop._reveal
	_check(not p._prompt.visible and show != null and show._stage.skin() == SKIN and not show._words.visible, "a bought skin makes its entrance")
	_press_esc(shop)
	await _settle()
	_check(shop._reveal == show and show.is_done() and show._words.visible and show._wear.is_visible_in_tree(), "a key skips to the end, where it can be worn")
	_press_esc(shop)
	await _settle()
	_check(shop._reveal == null and shop.visible and p.is_visible_in_tree() and _action(p).text == "Wear", "Esc goes back to the Shop")
	Account.sign_in({"credits": 120.0})
	p._show_state()
	_check(_action(p).text == "Need 380 More Credits" and _action(p).disabled, "too few Credits: it says how many are missing")
	p.ask_to_buy()
	_check(not p._prompt.visible, "too few Credits: nothing to confirm")


func _check_styles(shop: ShopScreen) -> void:
	shop.show_tab(ShopScreen.STYLES)
	await _settle()
	var p: ShopBrowsePage = shop.page(ShopScreen.STYLES)
	for i in ShopOffer.STYLE_KINDS.size():
		p.set_chip(i + 1)
		var kind: String = ShopOffer.STYLE_KINDS[i]
		_check(_shown(p).size() == Cosmetics.catalog()[kind].size() and _shown(p).all(func(c: ShopCard) -> bool: return c.offer.kind == kind), "%s has its own filter" % kind)
	p.open_offer("night_shift")
	_check(_action(p).text == "Wearing", "the worn title says so")
	p.open_offer("rose_gold")
	_check(_action(p).text == "Wear", "an owned ward look can be worn")
	_check(p._cards.all(func(c: ShopCard) -> bool: return c._price.text != ""), "every style says how to get it")
	var brought: Array = Cosmetics.catalog().ward.keys().filter(func(id: String) -> bool: return Cosmetics.with_skin("ward", id))
	for id: String in brought:
		for kind: String in Cosmetics.WITH_SKIN:
			p.open_offer(id, kind)
			_check(p._preview.offer.kind == kind and _action(p).text == "Comes With A Skin" and _action(p).disabled and VoyagerSkins.skin_name(id) in p._preview._hint.text, "the %s of %s names its skin" % [kind, id])


## No such skin is in the game yet: two are lifted a tier for this check.
func _check_tiers(menu: MainMenu) -> void:
	VoyagerSkins.catalog()[SKIN].tier = 4
	var p := ShopBrowsePage.skins()
	add_child(p)
	p.open_offer(SKIN)
	_check(_action(p).text == "Coming Later" and _action(p).disabled, "a higher tier skin isn't for sale")
	_check(p._preview._extras.visible and p._chip_buttons[-1].text == "Flagship", "it shows its tier and what that adds")
	_check(range(2900, 2920).all(func(w: int) -> bool: return ShopOffer.featured(w, AccountProgress.current()).all(func(o: ShopOffer) -> bool: return o.id != SKIN)), "it isn't a weekly pick")
	await _check_money(p)
	VoyagerSkins.catalog()[SKIN].tier = 0
	p.queue_free()
	await _settle()


## The same skin where the account service has prices, up to PayPal's page.
func _check_money(p: ShopBrowsePage) -> void:
	AccountProgress.state.store = {"cents": {"4": 5000.0}, "test": true, "credits_per_dollar": 100.0, "return_days": 14.0}
	p._show_state()
	_check(_action(p).text == "Buy For $50.00" and not _action(p).disabled and "test shop" in p._preview._hint.text, "a higher tier skin has its price in dollars")
	p.set_chip(1)
	_check(p._picked.visible and p._picked._price.text == "$50.00", "For Sale shows it")
	_action(p).pressed.emit()
	await _settle()
	var ask := p._prompt
	_check(ask.cash and ask._yes.text == "Continue To PayPal" and "no real money" in ask._about.text and not ask.waiting_for(p._preview.offer), "it asks before opening PayPal")
	_check("14 days for 5000 Credits" in ask._about.text and "no money back" in ask._about.text and ask._yes.disabled, "it says the return rules and waits for the box")
	var window: Control = ask._head.get_parent().get_parent()
	_check(window.size.y < 660.0, "the window fits a 720 pixel tall screen (%d)" % window.size.y)
	ask._agree.button_pressed = true
	_check(not ask._yes.disabled, "the ticked box lets you pay")
	# Nothing answers here: no page opens and it can be tried again.
	await p._buy()
	_check(ask.visible and ask._error.visible and not ask._yes.disabled and ask._pay_page == "", "a failed order says why")
	# As if PayPal's page had opened.
	ask._pay_page = "https://www.sandbox.paypal.com/x"
	_check(not await p._pay_news(p._preview.offer, "open") and ask.waiting_for(p._preview.offer), "an unpaid order keeps waiting")
	_check(not await p._pay_news(p._preview.offer, "declined") and "didn't go through" in ask._error.text, "a declined payment says so")
	_check(not await p._pay_news(p._preview.offer, "pending") and "still checking" in ask._error.text, "a held payment says so")
	AccountProgress.state.skins.owned.append(SKIN)
	_check(await p._pay_news(p._preview.offer, "paid") and ask._yes.text == "Wear It Now" and not ask._about.visible, "a paid skin can be worn at once")
	ask.hide()
	_check(not p._preview._return.visible, "a skin that can't be returned has no return button")
	AccountProgress.state.skins.returns = {SKIN: {"credits": 5000.0, "until": Time.get_unix_time_from_system() + 86400.0}}
	p._show_state()
	_check(p._preview._return.visible and p._preview._return.text == "Return For 5000 Credits" and "until you wear it" in p._preview._hint.text, "a paid skin can go back for Credits")
	p._preview._return.pressed.emit()
	await _settle()
	_check(ask.visible and ask.returning and not ask._agree.visible and not ask._yes.disabled and "no money goes back" in ask._about.text, "it asks before returning")
	await p._buy()
	_check(ask.visible and ask._error.visible and not ask._yes.disabled, "a failed return says why")
	ask.hide()
	AccountProgress.state.skins.returns[SKIN].until = 1.0
	p._show_state()
	_check(not p._preview._return.visible, "too late to return it: the button is gone")
	AccountProgress.state.skins.returns = {}
	AccountProgress.state.skins.owned.erase(SKIN)
	AccountProgress.state.store = null
	p._show_state()
	_check(_action(p).text == "Coming Later", "without prices it isn't for sale")
	# What the Skin Releases admin page does.
	AccountProgress.state.store = {"cents": {"4": 5000.0}, "test": true, "credits_per_dollar": 100.0, "return_days": 14.0}
	AccountProgress.state.skins.later = [SKIN]
	p._show_state()
	_check(_action(p).text == "Coming Later" and _action(p).disabled, "a skin that isn't released yet has no price")
	var all: Array = AccountProgress.state.skins.all
	AccountProgress.state.skins.all = all.filter(func(id: String) -> bool: return id != SKIN)
	p.set_chip(0)
	_check(_shown(p).size() == VoyagerSkins.catalog().size() - 1 and not p._picked.visible, "a skin that is off isn't in the Shop")
	AccountProgress.state.skins.all = all
	AccountProgress.state.skins.later = []
	AccountProgress.state.store = null
	p._show_state()


func _check_signed_out(menu: MainMenu) -> void:
	OS.set_environment("RELAY_SESSION_TOKEN", "")
	AccountSession._loaded = false
	AccountSession._claims = {}
	menu._shop.refresh()
	menu._shop.show_tab(ShopScreen.SKINS)
	var p: ShopBrowsePage = menu._shop.page(ShopScreen.SKINS)
	_check(not menu._shop._wallet.visible and not _action(p).visible and p._preview._hint.text.begins_with("Sign in"), "signed out: browse only, and how to sign in")
	_check(not _shown(p).is_empty() and _shown(p).all(func(c: ShopCard) -> bool: return c.offer.tier() == 0), "signed out: paid skins stay hidden")
