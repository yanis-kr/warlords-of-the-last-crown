extends RefCounted

## Every hero has their own troops and leadership, and troops change hands lane by lane (#888).
const Game = preload("res://scripts/core/game_state.gd")
const Lanes = preload("res://scripts/core/hero_lanes.gd")
const Movement = preload("res://scripts/core/movement.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")

static func run(check: Callable) -> void:
    _opening_room(check)
    _shares(check)
    _joining_and_parting(check)
    _moving(check)
    _swapping(check)
    _independent_moves(check)
    _tiredness(check)
    _refusals(check)
    _recruits(check)
    _new_heroes(check)
    _artifacts(check)
    _saves(check)

## The whole starting army fits in the starting capital, and construction keeps that room (#918).
static func _opening_room(check: Callable) -> void:
    for map: String in [Game.EXTRA_SMALL, Game.SMALL, Game.STANDARD, Game.LARGE]:
        var game := Game.new(1, 42, map)
        for faction: Dictionary in game.factions.values():
            var city: Dictionary = faction.capital
            var army: Dictionary = faction.armies.values()[0]
            check.call(city.garrison_capacity == 40 + city.capacity_bonus - Game.Scenario.CAPITAL_ROOM_BONUS
                and Movement.leadership_used(city.garrison) + Movement.leadership_used(army.troops) <= city.garrison_capacity,
                "lanes: on map %s a starting capital has room for its starting army" % map)
    var opening := Game.new(1, 42, Game.EXTRA_SMALL)
    var home: Dictionary = opening.factions[1].capital
    var hero: int = opening.selected_army(1).heroes[0].id
    var all := {"spearmen": 18, "archers": 8}
    check.call(_change(opening, hero, home.tile, [{}, all]).get("success", false) and home.garrison == all,
        "lanes: on day 1 the hero can leave every troop in the castle")
    home.pending_construction = {"building": "Town Hall", "completes_day": 3}
    Game.Construction.complete_due(home, 3)
    check.call(home.garrison_capacity == 50, "lanes: a Town Hall adds to the starting room")

## Aldric (hero 1) at the gate of the capital, with a second hero (hero 3) in an army of their own beside him.
static func _city() -> Dictionary:
    var game := Game.new()
    var gate: Vector2i = game.factions[1].capital.tile
    var first := game.selected_army(1)
    first.tile = gate
    var added := game.add_scenario_army(1, Game.Scenario.create_warlord_army(3, gate + Vector2i(0, 3), {}))
    var second: Dictionary = {}
    for army: Dictionary in game.factions[1].armies.values():
        if army.heroes[0].id == 3:
            second = army
    if added:
        second.tile = gate
    var city := game.settlement_at(gate)
    _fill(first, {"spearmen": 8, "archers": 8})
    _fill(second, {"cavalry": 4})
    city.garrison = {"spearmen": 10, "archers": 6}
    city.garrison_origins = Game.TroopRoster.from_counts(city.garrison, "Human")
    city.garrison_fatigue = {}
    city.garrison_capacity = 30
    return {"game": game, "gate": gate, "one": first.heroes[0].id, "two": 3, "first": first, "second": second, "city": city}

static func _fill(army: Dictionary, troops: Dictionary) -> void:
    army.troops = troops.duplicate()
    army.troop_origins = Game.TroopRoster.from_counts(troops, "Human")
    army.movement_spent = Vector2i(0, 1)

static func _change(game, first: Variant, second: Variant, after: Array) -> Dictionary:
    return game.change_lanes(1, game.preview_lanes(1, first, second, after))

