class_name IconFactory

## Ikon inventaris 16x16 yang digambar langsung ke Image.
## Tidak butuh file tekstur eksternal dan tetap tajam dengan filter nearest.

const SIZE := 16


static func make(kind: StringName) -> Texture2D:
	var img := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	match kind:
		&"battery":
			_battery(img)
		&"key":
			_key(img)
		&"note":
			_note(img)
		&"herb":
			_herb(img)
		&"fuse":
			_fuse(img)
		&"tape":
			_tape(img)
		&"flashlight":
			_flashlight(img)
		_:
			_rect(img, 4, 4, 8, 8, Color(0.6, 0.6, 0.55))
	return ImageTexture.create_from_image(img)


static func _px(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		img.set_pixel(x, y, color)


static func _rect(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_px(img, xx, yy, color)


static func _circle(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	for yy in range(cy - radius, cy + radius + 1):
		for xx in range(cx - radius, cx + radius + 1):
			var dx := xx - cx
			var dy := yy - cy
			if dx * dx + dy * dy <= radius * radius:
				_px(img, xx, yy, color)


static func _ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, color: Color) -> void:
	for yy in range(cy - ry, cy + ry + 1):
		for xx in range(cx - rx, cx + rx + 1):
			var dx := float(xx - cx) / float(maxi(rx, 1))
			var dy := float(yy - cy) / float(maxi(ry, 1))
			if dx * dx + dy * dy <= 1.0:
				_px(img, xx, yy, color)


static func _battery(img: Image) -> void:
	var dark := Color(0.1, 0.12, 0.1)
	var body := Color(0.36, 0.45, 0.15)
	var glow := Color(0.72, 0.84, 0.3)
	var metal := Color(0.62, 0.64, 0.6)
	_rect(img, 5, 3, 6, 11, dark)
	_rect(img, 6, 4, 4, 9, body)
	_rect(img, 6, 6, 4, 3, glow)
	_rect(img, 6, 2, 4, 2, metal)
	_rect(img, 6, 11, 4, 1, dark)
	_rect(img, 7, 12, 2, 1, Color(0.92, 0.88, 0.55))


static func _key(img: Image) -> void:
	var gold := Color(0.82, 0.68, 0.26)
	var shade := Color(0.42, 0.32, 0.09)
	_circle(img, 5, 5, 3, gold)
	_circle(img, 5, 5, 1, Color(0.0, 0.0, 0.0, 0.0))
	_rect(img, 7, 6, 7, 2, gold)
	_rect(img, 7, 7, 7, 1, shade)
	_rect(img, 11, 8, 2, 3, gold)
	_rect(img, 13, 8, 1, 2, gold)


static func _note(img: Image) -> void:
	var edge := Color(0.5, 0.45, 0.34)
	var paper := Color(0.85, 0.81, 0.69)
	var ink := Color(0.3, 0.28, 0.22)
	_rect(img, 3, 2, 10, 12, edge)
	_rect(img, 4, 3, 8, 10, paper)
	_rect(img, 10, 2, 3, 3, edge)
	_rect(img, 5, 5, 6, 1, ink)
	_rect(img, 5, 7, 5, 1, ink)
	_rect(img, 5, 9, 6, 1, ink)
	_rect(img, 5, 11, 3, 1, ink)


static func _herb(img: Image) -> void:
	var stem := Color(0.22, 0.38, 0.16)
	var leaf_dark := Color(0.3, 0.52, 0.2)
	var leaf_light := Color(0.46, 0.68, 0.28)
	_rect(img, 7, 6, 2, 8, stem)
	_ellipse(img, 4, 6, 3, 2, leaf_dark)
	_ellipse(img, 11, 6, 3, 2, leaf_dark)
	_ellipse(img, 5, 10, 2, 2, leaf_light)
	_ellipse(img, 10, 10, 2, 2, leaf_light)
	_rect(img, 7, 3, 2, 3, leaf_light)


static func _fuse(img: Image) -> void:
	var glass := Color(0.48, 0.58, 0.6)
	var copper := Color(0.72, 0.48, 0.2)
	var wire := Color(0.92, 0.86, 0.58)
	_rect(img, 3, 7, 10, 3, glass)
	_rect(img, 2, 6, 2, 5, copper)
	_rect(img, 12, 6, 2, 5, copper)
	_rect(img, 4, 8, 8, 1, wire)


static func _tape(img: Image) -> void:
	var body := Color(0.09, 0.09, 0.11)
	var label := Color(0.78, 0.74, 0.6)
	var reel := Color(0.7, 0.7, 0.66)
	_rect(img, 2, 4, 12, 8, body)
	_rect(img, 4, 5, 8, 2, label)
	_circle(img, 5, 10, 2, reel)
	_circle(img, 10, 10, 2, reel)
	_px(img, 5, 10, body)
	_px(img, 10, 10, body)


static func _flashlight(img: Image) -> void:
	var metal := Color(0.42, 0.44, 0.47)
	var dark := Color(0.16, 0.16, 0.18)
	var lens := Color(0.92, 0.9, 0.6)
	# Bodi miring dari kiri bawah ke kanan atas.
	for i in 9:
		_px(img, 3 + i, 11 - i, metal)
		_px(img, 3 + i, 12 - i, dark)
	# Kepala lampu lebih lebar.
	_rect(img, 10, 3, 3, 3, metal)
	_rect(img, 12, 4, 1, 1, lens)
	_px(img, 13, 3, lens)
	# Tombol.
	_px(img, 6, 7, Color(0.7, 0.25, 0.2))
