extends RefCounted

const Economy = preload("res://scripts/core/economy.gd")

const CYCLE_DAYS := 5
const LINES := {
    "spearmen": {"building": "Barracks", "price": 10, "batch": 16, "cap": 32},
    "archers": {"building": "Archery Range", "price": 25, "batch": 8, "cap": 16},
    "cavalry": {"building": "Stables", "price": 60, "batch": 4, "cap": 8},
    "giant_eagles": {"building": "Aerie", "price": 200, "batch": 2, "cap": 4},
    "heavy_shooters": {"building": "Siege Workshop", "price": 375, "batch": 1, "cap": 2},
}

static func advance(capital: Dictionary, newly_completed := "") -> void:
    if Economy.is_occupied(capital):
        return
    for troop: String in capital.production:
        var line: Dictionary = LINES[troop]
        if troop == newly_completed or not capital.buildings.has(line.building):
            continue
        var stock: Dictionary = capital.production[troop]
        stock.days_remaining -= 1
        if stock.days_remaining == 0:
            stock.reserve = mini(stock.reserve + line.batch, line.cap)
            stock.days_remaining = CYCLE_DAYS
