class_name StructureModels
extends RefCounted
## Visual models of the team structures (towers, lane gates, cores, fountain
## turrets). Presentation only: each builder returns a Node3D named "Model"
## for the structure to add as a child, so the model can be built on its own
## (tools/npc_meshes sculpts it in Blender) and swapped for its sculpted
## meshes (NpcSculpt) without touching the unit's other children (bars,
## range rings, shields). Glow parts the structure drives later are named
## ("Orb", "Crystal").


## The tower: a square column on a hex pad, a lit team collar and the orb
## its shots leave from.
static func tower(team_color: Color) -> Node3D:
	var model := _root()
	var base := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.6, 4.2, 1.6)
	base.mesh = box
	base.position.y = 2.1
	var hull := DarkRelay.hull_mat()
	DarkRelay.add_rim(hull, team_color, 0.06, 2.0)
	base.material_override = hull
	model.add_child(base)
	# Hex pad the turret stands on.
	var pad := MeshInstance3D.new()
	var hex := CylinderMesh.new()
	hex.radial_segments = 6
	hex.top_radius = 1.5
	hex.bottom_radius = 1.3
	hex.height = 0.25
	pad.mesh = hex
	pad.position.y = 0.15
	var pad_mat := DarkRelay.hull_mat(DarkRelay.HULL_EDGE)
	DarkRelay.add_rim(pad_mat, team_color, 0.05, 1.6)
	pad.material_override = pad_mat
	model.add_child(pad)
	var orb := MeshInstance3D.new()
	orb.name = "Orb"
	var sph := SphereMesh.new()
	sph.radius = 0.5
	sph.height = 1.0
	orb.mesh = sph
	orb.position.y = 4.7
	orb.material_override = DarkRelay.glow_mat(team_color, ArtDirection.GLOW_CAP)  # Glow budget.
	model.add_child(orb)
	# Lit Hull: the team reads from the orb and a lit collar near the top.
	var band := NpcLook.team_band(team_color, 1.16, 3.75, 4)
	band.rotation_degrees.y = 45.0  # square collar around the square body
	model.add_child(band)
	# Pivots for the sculpted model's moving parts: the claws round the orb,
	# and the broken ring that floats inside them, centered on the orb.
	var crown := Node3D.new()
	crown.name = "Crown"
	crown.position.y = 4.0
	model.add_child(crown)
	var crown_ring := Node3D.new()
	crown_ring.name = "CrownRing"
	crown_ring.position.y = 0.7
	crown.add_child(crown_ring)
	return model


## The lane gate: two pylons `offset` m either side of the lane, each a
## `pylon_size` m square, with a lit bar between them.
static func lane_gate(team_color: Color, pylon_size: float, offset: float) -> Node3D:
	var model := _root()
	var hull := DarkRelay.hull_mat()
	DarkRelay.add_rim(hull, team_color, 0.06, 2.0)
	for side in [-1.0, 1.0]:
		var pylon := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(pylon_size, 3.0, pylon_size)
		pylon.mesh = box
		pylon.position = Vector3(side * offset, 1.5, 0)
		pylon.material_override = hull
		model.add_child(pylon)
	var bar := MeshInstance3D.new()
	bar.name = "Bar"
	var beam := BoxMesh.new()
	beam.size = Vector3(2.8, 0.25, 0.25)
	bar.mesh = beam
	bar.position.y = 2.6
	bar.material_override = DarkRelay.glow_mat(team_color, ArtDirection.GLOW_CAP)  # Glow budget.
	model.add_child(bar)
	# Pivots for the sculpted model's moving parts: the claws that hold each
	# end of the bar (their -X points into the gap; spin them round X) and the
	# broken ring that floats round the middle of the bar.
	for side in [-1.0, 1.0]:
		var emitter := Node3D.new()
		emitter.name = "EmitterL" if side < 0.0 else "EmitterR"
		emitter.position = Vector3(side * 0.98, 2.6, 0)
		emitter.rotation_degrees.y = 180.0 if side < 0.0 else 0.0
		model.add_child(emitter)
	var bar_ring := Node3D.new()
	bar_ring.name = "BarRing"
	bar_ring.position.y = 2.6
	model.add_child(bar_ring)
	return model


