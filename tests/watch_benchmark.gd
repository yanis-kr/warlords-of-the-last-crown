extends "res://tests/v15_campaign_benchmark.gd"

# Match identical terrain with and without watch interaction, visibility and AI.
class Trial extends AuditGame:
    var roads := 0
    var steps := 0
    var surveys := 0
    var new_ground := 0
    var warnings := 0
    var lead := []
    var alerts := {}

    func _take_step(tile: Vector2i, cost: int) -> void:
        steps += 1
        roads += int(terrain[tile] == Movement.Terrain.ROAD)
        super(tile, cost)

    func _watch_arrival(army: Dictionary, previous: Vector2i) -> void:
        var before: int = _explored[player].size()
        if _towers.has(army.tile) and not _towers[army.tile].surveyed.has(player):
            surveys += 1
        super(army, previous)
        new_ground += _explored[player].size() - before

    func end_turn(actor: int) -> bool:
        var ok := super(actor)
        if ok:
            for row in daily_report(player, false).get("sightings", []):
                warnings += 1
                alerts[Vector2i(player, row.faction)] = day
        return ok

    func attack_settlement(actor: int, tile: Vector2i) -> Dictionary:
        var key := Vector2i(settlement_at(tile).owner, actor)
        var result := super(actor, tile)
        if not result.is_empty() and alerts.has(key):
            lead.append(day - alerts[key])
            alerts.erase(key)
        return result

    func transfer_at_tower(actor: int, tile: Vector2i, troop: String, quantity: int, to_army: bool) -> bool:
        var ok := super(actor, tile, troop, quantity, to_army)
        record("transfer", ok)
        return ok

    func attack_tower(actor: int, tile: Vector2i) -> Dictionary:
        var result := super(actor, tile)
        record("assault", not result.is_empty())
        return result

func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var map := args[0]
    var starter := int(args[1])
    var level := int(args[2])
    var seed_value := int(args[3])
    var cap := int(args[4])
    for enabled in [false, true]:
        var g := Trial.new(starter, seed_value, map)
        var towers := g._towers.size()
        if not enabled:
            g._towers.clear()
        for seat in g.factions:
            g.ai_difficulties[seat] = level
        var turns := 0
        while g.day <= cap and not g.campaign_outcome:
            turns += 1
            if turns > cap*g.factions.size() or not AI.play_turn(g):
                quit(1)
                return
        # Where each seat stands at the end: its settlements and the strength of its armies, in seat order.
        var held := []
        var strength := []
        for seat: int in range(1, g.factions.size() + 1):
            held.append(g.settlements().filter(func(city: Dictionary) -> bool: return city.owner == seat).size())
            var total := 0
            for id: int in g.factions[seat].armies:
                total += Game.Battle.army_power(g.factions[seat].armies[id]).total
            strength.append(total)
        print(JSON.stringify({"map": map, "starter": starter, "level": level, "seed": seed_value, "enabled": enabled,
            "towers": towers, "surveys": g.surveys, "revealed": g.new_ground, "posts": g.commands.get("transfer", 0),
            "assaults": g.commands.get("assault", 0), "warnings": g.warnings, "lead": g.lead, "road": g.roads, "steps": g.steps,
            "winner": g.winner, "outcome": Game.CampaignOutcome.keys()[g.campaign_outcome], "day": mini(cap, g.day),
            "held": held, "strength": strength, "rejected": g.rejected}))
        if not g.rejected.is_empty():
            quit(1)
            return
    quit()
