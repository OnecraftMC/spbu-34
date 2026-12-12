extends SpotLight3D

## Senter: nyala/mati, baterai terkuras, redup-flicker saat lemah, dan inersia cahaya.

signal battery_changed(value: float, maximum: float, is_on: bool)

@export var battery_max := 100.0
@export var drain_per_second := 0.32
@export var base_energy := 7.0
@export var low_threshold := 25.0

var battery := 100.0
var is_on := false
## Senter hanya bisa dinyalakan setelah pemain mengambil item senter.
var equipped := false
var lag := Vector2.ZERO

var _time := 0.0
var _flicker := 1.0

@onready var toggle_audio: AudioStreamPlayer = $ToggleAudio


func _ready() -> void:
	battery = battery_max
	light_energy = 0.0
	shadow_enabled = true
	battery_changed.emit(battery, battery_max, is_on)


func equip() -> void:
	equipped = true
	battery_changed.emit(battery, battery_max, is_on)


func toggle() -> void:
	if not equipped:
		return
	if battery <= 0.0:
		battery_changed.emit(battery, battery_max, false)
		return
	is_on = not is_on
	_time = 0.0
	toggle_audio.play()
	battery_changed.emit(battery, battery_max, is_on)


func add_battery(amount: float) -> void:
	battery = minf(battery + amount, battery_max)
	battery_changed.emit(battery, battery_max, is_on)


func set_lag(value: Vector2) -> void:
	lag = value


func _process(delta: float) -> void:
	_time += delta

	if is_on and battery > 0.0:
		battery = maxf(battery - drain_per_second * delta, 0.0)
		if battery <= 0.0:
			is_on = false
		battery_changed.emit(battery, battery_max, is_on)

	var target_energy := 0.0
	if is_on:
		var health := clampf(battery / low_threshold, 0.0, 1.0)
		var wobble := 1.0 + sin(_time * 2.7) * 0.03 + sin(_time * 11.0) * 0.01
		var flicker := 1.0
		if health < 1.0:
			var weakness := 1.0 - health
			var pulse := absf(sin(_time * 19.0) * sin(_time * 5.3))
			flicker = clampf(1.0 - weakness * 0.75 * pulse, 0.08, 1.0)
		_flicker = lerpf(_flicker, flicker, 1.0 - exp(-22.0 * delta))
		target_energy = base_energy * _flicker * wobble
	else:
		_flicker = lerpf(_flicker, 0.0, 1.0 - exp(-14.0 * delta))

	light_energy = lerpf(light_energy, target_energy, 1.0 - exp(-20.0 * delta))

	# Inersia: sudut lampu mengejar offset dari gerakan mouse.
	var target_rot := Vector2(
		clampf(lag.y * 0.0009, -0.16, 0.16),
		clampf(lag.x * 0.0009, -0.22, 0.22)
	)
	var blend := 1.0 - exp(-13.0 * delta)
	rotation.x = lerpf(rotation.x, target_rot.x, blend)
	rotation.y = lerpf(rotation.y, target_rot.y, blend)
