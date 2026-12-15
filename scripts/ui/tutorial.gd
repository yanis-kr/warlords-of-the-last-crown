extends RefCounted

const Map = preload("res://scripts/core/tutorial_scenario.gd")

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
            return tr("Spearmen fell before archers, then cavalry. Human Cavalry and Wolf Riders share losses proportionally. Press Done when the battle ends.")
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
            return tr("Advance to the cleared tile beside the Wolf Riders.")
        target = Map.RIDERS
        if ui.attack_tile == target:
            return tr("Review the offer and confirm joining. Wolf Riders and Cavalry both move at 16 MP.")
        return tr("Select the Warlord and tap the Wolf Riders to see their offer.")
    if state.locations.has(Map.INFANTRY):
        target = Map.INFANTRY
        if ui.attack_tile == target:
            return tr("Review the offer and confirm joining. The infantry protects your riders but lowers the army's speed.")
        return tr("Tap the highlighted Orc warband to enlist its spearmen and archers.")
    if state.hamlets[Map.HAMLET].owner != 1:
        target = Map.HAMLET
        return tr("Select Roadwatch and review the attack. Its garrison includes a Ballista.")
    var ranger := _army_with_class(state, "Ranger")
    if ranger.is_empty():
        if not home.get("pending_recruits", []).is_empty():
            return tr("Press End Turn. The Ranger and your income arrive when your next turn begins.")
        target = Map.CAPITAL
        if ui.tavern_panel.visible:
            return tr("Choose the Ranger candidate and place the hiring order.")
        if ui.troop_panel.visible:
            return tr("Open the Tavern to hire a Ranger.")
        return tr("Open Kingdom and choose the home capital's Tavern. Keep the Warlord out of the capital so the Ranger forms a new army.")
    if not ranger.troops.has("dragons") and state.fragment_count(1) < Map.FRAGMENT_COUNT:
        target = ranger.tile
        if ui.troop_panel.visible:
            return tr("Choose Dragons, set the quantity to 2, then press To Army and Done.")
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
        if absi(warlord.tile.x - target.x) + absi(warlord.tile.y - target.y) != 1:
            return tr("Move the Warlord next to the Ranger at the Ancient Forge.")
        if ui.formation == ui.Formation.MERGE:
            return tr("Tap the Ranger at the highlighted Ancient Forge to merge the armies.")
        if ui.troop_panel.visible:
            return tr("Press Merge, then tap the Ranger at the Ancient Forge.")
        if state.movement_left(1) == 0 and army == warlord:
            return tr("End Turn to restore movement before merging with the Ranger.")
        return tr("Select the Warlord and open Manage Army to merge with the Ranger.")
    if army.get("tile") != target:
        return tr("Select the combined army and bring it to the Ancient Forge.")
    if ui.artifact_panel.visible:
        if ui.artifact_panel.forge_button.visible:
            return tr("Press Forge the Lost Crown, then confirm to win.")
        return tr("In Artifacts, transfer the Crown Relics to one hero. Then select any Crown Relic on that hero.")
    if ui.troop_panel.visible:
        return tr("Open Artifacts to bring all three Crown Relics together on one hero.")
    return tr("Open Manage Army at the Ancient Forge, then open Artifacts.")

func _army_with_class(state, hero_class: String) -> Dictionary:
    for army: Dictionary in state.factions[1].armies.values():
        if army.heroes.any(func(hero: Dictionary) -> bool: return hero.class == hero_class):
            return army
    return {}
