extends CharacterBody3D

## Controller first-person: gerak, sprint dengan stamina, dan senter.

signal stamina_changed(value: float, maximum: float, exhausted: bool)
## Dipancarkan saat pemain mengambil senter untuk pertama kali.
signal flashlight_equipped

const BASE_SENSITIVITY := 0.0022
const GRAVITY := 24.0
## Komponen input mundur (0..1) di atas nilai ini sprint dimatikan.
const BACKWARD_SPRINT_LIMIT := 0.2

## Jarak antar langkah (detik) saat berjalan dan berlari. Tempo sengaja dibuat
## lambat agar gerak terasa berat; kecepatan tempuh tidak berubah.
const FOOTSTEP_WALK_INTERVAL := 0.68
const FOOTSTEP_RUN_INTERVAL := 0.44
## Volume langkah (dB) saat berjalan dan berlari.
const FOOTSTEP_WALK_DB := -12.0
const FOOTSTEP_RUN_DB := -6.0

@export_group("Movement")
@export var walk_speed := 1.5
@export var sprint_speed := 2.8
## Saat napas habis pemain bergerak lebih lambat daripada berjalan biasa.
@export var exhausted_speed := 1.1
@export var acceleration := 11.0

@export_group("Stamina")
@export var stamina_max := 100.0
@export var sprint_drain := 20.0
@export var regen_rate := 9.0
@export var regen_delay := 0.4
@export var exhausted_regen_multiplier := 0.55
@export var recover_threshold := 35.0

@export_group("Camera")
@export var base_fov := 75.0
@export var sprint_fov := 83.0

var stamina := 100.0
var exhausted := false
var has_flashlight := false
var _sprint_held := false
var _sprint_toggled := false
var _exhausted_hint_shown := false

var _pitch := 0.0
var _regen_cooldown := 0.0
var _bob_time := 0.0
var _breath_time := 0.0
var _head_base_y := 1.62
var _sway := Vector2.ZERO
var _tremor_seed := 0.0
var _step_impulse := 0.0
var _step_timer := 0.0
var _footstep_timer := 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var flashlight: SpotLight3D = $Head/Camera3D/Flashlight
@onready var footstep_audio: AudioStreamPlayer = $FootstepAudio


func _ready() -> void:
	stamina = stamina_max
	_head_base_y = head.position.y
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	emit_stamina()


## Beri pemain senter. Mengembalikan true jika ini pertama kalinya.
func equip_flashlight() -> bool:
	if has_flashlight:
		return false
	has_flashlight = true
	flashlight.equip()
	flashlight_equipped.emit()
	return true


func _notification(what: int) -> void:
	# Jendela kehilangan fokus (alt-tab / klik keluar canvas): reset sprint agar
	# tidak menyala sendiri saat kembali ke game meski keyup Shift terlewat.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_sprint_held = false


## Dipanggil saat game di-resume (tutup inventaris / menu jeda) supaya sprint
## tidak tertinggal aktif ketika keyup Shift terlewat selagi mouse tidak captured.
func reset_sprint_state() -> void:
	_sprint_held = Input.is_action_pressed("sprint")
	_sprint_toggled = false


