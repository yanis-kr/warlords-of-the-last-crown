extends RefCounted

const Game = preload("res://scripts/core/game_state.gd")

static func run(check: Callable) -> void:
    var game := Game.new()
    var city: Dictionary = game.factions[1].capital
    city.buildings = ["Barracks", "Archery Range", "Stables", "Aerie", "Siege Workshop"]
    for troop: String in Game.Production.RECRUIT_ALL_ORDER:
        city.production[troop] = {"reserve": 2, "days_remaining": 1}
    city.garrison = {}
    city.garrison_origins = {}
    city.garrison_capacity = 100
    game.factions[1].gold = 400
    var before := game.snapshot()
    var proposal := game.preview_recruit_all(1, city.tile, 0)
    check.call(proposal.available and proposal.quantities.heavy_shooters == 1
        and proposal.quantities.archers == 1 and proposal.total_cost == 400,
        "Recruit All proposes highest tiers within gold and capacity")
    check.call(game.snapshot() == before, "Recruit All preview does not mutate state")
    var stale := proposal.duplicate(true)
    game.factions[1].gold = 401
    var stale_before := game.snapshot()
    check.call(not game.recruit_all(1, city.tile, 0, stale).success and game.snapshot() == stale_before,
        "Recruit All rejects a stale preview atomically")
    game.factions[1].gold = 400
    var result := game.recruit_all(1, city.tile, 0, proposal)
    check.call(result.success and city.garrison.heavy_shooters == 1 and city.garrison.archers == 1
        and city.garrison_origins.heavy_shooters[city.civilization] == 1 and game.factions[1].gold == 0,
        "Recruit All commits garrison quantities, cost and origin")
    check.call(not game.preview_recruit_all(1, city.tile, 999).available,
        "Recruit All rejects a remote or unknown army")
    game.factions[1].gold = 1000
    var manual := game.preview_recruit_all(1, city.tile, 0, {"spearmen": 2})
    check.call(manual.available and manual.total_cost == 20 and manual.quantities.spearmen == 2,
        "Recruit All supports manual quantities")
    check.call(not game.preview_recruit_all(1, city.tile, 0, {"spearmen": -1}).available
        and not game.preview_recruit_all(1, city.tile, 0, {"spearmen": 99}).available,
        "Recruit All rejects invalid quantities")
