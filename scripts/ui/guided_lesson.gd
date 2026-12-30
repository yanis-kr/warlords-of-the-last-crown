extends RefCounted
## What to tap next in the Guided Tutorial (TAD v0.15 §6), read from the screen the player is on. The coach points at it and
## Next taps it, so the lesson always shows the game's own controls. This only looks; it changes nothing.
##
## An answer holds "text" and one of: "tile" (a square of the map), "control" (a button), "close" (a screen without a part in
## the lesson), or none of them when only going back to the beginning of the step can help.

const Scenario = preload("res://scripts/core/guided_scenario.gd")
const Tutorial = preload("res://scripts/core/guided_tutorial.gd")
const Construction = preload("res://scripts/core/construction.gd")
const NONE := Vector2i(-1, -1)

## What each place of power is good for.
const PLACE_LESSONS := {
    "Library": "A Library gives your hero experience. Tap it.",
    "Raven Shrine": "A Raven Shrine gives experience too, half as much. Tap it.",
    "Warrior's Academy": "At a Warrior's Academy your hero learns to lead more troops. Tap it.",
    "Fountain of Endurance": "A Fountain of Endurance makes your troops harder to hurt. Tap it.",
    "Ranger's Lodge": "At a Ranger's Lodge your hero learns to see farther. Tap it.",
}
## The way to the rival castle, until the castle itself is in sight.
const CASTLE_ROAD := [Vector2i(14, 14), Scenario.APPROACH]

static func next(ui, lesson: Tutorial) -> Dictionary:
    var step := lesson.current()
    if step.is_empty():
        return {}
    var army := lesson.army()
    if army.is_empty() and not ui.battle_report.visible:
        return _say("Your hero has fallen. Next takes you back to the beginning of this step.")
    var open := _open_screen(ui, lesson, step.id)
    return open if not open.is_empty() else _on_map(ui, lesson, step.id, army)

static func _say(text: String) -> Dictionary:
    return {"text": String(TranslationServer.translate(text))}

static func _tap(control: Control, text: String) -> Dictionary:
    var answer := _say(text)
    if control != null:
        answer.control = control
    return answer

static func _square(tile: Vector2i, text: String) -> Dictionary:
    var answer := _say(text)
    answer.tile = tile
    return answer

static func _named(root: Node, name: String) -> Button:
    var found := root.find_child(name, true, false) as Button
    return found if found != null and found.is_visible_in_tree() and not found.disabled else null

