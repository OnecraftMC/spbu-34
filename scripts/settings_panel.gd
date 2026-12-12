extends Control

## Panel pengaturan yang dipakai di menu utama dan menu jeda.

signal closed

@onready var preset_option: OptionButton = %PresetOption
@onready var shadow_option: OptionButton = %ShadowOption
@onready var detail_option: OptionButton = %DetailOption
@onready var distance_option: OptionButton = %DistanceOption
@onready var sensitivity_slider: HSlider = %SensitivitySlider
@onready var sensitivity_value: Label = %SensitivityValue
@onready var master_slider: HSlider = %MasterSlider
@onready var master_value: Label = %MasterValue
@onready var music_slider: HSlider = %MusicSlider
@onready var music_value: Label = %MusicValue
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sfx_value: Label = %SfxValue
@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var language_option: OptionButton = %LanguageOption
@onready var brightness_slider: HSlider = %BrightnessSlider
@onready var brightness_value: Label = %BrightnessValue
@onready var fov_slider: HSlider = %FovSlider
@onready var fov_value: Label = %FovValue
@onready var invert_check: CheckButton = %InvertCheck
@onready var motion_check: CheckButton = %MotionCheck
@onready var sprint_option: OptionButton = %SprintOption

var _syncing := false


func _ready() -> void:
	hide()
	add_to_group("retranslate")
	_fill_options()
	_sync_controls()
	preset_option.item_selected.connect(_on_preset_selected)
	shadow_option.item_selected.connect(_on_shadow_selected)
	detail_option.item_selected.connect(_on_detail_selected)
	distance_option.item_selected.connect(_on_distance_selected)
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	language_option.item_selected.connect(_on_language_selected)
	brightness_slider.value_changed.connect(_on_brightness_changed)
	fov_slider.value_changed.connect(_on_fov_changed)
	invert_check.toggled.connect(_on_invert_toggled)
	motion_check.toggled.connect(_on_motion_toggled)
	sprint_option.item_selected.connect(_on_sprint_mode_selected)
	visibility_changed.connect(_on_visibility_changed)


## Isi ulang teks opsi setelah bahasa berganti.
func on_retranslate() -> void:
	_fill_options()
	_sync_controls()


func _fill_options() -> void:
	preset_option.clear()
	for preset in Settings.PRESET_ORDER:
		preset_option.add_item(tr(Settings.PRESET_NAMES[preset]))

	shadow_option.clear()
	for option_name in Settings.SHADOW_NAMES:
		shadow_option.add_item(tr(option_name))

	detail_option.clear()
	for option_name in Settings.DETAIL_NAMES:
		detail_option.add_item(tr(option_name))

	distance_option.clear()
	for option_name in Settings.DISTANCE_NAMES:
		distance_option.add_item(tr(option_name))

	language_option.clear()
	language_option.add_item("Bahasa Indonesia", 0)
	language_option.add_item("English", 1)

	sprint_option.clear()
	sprint_option.add_item(tr("Tahan"), 0)
	sprint_option.add_item(tr("Toggle"), 1)


func _sync_controls() -> void:
	_syncing = true
	preset_option.select(maxi(0, Settings.PRESET_ORDER.find(Settings.graphics_preset)))
	shadow_option.select(Settings.shadow_quality)
	detail_option.select(Settings.object_detail)
	distance_option.select(Settings.render_distance)
	sensitivity_slider.value = Settings.mouse_sensitivity
	master_slider.value = Settings.master_volume
	music_slider.value = Settings.music_volume
	sfx_slider.value = Settings.sfx_volume
	fullscreen_check.button_pressed = Settings.fullscreen
	language_option.select(0 if Settings.language == "id" else 1)
	brightness_slider.value = Settings.brightness
	fov_slider.value = Settings.fov_override
	invert_check.button_pressed = Settings.invert_y
	motion_check.button_pressed = Settings.reduce_motion
	sprint_option.select(0 if Settings.sprint_mode == "hold" else 1)
	_syncing = false
	_refresh_labels()


func _sync_preset_only() -> void:
	_syncing = true
	preset_option.select(maxi(0, Settings.PRESET_ORDER.find(Settings.graphics_preset)))
	_syncing = false


func _on_preset_selected(index: int) -> void:
	if _syncing:
		return
	var preset: String = Settings.PRESET_ORDER[clampi(index, 0, Settings.PRESET_ORDER.size() - 1)]
	Settings.set_graphics_preset(preset)
	_sync_controls()


func _on_shadow_selected(index: int) -> void:
	if _syncing:
		return
	Settings.set_graphics_option("shadow", index)
	_sync_preset_only()


func _on_detail_selected(index: int) -> void:
	if _syncing:
		return
	Settings.set_graphics_option("detail", index)
	_sync_preset_only()


func _on_distance_selected(index: int) -> void:
	if _syncing:
		return
	Settings.set_graphics_option("distance", index)
	_sync_preset_only()


func _on_sensitivity_changed(value: float) -> void:
	if _syncing:
		return
	Settings.mouse_sensitivity = value
	_refresh_labels()


func _on_master_changed(value: float) -> void:
	if _syncing:
		return
	Settings.master_volume = value
	Settings.apply_audio()
	_refresh_labels()


func _on_music_changed(value: float) -> void:
	if _syncing:
		return
	Settings.music_volume = value
	Settings.apply_audio()
	_refresh_labels()


func _on_sfx_changed(value: float) -> void:
	if _syncing:
		return
	Settings.sfx_volume = value
	Settings.apply_audio()
	_refresh_labels()


func _on_fullscreen_toggled(pressed: bool) -> void:
	if _syncing:
		return
	Settings.fullscreen = pressed
	Settings.apply_video()


func _on_language_selected(index: int) -> void:
	if _syncing:
		return
	Settings.language = "id" if index == 0 else "en"
	Settings.apply_language()
	# retranslate() memanggil on_retranslate() pada panel ini, yang sudah
	# mengisi ulang opsi dan menyinkronkan kontrol.
	Settings.retranslate()


func _on_brightness_changed(value: float) -> void:
	if _syncing:
		return
	Settings.brightness = value
	PS1Post.set_brightness(value)
	_refresh_labels()


func _on_fov_changed(value: float) -> void:
	if _syncing:
		return
	Settings.fov_override = value
	Settings.apply_graphics()
	_refresh_labels()


func _on_invert_toggled(pressed: bool) -> void:
	if _syncing:
		return
	Settings.invert_y = pressed


func _on_motion_toggled(pressed: bool) -> void:
	if _syncing:
		return
	Settings.reduce_motion = pressed


func _on_sprint_mode_selected(index: int) -> void:
	if _syncing:
		return
	Settings.sprint_mode = "hold" if index == 0 else "toggle"


func _on_visibility_changed() -> void:
	if visible:
		_sync_controls()


func _on_back_pressed() -> void:
	Settings.save_settings()
	hide()
	closed.emit()


func _refresh_labels() -> void:
	sensitivity_value.text = "%.2fx" % sensitivity_slider.value
	master_value.text = "%d%%" % roundi(master_slider.value * 100.0)
	music_value.text = "%d%%" % roundi(music_slider.value * 100.0)
	sfx_value.text = "%d%%" % roundi(sfx_slider.value * 100.0)
	brightness_value.text = "%d%%" % roundi(brightness_slider.value * 100.0)
	fov_value.text = "%d" % roundi(fov_slider.value)
