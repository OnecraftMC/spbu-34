extends OmniLight3D

## Lampu yang berkedip tidak beraturan untuk suasana horror.

@export var base_energy := 1.0
@export var flicker_strength := 0.5
@export var flicker_speed := 8.0
@export var blackout_bursts := true

var _time := 0.0
var _offset := 0.0


func _ready() -> void:
	_offset = randf() * 100.0


func _process(delta: float) -> void:
	_time += delta
	var t := _time + _offset
	var noise := sin(t * flicker_speed) * 0.5 + sin(t * flicker_speed * 2.37) * 0.3
	var factor := 1.0 - flicker_strength * absf(noise)
	if blackout_bursts and sin(t * 0.7) > 0.94:
		factor *= 0.12
	light_energy = maxf(base_energy * factor, 0.0)