## Screens over the map: the step goes on there, or the way back to the map comes first.
static func _open_screen(ui, lesson: Tutorial, id: String) -> Dictionary:
    if ui.confirm_dialog.visible:
        return _tap(ui.confirm_dialog.cancel_button, "This is not part of the lesson. Go back.")
    if ui.new_day_report.visible:
        return _tap(ui.new_day_report.done, "Every morning your kingdom reports its income and what was finished.")
    if ui.battle_report.visible:
        var report = ui.battle_report
        if report.done.is_visible_in_tree() and not report.done.disabled:
            return _tap(report.done, "Here you see who fell and what your hero gained.")
        return _tap(report.skip_button, "Battles run by themselves, round by round. Watch, or skip to the result.")
    if ui.attack_confirmation.visible:
        var wanted: Vector2i = {"patrol": Scenario.BAND, "castle": Scenario.RIVAL}.get(id, NONE)
        if ui.attack_tile == wanted and not ui.attack_confirmation.confirm_button.disabled:
            return _tap(ui.attack_confirmation.confirm_button, "Army Power sums up troops and heroes. Compare both sides, then attack.")
        return _tap(ui.attack_confirmation.cancel_button, "Not this battle yet. Go back to the map.")
    if ui.neutral_confirmation.visible:
        if id == "join" and not ui.neutral_confirmation.confirm_button.disabled:
            return _tap(ui.neutral_confirmation.confirm_button, "They come for free; some bands ask for gold. Let them join."
                if ui.neutral_confirmation.confirm_button.text == ui.tr("Join") else "This band may join you. Your hero rides up to them first.")
        return _tap(ui.neutral_confirmation.cancel_button, "This is not part of the lesson. Go back.")
    if ui.reward_panel.visible:
        return _question(ui, id)
    if ui.excavation_panel.visible:
        if id == "dig" and lesson.army().tile == Scenario.FORGE:
            return _tap(_named(ui.excavation_panel, "StartExcavation"), "Digging takes the whole day and ends when your next turn begins. Start.")
        return _tap(_named(ui.excavation_panel, "CancelExcavation"), "This is not the right spot, or not the time to dig. Go back.")
    if ui.world_window.visible:
        return _tap(ui.world_window.first_focus, "This map shows where your cities lie. Close it to go on.")
    if ui.recruitment_panel.visible:
        if lesson.army().tile == {"camp": Scenario.CAMP, "lair": Scenario.LAIR}.get(id, NONE):
            if ui.recruitment_panel.to_army.disabled:
                return _say("No one can be hired here now. Next takes you back to the beginning of this step.")
            return _tap(ui.recruitment_panel.to_army, "One is enough for now. Buy for your army." if id == "camp"
                else "Dragons cannot be trained in a city. They are strong, and expensive. Hire this one.")
        return _tap(ui.recruitment_panel.done, "New troops come here again in some days. Go back to the map.")
    if ui.settlement_management.visible:
        return _city(ui.settlement_management, lesson, id)
    if ui.troop_panel.visible:
        if id == "forge" and ui.troop_panel.open_question() == ui.troop_panel.forge_confirmation:
            return _tap(ui.troop_panel.forge_confirmation.get_ok_button(), "Forging the Crown wins the campaign, even while rivals remain. Forge it!")
        if ui.troop_panel.open_question() != null:
            return _tap(ui.troop_panel.question_buttons().slice(0, 2).back(), "This is not part of the lesson. Go back.")
        if id == "level" and ui.troop_panel.level_up_button.is_visible_in_tree():
            return _tap(ui.troop_panel.level_up_button, "This is your hero: skills, artifacts, troops. Open Level Up.")
        if id == "forge" and ui.troop_panel.forge_button.is_visible_in_tree():
            return _tap(ui.troop_panel.forge_button, "All three relics, one hero, on the Forge. Tap Forge the Lost Crown.")
        return _tap(_named(ui.troop_panel, "TroopDone"), "This is your hero: skills, artifacts and troops. Go back to the map.")
    if ui.exchange_panel.visible:
        return _exchange(ui.exchange_panel, lesson, id)
    if not ui.board_and_controls.visible:
        var other := _say("This screen is not part of the lesson. Next closes it.")
        other.close = true
        return other
    if ui.command_frame.visible:
        return _tap(_named(ui.command_frame, "CloseActions"), "The menu holds settings, the guide and the rarer orders. Resume leads back.")
    return {}

static func _question(ui, id: String) -> Dictionary:
    var choices: Control = ui.reward_choices
    for entry: Array in [["EndTurnConfirm", "The game reminds you of what is left to do today. End the turn anyway."],
            ["TakeGold", "A chest gives gold or experience. Take the gold: it helps to pay for a building."],
            ["PickUp0", "The same hero must carry every Crown Relic. Worn or in the backpack, both count." if id == "ring"
                else "A hero wears an artifact at once. The Sword makes the whole army stronger."],
            ["LevelOption0", "Choose what your hero becomes better at, for good."]]:
        var button := _named(choices, entry[0])
        if button != null:
            return _tap(button, entry[1])
    return _tap(choices.find_children("*", "Button", true, false).back(), "Close this to go on.")

static func _exchange(panel, lesson: Tutorial, id: String) -> Dictionary:
    if id == "share" and panel.open_question() == panel.moves.question and panel.moves.question.title == panel.tr("Tired troops"):
        return _tap(panel.moves.question.get_ok_button(), "Some of these troops walked today. Together they go only as far as the most tired ones until tomorrow. That is fine here.")
    if panel.open_question() != null:
        return _tap(panel.question_buttons()[1], "This is not part of the lesson. Go back.")
    if panel.halves[1].is_garrison():
        return _tap(panel.done_button, "Here troops move between the city and your hero. Go back.")
    var mine: int = 0 if lesson.game.factions[1].armies.get(panel.halves[0].army_id, {}) == lesson.army() else 1
    if id == "share":
        if panel.chosen.get("troop", "") == "archers":
            return _tap(panel.halves[1 - mine].lane.figure, "Now tap the other hero, or any green place. Dragging works as well.")
        for source: Dictionary in panel.halves[mine].lane.sources:
            if source.item.get("troop", "") == "archers":
                return _tap(source.control, "Heroes who meet exchange troops and artifacts. Tap your archers.")
    return _tap(panel.done_button, "Artifacts change hands in the same way. Go back to the map.")

