class_name DigitRow
extends Control

const TILE := Vector2(96, 128)
const ADVANCE := 0.74

@export var tile_scale := 0.3:
	set(value):
		tile_scale = value
		refresh()
@export var text := "":
	set(value):
		text = value
		refresh()

var tiles: Array[TextureRect] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(layout_tiles)
	refresh()


func refresh() -> void:
	if not is_inside_tree():
		return
	for tile in tiles:
		tile.queue_free()
	tiles.clear()
	var tile_size := TILE * tile_scale
	custom_minimum_size = Vector2(tile_size.x * (ADVANCE * (text.length() - 1) + 1.0), tile_size.y)
	for i in text.length():
		var tile := TextureRect.new()
		tile.texture = Art.frame_texture("digits", text[i])
		tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode = TextureRect.STRETCH_SCALE
		tile.size = tile_size
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tile)
		tiles.append(tile)
	layout_tiles()


func layout_tiles() -> void:
	var tile_size := TILE * tile_scale
	var start := (size.x - custom_minimum_size.x) * 0.5
	for i in tiles.size():
		tiles[i].position = Vector2(start + i * tile_size.x * ADVANCE, (size.y - tile_size.y) * 0.5)
