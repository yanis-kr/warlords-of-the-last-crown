extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")

const SEGMENTS := 8
const GREEN_THRESHOLD_UNITS := 24
const YELLOW_THRESHOLD_UNITS := 8
const GREEN := Color("75c77b")
const YELLOW := Color("e5c85d")
const RED := Color("df6b5c")
const EXHAUSTED := Color("aab0b8")

## Return the exact remaining fraction and presentation for one army. The
## numerator/denominator pair retains movement fractions that the movement
## engine floors when checking whether a step is affordable.
static func describe(army: Dictionary) -> Dictionary:
	var spent: Vector2i = army.get("movement_spent", Vector2i.ZERO)
	var allowance: int = Movement.army_allowance(army)
	return describe_fraction(allowance, spent)

static func describe_fraction(allowance_units: int, spent: Vector2i) -> Dictionary:
	var denominator: int = maxi(spent.y, 1)
	var remaining_fraction_numerator: int = clampi(denominator - spent.x, 0, denominator)
	var remaining_units_numerator: int = maxi(allowance_units, 0) * remaining_fraction_numerator
	var segments := 0
	if remaining_fraction_numerator > 0 and allowance_units > 0:
		segments = clampi(_ceil_div(SEGMENTS * remaining_fraction_numerator, denominator), 1, SEGMENTS)
	var color := EXHAUSTED
	if remaining_units_numerator > GREEN_THRESHOLD_UNITS * denominator:
		color = GREEN
	elif remaining_units_numerator > YELLOW_THRESHOLD_UNITS * denominator:
		color = YELLOW
	elif remaining_fraction_numerator > 0 and allowance_units > 0:
		color = RED
	return {
		"allowance_units": maxi(allowance_units, 0),
		"remaining_numerator": remaining_units_numerator,
		"denominator": denominator,
		"segments": segments,
		"color": color,
		"exhausted": segments == 0,
	}

## Draw a portrait ring with evenly spaced sectors and no text or numeric labels.
static func draw(canvas: CanvasItem, center: Vector2, radius: float, description: Dictionary,
		line_width := 2.0) -> void:
	var visible_segments: int = description.segments
	var color: Color = description.color
	for index in SEGMENTS:
		var start_angle := -PI / 2.0 + TAU * float(index) / SEGMENTS + 0.065
		var end_angle := -PI / 2.0 + TAU * float(index + 1) / SEGMENTS - 0.065
		var segment_color := color if index < visible_segments else Color(color, 0.22)
		canvas.draw_arc(center, radius, start_angle, end_angle, 5, segment_color, line_width, true)

static func _ceil_div(numerator: int, denominator: int) -> int:
	return ceili(float(numerator) / float(denominator))