static func _range() -> Dictionary:
    return Construction.BUILDINGS[Tutorial.RANGE]

static func _city(city, lesson: Tutorial, id: String) -> Dictionary:
    if city.gate != lesson.game.factions[1].capital.tile:
        return _tap(city.back_button, "The lesson goes on in your capital. Go back.")
    var sheet = city.building_sheet
    if sheet.visible:
        if id == "build" and sheet.building == Tutorial.RANGE and not sheet.action.disabled:
            return _tap(sheet.action, "It costs %d gold and is ready %s. Start the construction." % [
                _range().cost, "tomorrow" if _range().days == 1 else "in %d days" % _range().days])
        return _tap(sheet.close, "Close this building.")
    if id == "build" and lesson.game.factions[1].gold >= _range().cost:
        var card := _named(city.build_tab, "CardArcheryRange")
        return _tap(card, "Every building adds something. Choose the Archery Range, where archers train.") if card != null \
            else _tap(_named(city, "CityTabBuild"), "This is your city. Open Build.")
    if id == "recruit":
        var troops = city.recruit_tab
        if not troops.is_visible_in_tree():
            return _tap(_named(city, "CityTabRecruit"), "Open Recruit. The number says how many soldiers are waiting.")
        if troops.quantities.get("archers", 0) == 0:
            var most := _named(troops, "Maxarchers")
            return _tap(most, "New soldiers join the hero who is here, and then the garrison. Take all the archers.") if most != null \
                else _say("No archers can be recruited now. Next takes you back to the beginning of this step.")
        return _tap(troops.recruit_button, "The button shows the price. Recruit them.")
    return _tap(city.back_button, "Go back to the map.")

