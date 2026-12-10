extends RefCounted

const MAP_SIZE := Vector2i(24, 24)
const STARTING_HERO_CLASS := "Warlord"

static func create_factions() -> Dictionary:
    return {
        1: _create_faction("Human", Vector2i(4, 4)),
        2: _create_faction("Orc", Vector2i(19, 19)),
    }

static func _create_faction(civilization: String, capital_tile: Vector2i) -> Dictionary:
    return {
        "civilization": civilization,
        "gold": 400,
        "hero": {
            "class": STARTING_HERO_CLASS,
            "level": 1,
            "tile": capital_tile,
            "army": {"spearmen": 8, "archers": 8},
        },
        "capital": {
            "tile": capital_tile,
            "buildings": ["Tavern", "Barracks"],
            "garrison": {"spearmen": 10},
            "barracks": {"spearmen_reserve": 12, "days_remaining": 5},
        },
    }