static func _shares(check: Callable) -> void:
    var heroes := [Game.Heroes.create(1, "Warlord", "A"), Game.Heroes.create(2, "Ranger", "B")]
    var army := {"heroes": heroes, "troops": {"spearmen": 12}, "hero_troops": {1: {"spearmen": 8}, 2: {"spearmen": 4}}}
    check.call(Lanes.of(army) == {1: {"spearmen": 8}, 2: {"spearmen": 4}}, "lanes: stored shares are read back")
    army.troops = {"spearmen": 6}
    check.call(Lanes.of(army) == {1: {"spearmen": 4}, 2: {"spearmen": 2}}, "lanes: losses fall on every hero in proportion")
    army.troops = {"spearmen": 12, "dragons": 1}
    var over := Lanes.of(army)
    check.call(over[1].get("dragons", 0) + over[2].get("dragons", 0) == 1 and Lanes.arrange(army, army.troops) != {},
        "lanes: troops past every limit stay with somebody, and may be kept")
    army.hero_troops = {}
    army.troops = {"spearmen": 70, "archers": 20}
    var fresh := Lanes.of(army)
    check.call(Lanes.within(heroes, fresh, {}) and fresh[1].get("spearmen", 0) + fresh[2].get("spearmen", 0) == 70,
        "lanes: an army from an older save is shared out within every limit")
    army.troops = {"spearmen": 1}
    army.hero_troops = {1: {}, 2: {"spearmen": 1}, 9: {"spearmen": 5}}
    check.call(Lanes.of(army) == {1: {}, 2: {"spearmen": 1}}, "lanes: a hero who is gone holds nothing")

static func _joining_and_parting(check: Callable) -> void:
    var f := _city()
    var game = f.game
    f.second.movement_spent = Vector2i(1, 2)
    var ids: Array = game.army_ids_at(1, f.gate)
    var id_one: int = game._owned_hero_location(1, f.one).army_id
    var id_two: int = game._owned_hero_location(1, f.two).army_id
    check.call(ids.size() == 2 and game.heroes_at(1, f.gate) == ([f.one, f.two] as Array[int]), "lanes: the heroes on a square are listed army by army")
    check.call(game.merge(1, id_two, id_one, game.preview_merge(1, id_two, id_one)).success
        and game.lane(1, f.one).troops == {"spearmen": 8, "archers": 8} and game.lane(1, f.two).troops == {"cavalry": 4},
        "lanes: heroes who join keep their own troops")
    check.call(game.selected_army(1).troops == {"spearmen": 8, "archers": 8, "cavalry": 4}, "lanes: the army's troops are the sum")
    check.call(game.lane(1, f.one).movement.hero == 48 and game.lane(1, f.two).movement.hero == 24,
        "lanes: joining preserves both heroes’ remaining movement")
    var before: Vector2i = game.selected_army(1).movement_spent
    check.call(_change(game, f.one, f.two, [{"spearmen": 8}, {"archers": 8, "cavalry": 4}]).success
        and game.lane(1, f.two).troops.archers == 8 and game.selected_army(1).movement_spent == before,
        "lanes: heroes of one army hand troops over without tiring")
    var part: Dictionary = game.own_split(1, id_one, [f.two], f.gate)
    check.call(part.available and part.departing_troops == {"archers": 8, "cavalry": 4} and part.retained_troops == {"spearmen": 8}
        and game.split(1, id_one, [f.two], part.departing_origins, f.gate, part).success
        and game.lane(1, f.two).troops == {"archers": 8, "cavalry": 4} and game.lane(1, f.one).troops == {"spearmen": 8},
        "lanes: a hero who parts leaves with their own troops")
    check.call(game.lane(1, f.one).movement.hero == 48 and game.lane(1, f.two).movement.hero == 24,
        "lanes: parting restores each hero’s own travel limit")
    # Two dragons need 140: no pair of starting heroes can pool leadership for one.
    var pair := {"heroes": [Game.Heroes.create(1, "Warlord", "A"), Game.Heroes.create(2, "Warlord", "B")], "troops": {}}
    check.call(game.leadership(pair) == 120 and game.room_for(pair, "dragons") == 0 and game.room_for(pair, "heavy_shooters") == 10,
        "lanes: heroes do not pool leadership for one dragon")

static func _moving(check: Callable) -> void:
    var f := _city()
    var game = f.game
    var before: Dictionary = game.snapshot()
    var preview: Dictionary = game.preview_lanes(1, f.gate, f.one, [{"spearmen": 10}, {"spearmen": 8, "archers": 14}])
    check.call(preview.available and preview.tired.is_empty() and game.snapshot() == before, "lanes: a preview changes nothing")
    check.call(game.change_lanes(1, preview).success and f.city.garrison == {"spearmen": 10} and f.first.troops == {"spearmen": 8, "archers": 14}
        and game.army_origins(f.first).archers == {"Human": 14}, "lanes: a whole stack joins its own kind")
    check.call(game.change_lanes(1, preview).get("reason") == "state_changed", "lanes: an old preview is refused")
    check.call(_change(game, f.gate, f.one, [{"spearmen": 7}, {"spearmen": 11, "archers": 14}]).success and f.city.garrison == {"spearmen": 7},
        "lanes: part of a stack can go")
    check.call(_change(game, f.one, f.two, [{"spearmen": 11}, {"archers": 14, "cavalry": 4}]).success
        and f.second.troops == {"archers": 14, "cavalry": 4}, "lanes: two armies on one square trade")