func _unhandled_input(event: InputEvent) -> void:
	# Sprint ditangani sebelum cek pointer lock: saat inventaris/jeda terbuka
	# mouse menjadi VISIBLE, tetapi keyup Shift tetap harus tercatat.
	if event.is_action_pressed("sprint"):
		if Settings.sprint_mode == "toggle":
			if not event.is_echo():
				_sprint_toggled = not _sprint_toggled
		else:
			_sprint_held = true
		return
	if event.is_action_released("sprint"):
		if Settings.sprint_mode != "toggle":
			_sprint_held = false
		return

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		# Stretch viewport 320x240 membagi delta mouse; kembalikan ke skala jendela
		# agar sensasi aim tetap sama seperti sebelum render diperkecil.
		var motion: Vector2 = (event as InputEventMouseMotion).relative * get_viewport().get_final_transform().get_scale().x
		# Abaikan lompatan pointer saat pointer lock baru aktif.
		if motion.length() > 180.0:
			return
		var sensitivity := BASE_SENSITIVITY * Settings.mouse_sensitivity
		# motion.y negatif = mouse ke atas. Head harus menoleh ke atas (rotation.x positif),
		# jadi tanda look_y dibalik agar arah natural benar saat "Balik Sumbu Y" mati.
		var look_y := motion.y if not Settings.invert_y else -motion.y
		rotate_y(-motion.x * sensitivity)
		_pitch = clampf(_pitch - look_y * sensitivity, deg_to_rad(-88.0), deg_to_rad(88.0))
		head.rotation.x = _pitch
		_sway += motion
	elif event.is_action_pressed("flashlight"):
		if has_flashlight:
			flashlight.toggle()


func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var moving := input_vector.length() > 0.1

	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	# SPRINT HANYA SAAT SHIFT DITEKAN DAN DI TAHAN (hold) — bukan toggle.
	# _sprint_held diatur melalui event press/release di _unhandled_input,
	# tidak bergantung pada polling is_action_pressed yang bisa terkena keyup hilang.
	var moving_backward := input_vector.y > BACKWARD_SPRINT_LIMIT
	var sprint_input := _sprint_toggled if Settings.sprint_mode == "toggle" else _sprint_held
	var wants_sprint := sprint_input and moving and not exhausted and not moving_backward
	var is_sprinting_now := wants_sprint
	_update_stamina(wants_sprint, delta)

	var target_speed := walk_speed
	if wants_sprint:
		target_speed = sprint_speed
	elif exhausted:
		target_speed = exhausted_speed

	var target_velocity := direction * target_speed
	var blend := 1.0 - exp(-acceleration * delta)
	velocity.x = lerpf(velocity.x, target_velocity.x, blend)
	velocity.z = lerpf(velocity.z, target_velocity.z, blend)

	move_and_slide()
	_update_footsteps(delta)
	_update_camera(delta, moving, is_sprinting_now)
	emit_stamina()


## Memutar satu sampel langkah setiap interval; interval dan volume menyesuaikan
## kecepatan gerak sehingga berjalan pelan dan sprint terdengar berbeda.
func _update_footsteps(delta: float) -> void:
	if not is_on_floor():
		_footstep_timer = 0.0
		return

	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.15:
		_footstep_timer = 0.0
		return

	_footstep_timer -= delta
	if _footstep_timer > 0.0:
		return

	var ratio := clampf(speed / sprint_speed, 0.0, 1.0)
	_footstep_timer = _step_interval(ratio)
	footstep_audio.pitch_scale = lerpf(0.97, 1.03, ratio) + randf_range(-0.02, 0.02)
	footstep_audio.volume_db = lerpf(FOOTSTEP_WALK_DB, FOOTSTEP_RUN_DB, ratio)
	footstep_audio.play()


## Selang waktu satu langkah pada rasio kecepatan tertentu (0 = berjalan, 1 = sprint).
func _step_interval(ratio: float) -> float:
	return lerpf(FOOTSTEP_WALK_INTERVAL, FOOTSTEP_RUN_INTERVAL, clampf(ratio, 0.0, 1.0))


func _update_stamina(sprinting: bool, delta: float) -> void:
	if sprinting:
		stamina = maxf(stamina - sprint_drain * delta, 0.0)
		_regen_cooldown = regen_delay
		if stamina <= 0.0:
			exhausted = true
	else:
		if _regen_cooldown > 0.0:
			_regen_cooldown = maxf(_regen_cooldown - delta, 0.0)
		else:
			var rate := regen_rate * (exhausted_regen_multiplier if exhausted else 1.0)
			stamina = minf(stamina + rate * delta, stamina_max)
		if exhausted and stamina >= recover_threshold:
			exhausted = false
	if exhausted and not _exhausted_hint_shown:
		_exhausted_hint_shown = true
		var hud = get_tree().get_first_node_in_group("hud")
		if hud != null:
			hud.show_hint_once("exhausted", "NAPAS HABIS — BERJALAN PELAN UNTUK PULIH")


