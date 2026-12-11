extends RefCounted

const Map = preload("res://scripts/core/tutorial_scenario.gd")

enum Lesson { SELECT, WEST, EAST, MANAGE, CLOSE, SCOUT, FRAGMENTS, GUARDS,
    EXPERIENCE, GOLD, BUILD, DIG, RECOVER, COMPLETE }

var lesson := Lesson.SELECT
var wrong_reward := false

func advance(current: Lesson) -> void:
    if lesson == current:
        lesson += 1

func target(state) -> Vector2i:
    match lesson:
        Lesson.SELECT, Lesson.BUILD:
            return Map.CAPITAL
        Lesson.SCOUT:
            return Map.SCOUT
        Lesson.FRAGMENTS:
            for tile: Vector2i in Map.FRAGMENTS:
                if not state.has_fragment(1, tile):
                    return tile
        Lesson.GUARDS:
            return Map.GUARDS
        Lesson.EXPERIENCE:
            return Map.EXPERIENCE
        Lesson.GOLD:
            return Map.GOLD
        Lesson.DIG:
            return state.revealed_burial_tile(1)
    return Vector2i(-1, -1)

func instruction(ui) -> String:
    if wrong_reward:
        return tr("That chest held a different lesson reward. Open Tutorial Options to restart.")
    var army: Dictionary = ui.state.selected_army(1)
    if ui.state.active_hero_count(1) < 2:
        return tr("An army was lost. Open Tutorial Options to restart.")
    if lesson in [Lesson.WEST, Lesson.EAST] and not ui.board.selected:
        return tr("Tap your Warlord to show the movement dial.")
    match lesson:
        Lesson.SELECT:
            return tr("Tap the highlighted Warlord to select your army.")
        Lesson.WEST:
            return tr("Press W on the movement dial to move left.")
        Lesson.EAST:
            return tr("Press E on the movement dial to move right.")
        Lesson.MANAGE:
            if ui.board.selected:
                return tr("Press Done on the movement dial to show the capital controls.")
            return tr("Open Manage Capital to see your hero, troops, and garrison.")
        Lesson.CLOSE:
            return tr("Press Done to close Manage Capital and return to the map.")
        Lesson.SCOUT:
            return tr("Select the highlighted cavalry army. Cavalry can travel farther each day.")
        Lesson.FRAGMENTS:
            return tr("Select your cavalry army and visit the highlighted Map Fragment Site (%d of 4 found).") % ui.state.fragment_count(1)
        Lesson.GUARDS:
            if ui.battle_report.visible:
                return tr("Review the battle, then press Done to return to the map.")
            if ui.attack_tile == Map.GUARDS:
                return tr("Press Attack Neutral Army to fight the guards.")
            return tr("Select the cavalry army and tap the highlighted guards.")
        Lesson.EXPERIENCE, Lesson.GOLD:
            if ui.reward_panel.visible:
                if lesson == Lesson.EXPERIENCE:
                    return tr("Choose Give XP to train your hero.")
                return tr("Choose Take Gold to pay for a new building.")
            if army.get("tile") == target(ui.state):
                return tr("Press Open Treasure Chest to choose a reward.")
            return tr("Select the cavalry army and move to the highlighted chest.")
        Lesson.BUILD:
            if ui.construction_panel.visible:
                return tr("Choose Archery Range and press Start Construction.")
            if ui.troop_panel.visible:
                return tr("Press Build to open the construction list.")
            return tr("Select the highlighted capital army, press Done on the dial, then open Manage Capital.")
        Lesson.DIG:
            if ui.construction_panel.visible or ui.troop_panel.visible:
                return tr("Press Done to return to the map.")
            if ui.excavation_panel.visible:
                return tr("Press Start Excavation to dig for the Crown Relic.")
            if army.get("tile") != target(ui.state):
                return tr("Select an army and move it onto the highlighted burial tile.")
            if not ui.state.can_excavate(1):
                return tr("Press End Turn to refill movement. Excavation needs a full allowance.")
            return tr("Select the army on the burial tile and press Excavate.")
        Lesson.RECOVER:
            return tr("Press End Turn to recover the Crown Relic on your next day.")
    return ""