static func _swapping(check: Callable) -> void:
    var f := _city()
    var game = f.game
    _fill(f.first, {"archers": 30})  # 60 of 60
    f.city.garrison = {"spearmen": 30}  # 30 of 30
    f.city.garrison_origins = Game.TroopRoster.from_counts(f.city.garrison, "Human")
    check.call(_change(game, f.gate, f.one, [{"archers": 15}, {"archers": 15, "spearmen": 30}]).success
        and f.city.garrison == {"archers": 15} and f.first.troops == {"archers": 15, "spearmen": 30},
        "lanes: two full sides swap at once")
    var total := {"archers": 30, "spearmen": 30}
    var refused: Dictionary = game.preview_lanes(1, f.gate, f.one, [{"archers": 16}, {"archers": 14, "spearmen": 30}])
    check.call(not refused.available and refused.reason == "capacity" and refused.side == f.gate and refused.shortfall == 2,
        "lanes: a swap that does not fit says who is short of how much")
    for troop: String in total:
        check.call(f.city.garrison.get(troop, 0) + f.first.troops.get(troop, 0) == total[troop], "lanes: no %s are lost" % troop)
    f.city.garrison_capacity = 20
    check.call(game.preview_lanes(1, f.gate, f.one, [{"archers": 14}, {"archers": 16, "spearmen": 28}]).reason == "invalid_quantity",
        "lanes: troops cannot vanish")
    check.call(game.preview_lanes(1, f.gate, f.one, [{"archers": 14}, {"archers": 16, "spearmen": 30}]).reason == "capacity",
        "lanes: an overfull garrison does not let the hero overfill")

static func _independent_moves(check: Callable) -> void:
    var received := {}
    Movement.receive(received, {"troops": {"archers": 0}, "movement_spent": Vector2i.ONE}, "archers", Vector2i(0, 1))
    check.call(received.archers == Vector2i(0, 1), "lanes: an empty slot cannot tire fresh archers")
    var f := _city()
    var game = f.game
    _fill(f.first, {"spearmen": 2, "cavalry": 1})
    Movement.pay(f.first, 4)
    check.call(game.lane(1, f.one).movement == {"hero": 44, "spearmen": 28, "cavalry": 60},
        "lanes: one point costs each fresh member one point")
    check.call(_change(game, f.gate, f.one, [{"spearmen": 10, "archers": 6, "cavalry": 1}, {"spearmen": 2}]).success
        and game.lane(1, f.gate).movement.cavalry == 60, "lanes: returning cavalry retain fifteen moves")
    f = _city()
    game = f.game
    _fill(f.first, {})
    f.first.heroes[0].movement_bonus = 1
    f.first.movement_spent = Vector2i(3, 13)
    var preview: Dictionary = game.preview_lanes(1, f.gate, f.one, [{"spearmen": 5}, {"spearmen": 5, "archers": 6}])
    check.call(preview.tired.is_empty() and game.change_lanes(1, preview).success
        and game.lane(1, f.one).movement == {"hero": 40, "spearmen": 32, "archers": 32},
        "lanes: a hero at 10/13 leaves both fresh stacks at eight")
    check.call(_change(game, f.gate, f.one, [{"spearmen": 5, "archers": 6}, {"spearmen": 5}]).success
        and game.lane(1, f.gate).movement.archers == 32, "lanes: a round trip costs no moves")
    f.first.troop_spent.spearmen = Vector2i(1, 4)
    preview = game.preview_lanes(1, f.gate, f.one, [{}, {"spearmen": 10, "archers": 6}])
    check.call(preview.tired == [{"moving": f.gate, "troop": "spearmen", "before": 32, "after": 24}]
        and game.change_lanes(1, preview).success and game.lane(1, f.one).movement.archers == 32,
        "lanes: only spearmen merge at six")
    Movement.pay(f.first, 4)
    check.call(game.lane(1, f.one).movement.archers < 32 and game.lane(1, f.one).movement.spearmen < 24,
        "lanes: travel consumes movement from each stack")

