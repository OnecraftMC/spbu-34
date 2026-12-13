extends Control

## Menu utama SPBU-34.

@onready var title: Label = $Menu/Title
@onready var settings_panel: Control = $SettingsPanel

var _flicker_timer := 3.5


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	if OS.has_feature("web"):
		$Menu/Buttons/Quit.visible = false


func _process(delta: float) -> void:
	# Kedipan lampu neon pada judul.
	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		_flicker_timer = randf_range(2.5, 7.5)
		title.modulate.a = randf_range(0.2, 0.55)
	else:
		title.modulate.a = lerpf(title.modulate.a, 1.0, 1.0 - exp(-9.0 * delta))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and settings_panel.visible:
		settings_panel.hide()
		get_viewport().set_input_as_handled()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


func _on_settings_pressed() -> void:
	settings_panel.show()


func _on_quit_pressed() -> void:
	get_tree().quit()
