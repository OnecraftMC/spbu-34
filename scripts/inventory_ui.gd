extends CanvasLayer

## Inventaris, inspeksi item 3D, dan pembaca catatan bergaya Resident Evil.
## Satu CanvasLayer menampung tiga panel agar perpindahan state dan input
## tetap terkendali saat tree di-pause.

enum State { CLOSED, GRID, INSPECT, NOTE }

const SLOT_COLUMNS := 6
const SLOT_COUNT := 30
const NOTE_CHARS_PER_SECOND := 55.0

const PICKUP_SCENE := preload("res://scenes/item_pickup.tscn")
const DROP_DISTANCE := 1.15
const DROP_PICKUP_DELAY := 1.2

const ItemData = preload("res://scripts/item_data.gd")
const ItemDB = preload("res://scripts/item_db.gd")
const ItemModelFactory = preload("res://scripts/item_model_factory.gd")

@onready var panel: PanelContainer = %Panel
@onready var grid: GridContainer = %Grid
@onready var capacity: Label = %Capacity
@onready var item_name: Label = %ItemName
@onready var item_type: Label = %ItemType
@onready var item_qty: Label = %ItemQty
@onready var item_desc: Label = %ItemDesc
@onready var item_icon: TextureRect = %ItemIcon
@onready var battery_bar: ProgressBar = %BatteryBar
@onready var battery_value: Label = %BatteryValue
@onready var main_count: Label = %MainCount
@onready var map_count: Label = %MapCount
@onready var note_count: Label = %NoteCount
@onready var inspect_btn: Button = %InspectBtn
@onready var use_btn: Button = %UseBtn
@onready var read_btn: Button = %ReadBtn
@onready var drop_btn: Button = %DropBtn

@onready var inspect_panel: PanelContainer = %InspectPanel
@onready var inspect_viewport: SubViewport = %InspectViewport
@onready var inspect_view: TextureRect = %InspectView
@onready var inspect_name: Label = %InspectName
@onready var inspect_type: Label = %InspectType
@onready var inspect_desc: Label = %InspectDesc
@onready var inspect_read_btn: Button = %InspectReadBtn
@onready var inspect_back_btn: Button = %InspectBackBtn

@onready var note_panel: PanelContainer = %NotePanel
@onready var note_title: Label = %NoteTitle
@onready var note_page: Label = %NotePage
@onready var note_body: Label = %NoteBody
@onready var note_prev: Button = %NotePrev
@onready var note_next: Button = %NoteNext
@onready var paper: PanelContainer = %Paper

var _state: int = State.CLOSED
var _cursor := 0

var _slot_buttons: Array[Button] = []
var _slot_icons: Array[TextureRect] = []
var _slot_qty: Array[Label] = []

var _last_click_index := -1
var _last_click_time := 0

var _model_pivot: Node3D
var _current_model: Node3D
var _cam: Camera3D
var _inspect_data: ItemData
var _zoom := 2.4
var _dragging := false

var _note_pages: PackedStringArray = PackedStringArray()
var _note_page := 0
var _note_progress := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	add_to_group("inventory_ui")
	add_to_group("retranslate")
	_build_grid()
	_setup_inspect()
	_setup_paper()
	Inventory.changed.connect(_refresh)

	inspect_btn.pressed.connect(_on_inspect_pressed)
	use_btn.pressed.connect(_use_selected)
	read_btn.pressed.connect(_on_read_pressed)
	drop_btn.pressed.connect(_drop_selected)
	inspect_read_btn.pressed.connect(_on_read_pressed)
	inspect_back_btn.pressed.connect(_back_to_grid)
	note_prev.pressed.connect(_previous_note)
	note_next.pressed.connect(_advance_note)

	panel.hide()
	inspect_panel.hide()
	note_panel.hide()


## Segarkan teks yang dibangun dari script setelah bahasa berganti.
func on_retranslate() -> void:
	if _state != State.CLOSED:
		_refresh()