static func _tiredness(check: Callable) -> void:
    var f := _city()
    var game = f.game
    f.first.movement_spent = Vector2i(1, 2)
    var preview: Dictionary = game.preview_lanes(1, f.gate, f.one, [{"spearmen": 10, "archers": 7}, {"spearmen": 8, "archers": 7}])
    check.call(preview.tired == [{"gate": f.gate, "troop": "archers", "before": 32, "after": 16}],
        "lanes: tired troops who join fresh ones in the garrison are announced")
    check.call(game.change_lanes(1, preview).success and game.lane(1, f.gate).movement == {"spearmen": 32, "archers": 16},
        "lanes: the whole garrison stack has the moves of its tired part, other stacks keep theirs")
    preview = game.preview_lanes(1, f.gate, f.two, [{"spearmen": 10}, {"cavalry": 4, "archers": 7}])
    check.call(preview.tired.is_empty() and game.change_lanes(1, preview).success
        and Movement.army_remaining(f.second) == 16 and game.lane(1, f.two).movement.cavalry == 64,
        "lanes: tired archers limit travel without tiring cavalry")
    check.call(_change(game, f.gate, f.two, [{"spearmen": 10, "archers": 7}, {"cavalry": 4}]).success
        and Movement.army_remaining(f.second) == 64 and game.lane(1, f.gate).movement.archers == 16,
        "lanes: returning archers retain fatigue and cavalry retain their own moves")
    # Fresh troops who join tired ones lose moves as well.
    f = _city()
    game = f.game
    f.city.garrison_capacity = 60
    f.city.garrison_fatigue = {"archers": [{"quantity": 6, "spent": Vector2i(1, 1)}]}
    preview = game.preview_lanes(1, f.gate, f.one, [{"spearmen": 10, "archers": 14}, {"spearmen": 8}])
    check.call(preview.tired == [{"moving": f.one, "troop": "archers", "before": 32, "after": 0}],
        "lanes: fresh troops who join a tired garrison stack are announced")
    f.first.movement_spent = Vector2i(1, 1)
    preview = game.preview_lanes(1, f.gate, f.one, [{"archers": 6}, {"spearmen": 18, "archers": 8}])
    check.call(preview.tired == [{"moving": f.gate, "troop": "spearmen", "before": 32, "after": 0}],
        "lanes: fresh garrison troops who join a tired hero are announced")
    preview = game.preview_lanes(1, f.one, f.two, [{"spearmen": 8, "archers": 8, "cavalry": 4}, {}])
    check.call(preview.tired.is_empty(), "lanes: cavalry stay fresh beside exhausted infantry")
    # A relay through the garrison: one tired spearman, then the whole stack to the other, rested hero.
    f = _city()
    game = f.game
    f.first.movement_spent = Vector2i(1, 1)
    check.call(_change(game, f.gate, f.one, [{"spearmen": 11, "archers": 6}, {"spearmen": 7, "archers": 8}]).success
        and _change(game, f.gate, f.two, [{"spearmen": 1, "archers": 6}, {"spearmen": 10, "cavalry": 4}]).success
        and Movement.army_remaining(f.second) == 0, "lanes: a relay through the garrison cannot win moves back")
    # A swap tires neither side with its own troops.
    f = _city()
    game = f.game
    f.first.movement_spent = Vector2i(1, 2)
    check.call(_change(game, f.gate, f.one, [{"archers": 14}, {"spearmen": 18}]).success
        and game.lane(1, f.gate).movement == {"archers": 16} and f.first.movement_spent == Vector2i(1, 2),
        "lanes: after a swap each side has the moves of what it received")
    # Saves from before the rule hold batches.
    f.city.garrison_fatigue = {"archers": [{"quantity": 2, "spent": Vector2i(1, 4)}, {"quantity": 1, "spent": Vector2i(3, 4)}]}
    check.call(game.lane(1, f.gate).movement == {"archers": 8}, "lanes: old batches count as one, as tired as the worst")

