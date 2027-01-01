class_name ShopOffer
extends RefCounted
## One cosmetic in the Shop: a Voyager skin (VoyagerSkins) or a title, banner,
## ward look or map look (Cosmetics), what the player can do with it, and which
## skins the front page shows this week. Read-only: buying and wearing go
## through AccountProgress, and the account service decides.

## Skin tiers 1 to 4 (data/voyager_skins.json, "tier"). They are sold for money
## where the account service has prices for them (AccountProgress.cents), and
## show "Coming Later" everywhere else.
const TIER_NAMES := ["Basic", "Dock", "Orbit", "Deep Space", "Flagship"]
const TIER_COLORS := [DarkRelay.TEXT_2, DarkRelay.CRIT_SPELL, DarkRelay.ENERGY_TEXT, DarkRelay.GOLD, DarkRelay.KINETIC_TEXT]
## What a skin of each tier adds to a Voyager, one line each.
const TIER_ADDS := [[],
	["New colors and surface pattern", "One new piece of gear", "Its own loading art and portrait"],
	["A new outfit and headgear", "A reshaped weapon or tool", "Ability effects in the skin's colors", "Its own recall and departure"],
	["A new model and identity", "New ability effects and sounds", "Its own idle, walk, recall and death", "A matching banner and title"],
	["Everything in Deep Space", "Changes form as the ultimate ranks up", "A screen effect on your Voyager kills", "A matching banner, title, ward and recall"]]
const FEATURED := 5
## The Styles tab's order: pictures first.
const STYLE_KINDS := ["banner", "ward", "map", "title"]
## Any fixed number: it only sets the order the weekly picks come in.
const FEATURED_ORDER := 20261228
const WEEK := 7 * 86400
## Weeks turn over on Monday at 9:00 UTC, like the free Voyagers and weekly
## missions (tools/accounts/progression.go, weekEnds).
const WEEK_START := 4 * 86400 + 9 * 3600

## "skin", or one of Cosmetics.KINDS.
var kind := ""
var id := ""
## Whose skin it is; null for the other kinds.
var voyager: ChampionData


static func skin(d: ChampionData, skin_id: String) -> ShopOffer:
	var o := ShopOffer.new()
	o.kind = "skin"
	o.id = skin_id
	o.voyager = d
	return o


static func style(style_kind: String, style_id: String) -> ShopOffer:
	var o := ShopOffer.new()
	o.kind = style_kind
	o.id = style_id
	return o


## Every skin of every Voyager this build has.
static func all_skins() -> Array[ShopOffer]:
	var out: Array[ShopOffer] = []
	for d: ChampionData in ChampionSelect.find_champions():
		for skin_id in VoyagerSkins.of(AccountProgress.voyager_id(d)):
			out.append(skin(d, skin_id))
	return out


static func all_styles() -> Array[ShopOffer]:
	var out: Array[ShopOffer] = []
	for style_kind: String in STYLE_KINDS:
		for style_id: String in Cosmetics.catalog().get(style_kind, {}):
			out.append(style(style_kind, style_id))
	return out


func title() -> String:
	return Cosmetics.item_name(kind, id)


## Under the title: whose skin it is, or what kind of thing.
func owner_text() -> String:
	return voyager.display_name if voyager != null else Cosmetics.KIND_NAMES[kind]


func owner_color() -> Color:
	return voyager.color_tint.lerp(DarkRelay.SIGNAL, 0.35) if voyager != null else DarkRelay.TEXT_2


## The skin's line, or what a style does.
func line() -> String:
	return VoyagerSkins.line(id) if kind == "skin" else StylesPage.ABOUT[kind]


func tier() -> int:
	return clampi(int(VoyagerSkins.catalog().get(id, {}).get("tier", 0)), 0, TIER_NAMES.size() - 1) if kind == "skin" else 0


## False for something this build has and the account service doesn't offer,
## such as a skin that isn't released yet. Signed out, nobody says which paid
## skins are out, so they and what comes with them stay hidden.
func offered(state: Dictionary) -> bool:
	var known = state.get("skins") if kind == "skin" else state.get("styles", {}).get(kind)
	if known is Dictionary:
		return id in known.all
	return tier() == 0 if kind == "skin" else not Cosmetics.with_skin(kind, id)


## {"kind", "text" for the card, "price" in Credits}. Kinds: "worn", "owned",
## "buy", "cash" (money, "text" is the price), "season" (a reward), "later" (a tier that isn't for sale yet), "none"
## (not signed in), "with_skin" (comes with a skin) or "locked" (no way to get it right now).
func status(state: Dictionary) -> Dictionary:
	if kind == "skin":
		var now := SkinCard.status(state, voyager, id)
		if now.kind == "buy":
			return {"kind": "buy", "text": "%d Credits" % state.skins.credits, "price": int(state.skins.credits)}
		return now.merged({"price": 0})
	var mine = state.get("styles", {}).get(kind)
	if not mine is Dictionary:
		return {"kind": "none", "text": "", "price": 0}
	if mine.worn == id:
		return {"kind": "worn", "text": "Wearing", "price": 0}
	if id in mine.owned:
		return {"kind": "owned", "text": "Owned", "price": 0}
	if Cosmetics.with_skin(kind, id):
		return {"kind": "with_skin", "text": "With A Skin", "price": 0}
	var source := StylesPage.source_text(StylesPage.season_sources(state).get("%s/%s" % [kind, id], 0))
	return {"kind": "season" if source != "" else "locked", "text": source if source != "" else "Not Available Now", "price": 0}


## --- This week's picks -------------------------------------------------

static func week(now: float) -> int:
	return floori((now - WEEK_START) / WEEK)


static func week_ends(now: float) -> float:
	return float((week(now) + 1) * WEEK + WEEK_START)


## The skins on the front page in week `at`, the same for every player: the
## basic skins in one fixed shuffled order, FEATURED further each week, so each
## one gets its turn. Season rewards never show.
static func featured(at: int, state: Dictionary) -> Array[ShopOffer]:
	var pool := all_skins().filter(func(o: ShopOffer) -> bool: return o.tier() == 0)
	var rng := RandomNumberGenerator.new()
	rng.seed = FEATURED_ORDER
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var held = pool[i]
		pool[i] = pool[j]
		pool[j] = held
	var out: Array[ShopOffer] = []
	for i in pool.size():
		var o: ShopOffer = pool[posmod(at * FEATURED + i, pool.size())]
		if o.offered(state) and not is_season_skin(o.id, state):
			out.append(o)
			if out.size() == FEATURED:
				break
	return out


## Signed out, the service hasn't said which skins are season rewards, so the
## front page goes by the name of the season's set.
static func is_season_skin(skin_id: String, state: Dictionary) -> bool:
	var skins = state.get("skins")
	return skin_id in skins.get("season_only", []) if skins is Dictionary else skin_id.ends_with("_first_light")
