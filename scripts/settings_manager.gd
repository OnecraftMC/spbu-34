extends Node

## Menyimpan dan menerapkan pengaturan pemain: grafis, audio, dan kontrol.

const SETTINGS_PATH := "user://settings.cfg"
const I18N := preload("res://scripts/i18n.gd")

const PRESET_LOW := "low"
const PRESET_MEDIUM := "medium"
const PRESET_HIGH := "high"
const PRESET_CUSTOM := "custom"

const PRESET_ORDER := [PRESET_LOW, PRESET_MEDIUM, PRESET_HIGH, PRESET_CUSTOM]
const PRESET_NAMES := {
	PRESET_LOW: "Rendah",
	PRESET_MEDIUM: "Sedang",
	PRESET_HIGH: "Tinggi",
	PRESET_CUSTOM: "Kustom",
}

const SHADOW_NAMES := ["Mati", "Rendah", "Sedang", "Tinggi"]
const DETAIL_NAMES := ["Rendah", "Sedang", "Tinggi"]
const DISTANCE_NAMES := ["Dekat", "Sedang", "Jauh"]

## Kualitas bayangan: ukuran atlas, kualitas filter lunak, dan status nyala.
const SHADOW_SETTINGS := {
	0: {"atlas": 1024, "filter": 0, "enabled": false},
	1: {"atlas": 1024, "filter": 1, "enabled": true},
	2: {"atlas": 2048, "filter": 3, "enabled": true},
	3: {"atlas": 4096, "filter": 4, "enabled": true},
}

## Detail objek: skala render, MSAA, ambang LOD mesh, dan kerapatan segmen CSG.
const DETAIL_SETTINGS := {
	0: {"scale": 0.75, "msaa": 0, "lod": 2.0, "segments": 0.5},
	1: {"scale": 1.0, "msaa": 1, "lod": 1.0, "segments": 1.0},
	2: {"scale": 1.0, "msaa": 2, "lod": 0.4, "segments": 1.0},
}

## Jarak render: camera.far, jarak bayangan matahari, dan kabut.
const DISTANCE_SETTINGS := {
	0: {"far": 55.0, "shadow": 35.0, "fog": 0.05},
	1: {"far": 95.0, "shadow": 70.0, "fog": 0.03},
	2: {"far": 150.0, "shadow": 110.0, "fog": 0.022},
}

## Preset grafis; nilainya menunjuk ke indeks tabel di atas.
const PRESETS := {
	PRESET_LOW: {"shadow": 0, "detail": 0, "distance": 0},
	PRESET_MEDIUM: {"shadow": 2, "detail": 1, "distance": 1},
	PRESET_HIGH: {"shadow": 3, "detail": 2, "distance": 2},
}

var graphics_preset := PRESET_MEDIUM
var shadow_quality := 2
var object_detail := 1
var render_distance := 1

var mouse_sensitivity := 1.0
var master_volume := 0.8
var music_volume := 0.7
var sfx_volume := 0.8
var fullscreen := false

## Bahasa aktif: "id" (Indonesia) atau "en" (Inggris).
var language := "id"
## Hint tutorial yang sudah pernah tampil; tidak diulang di sesi berikutnya.
var seen_hints: Array = []

## Aksesibilitas.
var brightness := 1.0
var fov_override := 0.0
var invert_y := false
var reduce_motion := false
## "hold" (tahan Shift) atau "toggle".
var sprint_mode := "hold"


func _ready() -> void:
	load_settings()
	apply_all()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	graphics_preset = str(config.get_value("graphics", "preset", graphics_preset))
	shadow_quality = clampi(int(config.get_value("graphics", "shadow_quality", shadow_quality)), 0, 3)
	object_detail = clampi(int(config.get_value("graphics", "object_detail", object_detail)), 0, 2)
	render_distance = clampi(int(config.get_value("graphics", "render_distance", render_distance)), 0, 2)
	mouse_sensitivity = float(config.get_value("input", "mouse_sensitivity", mouse_sensitivity))
	master_volume = float(config.get_value("audio", "master_volume", master_volume))
	music_volume = float(config.get_value("audio", "music_volume", music_volume))
	sfx_volume = float(config.get_value("audio", "sfx_volume", sfx_volume))
	fullscreen = bool(config.get_value("video", "fullscreen", fullscreen))

	language = str(config.get_value("general", "language", language))
	if language != "en":
		language = "id"
	seen_hints = config.get_value("general", "seen_hints", seen_hints)
	if not (seen_hints is Array):
		seen_hints = []

	brightness = clampf(float(config.get_value("accessibility", "brightness", brightness)), 0.6, 1.6)
	fov_override = clampf(float(config.get_value("accessibility", "fov", fov_override)), 0.0, 30.0)
	invert_y = bool(config.get_value("accessibility", "invert_y", invert_y))
	reduce_motion = bool(config.get_value("accessibility", "reduce_motion", reduce_motion))
	sprint_mode = str(config.get_value("accessibility", "sprint_mode", sprint_mode))
	if sprint_mode != "toggle":
		sprint_mode = "hold"

	if graphics_preset != PRESET_CUSTOM and PRESETS.has(graphics_preset):
		var values: Dictionary = PRESETS[graphics_preset]
		shadow_quality = int(values["shadow"])
		object_detail = int(values["detail"])
		render_distance = int(values["distance"])
	elif not PRESET_ORDER.has(graphics_preset):
		graphics_preset = PRESET_MEDIUM


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("graphics", "preset", graphics_preset)
	config.set_value("graphics", "shadow_quality", shadow_quality)
	config.set_value("graphics", "object_detail", object_detail)
	config.set_value("graphics", "render_distance", render_distance)
	config.set_value("input", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("general", "language", language)
	config.set_value("general", "seen_hints", seen_hints)
	config.set_value("accessibility", "brightness", brightness)
	config.set_value("accessibility", "fov", fov_override)
	config.set_value("accessibility", "invert_y", invert_y)
	config.set_value("accessibility", "reduce_motion", reduce_motion)
	config.set_value("accessibility", "sprint_mode", sprint_mode)
	config.save(SETTINGS_PATH)


## Tandai hint sudah dilihat; mengembalikan true bila ini pertama kalinya.
func mark_hint_seen(key: String) -> bool:
	if seen_hints.has(key):
		return false
	seen_hints.append(key)
	return true


func apply_language() -> void:
	I18N.apply(language)


## Terapkan ulang teks UI yang dibangun dari script setelah bahasa berganti.
func retranslate() -> void:
	get_tree().call_group("retranslate", "on_retranslate")


func apply_all() -> void:
	apply_language()
	apply_audio()
	apply_graphics()
	apply_video()


## Pilih preset grafis. Preset kustom mempertahankan nilai yang sedang dipakai.
func set_graphics_preset(preset: String) -> void:
	if not PRESET_ORDER.has(preset):
		preset = PRESET_MEDIUM
	graphics_preset = preset
	if preset != PRESET_CUSTOM:
		var values: Dictionary = PRESETS[preset]
		shadow_quality = int(values["shadow"])
		object_detail = int(values["detail"])
		render_distance = int(values["distance"])
	apply_graphics()


## Ubah satu sub-pengaturan grafis; preset otomatis menjadi kustom.
func set_graphics_option(key: String, value: int) -> void:
	match key:
		"shadow":
			shadow_quality = clampi(value, 0, 3)
		"detail":
			object_detail = clampi(value, 0, 2)
		"distance":
			render_distance = clampi(value, 0, 2)
		_:
			return
	graphics_preset = PRESET_CUSTOM
	apply_graphics()


func apply_audio() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		index = AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, "Master")
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)))


