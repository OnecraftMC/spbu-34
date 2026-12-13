class_name ItemDB

## Katalog item. Dibangun sekali saat runtime supaya ikon dan model
## bisa dibuat prosedural tanpa file .tres terpisah.

static var _items: Dictionary = {}

const ItemData = preload("res://scripts/item_data.gd")
const IconFactory = preload("res://scripts/icon_factory.gd")


static func get_item(id: StringName) -> ItemData:
	_ensure()
	if not _items.has(id):
		return null
	return _items[id] as ItemData


static func all_ids() -> Array:
	_ensure()
	return _items.keys()


static func _new(id: StringName, display_name: String, type: ItemData.Type, model_kind: StringName, description: String) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.display_name = display_name
	item.type = type
	item.model_kind = model_kind
	item.description = description
	item.icon = IconFactory.make(model_kind)
	_items[id] = item
	return item


static func _ensure() -> void:
	if not _items.is_empty():
		return

	var battery := _new(
		&"baterai",
		"Baterai Cadangan",
		ItemData.Type.CONSUMABLE,
		&"battery",
		"Baterai alkaline setengah terisi.\nMengisi ulang senter sebesar 45%."
	)
	battery.stackable = true
	battery.max_stack = 4
	battery.battery_amount = 45.0

	var herb := _new(
		&"herbal",
		"Herbal Liar",
		ItemData.Type.CONSUMABLE,
		&"herb",
		"Daun yang tumbuh di sela beton.\nMengunyahnya memulihkan napas sepenuhnya."
	)
	herb.stackable = true
	herb.max_stack = 3
	herb.stamina_amount = 100.0

	var note_a := _new(
		&"catatan_penjaga",
		"Catatan Penjaga",
		ItemData.Type.NOTE,
		&"note",
		"Catatan bersampul kusam. Halaman pertama penuh coretan."
	)
	note_a.pages = PackedStringArray([
		"Malam ke-12.\n\nPompa utara berbunyi lagi. Bukan mesin. Sesuatu di dalam tangki mengetuk dari sisi lain dinding besi. Aku sudah mengurasnya dua kali. Selalu kosong.",
		"Kalau kau membaca ini, jangan biarkan lampu kanopi menyala terlalu lama. Mereka datang saat terang.\n\nBaterai di lemari counter. Ambil, lalu pergi sebelum jam tiga.",
	])

	var note_b := _new(
		&"catatan_perawatan",
		"Catatan Perawatan",
		ItemData.Type.NOTE,
		&"note",
		"Lembar perawatan pompa. Tulisan tangannya terburu-buru."
	)
	note_b.pages = PackedStringArray([
		"Sekring utama putus lagi. Yang baru kusimpan di dekat drum, tapi entah siapa yang memindahkannya.",
		"Kunci lemari ada di rak. Jangan sampai jatuh ke tangan orang yang salah.\n\n— S.",
	])

	_new(
		&"kunci_lemari",
		"Kunci Lemari",
		ItemData.Type.KEY,
		&"key",
		"Kunci kuningan berkarat. Belum ada yang tahu pintu mana yang cocok."
	)

	_new(
		&"sekring",
		"Sekring Putus",
		ItemData.Type.QUEST,
		&"fuse",
		"Sekring keramik dengan kawat yang sudah menghitam. Mungkin masih bisa diganti."
	)

	_new(
		&"kaset",
		"Kaset Rekaman",
		ItemData.Type.QUEST,
		&"tape",
		"Kaset tanpa label. Pita di dalamnya masih utuh."
	)

	# Alat yang tidak bisa dibuang; diambil sekali lalu dipakai permanen.
	var flashlight := _new(
		&"senter",
		"Senter",
		ItemData.Type.TOOL,
		&"flashlight",
		"Senter taktis yang sudah lama mati. Baterainya masih tersisa sedikit."
	)
	flashlight.inspectable = true