static func _refusals(check: Callable) -> void:
    var f := _city()
    var game = f.game
    var same := [{"spearmen": 10, "archers": 6}, {"spearmen": 8, "archers": 8}]
    check.call(game.lane(2, f.one, 2) == {} and game.lane(2, f.gate, 2) == {} and game.lane(1, 999) == {} and game.lane(1, "x") == {},
        "lanes: nobody else sees a hero's troops or a garrison")
    check.call(game.preview_lanes(2, f.gate, f.one, same, 2).reason == "unavailable"
        and game.preview_lanes(1, f.one, f.one, [{}, {}]).reason == "unavailable", "lanes: strangers and one side alone are refused")
    check.call(game.change_lanes(1, {}).reason == "invalid_preview", "lanes: a command needs its preview")
    f.first.tile = f.gate + Vector2i(0, 3)
    check.call(game.preview_lanes(1, f.gate, f.one, same).reason == "not_local"
        and game.preview_lanes(1, f.one, f.two, [{"spearmen": 8, "archers": 8}, {"cavalry": 4}]).reason == "not_adjacent",
        "lanes: heroes who are not here cannot trade")

static func _recruits(check: Callable) -> void:
    var f := _city()
    var game = f.game
    var id_one: int = game._owned_hero_location(1, f.one).army_id
    var id_two: int = game._owned_hero_location(1, f.two).army_id
    game.merge(1, id_two, id_one, game.preview_merge(1, id_two, id_one))
    game.factions[1].gold = 10000
    f.city.production.spearmen.reserve = 60
    f.city.garrison = {}
    f.city.garrison_origins = {}
    var offer: Dictionary = game.preview_recruit_split(1, f.gate, id_one, {"spearmen": 60}, f.two)
    # The second hero has 48 free and is asked first; the first hero has 36.
    check.call(offer.available and offer.hero.joining == {f.two: {"spearmen": 48}, f.one: {"spearmen": 12}} and offer.garrison.quantities.spearmen == 0,
        "lanes: recruits fill the chosen hero first, then the others")
    check.call(game.recruit_split(1, f.gate, id_one, offer).success and game.lane(1, f.two).troops == {"cavalry": 4, "spearmen": 48}
        and game.lane(1, f.one).troops == {"spearmen": 20, "archers": 8}, "lanes: recruits stay with the hero who took them")
    check.call(game.disband_troops(1, "spearmen", 5, f.two) and game.lane(1, f.two).troops.spearmen == 43 and game.lane(1, f.one).troops.spearmen == 20
        and not game.disband_troops(1, "cavalry", 1, f.one), "lanes: a hero dismisses only their own troops")

    # Recruits share the moves of a tired garrison stack, and the offer says so before anyone pays.
    f = _city()
    game = f.game
    game.factions[1].gold = 10000
    f.city.production.spearmen.reserve = 5
    check.call(game.preview_recruit_split(1, f.gate, 0, {"spearmen": 2}).garrison.tired == {}, "lanes: nothing to say about a rested garrison")
    f.city.garrison_fatigue = {"spearmen": [{"quantity": 10, "spent": Vector2i(1, 2)}]}
    offer = game.preview_recruit_split(1, f.gate, 0, {"spearmen": 2})
    check.call(offer.available and offer.garrison.tired == {"spearmen": 16}
        and game.preview_recruit_split(1, f.gate, 0, {"spearmen": 0}).garrison.tired == {}
        and game.recruit_split(1, f.gate, 0, offer).success and game.lane(1, f.gate).movement.spearmen == 16,
        "lanes: recruits who join a tired garrison stack are announced with the moves they get")
    # An order divided between a rested hero and that garrison tires only the garrison's part.
    f = _city()
    game = f.game
    game.factions[1].gold = 10000
    f.city.production.spearmen.reserve = 60
    f.city.garrison_fatigue = {"spearmen": [{"quantity": 10, "spent": Vector2i(1, 2)}]}
    var hero_army: int = game._owned_hero_location(1, f.one).army_id
    offer = game.preview_recruit_split(1, f.gate, hero_army, {"spearmen": 38}, f.one)
    check.call(offer.available and offer.hero.quantities.spearmen == 36 and offer.garrison.quantities.spearmen == 2 and offer.garrison.tired == {"spearmen": 16}
        and game.recruit_split(1, f.gate, hero_army, offer).success and game.lane(1, f.one).movement.spearmen == 32 and game.lane(1, f.gate).movement.spearmen == 16,
        "lanes: a divided order tires only the recruits in the garrison: %s %s" % [offer.hero.get("quantities"), offer.garrison.get("tired")])

