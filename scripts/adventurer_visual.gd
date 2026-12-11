extends RefCounted
const Data = preload("res://scripts/adventurer.gd")

static func part(parent: Node3D, position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var result := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	result.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	result.material_override = mat
	result.position = position
	parent.add_child(result)
	return result

static func build(member: Dictionary) -> Node3D:
	var body := Node3D.new()
	var color: Color = Data.JOBS[member.job].color
	part(body, Vector3(0, 0.42, 0), Vector3(0.34, 0.40, 0.24), color)
	part(body, Vector3(0, 0.77, 0), Vector3(0.38, 0.34, 0.32), Color("#e3b994"))
	var hair := Color("#654636") if member.gender == "男性" else Color("#a66e43")
	part(body, Vector3(0, 0.96, 0.025), Vector3(0.40, 0.12, 0.35), hair)
	part(body, Vector3(0, 0.78, 0.16), Vector3(0.39, 0.27 if member.gender == "男性" else 0.52, 0.10), hair)
	for side in [-1, 1]:
		part(body, Vector3(side * 0.095, 0.77, -0.168), Vector3(0.035, 0.045, 0.02), Color("#30242a"))
		part(body, Vector3(side * 0.25, 0.42, 0), Vector3(0.12, 0.32, 0.16), color)
		var foot := part(body, Vector3(side * 0.10, 0.13, -0.02), Vector3(0.14, 0.25, 0.20), Color("#423a42"))
		foot.name = "FootL" if side < 0 else "FootR"
	if member.job == "戦士":
		part(body, Vector3(0.30, 0.61, -0.12), Vector3(0.055, 0.55, 0.055), Color("#b8c4cd"))
		part(body, Vector3(-0.29, 0.43, -0.14), Vector3(0.22, 0.34, 0.07), Color("#7c8a9b"))
	elif member.job == "魔導師":
		part(body, Vector3(0, 1.08, 0), Vector3(0.28, 0.19, 0.29), color)
		part(body, Vector3(0.31, 0.56, 0), Vector3(0.06, 0.88, 0.06), Color("#866847"))
	elif member.job == "聖職者":
		part(body, Vector3(0, 0.97, 0), Vector3(0.42, 0.13, 0.37), color)
		part(body, Vector3(0.30, 0.60, -0.04), Vector3(0.05, 0.66, 0.05), Color("#d8b868"))
		part(body, Vector3(0.30, 0.81, -0.04), Vector3(0.22, 0.05, 0.05), Color("#d8b868"))
	else:
		part(body, Vector3(0, 0.97, 0), Vector3(0.44, 0.10, 0.39), color)
		part(body, Vector3(0.29, 0.46, -0.14), Vector3(0.045, 0.30, 0.045), Color("#bcc6cc"))
	return body

static func pose(body: Node3D, time: float, walking: bool, alive: bool) -> void:
	body.rotation.z = (sin(time * 14) * 0.06 if walking else 0.0) if alive else PI / 2
	body.position.y = abs(sin(time * 14)) * 0.05 if walking and alive else 0.0
	for name in ["FootL", "FootR"]:
		var foot := body.get_node(name) as Node3D
		foot.position.z = -0.02 + (sin(time * 14 + (0 if name == "FootL" else PI)) * 0.10 if walking and alive else 0.0)
