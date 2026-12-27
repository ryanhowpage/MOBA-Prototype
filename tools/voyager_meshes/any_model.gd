extends RefCounted
## Makes a Voyager's model, or a pet's, by id for the mesh tools and tests. A
## pet (PetData.model_id) has no data file of its own: it borrows its owner's
## color and abilities, as Pet._build_visual does in a match.

const PETS := {"pickler": "goobler"}


static func data(id: String) -> ChampionData:
	return load("res://data/%s.tres" % PETS.get(id, id))


static func create(id: String, team_col: Color) -> ChampionModel:
	if not PETS.has(id):
		return ChampionModel.create(data(id), team_col)
	var m: ChampionModel = load(ChampionModel.MODEL_DIR + id + ".gd").new()
	m.voyager_id = id
	m.setup(data(id).color_tint, team_col)
	return m
