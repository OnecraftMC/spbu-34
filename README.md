# Laporan Perubahan — SPBU-34

**Tanggal:** 12 Desember 2026
**Proyek:** `C:\Users\user\Desktop\SPBU-34\spbu-34`
**Engine:** Godot 4.7.2 (GL Compatibility, target ekspor Web)
**Ruang lingkup:** Perbaikan bug gameplay, perampingan build, dan polish UI

---

## 1. Ringkasan

| Area | Sebelum | Sesudah |
|---|---|---|
| Ukuran `index.pck` (Web) | 168.268.512 byte (160 MB) | ± 5,76 MB |
| Error skrip saat runtime | 2 error aset + 2 peringatan | 0 |
| Kecepatan saat stamina habis | 2,0 (lebih cepat dari jalan 1,5) | 1,1 |
| Rotasi kamera tremor | Menumpuk tiap frame (drift) | Stabil (dihitung ulang) |
| Sprint setelah tutup inventaris | Bisa nyangkut | Direset otomatis |
| Aset tak terpakai di `res://` | ± 450 file | Dipindahkan keluar |

---

## 2. Perbaikan Bug Gameplay

### 2.1 `scripts/player.gd`

**a) `exhausted_speed` tidak lagi lebih cepat daripada berjalan**

```gdscript
# Sebelum
@export var exhausted_speed := 2.0   # > walk_speed (1.5) → kelelahan malah menguntungkan

# Sesudah
@export var exhausted_speed := 1.1
```

Saat stamina habis dan pemain tidak menahan Shift, kecepatan kini **lebih lambat**
daripada berjalan normal, sesuai maksud desain "napas habis".

**b) Rotasi kamera tremor tidak lagi terakumulasi**

Sebelumnya `camera.rotation.x/y` hanya ditambah (`+=`) setiap frame sehingga
terjadi *random walk* yang menumpuk → pandangan perlahan miring/drift.
Sekarang offset dihitung ulang lalu **ditetapkan** (`=`):

```gdscript
var tremor_x := sin(_tremor_seed) * tremor_strength
var tremor_y := cos(_tremor_seed * 1.3) * tremor_strength * 0.7
# ...impulse langkah ditambahkan ke tremor_x...
camera.rotation.x = tremor_x
camera.rotation.y = tremor_y
```

**c) Sprint tidak lagi nyangkut saat inventaris/jeda dibuka**

- Penanganan `sprint` dipindah **sebelum** pengecekan pointer-lock, sehingga
  pelepasan Shift tetap tercatat walau mouse sedang `VISIBLE`.
- Ditambahkan method publik:

```gdscript
func reset_sprint_state() -> void:
	_sprint_held = Input.is_action_pressed("sprint")
```

### 2.2 `scripts/inventory_ui.gd`

`close_inventory()` memanggil `player.reset_sprint_state()` setelah game di-resume.

### 2.3 `scripts/pause_menu.gd`

`set_paused(false)` memanggil `reset_sprint_state()` pada node grup `player`.

---

## 3. Perampingan Build Web

### 3.1 `export_presets.cfg`

```ini
# Sebelum
export_filter="all_resources"

# Sesudah
export_filter="resources"
export_files=PackedStringArray("res://scenes/main_menu.tscn", "res://scenes/game.tscn")
```

Ekspor kini hanya menyertakan scene utama beserta dependensinya, bukan seluruh isi
`res://`.

### 3.2 Aset yang dipindahkan ke luar proyek

Dipindahkan ke `C:\Users\user\Desktop\SPBU-34\_unused_assets\`:

| Aset | Jumlah | Keterangan |
|---|---|---|
| `400 Sounds Pack/` | 398 WAV (± 85 MB) | Hanya 2 file yang dipakai |
| `400 Sounds Pack.zip` | 1 arsip (64 MB) | Arsip mentah, tidak runtime |
| Model GLB | 14 file | Tidak dirujuk scene mana pun |
| Tekstur PNG pohon | 36 file | Hanya 2 tekstur Oak yang dipakai |

**Dipertahankan di `assets/`:** `Oak_A_Atlas_Color.png`, `Oak_A_Bark_Color.png`.

**Dipulihkan ke lokasi semula** (ternyata dipakai `scenes/player.tscn`):

- `assets/400 Sounds Pack/Footsteps/foley_footstep_vinyl_2.wav`
- `assets/400 Sounds Pack/Materials/wood_small_hollow.wav`

### 3.3 File yang dihapus

| File | Alasan |
|---|---|
| `oak.tscn` | Tidak direferensikan; game memakai `ArrayMesh` + `MultiMesh` |
| `scenes/battery_pickup.tscn` | Tidak pernah diinstansiasi |
| `scripts/battery_pickup.gd` | Tidak pernah dipakai |
| `scripts/battery_pickup.gd.uid` | Pasangan script di atas |
| `qa_high.png.import` | File sumber `.png` sudah tidak ada |
| `qa_low.png.import` | File sumber `.png` sudah tidak ada |
| `qa_settings.png.import` | File sumber `.png` sudah tidak ada |
| 50 file `*.import` lain | Sumbernya sudah dipindahkan/dihapus |

### 3.4 `.gitignore` baru (root)

```gitignore
# Godot import cache
.godot/

# OhMyGame build & local state
.ohmygame/local/
.ohmygame/build/

