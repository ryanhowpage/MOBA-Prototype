class_name RelayArena
extends Node3D
## Visual only: the Relay gate arena, a separate square deck off the edge of
## the 5v5 map with an exit portal on each team's side. Also tells Game where
## the arena is (Game.arena_rect), so movement there stays inside it. The
## fight itself runs in core/team_systems.gd.

var rules: TeamRules
var center := Vector3.ZERO


func setup(r: TeamRules) -> void:
	rules = r
	center = Vector3(r.arena_center.x, 0.0, r.arena_center.y)
	Game.arena_rect = Rect2(r.arena_center - Vector2.ONE * r.arena_half, Vector2.ONE * r.arena_half * 2.0)


## Where `team` arrives in the arena (its own side), and where its exit portal stands.
## With three teams the sides are a third of a turn apart.
func spawn_point(team: int) -> Vector3:
	var off := rules.arena_half * 0.7
	if Game.team_count > 2 and Game.is_team(team):
		var d := Vector2(-1.0, 1.0).normalized().rotated(-TAU / 3.0 * team) * off
		return center + Vector3(d.x, 0.0, d.y)
	var s := -1.0 if team == Game.TEAM_BLUE else 1.0
	return center + Vector3(s * off, 0.0, -s * off)


func _ready() -> void:
	var h := rules.arena_half
	# Deck: a dark hull slab with a glowing edge.
	var deck := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(h * 2.0 + 1.0, 0.6, h * 2.0 + 1.0)
	deck.mesh = box
	deck.material_override = DarkRelay.hull_mat()
	add_child(deck)
	deck.global_position = center + Vector3(0, -0.31, 0)
	var rim := MeshInstance3D.new()
	var edge := BoxMesh.new()
	edge.size = Vector3(h * 2.0 + 1.2, 0.08, h * 2.0 + 1.2)
	rim.mesh = edge
	rim.material_override = DarkRelay.glow_mat(ThreeLaneMap.PIT_GLOW, 1.6)
	add_child(rim)
	rim.global_position = center + Vector3(0, -0.6, 0)
	# Inner ring the creature hovers over.
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = h * 0.55
	tor.outer_radius = h * 0.55 + 0.15
	ring.mesh = tor
	ring.scale.y = 0.2
	ring.material_override = DarkRelay.glow_mat(DarkRelay.NEBULA, 1.8)
	add_child(ring)
	ring.global_position = center + Vector3(0, 0.03, 0)
	var light := OmniLight3D.new()
	light.light_color = DarkRelay.NEBULA
	light.omni_range = h * 2.2
	light.light_energy = 1.4
	add_child(light)
	light.global_position = center + Vector3(0, 6, 0)
	for t in Game.teams():
		var p := spawn_point(t)
		var portal := NpcModels.relay_gate()
		portal.scale = Vector3.ONE * 0.45
		add_child(portal)
		portal.global_position = p
		portal.look_at(center, Vector3.UP, true)
		var l := Label3D.new()
		l.text = "EXIT (G)"
		l.font_size = 48
		l.modulate = Game.team_color(t).lightened(0.3)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		add_child(l)
		l.global_position = p + Vector3(0, 3.2, 0)
