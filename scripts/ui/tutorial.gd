extends RefCounted

const Map = preload("res://scripts/core/tutorial_scenario.gd")
const Movement = preload("res://scripts/core/movement.gd")

var target := Vector2i(-1, -1)
var siege_reviewed := false
var wrong_reward := false
var victory_route := ""

func instruction(ui) -> String:
    target = Vector2i(-1, -1)
    var state = ui.state
    if state.campaign_outcome != state.CampaignOutcome.ONGOING:
        return ""
    var army: Dictionary = state.selected_army(1)
    var home: Dictionary = state.factions[1].capital
    var warlord := _army_with_class(state, "Warlord")
    if warlord.is_empty() or wrong_reward:
        return tr("Open Tutorial Options to restart this lesson.")
    if ui.battle_report.visible:
        if state.hamlets[Map.HAMLET].owner == 1 and not siege_reviewed:
            return tr("Spearmen fell before archers, then cavalry. Surviving cavalry remain together. Press Done when the battle ends.")
        return tr("Watch the battle, then review the battle results and press Done.")
    if ui.attack_confirmation.visible:
        return tr("Review the estimated battle, then press Attack or Cancel.")
    if ui.neutral_confirmation.visible:
        if not ui.neutral_quote.is_empty():
            return tr("Review the joining troops and price, then press Join.")
        return tr("Review the offer, then press Approach.") if ui.neutral_preview.get("status") == "approach" else \
            tr("Review the offer, then press Review offer.")
    if state.locations.has(Map.MONSTERS):
        if not ui.board.selected:
            target = warlord.tile
            return tr("Select your level-10 Warlord and his cavalry.")
        target = Map.MONSTERS if state.can_attack_neutral(1, Map.MONSTERS) else Vector2i(8, 12)
        if ui.attack_tile == Map.MONSTERS:
            return tr("Select the monster band or its marked direction to review the attack.")
        return tr("Tap the highlighted tile to approach or attack the monster band.")
    if not ui.board.selected and state.hamlets[Map.HAMLET].owner != 1:
        target = warlord.tile
        return tr("Select the Warlord to continue.")
    if state.locations.has(Map.RIDERS):
        if warlord.tile == Vector2i(8, 12):
            target = Map.MONSTERS
            return tr("Advance to the cleared tile beside the Free Riders.")
        target = Map.RIDERS
        if ui.attack_tile == target:
            return tr("Review the offer and confirm joining. Free Riders join your Cavalry and move at %d MP.") % Movement.TROOPS.cavalry.points
        return tr("Select the Warlord and tap the Free Riders to see their offer.")
    if state.locations.has(Map.INFANTRY):
        target = Map.INFANTRY
        if ui.attack_tile == target:
            return tr("Review the offer and confirm joining. The infantry protects your riders but lowers the army's speed.")
        return tr("Tap the highlighted free warband to enlist its spearmen and archers.")
    if state.hamlets[Map.HAMLET].owner != 1:
        target = Map.HAMLET
        return tr("Select Roadwatch and review the attack. Its garrison includes a Ballista.")
    var ranger := _army_with_class(state, "Ranger")
    if ranger.is_empty():
        if not home.get("pending_recruits", []).is_empty():
            return tr("Press End Turn. The Ranger and your income arrive when your next turn begins.")
        target = Map.CAPITAL
        var city_shown: bool = ui.settlement_management.visible and ui.settlement_management.gate == Map.CAPITAL
        if city_shown and ui.settlement_management.tavern_view.is_visible_in_tree():
            return tr("Choose the Ranger candidate and place the hiring order.")
        # Other cities have no Tavern, so only the capital's screens name it.
        if ui.troop_panel.visible and state.selected_army(1).get("tile") == Map.CAPITAL:
            return tr("Press Open City, then tap the Tavern to hire a Ranger.")
        if city_shown:
            return tr("Tap the Tavern to hire a Ranger.")
        return tr("Open My Kingdom and choose the home capital's Tavern. Keep the Warlord out of the capital so the Ranger forms a new army.")
    if not ranger.troops.has("dragons") and state.fragment_count(1) < Map.FRAGMENT_COUNT:
        target = ranger.tile
        # The Dragons wait in the capital, and only the Ranger there is to take them.
        if is_same(state.factions[1].armies.get(state.visiting_army_id(Map.CAPITAL)), ranger):
            if ui.troop_panel.visible and is_same(state.selected_army(1), ranger):
                return tr("Press Open City, then tap the Dragons in the garrison.")
            if ui.settlement_management.visible and ui.settlement_management.gate == Map.CAPITAL:
                if ui.settlement_management.tabs.current_tab != ui.settlement_management.TAB_CITY:
                    return tr("Open the City tab, then tap the Dragons in the garrison.")
                if ui.settlement_management.lanes.moves.chosen.get("troop", "") == "dragons":
                    return tr("Now tap the Ranger, or any green place.")
                return tr("Tap the Dragons in the garrison.")
            if ui.exchange_panel.visible and is_same(ui.exchange_panel.halves[1].side, Map.CAPITAL):
                return tr("Choose the Dragons, then tap a green place.")
        return tr("Select the Ranger at the capital, press Done on the dial, and open Manage Capital to transfer the dragons.")
    if state.locations.has(Map.EXPERIENCE):
        target = Map.EXPERIENCE
        return tr("Fly the Ranger to the highlighted chest and choose Give XP.")
    if state.locations.has(Map.GOLD):
        target = Map.GOLD
        return tr("Fly the Ranger to the next chest and choose Take Gold. Gold pays for reinforcements.")
    if not ranger.heroes[0].visited_improvements.has(Map.LODGE):
        target = Map.LODGE
        return tr("Fly to the Ranger's Lodge and use Visit to improve scouting.")
    for tile: Vector2i in Map.FRAGMENT_SITES:
        if not state.has_fragment(1, tile):
            target = tile
            return tr("Fly the Ranger to the highlighted Obelisk (%d of 4 found).") % state.fragment_count(1)
    if victory_route.is_empty():
        return tr("Choose a victory route in Tutorial Options. Crown needs one hero with three relics at the Ancient Forge. Steel needs a reinforced army.")
    if victory_route == "Steel":
        target = Map.RIVAL
        if warlord.troops.get("heavy_shooters", 0) == 0 or warlord.troops.get("spearmen", 0) < 10:
            target = Map.CAPITAL
            return tr("Return the Warlord home. Use Recruit to add 4 Cavalry, 10 Spearmen, and 1 Ballista.")
        return tr("Advance along the eastern road and attack the rival capital. End the turn when you need movement.")
    if not state.buried_relic_recovered:
        target = Map.BURIAL_TILE
        if not state.factions[1].excavations.is_empty():
            return tr("Press End Turn to recover the buried Crown Relic.")
        if army.get("tile") == target:
            return tr("Press Excavate with full movement. If you moved this turn, end the turn first.")
        return tr("Fly the Ranger to the revealed burial tile.")
    for tile: Vector2i in [Map.SWORD_SITE, Map.RING_SITE]:
        if state.locations.has(tile):
            target = tile
            return tr("Send the Warlord to defeat the highlighted relic guards, then use Collect.")
    target = Map.BURIAL_TILE
    if warlord != ranger:
        if ranger.tile != target:
            return tr("Move the Ranger back onto the Ancient Forge.")
        if warlord.tile != target:
            if state.movement_left(1) == 0 and army == warlord:
                return tr("End Turn to restore movement before joining the Ranger.")
            return tr("Select the Warlord and move onto the Ranger's square at the Ancient Forge.")
        return tr("Press Merge to join the Warlord and the Ranger.")
    if army.get("tile") != target:
        return tr("Select the combined army and bring it to the Ancient Forge.")
    if ui.troop_panel.visible:
        if ui.troop_panel.forge_button.visible:
            return tr("Press Forge the Lost Crown, then confirm to win.")
        return tr("Bring all three Crown Relics together on one hero: hold each relic and drag it onto that hero's portrait.")
    return tr("Tap the hero's name above the map to open the hero screen.")

func _army_with_class(state, hero_class: String) -> Dictionary:
    for army: Dictionary in state.factions[1].armies.values():
        if army.heroes.any(func(hero: Dictionary) -> bool: return hero.class == hero_class):
            return army
    return {}
