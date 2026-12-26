extends RefCounted
## Makes a Voyager's model, or a pet's, by id for the mesh tools and tests. A
## pet (PetData.model_id) has no data file of its own: it borrows its owner's
## color and abilities, as Pet._build_visual does in a match. A higher tier
## skin goes by "skins/<skin id>", with "_2" or "_3" behind it for its later
## forms: the same name as its mesh.

const PETS := {"pickler": "goobler"}


static func data(id: String) -> ChampionData:
	if id.begins_with("skins/"):
		id = VoyagerSkins.every()[skin_of(id)]["voyager"]
	return load("res://data/%s.tres" % PETS.get(id, id))


## "skins/corona_sun_king_2" is a form of skin "corona_sun_king".
static func skin_of(id: String) -> String:
	var skin := id.trim_prefix("skins/")
	return skin.trim_suffix("_2").trim_suffix("_3")


static func create(id: String, team_col: Color) -> ChampionModel:
	if id.begins_with("skins/"):
		VoyagerSkins.show_unfinished()
		return ChampionModel.create(data(id), team_col, skin_of(id))
	if not PETS.has(id):
		return ChampionModel.create(data(id), team_col)
	var m: ChampionModel = load(ChampionModel.MODEL_DIR + id + ".gd").new()
	m.voyager_id = id
	m.setup(data(id).color_tint, team_col)
	return m
