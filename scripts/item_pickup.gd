extends Area3D

## Item yang bisa diambil dari dunia dengan tombol E.
## Model dan ikonnya dibuat dari ItemDB/ItemModelFactory.

@export var item_id: StringName = &"baterai"
@export var quantity := 1
## Item yang baru dibuang tidak bisa langsung diambil lagi selama durasi ini.
@export var pickup_delay := 0.0

const ItemData = preload("res://scripts/item_data.gd")
const ItemDB = preload("res://scripts/item_db.gd")
const ItemModelFactory = preload("res://scripts/item_model_factory.gd")

var _player: Node3D = null
var _visual: Node3D = null
var _time := 0.0
var _pickup_ready_at := 0.0


func _ready() -> void:
	add_to_group("pickup")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_build_visual()
	if pickup_delay > 0.0:
		_pickup_ready_at = Time.get_ticks_msec() + int(pickup_delay * 1000.0)


func _process(delta: float) -> void:
	_time += delta
	if _visual != null:
		_visual.rotation.y += delta * 0.8
		_visual.position.y = 0.32 + sin(_time * 1.8) * 0.04


func _build_visual() -> void:
	var data := ItemDB.get_item(item_id)
	if data == null:
		return
	_visual = Node3D.new()
	_visual.position = Vector3(0, 0.32, 0)
	_visual.scale = Vector3.ONE * 0.45
	_visual.add_child(ItemModelFactory.build(data.model_kind))
	add_child(_visual)

	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 0.35, 0)
	glow.light_color = Color(0.95, 0.82, 0.55)
	glow.light_energy = 0.3
	glow.omni_range = 1.4
	add_child(glow)


func _unhandled_input(event: InputEvent) -> void:
	if _player == null:
		return
	if not event.is_action_pressed("interact"):
		return
	if Time.get_ticks_msec() < _pickup_ready_at:
		return
	if not _is_nearest():
		return
	get_viewport().set_input_as_handled()
	_collect()


func is_player_inside() -> bool:
	return _player != null


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	_player = body
	if Time.get_ticks_msec() >= _pickup_ready_at:
		_show_prompt()


func _on_body_exited(body: Node3D) -> void:
	if body != _player:
		return
	_player = null
	_hide_prompt()


func _show_prompt() -> void:
	var data := ItemDB.get_item(item_id)
	if data == null:
		return
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.show_interact(tr("[E] AMBIL %s") % tr(data.display_name).to_upper())
		hud.show_hint_once("interact", "[E] UNTUK BERINTERAKSI")


func _hide_prompt() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.hide_interact()


func _is_nearest() -> bool:
	if _player == null:
		return false
	var best: Node3D = self
	var best_distance := global_position.distance_to(_player.global_position)
	for other in get_tree().get_nodes_in_group("pickup"):
		if other == self or not other.has_method("is_player_inside"):
			continue
		if not other.is_player_inside():
			continue
		var distance: float = (other as Node3D).global_position.distance_to(_player.global_position)
		if distance < best_distance:
			best = other
			best_distance = distance
	return best == self


func _collect() -> void:
	var data := ItemDB.get_item(item_id)
	if data == null:
		return

	# Senter bukan barang inventaris: langsung dipasang ke pemain.
	if data.type == ItemData.Type.TOOL:
		if not _collect_tool(data):
			_toast(tr("INVENTARIS PENUH"))
			return
		return

	var leftover := Inventory.add_item(item_id, quantity)
	if leftover > 0:
		_toast(tr("INVENTARIS PENUH"))
		return

	_toast(tr("DIAMBIL: %s") % tr(data.display_name))
	_hide_prompt()
	_player = null
	queue_free()

	_show_pickup_hint(data)

	if data.type == ItemData.Type.NOTE:
		var ui = get_tree().get_first_node_in_group("inventory_ui")
		if ui != null:
			ui.open_note_by_id(item_id)


## Pasang alat (mis. senter) ke pemain lalu hapus node pickup.
func _collect_tool(data: ItemData) -> bool:
	var player = _player
	if player == null:
		return false
	if data.id == &"senter":
		if player.has_method("equip_flashlight"):
			player.equip_flashlight()
	else:
		return false

	_toast(tr("SENTER DIDAPAT"))
	_hide_prompt()
	_player = null
	queue_free()
	return true


## Hint tutorial kontekstual saat item tertentu pertama kali diambil.
func _show_pickup_hint(data: ItemData) -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud == null:
		return
	match data.id:
		&"baterai":
			hud.show_hint_once("battery", "[TAB] BUKA RANSEL → PILIH BATERAI → GUNAKAN")
		&"catatan_penjaga", &"catatan_perawatan":
			hud.show_hint_once("note", "[TAB] UNTUK MEMBACA CATATAN")


func _toast(text: String) -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.show_toast(text)