func _process(delta: float) -> void:
	if _state == State.NOTE:
		var total := note_body.get_total_character_count()
		if note_body.visible_characters >= 0 and note_body.visible_characters < total:
			_note_progress += delta * NOTE_CHARS_PER_SECOND
			note_body.visible_characters = mini(int(_note_progress), total)
	elif _state == State.INSPECT:
		if not _dragging and _model_pivot != null:
			_model_pivot.rotation.y += delta * 0.35
		if _cam != null:
			_cam.position.z = lerpf(_cam.position.z, _zoom, 1.0 - exp(-8.0 * delta))


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if _state == State.CLOSED:
			if not get_tree().paused:
				open_inventory()
		elif _state == State.GRID:
			close_inventory()
		else:
			_back_to_grid()
		get_viewport().set_input_as_handled()
		return

	if _state == State.CLOSED:
		return

	if event.is_action_pressed("pause"):
		if _state == State.GRID:
			close_inventory()
		else:
			_back_to_grid()
		get_viewport().set_input_as_handled()
		return

	match _state:
		State.GRID:
			_grid_input(event)
		State.INSPECT:
			_inspect_input(event)
		State.NOTE:
			_note_input(event)


func open_inventory() -> void:
	if _state != State.CLOSED or get_tree().paused:
		return
	_state = State.GRID
	visible = true
	panel.show()
	inspect_panel.hide()
	note_panel.hide()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh()
	var index := _first_nonempty()
	_select(maxi(index, 0))


func close_inventory() -> void:
	if _state == State.CLOSED:
		return
	_state = State.CLOSED
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	get_viewport().gui_release_focus()
	var player = _get_player()
	if player != null and player.has_method("reset_sprint_state"):
		player.reset_sprint_state()


## Dipakai pickup catatan agar pembaca langsung terbuka setelah diambil.
func open_note_by_id(id: StringName) -> void:
	var data := ItemDB.get_item(id)
	if data == null or data.type != ItemData.Type.NOTE:
		return
	if _state == State.CLOSED:
		open_inventory()
	if _state == State.CLOSED:
		return
	_open_note(data)


func _build_grid() -> void:
	grid.columns = SLOT_COLUMNS

	var slot_normal := StyleBoxFlat.new()
	slot_normal.bg_color = Color(0.054902, 0.0588235, 0.0666667, 0.9)
	slot_normal.border_color = Color(0.168627, 0.168627, 0.176471, 0.9)
	slot_normal.set_border_width_all(1)

	var slot_hover := StyleBoxFlat.new()
	slot_hover.bg_color = Color(0.101961, 0.0941176, 0.0705882, 0.95)
	slot_hover.border_color = Color(0.717647, 0.6, 0.301961, 1)
	slot_hover.set_border_width_all(1)

	var slot_focus := StyleBoxFlat.new()
	slot_focus.bg_color = Color(0, 0, 0, 0)
	slot_focus.border_color = Color(0.854902, 0.72549, 0.352941, 1)
	slot_focus.set_border_width_all(1)

	for i in SLOT_COUNT:
		var button := Button.new()
		button.custom_minimum_size = Vector2(20, 20)
		button.focus_mode = Control.FOCUS_ALL
		button.add_theme_stylebox_override("normal", slot_normal)
		button.add_theme_stylebox_override("hover", slot_hover)
		button.add_theme_stylebox_override("pressed", slot_hover)
		button.add_theme_stylebox_override("focus", slot_focus)
		button.pressed.connect(_on_slot_pressed.bind(i))
		button.focus_entered.connect(_on_slot_focused.bind(i))

		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 2.0
		icon.offset_top = 2.0
		icon.offset_right = -2.0
		icon.offset_bottom = -2.0

		var qty := Label.new()
		qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qty.add_theme_font_size_override("font_size", 5)
		qty.add_theme_color_override("font_color", Color(0.96, 0.9, 0.68))
		qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		button.add_child(qty)
		qty.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		qty.offset_left = -11.0
		qty.offset_top = -8.0
		qty.offset_right = -1.0
		qty.offset_bottom = -1.0

		grid.add_child(button)
		_slot_buttons.append(button)
		_slot_icons.append(icon)
		_slot_qty.append(qty)


