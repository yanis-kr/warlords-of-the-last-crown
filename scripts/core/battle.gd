extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

enum Outcome { ATTACKER_WINS, DEFENDER_WINS, MUTUAL_ELIMINATION }

# In TAD casualty order. Faction equivalents share a troop key.
const TROOPS := {
    "spearmen": {"attack": 1, "defense": 8, "hp": 10},
    "archers": {"attack": 4, "defense": 1, "hp": 8},
    "cavalry": {"attack": 6, "defense": 5, "hp": 15},
    "giant_eagles": {"attack": 8, "defense": 6, "hp": 20},
    "dragons": {"attack": 30, "defense": 25, "hp": 100},
    "heavy_shooters": {"attack": 20, "defense": 12, "hp": 40},
}
const COMMANDERS := {
    "Warlord": {"attack_bonus": 0.10, "defense_bonus": 0.0},
    "Warden": {"attack_bonus": 0.0, "defense_bonus": 0.10},
    "Ranger": {"attack_bonus": 0.0, "defense_bonus": 0.0},
}
const HERO_ATTACK := 10
const HERO_DEFENSE := 10
const HERO_HP := Heroes.BASE_HP

static func resolve(attacker: Dictionary, defender: Dictionary, battle_seed: int,
        wall_defense := 0, at_settlement := false) -> Dictionary:
    if not _supported(attacker) or not _supported(defender):
        return {}
    var rng := RandomNumberGenerator.new()
    rng.seed = battle_seed
    var attacking := _combatants(attacker)
    var defending := _combatants(defender)
    var rounds: Array[Dictionary] = []
    while not attacking.is_empty() and not defending.is_empty():
        var attacker_multiplier := rng.randf_range(0.8, 1.2)
        var defender_multiplier := rng.randf_range(0.8, 1.2)
        var attack_raw := _attack(attacking, at_settlement) * attacker_multiplier
        var defense_raw := _attack(defending) * defender_multiplier
        var attacker_loss := _damage(attacking, defense_raw, 0)
        var defender_loss := _damage(defending, attack_raw, wall_defense, at_settlement)
        rounds.append({
            "attacker_raw": attack_raw,
            "defender_raw": defense_raw,
            "attacker_multiplier": attacker_multiplier,
            "defender_multiplier": defender_multiplier,
            "attacker_loss": attacker_loss,
            "defender_loss": defender_loss,
        })
    var outcome := Outcome.MUTUAL_ELIMINATION
    if not attacking.is_empty():
        outcome = Outcome.ATTACKER_WINS
    elif not defending.is_empty():
        outcome = Outcome.DEFENDER_WINS
    return {
        "outcome": outcome,
        "rounds": rounds,
        "initial": [_force_counts(attacker), _force_counts(defender)],
        "attacker": _survivors(attacking),
        "defender": _survivors(defending),
    }

static func resolve_encounter(attacker: Dictionary, defender: Dictionary, battle_seed: int,
        walls: int, at_settlement: bool, ground: bool) -> Dictionary:
    var result := resolve(attacker, defender, battle_seed, walls, at_settlement)
    if result.is_empty():
        return {}
    if not ground and not Movement.can_fly(result.attacker.troops):
        _strand_heroes(result.attacker)
        if result.outcome == Outcome.ATTACKER_WINS and result.attacker.heroes.is_empty():
            result.outcome = Outcome.MUTUAL_ELIMINATION
    if not ground and not Movement.can_fly(result.defender.troops):
        _strand_heroes(result.defender)
        if result.outcome == Outcome.DEFENDER_WINS and result.defender.troops.is_empty():
            result.outcome = Outcome.MUTUAL_ELIMINATION
    var saved := {}
    match result.outcome:
        Outcome.ATTACKER_WINS:
            saved = save_casualties(attacker, result.attacker)
        Outcome.DEFENDER_WINS:
            saved = save_casualties(defender, result.defender)
    if not saved.is_empty():
        result.saved_troops = saved
    return result

static func _strand_heroes(army: Dictionary) -> void:
    var stranded: Array[int] = []
    for hero: Dictionary in army.heroes:
        stranded.append(hero.id)
    if not stranded.is_empty():
        army.stranded_hero_ids = stranded
        army.heroes.clear()

static func _force_counts(army: Dictionary) -> Dictionary:
    return {"troops": army.troops.duplicate(), "heroes": army.heroes.size()}

static func estimate(attacker: Dictionary, defender: Dictionary, wall_defense := 0, at_settlement := false) -> String:
    if not _supported(attacker) or not _supported(defender):
        return ""
    var attacking := _power(_combatants(attacker), 0, at_settlement, false)
    var defending := _power(_combatants(defender), wall_defense, false, at_settlement)
    if defending == 0.0:
        return "Undefended"
    if attacking >= defending * 1.25:
        return "Favorable"
    if defending >= attacking * 1.25:
        return "Risky"
    return "Even"

static func _power(units: Array[Dictionary], wall_defense: int, siege_attack: bool, siege_defense: bool) -> float:
    var bonus := _bonus(units, "defense_bonus", "siege_defense" if siege_defense else "")
    var durability := 0.0
    for unit: Dictionary in units:
        durability += unit.hp * _durability_factor(unit, bonus, wall_defense)
    return _attack(units, siege_attack) * sqrt(durability)

