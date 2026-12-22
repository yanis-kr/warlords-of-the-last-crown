class_name SlotRow
extends Container

const UiStyle = preload("res://scripts/ui/ui_style.gd")

## Equipment and troop slots in one row, never two (#604): tiles keep `tile_size` while they fit and share the width
## equally when they do not. Tiles are at least 44 CSS px wide where the row has room and always that tall. `caption_height` is the part of a tile below its square picture, which does not shrink.
## The height follows the width, so a scrolling parent must use SCROLL_MODE_RESERVE: a scrollbar that comes and goes would change
## the width, and with it whether the scrollbar is needed, without end.

var gap := 6.0
var tile_size := Vector2(72, 72):
	set(value):
		tile_size = value
		queue_sort()
## Height of the text under a square picture; negative keeps the full tile height at every width.
var caption_height := -1.0:
	set(value):
		caption_height = value
		queue_sort()
var _height := 0.0

func _ready() -> void:
	get_window().size_changed.connect(queue_sort)

func _shown() -> Array[Control]:
	var shown: Array[Control] = []
	for child: Node in get_children():
		if child is Control and child.visible and not child.top_level:
			shown.append(child)
	return shown

func _tile() -> Vector2:
	var count := _shown().size()
	var touch := UiStyle.touch_px(self)
	var width := maxf(tile_size.x, touch)
	if count > 0 and size.x > 0.0:
		width = minf(width, floorf((size.x - gap * (count - 1)) / count))
	return Vector2(width, maxf(touch, tile_size.y if caption_height < 0.0 else width + caption_height))

func _get_minimum_size() -> Vector2:
	return Vector2(0.0, _height)

func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var tile := _tile()
	var x := 0.0
	for child: Control in _shown():
		child.custom_minimum_size = Vector2.ZERO
		fit_child_in_rect(child, Rect2(Vector2(x, 0.0), tile))
		x += tile.x + gap
	var height := tile.y if x > 0.0 else 0.0
	if not is_equal_approx(height, _height):
		_height = height
		update_minimum_size()
