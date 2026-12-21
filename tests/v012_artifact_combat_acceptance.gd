extends RefCounted

## TAD v0.12 #539: army-bonus artifacts must change real combat outcomes, not just a bonus readout.
## Identical armies and seeds are fought with and without the artifact through the same resolver the game uses.

const Battle = preload("res://scripts/core/battle.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")

static func _army(hero_id: int, items: Array) -> Dictionary:
    var hero := Heroes.create(hero_id, "Ranger", "Test %d" % hero_id)
    for item: String in items:
        Artifacts.receive(hero, item)
    return {"troops": {"spearmen": 16, "archers": 8, "cavalry": 4}, "heroes": [hero]}

static func _fight(attacker_items: Array, defender_items: Array, seed_value: int) -> Dictionary:
    return Battle.resolve_encounter(_army(1, attacker_items), _army(2, defender_items), seed_value, 0, false, true, true)

static func _defender_losses(result: Dictionary) -> int:
    return 28 - (int(result.defender.troops.get("spearmen", 0)) + int(result.defender.troops.get("archers", 0)) + int(result.defender.troops.get("cavalry", 0)))

static func _attacker_losses(result: Dictionary) -> int:
    return 28 - (int(result.attacker.troops.get("spearmen", 0)) + int(result.attacker.troops.get("archers", 0)) + int(result.attacker.troops.get("cavalry", 0)))

static func run(check: Callable) -> void:
    var sword_helps := true
    var sword_gain := 0
    var shield_helps := true
    var shield_gain := 0
    var armor_gain := 0
    var raw_up := true
    for seed_value in range(1, 21):
        var base := _fight([], [], seed_value)
        var sword := _fight([Artifacts.SWORD], [], seed_value)
        if _defender_losses(sword) < _defender_losses(base):
            sword_helps = false
        sword_gain += _defender_losses(sword) - _defender_losses(base)
        if float(sword.rounds[0].attacker_raw) <= float(base.rounds[0].attacker_raw):
            raw_up = false
        var shield := _fight([], [Artifacts.SHIELD], seed_value)
        if _defender_losses(shield) > _defender_losses(base):
            shield_helps = false
        shield_gain += _defender_losses(base) - _defender_losses(shield)
        var armor := _fight([], [Artifacts.ARMOR], seed_value)
        armor_gain += _defender_losses(base) - _defender_losses(armor)
    check.call(sword_helps and sword_gain > 0 and raw_up,
        "v0.12 artifacts in combat: the Sword of Dominion raises first-round damage and never reduces enemy losses (20 seeds, +%d losses)" % sword_gain)
    check.call(shield_helps and shield_gain > 0,
        "v0.12 artifacts in combat: the Shield of Eternity lowers the wearer's army losses (20 seeds, -%d)" % shield_gain)
    check.call(armor_gain > 0, "v0.12 artifacts in combat: the Armor of the Immortal lowers the wearer's army losses (-%d)" % armor_gain)
    # Stacking: sword + steel blade both count; they never touch the hero's personal attack.
    var stacked := _army(1, [Artifacts.SWORD, "steel_blade"])
    var personal: int = int(Heroes.create(9, "Ranger", "Plain").get("attack", 0))
    var units := Battle._combatants(stacked)
    var plain := Battle._combatants(_army(1, []))
    check.call(is_equal_approx(Battle._bonus(units, "attack_bonus") - Battle._bonus(plain, "attack_bonus"), 0.20)
        and units.back().attack == plain.back().attack and int(stacked.heroes[0].get("attack", 0)) == personal,
        "v0.12 artifacts in combat: a second weapon-slot item adds nothing (+20% only), and the hero's personal attack is unchanged")