func _setup_inspect() -> void:
	_model_pivot = Node3D.new()
	inspect_viewport.add_child(_model_pivot)

	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.018, 0.022, 0.028)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.45, 0.52)
	env.ambient_light_energy = 0.9
	world.environment = env
	inspect_viewport.add_child(world)

	_cam = Camera3D.new()
	_cam.position = Vector3(0, 0.08, _zoom)
	_cam.fov = 35.0
	inspect_viewport.add_child(_cam)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-38, 32, 0)
	key_light.light_energy = 1.5
	inspect_viewport.add_child(key_light)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.2, 0.8, 1.6)
	fill.light_color = Color(0.72, 0.78, 0.9)
	fill.light_energy = 0.9
	fill.omni_range = 6.0
	inspect_viewport.add_child(fill)

	inspect_view.texture = inspect_viewport.get_texture()
	inspect_view.gui_input.connect(_on_inspect_gui_input)


func _setup_paper() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.78, 0.74, 0.62)
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.32, 0.28, 0.2)
	style.content_margin_left = 7.0
	style.content_margin_top = 6.0
	style.content_margin_right = 7.0
	style.content_margin_bottom = 6.0
	paper.add_theme_stylebox_override("panel", style)
	note_body.add_theme_color_override("font_color", Color(0.16, 0.13, 0.09))


func _refresh() -> void:
	for i in SLOT_COUNT:
		var data := Inventory.get_item_at(i)
		var qty := Inventory.get_qty_at(i)
		if data == null:
			_slot_icons[i].texture = null
			_slot_qty[i].text = ""
			_slot_buttons[i].tooltip_text = ""
		else:
			_slot_icons[i].texture = data.icon
			_slot_qty[i].text = str(qty) if qty > 1 else ""
			_slot_buttons[i].tooltip_text = tr(data.display_name)
	capacity.text = tr("SLOT %02d / %d") % [Inventory.used_slot_count(), SLOT_COUNT]
	_refresh_counts()
	_refresh_battery()
	_refresh_detail()


## Jumlah item per kantong; PETA menghitung item kunci dan CATATAN menghitung catatan.
func _refresh_counts() -> void:
	var total := 0
	var maps := 0
	var notes := 0
	for i in SLOT_COUNT:
		var data := Inventory.get_item_at(i)
		if data == null:
			continue
		total += 1
		if data.type == ItemData.Type.KEY:
			maps += 1
		elif data.type == ItemData.Type.NOTE:
			notes += 1
	main_count.text = "%02d" % total
	map_count.text = "%02d" % maps
	note_count.text = "%02d" % notes


func _refresh_battery() -> void:
	var flashlight = _get_flashlight()
	if flashlight == null:
		return
	var percent := clampf(flashlight.battery / flashlight.battery_max * 100.0, 0.0, 100.0)
	battery_bar.value = percent
	battery_value.text = "%d%%" % roundi(percent)


func _refresh_detail() -> void:
	var data := Inventory.get_item_at(_cursor)
	if data == null:
		item_icon.texture = null
		item_name.text = "—"
		item_type.text = tr("SLOT KOSONG")
		item_qty.text = ""
		item_desc.text = tr("Tidak ada apa pun di sini.")
		inspect_btn.visible = false
		use_btn.visible = false
		read_btn.visible = false
		drop_btn.visible = false
		return

	item_icon.texture = data.icon
	item_name.text = tr(data.display_name)
	item_type.text = _type_label(data.type)
	item_qty.text = tr("JUMLAH: x%d") % Inventory.get_qty_at(_cursor) if data.stackable else ""
	item_desc.text = tr(data.description)
	inspect_btn.visible = data.inspectable
	use_btn.visible = data.type == ItemData.Type.CONSUMABLE
	read_btn.visible = data.type == ItemData.Type.NOTE
	drop_btn.visible = data.type == ItemData.Type.CONSUMABLE


func _type_label(type: int) -> String:
	match type:
		ItemData.Type.CONSUMABLE:
			return tr("KONSUMABEL")
		ItemData.Type.KEY:
			return tr("KUNCI")
		ItemData.Type.NOTE:
			return tr("CATATAN")
		ItemData.Type.TOOL:
			return tr("PERALATAN")
		_:
			return tr("BARANG PENTING")


func _select(index: int) -> void:
	if index < 0 or index >= SLOT_COUNT:
		return
	_cursor = index
	if _state == State.GRID and not _slot_buttons[index].has_focus():
		_slot_buttons[index].grab_focus()
	_refresh_detail()


