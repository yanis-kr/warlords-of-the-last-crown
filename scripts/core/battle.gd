extends RefCounted

const Movement = preload("res://scripts/core/movement.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

enum Outcome { ATTACKER_WINS, DEFENDER_WINS, MUTUAL_ELIMINATION }

# In TAD casualty order. Faction equivalents share a troop key.
const LAIR_DRAGON := {"attack": 100, "defense": 20, "hp": 250}
const TROOPS := {
    "spearmen": {"attack": 1, "defense": 8, "hp": 10},
    "archers": {"attack": 4, "defense": 1, "hp": 8},
    "cavalry": {"attack": 9, "defense": 5, "hp": 15},
    "giant_eagles": {"attack": 12, "defense": 6, "hp": 20},
    "dragons": {"attack": 145, "defense": 30, "hp": 320},
    "heavy_shooters": {"attack": 26, "defense": 12, "hp": 60},
}
const COMMANDERS := {
    "Warlord": {"attack_bonus": 0.10, "defense_bonus": 0.0},
    "Warden": {"attack_bonus": 0.0, "defense_bonus": 0.10},
    "Ranger": {"attack_bonus": 0.0, "defense_bonus": 0.0},
}
const HERO_ATTACK := 10
const HERO_DEFENSE := 10
const HERO_HP := Heroes.BASE_HP
const PLAYBACK_VERSION := 1
## What City Walls give everybody who defends the city: a flat defense, and percentages for the troops alone, which add to
## those of the leading hero and need no hero (owner, 2026-12-30, #926). A watchtower gives only its own flat defense.
const CITY_WALLS := {"defense": 5, "attack_bonus": 0.30, "defense_bonus": 0.30}

static func resolve(attacker: Dictionary, defender: Dictionary, battle_seed: int,
        wall_defense := 0, at_settlement := false, record_details := false) -> Dictionary:
    if not _supported(attacker) or not _supported(defender):
        return {}
    var rng := RandomNumberGenerator.new()
    rng.seed = battle_seed
    var attacking := _combatants(attacker)
    var defending := _combatants(defender)
    var rounds: Array[Dictionary] = []
    var first := _first_strike(attacking, defending)
    while not attacking.is_empty() and not defending.is_empty():
        var attacker_multiplier := rng.randf_range(0.8, 1.2)
        var defender_multiplier := rng.randf_range(0.8, 1.2)
        var detail: Dictionary = {}
        if record_details:
            detail = {
                "attacker_attack": {}, "defender_attack": {},
                "attacker_defense": {}, "defender_defense": {},
            }
        var attack_raw := _attack(attacking, at_settlement, detail.get("attacker_attack")) * attacker_multiplier
        var defense_raw := _attack(defending, false, detail.get("defender_attack"),
            _wall_bonus("attack_bonus", wall_defense, at_settlement)) * defender_multiplier
        if rounds.is_empty() and first > 0:
            defense_raw = 0.0
        elif rounds.is_empty() and first < 0:
            attack_raw = 0.0
        if record_details:
            _record_troops(attacking, detail.attacker_attack, attacker_multiplier)
            _record_troops(defending, detail.defender_attack, defender_multiplier)
        var attacker_loss := _damage(attacking, defense_raw, 0, false, detail.get("attacker_defense"))
        var defender_loss := _damage(defending, attack_raw, wall_defense, at_settlement, detail.get("defender_defense"))
        if record_details:
            _record_defense(detail.attacker_attack.troop_stats, detail.attacker_defense)
            _record_defense(detail.defender_attack.troop_stats, detail.defender_defense)
        var round := {
            "attacker_raw": attack_raw,
            "defender_raw": defense_raw,
            "attacker_multiplier": attacker_multiplier,
            "defender_multiplier": defender_multiplier,
            "attacker_loss": attacker_loss,
            "defender_loss": defender_loss,
        }
        if rounds.is_empty() and first != 0:
            round.first_strike = "attacker" if first > 0 else "defender"
        if not detail.is_empty():
            detail.attacker_left = _round_roster(attacking)
            detail.defender_left = _round_roster(defending)
            round.details = detail
        rounds.append(round)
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
        walls: int, at_settlement: bool, ground: bool, record_details := false) -> Dictionary:
    var result := resolve(attacker, defender, battle_seed, walls, at_settlement, record_details)
    if result.is_empty():
        return {}
    if not ground and not Movement.holds_air(result.attacker.troops, result.attacker.heroes):
        _strand_heroes(result.attacker)
        if result.outcome == Outcome.ATTACKER_WINS and result.attacker.heroes.is_empty():
            result.outcome = Outcome.MUTUAL_ELIMINATION
    if not ground and not Movement.holds_air(result.defender.troops, result.defender.heroes):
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

