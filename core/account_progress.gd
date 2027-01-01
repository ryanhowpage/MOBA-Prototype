class_name AccountProgress
extends RefCounted
## The signed-in player's account level, Voyager Keys, unlocked Voyagers and
## badges, as the account service last sent them (tools/accounts/
## progression.go). Read-only here: the service decides everything, and every
## call answers with the whole new state.
##
## `state` is {} until the first answer. Keys used by the screens: level,
## into, need, keys, credits, unlocks (false while every Voyager is open on
## this channel), open {starters, rotation, rotation_ends, new}, locked (what
## a new player needs a Key for), owned, everything, badges, badge {id, note}, as_new, last (the newest match that
## paid XP), mastery {xp, ranks, skin_rank, rewards}, missions {daily,
## weekly, swaps, ...}, skins {all, season_only, owned, worn, credits, returns}, styles
## {title, banner, ward, map: {all, owned, worn}}, season {name, ends, tiers,
## tier_xp, xp, tier, rewards, bonus, mission_xp, chapters} or null, store
## {cents, test, credits_per_dollar, return_days} or null while nothing is sold
## for money.

## Seconds between looks for a finished match's XP. The match server's report
## can take a moment, and it tries again when the service doesn't answer.
const RESULT_WAITS := [1.0, 2.0, 4.0, 8.0, 15.0, 30.0]
const REPLY_LIMIT := 65536
## The only pages a purchase may open in the browser.
const PAY_PAGES := ["https://www.paypal.com/", "https://www.sandbox.paypal.com/"]

static var state := {}
## Whose state it is, so another account never sees it.
static var _owner := ""
## Calls are numbered so a slow, older answer never replaces a newer one
## (a refresh that was on its way while a Key was spent).
static var _sent := 0
static var _shown := 0


## The last answer for the account that is signed in now, or {}.
static func current() -> Dictionary:
	return state if AccountSession.signed_in() and _owner == AccountSession.account_id() else {}


static func refresh(parent: Node) -> bool:
	return (await _call(parent, HTTPClient.METHOD_GET, "progress")) == ""


## Spends one Voyager Key on `id` ("vesper"). Returns "" or why it failed.
## The answer can get lost after the Key was spent, so a failure asks again
## what the player owns.
static func unlock(parent: Node, id: String) -> String:
	var why := await _call(parent, HTTPClient.METHOD_POST, "unlock", {"voyager": id})
	if why != "" and is_instance_valid(parent) and parent.is_inside_tree() and await refresh(parent) and id in current().owned:
		return ""
	return why


## Wears a badge the account has, or "none".
static func wear(parent: Node, badge: String) -> String:
	return await _call(parent, HTTPClient.METHOD_POST, "badge", {"badge": badge})


## Puts a skin the account has on its Voyager ("" for the default look).
static func wear_skin(parent: Node, voyager: String, skin: String) -> String:
	return await _call(parent, HTTPClient.METHOD_POST, "skin", {"voyager": voyager, "skin": skin})


## Opens a basic skin with Credits.
static func buy_skin(parent: Node, skin: String) -> String:
	return await _call(parent, HTTPClient.METHOD_POST, "buy-skin", {"skin": skin})


## Gives a skin that was bought for money back for Credits.
static func return_skin(parent: Node, skin: String) -> String:
	return await _call(parent, HTTPClient.METHOD_POST, "return-skin", {"skin": skin})


## How many Credits returning this skin pays right now, 0 when it can't be returned.
static func return_credits(s: Dictionary, skin: String) -> int:
	var skins = s.get("skins")
	var back = skins.get("returns") if skins is Dictionary else null
	return int(back[skin].credits) if back is Dictionary and back.has(skin) and back[skin].until > Time.get_unix_time_from_system() else 0


## What a skin of this tier costs in US cents, 0 while it isn't sold for money.
static func cents(s: Dictionary, tier: int) -> int:
	var store = s.get("store")
	return int(store.cents.get(str(tier), 0)) if store is Dictionary else 0


## True when payments are PayPal's test ones and no money moves (DEV).
static func test_store(s: Dictionary) -> bool:
	var store = s.get("store")
	return store is Dictionary and store.get("test") == true


## Asks for a PayPal order for a skin, once the player agreed to the terms in
## ShopBuyPrompt. Returns {"why", "id", "url"}: why it
## failed or "", and the page to pay on.
static func start_purchase(parent: Node, skin: String) -> Dictionary:
	if not AccountSession.signed_in():
		return {"why": "Sign in with Discord in the launcher first."}
	var reply := await AccountSession.request(parent, HTTPClient.METHOD_POST, "/v1/me/purchase?channel=" + BuildChannel.id(), JSON.stringify({"skin": skin, "agree": true}))
	var data = reply.data
	if reply.code == 200 and data is Dictionary and data.get("id") is String and data.get("url") is String and PAY_PAGES.any(func(page: String) -> bool: return data.url.begins_with(page)):
		return {"why": "", "id": data.id, "url": data.url}
	return {"why": data.message if data is Dictionary and data.get("message") is String else "The account service didn't answer. Try again in a moment."}


