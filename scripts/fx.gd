class_name Fx
extends SheetAnim


static func spawn(parent: Node, position: Vector2, anim: String, scale_factor := 1.0) -> void:
	var fx := Fx.new()
	Art.apply(fx, "fx", anim)
	fx.position = position
	fx.scale = Vector2.ONE * Art.SCALE * scale_factor
	fx.finished.connect(fx.queue_free)
	parent.add_child(fx)