func _on_slot_focused(index: int) -> void:
	if _state == State.GRID:
		_select(index)


func _on_slot_pressed(index: int) -> void:
	var now := Time.get_ticks_msec()
	if index == _last_click_index and now - _last_click_time <= 350:
		_last_click_index = -1
		_select(index)
		_primary_action()
		return
	_last_click_index = index
	_last_click_time = now
	_select(index)


func _primary_action() -> void:
	var data := Inventory.get_item_at(_cursor)
	if data == null:
		return
	if data.type == ItemData.Type.NOTE:
		_open_note(data)
	elif data.inspectable:
		_open_inspect(data)
	else:
		_use_selected()


func _on_inspect_pressed() -> void:
	var data := Inventory.get_item_at(_cursor)
	if data != null and data.inspectable:
		_open_inspect(data)


func _on_read_pressed() -> void:
	var data := _inspect_data
	if _state == State.GRID:
		data = Inventory.get_item_at(_cursor)
	if data != null and data.type == ItemData.Type.NOTE:
		_open_note(data)


func _use_selected() -> void:
	var data := Inventory.get_item_at(_cursor)
	if data == null:
		return
	if data.type == ItemData.Type.NOTE:
		_open_note(data)
		return

	if data.id == &"baterai":
		var flashlight = _get_flashlight()
		if flashlight == null:
			return
		if flashlight.battery >= flashlight.battery_max - 0.5:
			_toast(tr("SENTER MASIH PENUH"))
			return
		flashlight.add_battery(data.battery_amount)
	elif data.id == &"herbal":
		var player = _get_player()
		if player == null:
			return
		if player.stamina >= player.stamina_max - 0.5:
			_toast(tr("STAMINA MASIH PENUH"))
			return
		player.stamina = player.stamina_max
		player.exhausted = false
		player.emit_stamina()
	else:
		_toast(tr("TIDAK BISA DIPAKAI DI SINI"))
		return

	Inventory.remove_at(_cursor, 1)
	_toast(tr("DIPAKAI: %s") % tr(data.display_name))


func _drop_selected() -> void:
	var data := Inventory.get_item_at(_cursor)
	if data == null:
		return
	# Item alat (senter) tidak bisa dibuang.
	if data.type == ItemData.Type.TOOL:
		_toast(tr("TIDAK BISA DIPAKAI DI SINI"))
		return

	# Tahan Shift = buang seluruh tumpukan; tekan biasa = satu.
	var count := Inventory.get_qty_at(_cursor)
	if not Input.is_action_pressed("sprint"):
		count = 1

	_drop_item_to_world(data.id, count)
	Inventory.remove_at(_cursor, count)
	_toast(tr("DIBUANG: %s") % tr(data.display_name))


## Buat pickup baru di depan pemain dan jatuhkan ke lantai.
func _drop_item_to_world(id: StringName, quantity: int) -> void:
	var player: Node3D = _get_player()
	var scene := get_tree().current_scene
	if player == null or scene == null:
		return

	var forward: Vector3 = -player.global_transform.basis.z
	var target: Vector3 = player.global_position + forward * DROP_DISTANCE

	# Jangan menanam item di dalam dinding: raycast ke depan dari dada pemain.
	var space: PhysicsDirectSpaceState3D = player.get_world_3d().direct_space_state
	var from: Vector3 = player.global_position + Vector3(0, 1.2, 0)
	var to: Vector3 = from + forward * DROP_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if hit:
		target = (hit["position"] as Vector3) - forward * 0.3

	# Tempelkan ke lantai.
	var floor_from: Vector3 = target + Vector3(0, 2.0, 0)
	var floor_to: Vector3 = target - Vector3(0, 4.0, 0)
	var floor_query := PhysicsRayQueryParameters3D.create(floor_from, floor_to)
	floor_query.exclude = [player.get_rid()]
	var floor_hit: Dictionary = space.intersect_ray(floor_query)
	if floor_hit:
		target = (floor_hit["position"] as Vector3) + Vector3(0, 0.06, 0)

	var pickup := PICKUP_SCENE.instantiate()
	pickup.item_id = id
	pickup.quantity = quantity
	pickup.pickup_delay = DROP_PICKUP_DELAY
	scene.add_child(pickup)
	pickup.global_position = target