static func attacker_movement_units(report: Dictionary, viewer: int) -> Variant:
    var movement: Dictionary = report.get("attacker_movement", {})
    return movement.get("units") if movement.get("faction") == viewer else null

# Only committed campaign reports are detached and frozen. Resolver and
# preview results remain internal builders, with no playback version.
static func finalize_report(result: Dictionary) -> Dictionary:
    var report := result.duplicate(true)
    report.playback_version = PLAYBACK_VERSION
    report.detailed_rounds = report.rounds.filter(func(row: Dictionary) -> bool: return row.has("details")).size()
    _freeze(report)
    return report

static func _freeze(container: Variant) -> void:
    if container is Dictionary:
        for value: Variant in container.values():
            _freeze(value)
        container.make_read_only()
    elif container is Array:
        for value: Variant in container:
            _freeze(value)
        container.make_read_only()

static func _strand_heroes(army: Dictionary) -> void:
    var stranded: Array[int] = []
    for hero: Dictionary in army.heroes:
        stranded.append(hero.id)
    if not stranded.is_empty():
        army.stranded_hero_ids = stranded
        army.heroes.clear()

static func _force_counts(army: Dictionary) -> Dictionary:
    return {"troops": army.troops.duplicate(), "heroes": army.heroes.size()}

## One word for a fight. The strength of both sides decides first; then the word is checked against how the fight runs with
## average luck, because troops fall one after another and take their attack with them (#795): "Favorable" is also won with
## bad luck, "Risky" is also lost with good luck. It never looks at the battle's own random numbers.
static func estimate(attacker: Dictionary, defender: Dictionary, wall_defense := 0, at_settlement := false) -> String:
    if not _supported(attacker) or not _supported(defender):
        return ""
    var attackers := _combatants(attacker)
    var defenders := _combatants(defender)
    var attacking := _power(attackers, 0, at_settlement, false)
    var defending := _power(defenders, wall_defense, false, at_settlement)
    if defending == 0.0:
        return "Undefended"
    var ours := _ranks(attackers, 0, at_settlement, false)
    var theirs := _ranks(defenders, wall_defense, false, at_settlement)
    var first := _first_strike(attackers, defenders)
    if attacking >= defending * 1.25 and _wins(ours, theirs, -1.0, first):
        return "Favorable"
    return "Even" if _wins(ours, theirs, 1.0, first) else "Risky"

## 1 when only the attacker strikes first, -1 when only the defender does; two such heroes cancel each other out (#892).
static func _first_strike(attackers: Array[Dictionary], defenders: Array[Dictionary]) -> int:
    var leads := func(units: Array[Dictionary]) -> int:
        return int(units.any(func(unit: Dictionary) -> bool:
            return unit.has("hero") and Heroes.milestone_bonus(unit.hero, "first_strike") > 0))
    return leads.call(attackers) - leads.call(defenders)

## The percentage that City Walls add to the troops behind them; 0 without walls and outside a settlement.
static func _wall_bonus(stat: String, wall_defense: int, in_settlement: bool) -> float:
    return CITY_WALLS[stat] if in_settlement and wall_defense > 0 else 0.0

## An army as [count, attack of one, raw damage one takes] in the order in which it falls. Heroes fall last, so the bonus they
## give holds for as long as there are troops.
static func _ranks(units: Array[Dictionary], wall_defense: int, siege_attack: bool, siege_defense: bool) -> Array[Array]:
    var attack := 1.0 + _bonus(units, "attack_bonus", "siege_attack" if siege_attack else "", null,
        _wall_bonus("attack_bonus", wall_defense, siege_defense))
    var defense := _bonus(units, "defense_bonus", "siege_defense" if siege_defense else "", null,
        _wall_bonus("defense_bonus", wall_defense, siege_defense))
    var ranks: Array[Array] = []
    var last := ""
    for unit: Dictionary in units:
        var kind: String = unit.get("troop", "")
        if kind != "" and kind == last:
            ranks[-1][0] += 1
            continue
        last = kind
        ranks.append([1, unit.attack * (1.0 if kind == "" else attack), unit.hp * _durability_factor(unit, defense, wall_defense)])
    return ranks

## Whether the attacker has anybody left after a fight in which its luck is `luck` standard deviations from the average, and
## the defender's as far the other way. The luck of single rounds evens out, so over n rounds the sum moves by its root.
const LUCK := 0.1155  # the standard deviation of a round's multiplier, which lies evenly between 0.8 and 1.2

