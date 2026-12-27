extends RefCounted
## What Faster Than Light brings out (SkinProps). `echo` and `echo2`: her own
## picture, in the crouch of a sprinter about to go, see-through, one in amber
## and one in violet, facing +Z.

const PARTS := {"echo": [], "echo2": []}


static func build(id: String, r: Node3D, m: ChampionModel) -> void:
	var amber := id == "echo"
	var mat := SkinProps._ghost("FFA81E" if amber else "9C3CF2", 0.34)
	var hot := SkinProps._glow("FFE2A0" if amber else "DCB8FF", 1.4)
	var hip := Vector3(0, 0.82, -0.12)
	var neck := Vector3(0, 1.22, 0.24)
	_limb(r, mat, hip, neck, 0.115, 0.15)
	SkinProps._part(r, ChampionModel.sphere(0.13, 16), mat, Vector3(0, 1.36, 0.36), Vector3(-10, 0, 0), Vector3(0.9, 1.0, 1.2))
	SkinProps._part(r, ChampionModel.box(0.2, 0.03, 0.05), hot, Vector3(0, 1.36, 0.49))
	SkinProps._part(r, ChampionModel.cyl(0.0, 0.05, 0.28, 6), mat, Vector3(0, 1.44, 0.14), Vector3(-104, 0, 0))
	# Front leg bent, back leg stretched, arms ready to pump.
	_limb(r, mat, hip + Vector3(0.1, 0, 0), Vector3(0.12, 0.54, 0.28), 0.085, 0.07)
	_limb(r, mat, Vector3(0.12, 0.54, 0.28), Vector3(0.12, 0.08, 0.1), 0.068, 0.045)
	_limb(r, mat, Vector3(0.12, 0.06, 0.06), Vector3(0.12, 0.05, 0.26), 0.05, 0.035)
	_limb(r, mat, hip - Vector3(0.1, 0, 0), Vector3(-0.12, 0.42, -0.34), 0.085, 0.068)
	_limb(r, mat, Vector3(-0.12, 0.42, -0.34), Vector3(-0.12, 0.1, -0.68), 0.066, 0.042)
	_limb(r, mat, Vector3(-0.12, 0.1, -0.7), Vector3(-0.12, 0.05, -0.54), 0.045, 0.035)
	_limb(r, mat, neck + Vector3(0.19, -0.03, -0.02), Vector3(0.27, 0.98, -0.14), 0.06, 0.05)
	_limb(r, mat, Vector3(0.27, 0.98, -0.14), Vector3(0.24, 0.78, 0.08), 0.048, 0.038)
	_limb(r, mat, neck + Vector3(-0.19, -0.03, -0.02), Vector3(-0.25, 0.94, 0.4), 0.06, 0.05)
	_limb(r, mat, Vector3(-0.25, 0.94, 0.4), Vector3(-0.17, 1.12, 0.56), 0.048, 0.038)
	# Her team, down the spine and round both shins.
	_limb(r, m.mat_team, hip + Vector3(0, 0.05, -0.1), neck + Vector3(0, -0.02, -0.14), 0.018, 0.018)
	_limb(r, m.mat_team, Vector3(0.12, 0.28, 0.18), Vector3(0.12, 0.25, 0.168), 0.062, 0.06)
	_limb(r, m.mat_team, Vector3(-0.12, 0.27, -0.5), Vector3(-0.12, 0.25, -0.522), 0.06, 0.058)


static func _limb(r: Node3D, mat: Material, a: Vector3, b: Vector3, ra: float, rb: float) -> void:
	var mi := SkinProps._part(r, ChampionModel.cyl(rb, ra, a.distance_to(b), 12), mat, (a + b) * 0.5)
	mi.quaternion = Quaternion(Vector3.UP, (b - a).normalized())