static func _supported(army: Dictionary) -> bool:
    for troop: String in army.troops:
        var quantity = army.troops[troop]
        if typeof(quantity) != TYPE_INT or quantity < 0 or (quantity > 0 and not TROOPS.has(troop)):
            return false
    for hero: Dictionary in army.heroes:
        if not COMMANDERS.has(hero.class) or hero.get("attack", HERO_ATTACK) <= 0 \
                or hero.get("defense", HERO_DEFENSE) < 0 or hero.get("hp", HERO_HP) <= 0:
            return false
    return true

static func _combatants(army: Dictionary) -> Array[Dictionary]:
    var units: Array[Dictionary] = []
    for troop: String in TROOPS:
        var stats: Dictionary = TROOPS[troop]
        for i in range(army.troops.get(troop, 0)):
            units.append({"troop": troop, "attack": stats.attack, "defense": stats.defense, "hp": float(stats.hp)})
    var heroes: Array = army.heroes.duplicate()
    heroes.sort_custom(_weaker_hero)
    for hero: Dictionary in heroes:
        units.append({
            "hero": hero,
            "attack": _personal_stat(hero, "attack", HERO_ATTACK),
            "defense": _personal_stat(hero, "defense", HERO_DEFENSE),
            "hp": float(hero.get("hp", HERO_HP)),
        })
    return units

static func _personal_stat(hero: Dictionary, attribute: String, base: int) -> int:
    return hero.get(attribute, base) + int(Artifacts.bonus(hero, attribute))

static func _weaker_hero(first: Dictionary, second: Dictionary) -> bool:
    var first_defense: int = _personal_stat(first, "defense", HERO_DEFENSE)
    var second_defense: int = _personal_stat(second, "defense", HERO_DEFENSE)
    if first_defense != second_defense:
        return first_defense < second_defense
    var first_attack: int = _personal_stat(first, "attack", HERO_ATTACK)
    var second_attack: int = _personal_stat(second, "attack", HERO_ATTACK)
    if first_attack != second_attack:
        return first_attack < second_attack
    return first.id < second.id

static func _attack(units: Array[Dictionary], siege := false) -> float:
    var ordinary := 0
    var personal := 0
    for unit: Dictionary in units:
        if unit.has("hero"):
            personal += unit.attack
        else:
            ordinary += unit.attack
    return ordinary * (1.0 + _bonus(units, "attack_bonus", "siege_attack" if siege else "")) + personal

static func _bonus(units: Array[Dictionary], stat: String, siege_stat := "") -> float:
    var highest := 0.0
    for unit: Dictionary in units:
        if unit.has("hero"):
            var bonus: float = COMMANDERS[unit.hero.class][stat] + unit.hero.get(stat, 0.0)
            bonus += Artifacts.bonus(unit.hero, stat) + Heroes.milestone_bonus(unit.hero, stat)
            if not siege_stat.is_empty():
                bonus += Heroes.milestone_bonus(unit.hero, siege_stat)
            highest = maxf(highest, bonus)
    return highest

static func _damage(units: Array[Dictionary], raw: float, wall_defense: int, in_settlement := false) -> Dictionary:
    var defense_bonus := _bonus(units, "defense_bonus", "siege_defense" if in_settlement else "")
    var loss := {"hp": 0.0, "troops": {}, "hero_ids": []}
    while raw > 0.0 and not units.is_empty():
        var unit: Dictionary = units.front()
        var durability_factor := _durability_factor(unit, defense_bonus, wall_defense)
        var required: float = unit.hp * durability_factor
        if raw < required:
            var injury := raw / durability_factor
            unit.hp -= injury
            loss.hp += injury
            break
        raw -= required
        loss.hp += unit.hp
        if unit.has("hero"):
            loss.hero_ids.append(unit.hero.id)
        else:
            loss.troops[unit.troop] = loss.troops.get(unit.troop, 0) + 1
        units.pop_front()
    return loss

static func _durability_factor(unit: Dictionary, defense_bonus: float, wall_defense: int) -> float:
    var ordinary_bonus := 1.0 if unit.has("hero") else 1.0 + defense_bonus
    return 1.0 + (unit.defense * ordinary_bonus + wall_defense) / 20.0

static func _survivors(units: Array[Dictionary]) -> Dictionary:
    var result := {"troops": {}, "heroes": []}
    for unit: Dictionary in units:
        if unit.has("hero"):
            result.heroes.append(unit.hero.duplicate(true))
        else:
            result.troops[unit.troop] = result.troops.get(unit.troop, 0) + 1
    return result

static func save_casualties(original: Dictionary, survivors: Dictionary) -> Dictionary:
    if not survivors.heroes.any(func(hero: Dictionary) -> bool:
            return Heroes.milestone_bonus(hero, "casualty_recovery") > 0):
        return {}
    var saved := {}
    var losses := 0
    for troop: String in TROOPS:
        var remaining: int = survivors.troops.get(troop, 0)
        var lost: int = original.troops.get(troop, 0) - remaining
        # Every fifth casualty in the existing troop order is saved.
        @warning_ignore("integer_division")
        var count := (losses + lost) / 5 - losses / 5
        losses += lost
        if count > 0:
            saved[troop] = count
            survivors.troops[troop] = remaining + count
    return saved
