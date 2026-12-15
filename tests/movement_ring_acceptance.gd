extends RefCounted

const Ring = preload("res://scripts/ui/movement_ring.gd")

static func run(check: Callable) -> void:
	var cases := [
		{"name": "exhausted", "allowance": 32, "spent": Vector2i(1, 1), "segments": 0, "color": Ring.EXHAUSTED},
		{"name": "0.25 MP", "allowance": 32, "spent": Vector2i(31, 32), "segments": 1, "color": Ring.RED},
		{"name": "2 MP", "allowance": 32, "spent": Vector2i(24, 32), "segments": 2, "color": Ring.RED},
		{"name": "2.25 MP", "allowance": 32, "spent": Vector2i(23, 32), "segments": 3, "color": Ring.YELLOW},
		{"name": "6 MP", "allowance": 32, "spent": Vector2i(8, 32), "segments": 6, "color": Ring.YELLOW},
		{"name": "6.25 MP", "allowance": 32, "spent": Vector2i(7, 32), "segments": 7, "color": Ring.GREEN},
	]
	for item: Dictionary in cases:
		var display := Ring.describe_fraction(item.allowance, item.spent)
		check.call(display.segments == item.segments and display.color == item.color,
			"movement ring uses the documented absolute threshold at %s" % item.name)
	var fractional := Ring.describe_fraction(32, Vector2i(127, 128))
	check.call(fractional.remaining_numerator > 0 and fractional.segments == 1
		and fractional.color == Ring.RED,
		"a positive remainder below one quarter point stays visible in red")
	var slower := Ring.describe_fraction(32, Vector2i(1, 4))
	var faster := Ring.describe_fraction(48, Vector2i(1, 4))
	check.call(slower.color == Ring.YELLOW and faster.color == Ring.GREEN
		and slower.segments == faster.segments,
		"absolute movement thresholds adapt to different army allowances")
