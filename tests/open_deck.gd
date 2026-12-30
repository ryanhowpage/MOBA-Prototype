extends RefCounted
## For tests that stand Voyagers at fixed spots on The Spire to check their
## kits: takes away what the map would put in the way there (walls, cover
## blocks and team doors), so only the kit decides who ends up where.
##   const OpenDeck := preload("res://tests/open_deck.gd")
##   OpenDeck.clear() # once the match has loaded


static func clear() -> void:
	Game.walls = null
	Game.team_walls = []
	Game.team_doors = []
