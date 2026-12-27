extends RefCounted
## Made-up finished matches, shaped like the account service's answers, for the
## Match History tests: a 5v5, a Delta match, a Spire match and older ones.

const NAMES := ["Ryan", "Nova Kestrel", "tidelock", "Mags", "Orbit Dan", "quietstar", "Halvard", "Pixel Moth", "j_rocket", "Sundial"]
const VOYAGERS := ["photon", "vesper", "corona", "rivet", "glass", "rime", "cordon", "lumen", "comet", "bloom", "ion", "kite", "zerus", "keel", "breach", "coil", "summit", "salvor", "chorus"]


## {list, matches}: the list's entries and, by match id, each scoreboard.
static func make() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var builds := []
	for file in DirAccess.get_files_at("res://data/items"):
		var it = load("res://data/items/" + file) if file.ends_with(".tres") else null
		if it is ItemData and it.icon != null and it.tier == "completed":
			builds.append(it.id)
	var out := {"list": [], "matches": {}}
	var ages := [0.4, 1.3, 5.0, 26.0, 29.0, 51.0, 75.0, 98.0, 120.0, 147.0, 190.0, 220.0]
	for g in ages.size():
		var map: String = "delta" if g in [2, 6, 9] else ("spire" if g == 4 else "prime")
		var size := 5 if map == "prime" else 3
		var winner: int = [0, 1, 2, 0, 0, 1, 0, 0, 1, 0, 0, 1][g]
		var placement := [winner] + range(3).filter(func(t: int) -> bool: return t != winner) if map == "delta" else []
		var teams := []
		var rows := []
		for t in (3 if map == "delta" else 2):
			var players := []
			for i in size:
				var k := rows.size()
				var d: ChampionData = load("res://data/%s.tres" % VOYAGERS[(k * 7 + g * 3) % VOYAGERS.size()])
				var up := 1.25 if t == winner else 0.85
				var items := range(rng.randi_range(4, 6)).map(func(_n: int) -> String: return builds[rng.randi() % builds.size()])
				items.resize(7)
				items = items.map(func(id) -> String: return id if id is String else "")
				var bot := g == 7 and k >= 6
				var r := {"id": float(k), "team": float(t), "name": d.display_name, "player": "" if bot else NAMES[k], "bot": bot, "you": k == 0, "champion": d.resource_path, "class": d.champion_class,
					"level": float(rng.randi_range(14, 18)), "kills": float(int(rng.randf_range(1, 10) * up)), "deaths": float(int(rng.randf_range(2, 9) / up)), "assists": float(int(rng.randf_range(3, 14) * up)),
					"cs": float(rng.randi_range(40, 230)), "monsters": float(rng.randi_range(0, 60)), "gold_earned": floorf(rng.randf_range(9000, 15500) * up), "items": items,
					"damage_to_champions": [0.5, 0.4, 0.1].map(func(s: float) -> float: return roundf(s * rng.randf_range(9000, 40000) * up)), "damage_to_structures": roundf(rng.randf_range(300, 7000)),
					"damage_taken": [roundf(rng.randf_range(6000, 22000)), roundf(rng.randf_range(5000, 14000)), 800.0], "damage_mitigated": roundf(rng.randf_range(3000, 24000)),
					"healing": roundf(rng.randf_range(0, 9000)), "healing_allies": 0.0, "shielding": roundf(rng.randf_range(0, 5000)), "shielding_allies": 0.0, "cc_seconds": roundf(rng.randf_range(2, 60)),
					"towers": float(rng.randi_range(0, 4)), "objectives": float(rng.randi_range(0, 3)), "wards_placed": float(rng.randi_range(3, 16)), "wards_destroyed": float(rng.randi_range(0, 6)), "time_dead": roundf(rng.randf_range(40, 260))}
				players.append(r)
				rows.append(r)
			teams.append({"team": float(t), "place": float(placement.find(t) + 1), "players": players})
		MatchStats.score_rows(rows, winner)
		var id := "match-%d" % g
		var me: Dictionary = rows[0]
		var entry := {"match_id": id, "finished_at": Time.get_unix_time_from_system() - ages[g] * 3600.0, "map": map, "team_size": float(size), "duration_seconds": rng.randf_range(1300, 2300), "won": winner == 0,
			"voyager": me.name, "protocol": float(DedicatedServer.PROTOCOL_VERSION if g < 5 else 100), "place": teams[0].place, "replay": "replay_2026-12-22T10-00-0%d_%s-7778.rrep" % [g, map] if g < 9 else ""}
		for key in ["kills", "deaths", "assists", "champion", "level", "cs", "monsters", "items", "mvp", "ace"]:
			if me.has(key):
				entry[key] = me[key]
		out.list.append(entry)
		out.matches[id] = {"winner": float(winner), "teams": teams}
	return out
