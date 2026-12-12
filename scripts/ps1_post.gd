extends CanvasLayer

## Post-process global gaya PS1: dithering, kuantisasi warna, blur, grain,
## chromatic aberration, dan tint TV lama. Aktif di menu maupun gameplay.

const POST_SHADER := preload("res://shaders/ps1_post.gdshader")

var _material: ShaderMaterial


func _ready() -> void:
	# Layer negatif: digambar setelah 3D tetapi SEBELUM canvas default (menu) dan
	# layer UI positif (HUD=1, jeda=2, inventaris=5). Dunia tetap bergaya PS1,
	# sementara semua teks UI tetap tajam dan terbaca.
	layer = -1
	process_mode = Node.PROCESS_MODE_ALWAYS

	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(copy)

	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_material = ShaderMaterial.new()
	_material.shader = POST_SHADER
	rect.material = _material
	add_child(rect)


## Ubah kecerahan gambar (0.6..1.6). Nilai 1.0 = normal.
func set_brightness(value: float) -> void:
	if _material != null:
		_material.set_shader_parameter("brightness", value)
