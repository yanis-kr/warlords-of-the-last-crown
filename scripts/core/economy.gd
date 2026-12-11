extends RefCounted

const BASIC_FACTION_INCOME := 125
const BASE_SETTLEMENT_INCOME := 75

static func is_occupied(capital: Dictionary) -> bool:
    return capital.occupation_turns > 0 or capital.occupied_this_turn

static func begin_turn(capital: Dictionary) -> void:
    capital.occupied_this_turn = capital.occupation_turns > 0
    if capital.occupied_this_turn:
        capital.occupation_turns -= 1

static func settlement_income(capital: Dictionary) -> int:
    if is_occupied(capital):
        return 0
    var buildings: Array = capital.buildings
    var income := BASE_SETTLEMENT_INCOME
    if "Market" in buildings:
        income += 50
    if "City Hall" in buildings:
        income += 150
    elif "Town Hall" in buildings:
        income += 75
    return income

static func faction_income(capitals: Array[Dictionary]) -> int:
    var settlement_total := 0
    for capital in capitals:
        settlement_total += settlement_income(capital)
    return 0 if settlement_total == 0 else BASIC_FACTION_INCOME + settlement_total
