class_name ItemData
extends Resource

## Definisi satu jenis item. Semua item dibuat oleh ItemDB saat runtime.

enum Type { CONSUMABLE, KEY, NOTE, QUEST, TOOL }

@export var id: StringName = &""
@export var display_name := ""
@export_multiline var description := ""
@export var type: Type = Type.QUEST
@export var stackable := false
@export var max_stack := 1
@export var inspectable := true
@export var icon: Texture2D
@export var model_kind: StringName = &"box"

## Khusus catatan: satu entri per halaman.
@export var pages: PackedStringArray = PackedStringArray()

## Efek pemakaian.
@export var battery_amount := 0.0
@export var stamina_amount := 0.0
