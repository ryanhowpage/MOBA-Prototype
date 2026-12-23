class_name MapLayout
extends Resource
## Where everything sits on the 5v5 three-lane map, and the numbers that come
## with it. Positions are given for the blue team (bottom-left base) on the
## ground plane as (x, z); the red team gets the same layout turned half a
## turn around the map's center, so the map is mirrored. Edit
## data/map/three_lane.tres to move things or retune them.

@export var display_name := "Three lanes"
## Half the side of the playable square, in meters.
@export var map_half := 58.0
## Size of the nebula floor and fog plane (bigger than the playable square).
@export var floor_size := 220.0

@export_group("Bases")
@export var fountain := Vector2(-54, 54)
@export var core := Vector2(-47, 47)
## Two core towers in front of the core.
@export var core_towers := PackedVector2Array([Vector2(-44, 41), Vector2(-41, 44)])

@export_group("Base wall")
## The round wall about each base (blue's center; the others are turned like
## the bases). Each lane's last tower stands in an opening of
## base_choke_width in it; openings that overlap merge into one wide gate.
## Zero radius: no wall. Built by map/base_walls.gd into Game.walls, so it
## blocks walking and sight like the jungle walls.
@export var base_wall_center := Vector2.ZERO
@export var base_wall_radius := 0.0
@export var base_choke_width := 12.0
## Relay Prime: how far the two base corners of the square are pulled out
## along the diagonal to make room for the bases (the map becomes a kite).
@export var base_corner_pull := 0.0

@export_group("Lanes")
## Lane names, in the same order as the lane paths.
@export var lane_names := PackedStringArray(["Top", "Middle", "Bottom"])
## Each lane's path from the blue end to the red end.
@export var lane_paths: Array[PackedVector2Array] = []
@export var lane_width := 9.0
## Per lane, how far from your own end of the lane each of your towers
## stands, in meters along the path, outermost first. Any number of towers
## works: each one is shielded until the one in front of it falls, and the
## lane's gate until the last one falls.
@export var lane_tower_distances: Array[PackedFloat32Array] = []
## How far from your own end each lane's gate stands.
@export var gate_distance := 5.0
## Per lane, how far from your own end its gate stands (the super-minion
## spawner, just inside the base wall's choke). Lanes not listed use
## gate_distance.
@export var lane_gate_distances := PackedFloat32Array()
## Minions spawn this far along the lane from your own end.
@export var minion_spawn_distance := 1.5

@export_group("Structures")
@export var gate_hp := 3000.0
@export var gate_armor := 30.0
## Towers take this share of damage until `tower_early_seconds` (doc: towers
## take reduced damage for the first 6 minutes).
@export var tower_early_damage_taken := 0.5
@export var tower_early_seconds := 360.0
## Once a team's gate on a lane falls, the other team's minions on that lane
## spawn with these multipliers.
@export var super_minion_hp_mult := 1.6
@export var super_minion_damage_mult := 1.5

@export_group("River and objectives")
@export var koi_spots := PackedVector2Array()
@export var koi_camp: CampData
@export var river_width := 10.0
## Salvage drones (objective A) and the Relay gate (objective B), each in a
## pit on the river.
@export var salvage_pit := Vector2(24, 24)
@export var relay_pit := Vector2(-24, -24)
@export var pit_radius := 7.0

