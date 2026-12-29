extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")
const Map = Game.TutorialScenario

static func run(check: Callable) -> void:
    var game := Game.new(1, 1, Game.TUTORIAL)
    var home: Dictionary = game.factions[1].capital
    var warlord := game.selected_army(1)
    check.call(home.garrison.dragons == 2 and warlord.heroes[0].level == 10
        and game.leadership(warlord) >= Game.Movement.leadership_used(warlord.troops),
        "tutorial opens with a legal cavalry army and two garrisoned dragons")
    if not game.move_hero(1, Vector2i(8, 12)) \
            or game.last_interceptions.size() != 1 or game.last_interceptions[0].guardian_tile != Map.MONSTERS \
            or game.last_interceptions[0].outcome != Game.Battle.Outcome.ATTACKER_WINS \
            or not game.move_hero(1, Map.MONSTERS):
        check.call(false, "the Warlord defeats the opening monster band")
        return
    var pace := Game.Movement.army_allowance(warlord)
    check.call(game.accept_neutral_offer(1, Map.RIDERS) and Game.Movement.army_allowance(warlord) == pace
        and warlord.troop_origins.cavalry.get("Human", 0) == 21,
        "Free Riders join the existing cavalry tier without lowering its pace")
    check.call(game.accept_neutral_offer(1, Map.INFANTRY)
        and Game.Movement.army_allowance(warlord) < pace, "infantry lowers the combined army's speed")
    var siege := game.attack_settlement(1, Map.HAMLET)
    var cavalry: Dictionary = warlord.get("troop_origins", {}).get("cavalry", {})
    check.call(siege.get("captured", false) and not warlord.troops.has("spearmen")
        and not warlord.troops.has("archers") and cavalry.get("Human", 0) < 21
        and cavalry.size() == 1 and cavalry.Human > 0,
        "Roadwatch consumes infantry first and reduces the shared cavalry stack")

    var ranger_id := 0
    for candidate: Dictionary in game.tavern_status(1, Map.CAPITAL).candidates:
        if candidate.class == "Ranger":
            ranger_id = candidate.id
    if not game.recruit_hero(1, Map.CAPITAL, ranger_id):
        check.call(false, "the capital's Tavern accepts the Ranger hire")
        return
    var gold: int = game.factions[1].gold
    _next_day(game)
    var ranger_army_id := game.army_id_at(1, Map.CAPITAL)
    if not game.select_army(1, ranger_army_id) or not game.transfer_at_capital(1, "dragons", 2, true):
        check.call(false, "the Ranger arrives on Day 2 and receives the garrison dragons")
        return
    var ranger := game.selected_army(1)
    var hero_id: int = ranger.heroes[0].id
    check.call(game.day == 2 and game.factions[1].gold > gold
        and ranger.heroes[0].class == "Ranger" and Game.Movement.can_fly(ranger.troops),
        "the new turn grants income and a separate flying Ranger army")
    var saw: int = ranger.heroes[0].scouting
    check.call(game.move_hero(1, Map.EXPERIENCE) and game.claim_chest(1, Game.ChestReward.EXPERIENCE, hero_id)
        and game.move_hero(1, Map.GOLD) and game.claim_chest(1, Game.ChestReward.GOLD)
        and game.move_hero(1, Map.LODGE) and ranger.heroes[0].scouting == saw + 1,
        "the Ranger claims both chest reward types and improves scouting at the lodge")
    for tile: Vector2i in Map.FRAGMENT_SITES:
        check.call(game.move_hero(1, tile) and game.has_fragment(1, tile), "the Ranger discovers an Obelisk")
    check.call(game.revealed_burial_tile(1) == Map.BURIAL_TILE and game.move_hero(1, Map.BURIAL_TILE)
        and game.day <= 5, "the Ranger reaches the revealed burial tile by Day 5")
    _next_day(game)
    check.call(game.start_excavation(1, hero_id), "excavation starts with a full movement allowance")
    _next_day(game)
    check.call(game.buried_relic_recovered and game.victory_progress(1).relics == 1,
        "the buried relic arrives the following turn")
    var steel := Game.new()
    check.call(steel.restore_snapshot(game.snapshot()), "the tutorial scenario can be reproduced for both endings")
    game.select_army(1, 1)
    check.call(game.move_hero(1, Vector2i(12, 14))
        and _take_guarded_relic(game, Map.SWORD_SITE)
        and game.move_hero(1, Vector2i(14, 14))
        and _take_guarded_relic(game, Map.RING_SITE)
        and game.victory_progress(1).relics == 3 and game.campaign_outcome == Game.CampaignOutcome.ONGOING,
        "collecting the tutorial relics across both heroes keeps the Crown route open")
    _next_day(game)
    var resolved_levels := 0
    for army_id: int in game.army_roster(1, 1):
        game.select_army(1, army_id)
        while not game.level_up_heroes(1).is_empty():
            var required_level_hero: Dictionary = game.level_up_heroes(1).front()
            if not game.level_up_hero(1, required_level_hero.id, required_level_hero.level + 1,
                    required_level_hero.level_options.front()):
                break
            resolved_levels += 1
    game.select_army(1, 1)
    check.call(resolved_levels > 0 and game.actions.status(game, 1).blocked == "",
        "the tutorial heroes resolve required level choices before meeting")
    check.call(game.move_hero(1, Map.BURIAL_TILE + Vector2i.DOWN)
        and game.merge_with_army(1, ranger_army_id)
        and game.exchange_artifact(1, hero_id, 1, Map.BURIED_RELIC)
        and game.can_forge_crown(1, 1, Map.BURIED_RELIC),
        "the Warlord can join the Ranger at the forge and receive the buried relic")
    check.call(game.forge_crown(1, 1, Map.BURIED_RELIC)
        and game.campaign_outcome == Game.CampaignOutcome.CROWN and game.winner == 1,
        "the assembled tutorial relics win Crown after explicit forging")

    steel.select_army(1, 1)
    check.call(steel.move_hero(1, Map.CAPITAL)
        and steel.recruit_troops(1, Map.CAPITAL, "cavalry", 4, true)
        and steel.recruit_troops(1, Map.CAPITAL, "heavy_shooters", 1, true)
        and steel.recruit_troops(1, Map.CAPITAL, "spearmen", 10, true),
        "the Warlord can purchase mounted reinforcements at home")
    _next_day(steel)
    var approached := steel.move_hero(1, Vector2i(11, 12))
    for step in 5:
        if steel.can_attack_settlement(1, Map.RIVAL):
            break
        if not steel.move_hero(1, Map.RIVAL - Vector2i.RIGHT):
            _next_day(steel)
    var result := steel.attack_settlement(1, Map.RIVAL)
    check.call(approached and result.get("captured", false)
        and steel.campaign_outcome == Game.CampaignOutcome.STEEL
        and steel.winner == 1, "the reinforced Warlord defeats the passive capital for Steel victory")

static func _next_day(game: Game) -> void:
    game.end_turn(1)
    game.end_turn(2)

static func _take_guarded_relic(game: Game, tile: Vector2i) -> bool:
    return game.last_interceptions.any(func(result): return result.guardian_tile == tile and result.outcome == Game.Battle.Outcome.ATTACKER_WINS) and game.move_hero(1, tile) \
        and game.collect_artifact(1, 1)
