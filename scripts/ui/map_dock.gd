extends Container

## The controls in the lower right corner of the map: Map and the compass, the place buttons and the movement dial.
## They stand above each other. On a map too low for that, everything else stands to the left of the dial (#862).
const GAP := 6.0

var view_row: Control
var place_box: GridContainer
var dial: Control
var beside := false

func arrange(columns: int, next_to_dial: bool) -> void:
    place_box.columns = columns
    beside = next_to_dial
    update_minimum_size()
    queue_sort()

func _get_minimum_size() -> Vector2:
    var needed := Vector2.ZERO
    for area: Rect2 in _places().values():
        needed = needed.max(area.end)
    return needed

func _notification(what: int) -> void:
    if what == NOTIFICATION_SORT_CHILDREN:
        var places := _places()
        var shift := size - get_combined_minimum_size()  # everything keeps to the lower right corner
        for control: Control in places:
            fit_child_in_rect(control, Rect2(places[control].position + shift, places[control].size))

func _places() -> Dictionary:
    var shown: Array = [view_row, place_box, dial].filter(func(control: Control) -> bool: return control != null and control.visible)
    return _next_to_each_other(shown) if beside else _above_each_other(shown)

static func _above_each_other(shown: Array) -> Dictionary:
    var wide := 0.0
    for control: Control in shown:
        wide = maxf(wide, control.get_combined_minimum_size().x)
    var places := {}
    var top := 0.0
    for control: Control in shown:
        var needed := control.get_combined_minimum_size()
        places[control] = Rect2(Vector2(wide - needed.x, top), needed)
        top += needed.y + GAP
    return places

func _next_to_each_other(shown: Array) -> Dictionary:
    var view := view_row.get_combined_minimum_size() if shown.has(view_row) else Vector2.ZERO
    var side := view
    var free_cell := false
    if shown.has(place_box):
        side = place_box.get_combined_minimum_size()
        var count := place_box.get_children().filter(func(button: Control) -> bool: return button.visible).size()
        # Map and the compass take the empty place in the last row, or a row of their own.
        free_cell = count > place_box.columns and count % place_box.columns != 0
        if free_cell:
            side.x = _width_with_free_cell(view.x)
        elif view.y > 0.0:
            side = Vector2(maxf(side.x, view.x), side.y + GAP + view.y)
    var pad := dial.get_combined_minimum_size() if shown.has(dial) else Vector2.ZERO
    var high := maxf(side.y, pad.y)
    var places := {}
    if shown.has(place_box):
        var needed := place_box.get_combined_minimum_size()
        places[place_box] = Rect2(0.0, high - needed.y, side.x, needed.y)
    if shown.has(view_row):
        places[view_row] = Rect2(Vector2(side.x - view.x, high - (view.y if free_cell else side.y)), view)
    if shown.has(dial):
        places[dial] = Rect2(Vector2(side.x + (GAP if side.x > 0.0 else 0.0), high - pad.y), pad)
    return places

## How wide the place buttons must stand so that every column, the one with the empty place too, is at least `needed` wide.
## The grid gives a column with a long text, such as Recruit Dragons, what it needs and shares the rest among the others.
func _width_with_free_cell(needed: float) -> float:
    var widths: Array[float] = []
    widths.resize(place_box.columns)
    widths.fill(needed)
    var index := 0
    for button: Control in place_box.get_children():
        if button.visible:
            var column := index % place_box.columns
            widths[column] = maxf(widths[column], button.get_combined_minimum_size().x)
            index += 1
    return widths.reduce(func(sum: float, width: float) -> float: return sum + width, 0.0) + GAP * (place_box.columns - 1)