# Archives / large raw assets kept outside the project
*.zip
```

### 3.5 Hasil ekspor Web

| File | Ukuran |
|---|---|
| `index.pck` | **5,76 MB** (sebelumnya 160 MB) |
| `index.wasm` | 37,68 MB |
| `index.js` | 0,27 MB |

Perintah ekspor yang dipakai:

```powershell
& "C:\Users\user\Desktop\Godot.exe" --headless --path "C:\Users\user\Desktop\SPBU-34\spbu-34" --export-release "Web" ".ohmygame/build/web/index.html"
```

---

## 4. Polish & Keterbacaan UI

### 4.1 `scripts/ps1_post.gd`

`layer` diubah dari `100` → `-1`. Post-process kini digambar **sebelum** canvas
default dan layer UI positif (HUD=1, jeda=2, inventaris=5), sehingga dithering/blur
tidak lagi mengaburkan teks UI.

### 4.2 Ukuran font

| File | Perubahan |
|---|---|
| `ui/theme.tres` | `default_font_size` 8→9, Button 8→9, CheckButton 7→8, OptionButton 7→8 |
| `scenes/inventory_ui.tscn` | Semua `font_size = 4` → `6` |
| `scripts/inventory_ui.gd` | Label jumlah slot 4 → 5 |

### 4.3 `scenes/inventory_ui.tscn`

`InspectViewport.render_target_update_mode` `4` (ALWAYS) → `2` (WHEN_VISIBLE),
agar SubViewport tidak merender tiap frame saat panel inspeksi tersembunyi.

### 4.4 `scenes/game.tscn`

Posisi `Battery2` diperbaiki dari `y = 0.42259973` → `y = 0.06` (sejajar pickup
lain, tidak lagi melayang).

### 4.5 `scripts/settings_manager.gd`

- Kualitas filter shadow `"filter": 5` → `4` (nilai enum maksimum yang valid).
- `apply_video()` kini juga melewati `window_set_mode` saat berjalan di Web.

### 4.6 Peringatan GDScript dibersihkan

| File | Perubahan |
|---|---|
| `scripts/hud.gd` | Parameter `is_on` → `_is_on` (tidak terpakai) |
| `scripts/oak_forest.gd` | Variabel lokal `basis` → `instance_basis` (shadowing `Node3D.basis`) |

---

## 5. Verifikasi

### 5.1 Runtime headless (Godot MCP)

Scene yang diuji:

- `res://scenes/game.tscn`
- `res://scenes/main_menu.tscn`

Hasil: **tidak ada error skrip**, tidak ada error aset. Satu-satunya pesan:

```
WARNING: Your video card drivers are known to have low quality OpenGL 3.3 support, switching to ANGLE.
```

Peringatan tersebut berasal dari driver GPU (Intel HD 4600), bukan dari proyek.

### 5.2 Pemeriksaan referensi yatim

Pencarian `battery_pickup`, `oak.tscn`, `Birch_`, `Eucalyptus_`, `Mate_`,
`OakBreak`, `qa_high`, `qa_low`, `qa_settings` di luar `.godot/` dan `.ohmygame/`
menghasilkan **nol kecocokan**.

### 5.3 Ekspor

Ekspor Web berhasil dan `index.pck` turun menjadi 5,76 MB.

### 5.4 Uji manual yang masih disarankan

1. Sprint sampai stamina habis, lepas Shift → kecepatan harus **lebih lambat**
   dari berjalan biasa.
2. Putar kamera ±2 menit lalu kembalikan ke tengah → horizon tetap datar.
3. Tahan Shift → buka inventaris (TAB) → lepas Shift → tutup → pemain tidak
   berlari sendiri.
4. Buka inventaris, inspeksi, dan catatan pada jendela 960×720 → teks terbaca.

---

## 6. Catatan & Hal yang Belum Dikerjakan

### 6.1 Folder `_unused_assets`

Berada di `C:\Users\user\Desktop\SPBU-34\_unused_assets\`. **Belum dihapus**
agar aset masih bisa dipakai kembali. Hapus folder ini hanya jika sudah yakin.

### 6.2 Temuan audit yang sengaja belum diubah

| Temuan | Alasan belum diubah |
|---|---|
| `kunci_lemari`, `sekring`, `kaset` tidak punya *use case* | Butuh keputusan desain |
| Belum ada musuh / *fail state* | Butuh keputusan desain |
| Bus `Music` belum terisi audio | Butuh pemilihan musik |
| `Inventory.serialize()/deserialize()` belum dipakai | Belum ada sistem save |
| Node `Road` di `game.tscn` masih kosong | Placeholder |
| `rendering_device/driver.windows="d3d12"` tidak berefek di GL Compatibility | Hanya noise konfigurasi |

### 6.3 File rencana

Rencana lengkap tersimpan di:
`C:\Users\user\.claude\plans\halo-apa-base-model-recursive-whale.md`

---

## 7. Daftar File yang Disentuh

**Diubah:**

- `scripts/player.gd`
- `scripts/inventory_ui.gd`
- `scripts/pause_menu.gd`
- `scripts/ps1_post.gd`
- `scripts/settings_manager.gd`
- `scripts/hud.gd`
- `scripts/oak_forest.gd`
- `scenes/game.tscn`
- `scenes/inventory_ui.tscn`
- `ui/theme.tres`
- `export_presets.cfg`

**Ditambahkan:**

- `.gitignore`
- `laporan.md` (dokumen ini)

**Dihapus:**

- `oak.tscn`
- `scenes/battery_pickup.tscn`
- `scripts/battery_pickup.gd`
- `scripts/battery_pickup.gd.uid`
- `qa_high.png.import`
- `qa_low.png.import`
- `qa_settings.png.import`
- 50 file `*.import` yatim di `assets/`
