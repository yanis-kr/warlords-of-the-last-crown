extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const AI = preload("res://scripts/core/computer_opponent.gd")

static func _carrier(forge: Vector2i) -> Game:
    # Use the compact test terrain with Small rules for frontier forging.
    var g := Game.new(1, 42)
    g.scenario_id = Game.SMALL
    g._scenario = Game.SCENARIOS[Game.SMALL]
    g.ai_difficulties[1] = Game.AiDifficulty.NORMAL
    g.buried_relic_recovered = true
    g.burial_tile = forge
    g.locations.clear()
    g.factions[1].scouted_landmarks.clear()
    g._explored[1].clear()
    var army := g.selected_army(1)
    army.tile = Vector2i(6, 12)
    for relic in g._scenario_relics:
        Game.Artifacts.receive(army.heroes.front(), relic)
    for tile in g.terrain:
        g.terrain[tile] = Game.Movement.Terrain.GRASSLAND
        if tile.x <= 18:
            g._explored[1][tile] = true
    g._update_scouting(1)
    return g

static func run(check: Callable) -> void:
    _interception(check)
    var g := _carrier(Vector2i(19, 12))
    var other := _carrier(Vector2i(19, 13))
    var before: int = g._explored[1].size()
    check.call(g.known_forge_tile(1) == AI.NO_TARGET and other.known_forge_tile(1) == AI.NO_TARGET
        and not g.reachable_tiles(1).has(Vector2i(16, 12)) and not g.preview_route(1, Vector2i(16, 12)).is_empty(),
        "a legal frontier lies beyond the complete carrier's first turn")
    check.call(AI.play_turn(g) and AI.play_turn(other) and g.selected_army(1).tile.x > 6
        and g.factions[1] == other.factions[1] and g._explored[1] == other._explored[1]
        and g.known_forge_tile(1) == AI.NO_TARGET, "carrier advances identically toward unknown territory with either hidden Forge")
    for turn in 4:
        if g.campaign_outcome != Game.CampaignOutcome.ONGOING:
            break
        g.end_turn(2)
        AI.play_turn(g)
    check.call(g._explored[1].size() > before and g.campaign_outcome == Game.CampaignOutcome.CROWN
        and g.winner == 1 and g.selected_army(1).tile == g.burial_tile,
        "carrier scouts new ground, reaches the discovered Forge and explicitly wins Crown")

static func _interception(check: Callable) -> void:
    var g := _carrier(Vector2i(19, 12))
    var band := Vector2i(8, 11)
    # Only one legal way out. The carrier must not be selected again on death.
    for tile in g.terrain:
        if tile.y != 12 and tile != band:
            g.terrain[tile] = Game.Movement.Terrain.MOUNTAINS
    g.locations[band] = {"name": "Dragons", "guardians": {"dragons": 30}, "guarded": true,
        "neutral_encounter": true}
    g._update_scouting(1)
    check.call(AI.play_turn(g) and g.battle_count == 1 and g.factions[1].armies.is_empty()
        and g.artifact_bags.get(Vector2i(7, 12), []).size() == 3 and g.player == 2,
        "a lethal frontier interception ends carrier pursuit with recoverable relics")
