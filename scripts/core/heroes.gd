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

## Most of what a rank gives comes at levels 5 and 10, which heroes reach in an ordinary campaign (#892).
const MILESTONES := {
    "Warlord": {
        5: {"title": "Captain", "description": "+15% leadership and +10% troop attack",
            "leadership_percent": 15, "attack_bonus": 0.10},
        10: {"title": "General", "description": "+15% troop attack, and +25% more against settlements",
            "attack_bonus": 0.15, "siege_attack": 0.25},
        15: {"title": "Field Marshal", "description": "+40% leadership, +20% troop attack and +10% troop defense",
            "leadership_percent": 40, "attack_bonus": 0.20, "defense_bonus": 0.10},
        20: {"title": "Supreme Commander", "description": "First strike: enemies deal no damage in the first round. +30% troop attack, +15% troop defense and +30% leadership",
            "first_strike": 1, "attack_bonus": 0.30, "defense_bonus": 0.15, "leadership_percent": 30},
    },
    "Warden": {
        5: {"title": "Guardian", "description": "+15% troop defense and +10% leadership",
            "defense_bonus": 0.15, "leadership_percent": 10},
        10: {"title": "Sentinel", "description": "+30% troop defense in settlements, and 20% of the troops lost in a victory return",
            "siege_defense": 0.30, "casualty_recovery": 20},
        15: {"title": "Protector", "description": "+40% leadership, +25% troop defense and +10% troop attack",
            "leadership_percent": 40, "defense_bonus": 0.25, "attack_bonus": 0.10},
        20: {"title": "Grand Guardian", "description": "Another 30% of the troops lost in a victory return. +30% troop defense, +15% troop attack and +30% leadership",
            "casualty_recovery": 30, "defense_bonus": 0.30, "attack_bonus": 0.15, "leadership_percent": 30},
    },
    "Ranger": {
        5: {"title": "Pathfinder", "description": "No forest movement penalty and +1 movement",
            "forest_travel": 1, "movement_bonus": 1},
        10: {"title": "Trailblazer", "description": "No hills, snow or swamp movement penalties", "rough_travel": 1},
        15: {"title": "Explorer", "description": "+5 movement and +2 scouting", "movement_bonus": 5, "scouting": 2},
        20: {"title": "Master of the Wild", "description": "The whole army crosses mountains and water. +3 movement and +25% leadership",
            "wind_travel": 1, "movement_bonus": 3, "leadership_percent": 25},
    },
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
        "equipment": {}, "backpack": [], "visited_improvements": {}, "hp": BASE_HP, "max_hp": BASE_HP,
        "level_options": [],
    })
    return hero

static func highest(heroes: Array, attribute: String) -> int:
    var value := 0
    for hero: Dictionary in heroes:
        value = maxi(value, hero[attribute] + int(Artifacts.bonus(hero, attribute) + milestone_bonus(hero, attribute)))
    return value

static func resurrection_price(hero: Dictionary) -> int:
    return 500 + 50 * int(hero.level)

static func unlocked_milestones(hero: Dictionary) -> Array[Dictionary]:
    var unlocked: Array[Dictionary] = []
    var milestones: Dictionary = MILESTONES.get(hero.class, {})
    for level: int in milestones:
        if level <= hero.get("level", 1):
            unlocked.append(milestones[level])
    return unlocked

static func milestone_bonus(hero: Dictionary, attribute: String) -> float:
    var total := 0.0
    for milestone in unlocked_milestones(hero):
        total += milestone.get(attribute, 0)
    return total

static func experience_for_level(level: int) -> int:
    return 35 * level * (level - 1)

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

## A hero saved under a slower table may already have the experience for the next level.
static func offer_due_level(hero: Dictionary, match_seed: int) -> void:
    if hero.has("experience") and CLASS_PREFERENCES.has(hero.get("class")):
        _offer_next_level(hero, match_seed)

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
