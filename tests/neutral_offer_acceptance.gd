extends RefCounted

const Fixture = preload("res://tests/targeted_attack_acceptance.gd")
const Game = Fixture.Game
const Target := Fixture.Target

static func run(check: Callable) -> void:
    _encounters(check)
    var game := Fixture._fixture()
    game.factions[1].capital.garrison = {}  # nobody watches from the walls (#922)
    game.selected_army(2).tile = Vector2i(19, 8)
    game.locations[Target] = {"name": "Travellers", "guarded": true,
        "neutral_encounter": true, "join_offer": "paid", "guardians": {"archers": 3}}
    game._update_scouting(1)
    var before := game.snapshot()
    var remote := game.inspect_neutral_offer(1, Target)
    check.call(remote.get("disclosure", {}).get("tier") == Game.CombatPrediction.Tier.POOR
        and remote.disclosure.price == null and remote.disclosure.troops == {"unknown": [1, 20]}
        and game.commit_neutral_approach(1, Target, {}) == {"status": "unconfirmed"}
        and game.snapshot() == before, "remote neutral inspection and dismissal preserve the campaign")
    if remote.is_empty():
        return
    var hidden := Vector2i(1, 1)
    game.locations[hidden] = {"name": "Guard", "guarded": true, "guardians": {"spearmen": 2}}
    remote = game.inspect_neutral_offer(1, Target)
    game.locations[Target].guardians = {"spearmen": 4}
    game.locations[Target].protected_by = [hidden]
    check.call(game.inspect_neutral_offer(1, Target) == remote,
        "equal poor knowledge hides changes in exact price, composition and links")
    game.locations[Target].erase("protected_by")
    var army := game.selected_army(1)
    var allowance := Game.Movement.army_allowance(army)
    army.heroes[0].scouting = 1
    army.movement_spent = Vector2i(allowance - 4, allowance)
    remote = game.inspect_neutral_offer(1, Target)
    var travel := game.commit_neutral_approach(1, Target, remote)
    check.call(travel.status == "day_stop" and game.battle_count == 0 and game.locations.has(Target),
        "confirmed neutral approach stops at the turn boundary without recruitment")
    var copy := Game.new()
    check.call(copy.restore_snapshot(game.snapshot()) and copy.snapshot() == game.snapshot()
        and copy.neutral_approach_intent(1) == game.neutral_approach_intent(1),
        "campaign round trip preserves a neutral approach")
    const PATH := "user://neutral-approach-acceptance.save"
    var saved := Fixture.Save.write(game, true, PATH)
    var loaded := Fixture.Save.read(PATH)
    DirAccess.remove_absolute(PATH)
    check.call(saved == OK and loaded.error == OK and loaded.awaiting_handoff,
        "save file restores neutral approach and handoff together")
    if loaded.error == OK:
        var restored: Game = loaded.state
        restored.end_turn(1)
        restored.end_turn(2)
        var result := restored.continue_neutral_approach(1)
        check.call(result.status in ["contact", "reconfirm", "day_stop"]
            and restored.selected_army(1).tile != army.tile and restored.locations.has(Target),
            "restored approach executes only authorized movement before contact")
    game.end_turn(1)
    check.call(game.neutral_approach_intent(2).is_empty(), "handoff hides the previous seat's approach")
    game.end_turn(2)
    game.locations.erase(Target)
    before = game.snapshot()
    check.call(game.continue_neutral_approach(1).status == "reconfirm"
        and game.selected_army(1).tile == before.factions[1].armies[game._selected_armies[1]].tile
        and game.cancel_neutral_approach(1), "a missing offer halts the restored order and can be cancelled")

    game.locations[Target] = {"name": "Travellers", "guarded": true,
        "neutral_encounter": true, "join_offer": "paid", "guardians": {"spearmen": 1}}
    army.tile = Target + Vector2i.LEFT
    army.troops = {}
    army.heroes[0].scouting = 5
    army.movement_spent = Vector2i(0, 1)
    game.factions[1].gold = 1000
    game._update_scouting(1)
    for radius in [3, 4]:
        army.heroes[0].scouting = radius
        var limited := game.inspect_neutral_offer(1, Target)
        check.call(limited.disclosure.tier == radius - 2 and limited.disclosure.price[0] < limited.disclosure.price[1],
            "intermediate scouting prices use disclosed count bands")
    army.heroes[0].scouting = 5
    Game.Heroes.add_experience(army.heroes[0], 100, game.match_seed)
    remote = game.inspect_neutral_offer(1, Target)
    var quote := game.neutral_offer(1, Target)
    check.call(remote.status == "contact" and remote.disclosure.price == [quote.price, quote.price]
        and game.commit_neutral_approach(1, Target, remote).status == "contact"
        and game.locations.has(Target), "excellent scouting exposes the quote and approach never buys")
    game.factions[1].gold = 0
    check.call(not game.confirm_neutral_recruitment(1, Target, quote) and game.locations.has(Target),
        "changed funds invalidate recruitment approval")
    game.factions[1].gold = 1000
    army.troops = {"spearmen": 1000}
    check.call(not game.confirm_neutral_recruitment(1, Target, quote)
        and game.neutral_offer(1, Target).restriction == "Not enough leadership",
        "changed leadership usage prevents recruitment")
    army.troops = {}
    check.call(game.confirm_neutral_recruitment(1, Target, quote) and army.tile == Target
        and not game.locations.has(Target) and game.factions[1].gold == 1000 - quote.price,
        "pending level choices permit an explicit neutral offer and recruitment")

static func _encounters(check: Callable) -> void:
    var game := Fixture._fixture()
    game.selected_army(2).tile = Vector2i(19, 8)
    game.locations[Target] = {"name": "Travellers", "guarded": true,
        "neutral_encounter": true, "join_offer": "free", "guardians": {"archers": 3}}
    var army := game.selected_army(1)
    army.heroes[0].scouting = 0
    army.troops = {"spearmen": 26}
    game._update_scouting(1)
    var order := game.inspect_neutral_offer(1, Target)
    army.troops.spearmen += 1
    check.call(game.commit_neutral_approach(1, Target, order).status == "reconfirm"
        and army.tile == Fixture.Start and game.battle_count == 0,
        "a changed army invalidates approach consent at the same location")
    army.troops.spearmen -= 1
    var guard := Fixture.Start + Vector2i(1, -1)
    game.terrain[guard] = Game.Movement.Terrain.GRASSLAND
    game.locations[guard] = Fixture._hostile_guard("Patrol")
    var known := Game.new()
    known.restore_snapshot(game.snapshot())
    known._explored[1][guard] = true
    known.factions[1].scouted_landmarks[guard] = {"kind": Game.Landmark.OTHER,
        "guarded": true, "hostile": true, "flying": false}
    var blocked := known.commit_neutral_approach(1, Target, order)
    check.call(blocked.status == "reconfirm" and known.battle_count == 0
        and known.selected_army(1).tile == Fixture.Start, "known guardians invalidate the approved route")
    var surprise := game.commit_neutral_approach(1, Target, order)
    check.call(surprise.status == "intercepted" and surprise.reports[0].guardian_tile == guard
        and game.battle_count == 1 and game.locations.has(Target) and game.neutral_approach_intent(1).is_empty(),
        "a surprise guardian uses the real encounter rules and terminates the approach")