static func _on_map(ui, lesson: Tutorial, id: String, army: Dictionary) -> Dictionary:
    var kingdom: Dictionary = lesson.game.factions[1]
    match id:
        "chest":
            return _travel(ui, lesson, army, Scenario.CHEST, "A treasure chest lies to the north. Tap it to see the way.",
                "The bright squares are as far as your hero gets today. Tap the chest again to go.")
        "patrol":
            return _travel(ui, lesson, army, Scenario.BAND, "A patrol guards the road. Tap it to see your chances.",
                "The forecast compares both armies and their heroes. Tap the patrol again to attack.")
        "level":
            var figure := _named(ui.troop_strip_items, "SelectedHeroFigure")
            if figure == null or not _is_selected(ui, lesson, army):
                return _select(ui, lesson, army)
            return _tap(figure, "The battle gave your hero enough experience for a new level. Tap the portrait.")
        "join":
            return _travel(ui, lesson, army, Scenario.RIDERS, "Not every band wants to fight. Tap the Free Riders.",
                "Tap the riders again to hear their offer.")
        "camp":
            return _travel(ui, lesson, army, Scenario.CAMP, "Troops are for hire at a Mercenary Camp. Often guards must be beaten first; here they are gone. Tap it.",
                "Tap it again to go there.")
        "lair":
            return _travel(ui, lesson, army, Scenario.LAIR, "A Dragon Lair works the same way. Tap it.", "Tap it again to go there.")
        "places":
            var place := lesson.next_place()
            return _travel(ui, lesson, army, place, PLACE_LESSONS[Scenario.PLACES[place]], "Tap it again to go there.")
        "home":
            return _travel(ui, lesson, army, Scenario.HOME, "Go home. Tap your city.", "Tap the city again to enter through its gate.")
        "build", "recruit":
            if army.tile != Scenario.HOME:
                return _travel(ui, lesson, army, Scenario.HOME, "Your hero has to be in the city. Tap your city.", "Tap the city again to go there.")
            if id == "build" and (kingdom.gold < _range().cost or kingdom.capital.has("pending_construction")):
                return _tap(ui.end_turn_button, "That has to wait. End the turn: tomorrow brings new gold.")
            if not _is_selected(ui, lesson, army):
                return _select(ui, lesson, army)
            return _tap(ui.site_action, "Your hero stands in the gate. Enter the city.")
        "day":
            return _tap(ui.end_turn_button, "Building takes a day. When you have nothing left to do, end the turn.")
        "share":
            if army.troops.get("archers", 0) == 0:
                return _say("The archers are gone. Next takes you back to the beginning of this step.")
            if army.tile == lesson.ally().tile and _is_selected(ui, lesson, army):
                if ui.meet_here_button.is_visible_in_tree():
                    return _tap(ui.meet_here_button, "Rowan is here. Tap the button to exchange.")
                return _say("Rowan has moved. Next takes you back to the beginning of this step.")
            return _travel(ui, lesson, army, lesson.ally().tile, "Your second hero, Rowan, has no troops yet. Send your hero there: tap Rowan.",
                "Tap Rowan again. When heroes meet, they can exchange.")
        "sword":
            return _travel(ui, lesson, army, Scenario.SWORD, "The Sword of Dominion, one of the three Crown Relics, lies near your city. Tap it.",
                "Tap it again to go there.")
        "castle":
            if lesson.game.tile_visibility(1, Scenario.RIVAL) == lesson.game.Visibility.VISIBLE:
                return _travel(ui, lesson, army, Scenario.RIVAL, "There is the rival castle. Tap it to see your chances.",
                    "A castle falls when its garrison is beaten. Tap it again to attack.")
            for tile: Vector2i in CASTLE_ROAD:
                if army.tile.x < tile.x:
                    return _travel(ui, lesson, army, tile, "Taking every rival city and defeating every rival hero wins a campaign. A rival lives in the east: tap the road ahead.", "Tap it again to go there.")
        "ring":
            return _travel(ui, lesson, army, Scenario.RING, "The other way to win is the Last Crown: one hero must carry all three Crown Relics. The Ring of Abundance is the second. Tap it.",
                "Tap it again to go there.")
        "obelisks":
            return _travel(ui, lesson, army, lesson.next_obelisk(), String(TranslationServer.translate(
                "The third relic is buried. Visit all four obelisks to learn where: %d of %d so far. Tap the next one.")) % [
                lesson.game.fragment_count(1), lesson.game.fragment_total()], "Tap it again to go there.")
        "dig":
            return _dig(ui, lesson, army)
        "forge":
            if not lesson.game.known_forge_tile(1) == army.tile:
                return _travel(ui, lesson, army, Scenario.FORGE, "The Crown can only be forged on the Ancient Forge, where the relic was buried. Tap the Forge.",
                    "Tap it again to go there.")
            if not _is_selected(ui, lesson, army):
                return _select(ui, lesson, army)
            if ui.place_buttons.forge.is_visible_in_tree():
                return _tap(ui.place_buttons.forge, "One hero has all three relics and stands on the Ancient Forge. Now, and only here, the Crown can be forged. Tap Forge Crown.")
            return _say("One hero must carry all three relics. Next takes you back to the beginning of this step.")
    return _say("Next takes you back to the beginning of this step.")