## Where a purchase stands: "open", "declined", "pending", "paid", "closed",
## "returned" or "refunded" (tools/accounts/purchases.go), or "" when nothing answered.
static func purchase_state(parent: Node, id: String) -> String:
	var reply := await AccountSession.request(parent, HTTPClient.METHOD_GET, "/v1/me/purchase?channel=%s&id=%s" % [BuildChannel.id(), id.uri_encode()])
	return str(reply.data.get("state", "")) if reply.code == 200 and reply.data is Dictionary else ""


## Trades an unfinished daily mission for another one.
static func swap_mission(parent: Node, mission: String) -> String:
	return await _call(parent, HTTPClient.METHOD_POST, "swap-mission", {"mission": mission})


## Wears a title, banner, ward look or map look the account has ("" for none).
static func wear_style(parent: Node, kind: String, id: String) -> String:
	return await _call(parent, HTTPClient.METHOD_POST, "style", {"kind": kind, "id": id})


## DEV only: see the game the way a new player does. `reset` starts this
## account's DEV progress over.
static func test_as_new(parent: Node, on: bool, reset := false) -> String:
	return await _call(parent, HTTPClient.METHOD_POST, "test-as-new", {"on": on, "reset": reset})


static func _call(parent: Node, method: HTTPClient.Method, path: String, body := {}) -> String:
	if not AccountSession.signed_in():
		return "Sign in with Discord in the launcher first."
	var me := AccountSession.account_id()
	_sent += 1
	var number := _sent
	var reply := await AccountSession.request(parent, method, "/v1/me/%s?channel=%s" % [path, BuildChannel.id()], "" if body.is_empty() else JSON.stringify(body), REPLY_LIMIT)
	if reply.code == 200 and _valid(reply.data):
		if number > _shown or me != _owner:
			_shown = number
			state = reply.data
			_owner = me
		return ""
	if reply.data is Dictionary and reply.data.get("message") is String:
		return reply.data.message
	return "The account service didn't answer. Try again in a moment."


static func _valid(data) -> bool:
	if not data is Dictionary or not data.get("owned") is Array or not data.get("locked") is Array or not data.get("open") is Dictionary or not data.get("badges") is Array or not data.get("badge") is Dictionary:
		return false
	return ["level", "into", "need", "keys", "credits"].all(func(key: String) -> bool: return data.get(key) is float or data.get(key) is int)


## The newest match that paid XP, or {}.
static func last_match() -> Dictionary:
	var last = current().get("last")
	return last if last is Dictionary else {}


## Waits for the match that just ended to pay XP. Returns it, or {} when it
## paid none.
static func after_match(parent: Node, match_id: String) -> Dictionary:
	# Reports can arrive out of order. Only the lobby's report ID identifies this match.
	if match_id.is_empty():
		return {}
	var last := last_match()
	if last.get("match_id") == match_id:
		return last
	for wait: float in RESULT_WAITS:
		if not is_instance_valid(parent) or not parent.is_inside_tree():
			return {}
		await parent.get_tree().create_timer(wait, true, false, true).timeout
		if not is_instance_valid(parent) or not parent.is_inside_tree():
			return {}
		await refresh(parent)
		last = last_match()
		if last.get("match_id") == match_id:
			return last
	return {}


## "vesper" for data/vesper.tres.
static func voyager_id(d: ChampionData) -> String:
	return d.resource_path.get_file().get_basename()


## The skin ids of a Voyager that both the service and this build know. Signed
## out, nobody says which paid skins are out, so those stay hidden.
static func skins_of(s: Dictionary, id: String) -> Array:
	var skins = s.get("skins")
	return Array(VoyagerSkins.of(id)).filter(func(skin: String) -> bool:
		return skin in skins.all if skins is Dictionary else int(VoyagerSkins.catalog().get(skin, {}).get("tier", 0)) == 0)


## The skin id the signed-in player wears on `d`, or "" for the default look.
static func worn_skin(d: ChampionData) -> String:
	var skins = current().get("skins")
	return str(skins.worn.get(voyager_id(d), "")) if skins is Dictionary and d != null else ""


## The id of the title, banner, ward look or map look the player wears, or "".
static func worn_style(kind: String) -> String:
	var styles = current().get("styles")
	return str(styles.get(kind, {}).get("worn", "")) if styles is Dictionary else ""


## Why the player can pick this Voyager: "owned", "new" (open to everyone in
## its first weeks), "rotation" (free this week) or "locked". A Voyager the
## service doesn't know yet is open.
static func access(id: String) -> String:
	return access_in(current(), id)


static func access_in(s: Dictionary, id: String) -> String:
	if s.is_empty() or not s.get("unlocks", false) or s.get("everything", false) or id in s.owned:
		return "owned"
	for list in ["new", "rotation"]:
		if id in s.open.get(list, []):
			return list
	return "locked" if id in s.locked else "owned"
