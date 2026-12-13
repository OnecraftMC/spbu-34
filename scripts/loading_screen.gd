extends CanvasLayer

## Layar muat antara menu utama dan game.
## Memuat res://scenes/game.tscn di thread terpisah sambil menampilkan progres.

const TARGET_SCENE := "res://scenes/game.tscn"
const MIN_DISPLAY_TIME := 0.6
const STATUS_INTERVAL := 0.45

@onready var progress_bar: ProgressBar = $Center/Panel/Margin/VBox/ProgressBar
@onready var status_label: Label = $Center/Panel/Margin/VBox/Status

var _loading := false
var _failed := false
var _elapsed := 0.0
var _status_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	progress_bar.max_value = 100.0
	progress_bar.value = 0.0
	status_label.text = "Memuat game..."

	var err := ResourceLoader.load_threaded_request(TARGET_SCENE)
	if err != OK:
		_fail()
		return
	_loading = true


func _process(delta: float) -> void:
	if not _loading:
		return

	_elapsed += delta
	_status_timer -= delta
	if _status_timer <= 0.0:
		_status_timer = STATUS_INTERVAL
		status_label.text = _random_loading_text()

	var progress: Array = []
	var status := ResourceLoader.load_threaded_get_status(TARGET_SCENE, progress)

	match status:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if progress.size() > 0:
				var pct := clampf(float(progress[0]) * 100.0, 0.0, 100.0)
				progress_bar.value = maxf(progress_bar.value, pct)
		ResourceLoader.THREAD_LOAD_LOADED:
			progress_bar.value = 100.0
			if _elapsed >= MIN_DISPLAY_TIME:
				_finish()
		_:
			_fail()


func _unhandled_input(event: InputEvent) -> void:
	if _failed and event.is_action_pressed("pause"):
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _finish() -> void:
	_loading = false
	var scene := ResourceLoader.load_threaded_get(TARGET_SCENE)
	if scene is PackedScene:
		get_tree().change_scene_to_packed(scene)
	else:
		_fail()


func _fail() -> void:
	_loading = false
	_failed = true
	progress_bar.value = 0.0
	status_label.text = "Gagal memuat scene. Tekan ESC untuk kembali."


func _random_loading_text() -> String:
	var texts := [
		"Menyiapkan sensasi...",
		"Merapikan bayangan...",
		"Mengatur senter...",
		"Memasuki gedung...",
		"Siapkan sesuatu di dalam gelap...",
	]
	return texts[randi() % texts.size()]
