extends RefCounted

## TAD v0.12 Milestone B regression (#529 hero identity, #530 troop art and transfers).

const Game = preload("res://scripts/core/game_state.gd")
const Slots = preload("res://scripts/ui/settlement_troop_slots.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const Battle = preload("res://scripts/core/battle.gd")

static func run(check: Callable) -> void:
    _portraits(check)
    _max_transfer(check)
    _max_transfer_exhaustive(check)
    _unit_stats(check)
    _scouting(check)

static func _portraits(check: Callable) -> void:
    var missing := []
    for troop: String in Battle.TROOPS:
        for origin: String in TroopRoster.ORIGINS + [""]:
            if Slots.portrait_for(troop, origin) == null:
                missing.append("%s/%s" % [troop, origin])
    check.call(missing.is_empty(), "v0.12 troops: every troop renders for every origin, mixed or unknown (missing %s)" % str(missing))
    check.call(Slots.portrait_for("no_such_troop", "") != null, "v0.12 troops: an unrecognised troop shows the neutral cell")
    check.call(Slots.dominant_origin({"Human": 2, "Orc": 5}) == "Orc" and Slots.dominant_origin({"Human": 3, "Orc": 3}) == "Human"
        and Slots.dominant_origin({"Neutral": 4}) == "", "v0.12 troops: a mixed stack takes the majority origin, ties go Human")
    var human: Texture2D = Slots.portrait_for("spearmen", "Human")
    var orc: Texture2D = Slots.portrait_for("spearmen", "Orc")
    check.call(human != null and orc != null and human != orc and human.resource_path.contains("raven_crown"),
        "v0.12 troops: Human spearmen use the Raven Crown portrait and Orc spearmen keep their own art")

static func _max_transfer(check: Callable) -> void:
    var g := Game.new()
    var army_id: int = g.factions[g.player].armies.keys()[0]
    var army: Dictionary = g.factions[g.player].armies[army_id]
    var city: Dictionary = g.factions[g.player].capital
    army.tile = city.tile
    check.call(g.visiting_army_id(city.tile) == army_id, "v0.12 transfer: the army visits its capital")
    var held: int = city.garrison.get("spearmen", 0)
    var open: Dictionary = g.max_garrison_transfer(g.player, army_id, city.tile, true, "spearmen")
    check.call(open.held == held and open.max <= held and open.max >= 0, "v0.12 transfer: the maximum never exceeds what the source holds")
    # Squeeze the army's room: the maximum must shrink to what the preview accepts, not to the stack size.
    army.troops = {"spearmen": 1}
    var tight: Dictionary = g.max_garrison_transfer(g.player, army_id, city.tile, true, "spearmen")
    var accepted: bool = g.preview_garrison_transfer(g.player, army_id, city.tile, true,
        TroopRoster.select_counts(g.garrison_origins(city), {"spearmen": tight.max})).get("available", false) if tight.max > 0 else true
    var rejected: bool = tight.max >= tight.held or not g.preview_garrison_transfer(g.player, army_id, city.tile, true,
        TroopRoster.select_counts(g.garrison_origins(city), {"spearmen": tight.max + 1})).get("available", false)
    check.call(accepted and rejected, "v0.12 transfer: the reported maximum is accepted and one more is refused")

## Exhaustive comparison: for several rosters and both directions the reported maximum is exactly the largest
## quantity the real preview accepts, and every smaller quantity is accepted too (the binary search needs that).
static func _max_transfer_exhaustive(check: Callable) -> void:
    var exact := true
    var monotone := true
    var cases := 0
    for garrison_count in [0, 3, 12]:
        for army_count in [0, 1, 7]:
            for spare in [0, 2, 40]:
                for to_army in [true, false]:
                    var g := Game.new()
                    var army_id: int = g.factions[g.player].armies.keys()[0]
                    var army: Dictionary = g.factions[g.player].armies[army_id]
                    var city: Dictionary = g.factions[g.player].capital
                    army.tile = city.tile
                    city.garrison = {"spearmen": garrison_count} if garrison_count > 0 else {}
                    army.troops = {"spearmen": army_count, "archers": spare} if army_count > 0 else {"archers": spare}
                    if army.troops.get("archers", 0) == 0:
                        army.troops.erase("archers")
                    if army.troops.is_empty():
                        army.troops = {"spearmen": 1}
                    var reported: Dictionary = g.max_garrison_transfer(g.player, army_id, city.tile, to_army, "spearmen")
                    var source := g.garrison_origins(city) if to_army else g.army_origins(army)
                    var largest := 0
                    var seen_refusal := false
                    for amount in range(1, int(reported.held) + 1):
                        var ok: bool = g.preview_garrison_transfer(g.player, army_id, city.tile, to_army,
                            TroopRoster.select_counts(source, {"spearmen": amount})).get("available", false)
                        if ok:
                            largest = amount
                            if seen_refusal:
                                monotone = false
                        else:
                            seen_refusal = true
                    if largest != int(reported.max):
                        exact = false
                        printerr("max_garrison_transfer mismatch: garrison %d army %d spare %d to_army %s -> reported %d, brute force %d" % [garrison_count, army_count, spare, to_army, reported.max, largest])
                    cases += 1
    check.call(cases == 54 and exact, "v0.12 transfer: the reported maximum equals the brute-force largest accepted quantity (54 cases)")
    check.call(monotone, "v0.12 transfer: acceptance is monotone in the quantity, so the bisection is sound")

const UnitStats = preload("res://scripts/core/unit_stats.gd")
const Movement = preload("res://scripts/core/movement.gd")

static func _unit_stats(check: Callable) -> void:
    var g := Game.new()
    var army: Dictionary = g.factions[g.player].armies.values()[0]
    army.troops = {"spearmen": 10, "cavalry": 4}
    var cavalry := UnitStats.describe(army, "cavalry")
    var spears := UnitStats.describe(army, "spearmen")
    check.call(cavalry.base_units == 64 and spears.base_units == 32 and cavalry.army_units == Movement.army_allowance(army),
        "v0.12 unit stats: a stack reports its own pace and the army's engine allowance")
    check.call(UnitStats.limiting_stacks(army.troops) == ["spearmen"] and spears.is_limiting and not cavalry.is_limiting,
        "v0.12 unit stats: the slowest stack is named as the limiting stack")
    check.call(str(cavalry.explanation).contains("held to") and cavalry.attack == Battle.TROOPS.cavalry.attack,
        "v0.12 unit stats: a faster stack explains why the army cannot go farther; stats match the engine")
    # Split, merge and exchange must never restore spent movement (TAD v0.12 4.3).
    army.movement_spent = Vector2i(1, 2)
    var before: Vector2i = army.movement_spent
    var spent_after := Movement.greater_spent(before, Vector2i(0, 1))
    check.call(spent_after == before and Movement.greater_spent(Vector2i(1, 4), Vector2i(1, 2)) == Vector2i(1, 2),
        "v0.12 unit stats: merging keeps the higher spent fraction and never restores movement")

const CombatPrediction = preload("res://scripts/core/combat_prediction.gd")

static func _scouting(check: Callable) -> void:
    var force := {"troops": {"spearmen": 23, "archers": 7}, "heroes": [{"id": 9, "class": "Warden", "level": 4,
        "attack_bonus": 0.0, "defense_bonus": 0.1, "equipment": {"helmet": "iron_helm"}, "name": "Secret"}]}
    var ok := true
    var leaks := false
    for tier in 4:
        var first := CombatPrediction.observe(force, tier)
        if first != CombatPrediction.observe(force.duplicate(true), tier):
            ok = false
        var text := str(first)
        if text.contains("Secret") or text.contains("iron_helm") or text.contains("equipment") or text.contains('"id"'):
            leaks = true
        for troop: String in first.troops:
            if troop == "unknown":
                continue
            var band: Array = first.troops[troop]
            if not (band[0] <= force.troops[troop] and force.troops[troop] <= band[1]):
                ok = false
    check.call(ok, "v0.12 scouting: ranges are identical on repeat inspection and always bracket the true count")
    check.call(not leaks, "v0.12 scouting: no name, id or equipment ever reaches the view model at any tier")
    var poor := CombatPrediction.observe(force, CombatPrediction.Tier.POOR)
    var good := CombatPrediction.observe(force, CombatPrediction.Tier.GOOD)
    var excellent := CombatPrediction.observe(force, CombatPrediction.Tier.EXCELLENT)
    check.call(poor.troops.has("unknown") and poor.troops.size() == 1 and not poor.heroes[0].has("class") and good.heroes[0].has("class")
        and not good.heroes[0].has("level") and excellent.heroes[0].has("level"),
        "v0.12 scouting: troop types, hero class and hero level are disclosed only at the tiers that permit them")
    # A count that drifts inside its band reveals nothing new at a low tier.
    var shifted := {"troops": {"spearmen": 24, "archers": 7}, "heroes": []}
    check.call(CombatPrediction.observe(shifted, CombatPrediction.Tier.BASIC).troops.spearmen
        == CombatPrediction.observe(force, CombatPrediction.Tier.BASIC).troops.spearmen,
        "v0.12 scouting: a change inside the band is not visible at that tier")
