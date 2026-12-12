extends CanvasLayer

## Menu jeda. Tetap berjalan saat tree di-pause.

signal quit_to_menu

@onready var settings_panel: Control = $Root/SettingsPanel


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return
	# Modal lain (mis. inventaris) bisa mem-pause tree tanpa membuka menu ini.
	if get_tree().paused and not visible:
		return
	if settings_panel.visible:
		settings_panel.hide()
	else:
		set_paused(not get_tree().paused)
	get_viewport().set_input_as_handled()


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	visible = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	if not paused:
		var player = get_tree().get_first_node_in_group("player")
		if player != null and player.has_method("reset_sprint_state"):
			player.reset_sprint_state()


func _on_resume_pressed() -> void:
	set_paused(false)


func _on_settings_pressed() -> void:
	settings_panel.show()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	quit_to_menu.emit()
