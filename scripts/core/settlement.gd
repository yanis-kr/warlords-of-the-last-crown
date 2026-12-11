extends RefCounted

static func create(tile: Vector2i, civilization: String, owner: int, defenders: Dictionary) -> Dictionary:
    return {
        "tile": tile,
        "owner": owner,
        "civilization": civilization,
        "occupation_turns": 0,
        "occupied_this_turn": false,
        "buildings": [],
        "garrison": defenders.duplicate(),
        "garrison_capacity": 20,
        "garrison_fatigue": {},
        "production": {},
    }