func _update_camera(delta: float, moving: bool, is_sprinting: bool) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var speed_ratio := clampf(speed / sprint_speed, 0.0, 1.0)
	# Aksesibilitas: matikan goyangan kamera bila pemain memilih "Kurangi Gerakan".
	var motion_scale := 0.0 if Settings.reduce_motion else 1.0

	# Tempo goyang kepala mengikuti tempo langkah: satu ayunan vertikal per langkah,
	# satu ayunan samping per dua langkah.
	if moving and is_on_floor():
		_bob_time += delta * (PI / _step_interval(speed_ratio))
	else:
		_bob_time += delta * 1.2

	var bob_amount := 0.024 * speed_ratio * motion_scale
	if exhausted:
		bob_amount += 0.005 * motion_scale
	head.position.y = lerpf(head.position.y, _head_base_y + sin(_bob_time * 2.0) * bob_amount, 1.0 - exp(-12.0 * delta))
	head.position.x = lerpf(head.position.x, cos(_bob_time) * bob_amount * 0.7, 1.0 - exp(-10.0 * delta))

	# Napas berat saat kehabisan stamina + kemiringan badan saat berbelok.
	_breath_time += delta * (3.6 if exhausted else 1.1)
	var breath := sin(_breath_time) * (0.014 if exhausted else 0.002) * motion_scale
	var strafe := clampf(Vector3(velocity.x, 0.0, velocity.z).dot(transform.basis.x) / sprint_speed, -1.0, 1.0)

	# Body lean (head node) + camera roll
	var lean_amount := strafe * 0.035 * motion_scale
	head.rotation.z = lerpf(head.rotation.z, lean_amount, 1.0 - exp(-8.0 * delta))
	camera.rotation.z = lerpf(camera.rotation.z, breath - strafe * 0.018 * motion_scale, 1.0 - exp(-6.0 * delta))

	var target_fov := sprint_fov if is_sprinting else base_fov
	target_fov += Settings.fov_override
	# FOV breathing (focus breathing)
	var breath_fov := sin(_breath_time) * (0.8 if exhausted else 0.2) * motion_scale
	camera.fov = lerpf(camera.fov, target_fov + breath_fov, 1.0 - exp(-5.0 * delta))

	# Micro tremor / hand shake. Offset dihitung ulang tiap frame lalu DITETAPKAN,
	# bukan ditambahkan ke rotasi yang sudah ada, supaya tidak menumpuk (drift).
	_tremor_seed += delta * 40.0
	var tremor_strength := 0.0004 * (2.0 if exhausted else 1.0) * motion_scale
	if is_sprinting:
		tremor_strength *= 1.5
	var tremor_x := sin(_tremor_seed) * tremor_strength
	var tremor_y := cos(_tremor_seed * 1.3) * tremor_strength * 0.7

	# Footstep camera impulse
	if is_on_floor() and moving and _step_timer <= 0.0:
		_step_timer = 0.45 / max(speed_ratio, 0.2)
		_step_impulse = 0.012 * speed_ratio
	if _step_impulse > 0.0:
		tremor_x += _step_impulse * sin(_bob_time * 20.0)
		_step_impulse = lerpf(_step_impulse, 0.0, 1.0 - exp(-15.0 * delta))
	else:
		_step_timer = maxf(_step_timer - delta, 0.0)

	camera.rotation.x = tremor_x
	camera.rotation.y = tremor_y

	# Inersia senter: cahaya tertinggal sedikit dari gerakan mouse.
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-16.0 * delta))
	flashlight.set_lag(_sway)


func emit_stamina() -> void:
	stamina_changed.emit(stamina, stamina_max, exhausted)
