extends RefCounted

const BASIC_FACTION_INCOME := 125
const BASE_SETTLEMENT_INCOME := 75

static func is_occupied(capital: Dictionary) -> bool:
    return capital.occupation_turns > 0 or capital.occupied_this_turn

static func begin_turn(capital: Dictionary) -> void:
    capital.occupied_this_turn = capital.occupation_turns > 0
    if capital.occupied_this_turn:
        capital.occupation_turns -= 1

## Income the settlement yields once occupation ends (TAD 18.2 shows it while it is zero).
static func normal_income(capital: Dictionary) -> int:
    var normal := capital.duplicate()
    normal.occupation_turns = 0
    normal.occupied_this_turn = false
    return settlement_income(normal)

## First day normal income and production resume: the occupied faction turns follow the
## current day, then one normal turn. Returns 0 when the settlement is not occupied.
static func resume_day(capital: Dictionary, day: int) -> int:
    if not is_occupied(capital):
        return 0
    return day + int(capital.occupation_turns) + 1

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

static func faction_income(capitals: Array[Dictionary], settlement_bonus_percent := 0) -> int:
    var settlement_total := 0
    for capital in capitals:
        settlement_total += settlement_income(capital)
    if settlement_total == 0:
        return 0
    @warning_ignore("integer_division")
    var settlement_bonus := settlement_total * settlement_bonus_percent / 100
    return BASIC_FACTION_INCOME + settlement_total + settlement_bonus
