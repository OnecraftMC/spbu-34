class_name I18n

## Lokalisasi runtime. Kunci terjemahan = teks Indonesia yang sudah ada di
## scene/script, sehingga teks lama tetap menjadi bahasa sumber. Translation
## "id" dibuat sebagai identitas agar fallback "en" tidak menimpa bahasa
## Indonesia, dan Translation "en" berisi padanan bahasa Inggrisnya.

const EN := {
	# Menu
	"MULAI": "START",
	"PENGATURAN": "SETTINGS",
	"KELUAR": "QUIT",
	"JEDA": "PAUSED",
	"LANJUT": "RESUME",
	"MENU UTAMA": "MAIN MENU",
	"B E N S I N   T E R A K H I R": "T H E   L A S T   G A S O L I N E",

	# HUD
	"STAMINA": "STAMINA",
	"NAFAS HABIS": "OUT OF BREATH",
	"SENTER": "FLASHLIGHT",
	"BATERAI HABIS": "BATTERY DEPLETED",
	"WASD GERAK · SHIFT LARI · F SENTER · E AMBIL · TAB TAS · ESC JEDA":
		"WASD MOVE · SHIFT SPRINT · F FLASHLIGHT · E TAKE · TAB BAG · ESC PAUSE",

	# Inventaris
	"RANSEL TAKTIS // MK-II": "TACTICAL BACKPACK // MK-II",
	"INVENTARIS RANSEL": "BACKPACK INVENTORY",
	"[TAB] TUTUP": "[TAB] CLOSE",
	"KANTONG RANSEL": "BACKPACK POCKETS",
	"UTAMA": "MAIN",
	"PETA": "MAP",
	"CATATAN": "NOTES",
	"KANTONG SAMPING": "SIDE POCKET",
	"KOMPARTEMEN UTAMA (6x5)": "MAIN COMPARTMENT (6x5)",
	"LAPISAN NILON": "NYLON LINING",
	"LABEL BARANG": "ITEM LABEL",
	"SLOT KOSONG": "EMPTY SLOT",
	"Tidak ada apa pun di sini.": "There is nothing here.",
	"PERIKSA": "INSPECT",
	"GUNAKAN": "USE",
	"BACA": "READ",
	"BUANG": "DROP",
	"[WASD / ARAH] PILIH SLOT    [ENTER] AKSI":
		"[WASD / ARROWS] SELECT SLOT    [ENTER] ACTION",
	"[TAB] TUTUP RANSEL": "[TAB] CLOSE BACKPACK",
	"ESC KEMBALI": "ESC BACK",
	"BARANG": "ITEM",
	"BACA CATATAN": "READ NOTE",
	"DRAG: PUTAR\nSCROLL: ZOOM\nR: RESET": "DRAG: ROTATE\nSCROLL: ZOOM\nR: RESET",
	"KEMBALI": "BACK",
	"A/D HALAMAN · ESC TUTUP": "A/D PAGE · ESC CLOSE",
	"SLOT %02d / %d": "SLOT %02d / %d",
	"JUMLAH: x%d": "QTY: x%d",
	"KONSUMABEL": "CONSUMABLE",
	"KUNCI": "KEY",
	"BARANG PENTING": "IMPORTANT ITEM",
	"PERALATAN": "TOOL",

	# Pengaturan
	"GRAFIK": "GRAPHICS",
	"UMUM": "GENERAL",
	"Kualitas Grafis": "Graphics Quality",
	"Bayangan": "Shadows",
	"Detail Objek": "Object Detail",
	"Jarak Render": "Render Distance",
	"SUARA": "AUDIO",
	"Volume Master": "Master Volume",
	"Musik": "Music",
	"Efek Suara": "Sound Effects",
	"KONTROL": "CONTROLS",
	"Sensitivitas": "Sensitivity",
	"Layar Penuh": "Fullscreen",
	"Aktifkan": "Enable",
	"Bahasa": "Language",
	"Bahasa Indonesia": "Indonesian",
	"AKSESIBILITAS": "ACCESSIBILITY",
	"Kecerahan": "Brightness",
	"Bidang Pandang": "Field of View",
	"Balik Sumbu Y": "Invert Y Axis",
	"Kurangi Gerakan": "Reduce Motion",
	"Mode Lari": "Sprint Mode",
	"Tahan": "Hold",
	"Toggle": "Toggle",
	"Rendah": "Low",
	"Sedang": "Medium",
	"Tinggi": "High",
	"Kustom": "Custom",
	"Mati": "Off",
	"Dekat": "Near",
	"Jauh": "Far",

	# Item
	"Baterai Cadangan": "Spare Battery",
	"Baterai alkaline setengah terisi.\nMengisi ulang senter sebesar 45%.":
		"A half-charged alkaline battery.\nRefills the flashlight by 45%.",
	"Herbal Liar": "Wild Herb",
	"Daun yang tumbuh di sela beton.\nMengunyahnya memulihkan napas sepenuhnya.":
		"A leaf growing between concrete cracks.\nChewing it fully restores your breath.",
	"Catatan Penjaga": "Guard's Note",
	"Catatan bersampul kusam. Halaman pertama penuh coretan.":
		"A note in a faded cover. The first page is covered in scribbles.",
	"Catatan Perawatan": "Maintenance Log",
	"Lembar perawatan pompa. Tulisan tangannya terburu-buru.":
		"A pump maintenance sheet. The handwriting is rushed.",
	"Kunci Lemari": "Cabinet Key",
	"Kunci kuningan berkarat. Belum ada yang tahu pintu mana yang cocok.":
		"A rusted brass key. Nobody knows which door it fits.",
	"Sekring Putus": "Blown Fuse",
	"Sekring keramik dengan kawat yang sudah menghitam. Mungkin masih bisa diganti.":
		"A ceramic fuse with a blackened wire. It might still be replaceable.",
	"Kaset Rekaman": "Cassette Tape",
	"Kaset tanpa label. Pita di dalamnya masih utuh.":
		"An unlabeled cassette. The tape inside is still intact.",
	"Senter": "Flashlight",
	"Senter taktis yang sudah lama mati. Baterainya masih tersisa sedikit.":
		"A tactical flashlight long switched off. A little battery remains.",

	# Isi catatan
	"Malam ke-12.\n\nPompa utara berbunyi lagi. Bukan mesin. Sesuatu di dalam tangki mengetuk dari sisi lain dinding besi. Aku sudah mengurasnya dua kali. Selalu kosong.":
		"Night 12.\n\nThe north pump is making noise again. Not the machine. Something inside the tank is knocking from the other side of the steel wall. I have drained it twice. Always empty.",
	"Kalau kau membaca ini, jangan biarkan lampu kanopi menyala terlalu lama. Mereka datang saat terang.\n\nBaterai di lemari counter. Ambil, lalu pergi sebelum jam tiga.":
		"If you are reading this, do not leave the canopy lights on too long. They come when it is bright.\n\nBatteries in the counter cabinet. Take them, then leave before three.",
	"Sekring utama putus lagi. Yang baru kusimpan di dekat drum, tapi entah siapa yang memindahkannya.":
		"The main fuse blew again. I kept the new one near the drums, but someone moved it.",
	"Kunci lemari ada di rak. Jangan sampai jatuh ke tangan orang yang salah.\n\n— S.":
		"The cabinet key is on the shelf. Do not let it fall into the wrong hands.\n\n— S.",

	# Aksi & pesan
	"SENTER MASIH PENUH": "FLASHLIGHT IS FULL",
	"STAMINA MASIH PENUH": "STAMINA IS FULL",
	"TIDAK BISA DIPAKAI DI SINI": "CANNOT BE USED HERE",
	"DIPAKAI: %s": "USED: %s",
	"DIBUANG: %s": "DROPPED: %s",
	"DIAMBIL: %s": "TAKEN: %s",
	"SENTER DIDAPAT": "FLASHLIGHT ACQUIRED",
	"INVENTARIS PENUH": "INVENTORY FULL",
	"[E] AMBIL %s": "[E] TAKE %s",

	# Hint tutorial
	"[F] MENYALAKAN SENTER": "[F] TURN ON FLASHLIGHT",
	"[TAB] BUKA RANSEL → PILIH BATERAI → GUNAKAN":
		"[TAB] OPEN BACKPACK → SELECT BATTERY → USE",
	"[TAB] UNTUK MEMBACA CATATAN": "[TAB] TO READ NOTES",
	"NAPAS HABIS — BERJALAN PELAN UNTUK PULIH":
		"OUT OF BREATH — WALK SLOWLY TO RECOVER",
	"[E] UNTUK BERINTERAKSI": "[E] TO INTERACT",
}

static var _applied := false


## Ganti bahasa aktif ("id" atau "en").
static func apply(locale: String) -> void:
	_ensure()
	TranslationServer.set_locale(locale if locale == "en" else "id")


static func _ensure() -> void:
	if _applied:
		return
	_applied = true

	var id_translation := Translation.new()
	id_translation.locale = "id"
	var en_translation := Translation.new()
	en_translation.locale = "en"

	for key in EN:
		id_translation.add_message(key, key)
		en_translation.add_message(key, EN[key])

	TranslationServer.add_translation(id_translation)
	TranslationServer.add_translation(en_translation)
