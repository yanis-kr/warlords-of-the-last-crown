extends RefCounted

## TAD v0.13 §5: the exact movement frame. Replaces the v0.12 circular-ring assertions (which called 2.25 MP yellow;
## v0.13 draws it red because the red band is (0, 3] absolute movement points).

const Ring = preload("res://scripts/ui/movement_ring.gd")

# [movement points, expected fraction of the frame, expected band, expected purple fraction]
const CASES := [
	[0.0, 0.0, "none", 0.0],
	[0.25, 1.0 / 48.0, "red", 0.0],
	[1.0, 1.0 / 12.0, "red", 0.0],
	[2.0, 1.0 / 6.0, "red", 0.0],
	[3.0, 0.25, "red", 0.0],
	[3.25, 13.0 / 48.0, "yellow", 0.0],
	[6.0, 0.5, "yellow", 0.0],
	[6.25, 25.0 / 48.0, "green", 0.0],
	[9.0, 0.75, "green", 0.0],
	[12.0, 1.0, "green", 0.0],
	[15.0, 1.0, "green", 0.25],
	[18.0, 1.0, "green", 0.5],
	[24.0, 1.0, "green", 1.0],
	[30.0, 1.0, "green", 1.0],
]

static func _describe(mp: float) -> Dictionary:
	# Allowance 40 MP in units (160), with spent/denominator chosen so that remaining MP is exact (quarter points).
	var allowance_units := 160
	var remaining_units := int(round(mp * 4.0))
	return Ring.describe_fraction(allowance_units, Vector2i(allowance_units - remaining_units, allowance_units))

static func run(check: Callable) -> void:
	for item: Array in CASES:
		var display := _describe(item[0])
		check.call(is_equal_approx(display.mp, item[0]) and is_equal_approx(display.fraction, item[1])
			and display.band == item[2] and is_equal_approx(display.purple_fraction, item[3]),
			"movement frame at %s MP: fraction %.4f, %s band, purple %.2f" % [item[0], item[1], item[2], item[3]])
	check.call(_describe(0.0).exhausted and not _describe(0.25).exhausted,
		"zero movement is exhausted and a quarter point is not")
	check.call(_describe(3.0).color == Ring.RED and _describe(3.25).color == Ring.YELLOW
		and _describe(6.0).color == Ring.YELLOW and _describe(6.25).color == Ring.GREEN,
		"band boundaries 3 and 6 are exact (red to 3, yellow to 6, green above)")
	check.call(Ring.describe_fraction(64, Vector2i(1, 4)).band == "green"
		and Ring.describe_fraction(32, Vector2i(1, 4)).band == "yellow",
		"bands are absolute movement points, not a share of the daily allowance")
	# Geometry: clockwise from the top midpoint, one twelfth of the perimeter per whole point.
	var half := 10.0
	check.call(Ring.point_at(half, 0.0).is_equal_approx(Vector2(0, -half)), "the trace starts at the top midpoint")
	check.call(Ring.point_at(half, half).is_equal_approx(Vector2(half, -half)), "the first corner is top-right (clockwise)")
	check.call(Ring.point_at(half, half * 4.0).is_equal_approx(Vector2(0, half)),
		"6 MP (half the perimeter) ends at the bottom midpoint")
	check.call(Ring.point_at(half, half * 8.0).is_equal_approx(Vector2(0, -half)), "the full trace closes at the start")
	var twelfth := half * 8.0 / 12.0
	check.call(Ring.point_at(half, twelfth * 6.0).is_equal_approx(Ring.point_at(half, half * 4.0)),
		"six whole points reach the same place as half the perimeter")
	check.call(Ring.polyline(half, 0.0).is_empty(), "zero fraction draws nothing")
	var quarter := Ring.polyline(half, 0.25)
	check.call(quarter.size() == 3 and quarter[0].is_equal_approx(Vector2(0, -half))
		and quarter[1].is_equal_approx(Vector2(half, -half)) and quarter[2].is_equal_approx(Vector2(half, 0)),
		"a quarter frame (3 MP) has a start, one corner and an end on the right edge midpoint")
	var half_frame := Ring.polyline(half, 0.5)
	check.call(half_frame.size() == 4 and half_frame[3].is_equal_approx(Vector2(0, half)),
		"a half frame (6 MP) passes two corners and ends at the bottom midpoint")
	var full := Ring.polyline(half, 1.0)
	check.call(full.size() == 6 and full[0].is_equal_approx(full[5]), "a full frame passes four corners and closes")
	check.call(_describe(6.0).text.contains("6 movement points remaining") and _describe(6.0).text.contains("yellow")
		and _describe(6.0).text.contains("half frame"), "the spoken description names the points, band and extent")
