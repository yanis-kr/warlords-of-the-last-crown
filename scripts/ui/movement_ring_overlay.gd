extends Control

const MovementRing = preload("res://scripts/ui/movement_ring.gd")

var army: Dictionary = {}
var line_width := 3.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func set_army(value: Dictionary) -> void:
	army = value
	queue_redraw()

func _draw() -> void:
	if army.is_empty():
		return
	MovementRing.draw(self, size * 0.5, minf(size.x, size.y) * 0.5, MovementRing.describe(army), line_width)
