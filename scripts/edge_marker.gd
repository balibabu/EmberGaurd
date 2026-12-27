class_name EdgeMarker
extends SheetAnim

const SIZE := 0.2

var time := 0.0


func _ready() -> void:
	Art.apply(self, "ui", "left")
	scale = Vector2.ONE * SIZE
	show_behind_parent = true


func _process(delta: float) -> void:
	super(delta)
	time += delta
	var pulse := 0.5 + 0.5 * sin(time * 16.0)
	modulate.a = 0.45 + 0.55 * pulse
	scale = Vector2.ONE * SIZE * (1.0 + 0.1 * pulse)