static func _artifacts(check: Callable) -> void:
    var f := _city()
    var game = f.game
    var id_one: int = game._owned_hero_location(1, f.one).army_id
    var id_two: int = game._owned_hero_location(1, f.two).army_id
    f.first.heroes[0].equipment.helmet = Game.Artifacts.HELM
    _fill(f.first, {"spearmen": 65})
    game.merge(1, id_two, id_one, game.preview_merge(1, id_two, id_one))
    var refused: Dictionary = game.preview_artifact(1, f.one, "helmet", f.two, "helmet", Game.Artifacts.HELM)
    check.call(refused.reason == "capacity" and refused.shortfall == 5 and refused.capacity == 60,
        "lanes: a helm stays while its bearer's own troops need it, whatever room the others have")
    _change(game, f.one, f.two, [{"spearmen": 60}, {"spearmen": 5, "cavalry": 4}])
    check.call(game.preview_artifact(1, f.one, "helmet", f.two, "helmet", Game.Artifacts.HELM).available,
        "lanes: it can go once they are fewer")

## Whoever is hired or called back starts without troops, and nobody's troops drift when a limit changes.
static func _new_heroes(check: Callable) -> void:
    var f := _city()
    var game = f.game
    f.second.tile = f.gate + Vector2i(0, 3)
    var hired: Dictionary = Game.Heroes.create(game._next_hero_id, "Warlord", "Godric")
    game._next_hero_id += 1
    game._place_recruited_hero(hired, f.gate)
    var kept: bool = game.lane(1, f.one).troops == {"spearmen": 8, "archers": 8} and game.lane(1, hired.id).troops.is_empty()
    hired.leadership += 25
    check.call(kept and game.lane(1, f.one).troops == {"spearmen": 8, "archers": 8} and game.lane(1, hired.id).troops.is_empty(),
        "lanes: a hired hero takes nobody's troops")
    f = _city()
    game = f.game
    f.second.tile = f.gate + Vector2i(0, 3)
    var fallen: Dictionary = Game.Heroes.create(game._next_hero_id, "Warlord", "Edric")
    fallen.leadership += 5
    game._next_hero_id += 1
    game.fallen_heroes[fallen.id] = {"hero": fallen, "faction": 1, "tile": f.gate}
    game.factions[1].gold = 100000
    game.select_army(1, game._owned_hero_location(1, f.one).army_id)
    var risen: bool = game.resurrect_hero(1, fallen.id)
    check.call(risen and game.lane(1, f.one).troops == {"spearmen": 8, "archers": 8} and game.lane(1, fallen.id).troops.is_empty(),
        "lanes: a hero called back takes nobody's troops (%s %s)" % [risen, game.resurrection_options(1)])

static func _saves(check: Callable) -> void:
    var f := _city()
    var game = f.game
    var id_one: int = game._owned_hero_location(1, f.one).army_id
    var id_two: int = game._owned_hero_location(1, f.two).army_id
    game.merge(1, id_two, id_one, game.preview_merge(1, id_two, id_one))
    var data: Dictionary = game.snapshot()
    var copy := Game.new()
    check.call(copy.restore_snapshot(data) and copy.lane(1, f.two).troops == {"cavalry": 4}, "lanes: a save keeps every hero's troops")
    data.factions[1].armies[id_one].erase("hero_troops")
    copy = Game.new()
    check.call(copy.restore_snapshot(data) and copy.selected_army(1).troops == game.selected_army(1).troops
        and Lanes.within(copy.selected_army(1).heroes, Lanes.of(copy.selected_army(1)), {}), "lanes: a save without shares still loads")
    var path := "user://hero-lanes-%d.save" % Time.get_ticks_usec()
    var written := CampaignSave.write(copy, false, path)
    var loaded := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check.call(written == OK and loaded.error == OK and loaded.state.selected_army(1).get("hero_troops") == Lanes.of(copy.selected_army(1)),
        "lanes: loading such a save from its file settles the shares once")
    data.factions[1].armies[id_one].hero_troops = {f.one: {"spearmen": -3}}
    check.call(not Game.new().restore_snapshot(data), "lanes: broken shares are refused")
