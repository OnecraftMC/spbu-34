extends CanvasLayer

## HUD gameplay: stamina, baterai senter, crosshair, petunjuk awal,
## prompt interaksi, dan toast singkat.

@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var stamina_status: Label = %StaminaStatus
@onready var battery_bar: ProgressBar = %BatteryBar
@onready var battery_status: Label = %BatteryStatus
@onready var hint: Label = %Hint
@onready var interact_prompt: Label = %InteractPrompt
@onready var toast: Label = %Toast
@onready var battery_panel: Control = %BatteryPanel

var _stamina_fill: StyleBoxFlat
var _battery_fill: StyleBoxFlat
var _hint_time := 0.0
var _hint_duration := 9.0
var _toast_timer := 0.0


func _ready() -> void:
	add_to_group("hud")
	add_to_group("retranslate")
	_stamina_fill = _make_fill(Color(0.55, 0.82, 0.45))
	_battery_fill = _make_fill(Color(0.95, 0.76, 0.35))
	stamina_bar.add_theme_stylebox_override("fill", _stamina_fill)
	battery_bar.add_theme_stylebox_override("fill", _battery_fill)
	stamina_status.visible = false
	battery_status.visible = false
	interact_prompt.visible = false
	toast.visible = false
	# Senter belum dimiliki saat scene dimulai.
	battery_panel.visible = false


func setup(player: Node) -> void:
	var flashlight := player.get_node("Head/Camera3D/Flashlight")
	player.stamina_changed.connect(_on_stamina_changed)
	flashlight.battery_changed.connect(_on_battery_changed)
	player.flashlight_equipped.connect(_on_flashlight_equipped)
	_on_stamina_changed(player.stamina, player.stamina_max, player.exhausted)
	_on_battery_changed(flashlight.battery, flashlight.battery_max, flashlight.is_on)
	if player.has_flashlight:
		battery_panel.visible = true


## Tampilkan hint tutorial; hanya sekali seumur penyimpanan pengaturan.
func show_hint_once(key: String, text: String, duration := 6.0) -> void:
	if not Settings.mark_hint_seen(key):
		return
	show_hint(text, duration)


## Tampilkan hint dan pudarkan otomatis setelah durasi tertentu.
func show_hint(text: String, duration := 6.0) -> void:
	hint.text = tr(text)
	hint.modulate.a = 1.0
	_hint_time = 0.0
	_hint_duration = duration


func _on_flashlight_equipped() -> void:
	battery_panel.visible = true
	show_hint_once("flashlight", "[F] MENYALAKAN SENTER", 8.0)


func show_interact(text: String) -> void:
	interact_prompt.text = text
	interact_prompt.visible = true


func hide_interact() -> void:
	interact_prompt.visible = false


func show_toast(text: String, duration := 2.2) -> void:
	toast.text = text
	toast.visible = true
	toast.modulate.a = 1.0
	_toast_timer = duration


func _process(delta: float) -> void:
	_hint_time += delta
	if _hint_time > _hint_duration and hint.modulate.a > 0.0:
		hint.modulate.a = maxf(hint.modulate.a - delta * 0.7, 0.0)
	if stamina_status.visible:
		stamina_status.modulate.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.004))

	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			toast.visible = false
		elif _toast_timer < 0.4:
			toast.modulate.a = _toast_timer / 0.4


func _on_stamina_changed(value: float, maximum: float, exhausted: bool) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = value
	var ratio := value / maxf(maximum, 0.001)
	if exhausted:
		_stamina_fill.bg_color = Color(0.78, 0.18, 0.14)
	elif ratio < 0.3:
		_stamina_fill.bg_color = Color(0.86, 0.46, 0.15)
	else:
		_stamina_fill.bg_color = Color(0.55, 0.82, 0.45)
	stamina_status.visible = exhausted


func _on_battery_changed(value: float, maximum: float, _is_on: bool) -> void:
	battery_bar.max_value = maximum
	battery_bar.value = value
	var ratio := value / maxf(maximum, 0.001)
	if ratio <= 0.0:
		_battery_fill.bg_color = Color(0.6, 0.14, 0.12)
	elif ratio < 0.25:
		_battery_fill.bg_color = Color(0.88, 0.32, 0.18)
	else:
		_battery_fill.bg_color = Color(0.95, 0.76, 0.35)
	battery_status.text = tr("BATERAI HABIS")
	battery_status.visible = value <= 0.0


## Label yang dibangun dari script perlu disegarkan saat bahasa berganti.
func on_retranslate() -> void:
	battery_status.text = tr("BATERAI HABIS")


func _make_fill(color: Color) -> StyleBoxFlat:
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.corner_radius_top_left = 2
	fill.corner_radius_top_right = 2
	fill.corner_radius_bottom_right = 2
	fill.corner_radius_bottom_left = 2
	return fill
