extends RefCounted

const Battle = preload("res://scripts/core/battle.gd")
const Heroes = Battle.Heroes
enum Tier { POOR, BASIC, GOOD, EXCELLENT }

# Provisional disclosure and calibration parameters, TAD §§9.10 and 12.6.
const PROFILES := [
    {"radius": 0, "count_width": 20, "uncertainty": 0},
    {"radius": 3, "count_width": 5, "uncertainty": 20},
    {"radius": 4, "count_width": 3, "uncertainty": 10},
    {"radius": 5, "count_width": 1, "uncertainty": 5},
]
const SIMULATIONS := 200
const DIFFICULTIES := {95: "trivial", 75: "easy", 45: "moderate", 20: "hard", 0: "deadly"}
const UNKNOWN := "unknown"
const CATEGORIES := {"trivial": "decisive_victory", "easy": "likely_victory", "moderate": "close_battle",
    "hard": "likely_defeat", "deadly": "crushing_defeat"}

# The one-word forecast. A Poor observation knows neither troop types nor numbers, so it never names a winner.
static func category(prediction: Dictionary) -> String:
    if prediction.get("tier", Tier.POOR) == Tier.POOR:
        return UNKNOWN
    return CATEGORIES.get(prediction.get("difficulty", ""), UNKNOWN)

static func tier_for(heroes: Array) -> int:
    var radius := Heroes.highest(heroes, "scouting")
    for tier in range(PROFILES.size() - 1, 0, -1):
        if radius >= PROFILES[tier].radius:
            return tier
    return Tier.POOR

static func _band(count: int, width: int) -> Array:
    var low := count - (count - 1) % width
    return [low, low + width - 1]

# This is the only boundary that handles the actual enemy. Never forward a hero,
# an inventory, a reward, an internal ID or an exact count behind a disclosed band.
static func observe(force: Dictionary, tier: int) -> Dictionary:
    var troops := {}
    var width: int = PROFILES[tier].count_width
    var total := 0
    for troop: String in Battle.TROOPS:
        var count: int = force.troops.get(troop, 0)
        total += count
        if count > 0 and tier != Tier.POOR:
            troops[troop] = _band(count, width)
    if tier == Tier.POOR and total > 0:
        troops.unknown = _band(total, width)
    var heroes := []
    for hero: Dictionary in force.heroes:
        var info := {}
        if tier >= Tier.GOOD:
            info["class"] = hero["class"]
        if tier == Tier.EXCELLENT:
            for stat in ["level", "attack_bonus", "defense_bonus"]:
                info[stat] = hero.get(stat, 1 if stat == "level" else 0.0)
        heroes.append(info)
    var result := {"troops": troops, "heroes": heroes}
    if force.get("lair", false):
        result.lair = true
    return result

# The UI hint and adjacent AI checks use one midpoint force instead of running
# a full Monte Carlo forecast for every neighbor on every movement step.
static func representative(known: Dictionary, ground: bool) -> Dictionary:
    return _sample(known, null, ground)

static func _sample(known: Dictionary, rng: RandomNumberGenerator, ground: bool) -> Dictionary:
    var troops := {}
    for troop: String in known.troops:
        var bounds: Array = known.troops[troop]
        var count := rng.randi_range(bounds[0], bounds[1]) if rng else (int(bounds[0]) + int(bounds[1])) >> 1
        if troop == "unknown":
            # Sample a coarse mix without consulting the undisclosed unit types.
            var archers := (rng.randi_range(0, count) if rng else count >> 1) if ground else 0
            if archers > 0:
                troops.archers = archers
            if count > archers:
                troops["spearmen" if ground else "giant_eagles"] = count - archers
        else:
            troops[troop] = count
    var heroes := []
    for info: Dictionary in known.heroes:
        var hero := info.duplicate()
        hero.id = heroes.size() + 1
        if not hero.has("class"):
            hero["class"] = Heroes.CLASSES.keys()[rng.randi_range(0, Heroes.CLASSES.size() - 1)] if rng else "Warlord"
        heroes.append(hero)
    var result := {"troops": troops, "heroes": heroes}
    if known.get("lair", false):
        result.lair = true
    return result

static func _likelihood(hits: int, tier: int) -> Variant:
    var percent := roundi(100.0 * hits / SIMULATIONS)
    if tier == Tier.POOR:
        return "unlikely" if percent < 30 else ("likely" if percent > 70 else "uncertain")
    var margin: int = PROFILES[tier].uncertainty
    var center := roundi(float(percent) / margin) * margin
    return [maxi(0, center - margin), mini(100, center + margin)]

static func _loss_range(samples: Array, tier: int) -> Array:
    samples.sort()
    var tail := 0 if tier == Tier.BASIC else floori(0.05 * samples.size())
    return [samples[tail], samples[-1 - tail]]

static func predict(attacker: Dictionary, known: Dictionary, tier: int, preview_seed: int,
        walls: int, settlement: bool, ground: bool) -> Dictionary:
    var rng := RandomNumberGenerator.new()
    rng.seed = preview_seed
    var outcomes := [0, 0, 0]
    var survival := {}
    var losses := {}
    var strength := 0
    for hero: Dictionary in attacker.heroes:
        survival[hero.id] = 0
    for troop: String in attacker.troops:
        losses[troop] = []
        strength += attacker.troops[troop]
    var totals := []
    for trial in SIMULATIONS:
        var defender := _sample(known, rng, ground)
        var result := Battle.resolve_encounter(attacker, defender, rng.randi(), walls, settlement, ground)
        if result.is_empty():
            return {}
        outcomes[result.outcome] += 1
        for hero: Dictionary in result.attacker.heroes:
            survival[hero.id] += 1
        var total := 0
        for troop: String in losses:
            var lost: int = attacker.troops[troop] - result.attacker.troops.get(troop, 0)
            losses[troop].append(lost)
            total += lost
        totals.append(total)
    var wins: int = outcomes[Battle.Outcome.ATTACKER_WINS]
    var forecast := {
        "estimate": true, "tier": tier, "enemy": known, "wall_defense": walls,
        "simulations": SIMULATIONS, "loss_basis": "all_outcomes",
        "victory": _likelihood(wins, tier),
        "defeat": _likelihood(outcomes[Battle.Outcome.DEFENDER_WINS], tier),
        "mutual": _likelihood(outcomes[Battle.Outcome.MUTUAL_ELIMINATION], tier),
        "hero_survival": survival,
    }
    for threshold: int in DIFFICULTIES:
        if 100 * wins >= threshold * SIMULATIONS:
            forecast.difficulty = DIFFICULTIES[threshold]
            break
    for id: int in survival:
        survival[id] = _likelihood(survival[id], tier)
    if tier == Tier.POOR:
        var fraction := float(totals.reduce(func(a, b): return a + b)) / (SIMULATIONS * maxi(1, strength))
        forecast.loss_risk = "low" if fraction < 0.25 else ("high" if fraction > 0.65 else "moderate")
    else:
        forecast.losses = _loss_range(totals, tier)
        if tier >= Tier.GOOD:
            for troop: String in losses:
                losses[troop] = _loss_range(losses[troop], tier)
            forecast.losses_by_type = losses
    return forecast
