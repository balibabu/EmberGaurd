class_name SheetAnim
extends Sprite2D

signal finished

var fps := 1.0
var loop := true
var count := 1
var first := Vector2i.ZERO
var anim := ""
var elapsed := 0.0
var speed_scale := 1.0
var playing := false


func _process(delta: float) -> void:
	if not playing:
		return
	elapsed += delta * speed_scale
	var frame := int(elapsed * fps)
	if loop:
		frame_coords = Vector2i(first.x + frame % count, first.y)
		return
	if frame >= count:
		frame_coords = Vector2i(first.x + count - 1, first.y)
		playing = false
		finished.emit()
	else:
		frame_coords = Vector2i(first.x + frame, first.y)
