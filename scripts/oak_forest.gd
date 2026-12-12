extends MultiMeshInstance3D

## Hutan Oak di sekitar SPBU. Semua pohon memakai satu MultiMesh sehingga
## seluruh hutan hanya 2 draw call (satu per surface mesh), bukan 2 per pohon.

const SEED := 340034
const TARGET_COUNT := 88
const MIN_SPACING := 4.2
const MIN_SCALE := 0.55
const MAX_SCALE := 0.85
const MESH_BOTTOM := -0.386172
const SINK := 0.04
const FOREST_AABB := AABB(Vector3(-50.0, -2.0, -50.0), Vector3(100.0, 32.0, 100.0))

## Data tanam (x, skala, z). Dipakai juga oleh pemeriksaan headless karena
## renderer dummy tidak menyimpan buffer MultiMesh.
var placements: Array[Vector3] = []


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var points := _pick_points(rng)
	placements = points.duplicate()
	_apply_instances(points, rng)
	_build_colliders(points)


## Area tanam di luar pagar SPBU (pagar: x +/-28, belakang z -22).
func _bands() -> Array[Rect2]:
	return [
		Rect2(-46.0, -47.0, 92.0, 21.0),
		Rect2(-47.0, -47.0, 15.0, 94.0),
		Rect2(32.0, -47.0, 15.0, 94.0),
		Rect2(-31.0, 30.0, 62.0, 17.0),
	]


func _pick_points(rng: RandomNumberGenerator) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var bands := _bands()
	var attempts := 0
	while points.size() < TARGET_COUNT and attempts < 8000:
		attempts += 1
		var band: Rect2 = bands[rng.randi_range(0, bands.size() - 1)]
		var p := Vector2(
			rng.randf_range(band.position.x, band.end.x),
			rng.randf_range(band.position.y, band.end.y)
		)
		if _too_close(points, p):
			continue
		points.append(Vector3(p.x, rng.randf_range(MIN_SCALE, MAX_SCALE), p.y))
	return points


func _too_close(points: Array[Vector3], p: Vector2) -> bool:
	for other in points:
		var dx: float = other.x - p.x
		var dz: float = other.z - p.y
		if dx * dx + dz * dz < MIN_SPACING * MIN_SPACING:
			return true
	return false


func _apply_instances(points: Array[Vector3], rng: RandomNumberGenerator) -> void:
	if multimesh == null:
		return
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.instance_count = points.size()
	custom_aabb = FOREST_AABB
	for i in points.size():
		var p: Vector3 = points[i]
		var s := p.y
		var y := -MESH_BOTTOM * s - SINK
		var instance_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s))
		multimesh.set_instance_transform(i, Transform3D(instance_basis, Vector3(p.x, y, p.z)))


## Collider hanya berupa silinder batang; murah dan mencegah pemain menembus pohon.
func _build_colliders(points: Array[Vector3]) -> void:
	var body := StaticBody3D.new()
	body.name = "OakColliders"
	add_child(body)
	for p in points:
		var s: float = p.y
		var shape := CylinderShape3D.new()
		shape.radius = 0.42 * s
		shape.height = 5.2 * s
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(p.x, shape.height * 0.5, p.z)
		body.add_child(cs)
