class_name ItemModelFactory

## Membangun model 3D sederhana untuk layar inspeksi dan pickup dunia.
## Semua memakai primitive mesh agar tidak menambah file aset biner.

static func build(kind: StringName) -> Node3D:
	var root := Node3D.new()
	match kind:
		&"battery":
			_battery(root)
		&"key":
			_key(root)
		&"note":
			_note(root)
		&"herb":
			_herb(root)
		&"fuse":
			_fuse(root)
		&"tape":
			_tape(root)
		&"flashlight":
			_flashlight(root)
		_:
			_box(root)
	return root


static func _material(color: Color, metallic := 0.0, roughness := 0.6, emission := Color(0.0, 0.0, 0.0, 0.0)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if emission.a > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = 1.0
	return mat


static func _mesh(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = pos
	node.rotation_degrees = rot
	node.scale = scl
	parent.add_child(node)
	return node


static func _box(root: Node3D) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.6, 0.6, 0.6)
	_mesh(root, mesh, _material(Color(0.5, 0.48, 0.4), 0.0, 0.8))


static func _battery(root: Node3D) -> void:
	var body := CylinderMesh.new()
	body.top_radius = 0.2
	body.bottom_radius = 0.2
	body.height = 0.85
	body.radial_segments = 16
	_mesh(root, body, _material(Color(0.16, 0.2, 0.14), 0.4, 0.45))

	var band := CylinderMesh.new()
	band.top_radius = 0.205
	band.bottom_radius = 0.205
	band.height = 0.3
	band.radial_segments = 16
	_mesh(root, band, _material(Color(0.6, 0.53, 0.15), 0.2, 0.5, Color(0.2, 0.17, 0.03)), Vector3(0, -0.06, 0))

	var cap := CylinderMesh.new()
	cap.top_radius = 0.09
	cap.bottom_radius = 0.09
	cap.height = 0.08
	cap.radial_segments = 12
	_mesh(root, cap, _material(Color(0.7, 0.7, 0.72), 0.8, 0.25), Vector3(0, 0.47, 0))

	var base := CylinderMesh.new()
	base.top_radius = 0.2
	base.bottom_radius = 0.2
	base.height = 0.05
	base.radial_segments = 16
	_mesh(root, base, _material(Color(0.55, 0.55, 0.58), 0.7, 0.3), Vector3(0, -0.45, 0))


static func _key(root: Node3D) -> void:
	var gold := _material(Color(0.78, 0.62, 0.22), 0.85, 0.3)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.16
	ring.outer_radius = 0.3
	ring.rings = 24
	ring.ring_segments = 10
	_mesh(root, ring, gold, Vector3(-0.3, 0, 0), Vector3(90, 0, 0))

	var shaft := BoxMesh.new()
	shaft.size = Vector3(0.6, 0.09, 0.09)
	_mesh(root, shaft, gold, Vector3(0.16, 0, 0))

	var tooth_a := BoxMesh.new()
	tooth_a.size = Vector3(0.09, 0.2, 0.09)
	_mesh(root, tooth_a, gold, Vector3(0.4, -0.12, 0))

	var tooth_b := BoxMesh.new()
	tooth_b.size = Vector3(0.09, 0.14, 0.09)
	_mesh(root, tooth_b, gold, Vector3(0.52, -0.09, 0))


static func _note(root: Node3D) -> void:
	var paper := BoxMesh.new()
	paper.size = Vector3(0.72, 0.98, 0.03)
	_mesh(root, paper, _material(Color(0.8, 0.76, 0.64), 0.0, 0.9))

	var ink := _material(Color(0.22, 0.2, 0.16), 0.0, 1.0)
	for i in 6:
		var line := BoxMesh.new()
		line.size = Vector3(0.5 if i < 5 else 0.3, 0.014, 0.004)
		_mesh(root, line, ink, Vector3(-0.04, 0.34 - i * 0.12, 0.018))

	var fold := BoxMesh.new()
	fold.size = Vector3(0.16, 0.16, 0.032)
	_mesh(root, fold, _material(Color(0.62, 0.58, 0.48), 0.0, 0.9), Vector3(0.28, 0.41, 0.0), Vector3(0, 0, 45))


static func _herb(root: Node3D) -> void:
	var stem := CylinderMesh.new()
	stem.top_radius = 0.025
	stem.bottom_radius = 0.035
	stem.height = 0.55
	stem.radial_segments = 8
	_mesh(root, stem, _material(Color(0.18, 0.3, 0.14), 0.0, 0.9), Vector3(0, -0.1, 0))

	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 10
	sphere.rings = 6
	var leaf_dark := _material(Color(0.28, 0.46, 0.2), 0.0, 0.85)
	var leaf_light := _material(Color(0.38, 0.58, 0.26), 0.0, 0.85)
	_mesh(root, sphere, leaf_dark, Vector3(-0.16, 0.16, 0), Vector3(0, 0, -28), Vector3(0.55, 0.12, 0.3))
	_mesh(root, sphere, leaf_dark, Vector3(0.16, 0.2, 0), Vector3(0, 0, 28), Vector3(0.55, 0.12, 0.3))
	_mesh(root, sphere, leaf_light, Vector3(-0.12, 0.34, 0), Vector3(0, 0, -55), Vector3(0.4, 0.1, 0.24))
	_mesh(root, sphere, leaf_light, Vector3(0.12, 0.38, 0), Vector3(0, 0, 55), Vector3(0.4, 0.1, 0.24))


static func _fuse(root: Node3D) -> void:
	var glass := _material(Color(0.55, 0.66, 0.68, 0.65), 0.0, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var body := CylinderMesh.new()
	body.top_radius = 0.1
	body.bottom_radius = 0.1
	body.height = 0.62
	body.radial_segments = 14
	_mesh(root, body, glass, Vector3.ZERO, Vector3(0, 0, 90))

	var cap_mat := _material(Color(0.72, 0.48, 0.2), 0.8, 0.35)
	for side in [-1.0, 1.0]:
		var cap := CylinderMesh.new()
		cap.top_radius = 0.12
		cap.bottom_radius = 0.12
		cap.height = 0.12
		cap.radial_segments = 14
		_mesh(root, cap, cap_mat, Vector3(side * 0.36, 0, 0), Vector3(0, 0, 90))

	var wire := BoxMesh.new()
	wire.size = Vector3(0.45, 0.015, 0.015)
	_mesh(root, wire, _material(Color(0.9, 0.85, 0.6), 0.0, 0.4))


static func _tape(root: Node3D) -> void:
	var body := BoxMesh.new()
	body.size = Vector3(0.95, 0.55, 0.16)
	_mesh(root, body, _material(Color(0.09, 0.09, 0.1), 0.1, 0.6))

	var label := BoxMesh.new()
	label.size = Vector3(0.62, 0.2, 0.01)
	_mesh(root, label, _material(Color(0.78, 0.74, 0.6), 0.0, 0.9), Vector3(0, 0.08, 0.085))

	var reel_mat := _material(Color(0.75, 0.74, 0.68), 0.0, 0.5)
	var hole_mat := _material(Color(0.05, 0.05, 0.05), 0.0, 0.9)
	for side in [-1.0, 1.0]:
		var reel := CylinderMesh.new()
		reel.top_radius = 0.13
		reel.bottom_radius = 0.13
		reel.height = 0.02
		reel.radial_segments = 16
		_mesh(root, reel, reel_mat, Vector3(side * 0.22, -0.06, 0.09), Vector3(90, 0, 0))

		var hole := CylinderMesh.new()
		hole.top_radius = 0.045
		hole.bottom_radius = 0.045
		hole.height = 0.03
		hole.radial_segments = 10
		_mesh(root, hole, hole_mat, Vector3(side * 0.22, -0.06, 0.095), Vector3(90, 0, 0))


static func _flashlight(root: Node3D) -> void:
	var metal := _material(Color(0.22, 0.23, 0.25), 0.7, 0.35)
	var rubber := _material(Color(0.1, 0.1, 0.11), 0.0, 0.9)

	var body := CylinderMesh.new()
	body.top_radius = 0.11
	body.bottom_radius = 0.11
	body.height = 0.62
	body.radial_segments = 14
	_mesh(root, body, metal, Vector3.ZERO, Vector3(0, 0, 90))

	var grip := CylinderMesh.new()
	grip.top_radius = 0.118
	grip.bottom_radius = 0.118
	grip.height = 0.2
	grip.radial_segments = 14
	_mesh(root, grip, rubber, Vector3(-0.12, 0, 0), Vector3(0, 0, 90))

	var head := CylinderMesh.new()
	head.top_radius = 0.17
	head.bottom_radius = 0.11
	head.height = 0.14
	head.radial_segments = 14
	_mesh(root, head, metal, Vector3(0.37, 0, 0), Vector3(0, 0, 90))

	var lens := CylinderMesh.new()
	lens.top_radius = 0.145
	lens.bottom_radius = 0.145
	lens.height = 0.02
	lens.radial_segments = 16
	var lens_mat := _material(Color(0.85, 0.88, 0.7), 0.0, 0.15, Color(0.35, 0.33, 0.12))
	_mesh(root, lens, lens_mat, Vector3(0.44, 0, 0), Vector3(0, 0, 90))

	var button := BoxMesh.new()
	button.size = Vector3(0.1, 0.04, 0.06)
	_mesh(root, button, rubber, Vector3(-0.06, 0.12, 0))
