extends RefCounted

const Economy = preload("res://scripts/core/economy.gd")

const CYCLE_DAYS := 5
# TAD 16.3: high tiers are proposed first; this also fixes tie ordering.
const RECRUIT_ALL_ORDER := ["heavy_shooters", "giant_eagles", "cavalry", "archers", "spearmen"]
const LINES := {
    "spearmen": {"building": "Barracks", "price": 10, "batch": 16, "cap": 32},
    "archers": {"building": "Archery Range", "price": 25, "batch": 8, "cap": 16},
    "cavalry": {"building": "Stables", "price": 60, "batch": 4, "cap": 8},
    "giant_eagles": {"building": "Aerie", "price": 200, "batch": 2, "cap": 4},
    "heavy_shooters": {"building": "Siege Workshop", "price": 375, "batch": 1, "cap": 2},
}

const NEUTRAL_LINES := {
    "spearmen": LINES.spearmen,
    "archers": LINES.archers,
    "cavalry": LINES.cavalry,
    "giant_eagles": LINES.giant_eagles,
    "dragons": {"price": 1000, "batch": 1, "cap": 1},
}
const DRAGON_CYCLE_DAYS := 10

## A week is as long as a production cycle (TAD 5). Day 1 is the first day of Week 1.
static func week_of(day: int) -> int:
    return floori((day - 1) / float(CYCLE_DAYS)) + 1

static func day_of_week(day: int) -> int:
    return posmod(day - 1, CYCLE_DAYS) + 1

static func advance_neutral(locations: Dictionary) -> void:
    for site: Dictionary in locations.values():
        var production: Dictionary = site.get("production", {})
        for troop: String in production:
            _advance_stock(production[troop], NEUTRAL_LINES[troop], site.cycle_days)

static func advance(capital: Dictionary, newly_completed := "") -> Dictionary:
    var restocked := {}
    if Economy.is_occupied(capital):
        return restocked
    for troop: String in capital.production:
        var line: Dictionary = LINES[troop]
        if troop == newly_completed or not capital.buildings.has(line.building):
            continue
        var stock: Dictionary = capital.production[troop]
        var previous: int = stock.reserve
        _advance_stock(stock, line, CYCLE_DAYS)
        if stock.reserve > previous:
            restocked[troop] = stock.reserve - previous
    return restocked

static func _advance_stock(stock: Dictionary, line: Dictionary, cycle_days: int) -> void:
    stock.days_remaining -= 1
    if stock.days_remaining == 0:
        stock.reserve = mini(stock.reserve + line.batch, line.cap)
        stock.days_remaining = cycle_days
