extends Node3D

## Pemutar cutscene kamera sederhana. Kamera menyusuri jalur titik-titik lalu
## berhenti. Dipakai untuk intro, transisi, atau demonstrasi teknis; isi jalur
## sepenuhnya diatur lewat export di scene sehingga mudah diganti.

signal finished

## Titik-titik jalur kamera, relatif terhadap node ini.
@export var points := PackedVector3Array([
	Vector3(0, 14, 26),
	Vector3(-6, 9, 14),
	Vector3(2, 5.5, 6),
	Vector3(0, 2.2, 9),
])
## Titik yang selalu dipandang kamera.
@export var look_target := Vector3(0, 3.0, 0)
## Durasi total dalam detik.
@export var duration := 8.0
## Izinkan pemain melewati cutscene dengan tombol apa pun.
@export var skippable := true
## Skala gerak kamera (untuk aksesibilitas "Kurangi Gerakan").
@export var motion_scale := 1.0

var playing := false

var _camera: Camera3D
var _path_follow: PathFollow3D
var _elapsed := 0.0
var _previous_camera: Camera3D


func _ready() -> void:
	_build_path()
	set_process(false)


func _build_path() -> void:
	if points.size() < 2:
		return

	var curve := Curve3D.new()
	curve.bake_interval = 0.5
	for i in points.size():
		var p := points[i]
		if i == 0:
			curve.add_point(p)
		else:
			curve.add_point(p, -p.normalized() * 0.5, p.normalized() * 0.5)

	var path := Path3D.new()
	path.curve = curve
	add_child(path)

	_path_follow = PathFollow3D.new()
	_path_follow.rotation_mode = PathFollow3D.ROTATION_NONE
	path.add_child(_path_follow)

	_camera = Camera3D.new()
	_camera.fov = 70.0
	_camera.far = 150.0
	_path_follow.add_child(_camera)


## Mulai memutar cutscene. Kamera pemain dipulihkan saat selesai.
func play() -> void:
	if _camera == null:
		finished.emit()
		return
	playing = true
	_elapsed = 0.0
	_previous_camera = get_viewport().get_camera_3d()
	_camera.make_current()
	_camera.global_transform = _start_transform()
	set_process(true)


func skip() -> void:
	if playing:
		_finish()


func _process(delta: float) -> void:
	if not playing:
		return
	_elapsed += delta
	var t := clampf(_elapsed / maxf(duration, 0.01), 0.0, 1.0)
	_path_follow.progress_ratio = t
	_camera.global_position = _path_follow.global_position
	if not _camera.global_position.is_equal_approx(look_target):
		_camera.look_at(look_target, Vector3.UP)
	if t >= 1.0:
		_finish()


func _start_transform() -> Transform3D:
	_path_follow.progress_ratio = 0.0
	var t := Transform3D(Basis.IDENTITY, _path_follow.global_position)
	if not t.origin.is_equal_approx(look_target):
		t = t.looking_at(look_target, Vector3.UP)
	return t


func _finish() -> void:
	playing = false
	set_process(false)
	if _previous_camera != null and is_instance_valid(_previous_camera):
		_previous_camera.make_current()
	finished.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not playing or not skippable:
		return
	if event is InputEventKey and (event as InputEventKey).pressed:
		skip()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		skip()
		get_viewport().set_input_as_handled()
