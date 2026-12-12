extends RefCounted

const GameState = preload("res://scripts/core/game_state.gd")
const Movement = GameState.Movement
const Visibility = GameState.Visibility
const AiDifficulty = GameState.AiDifficulty
const GOLD_BUILDINGS := ["Barracks", "Archery Range", "Market", "Town Hall", "Stables", "City Hall"]
const ARMY_RECRUITS := ["archers", "spearmen", "cavalry", "heavy_shooters", "giant_eagles", "dragons"]
const LEVEL_CHOICES := ["leadership", "attack_bonus", "movement_bonus", "defense_bonus", "scouting"]
const NO_TARGET := Vector2i(-1, -1)
const EASY_DEFENSE_RANGE := 3
const SETTLEMENT_TARGET_PRIORITY := {
    AiDifficulty.EASY: 4, AiDifficulty.NORMAL: 12, AiDifficulty.HARD: 17,
}

static func play_turn(game: GameState) -> bool:
    if not game.is_computer_turn():
        return false
    var faction_id := game.player
    for army_id: int in game.factions[faction_id].armies.keys():
        if game.select_army(faction_id, army_id):
            _play_army(game, army_id)
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
            return true
    _develop_kingdom(game)
    return game.end_turn(faction_id)

static func _play_army(game: GameState, army_id: int) -> void:
    _level_up(game)
    _recruit_local(game)
    var visited := {}
    for _action in range(24):
        var army := game.selected_army(game.player)
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING or army.is_empty() \
                or game.army_id_at(game.player, army.tile) != army_id:
            return
        _claim_here(game, army)
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING or game.movement_left(game.player) == 0:
            return
        visited[army.tile] = true
        if _engage_neighbor(game, army.tile):
            continue
        var start: Vector2i = army.tile
        var next := _movement_destination(game, army, visited)
        if next == NO_TARGET or game.follow_route(game.player, next) == start:
            return

static func _recruit_local(game: GameState) -> void:
    var tile: Vector2i = game.selected_army(game.player).tile
    for troop: String in ARMY_RECRUITS:
        var limit := game.recruitment_limit(game.player, tile, troop, true)
        if limit > 0:
            game.recruit_troops(game.player, tile, troop, limit, true)

static func _level_up(game: GameState) -> void:
    for hero: Dictionary in game.level_up_heroes(game.player):
        for _level in range(GameState.Heroes.MAX_LEVEL - 1):
            var offered: Array = hero.get("level_options", [])
            if offered.is_empty():
                break
            var advanced := false
            for attribute: String in LEVEL_CHOICES:
                if offered.has(attribute) and game.level_up_hero(game.player, hero.id, hero.level + 1, attribute):
                    advanced = true
                    break
            if not advanced:
                break

static func _claim_here(game: GameState, army: Dictionary) -> void:
    var faction_id := game.player
    for option: Dictionary in game.resurrection_options(faction_id):
        if option.restriction.is_empty():
            game.resurrect_hero(faction_id, option.id)
    if not game.chest_rewards(faction_id).is_empty():
        game.claim_chest(faction_id, GameState.ChestReward.GOLD)
    var hero: Dictionary = army.heroes.front()
    if not game.available_artifact(faction_id).is_empty():
        game.collect_artifact(faction_id, hero.id)
    if army.tile == game.known_forge_tile(faction_id):
        for carrier: Dictionary in army.heroes:
            for relic: String in carrier.equipment.values() + carrier.backpack:
                if game.forge_crown(faction_id, carrier.id, relic):
                    return
    var improvement := game.improvement_visit(faction_id)
    if not improvement.get("heroes", []).is_empty():
        game.visit_improvement(faction_id, improvement.heroes.front().id)
    if army.tile == game.revealed_burial_tile(faction_id):
        game.start_excavation(faction_id, hero.id)

static func _engage_neighbor(game: GameState, from: Vector2i) -> bool:
    var faction_id := game.player
    var difficulty := game.ai_difficulty(faction_id)
    var defensive := difficulty == AiDifficulty.EASY
    for direction: Vector2i in Movement.DIRECTIONS:
        var tile := from + direction
        var estimate := game.attack_estimate(faction_id, tile)
        var acceptable := estimate == "Favorable" or (difficulty == AiDifficulty.HARD and estimate == "Even")
        if game.can_attack_settlement(faction_id, tile):
            if estimate == "Undefended" or (acceptable and (not defensive or game.settlement_at(tile).owner == 0)):
                return not game.attack_settlement(faction_id, tile).is_empty()
        if acceptable and game.can_attack_army(faction_id, tile) \
                and (not defensive or _threatens_settlement(game, tile)):
            return not game.attack_army(faction_id, tile).is_empty()
        if not game.can_attack_neutral(faction_id, tile):
            continue
        var offer := game.neutral_offer(faction_id, tile)
        if not offer.is_empty() and offer.price == 0 and offer.restriction.is_empty():
            return game.accept_neutral_offer(faction_id, tile)
        if estimate == "Favorable":
            return not game.attack_neutral(faction_id, tile).is_empty()
    return false

