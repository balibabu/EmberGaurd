class_name ScorePopup
extends Node2D

const TILE := Vector2(96, 128)
const RISE := 34.0
const LIFETIME := 0.8


static func spawn(parent: Node, position: Vector2, text: String, tint := Color.WHITE) -> void:
	var popup := ScorePopup.new()
	popup.position = position
	var tile_scale := Art.SCALE * 0.62
	var advance := TILE.x * tile_scale * 0.74
	var total := advance * (text.length() - 1) + TILE.x * tile_scale
	for i in text.length():
		var tile := Sprite2D.new()
		tile.texture = Art.frame_texture("digits", text[i])
		tile.scale = Vector2.ONE * tile_scale
		tile.position = Vector2(i * advance - total * 0.5 + TILE.x * tile_scale * 0.5, 0)
		popup.add_child(tile)
	popup.modulate = tint
	parent.add_child(popup)
	var tween := popup.create_tween().set_parallel()
	tween.tween_property(popup, "position:y", position.y - RISE, LIFETIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(popup, "modulate:a", 0.0, 0.3).set_delay(LIFETIME - 0.3)
	tween.chain().tween_callback(popup.queue_free)