## The buried relic: go to the spot, dig with a rested hero and stay there overnight.
static func _dig(ui, lesson: Tutorial, army: Dictionary) -> Dictionary:
    if lesson.game.buried_relic_recovered:
        return _say("One hero must carry all three relics. Next takes you back to the beginning of this step.")
    if army.tile != Scenario.FORGE:
        if not ui.burial_shown and ui.place_buttons.burial.is_visible_in_tree():
            return _tap(ui.place_buttons.burial, "You have visited all four obelisks, so the burial site is known. Tap Burial Site: the map takes you there.")
        var dark: bool = lesson.game.tile_visibility(1, Scenario.FORGE) == lesson.game.Visibility.UNEXPLORED
        if ui.map_focus_tile == Scenario.FORGE:
            var card := _named(ui.hero_items, "HeroRibbonCard%d_1" % lesson.game.factions[1].armies.find_key(army))
            if card == null and ui.hero_chip.is_visible_in_tree():  # the list is minimized; the square of the hero would take the map away from the site
                return _tap(ui.hero_chip, "Here lies the last relic. The mark shows even where the land is still dark. To go back to your hero, open the hero list." if dark
                    else "Here lies the last relic, on the marked square. To go back to your hero, open the hero list.")
            var way := "Here lies the last relic. The mark shows even where the land is still dark. Now go back to your hero: tap the portrait." if dark \
                else "Here lies the last relic, on the marked square. Now go back to your hero: tap the portrait."
            return _tap(card, way) if card != null else _square(army.tile, way)
        if dark:
            return _travel(ui, lesson, army, Scenario.DIG_ROAD, "No way leads into undiscovered land. Go closer first: tap this square near the burial site.",
                "Tap it again. On the way your hero uncovers the land around.")
        return _travel(ui, lesson, army, Scenario.FORGE, "The burial site is out of the dark. Tap the marked square.", "Tap it again to go there.")
    if not _is_selected(ui, lesson, army):
        return _select(ui, lesson, army)
    var digs: Dictionary = lesson.game.factions[1].excavations
    if digs.has(lesson.game.factions[1].armies.find_key(army)):
        return _tap(ui.end_turn_button, "Your hero is digging. Stay on this spot until tomorrow; leaving stops the dig. End the turn.")
    if ui.place_buttons.excavate.is_visible_in_tree():
        return _tap(ui.place_buttons.excavate, "Your hero is rested and stands on the spot. Tap Excavate.")
    return _tap(ui.end_turn_button, "Digging needs a full day, and your hero has moved today. Stay on this spot and end the turn.")

static func _is_selected(ui, lesson: Tutorial, army: Dictionary) -> bool:
    return ui.board.selected and lesson.game.selected_army(1) == army

static func _select(ui, lesson: Tutorial, army: Dictionary) -> Dictionary:
    var other := lesson.ally()
    if not other.is_empty() and other.tile == army.tile:  # a tap on the square would not say which of the two
        var card := _named(ui.hero_items, "HeroRibbonCard%d_1" % lesson.game.factions[1].armies.find_key(army))
        return _tap(card if card != null else ui.hero_chip, "Two of your heroes stand here. Choose the first one in the list.")
    return _square(army.tile, "This is your hero. Tap the hero to give orders.")

## Whether the way to an enemy or to a band that may join is known, but neither a step on it nor the attack or the offer is possible before tomorrow.
static func _attack_waits(game, tile: Vector2i) -> bool:
    if game.inspect_neutral_offer(1, tile).get("status", "") == "insufficient":  # a band that may join is not a battle
        return true
    var combat: Dictionary = game.preview_combat_route(1, tile)
    if combat.get("kind", "") != "target" or not combat.reachable:
        return false
    var order: Dictionary = game.preview_targeted_attack(1, tile)
    if order.has("target"):
        return order.status == "insufficient"
    var road: Array = combat.path.slice(0, -1)  # to the gate of a city
    return not game.attack_movement(1, tile).enough if road.is_empty() else game.preview_route(1, road.back()).get("today", 0) == 0

## Two taps lead to a square: the first shows the way and the forecast, the second goes there.
static func _travel(ui, lesson: Tutorial, army: Dictionary, tile: Vector2i, first: String, second: String) -> Dictionary:
    if not _is_selected(ui, lesson, army):
        return _select(ui, lesson, army)
    if _attack_waits(lesson.game, tile):
        return _tap(ui.end_turn_button, "Your hero cannot go further today. End the turn.")
    if ui.combat_preview_tile == tile:
        return _square(tile, second)
    if army.tile == tile and ui.site_action.is_visible_in_tree():
        return _tap(ui.site_action, "Your hero is there. This button uses the place.")
    var shown: bool = ui.preview_destination == tile
    if shown and (ui.board.preview.is_empty() or ui.follow_button.disabled) or lesson.game.movement_left(1) == 0:
        return _tap(ui.end_turn_button, "Your hero cannot go further today. End the turn.")
    if not shown:
        return _square(tile, first)
    if ui.board.preview.stops.size() > 1:
        return _square(tile, "The way takes more than one day. Tap again: your hero goes as far as today allows.")
    return _square(tile, second)