## The core: a tapered cage around a light column, crowned by the crystal
## (named "Crystal"; the core pulses its material as it takes damage), with
## a lit collar at its base.
static func core(team_color: Color) -> Node3D:
	var model := _root()
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.2
	cyl.bottom_radius = 2.0
	cyl.height = 3.0
	mi.mesh = cyl
	mi.position.y = 1.5
	var cage := DarkRelay.hull_mat()
	DarkRelay.add_rim(cage, team_color, 0.07, 1.8)
	mi.material_override = cage
	model.add_child(mi)
	# The light column inside the cage.
	var column := MeshInstance3D.new()
	column.name = "Column"
	var col_mesh := CylinderMesh.new()
	col_mesh.top_radius = 0.35
	col_mesh.bottom_radius = 0.35
	col_mesh.height = 3.6
	column.mesh = col_mesh
	column.position.y = 1.9
	column.material_override = DarkRelay.glow_mat(team_color.lightened(0.3), ArtDirection.GLOW_CAP)  # Glow budget.
	model.add_child(column)
	var crystal := MeshInstance3D.new()
	crystal.name = "Crystal"
	var prism := PrismMesh.new()
	prism.size = Vector3(1.2, 1.6, 1.2)
	crystal.mesh = prism
	crystal.position.y = 3.8
	crystal.material_override = DarkRelay.glow_mat(team_color, 2.0)
	model.add_child(crystal)
	model.add_child(NpcLook.team_band(team_color, 1.95, 0.35))
	# Pivots for the sculpted model's moving parts: four armor petals hinged
	# at the foot (turn them round their own X to open them outward), the
	# ring round the light column, the claws round the crystal, and the
	# broken ring inside the claws, centered on the crystal.
	for i in 4:
		var turn := Basis(Vector3.UP, deg_to_rad(90.0 * i))
		var petal := Node3D.new()
		petal.name = "Petal%d" % i
		petal.transform = Transform3D(turn, turn * Vector3(0, 0.48, 1.62))
		model.add_child(petal)
	var gyro := Node3D.new()
	gyro.name = "Gyro"
	gyro.position.y = 2.38
	model.add_child(gyro)
	var crown := Node3D.new()
	crown.name = "Crown"
	crown.position.y = 3.2
	model.add_child(crown)
	var crown_ring := Node3D.new()
	crown_ring.name = "CrownRing"
	crown_ring.position.y = 0.6
	crown.add_child(crown_ring)
	return model


## The fountain turret: a slim pylon with a ring and a bright orb (named
## "Orb"; BaseAnim bobs it).
static func fountain_turret(team_color: Color) -> Node3D:
	var model := _root()
	var col := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.18
	cyl.bottom_radius = 0.42
	cyl.height = 3.2
	col.mesh = cyl
	col.position.y = 1.6
	var hull := DarkRelay.hull_mat()
	DarkRelay.add_rim(hull, team_color, 0.06, 2.0)
	col.material_override = hull
	model.add_child(col)
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var t := TorusMesh.new()
	t.inner_radius = 0.55
	t.outer_radius = 0.68
	ring.mesh = t
	ring.position.y = 3.0
	ring.material_override = DarkRelay.glow_mat(team_color, 1.8)
	model.add_child(ring)
	var orb := MeshInstance3D.new()
	orb.name = "Orb"
	var sph := SphereMesh.new()
	sph.radius = 0.32
	sph.height = 0.64
	orb.mesh = sph
	orb.position.y = 3.6
	orb.material_override = DarkRelay.glow_mat(team_color, ArtDirection.GLOW_CAP)  # Glow budget.
	model.add_child(orb)
	# Pivot for the sculpted model's claws round the orb; turn or tilt it.
	var crown := Node3D.new()
	crown.name = "Crown"
	crown.position.y = 2.95
	model.add_child(crown)
	return model


## Paints a structure model in the Lit Hull look and swaps in its sculpted
## meshes (id "tower", "lane_gate", "core", "fountain_turret").
static func finish(model: Node3D, id: String, team_color: Color) -> void:
	NpcLook.restyle(model, NpcLook.STRUCTURE, team_color)
	NpcSculpt.apply(model, id, NpcLook.STRUCTURE)
	if id == "tower":
		TowerAnim.attach(model)
	else:
		BaseAnim.attach(model, id)


static func _root() -> Node3D:
	var model := Node3D.new()
	model.name = "Model"
	return model
