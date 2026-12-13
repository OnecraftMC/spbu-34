extends Node

## Penyimpanan inventaris bergaya Resident Evil: grid slot terbatas,
## tumpukan untuk item konsumab, dan sinyal perubahan untuk UI.

signal changed
signal item_added(id: StringName, quantity: int)

const ItemData = preload("res://scripts/item_data.gd")
const ItemDB = preload("res://scripts/item_db.gd")

const SLOT_COUNT := 30

var slots: Array = []


func _ready() -> void:
	_register_input()
	_clear_slots()


## Daftarkan aksi input saat runtime supaya proyek tetap jalan tanpa
## menyunting InputMap di project.godot.
func _register_input() -> void:
	_add_action(&"inventory", [KEY_TAB, KEY_I])
	_add_action(&"interact", [KEY_E])


func _add_action(action: StringName, keys: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)


func _clear_slots() -> void:
	slots.clear()
	slots.resize(SLOT_COUNT)


func clear() -> void:
	_clear_slots()
	changed.emit()


## Menambah item; mengembalikan sisa yang tidak muat.
func add_item(id: StringName, quantity: int = 1) -> int:
	var data := ItemDB.get_item(id)
	if data == null or quantity <= 0:
		return quantity

	var remaining := quantity
	if data.stackable:
		for i in SLOT_COUNT:
			var slot = slots[i]
			if slot == null or StringName(slot["id"]) != id:
				continue
			var space: int = data.max_stack - int(slot["qty"])
			if space <= 0:
				continue
			var moved: int = mini(space, remaining)
			slot["qty"] = int(slot["qty"]) + moved
			remaining -= moved
			if remaining <= 0:
				break

	while remaining > 0:
		var index := _find_empty()
		if index < 0:
			break
		var moved: int = mini(data.max_stack if data.stackable else 1, remaining)
		slots[index] = {"id": id, "qty": moved}
		remaining -= moved

	var added := quantity - remaining
	if added > 0:
		changed.emit()
		item_added.emit(id, added)
	return remaining


func remove_at(index: int, quantity: int = 1) -> bool:
	if index < 0 or index >= SLOT_COUNT:
		return false
	var slot = slots[index]
	if slot == null:
		return false
	slot["qty"] = int(slot["qty"]) - quantity
	if int(slot["qty"]) <= 0:
		slots[index] = null
	changed.emit()
	return true


func remove_item(id: StringName, quantity: int = 1) -> bool:
	var remaining := quantity
	for i in SLOT_COUNT:
		var slot = slots[i]
		if slot == null or StringName(slot["id"]) != id:
			continue
		var take: int = mini(int(slot["qty"]), remaining)
		slot["qty"] = int(slot["qty"]) - take
		remaining -= take
		if int(slot["qty"]) <= 0:
			slots[i] = null
		if remaining <= 0:
			changed.emit()
			return true
	if remaining < quantity:
		changed.emit()
	return remaining <= 0


func count_item(id: StringName) -> int:
	var total := 0
	for slot in slots:
		if slot != null and StringName(slot["id"]) == id:
			total += int(slot["qty"])
	return total


func has_item(id: StringName) -> bool:
	return count_item(id) > 0


func get_item_at(index: int) -> ItemData:
	if index < 0 or index >= SLOT_COUNT:
		return null
	var slot = slots[index]
	if slot == null:
		return null
	return ItemDB.get_item(StringName(slot["id"]))


func get_qty_at(index: int) -> int:
	if index < 0 or index >= SLOT_COUNT:
		return 0
	var slot = slots[index]
	if slot == null:
		return 0
	return int(slot["qty"])


func used_slot_count() -> int:
	var total := 0
	for slot in slots:
		if slot != null:
			total += 1
	return total


func serialize() -> Array:
	var copy: Array = []
	for slot in slots:
		if slot == null:
			copy.append(null)
		else:
			copy.append({"id": StringName(slot["id"]), "qty": int(slot["qty"])})
	return copy


func deserialize(data: Array) -> void:
	_clear_slots()
	for i in mini(data.size(), SLOT_COUNT):
		var entry = data[i]
		if entry is Dictionary and entry.has("id"):
			slots[i] = {"id": StringName(entry["id"]), "qty": maxi(int(entry.get("qty", 1)), 1)}
	changed.emit()


func _find_empty() -> int:
	for i in SLOT_COUNT:
		if slots[i] == null:
			return i
	return -1
