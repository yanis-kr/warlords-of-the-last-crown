extends RefCounted

const Artifacts = preload("res://scripts/core/artifacts.gd")

const BASE_HP := 55
const MAX_LEVEL := 20
const IMPROVEMENTS := {
    "attack_bonus": {"amount": 0.05, "description": "+5 percentage points troop attack"},
    "defense_bonus": {"amount": 0.05, "description": "+5 percentage points troop defense"},
    "leadership": {"amount": 20, "description": "+20 leadership"},
    "movement_bonus": {"amount": 1, "description": "+1 movement point"},
    "scouting": {"amount": 1, "description": "+1 scouting range"},
}
const CLASS_PREFERENCES := {
    "Warlord": ["attack_bonus", "leadership"],
    "Warden": ["defense_bonus", "leadership"],
    "Ranger": ["movement_bonus", "scouting"],
}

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
        "level_options": [],
    })
    return hero

static func highest(heroes: Array, attribute: String) -> int:
    var value := 0
    for hero: Dictionary in heroes:
        value = maxi(value, hero[attribute] + int(Artifacts.bonus(hero, attribute)))
    return value

static func experience_for_level(level: int) -> int:
    return 50 * level * (level - 1)

static func add_experience(hero: Dictionary, amount: int, match_seed: int) -> void:
    hero.experience = hero.get("experience", 0) + amount
    _offer_next_level(hero, match_seed)

static func improve(hero: Dictionary, attribute: String, match_seed: int) -> bool:
    if hero.get("level", 1) >= MAX_LEVEL or not hero.get("level_options", []).has(attribute):
        return false
    hero.level += 1
    hero[attribute] = hero.get(attribute, 0) + IMPROVEMENTS[attribute].amount
    hero.level_options.clear()
    _offer_next_level(hero, match_seed)
    return true

static func _offer_next_level(hero: Dictionary, match_seed: int) -> void:
    var next_level: int = hero.get("level", 1) + 1
    if next_level > MAX_LEVEL or hero.experience < experience_for_level(next_level) \
            or not hero.get("level_options", []).is_empty():
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = hash("%d/%d/%d" % [match_seed, hero.id, next_level])
    var options: Array[String] = []
    while options.size() < 3:
        var candidates: Array[String] = []
        for attribute: String in IMPROVEMENTS:
            if not options.has(attribute):
                var weight := 3 if attribute in CLASS_PREFERENCES[hero.class] else 1
                for i in weight:
                    candidates.append(attribute)
        options.append(candidates[rng.randi_range(0, candidates.size() - 1)])
    hero.level_options = options
