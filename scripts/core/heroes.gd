extends RefCounted

const Artifacts = preload("res://scripts/core/artifacts.gd")

const BASE_HP := 55

const CLASSES := {
    "Warlord": {"leadership": 60, "movement_bonus": 0, "scouting": 3},
    "Warden": {"leadership": 60, "movement_bonus": 0, "scouting": 3},
    "Ranger": {"leadership": 50, "movement_bonus": 1, "scouting": 4},
}

static func create(hero_id: int, hero_class: String, hero_name: String) -> Dictionary:
    var hero: Dictionary = CLASSES[hero_class].duplicate()
    hero.merge({
        "id": hero_id, "class": hero_class, "name": hero_name, "level": 1, "experience": 0,
        "equipment": {}, "backpack": [], "visited_improvements": {}, "hp": BASE_HP,
    })
    return hero

static func highest(heroes: Array, attribute: String) -> int:
    var value := 0
    for hero: Dictionary in heroes:
        value = maxi(value, hero[attribute] + int(Artifacts.bonus(hero, attribute)))
    return value