func apply_video() -> void:
	# Browser mengelola ukuran jendela sendiri; window_set_mode tidak berlaku di web.
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return
	var is_fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if fullscreen and not is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and is_fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func apply_graphics() -> void:
	var shadow: Dictionary = SHADOW_SETTINGS[clampi(shadow_quality, 0, 3)]
	var detail: Dictionary = DETAIL_SETTINGS[clampi(object_detail, 0, 2)]
	var distance: Dictionary = DISTANCE_SETTINGS[clampi(render_distance, 0, 2)]

	# PS1Post bisa belum siap bila Settings menginisialisasi lebih dulu.
	var post := get_node_or_null("/root/PS1Post")
	if post != null and post.has_method("set_brightness"):
		post.set_brightness(brightness)

	var viewport := get_viewport()
	if viewport != null:
		viewport.scaling_3d_scale = detail["scale"]
		viewport.msaa_3d = detail["msaa"]
		viewport.mesh_lod_threshold = detail["lod"]
		viewport.positional_shadow_atlas_size = shadow["atlas"]

	if DisplayServer.get_name() != "headless":
		RenderingServer.directional_shadow_atlas_set_size(shadow["atlas"], false)
		_apply_shadow_filter(shadow["filter"])

	var tree := get_tree()
	if tree == null:
		return
	var scene := tree.current_scene
	if scene != null:
		_apply_scene(scene, shadow, detail, distance)


func _apply_shadow_filter(quality: int) -> void:
	if RenderingServer.has_method("directional_soft_shadow_filter_set_quality"):
		RenderingServer.directional_soft_shadow_filter_set_quality(quality)
	if RenderingServer.has_method("positional_soft_shadow_filter_set_quality"):
		RenderingServer.positional_soft_shadow_filter_set_quality(quality)


func _apply_scene(node: Node, shadow: Dictionary, detail: Dictionary, distance: Dictionary) -> void:
	if node is Camera3D:
		(node as Camera3D).far = distance["far"]
	elif node is DirectionalLight3D:
		var sun := node as DirectionalLight3D
		sun.shadow_enabled = shadow["enabled"]
		sun.directional_shadow_max_distance = distance["shadow"]
	elif node is Light3D:
		(node as Light3D).shadow_enabled = shadow["enabled"]
	elif node is WorldEnvironment:
		var world := (node as WorldEnvironment).environment
		if world != null:
			world.fog_density = distance["fog"]

	_apply_geometry_detail(node, detail["segments"])
	for child in node.get_children():
		_apply_scene(child, shadow, detail, distance)


## CSG membangun geometri sendiri, jadi detail objek diatur lewat jumlah segmen.
func _apply_geometry_detail(node: Node, factor: float) -> void:
	if node is CSGCylinder3D:
		var cylinder := node as CSGCylinder3D
		if not cylinder.has_meta("base_sides"):
			cylinder.set_meta("base_sides", cylinder.sides)
		var sides := maxi(4, roundi(int(cylinder.get_meta("base_sides")) * factor))
		if cylinder.sides != sides:
			cylinder.sides = sides
	elif node is CSGSphere3D:
		var sphere := node as CSGSphere3D
		if not sphere.has_meta("base_radial"):
			sphere.set_meta("base_radial", sphere.radial_segments)
			sphere.set_meta("base_rings", sphere.rings)
		var radial := maxi(4, roundi(int(sphere.get_meta("base_radial")) * factor))
		var rings := maxi(2, roundi(int(sphere.get_meta("base_rings")) * factor))
		if sphere.radial_segments != radial:
			sphere.radial_segments = radial
		if sphere.rings != rings:
			sphere.rings = rings
