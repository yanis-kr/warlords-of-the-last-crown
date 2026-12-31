extends RefCounted

## TAD 31.6 exact movement frame. The remaining movement points trace the perimeter of the square hero portrait
## clockwise from the top midpoint, one twelfth of the perimeter per whole point, so the frame length is an
## absolute measure and never a share of the daily allowance. Bands (whole frame): (0, 3] red, (3, 6] yellow,
## (6, 12] green. Beyond 12 a purple second pass of (MP - 12) / 12 of the perimeter lies over the full green frame,
## capped at a full purple frame at 24 points. The class keeps its v0.12 name so call sites stay stable.

const Movement = preload("res://scripts/core/movement.gd")

const MP_PER_PERIMETER := 12.0
const RED_LIMIT_MP := 3
const YELLOW_LIMIT_MP := 6
const GREEN_LIMIT_MP := 12
const GREEN := Color("62c46a")
const YELLOW := Color("efc84a")
const RED := Color("e0553f")
const PURPLE := Color("a46be0")
const EXHAUSTED := Color("aab0b8")
const TRACK := Color(0.05, 0.04, 0.03, 0.55)

## Return the exact remaining fraction and presentation for one army. The numerator/denominator pair keeps the
## movement fractions that the movement engine floors when it checks whether a step is affordable.
static func describe(army: Dictionary) -> Dictionary:
	var spent: Vector2i = army.get("movement_spent", Vector2i.ZERO)
	var allowance: int = Movement.army_allowance(army)
	if army.has("troop_spent"):
		return describe_fraction(Movement.army_remaining(army), Vector2i(0, 1))
	return describe_fraction(allowance, spent)

static func describe_fraction(allowance_units: int, spent: Vector2i) -> Dictionary:
	var denominator: int = maxi(spent.y, 1)
	var remaining_fraction_numerator: int = clampi(denominator - spent.x, 0, denominator)
	var remaining_units_numerator: int = maxi(allowance_units, 0) * remaining_fraction_numerator
	# Integer maths: one movement point is four units, so MP = remaining_units_numerator / (4 * denominator).
	var quarter_points: int = remaining_units_numerator  # remaining MP * 4 * denominator
	var unit := 4 * denominator
	var band := "none"
	var color := EXHAUSTED
	if quarter_points > 0:
		if quarter_points <= RED_LIMIT_MP * unit:
			band = "red"
			color = RED
		elif quarter_points <= YELLOW_LIMIT_MP * unit:
			band = "yellow"
			color = YELLOW
		else:
			band = "green"
			color = GREEN
	var mp := float(quarter_points) / float(unit)
	var first_pass := clampf(mp / MP_PER_PERIMETER, 0.0, 1.0)
	var second_pass := clampf((mp - GREEN_LIMIT_MP) / MP_PER_PERIMETER, 0.0, 1.0)
	return {
		"allowance_units": maxi(allowance_units, 0),
		"remaining_numerator": remaining_units_numerator,
		"denominator": denominator,
		"mp": mp,
		"fraction": first_pass,
		"purple_fraction": second_pass,
		"band": band,
		"color": color,
		"exhausted": quarter_points <= 0,
		"text": _spoken(mp, band, first_pass, second_pass),
	}

static func _spoken(mp: float, band: String, first_pass: float, second_pass: float) -> String:
	if band == "none":
		return "no movement points remaining"
	var points := ("%d" % int(mp)) if is_equal_approx(mp, round(mp)) else ("%.2f" % mp)
	var extent := "full frame" if first_pass >= 1.0 else ("%d%% of the frame" % int(round(first_pass * 100.0)))
	if first_pass > 0.499 and first_pass < 0.501:
		extent = "half frame"
	var text := "%s movement points remaining, %s band, %s" % [points, band, extent]
	if second_pass > 0.0:
		text += ", plus a purple second pass of %d%%" % int(round(second_pass * 100.0))
	return text

## Point on the perimeter of a square of half-extent `half` centred on the origin, `distance` along the trace from the
## top midpoint, clockwise (in screen space, y grows downwards: top -> right -> bottom -> left).
static func point_at(half: float, distance: float) -> Vector2:
	var side := half * 2.0
	var perimeter := side * 4.0
	var d := fposmod(distance, perimeter)
	if d <= half:
		return Vector2(d, -half)
	d -= half
	if d <= side:
		return Vector2(half, -half + d)
	d -= side
	if d <= side:
		return Vector2(half - d, half)
	d -= side
	if d <= side:
		return Vector2(-half, half - d)
	d -= side
	return Vector2(-half + d, -half)

## Polyline of the first `fraction` of the perimeter: start, every square corner passed, and the end point.
static func polyline(half: float, fraction: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var perimeter := half * 8.0
	var length := clampf(fraction, 0.0, 1.0) * perimeter
	if length <= 0.0:
		return points
	points.append(point_at(half, 0.0))
	# Corners sit at half, 3 * half, 5 * half and 7 * half along the trace (top-right, bottom-right, bottom-left,
	# top-left), and the trace closes back at the start at 8 * half.
	for corner in [half, half * 3.0, half * 5.0, half * 7.0]:
		if corner < length:
			points.append(point_at(half, corner))
	points.append(point_at(half, length) if length < perimeter else point_at(half, 0.0))
	return points

## Draw the frame around a portrait. `half` is half the portrait's side; the trace is inset by half the line width so it
## lies inside the portrait's outer edge.
static func draw(canvas: CanvasItem, center: Vector2, half: float, description: Dictionary, line_width := 3.0) -> void:
	var inset := half - line_width * 0.5
	var track := PackedVector2Array([Vector2(-inset, -inset), Vector2(inset, -inset), Vector2(inset, inset),
		Vector2(-inset, inset), Vector2(-inset, -inset)])
	for index in track.size():
		track[index] += center
	canvas.draw_polyline(track, TRACK, line_width, true)
	_draw_pass(canvas, center, inset, description.fraction, description.color, line_width)
	if description.purple_fraction > 0.0:
		_draw_pass(canvas, center, inset, description.purple_fraction, PURPLE, line_width)

static func _draw_pass(canvas: CanvasItem, center: Vector2, inset: float, fraction: float, color: Color,
		line_width: float) -> void:
	var line := polyline(inset, fraction)
	if line.size() < 2:
		return
	for index in line.size():
		line[index] += center
	canvas.draw_polyline(line, color, line_width, true)
	for end in [line[0], line[line.size() - 1]]:
		canvas.draw_circle(end, line_width * 0.5, color)
