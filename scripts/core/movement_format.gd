extends RefCounted

## One formatter for movement points (TAD v0.12 3.6). Movement is stored in quarter points
## (Movement.UNITS_PER_POINT); every screen shows remaining / maximum MP as readable decimals.

const UNITS_PER_POINT := 4

## Readable decimal of a point value: 7 -> "7", 1.5 -> "1.5", 0.75 -> "0.75".
static func points(value: float) -> String:
    var rounded := snappedf(value, 0.01)
    var text := "%.2f" % rounded
    while text.ends_with("0") and text.contains("."):
        text = text.substr(0, text.length() - 1)
    if text.ends_with("."):
        text = text.substr(0, text.length() - 1)
    return text

static func from_units(units: int) -> String:
    return points(float(units) / UNITS_PER_POINT)

## "0.75 / 10 MP" from quantities in quarter-point units.
static func remaining_of_max(remaining_units: int, maximum_units: int) -> String:
    return "%s / %s MP" % [from_units(remaining_units), from_units(maximum_units)]

## Same from the engine's remaining fraction (numerator / (denominator * UNITS_PER_POINT) points).
static func fraction_points(numerator: int, denominator: int) -> String:
    return points(float(numerator) / float(maxi(denominator, 1) * UNITS_PER_POINT))

## Explicit refusal text, e.g. "Attack requires 1 MP. You have 0.75 MP remaining."
static func shortfall(action: String, required_units: int, remaining_units: int) -> String:
    return "%s requires %s MP. You have %s MP remaining." % [action, from_units(required_units), from_units(remaining_units)]