func _open_inspect(data: ItemData) -> void:
	_state = State.INSPECT
	panel.hide()
	note_panel.hide()
	inspect_panel.show()
	_inspect_data = data
	inspect_name.text = tr(data.display_name)
	inspect_type.text = _type_label(data.type)
	inspect_desc.text = tr(data.description)
	inspect_read_btn.visible = data.type == ItemData.Type.NOTE

	if _current_model != null:
		if is_instance_valid(_current_model):
			_model_pivot.remove_child(_current_model)
			_current_model.queue_free()
		_current_model = null
	_current_model = ItemModelFactory.build(data.model_kind)
	_model_pivot.add_child(_current_model)
	_model_pivot.rotation = Vector3.ZERO
	_zoom = 2.4
	_cam.position.z = _zoom
	_dragging = false
	get_viewport().gui_release_focus()


func _open_note(data: ItemData) -> void:
	_state = State.NOTE
	panel.hide()
	inspect_panel.hide()
	note_panel.show()
	_inspect_data = data
	_note_pages = data.pages
	if _note_pages.is_empty():
		_note_pages = PackedStringArray([data.description])
	_note_page = 0
	note_title.text = tr(data.display_name)
	_update_note_page()
	get_viewport().gui_release_focus()


func _update_note_page() -> void:
	_note_page = clampi(_note_page, 0, _note_pages.size() - 1)
	note_body.text = tr(_note_pages[_note_page])
	note_body.visible_characters = 0
	_note_progress = 0.0
	note_page.text = "%d/%d" % [_note_page + 1, _note_pages.size()]


func _advance_note() -> void:
	var total := note_body.get_total_character_count()
	if note_body.visible_characters >= 0 and note_body.visible_characters < total:
		note_body.visible_characters = -1
		_note_progress = float(total)
		return
	if _note_page < _note_pages.size() - 1:
		_note_page += 1
		_update_note_page()
	else:
		_back_to_grid()


func _previous_note() -> void:
	if _note_page > 0:
		_note_page -= 1
		_update_note_page()
	else:
		note_body.visible_characters = 0
		_note_progress = 0.0


func _grid_input(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		step = -1
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		step = 1
	elif event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up"):
		step = -SLOT_COLUMNS
	elif event.is_action_pressed("move_back") or event.is_action_pressed("ui_down"):
		step = SLOT_COLUMNS
	elif event.is_action_pressed("ui_accept"):
		_primary_action()
		get_viewport().set_input_as_handled()
		return
	else:
		return
	_select(clampi(_cursor + step, 0, SLOT_COUNT - 1))
	get_viewport().set_input_as_handled()


func _note_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right") or event.is_action_pressed("move_right") or event.is_action_pressed("ui_accept"):
		_advance_note()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
		_previous_note()
		get_viewport().set_input_as_handled()


func _inspect_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.physical_keycode == KEY_R:
			_model_pivot.rotation = Vector3.ZERO
			_zoom = 2.4
			get_viewport().set_input_as_handled()


func _on_inspect_gui_input(event: InputEvent) -> void:
	if _state != State.INSPECT:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = clampf(_zoom - 0.25, 1.5, 3.8)
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = clampf(_zoom + 0.25, 1.5, 3.8)
	elif event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		_model_pivot.rotation.y += motion.relative.x * 0.012
		_model_pivot.rotation.x = clampf(_model_pivot.rotation.x + motion.relative.y * 0.01, -1.2, 1.2)


func _back_to_grid() -> void:
	_state = State.GRID
	inspect_panel.hide()
	note_panel.hide()
	panel.show()
	_refresh()
	_select(_cursor)


func _first_nonempty() -> int:
	for i in SLOT_COUNT:
		if Inventory.get_item_at(i) != null:
			return i
	return -1


func _get_player():
	return get_tree().get_first_node_in_group("player")


func _get_flashlight():
	var player = _get_player()
	if player == null:
		return null
	return player.get_node_or_null("Head/Camera3D/Flashlight")


func _toast(text: String) -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.show_toast(text)
