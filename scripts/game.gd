extends Node3D

## Scene gameplay: menghubungkan HUD, player, dan menu jeda.

## Contoh cutscene intro. Matikan untuk langsung bermain.
@export var play_intro := true

var _was_captured := false


func _ready() -> void:
	Settings.apply_graphics()
	Inventory.clear()
	$HUD.setup($Player)
	$PauseMenu.quit_to_menu.connect(_on_quit_to_menu)

	if play_intro and has_node("IntroCutscene"):
		_start_intro()


func _start_intro() -> void:
	var cutscene: Node = $IntroCutscene
	# Bekukan pemain dan sembunyikan HUD selama cutscene.
	$Player.set_physics_process(false)
	$Player.set_process_unhandled_input(false)
	$HUD.visible = false
	$PauseMenu.process_mode = Node.PROCESS_MODE_DISABLED
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	cutscene.motion_scale = 0.0 if Settings.reduce_motion else 1.0
	cutscene.finished.connect(_on_intro_finished)
	cutscene.play()


func _on_intro_finished() -> void:
	$HUD.visible = true
	$PauseMenu.process_mode = Node.PROCESS_MODE_ALWAYS
	$Player.set_physics_process(true)
	$Player.set_process_unhandled_input(true)
	$Player.reset_sprint_state()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(_delta: float) -> void:
	# Browser melepas pointer lock saat ESC; buka jeda agar mouse tidak hilang diam-diam.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_was_captured = true
	elif _was_captured and not get_tree().paused:
		_was_captured = false
		$PauseMenu.set_paused(true)


func _unhandled_input(event: InputEvent) -> void:
	# Browser menolak pointer lock tanpa klik; tangkap mouse pada klik pertama.
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not get_tree().paused:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_quit_to_menu() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