static func _wins(attacker: Array[Array], defender: Array[Array], luck: float, first_strike := 0) -> bool:
    var sides := [attacker.duplicate(true), defender.duplicate(true)]
    var hurt := [0.0, 0.0]  # what the first of each side has taken already
    var first := [0, 0]
    var rounds := 0
    while first[0] < sides[0].size() and first[1] < sides[1].size():
        rounds += 1
        var shift := luck * LUCK * (sqrt(rounds) - sqrt(rounds - 1))
        var blows := [0.0, 0.0]
        for side in 2:
            for index in range(first[side], sides[side].size()):
                blows[side] += sides[side][index][0] * sides[side][index][1]
        if rounds == 1 and first_strike != 0:
            blows[1 if first_strike > 0 else 0] = 0.0
        for side in 2:
            var raw: float = blows[1 - side] * (1.0 + (-shift if side == 0 else shift)) + hurt[side]
            while first[side] < sides[side].size():
                var rank: Array = sides[side][first[side]]
                var fallen := mini(rank[0], floori(raw / rank[2]))
                rank[0] -= fallen
                raw -= fallen * rank[2]
                if rank[0] > 0:
                    break
                first[side] += 1
            hurt[side] = raw
    return first[0] < sides[0].size()

static func _power(units: Array[Dictionary], wall_defense: int, siege_attack: bool, siege_defense: bool) -> float:
    var bonus := _bonus(units, "defense_bonus", "siege_defense" if siege_defense else "", null,
        _wall_bonus("defense_bonus", wall_defense, siege_defense))
    var durability := 0.0
    for unit: Dictionary in units:
        durability += unit.hp * _durability_factor(unit, bonus, wall_defense)
    return _attack(units, siege_attack, null, _wall_bonus("attack_bonus", wall_defense, siege_defense)) * sqrt(durability)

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
        var stats: Dictionary = LAIR_DRAGON if troop == "dragons" and army.get("lair", false) else TROOPS[troop]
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

static func _attack(units: Array[Dictionary], siege := false, detail: Variant = null, wall_bonus := 0.0) -> float:
    var ordinary := 0
    var personal := 0
    if detail != null:
        detail.hero_attacks = {}
    for unit: Dictionary in units:
        if unit.has("hero"):
            personal += unit.attack
            if detail != null:
                var artifact := int(Artifacts.bonus(unit.hero, "attack"))
                detail.hero_attacks[unit.hero.id] = {"base_attack": unit.attack - artifact,
                    "artifact_attack": artifact}
        else:
            ordinary += unit.attack
    var bonus := _bonus(units, "attack_bonus", "siege_attack" if siege else "", detail, wall_bonus)
    if detail != null:
        detail.ordinary_base = ordinary
        detail.hero_attack = personal
    var effective := _troop_attack(ordinary, bonus) + personal
    if detail != null:
        detail.effective_attack = effective
    return effective

static func _troop_attack(base: int, bonus: float) -> float:
    return base * (1.0 + bonus)

# One entry per type present at round start, including troops lost in this exchange.
static func _record_troops(units: Array[Dictionary], attack: Dictionary, luck: float) -> void:
    attack.troop_stats = {}
    for unit: Dictionary in units:
        if unit.has("hero") or attack.troop_stats.has(unit.troop):
            continue
        var effective := _troop_attack(unit.attack, attack.troop_bonus)
        attack.troop_stats[unit.troop] = {"base_attack": unit.attack, "attack": effective,
            "with_luck": effective * luck, "base_defense": unit.defense}

static func _bonus(units: Array[Dictionary], stat: String, siege_stat := "", detail: Variant = null,
        wall_bonus := 0.0) -> float:
    var highest := 0.0
    for unit: Dictionary in units:
        if unit.has("hero"):
            var hero: Dictionary = unit.hero
            var class_bonus: float = COMMANDERS[hero.class][stat]
            var learned: float = hero.get(stat, 0.0)
            var artifact := Artifacts.bonus(hero, stat)
            var milestone := Heroes.milestone_bonus(hero, stat)
            var siege := 0.0 if siege_stat.is_empty() else Heroes.milestone_bonus(hero, siege_stat)
            var bonus := class_bonus + learned + (artifact + milestone)
            bonus += siege
            if bonus > highest:
                highest = bonus
                if detail != null:
                    detail.commander = {"hero_id": hero.id, "class_bonus": class_bonus,
                        "learned_bonus": learned, "artifact_bonus": artifact, "milestone_bonus": milestone,
                        "siege_bonus": siege}
    if detail != null:
        detail.troop_bonus = highest + wall_bonus
        if wall_bonus > 0.0:
            detail.wall_bonus = wall_bonus
    return highest + wall_bonus