static func _threatens_settlement(game: GameState, tile: Vector2i) -> bool:
    for settlement: Dictionary in game.owned_settlements(game.player):
        if _range(settlement.tile, tile) <= EASY_DEFENSE_RANGE:
            return true
    return false

static func _movement_destination(game: GameState, army: Dictionary, visited: Dictionary) -> Vector2i:
    var destinations := game.reachable_tiles(game.player)
    var goals := _scouted_goals(game)
    var from: Vector2i = army.tile
    var scout_radius := GameState.Heroes.highest(army.heroes, "scouting")
    var best := NO_TARGET
    var best_score := 0
    for tile: Vector2i in destinations:
        if tile == from or visited.has(tile):
            continue
        var score := _scouting_value(game, tile, scout_radius)
        for goal: Dictionary in goals:
            var destination: Vector2i = goal.tile
            var delta := _range(from, destination) - _range(tile, destination)
            if delta > 0:
                score = maxi(score, 10 * goal.priority + delta)
        if score > best_score or (score == best_score and score > 0 and tile < best):
            best_score = score
            best = tile
    return best

static func _scouted_goals(game: GameState) -> Array[Dictionary]:
    var goals: Array[Dictionary] = []
    var faction_id := game.player
    var rival_priority: int = SETTLEMENT_TARGET_PRIORITY[game.ai_difficulty(faction_id)]
    var burial := game.revealed_burial_tile(faction_id)
    if burial != NO_TARGET:
        goals.append({"tile": burial, "priority": 16})
    var forge := game.known_forge_tile(faction_id)
    if forge != NO_TARGET:
        var progress := game.victory_progress(faction_id)
        if progress.relics == progress.total_relics:
            goals.append({"tile": forge, "priority": 18})
    for settlement in game.settlements():
        if settlement.owner != faction_id and game.tile_visibility(faction_id, settlement.tile) == Visibility.VISIBLE:
            goals.append({"tile": settlement.tile, "priority": 9 if settlement.owner == 0 else rival_priority})
    for rival_id: int in game.factions:
        if rival_id == faction_id:
            continue
        for enemy: Dictionary in game.factions[rival_id].armies.values():
            if game.tile_visibility(faction_id, enemy.tile) == Visibility.VISIBLE:
                goals.append({"tile": enemy.tile, "priority": rival_priority - 1})
    var landmarks := game.scouted_landmarks(faction_id)
    for tile: Vector2i in landmarks:
        var marker: Dictionary = landmarks[tile]
        match marker.kind:
            GameState.Landmark.ARTIFACT:
                goals.append({"tile": tile, "priority": 14 if marker.ultimate else 7})
            GameState.Landmark.FRAGMENT:
                if not game.has_fragment(faction_id, tile):
                    goals.append({"tile": tile, "priority": 10})
            GameState.Landmark.CHEST:
                goals.append({"tile": tile, "priority": 8})
    return goals

static func _scouting_value(game: GameState, tile: Vector2i, radius: int) -> int:
    var gain := 0
    for y in range(maxi(0, tile.y - radius), mini(game.map_size.y, tile.y + radius + 1)):
        for x in range(maxi(0, tile.x - radius), mini(game.map_size.x, tile.x + radius + 1)):
            var visibility := game.tile_visibility(game.player, Vector2i(x, y))
            gain += 2 if visibility == Visibility.UNEXPLORED else int(visibility == Visibility.EXPLORED)
    return gain

static func _range(a: Vector2i, b: Vector2i) -> int:
    var delta := (a - b).abs()
    return maxi(delta.x, delta.y)

static func _develop_kingdom(game: GameState) -> void:
    var faction_id := game.player
    for settlement in game.owned_settlements(faction_id):
        var tile: Vector2i = settlement.tile
        var standing_heroes := game.active_hero_count(faction_id)
        var treasury: int = game.factions[faction_id].gold
        if standing_heroes == 0 or treasury >= 750:
            var tavern := game.tavern_status(faction_id, tile)
            if not tavern.is_empty() and not tavern.candidates.is_empty():
                game.recruit_hero(faction_id, tile, tavern.candidates.front().id)
        if standing_heroes == 0 and not settlement.buildings.has("Tavern"):
            game.start_construction(faction_id, tile, "Tavern")
            continue
        for building: String in GOLD_BUILDINGS:
            if game.start_construction(faction_id, tile, building):
                break