@export_group("Jungle")
## Camp spots in blue's two quadrants. Red's two are the mirror image.
@export var minor_camps := PackedVector2Array()
@export var major_camps := PackedVector2Array()
@export var minor_camp: CampData
@export var major_camp: CampData
## More camps (Relay Prime: the Overclock Sentinel, Raider pack and Scrap
## scouts in the strips outside the old side lanes), in blue's two quadrants
## like minor_camps; red's are the mirror image. extra_camp_data[i] is the
## kind of camp at extra_camps[i] (a buff camp gives the last hitter its
## CampData.buff_stats).
@export var extra_camps := PackedVector2Array()
@export var extra_camp_data: Array[CampData] = []
## Relay cell each major camp drops, in the same order as major_camps
## ("power" or "signal"). Red's mirrored camps drop the same kinds, so each
## side has one of each.
@export var major_camp_cells := PackedStringArray(["power", "signal"])
## Repair Nodes (Relay Prime): heal pickups in blue's west quadrant,
## mirrored into all four like the blocks (entities/repair_node.gd). A
## Voyager who walks over a lit node gets repair_node_heal_pct of their max
## health and mana back; it relights repair_node_respawn seconds later.
@export var repair_nodes := PackedVector2Array()
## Extra Repair Nodes, each copied only to red's side, (-x, -z), for a pocket
## that has no mirror image across the middle lane.
@export var side_repair_nodes := PackedVector2Array()
@export var repair_node_first_spawn := 180.0
@export var repair_node_respawn := 90.0
@export var repair_node_heal_pct := 0.15
@export var repair_node_radius := 1.2
## Names of the four jungle quarters, in the order Terrain._quadrants copies
## them: blue's west quarter (between the top and middle lanes), blue's south
## (middle and bottom), red's east and red's north. A ping in a quarter with
## nothing nearer to name says its name ("Danger: Drill Yard"). Empty: none.
@export var quarter_names := PackedStringArray()
## Where each quarter's landmark stands (map/looks/prime_landmarks.gd), in
## blue's west quadrant and copied like the blocks: the middle of a big rock.
@export var landmark_spot := Vector2.ZERO
@export_group("Terrain")
## Asteroid rocks that block walking, as (x, z, radius), in blue's west
## jungle quadrant (between the top and middle lanes). The other three
## quadrants get the same rocks reflected, so every side plays the same.
## Keep gaps of 2 m or more between rocks so nobody gets wedged.
@export var rocks := PackedVector3Array()
## Walls along the jungle side of the lanes, as (ax, az, bx, bz) segments
## in blue's west quadrant; reflected into the other three quadrants like the
## rocks. The gaps between segments are the entryways into the jungle. Keep
## walls clear of the lane strips, camps and pits, and 2 m or more from rocks.
@export var walls := PackedVector4Array()
## Solid jungle blocks, as polygons in blue's west quadrant, reflected into
## the other three like the rocks. The space left between them is the jungle:
## corridors between the camps' clearings. Their edges block walking like the
## lane walls (Game.walls), and units path round them the same way. Keep the
## gaps between blocks 2.5 m or wider and the blocks clear of lanes, camps
## and pits.
@export var blocks: Array[PackedVector2Array] = []
## Height of the jungle blocks, in meters.
@export var block_height := 1.6
## Static clouds (the map's brush), as polygons in blue's west quadrant,
## reflected into the other three like the rocks. Anyone standing in one is
## hidden from enemies outside it (core/vision.gd). Walkable; they never block
## sight through them. Keep each one star-shaped around its middle.
@export var clouds: Array[PackedVector2Array] = []
## Brush that straddles the river (Relay Prime: the strips across it by the
## mid crossing and just before each side lane's corner), each copied only to red's side, (-x, -z), so it stays one
## cloud instead of two halves meeting on the river line.
@export var river_clouds: Array[PackedVector2Array] = []
@export var wall_thickness := 0.8
@export var wall_height := 1.1
## Loose scrap scattered over the jungle floor, per quadrant (decoration only).
@export var debris_per_quadrant := 70
## If above 0, loose scrap only lands within this many meters of a jungle
## block or lane wall, so it sits in small piles along the walls instead of
## spread over the open floor (Relay Prime).
@export var debris_wall_hug := 0.0
## Lighter river (DarkRelay.LIGHT_RIVER*) instead of the dark one. The rest
## of every map's look (deck, lanes, walls, blocks) comes from MapLook.
@export var light_palette := false
## Relay Prime: radius of the rim wall's rounded river corners (top-left and
## bottom-right), at the wall's inner face. 0: sharp kite corners. Set so the
## rim runs parallel to the top and bottom lanes' round bends.
@export var river_corner_round := 0.0
## Seed for where the scrap and the rocks' shapes fall, so the map looks the same every match.
@export var terrain_seed := 7

@export_group("Bots")
## Lane index for each team slot (slot 0 on blue is you), used for bots left
## on "Auto" on the select screen. A value past the last lane (3 on this
## map) sends that bot to the jungle (core/jungle_ai.gd). Positionless: this
## is only where bots play, never a role.
@export var bot_lanes := PackedInt32Array([0, 1, 2, 0, 3])


## The middle of a base (the plaza and base wall center), in blue-side
## (x, z): base_wall_center when there is a wall, else halfway between the
## fountain and the core.
func base_center() -> Vector2:
	return base_wall_center if base_wall_radius > 0.0 else (fountain + core) * 0.5


## Gate distance for lane `i` (see lane_gate_distances).
func gate_distance_for(i: int) -> float:
	return lane_gate_distances[i] if i < lane_gate_distances.size() else gate_distance


## Blue-side (x, z) to a world point for `team` (red is turned half a turn).
func world(p: Vector2, team: int) -> Vector3:
	var s := 1.0 if team == Game.TEAM_BLUE else -1.0
	return Vector3(p.x * s, 0.0, p.y * s)