static func _damage(units: Array[Dictionary], raw: float, wall_defense: int, in_settlement := false,
        detail: Variant = null) -> Dictionary:
    var defense_bonus := _bonus(units, "defense_bonus", "siege_defense" if in_settlement else "", detail,
        _wall_bonus("defense_bonus", wall_defense, in_settlement))
    if detail != null:
        detail.wall_defense = wall_defense
        detail.targets = {}
    var loss := {"hp": 0.0, "troops": {}, "hero_ids": []}
    while raw > 0.0 and not units.is_empty():
        var unit: Dictionary = units.front()
        var durability_factor := _durability_factor(unit, defense_bonus, wall_defense)
        var required: float = unit.hp * durability_factor
        if detail != null:
            var key: Variant = unit.hero.id if unit.has("hero") else unit.troop
            if not detail.targets.has(key):
                var artifact := int(Artifacts.bonus(unit.hero, "defense")) if unit.has("hero") else 0
                detail.targets[key] = {"base_defense": unit.defense - artifact, "artifact_defense": artifact,
                    "durability_factor": durability_factor, "raw_consumed": 0.0}
            detail.targets[key].raw_consumed += minf(raw, required)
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

static func _record_defense(stats: Dictionary, defense: Dictionary) -> void:
    for row: Dictionary in stats.values():
        row.defense = _effective_defense(row.base_defense, defense.troop_bonus, defense.wall_defense)

static func _effective_defense(base: int, bonus: float, walls: int) -> float:
    return base * (1.0 + bonus) + walls

static func _durability_factor(unit: Dictionary, defense_bonus: float, wall_defense: int) -> float:
    var ordinary_bonus := 0.0 if unit.has("hero") else defense_bonus
    return 1.0 + _effective_defense(unit.defense, ordinary_bonus, wall_defense) / 20.0

static func _survivors(units: Array[Dictionary]) -> Dictionary:
    var result := {"troops": {}, "heroes": []}
    for unit: Dictionary in units:
        if unit.has("hero"):
            result.heroes.append(unit.hero.duplicate(true))
        else:
            result.troops[unit.troop] = result.troops.get(unit.troop, 0) + 1
    return result

static func save_casualties(original: Dictionary, survivors: Dictionary) -> Dictionary:
    var percent := 0
    for hero: Dictionary in survivors.heroes:
        percent = maxi(percent, int(Heroes.milestone_bonus(hero, "casualty_recovery")))
    if percent == 0:
        return {}
    var saved := {}
    var losses := 0
    for troop: String in TROOPS:
        var remaining: int = survivors.troops.get(troop, 0)
        var lost: int = original.troops.get(troop, 0) - remaining
        # Counted over all casualties in the existing troop order: at 20% every fifth one is saved.
        @warning_ignore("integer_division")
        var count := (losses + lost) * percent / 100 - losses * percent / 100
        losses += lost
        if count > 0:
            saved[troop] = count
            survivors.troops[troop] = remaining + count
    return saved

static func _round_roster(units: Array[Dictionary]) -> Dictionary:
    var troops := {}
    var ids := []
    for unit: Dictionary in units:
        if unit.has("hero"):
            ids.append(unit.hero.id)
        else:
            troops[unit.troop] = troops.get(unit.troop, 0) + 1
    return {"troops": troops, "hero_ids": ids}

# Neutral field strength. Keep the AI's historical _power heuristic separate.
static func army_power(force: Dictionary) -> Dictionary:
    var units := _combatants(force)
    var offense := {}
    var defense := {}
    var attack := _attack(units, false, offense)
    var bonus := _bonus(units, "defense_bonus", "", defense)
    var durability := 0.0
    var troops := {}
    var heroes := []
    for unit: Dictionary in units:
        var health: float = unit.hp * _durability_factor(unit, bonus, 0)
        durability += health
        if unit.has("hero"):
            heroes.append({"hero_id": unit.hero.id, "attack": unit.attack, "durability": health,
                "defense": unit.defense, "hp": unit.hp})
        else:
            if not troops.has(unit.troop):
                troops[unit.troop] = {"count": 0, "attack": 0.0, "durability": 0.0}
            var row: Dictionary = troops[unit.troop]
            row.count += 1
            row.attack += unit.attack * (1.0 + offense.troop_bonus)
            row.durability += health
    return {"total": roundi(sqrt(attack * durability)), "attack": attack, "durability": durability,
        "by_troop": troops, "heroes": heroes, "attack_detail": offense, "defense_detail": defense}
