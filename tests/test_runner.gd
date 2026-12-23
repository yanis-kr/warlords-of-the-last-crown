extends SceneTree

const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const Tap = preload("res://tests/tap.gd")

const GameState = preload("res://scripts/core/game_state.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const CampaignAcceptance = preload("res://tests/campaign_acceptance.gd")
const BalanceAcceptance = preload("res://tests/balance_acceptance.gd")
const SmallCampaignAcceptance = preload("res://tests/small_campaign_acceptance.gd")
const StandardCampaignAcceptance = preload("res://tests/standard_campaign_acceptance.gd")
const LargeCampaignAcceptance = preload("res://tests/large_campaign_acceptance.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const AiDifficultyAcceptance = preload("res://tests/ai_difficulty_acceptance.gd")
const Scenario = GameState.Scenario
const Movement = preload("res://scripts/core/movement.gd")
const MovementRing = preload("res://scripts/ui/movement_ring.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Terrain = Movement.Terrain
const TileAccess = Movement.TileAccess
const Visibility = GameState.Visibility
var failures := 0

func check(condition: bool, message: String) -> void:
    if condition:
        print("PASS: ", message)
    else:
        failures += 1
        printerr("FAIL: ", message)

func _initialize() -> void:
    call_deferred("_run_tests")

func _run_tests() -> void:
    preload("res://tests/artifact_marker_acceptance.gd").run(check)
    preload("res://tests/chest_marker_acceptance.gd").run(check)
    preload("res://tests/v012_milestone_a_acceptance.gd").run(check)
    await preload("res://tests/v012_report_layout_acceptance.gd").run(check, self)
    await preload("res://tests/v014_report_acceptance.gd").run(check, self)
    await preload("res://tests/v014_hero_acceptance.gd").run(check, self)
    await preload("res://tests/hero_items_acceptance.gd").run(check, self)
    await preload("res://tests/v014_motion_acceptance.gd").run(check, self)
    await preload("res://tests/v015_platform_acceptance.gd").run(check, self)
    await preload("res://tests/v015_maps_acceptance.gd").run(check, self)
    preload("res://tests/v012_artifact_combat_acceptance.gd").run(check)
    preload("res://tests/v012_visit_audit_acceptance.gd").run(check)
    preload("res://tests/v012_milestone_b_acceptance.gd").run(check)
    await preload("res://tests/v012_milestone_c_acceptance.gd").run(check, self)
    await preload("res://tests/battle_round_acceptance.gd").run(check, self)
    await preload("res://tests/gains_acceptance.gd").run(check, self)
    await preload("res://tests/sounds_acceptance.gd").run(check, self)
    preload("res://tests/obelisk_marker_acceptance.gd").run(check)
    preload("res://tests/recruit_all_acceptance.gd").run(check)
    preload("res://tests/management_query_acceptance.gd").run(check)
    preload("res://tests/movement_ring_acceptance.gd").run(check)
    preload("res://tests/meeting_acceptance.gd").run(check)
    preload("res://tests/exchange_limits_acceptance.gd").run(check)
    preload("res://tests/army_merge_split_acceptance.gd").run(check)
    preload("res://tests/shared_square_acceptance.gd").run(check)
    preload("res://tests/campaign_choices_acceptance.gd").run(check)
    preload("res://tests/movement_plan_acceptance.gd").run(check)
    preload("res://tests/guardian_acceptance.gd").run(check)
    preload("res://tests/forge_frontier_acceptance.gd").run(check)
    preload("res://tests/action_queue_acceptance.gd").run(check)
    preload("res://tests/footprint_acceptance.gd").run(check)
    preload("res://tests/prediction_acceptance.gd").run(check)
    preload("res://tests/battle_forecast_acceptance.gd").run(check)
    preload("res://tests/battle_events_acceptance.gd").run(check)
    preload("res://tests/new_day_report_acceptance.gd").run(check)
    preload("res://tests/report_history_ui_acceptance.gd").run(check)
    preload("res://tests/report_history_ui_acceptance.gd").run_playback_preference(check)
    preload("res://tests/report_history_acceptance.gd").run(check)
    preload("res://tests/targeted_attack_acceptance.gd").run(check)
    preload("res://tests/neutral_offer_acceptance.gd").run(check)
    preload("res://tests/tutorial_acceptance.gd").run(check)
    preload("res://tests/guided_acceptance.gd").run(check)
    _test_turn_order(1)
    _test_turn_order(2)
    _test_turn_order_after_elimination(4)
    _test_turn_order_after_elimination(6)
    _test_faction_setup()
    _test_ground_routing()
    _test_movement_turns(1)
    _test_movement_turns(2)
    _test_visibility_and_routes()
    _test_flying()
    _test_interactive_stops()
    _test_forge_route_stop()
    _test_scouted_landmark_memory()
    _test_monster_marker_knowledge()
    _test_treasure_chests()
    _test_map_fragments()
    _test_excavation(1)
    _test_excavation(2)
    _test_shared_excavation()
    _test_interrupted_excavation()
    _test_xs_names()
    _test_artifact_recovery()
    _test_post_battle_position()
    _test_quantity_picker()
    _test_artifact_equipment()
    _test_artifact_sites()
    _test_artifact_bonuses()
    _test_additional_crown_relics()
    _test_improvement_sites()
    _test_neutral_encounters()
    _test_neutral_recruitment(1)
    _test_neutral_recruitment(2)
    _test_small_camp_recruitment()
    _test_troop_origins()
    _test_neutral_offers()
    _test_capital_transfers()
    _test_disbanding()
    _test_multiple_armies()
    _test_garrison_relay()
    _test_adjacent_army_transfer()
    _test_combat_resolver()
    _test_field_battle()
    _test_multi_faction_battles()
    _test_battle_rewards()
    _test_hero_achievements()
    _test_level_ups()
    _test_class_milestones()
    _test_grand_guardian()
    _test_resurrection()
    _test_repeat_resurrection_rewards()
    _test_campaign_victories()
    _test_campaign_draw()
    _test_saved_turns()
    _test_military_completion_days()
    _test_saved_combat()
    _test_computer_opponent()
    _test_computer_crown_assembly()
    _test_saved_controllers()
    _test_save_errors()
    CampaignAcceptance.run(check)
    SmallCampaignAcceptance.run(check)
    StandardCampaignAcceptance.run(check)
    LargeCampaignAcceptance.run(check)
    AiDifficultyAcceptance.run(check)
    preload("res://tests/v013_ai_audit.gd").run(check)
    preload("res://tests/v013_art_manifest_acceptance.gd").run(check)
    BalanceAcceptance.run(check)
    _test_first_capture_experience()
    _test_capital_capture()
    _test_hamlet_capture()
    _test_recruitment_and_production()
    _test_construction()
    _test_daily_income_and_occupation()
    _test_tavern_recruitment()
    _test_tavern_fallen_roster()
    await _test_main_scene()
    await _test_map_settlement_focus()
    await _test_command_panel_layout()
    await _test_command_panel_drag()
    await _test_adventure_carousel()
    await _test_adventure_ribbons()
    await _test_portrait_hud_geometry()
    await preload("res://tests/v013_hud_acceptance.gd").run(check, self)
    await preload("res://tests/v013_city_acceptance.gd").run(check, self)
    await preload("res://tests/hero_rewards_acceptance.gd").run(check, self)
    await _test_touch_target_audit()
    await _test_first_tap_acts_immediately()
    await _test_tap_and_dial_move_identically()
    _test_settlement_roads_connected()
    await _test_movement_preview_markers()
    await _test_artifact_pickup_prompt()
    await preload("res://tests/attack_confirmation_acceptance.gd").run(self, check)
    await preload("res://tests/attack_target_acceptance.gd").run(self, check)
    await preload("res://tests/combat_preview_acceptance.gd").run(self, check)
    await _test_portrait_route_confirmation()
    _test_hero_marker_privacy()
    await _test_castle_wall_route()
    await _test_map_camera()
    _test_terrain_edge_knowledge()
    _test_castle_art_knowledge()
    _test_settlement_stage_art()
    _test_improvement_spent_marker()
    _test_improvement_site_art()
    await _test_artifact_slot_tap()
    await _test_fountain_scene()
    await _test_tutorial_menu()
    await _test_default_campaign_menu()
    await _test_guided_tutorial_ui()
    await _test_legend_screen()
    await _test_startup_main_menu()
    await _test_tutorial_forge_scene()
    await _test_formation_scene()
    await _test_merge_never_locks_movement()
    await _test_adjacent_army_transfer_scene()
    await _test_settlement_slot_transfer_scene()
    await _test_settlement_visiting_hero_tabs_scene()
    await _test_settlement_reserve_slots_scene()
    await _test_field_battle_scene()
    await _test_capital_capture_scene()
    await _test_recruitment_scene()
    await _test_responsive_troop_layout()
    await _test_responsive_recruitment_layout()
    await _test_recruitment_capacity_warnings()
    await _test_local_settlement_details()
    await _test_settlement_tavern_notice()
    await _test_settlement_management_engine_scene()
    await _test_construction_scene()
    await _test_kingdom_overview()
    await _test_responsive_kingdom_layout()
    await _test_kingdom_recruitment_filters()
    await _test_kingdom_world_actions()
    await _test_tavern_scene()
    await _test_capital_selection_after_tavern()
    await _test_capital_selection_after_immediate_tavern_at_empty_gate()
    await _test_unoccupied_capital_selection()
    await _test_treasure_scene()
    await _test_fragment_scene()
    await _test_excavation_scene()
    await _test_xs_context()
    await _test_artifact_equipment_scene()
    await _test_artifact_collection_scene()
    await _test_level_up_scene()
    await _test_resurrection_scene()
    await _test_crown_progress_dialog()
    await _test_xs_crown_battle()
    await _test_campaign_victory_scene()
    await _test_campaign_victory_narratives()
    await _test_single_player_defeat_screen()
    await _test_campaign_ends_as_the_turn_changes()
    await _test_forge_scene()
    await _test_campaign_draw_scene()
    await _test_save_resume_scene()
    await _test_small_start_scene()
    await _test_computer_starts_scene()
    await _test_standard_start_scene()
    await _test_campaign_introduction()
    await _test_large_start_scene()
    await _test_computer_handoff_scene()
    await _test_consecutive_computer_turns()
    await _test_improvement_scene()
    await _test_neutral_battle_scene()
    await _test_protected_reward_confirmation_scene()
    await _test_persistent_attack_controls()
    await _test_selection_after_defeat()
    await _test_selected_hero_camera()
    await _test_queue_navigation_scene()
    await _test_queue_completion_scene()
    await _test_queue_end_turn_scene()
    await _test_daily_report_and_scoped_confirmation()
    await _test_report_history_navigation()
    await _test_end_turn_warning_layout()
    await _test_long_end_turn_warning()
    await _test_queue_merge_decisions()
    await _test_neutral_recruitment_scene()
    await _test_neutral_offer_scene()
    await _test_distant_neutral_offer_scene()
    await _test_neutral_offer_layout()
    await _test_tutorial_neutral_offer_scene()
    await _test_army_split_panel_multi_hero()
    await _test_army_split_preview_fixture()
    await _test_army_meeting_preview_fixture()
    # Drain queued carousel/control frees and their renderer resources before
    # SceneTree shutdown so the checked Godot runner can detect real leaks.
    await process_frame
    await process_frame
    quit(1 if failures else 0)

func _test_army_split_panel_multi_hero() -> void:
    var SplitPanel = preload("res://scripts/ui/army_split_panel.gd")
    var panel = SplitPanel.new()
    root.add_child(panel)
    await process_frame
    panel.open({"heroes": [
        {"id": 1, "class": "Warlord"},
        {"id": 2, "class": "Warden"},
        {"id": 3, "class": "Ranger"},
    ], "troops": {"spearmen": 8}})
    check(panel.departing_hero_ids() == [3] and not panel.split_button.disabled
        and panel.hero_buttons[3].text == "Ranger leaves" and panel.hero_buttons[1].text == "Warlord stays",
        "the split screen starts with one hero leaving and says who stays")
    for id in [1, 2]:
        panel.hero_buttons[id].button_pressed = true
        panel.hero_buttons[id].pressed.emit()
    check(panel.split_button.disabled, "Split is unavailable while nobody stays")
    panel.hero_buttons[1].button_pressed = false
    panel.hero_buttons[1].pressed.emit()
    check(not panel.split_button.disabled, "Split is available again once a hero stays")
    panel.quantities.spearmen.value = 4
    var plotted: Array = []
    panel.split_requested.connect(func(hero_ids: Array, troops: Dictionary) -> void:
        plotted.assign([hero_ids, troops]))
    panel._request_split()
    check(plotted.size() == 2 and plotted[0] == [2, 3] and plotted[1] == {"spearmen": 4},
        "Army Management can explicitly split two selected heroes with their troop allocation")
    panel.queue_free()
    await process_frame

func _test_army_split_preview_fixture() -> void:
    var Preview = preload("res://scripts/ui/army_split_preview.gd")
    var panel = Preview.new()
    root.add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await process_frame
    var fixture := {
        "source": {"id": 101, "label": "Army 7", "heroes": [
            {"id": 12, "label": "Warlord", "can_depart": true},
            {"id": 23, "label": "Ranger", "can_depart": true},
            {"id": 34, "label": "Sage", "can_depart": false},
        ], "troops": [
            {"type": "spearmen", "label": "Spearmen", "origins": {"Human": 6, "Neutral": 2}},
        ]},
        "destinations": [{"id": 88, "label": "East gate"}],
        "selected_destination_id": 88,
        "departing_hero_ids": [23],
        "active_side": "left",
        "pending": false,
        "preview": {"valid": true, "reasons": [], "allocations": {"spearmen": {"Human": 2, "Neutral": 1}},
            "sides": {"left": {"label": "Staying · Army 7", "heroes": "Warlord + Sage", "used_capacity": "4 / 10"},
                "right": {"label": "Departing", "heroes": "Ranger", "used_capacity": "3 / 8"}}},
    }
    panel.open_preview(fixture)
    check(panel.source_label.text.contains("Army 7") and panel._selected_destination() == 88,
        "split preview shows the explicit source and selected destination")
    check(panel.other_summary.text.contains("Departing") and panel.side_summary.text.contains("Staying"),
        "split preview keeps both side summaries visible")
    check(panel.allocation_inputs["spearmen|Human"].value == 4
        and panel.allocation_inputs["spearmen|Neutral"].value == 1,
        "left-side split preview renders engine allocations as retained origin quantities")
    check(panel.confirm_button.disabled == false and not panel.hero_inputs[34].button_pressed
        and panel.hero_inputs[34].disabled, "split preview enables only the supplied legal hero choices")
    var preview_request: Array = []
    panel.preview_requested.connect(func(source_id: int, heroes: Array, allocations: Dictionary, destination_id: int) -> void:
        preview_request.assign([source_id, heroes, allocations, destination_id])
    )
    panel._show_right()
    check(panel.allocation_inputs["spearmen|Human"].value == 2,
        "switching to the departing side shows its engine supplied origin quantity")
    panel._show_left()
    panel.allocation_inputs["spearmen|Human"].value = 3
    check(panel.confirm_button.disabled and preview_request.size() == 4
        and preview_request[0] == 101 and preview_request[1] == [23]
        and preview_request[2].spearmen.Human == 3 and preview_request[3] == 88,
        "split edits request a fresh explicit-id preview and disable stale confirmation")
    fixture.pending = false
    fixture.preview.allocations.spearmen.Human = 3
    panel.update_preview(fixture)
    var confirmed: Array = []
    panel.split_requested.connect(func(source_id: int, heroes: Array, allocations: Dictionary, destination_id: int) -> void:
        confirmed.assign([source_id, heroes, allocations, destination_id])
    )
    panel.confirm_button.emit_signal("pressed")
    check(confirmed.size() == 4 and confirmed[0] == 101 and confirmed[1] == [23]
        and confirmed[2].spearmen.Human == 3 and confirmed[2].spearmen.Neutral == 1
        and confirmed[3] == 88, "valid split confirmation emits the authoritative preview inputs only")
    var balance_request: Array = []
    panel.auto_balance_requested.connect(func(source_id: int, heroes: Array, destination_id: int) -> void:
        balance_request.assign([source_id, heroes, destination_id])
    )
    panel._auto_balance()
    check(balance_request == [101, [23], 88], "Auto-balance delegates the split suggestion to the engine")
    check(fixture.preview.allocations.spearmen.Human == 3,
        "split preview interactions do not mutate the supplied fixture")
    var prior_size := root.size
    for viewport_size: Vector2i in [Vector2i(320, 568), Vector2i(844, 390), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1280, 720)]:
        root.size = viewport_size
        await process_frame
        await process_frame
        var view := panel.get_viewport_rect()
        var fits := view.encloses(panel.get_global_rect())
        for action: Control in [panel.left_button, panel.right_button, panel.destination_option, panel.confirm_button]:
            fits = fits and view.encloses(action.get_global_rect()) and action.size.y >= 44
        check(fits, "split preview keeps navigation and confirmation visible at %s" % viewport_size)
    panel.queue_free()
    await process_frame
    root.size = prior_size

func _test_army_meeting_preview_fixture() -> void:
    var Preview = preload("res://scripts/ui/army_meeting_preview.gd")
    var panel = Preview.new()
    root.add_child(panel)
    panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await process_frame
    var fixture := {
        "actor": {"id": 41, "label": "Army 4", "strength": "28", "movement": "1/4 MP", "capacity": "18 / 30"},
        "target": {"id": 82, "label": "Eastford Garrison", "strength": "16", "movement": "—", "capacity": "12 / 24"},
        "active_side": "actor",
        "meeting": {"can_meet": true, "approach_available": false, "summary": "Adjacent · no movement spent", "reasons": []},
        "exchange": {"valid": true, "pending": false, "transfers": [
            {"type": "spearmen", "label": "Spearmen", "origin": "Human", "from_side": "actor", "to_side": "target", "maximum": 6, "quantity": 3},
            {"type": "spearmen", "label": "Spearmen", "origin": "Neutral", "from_side": "target", "to_side": "actor", "maximum": 2, "quantity": 1},
        ]},
        "artifacts": {"transfers": [
            {"id": "iron_helm", "label": "Iron Helm", "from_side": "actor", "to_side": "target", "from_hero_id": 14, "from_place": "backpack", "to_hero_id": 24, "to_place": "backpack", "allowed": true},
            {"id": "helm_of_sovereignty", "label": "Helm of Sovereignty", "from_side": "target", "to_side": "actor", "from_hero_id": 24, "from_place": "helmet", "to_hero_id": 14, "to_place": "backpack", "allowed": false, "reason": "This hero needs the Helm to lead the current army."},
        ]},
    }
    panel.open_preview(fixture)
    check(panel.active_summary.text.contains("Army 4") and panel.other_summary.text.contains("Eastford")
        and panel.meeting_button.text == "Meet" and not panel.meeting_button.disabled,
        "meeting preview keeps both identities and uses fixture meeting eligibility")
    var meetings: Array = []
    panel.meeting_requested.connect(func(actor_id: int, target_id: int) -> void: meetings.assign([actor_id, target_id]))
    panel.meeting_button.pressed.emit()
    check(meetings == [41, 82], "adjacent Meet request carries explicit participant identities")
    var requested_quantities: Array = []
    var confirmed: Array = []
    panel.exchange_preview_requested.connect(func(_actor: int, _target: int, quantities: Array) -> void: requested_quantities.assign(quantities))
    panel.troop_exchange_requested.connect(func(actor_id: int, target_id: int, quantities: Array) -> void: confirmed.assign([actor_id, target_id, quantities]))
    panel.quantity_inputs[0].value = 5
    check(requested_quantities.size() == 1 and requested_quantities[0].quantity == 5
        and requested_quantities[0].origin == "Human" and panel.confirm_exchange.disabled
        and panel.fixture.exchange.pending,
        "troop exchange editing requests a new origin-aware preview and disables stale confirmation")
    var refreshed_fixture: Dictionary = fixture.duplicate(true)
    refreshed_fixture.exchange.transfers[0].quantity = 5
    panel.update_preview(refreshed_fixture)
    check(not panel.confirm_exchange.disabled,
        "a fresh valid troop exchange preview re-enables confirmation")
    panel.confirm_exchange.pressed.emit()
    check(confirmed.size() == 3 and confirmed[0] == 41 and confirmed[1] == 82
        and confirmed[2][0].quantity == 5, "troop exchange confirmation carries the explicit preview quantities")
    panel._select_side("target")
    check(panel.quantity_inputs.size() == 1 and panel.quantity_inputs[0].max_value == 2
        and panel._quantities()[0].from_side == "target" and panel._quantities()[0].to_side == "actor",
        "switching sides exposes target-origin troops for a separately directed atomic exchange")
    var artifact_request: Array = []
    panel.artifact_exchange_requested.connect(func(actor_id: int, target_id: int, artifact_id: String,
            from_hero_id: int, from_place: String, to_hero_id: int, to_place: String) -> void:
        artifact_request.assign([actor_id, target_id, artifact_id, from_hero_id, from_place, to_hero_id, to_place]))
    for button: Button in panel.artifact_rows.find_children("*", "Button", true, false):
        if button.text == "Transfer": button.pressed.emit()
    var helm_reason_visible := false
    for message: Label in panel.artifact_rows.find_children("*", "Label", true, false):
        helm_reason_visible = helm_reason_visible or message.text.contains("needs the Helm")
    check(artifact_request == [41, 82, "iron_helm", 14, "backpack", 24, "backpack"]
        and helm_reason_visible
        and panel.artifact_rows.find_children("*", "Button", true, false).back().disabled,
        "artifact preview separates valid exchange from the exact leadership error")
    var approach_fixture: Dictionary = fixture.duplicate(true)
    approach_fixture.meeting = {"can_meet": false, "approach_available": true, "destination": Vector2i(8, 6),
        "approaches": [{"tile": Vector2i(8, 6), "cost": 6}, {"tile": Vector2i(8, 7), "cost": 10}],
        "summary": "Route to the known gate", "reasons": []}
    panel.update_preview(approach_fixture)
    var approaches: Array = []
    panel.approach_requested.connect(func(actor_id: int, target_id: int, destination: Vector2i) -> void: approaches.assign([actor_id, target_id, destination]))
    panel.meeting_button.pressed.emit()
    check(panel.meeting_button.text == "Approach" and approaches == [41, 82, Vector2i(8, 6)]
        and panel.approach_picker.visible and panel.approach_picker.get_item_text(0).contains("1.5 MP"),
        "distant meeting shows costs in movement points and routes through the selected known destination")
    check(fixture.active_side == "actor" and fixture.meeting.can_meet
        and fixture.exchange.transfers[0].quantity == 3, "meeting preview requests leave their deterministic fixture unchanged")
    var prior_size := root.size
    for viewport_size: Vector2i in [Vector2i(320, 568), Vector2i(844, 390), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1280, 720)]:
        root.size = viewport_size
        await process_frame
        await process_frame
        var view := panel.get_viewport_rect()
        var footer_cancel: Button = panel.shell.actions.get_child(0)
        var fits := view.encloses(panel.get_global_rect()) and view.encloses(footer_cancel.get_global_rect())
        for button: Button in [panel.meeting_button, panel.confirm_exchange, footer_cancel]:
            fits = fits and button.custom_minimum_size.y >= 44
        check(fits, "meeting and exchange controls stay in bounds with touch targets at %s" % viewport_size)
    panel.queue_free()
    await process_frame
    root.size = prior_size

func _check_opening(game) -> void:
    check(game.map_size == Vector2i(24, 24), "Extra Small is 24 × 24")
    check(game.terrain.size() == 24 * 24, "terrain covers the Extra Small board")
    check(game.factions.size() == 2 and game.factions.has(1) and game.factions.has(2),
        "scenario starts with exactly two player factions")
    var human: Dictionary = game.factions[1]
    var orc: Dictionary = game.factions[2]
    check(human.civilization == "Human" and orc.civilization == "Human",
        "scenario has two Human capitals")
    check(human.capital.tile != orc.capital.tile, "capital positions are distinct")
    for faction: Dictionary in [human, orc]:
        var capital: Dictionary = faction.capital
        var hero: Dictionary = faction.armies.values()[0]
        var bounds := Rect2i(Vector2i.ZERO, game.map_size)
        check(bounds.has_point(capital.tile) and hero.tile == capital.tile,
            "%s hero starts at its capital on the map" % faction.civilization)
        check(hero.heroes[0].class == "Warlord" and hero.heroes[0].level == 1,
            "%s starts with a level-1 Warlord" % faction.civilization)
        check(hero.troops == {"spearmen": 8, "archers": 8} and faction.gold == 400,
            "%s opening army and gold" % faction.civilization)
        check(capital.buildings == ["Tavern", "Barracks"] and capital.garrison == {"spearmen": 10},
            "%s opening capital and garrison" % faction.civilization)
        check(capital.production.spearmen == {"reserve": 12, "days_remaining": 5},
            "%s opening Barracks reserve and countdown" % faction.civilization)

func _test_turn_order(first: int) -> void:
    var game = GameState.new(first)
    var other := 3 - first
    check(game.player == first and game.day == 1, "starts on Day 1 with Player %d" % first)
    _check_opening(game)
    var opening: Dictionary = game.factions.duplicate(true)
    check(not game.end_turn(other), "inactive player cannot end the first turn")
    check(game.player == first and game.day == 1, "rejected command leaves turn intact")
    check(game.end_turn(first), "starting player can end the turn")
    check(game.player == other and game.day == 1, "other player takes a turn on Day 1")
    check(game.factions == opening, "Day 1 handoff grants no additional income or production")
    check(not game.end_turn(first), "previous player cannot end the next turn")
    check(game.end_turn(other), "other player can end the turn")
    check(game.player == first and game.day == 2, "Day 2 starts after both players act")
    for i in range(6):
        game.end_turn(game.player)
    check(game.player == first and game.day == 5, "turn order repeats over multiple days")
    game.factions[first].capital.production.spearmen.reserve = 0
    check(game.factions[other].capital.production.spearmen.reserve == 12,
        "players do not share mutable reserve data")
    game.reset(first)
    check(game.player == first and game.day == 1 and game.factions == opening,
        "reset recreates the opening state and chosen starter")

func _test_turn_order_after_elimination(seat_count: int) -> void:
    var game := GameState.new(2)
    # Add in reverse order so insertion order differs from seat order.
    for seat in range(seat_count, 2, -1):
        game.factions[seat] = Scenario.create_faction("Human", Vector2i(seat, 10), seat)
        game.factions[seat].excavations = {}
        game.factions[seat].tavern = {"generation": 0, "last_recruit_day": 0, "previously_recruited": false}
        game._explored[seat] = {}
        game._refresh_candidates(seat)
    var neutral_stock: Dictionary = game.locations[Vector2i(17, 6)].production.giant_eagles
    var neutral_days: int = neutral_stock.days_remaining
    var visited := [game.player]
    for turn in range(1, seat_count):
        if game.end_turn(game.player):
            visited.append(game.player)
    var expected := range(2, seat_count + 1)
    expected.append(1)
    check(visited == expected and game.day == 1 and neutral_stock.days_remaining == neutral_days,
        "%d seats each act on Day 1 in starter-relative order" % seat_count)

    for seat in [2, 3]:
        game.factions[seat].capital.owner = 1
        game.factions[seat].armies.clear()
    var surviving: Dictionary = game.factions[4]
    surviving.armies[4].movement_spent = Vector2i(1, 1)
    check(game.end_turn(1) and game.player == 4 and game.day == 2
        and neutral_stock.days_remaining == neutral_days - 1,
        "%d seats advance the day once at the eliminated starter's boundary" % seat_count)
    check(surviving.gold == 600 and surviving.armies[4].movement_spent == Vector2i(0, 1)
        and surviving.capital.production.spearmen.days_remaining == 4 and game.factions[2].gold == 400,
        "%d seats process only the incoming survivor's turn" % seat_count)
    visited = [game.player]
    for turn in range(4, seat_count + 1):
        if game.end_turn(game.player):
            visited.append(game.player)
    expected = range(4, seat_count + 1)
    expected.append(1)
    check(visited == expected and game.day == 2 and neutral_stock.days_remaining == neutral_days - 1,
        "%d seats keep the original boundary with eliminated seats skipped" % seat_count)
    check(game.end_turn(1) and game.player == 4 and game.day == 3
        and neutral_stock.days_remaining == neutral_days - 2,
        "%d seats advance the next day once with the starter still eliminated" % seat_count)
    for turn in expected:
        game.end_turn(game.player)
    check(game.player == 4 and game.day == 4 and surviving.tavern.generation == 2
        and surviving.tavern.candidates.size() == 2 and game.factions[2].tavern.generation == 1,
        "%d seats refresh candidates for the active faction beyond the original two seats" % seat_count)

func _test_faction_setup() -> void:
    var setup := GameState.FactionSetup
    var palette: Array = setup.COLORS.keys()
    for seat_count in [4, 6]:
        var seats: Array[Dictionary] = []
        for index in range(seat_count):
            seats.append({"color": palette[index], "civilization": "Human" if index < 2 else "Random"})
        seats[0].ai_difficulty = GameState.AiDifficulty.HARD
        seats[2].ai_difficulty = GameState.AiDifficulty.EASY
        seats[3].ai_difficulty = GameState.AiDifficulty.NORMAL
        var resolved := setup.resolve(seats, seat_count, 2, 42)
        check(resolved.size() == seat_count and resolved == setup.resolve(seats, seat_count, 2, 42)
            and resolved[0].civilization == "Human" and resolved[1].civilization == "Human"
            and resolved[2].civilization in setup.CIVILIZATIONS and seats[2].civilization == "Random"
            and resolved[0].ai_difficulty == GameState.AiDifficulty.HARD and not resolved[1].has("ai_difficulty"),
            "%d seats replay random civilizations without merging same-civilization factions" % seat_count)
        var all_computers := seats.map(func(seat: Dictionary) -> Dictionary:
            return seat.merged({"ai_difficulty": GameState.AiDifficulty.NORMAL}, true))
        check(setup.resolve(seats, seat_count, 1, 42) == resolved
            and setup.resolve(all_computers, seat_count, 2, 42).is_empty()
            and setup.resolve(seats, seat_count + 1, 2, 42).is_empty(),
            "%d seats let a computer start, but need one human and the right seat count" % seat_count)
        seats[0].color = seats[1].color
        check(setup.resolve(seats, seat_count, 2, 42).is_empty(),
            "%d seats reject duplicate faction colors" % seat_count)
        seats[0].color = "Blue"
        seats[0].civilization = "Orc"
        check(setup.resolve(seats, seat_count, 2, 42).is_empty(), "legacy factions cannot start new games")
        seats[0].civilization = "Unknown"
        check(setup.resolve(seats, seat_count, 2, 42).is_empty(),
            "%d seats reject invalid civilizations" % seat_count)

    var game := GameState.new()
    var seats := [
        {"color": "Orange", "civilization": "Human", "ai_difficulty": GameState.AiDifficulty.HARD},
        {"color": "Green", "civilization": "Human"},
    ]
    check(game.reset(2, GameState.SMALL, seats) and game.player == 2 and not game.is_computer_turn()
        and game.faction_label(1) == "Orange Kingdom" and game.faction_label(2) == "Green Kingdom"
        and game.faction_color(2) == setup.COLORS.Green and game.factions[2].capital.civilization == "Human"
        and game.army_origins(game.selected_army(2)).spearmen == {"Human": 8},
        "starting a configured scenario applies independent civilizations, colors, and troop origins")
    check(game.end_turn(2) and game.is_computer_turn(), "configured opening proceeds to the assigned AI")
    var original := game.snapshot()
    var restored := GameState.new()
    check(restored.restore_snapshot(original) and restored.snapshot() == original,
        "restoration keeps resolved faction colors, civilizations, controllers and starter")
    var legacy := original.duplicate(true)
    legacy.factions[2].civilization = "Orc"
    legacy.factions[2].capital.civilization = "Orc"
    check(restored.restore_snapshot(legacy) and restored.snapshot() == legacy,
        "legacy Orc kingdoms survive restore without changing faction IDs or cohorts")
    seats[1].color = seats[0].color
    check(not game.reset(2, GameState.SMALL, seats) and game.snapshot() == original,
        "invalid setup does not replace the active campaign")
    original.factions[2].color = original.factions[1].color
    check(not restored.restore_snapshot(original), "restoration rejects duplicate resolved faction colors")

func _test_ground_routing() -> void:
    var start := Vector2i.ZERO
    var east := Vector2i(1, 0)
    var south := Vector2i(0, 1)
    var diagonal := Vector2i.ONE
    var goal := Vector2i(2, 0)
    var terrain := {
        start: Terrain.GRASSLAND, east: Terrain.FOREST, goal: Terrain.ROAD,
        south: Terrain.GRASSLAND, diagonal: Terrain.ROAD,
    }
    var cases := {
        Terrain.GRASSLAND: [4, 6], Terrain.ROAD: [2, 3],
        Terrain.FOREST: [8, 12], Terrain.HILLS: [8, 12],
        Terrain.SWAMP: [12, 18], Terrain.SNOW: [8, 12],
        Terrain.MOUNTAINS: [0, 0], Terrain.WATER: [0, 0],
    }
    for kind: int in cases:
        terrain[east] = kind
        terrain[diagonal] = kind
        check([Movement.step_cost(terrain, start, east), Movement.step_cost(terrain, start, diagonal)]
            == cases[kind], "cardinal and diagonal costs match TAD for %s" % Terrain.keys()[kind])
    terrain[east] = Terrain.MOUNTAINS
    terrain[south] = Terrain.WATER
    terrain[diagonal] = Terrain.ROAD
    check(Movement.step_cost(terrain, start, diagonal) == 0,
        "cannot cross a diagonal corner between two impassable tiles")
    terrain[south] = Terrain.GRASSLAND
    check(Movement.step_cost(terrain, start, diagonal) == 3,
        "diagonal corner with one passable neighbor is legal")
    terrain[east] = Terrain.FOREST
    check(Movement.reachable(terrain, start, 10, {}).get(goal) == 6,
        "cheapest route goes around a forest using two diagonal road steps")
    check(not Movement.reachable(terrain, start, 5, {}).has(goal), "route must fit the remaining budget")
    check(Movement.reachable(terrain, start, 10, {diagonal: TileAccess.BLOCKED}).get(goal) == 10,
        "route cannot pass through the blocked road tile")
    check(not Movement.reachable(terrain, start, 10, {goal: TileAccess.BLOCKED}).has(goal),
        "blocked tile cannot be entered")

func _test_movement_turns(first: int) -> void:
    var game = GameState.new(first)
    var hero: Dictionary = game.selected_army(first)
    var enemy: Dictionary = game.factions[3 - first]
    var original_tile: Vector2i = hero.tile
    var road := original_tile + Vector2i(1 if first == 1 else -1, 0)
    check(game.movement_left(first) == 32, "starting army has 8 MP")
    check(not game.move_hero(3 - first, road) and not game.move_hero(first, Vector2i(-1, 0))
        and hero.tile == original_tile and game.movement_left(first) == 32,
        "inactive and off-map moves leave position and movement intact")
    enemy.armies[3 - first].tile = road
    var next_road := road + (road - original_tile)
    enemy.capital.tile = next_road
    check(not game.move_hero(first, road) and not game.move_hero(first, next_road),
        "enemy hero and capital block movement")
    enemy.armies[3 - first].tile = Vector2i(10, 10)
    check(game.move_hero(first, road) and hero.tile == road and game.movement_left(first) == 30,
        "road travel moves the hero and spends half a movement point")
    game.end_turn(first)
    check(game.movement_left(first) == 30, "ending the turn preserves spent movement until the next turn")
    game.end_turn(3 - first)
    check(hero.tile == road and game.movement_left(first) == 32, "next turn restores movement at the new tile")
    game.reset(first)
    check(game.selected_army(first).tile == original_tile and game.movement_left(first) == 32,
        "game reset restores the opening hero position and movement")

func _test_visibility_and_routes() -> void:
    var game = GameState.new()
    # Keep the road budget fixture independent from the new guardian at its endpoint.
    game.locations.erase(Vector2i(14, 5))
    var hero: Dictionary = game.selected_army(1)
    var road := Vector2i.RIGHT
    check(game.tile_visibility(1, Vector2i(1, 1)) == Visibility.VISIBLE
        and game.tile_visibility(2, Vector2i(1, 1)) == Visibility.UNEXPLORED,
        "scouting radius includes diagonal tiles and knowledge is faction-specific")
    check(not game.move_direction(2, road) and not game.move_direction(1, road * 2),
        "direction movement rejects inactive players and non-adjacent offsets")
    check(game.preview_route(1, Vector2i(10, 4)).is_empty(), "unexplored routes are hidden")
    for i in range(7):
        game.move_direction(1, road)
    check(hero.tile == Vector2i(11, 4) and game.movement_left(1) == 18,
        "direction travel follows one road tile and charges its cost per command")
    check(game.tile_visibility(1, Vector2i(1, 1)) == Visibility.EXPLORED
        and game.tile_visibility(1, Vector2i(14, 4)) == Visibility.VISIBLE
        and game.tile_visibility(2, Vector2i(14, 4)) == Visibility.UNEXPLORED,
        "moving updates current visibility and retains the departing faction's exploration")
    hero.movement_spent = Vector2i(7, 8)
    var goal := Vector2i(14, 4)
    var planned := game.preview_route(1, goal)
    check(planned.get("stops") == [{"tile": Vector2i(13, 4), "day": 1}, {"tile": goal, "day": 2}],
        "route previews stop at the last affordable step and resume the next day")
    check(hero.tile == Vector2i(11, 4) and game.movement_left(1) == 4,
        "preview leaves position and allowance intact")
    check(game.follow_route(1, goal) == Vector2i(13, 4) and game.movement_left(1) == 0,
        "following a multi-day route moves only through the current-day stop")
    check(game.preview_route(1, goal).stops.front() == {"tile": Vector2i(13, 4), "day": 1},
        "an exhausted army previews waiting on its current tile")
    game.end_turn(1)
    check(game.preview_route(1, goal).is_empty(), "inactive player cannot inspect routes")
    game.end_turn(2)
    check(game.follow_route(1, goal) == goal and game.movement_left(1) == 30,
        "replotting on the next day resumes travel with the renewed allowance")
    for i in range(10):
        game.move_direction(1, -road)
    game.end_turn(1)
    game.end_turn(2)
    game.selected_army(2).tile = Vector2i(9, 4)
    check(game.tile_visibility(1, Vector2i(9, 4)) == Visibility.EXPLORED
        and game.preview_route(1, Vector2i(10, 4)).path.has(Vector2i(9, 4)),
        "preview does not expose an unseen enemy on explored terrain")
    check(game.follow_route(1, Vector2i(10, 4)) == Vector2i(8, 4) and game.movement_left(1) == 24,
        "travel stops before the unseen enemy and spends movement on completed steps only")
    check(game.tile_visibility(1, Vector2i(9, 4)) == Visibility.VISIBLE,
        "the enemy enters scouting range during travel")
    game.reset(2)
    check(game.tile_visibility(1, goal) == Visibility.UNEXPLORED,
        "reset discards exploration from the prior game")

func _test_flying() -> void:
    var game = GameState.new()
    var hero: Dictionary = game.selected_army(1)
    var start: Vector2i = hero.tile
    var water := start + Vector2i.RIGHT
    var mountain := start + Vector2i.ONE
    game.terrain[water] = Terrain.WATER
    game.terrain[start + Vector2i.DOWN] = Terrain.WATER
    game.terrain[mountain] = Terrain.MOUNTAINS
    for terrain: int in Terrain.values():
        game.terrain[water] = terrain
        check(Movement.step_cost(game.terrain, start, water, true) == 4
            and Movement.step_cost(game.terrain, start, mountain, true) == 6,
            "flying costs ignore %s terrain and ground corner restrictions" % Terrain.keys()[terrain])
    game.terrain[water] = Terrain.WATER
    hero.troops = {"giant_eagles": 1, "archers": 1}
    check(not Movement.can_fly(hero.troops) and not game.move_direction(1, Vector2i.RIGHT)
        and Movement.allowance(hero.troops) == 32,
        "mixed army uses the slowest troop and cannot fly")
    check(not Movement.can_fly({}) and Movement.allowance({}) == 48,
        "independent hero travels on the ground at 12 MP")
    hero.troops = {"giant_eagles": 1, "dragons": 1, "archers": 0}
    game.end_turn(1)
    game.end_turn(2)
    check(game.movement_left(1) == 80 and game.reachable_tiles(1).get(mountain) == 6,
        "all-flying army receives 20 MP and can reach mountains")
    check(game.preview_route(1, mountain).path == [mountain] and game.move_hero(1, mountain)
        and game.movement_left(1) == 74, "flying preview and destination commands agree")
    game.end_turn(1)
    game.end_turn(2)
    check(hero.tile == mountain and game.movement_left(1) == 80, "flyers can end a turn over mountains")
    check(game.move_direction(1, Vector2i.UP) and hero.tile == water and game.movement_left(1) == 76,
        "direction dial can fly from a mountain onto water")
    game.end_turn(1)
    game.end_turn(2)
    check(hero.tile == water and game.movement_left(1) == 80, "flyers can end a turn over water")
    game.locations[mountain] = {"name": "Eagle Nest", "guarded": true}
    check(not game.move_direction(1, Vector2i.DOWN) and game.preview_route(1, mountain).is_empty()
        and not game.reachable_tiles(1).has(mountain), "guarded sites block flyers in all movement controls")

func _test_interactive_stops() -> void:
    var start := Vector2i.ZERO
    var site := Vector2i.RIGHT
    var beyond := 2 * Vector2i.RIGHT
    var corridor := {start: Terrain.ROAD, site: Terrain.ROAD, beyond: Terrain.ROAD}
    var access := {site: TileAccess.STOP}
    check(Movement.route(corridor, start, beyond, access).is_empty()
        and Movement.reachable(corridor, start, 32, access) == {site: 2},
        "pathfinding permits ending on a site and refuses to route through it")
    check(Movement.route(corridor, site, beyond, access, true) == [beyond],
        "a fresh movement command can leave a site after stopping")
    var game = GameState.new()
    var chest := Vector2i(8, 7)
    game.move_direction(1, Vector2i.RIGHT)
    check(game.preview_route(1, chest).get("path", []).back() == chest
        and game.follow_route(1, chest) == chest, "an explored chest is a legal route endpoint")

func _test_forge_route_stop() -> void:
    var game := GameState.new()
    var army := game.selected_army(1)
    var start := Vector2i.ZERO
    var forge := Vector2i(4, 0)
    var beyond := Vector2i(5, 0)
    game.terrain.clear()
    game.locations.clear()
    for settlement: Dictionary in game.settlements():
        game.terrain[settlement.tile] = Terrain.GRASSLAND
    game._explored[1].clear()
    for x in range(beyond.x + 1):
        var tile := Vector2i(x, 0)
        game.terrain[tile] = Terrain.ROAD
        game._explored[1][tile] = true
    army.tile = start
    game.burial_tile = forge
    game._update_scouting(1)
    var buried_preview := game.preview_route(1, beyond)
    check(buried_preview.get("path", []).has(forge) and game.reachable_tiles(1).has(beyond),
        "buried Forge does not obstruct a route")
    game.buried_relic_recovered = true
    check(game.tile_visibility(1, forge) == Visibility.EXPLORED
        and game.preview_route(1, beyond) == buried_preview and game.reachable_tiles(1).has(beyond),
        "an unseen Forge does not reveal itself through route previews or reachable tiles")
    check(game.follow_route(1, beyond) == forge and game.known_forge_tile(1) == forge,
        "a route that discovers the Forge stops on arrival")
    army.tile = start
    army.movement_spent = Vector2i(0, 1)
    game._update_scouting(1)
    var reachable := game.reachable_tiles(1)
    check(game.tile_visibility(1, forge) == Visibility.EXPLORED and game.preview_route(1, beyond).is_empty()
        and reachable.has(forge) and not reachable.has(beyond),
        "a remembered Forge is a legal endpoint and blocks routes through it")
    check(game.follow_route(1, forge) == forge and game.follow_route(1, beyond) == beyond,
        "a fresh route can leave the Forge")

func _test_scouted_landmark_memory() -> void:
    var game := GameState.new()
    var human := game.selected_army(1)
    var chest := Vector2i(8, 4)
    var hamlet_tile := Vector2i(7, 5)
    var hamlet := preload("res://scripts/core/settlement.gd").create(hamlet_tile, "Orc", 0, {})
    game.hamlets[hamlet_tile] = hamlet
    game.locations[chest] = {"name": "Roadside Chest", "guarded": false, "chest": {"gold": 150, "xp": 100}}
    human.tile = Vector2i(6, 4)
    game._update_scouting(1)
    check(game.scouted_landmarks(1)[chest].kind == GameState.Landmark.CHEST
        and not game.scouted_landmarks(2).has(chest) and game.scouted_settlement_owner(1, hamlet) == 0,
        "scouting reports only the faction's observed chest and neutral ownership")
    human.tile = Vector2i(2, 6)
    game._update_scouting(1)
    var preview := game.preview_route(1, chest)
    check(not preview.is_empty() and game.tile_visibility(1, chest) == Visibility.EXPLORED,
        "a previously scouted chest stays a legal destination beyond current sight")

    game.end_turn(1)
    var orc := game.selected_army(2)
    orc.tile = chest
    game._update_scouting(2)
    check(game.claim_chest(2, GameState.ChestReward.GOLD), "the other faction can collect the out-of-sight chest")
    orc.tile = Vector2i(7, 4)
    game._update_scouting(2)
    check(game.attack_settlement(2, hamlet_tile).get("captured", false)
        and game.end_turn(2), "the other faction can capture the out-of-sight hamlet")
    check(game.scouted_landmarks(1).has(chest) and not game.scouted_landmarks(2).has(chest)
        and game.scouted_settlement_owner(1, hamlet) == 0 and game.scouted_settlement_owner(2, hamlet) == 2
        and preview.path == game.preview_route(1, chest).path,
        "hidden loot and capture do not update a rival's map markers or route preview")
    check(ComputerOpponent._scouted_goals(game).any(func(goal: Dictionary) -> bool: return goal.tile == chest),
        "the computer can plan toward a chest it has seen without learning about a hidden collection")
    var save_path := "user://scouting-%d.save" % Time.get_ticks_usec()
    check(CampaignSave.write(game, false, save_path) == OK, "a campaign with landmark observations can be saved")
    var save := CampaignSave.read(save_path)
    DirAccess.remove_absolute(save_path)
    if save.error != OK:
        check(false, "landmark observations can be read back")
        return
    var restored: GameState = save.state
    check(restored.scouted_landmarks(1) == game.scouted_landmarks(1)
        and restored.scouted_settlement_owner(1, restored.hamlets[hamlet_tile]) == 0,
        "save/resume restores each faction's last-seen landmarks and owners")
    var restored_human := restored.selected_army(1)
    restored_human.tile = Vector2i(6, 4)
    restored._update_scouting(1)
    check(not restored.scouted_landmarks(1).has(chest)
        and restored.scouted_settlement_owner(1, restored.hamlets[hamlet_tile]) == 2,
        "re-scouting removes the collected landmark and updates the settlement owner")
    check(not ComputerOpponent._scouted_goals(restored).any(func(goal: Dictionary) -> bool: return goal.tile == chest),
        "the computer drops the old chest target once it can see the tile is empty")
    var legacy := game.snapshot()
    legacy.factions[1].erase("scouted_landmarks")
    legacy.factions[1].erase("scouted_owners")
    check(restored.restore_snapshot(legacy) and not restored.scouted_landmarks(1).has(chest)
        and restored.scouted_settlement_owner(1, restored.hamlets[hamlet_tile]) == -1,
        "a legacy save leaves historical observations unspecified until tiles are re-scouted")

func _test_monster_marker_knowledge() -> void:
    var game := GameState.new()
    var board := preload("res://scripts/ui/terrain_board.gd").new()
    board.state = game
    var human: Dictionary = game.selected_army(1)
    var tile := Vector2i(8, 4)
    game.locations[tile] = {"name": "Guard", "guarded": true,
        "guardians": {"spearmen": 2}, "neutral_encounter": true}
    human.tile = Vector2i(6, 4)
    game._update_scouting(1)
    var observed: Dictionary = game.scouted_landmarks(1)[tile]
    var pictures := {}
    for troop: String in ["spearmen", "archers", "cavalry", "giant_eagles", "heavy_shooters", "dragons"]:
        pictures[board._neutral_sprite({"leader": troop})] = true
    check(pictures.size() == 6 and not pictures.has(null), "every neutral troop has its own figure on the map")
    check(board._neutral_sprite({"leader": "archers", "hostile": false}) != null,
        "a neutral army that offers to join is shown by its troops too")
    check(board._neutral_sprite({}) == null and board._neutral_sprite({"leader": ""}) == null,
        "an observation that names no troop keeps the generic guard marker")
    game.locations[tile].guardians = {"archers": 17}
    var changed: Dictionary = game.scouted_landmarks(1)[tile].duplicate()
    check(observed.leader == "spearmen" and changed.leader == "archers", "the marker names the leading troop (#562)")
    changed.leader = observed.leader
    check(changed == observed,
        "nothing else about a visible group reaches the marker: no numbers and no other troops")
    human.tile = Vector2i(2, 5)
    game._update_scouting(1)
    game.locations.erase(tile)
    check(game.tile_visibility(1, tile) == Visibility.EXPLORED
        and game.scouted_landmarks(1)[tile] == observed,
        "an unseen encounter change leaves its dimmed remembered marker unchanged")
    game.locations[tile] = {"name": "Guarded recruitment", "guarded": true,
        "guardians": {"spearmen": 1}, "production": {}}
    human.tile = Vector2i(6, 4)
    game._update_scouting(1)
    var recruitment: Dictionary = game.scouted_landmarks(1)[tile]
    human.tile = Vector2i(2, 5)
    game._update_scouting(1)
    game.locations.erase(tile)
    var remembered_recruitment: Dictionary = game.scouted_landmarks(1)[tile]
    check(recruitment.get("reward_kind") == GameState.Landmark.RECRUITMENT
        and remembered_recruitment == recruitment,
        "known guarded recruitment sites retain their guard indicator when visible or remembered")
    _check_forecast_badges(board)
    board.free()

## Badges stay inside the map view, clear of each other and of the enemy they describe (#562).
func _check_forecast_badges(board: Control) -> void:
    board.size = Vector2(640, 900)
    var taken: Array[Rect2] = []
    var clear := true
    for corner: Vector2 in [Vector2(0, 0), Vector2(570, 0), Vector2(0, 830), Vector2(570, 830), Vector2(300, 400),
            Vector2(370, 400), Vector2(300, 470)]:
        var cell := Rect2(corner, Vector2(70, 70))
        var badge: Rect2 = board._forecast_badge_rect(cell, "decisive_victory", taken)
        clear = clear and Rect2(Vector2.ZERO, board.size).encloses(badge) and not badge.intersects(cell) \
            and not taken.any(func(other: Rect2) -> bool: return other.intersects(badge))
        taken.append(badge)
    board.hint_area = Rect2(120, 8, 400, 40)
    board.preview = {"steps": [{"tile": Vector2i(4, 2), "day": 1}]}
    var kept: Array[Rect2] = board._forecast_obstacles(Vector2.ZERO, 70.0)
    var by_hint: Rect2 = board._forecast_badge_rect(Rect2(420, 60, 70, 70), "decisive_victory", kept)
    var by_route: Rect2 = board._forecast_badge_rect(Rect2(350, 210, 70, 70), "crushing_defeat", kept)
    check(kept.size() == 2 and not by_hint.intersects(board.hint_area) and by_hint.position.y > 130.0
        and not by_route.intersects(kept[1]) and by_route.position.y > 280.0,
        "a battle forecast moves below its target rather than cover the hint or the end of the route")
    board.preview = {}
    board.combat_preview = {"battle_tile": Vector2i(4, 2)}
    check(board._forecast_obstacles(Vector2.ZERO, 70.0) == kept, "the battle marker of an attack is kept clear in the same way")
    board.combat_preview = {}
    board.hint_area = Rect2()
    var tile: Vector2i = board.state.terrain.keys()[0]
    board.forecasts = [{"tile": tile, "category": "close_battle"}, {"tile": tile}, {"category": "close_battle"}]
    var at := -Vector2(tile) * 70.0
    check(board._forecasts_in_view(at + Vector2(100, 100), 70.0).size() == 2
        and board._forecasts_in_view(at + Vector2(-90, 100), 70.0).is_empty(),
        "a forecast leaves the screen with its target and an incomplete one is ignored")
    board.forecasts = []
    check(clear, "battle forecasts stay on the map view and never cover each other or their target")

func _test_treasure_chests() -> void:
    var game = GameState.new()
    var counts := {}
    var potential_gold := 0
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if not site.has("chest"):
            continue
        var gold: int = site.chest.gold
        counts[gold] = counts.get(gold, 0) + 1
        potential_gold += gold
        check(Movement.is_ground_passable(game.terrain, tile)
            and tile not in [game.factions[1].capital.tile, game.factions[2].capital.tile],
            "chest at %s is on free ground" % tile)
    check(counts == {150: 4, 250: 3, 350: 1} and potential_gold == 1700,
        "Extra Small has exactly the TAD chest distribution and total potential gold")
    var chest := Vector2i(8, 7)
    var human: Dictionary = game.selected_army(1)
    var orc: Dictionary = game.selected_army(2)
    human.tile = chest
    game.locations[chest].guarded = true
    check(not game.claim_chest(1, GameState.ChestReward.GOLD), "guarded chests reject claims")
    game.locations[chest].guarded = false
    var companion := GameState.Heroes.create(3, "Ranger", "Lysa")
    human.heroes.append(companion)
    check(game.chest_rewards(1) == {"gold": 150, "experience": 100}
        and game.chest_rewards(2).is_empty()
        and not game.claim_chest(2, GameState.ChestReward.GOLD)
        and not game.claim_chest(1, GameState.ChestReward.EXPERIENCE, orc.heroes[0].id),
        "chest offers belong to the active army and reject a hero from another faction")
    check(game.claim_chest(1, GameState.ChestReward.EXPERIENCE, companion.id)
        and companion.experience == 100 and human.heroes[0].experience == 0
        and game.factions[1].gold == 400 and not game.locations.has(chest),
        "choosing XP grants only XP to the chosen hero and consumes the chest")
    check(not game.claim_chest(1, GameState.ChestReward.GOLD), "the first army cannot claim twice")
    human.tile = game.factions[1].capital.tile
    orc.tile = chest
    game.end_turn(1)
    check(not game.claim_chest(2, GameState.ChestReward.GOLD), "the other faction cannot claim a looted chest")
    orc.tile = Vector2i(5, 13)
    check(game.claim_chest(2, GameState.ChestReward.GOLD) and game.factions[2].gold == 750
        and orc.heroes[0].experience == 0, "a large chest pays 350 gold without awarding XP")
    game.reset(1)
    check(game.locations.has(chest) and game.locations.has(Vector2i(5, 13))
        and game.selected_army(1).heroes[0].experience == 0,
        "a new match restores the chests and resets hero XP")

func _test_map_fragments() -> void:
    var game = GameState.new()
    var sites := Scenario.FRAGMENT_SITES
    var hidden := Vector2i(-1, -1)
    var burial := Scenario.BURIAL_TILE
    var human: Dictionary = game.selected_army(1)
    var orc: Dictionary = game.selected_army(2)
    var starting_hero: Dictionary = human.heroes.front()
    var companion := GameState.Heroes.create(3, "Ranger", "Lysa")
    var third_hero := GameState.Heroes.create(4, "Ranger", "Mira")
    human.heroes.push_front(companion)
    game._next_hero_id = 5
    game._ensure_army_number(1, human)
    check(Movement.is_ground_passable(game.terrain, burial) and not game.locations.has(burial)
        and game.revealed_burial_tile(1) == hidden, "the burial tile is accessible and initially unmarked")
    check(game.locations.values().filter(func(site: Dictionary) -> bool:
        return site.get("fragment", false)).size() == 4, "Extra Small contains four map fragment sites")
    for tile: Vector2i in sites:
        var approach := Vector2i.ZERO
        for direction: Vector2i in Movement.DIRECTIONS:
            if Movement.step_cost(game.terrain, tile - direction, tile) > 0:
                approach = direction
                break
        human.tile = tile - approach
        human.movement_spent = Vector2i(0, 1)
        check(game.move_direction(1, approach) and game.has_fragment(1, tile),
            "entering %s grants the faction its fragment" % tile)
        if tile == sites.front():
            check(starting_hero.experience == 50 and companion.experience == 50,
                "two heroes split the first fragment's 100 XP equally")
            human.heroes.push_front(third_hero)
        if tile != sites.back():
            check(game.revealed_burial_tile(1) == hidden, "partial maps do not reveal the exact burial tile")
    check(game.fragment_count(1) == 4 and game.revealed_burial_tile(1) == burial
        and game.fragment_count(2) == 0 and game.revealed_burial_tile(2) == hidden,
        "all four fragments reveal the exact tile only to the discovering faction")
    check(starting_hero.experience == 152 and companion.experience == 149 and third_hero.experience == 99,
        "three heroes split each later fragment 34/33/33 by ID regardless of army order")
    var resumed := GameState.new()
    check(resumed.restore_snapshot(game.snapshot()) and resumed.fragment_count(1) == 4
        and resumed.selected_army(1).heroes.map(func(hero: Dictionary) -> int: return hero.experience)
            == [99, 149, 152],
        "restoring a campaign preserves discovery credit and the XP already awarded to each hero")
    var discoveries: Array = starting_hero.history
    check(discoveries.size() == 4 and discoveries[0] == {
        "event": "Map fragment discovered", "day": 1, "tile": sites.front(),
    } and not companion.has("history") and not third_hero.has("history"),
        "the discovery event credits the lowest-ID hero without changing shared XP")
    check(resumed.selected_army(1).heroes.back().history == discoveries,
        "resuming preserves the discoverer's history alongside the shared XP")
    human.heroes.pop_back()
    var first: Vector2i = sites.front()
    human.tile = first + Vector2i.DOWN
    human.movement_spent = Vector2i(0, 1)
    check(game.move_direction(1, Vector2i.UP) and companion.experience == 149 and third_hero.experience == 99
        and game.revealed_burial_tile(1) == burial, "losing the discovering hero preserves knowledge without repeat XP")
    human.tile = game.factions[1].capital.tile
    orc.tile = first + Vector2i.DOWN
    game.end_turn(1)
    check(game.move_direction(2, Vector2i.UP) and game.fragment_count(2) == 1
        and orc.heroes[0].experience == 100 and game.revealed_burial_tile(2) == hidden,
        "the opponent can discover the same fragment independently")
    game.reset(1)
    check(game.fragment_count(1) == 0 and game.fragment_count(2) == 0
        and game.revealed_burial_tile(1) == hidden, "new matches reset the map knowledge of both factions")

func _test_treasure_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    Tap.press(instance, Vector2i(4, 4))
    instance._step_direction(Vector2i.RIGHT)
    Tap.press(instance, Vector2i(8, 7))
    instance.follow_button.pressed.emit()
    check(instance.reward_panel.visible and not instance.board_and_controls.visible
        and instance.reward_choices.get_child(1).text == "Take 150 gold"
        and instance.reward_choices.get_child(2).text == "Give 100 XP to Aldric",
        "arriving at the chest opens the two reward choices")
    instance.reward_choices.get_child(3).pressed.emit()
    check(instance.board_and_controls.visible and instance.chest_button.visible,
        "deferring a chest returns to the map with a way to reopen it")
    instance.chest_button.pressed.emit()
    instance.reward_choices.get_child(2).pressed.emit()
    check(instance.board_and_controls.visible and not instance.chest_button.visible
        and instance.state.selected_army(1).heroes[0].experience == 100,
        "choosing XP closes the panel and removes the claim action")
    instance.queue_free()
    await process_frame

func _test_fragment_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var tile: Vector2i = Scenario.FRAGMENT_SITES.front()
    var human: Dictionary = instance.state.selected_army(1)
    human.tile = tile + Vector2i.DOWN
    Tap.press(instance, human.tile)
    instance._step_direction(Vector2i.UP)
    check(instance.move_hint.text == "Map fragments: 1 / 4", "arrival tells the player the faction's fragment count")
    instance._open_kingdom()
    check(instance.kingdom_overview.heading.text.contains("Map fragments: 1 / 4"),
        "Kingdom Overview shows the active faction's progress")
    instance._close_kingdom()
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    instance._accept_handoff()
    instance._open_kingdom()
    check(instance.kingdom_overview.heading.text.contains("Map fragments: 0 / 4"),
        "the hot-seat handoff does not expose the previous faction's progress")
    instance.queue_free()
    await process_frame

func _test_excavation(first: int) -> void:
    var game = GameState.new(first)
    var other := 3 - first
    var dig := GameState.ExcavationResult
    var army: Dictionary = game.selected_army(first)
    var hero: Dictionary = army.heroes.front()
    army.tile = Scenario.BURIAL_TILE
    army.movement_spent = Vector2i(1, 16)
    check(not game.start_excavation(first, hero.id), "partially spent movement forbids excavation")
    army.movement_spent = Vector2i(0, 1)
    check(not game.start_excavation(other, hero.id) and not game.start_excavation(first, 99),
        "excavation requires the active faction and a hero in the selected army")
    check(game.fragment_count(first) == 0 and game.start_excavation(first, hero.id)
        and game.movement_left(first) == 0 and not game.start_excavation(first, hero.id)
        and not game.move_direction(first, Vector2i.RIGHT),
        "blind excavation is allowed and consumes the army's full movement allowance")
    game.end_turn(first)
    check(not game.buried_relic_recovered and hero.equipment.is_empty()
        and game.excavation_result == dig.NONE, "the opponent's turn reveals no result or relic")
    game.end_turn(other)
    check(game.buried_relic_recovered and game.excavation_result == dig.RECOVERED
        and hero.equipment == {"helmet": GameState.Artifacts.HELM} and hero.experience == 300
        and game.movement_left(first) == Movement.army_allowance(army),
        "the next faction turn equips the relic, grants 300 XP, and resets movement")
    check(game.start_excavation(first, hero.id), "a hero can try the same tile on another turn")
    game.end_turn(first)
    game.end_turn(other)
    check(game.excavation_result == dig.EMPTY and hero.experience == 300 and hero.backpack.is_empty(),
        "digging a recovered tile pays nothing and cannot duplicate the relic")
    game.reset(first)
    check(not game.buried_relic_recovered and game.excavation_result == dig.NONE
        and game.selected_army(first).heroes[0].equipment.is_empty(), "the relic resets for a new game")

func _test_shared_excavation() -> void:
    var game := GameState.new()
    var army := game.selected_army(1)
    army.tile = Scenario.BURIAL_TILE
    army.heroes.append(GameState.Heroes.create(3, "Ranger", "Lysa"))
    army.heroes.append(GameState.Heroes.create(4, "Warden", "Mara"))
    game._next_hero_id = 5
    game._ensure_army_number(1, army)
    check(game.start_excavation(1, 4) and game.end_turn(1) and game.end_turn(2),
        "the third hero can complete excavation for a full army")
    for hero: Dictionary in army.heroes:
        var acquired: bool = hero.get("history", []).any(
            func(entry: Dictionary) -> bool: return entry.event == "Artifact acquired")
        check(hero.experience == 100 and acquired == (hero.id == 4),
            "hero %d shares excavation XP while only the digger records acquisition" % hero.id)
    var restored := GameState.new()
    check(restored.restore_snapshot(game.snapshot()) and restored.start_excavation(1, 3)
        and restored.end_turn(1) and restored.end_turn(2)
        and restored.excavation_result == GameState.ExcavationResult.EMPTY
        and restored.selected_army(1).heroes == army.heroes,
        "a different digger cannot repeat the shared reward after resume")

func _test_interrupted_excavation() -> void:
    var game = GameState.new()
    var army: Dictionary = game.selected_army(1)
    var enemy: Dictionary = game.selected_army(2)
    army.tile = Scenario.BURIAL_TILE + Vector2i.LEFT
    check(game.start_excavation(1, 1), "an ordinary tile can be excavated")
    game.end_turn(1)
    game.end_turn(2)
    check(game.excavation_result == GameState.ExcavationResult.EMPTY
        and not game.buried_relic_recovered and army.heroes[0].experience == 0,
        "wrong-tile excavation leaves the relic buried")
    army.tile = Scenario.BURIAL_TILE
    army.troops.clear()
    enemy.tile = army.tile + Vector2i.RIGHT
    enemy.troops = {"archers": 30}
    game._update_scouting(2)
    check(game.start_excavation(1, 1), "the original faction can start digging on the correct tile")
    game.end_turn(1)
    var battle: Dictionary = game.attack_army(2, Scenario.BURIAL_TILE)
    check(not battle.is_empty() and game.selected_army(1).is_empty(),
        "the opposing army can kill a hero while that hero is digging")
    game.end_turn(2)
    check(not game.buried_relic_recovered and game.excavation_result == GameState.ExcavationResult.INTERRUPTED
        and game.factions[1].excavations.is_empty(), "a slain digger leaves the relic buried")
    game.end_turn(1)
    check(game.start_excavation(2, 2), "the opponent can excavate the surviving burial site")
    game.end_turn(2)
    game.end_turn(1)
    check(game.buried_relic_recovered and game.selected_army(2).heroes[0].experience == battle.rewards.experience + 300,
        "the opponent can recover the single relic after an interrupted dig")

func _test_artifact_recovery() -> void:
    var tile := Vector2i(5, 4)
    var relic := GameState.Artifacts.HELM
    for full in [false, true]:
        var campaign := _field_battle_fixture(42, tile)
        var victor: Dictionary = campaign.selected_army(1).heroes[0]
        var rival := campaign.selected_army(2)
        campaign.buried_relic_recovered = true
        victor.equipment = {"helmet": GameState.Artifacts.IRON_HELM}
        victor.backpack = [GameState.Artifacts.SWORD, GameState.Artifacts.RING]
        for site: Dictionary in campaign.locations.values():
            if site.get("artifact", "") in victor.backpack:
                site.erase("artifact")
        if full:
            while victor.backpack.size() < GameState.AUTO_LOOT_LIMIT:
                victor.backpack.append("guard_shield")
        campaign._recover_artifact(2, rival.heroes[0], relic, rival.heroes, tile)
        check(campaign.victory_progress(2).relics == 1 and campaign.victory_progress(1).relics == 2,
            "rival holds the third XS relic")
        var battle := campaign.attack_army(1, tile)
        check(battle.outcome == Battle.Outcome.ATTACKER_WINS and campaign.selected_army(2).is_empty(),
            "the last rival hero falls")
        if full:
            var path := "user://xs-overflow-test.save"
            check(campaign.artifact_bags.get(tile) == [relic] and CampaignSave.write(campaign, false, path) == OK,
                "a full backpack leaves a serializable Crown relic on the battlefield")
            var saved := CampaignSave.read(path)
            DirAccess.remove_absolute(path)
            check(saved.error == OK, "the campaign with overflow restores")
            if saved.error != OK:
                return
            campaign = saved.state
            var ai := GameState.new()
            check(ai.restore_snapshot(campaign.snapshot()), "a second copy loads for AI collection")
            ai.ai_difficulties[1] = GameState.AiDifficulty.NORMAL
            check(ComputerOpponent.play_turn(ai) and ai.campaign_outcome == GameState.CampaignOutcome.CROWN
                and ai.winner == 1 and ai.artifact_bags.is_empty() and ai.selected_army(1).heroes[0].backpack.count(relic) == 1,
                "AI explicitly collects full-pack overflow once before moving or ending the turn")
            check(campaign.artifact_bags.get(tile) == [relic] and campaign.equip_artifact(1, 1, "guard_shield", true)
                and campaign.collect_loot(1) and not campaign.collect_loot(1), "after making room, overflow can be taken once")
        victor = campaign.selected_army(1).heroes[0]
        check(victor.equipment.helmet == GameState.Artifacts.IRON_HELM and victor.backpack.count(relic) == 1
            and campaign.victory_progress(1).relics == 3 and campaign.winner == 1
            and campaign.campaign_outcome == GameState.CampaignOutcome.CROWN,
            "battle recovery wins without replacing equipment or taking the rival city")
    var game := _field_battle_fixture(42, tile)
    game._recover_artifact(2, game.selected_army(2).heroes[0], relic, game.selected_army(2).heroes, game.selected_army(2).tile)
    var result := game.attack_army(1, tile)
    check(result.outcome == Battle.Outcome.ATTACKER_WINS
        and game.selected_army(1).heroes[0].backpack == [relic]
        and game.selected_army(2).is_empty() and game.artifact_bags.is_empty(),
        "a winning attacker recovers the fallen defender's artifact")
    check(game.selected_army(1).heroes[0].experience == result.rewards.experience + 300
        and game.factions[2].recovered_relics.has(relic),
        "combat grants first recovery XP to a different faction even after the original recovery")

    game = _field_battle_fixture(42, tile)
    var attacker := game.selected_army(1)
    var defender := game.selected_army(2)
    attacker.troops.clear()
    attacker.heroes[0].hp = 1
    defender.troops = {"archers": 30}
    game._recover_artifact(2, defender.heroes[0], relic, defender.heroes, defender.tile)
    check(GameState.Artifacts.unequip(defender.heroes[0], relic), "the defender can store a previously owned relic")
    defender.heroes[0].backpack.clear()
    GameState.Artifacts.receive(attacker.heroes[0], relic)
    result = game.attack_army(1, tile)
    check(result.outcome == Battle.Outcome.DEFENDER_WINS
        and game.selected_army(2).heroes[0].backpack == [relic]
        and game.selected_army(1).is_empty() and game.artifact_bags.is_empty(),
        "a winning defender recovers the fallen attacker's artifact")
    check(game.selected_army(2).heroes[0].experience == result.rewards.experience + 300,
        "recapturing the same relic adds battle XP alone")

    game = _field_battle_fixture(42, tile)
    game.factions[2].capital.tile = tile
    game.factions[2].armies.clear()
    game.factions[2].capital.garrison = {"archers": 10}
    attacker = game.selected_army(1)
    attacker.troops.clear()
    attacker.heroes[0].hp = 1
    GameState.Artifacts.receive(attacker.heroes[0], relic)
    result = game.attack_settlement(1, tile)
    check(result.outcome == Battle.Outcome.DEFENDER_WINS and game.artifact_bags.get(tile) == [relic],
        "a victorious garrison without a hero leaves the artifact in a bag")

    game = _field_battle_fixture(42, tile)
    game.terrain[tile] = Terrain.WATER
    attacker = game.selected_army(1)
    defender = game.selected_army(2)
    attacker.troops = {"giant_eagles": 1}
    defender.troops = {"giant_eagles": 1}
    attacker.heroes[0].attack = 100
    defender.heroes[0].attack = 50
    GameState.Artifacts.receive(attacker.heroes[0], relic)
    result = game.attack_army(1, tile)
    check(result.outcome == Battle.Outcome.MUTUAL_ELIMINATION and game.artifact_bags.get(tile) == [relic],
        "an artifact from a stranded flying hero stays on the battle tile")
    check(game.fallen_heroes[1].tile == tile and game.fallen_heroes[2].tile == tile,
        "heroes stranded above water leave markers independently of the artifact bag")
    var rescuer := Scenario.create_warlord_army(3, Vector2i(4, 4), {"spearmen": 1})
    check(game.add_scenario_army(1, rescuer), "the artifact recovery fixture accepts a new hero")
    game.select_army(1, game.army_id_at(1, rescuer.tile))
    check(not game.move_direction(1, Vector2i.RIGHT) and game.artifact_bags.get(tile) == [relic],
        "a ground army cannot recover an artifact stranded above water")
    game.selected_army(1).troops = {"giant_eagles": 1}
    check(game.move_direction(1, Vector2i.RIGHT) and not game.artifact_bags.has(tile)
        and game.selected_army(1).heroes[0].backpack == [relic],
        "a legal flying arrival claims the bag once and stores the artifact")
    game.reset(1)
    check(game.artifact_bags.is_empty() and game.selected_army(1).heroes[0].equipment.is_empty(),
        "reset clears old bags and artifact ownership")

func _test_artifact_equipment() -> void:
    var game = GameState.new()
    var army: Dictionary = game.selected_army(1)
    var owner: Dictionary = army.heroes[0]
    var companion := GameState.Heroes.create(3, "Ranger", "Lysa")
    var separate := Scenario.create_warlord_army(4, Vector2i(5, 4), {})
    army.heroes.append(companion)
    check(game.add_scenario_army(1, separate), "the exchange fixture has another friendly army")
    var crown := GameState.Artifacts.HELM
    var iron := GameState.Artifacts.IRON_HELM
    GameState.Artifacts.receive(owner, iron)
    GameState.Artifacts.receive(companion, crown)
    check(not game.exchange_artifact(1, 1, 4, iron) and not game.exchange_artifact(1, 1, 2, iron)
        and not game.exchange_artifact(1, 1, 1, iron) and not game.exchange_artifact(2, 1, 3, iron)
        and not game.equip_artifact(1, 1, "missing", true), "invalid exchanges and equipment cannot move items")
    check(game.exchange_artifact(1, 1, 3, iron) and companion.equipment.helmet == crown
        and companion.backpack == [iron] and owner.equipment.is_empty(),
        "transferring lesser equipment does not auto-replace a Crown Relic")
    check(game.equip_artifact(1, 3, iron, true) and companion.equipment.helmet == iron
        and companion.backpack == [crown], "manual equip moves the displaced artifact to the backpack")
    check(game.exchange_artifact(1, 3, 1, crown) and owner.equipment.helmet == crown
        and companion.backpack.is_empty(), "transferring from a backpack fills an empty matching slot")
    check(game.exchange_artifact(1, 1, 3, crown) and companion.equipment.helmet == iron
        and companion.backpack == [crown] and owner.equipment.is_empty(),
        "an incomparable Crown Relic stays in the backpack instead of replacing the helmet")
    check(game.equip_artifact(1, 3, crown, true) and companion.equipment.helmet == crown
        and companion.backpack == [iron], "manual equip replaces an incomparable item")
    check(game.equip_artifact(1, 3, crown, false) and companion.equipment.is_empty()
        and companion.backpack == [iron, crown] and not game.equip_artifact(1, 3, crown, false),
        "unequip preserves the item and rejects an already empty slot")
    check(game.factions[1].gold == 400 and army.movement_spent == Vector2i(0, 1),
        "equipment changes and exchanges preserve gold and movement")

func _test_artifact_equipment_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var army: Dictionary = instance.state.selected_army(1)
    Tap.press(instance, army.tile)
    var companion := GameState.Heroes.create(3, "Ranger", "Lysa")
    army.heroes.append(companion)
    GameState.Artifacts.receive(army.heroes[0], GameState.Artifacts.HELM)
    instance._open_troops()
    check(instance.troop_panel.artifacts_button.visible, "army management offers artifacts when the army owns one")
    instance.troop_panel.artifacts_button.pressed.emit()
    var panel = instance.artifact_panel
    check(panel.visible and panel.items.get_item_text(0).contains("Helm of Sovereignty")
        and panel.recipient.get_selected_id() == 3, "artifact controls identify the item and eligible recipient")
    # v0.11 acceptance: the Artifacts screen uses the mockup header (Back and Close, titled) and a gold primary action.
    var names: Array = panel.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.accessibility_name)
    check(names.has("Back") and names.has("Close") and panel.equip_button.has_theme_stylebox_override("normal"),
        "the Artifacts screen has the mockup Back and Close header and a styled primary action")
    panel.equip_button.pressed.emit()
    check(panel.equip_button.text == "Equip" and panel.items.get_item_text(0).contains("Backpack"),
        "unequipping refreshes the item location")
    panel.transfer_button.pressed.emit()
    var updated_companion: Dictionary = instance.state._owned_hero_location(1, 3).hero
    check(panel.hero_picker.get_selected_id() == 3 and updated_companion.backpack.has(GameState.Artifacts.HELM),
        "transferring updates the selected hero and their backpack in the game scene")
    panel.finished.emit()
    check(instance.troop_panel.visible and not panel.visible, "leaving artifacts returns to army management")
    instance._close_troops()
    check(instance.board.selected and instance.state.selected_army(1) == army,
        "artifact management and closing the panel retain the selected army")
    var current_army: Dictionary = instance.state.selected_army(1)
    current_army.heroes[0].leadership = 30
    var current_companion: Dictionary = instance.state._owned_hero_location(1, 3).hero
    current_companion.leadership = 0
    current_army.troops = {"spearmen": 36}
    instance._open_troops()
    instance.troop_panel.artifacts_button.pressed.emit()
    panel.hero_picker.select(panel.hero_picker.get_item_index(companion.id))
    panel._refresh_inventory()
    panel.equip_button.pressed.emit()
    check(panel.equip_button.text == "Unequip", "the transferred Helm equips on the selected companion")
    panel.equip_button.pressed.emit()
    check(panel.effect.text == "Cannot remove Helm of Sovereignty. Removing this artifact reduces leadership capacity to 30, but your army currently uses 36. Transfer troops out of the army to free at least 6 leadership capacity first."
        and panel.manage_troops_button.visible,
        "leadership artifact removal explains the exact capacity shortfall and offers troop management")
    panel.manage_troops_button.pressed.emit()
    check(not panel.visible and instance.troop_panel.visible,
        "artifact validation opens the same Army Management screen directly")
    instance._close_troops()
    check(panel.visible and panel.hero_picker.get_selected_id() == companion.id
        and panel.items.get_selected_metadata().id == GameState.Artifacts.HELM,
        "returning from troop management preserves artifact and hero context")
    panel.finished.emit()
    instance._close_troops()
    instance.queue_free()
    await process_frame

func _test_artifact_sites() -> void:
    var game := GameState.new(1, 42)
    var artifacts := GameState.Artifacts
    var placements := {artifacts.HELM: Scenario.BURIAL_TILE}
    var relic_count := 1
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if not site.has("artifact"):
            continue
        check(not placements.has(site.artifact) and tile != Scenario.BURIAL_TILE
            and tile not in [game.factions[1].capital.tile, game.factions[2].capital.tile]
            and Movement.is_ground_passable(game.terrain, tile)
            and not Movement.route(game.terrain, game.factions[1].capital.tile, tile, {}).is_empty(),
            "%s has a distinct, ground-reachable placement" % site.name)
        placements[site.artifact] = tile
        if artifacts.ITEMS[site.artifact].ultimate:
            relic_count += 1
    check(placements.size() == 9 and relic_count == 3 and not game.locations.has(Scenario.BURIAL_TILE),
        "Extra Small contains six lesser artifacts and three relics, one buried on an unmarked tile")
    var sword_tile: Vector2i = placements[artifacts.SWORD]
    var army := game.selected_army(1)
    # Isolate the Crown XP check from the neighbouring hostile band.
    game.locations.erase(Vector2i(7, 9))
    army.tile = sword_tile + Vector2i.LEFT
    army.troops = {"archers": 25}
    army.heroes.append(GameState.Heroes.create(3, "Warden", "Iona"))
    game._update_scouting(1)
    check(not game.move_direction(1, Vector2i.RIGHT) and not game.collect_artifact(1, 1),
        "guarded artifacts cannot be entered or collected through exploration")
    var result := game.attack_neutral(1, sword_tile)
    check(result.outcome == Battle.Outcome.ATTACKER_WINS and game.available_artifact(1) == artifacts.SWORD,
        "defeating the site guardians unlocks the relic")
    check(not game.collect_artifact(2, 3) and not game.collect_artifact(1, 99),
        "only the active army's heroes can collect from a site")
    check(game.collect_artifact(1, 3) and not game.locations.has(sword_tile)
        and not game.collect_artifact(1, 1), "the selected hero collects the unique relic once")
    var heroes: Array = game.selected_army(1).heroes
    var total_experience: int = heroes[0].experience + heroes[1].experience
    check(heroes[0].experience == 280 and total_experience == 560
        and game._selected_hero(1, 3).equipment.weapon == artifacts.SWORD,
        "Crown Relic recovery equips the chosen hero and splits 300 XP between both heroes")
    game.reset(1)
    check(game.locations.has(sword_tile) and game.factions[1].recovered_relics.is_empty(),
        "reset restores artifact sites and clears faction recovery history")

func _test_artifact_bonuses() -> void:
    var game := GameState.new(1, 42)
    var artifacts := GameState.Artifacts
    var army := game.selected_army(1)
    var hero: Dictionary = army.heroes[0]
    artifacts.receive(hero, artifacts.HELM)
    army.troops = {"spearmen": 65}
    check(game.leadership(army) == 70 and not game.equip_artifact(1, 1, artifacts.HELM, false)
        and hero.equipment.helmet == artifacts.HELM,
        "equipped leadership supports extra troops and cannot be removed to create overcapacity")
    army.troops = {"spearmen": 8}
    check(game.equip_artifact(1, 1, artifacts.HELM, false) and game.leadership(army) == 60,
        "backpack leadership provides no capacity")
    var edge: Vector2i = army.tile + Vector2i(-4, 0)
    hero.backpack.append("scout_amulet")
    check(game.tile_visibility(1, edge) == Visibility.UNEXPLORED
        and game.equip_artifact(1, 1, "scout_amulet", true)
        and game.tile_visibility(1, edge) == Visibility.VISIBLE
        and game.tile_visibility(2, edge) == Visibility.UNEXPLORED,
        "equipped scouting reveals extra tiles only to the active faction")
    check(game.equip_artifact(1, 1, "scout_amulet", false) and game.tile_visibility(1, edge) == Visibility.EXPLORED,
        "removing equipped scouting reduces visibility while retaining map knowledge")

    army.movement_spent = Vector2i(1, 2)
    hero.backpack.append("marching_boots")
    check(game.equip_artifact(1, 1, "marching_boots", true) and game.movement_left(1) == 18
        and game.equip_artifact(1, 1, "marching_boots", false) and game.movement_left(1) == 16
        and army.movement_spent == Vector2i(1, 2), "movement gear preserves the exact spent fraction")
    var second := GameState.Heroes.create(3, "Warlord", "Iona")
    army.heroes.append(second)
    artifacts.receive(hero, artifacts.SWORD)
    var units := Battle._combatants(army)
    check(is_equal_approx(Battle._attack(units), 8.0 * 1.30 + 20.0),
        "only the highest effective commander attack applies to troops, with personal attack unchanged")
    artifacts.receive(second, "steel_blade")
    artifacts.receive(second, "guard_shield")
    artifacts.receive(second, artifacts.IRON_HELM)
    units = Battle._combatants(army)
    check(is_equal_approx(Battle._attack(units), 8.0 * 1.30 + 20.0)
        and units.back().defense == 10 and is_equal_approx(Battle._bonus(units, "defense_bonus"), 0.08),
        "equipped blade, helm and shield are army bonuses and leave personal attack and defense unchanged")

    hero.equipment.erase("weapon")
    artifacts.receive(hero, "merchant_ring")
    artifacts.receive(hero, artifacts.RING)
    check(hero.backpack.has("merchant_ring") and game.daily_income(1) == 250 and game.daily_income(2) == 0,
        "only the equipped ring pays income after the superior ring replaces it")
    check(game.exchange_artifact(1, 1, 3, artifacts.RING) and game.daily_income(1) == 250
        and game.factions[1].gold == 400, "exchanging an income ring does not generate an immediate payout")
    game.factions[1].capital.owner = 2
    game.end_turn(1)
    game.end_turn(2)
    check(game.factions[1].gold == 450 and game.daily_income(1) == 50,
        "the equipped ring pays once at turn start even when the faction has no settlement")
    check(game.equip_artifact(1, 3, artifacts.RING, false) and game.daily_income(1) == 0
        and game.factions[1].gold == 450, "putting an income artifact in a backpack stops future payouts")

func _test_additional_crown_relics() -> void:
    var game := GameState.new()
    var artifacts := GameState.Artifacts
    var army := game.selected_army(1)
    var hero: Dictionary = army.heroes[0]
    var baseline := Battle._combatants(army)
    var baseline_defense_bonus := Battle._bonus(baseline, "defense_bonus")
    var baseline_movement := game.movement_left(1)
    var scout_edge: Vector2i = army.tile + Vector2i(5, 0)
    artifacts.receive(hero, "guard_shield")
    for relic: String in [artifacts.SHIELD, artifacts.ARMOR, artifacts.BOOTS, artifacts.AMULET]:
        artifacts.receive(hero, relic)
    game._update_scouting(1)
    var equipped := Battle._combatants(army)
    var defense_bonus := Battle._bonus(equipped, "defense_bonus")
    check(hero.equipment.shield == artifacts.SHIELD and hero.backpack.has("guard_shield")
        and is_equal_approx(defense_bonus, baseline_defense_bonus + 0.25),
        "Shield of Eternity replaces the lesser shield; with Armor of the Immortal the army gains 25% troop defense")
    check(equipped.back().defense == baseline.back().defense,
        "Armor of the Immortal is an army bonus and leaves the hero's personal defense unchanged")
    check(game.movement_left(1) == baseline_movement + 2 * Movement.UNITS_PER_POINT
        and game.equip_artifact(1, 1, artifacts.BOOTS, false)
        and game.movement_left(1) == baseline_movement and hero.backpack.has(artifacts.BOOTS),
        "equipped Boots of the Windwalker add two points and remain carried when stowed")
    check(game.tile_visibility(1, scout_edge) == Visibility.VISIBLE
        and game.tile_visibility(2, scout_edge) == Visibility.UNEXPLORED
        and game.equip_artifact(1, 1, artifacts.AMULET, false)
        and game.tile_visibility(1, scout_edge) == Visibility.EXPLORED,
        "equipped Amulet of the Ancients extends private scouting by two tiles")
    var restored := GameState.new()
    check(restored.restore_snapshot(game.snapshot()) and restored.snapshot() == game.snapshot()
        and game.victory_progress(1).total_relics == 3
        and GameState.new(1, 1, GameState.SMALL).victory_progress(1).total_relics == 3,
        "additional relics survive restoration while both smaller scenarios still require three relics")

func _test_artifact_collection_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var army: Dictionary = instance.state.selected_army(1)
    army.tile = Vector2i(3, 2)
    instance.state._update_scouting(1)
    Tap.press(instance, army.tile)
    Tap.press(instance, Vector2i(2, 2))
    instance.follow_button.pressed.emit()
    check(instance.visit_button.visible and instance.visit_button.text == "Collect",
        "arriving at an artifact opens the collection action")
    instance.visit_button.pressed.emit()
    check(instance.reward_panel.visible and instance.reward_choices.get_child(0).text.contains("+3% troop defense"),
        "the collection panel shows the item's equipped effect")
    instance.reward_choices.get_child(1).pressed.emit()
    check(not instance.reward_panel.visible and not instance.visit_button.visible
        and army.heroes[0].equipment.helmet == GameState.Artifacts.IRON_HELM
        and instance.board.selected and instance.state.selected_army(1) == army,
        "collecting the artifact equips it and removes the action")
    instance.queue_free()
    await process_frame

    instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    army = instance.state.selected_army(1)
    army.tile = Vector2i(3, 2)
    instance.state._update_scouting(1)
    Tap.press(instance, army.tile)
    Tap.press(instance, Vector2i(2, 2))
    instance.follow_button.pressed.emit()
    var expected_artifact: String = instance.state.available_artifact(1)
    instance.visit_button.pressed.emit()
    var stale_take: Button = instance.reward_choices.get_child(1)
    instance.state.locations[army.tile].artifact = GameState.Artifacts.SWORD
    stale_take.pressed.emit()
    check(expected_artifact == GameState.Artifacts.IRON_HELM
        and instance.reward_panel.visible and instance.state.available_artifact(1) == GameState.Artifacts.SWORD
        and army.heroes[0].equipment.is_empty(),
        "an artifact Take callback cannot collect a different item after the target changes")
    instance.queue_free()
    await process_frame

func _test_improvement_sites() -> void:
    var game = GameState.new()
    var visits := {}
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if site.has("improvement"):
            visits[site.improvement.attribute] = tile
            check(Movement.is_ground_passable(game.terrain, tile)
                and not Movement.route(game.terrain, game.factions[1].capital.tile, tile, {}).is_empty()
                and not Movement.route(game.terrain, game.factions[2].capital.tile, tile, {}).is_empty(),
                "%s is reachable on foot from either capital" % site.name)
    check(visits.size() == 4, "Extra Small has four permanent improvement sites")
    var army: Dictionary = game.selected_army(1)
    var warlord: Dictionary = army.heroes[0]
    var companion := GameState.Heroes.create(3, "Warden", "Lysa")
    army.heroes.append(companion)
    check(not game.visit_improvement(1, warlord.id), "a hero must visit the location in person")
    game.locations.erase(Vector2i(8, 10)) # Isolate visit history from the adjacent relic battle.
    army.tile = visits.leadership
    check(not game.visit_improvement(2, warlord.id) and not game.visit_improvement(1, 2),
        "the visiting hero must belong to the current army")
    check(game.visit_improvement(1, warlord.id) and warlord.leadership == 65
        and not game.visit_improvement(1, warlord.id), "the Academy increases one hero's leadership once")
    check(game.visit_improvement(1, companion.id) and game.leadership(army) == 130,
        "a second hero can independently improve at the same location")
    var split_tile: Vector2i = army.tile + Vector2i.DOWN
    check(game.split_army(1, companion.id, {}, split_tile), "an improved hero can leave their original army")
    game.select_army(1, game.army_id_at(1, split_tile))
    check(game.merge_with_army(1, 1) and not game.visit_improvement(1, companion.id)
        and companion.leadership == 65, "splitting and merging preserves identity and visit history")
    army.tile = visits.scouting
    game._update_scouting(1)
    var distant_tile: Vector2i = army.tile + Vector2i(4, 0)
    check(game.tile_visibility(1, distant_tile) != Visibility.VISIBLE
        and game.visit_improvement(1, warlord.id) and warlord.scouting == 4
        and game.tile_visibility(1, distant_tile) == Visibility.VISIBLE,
        "the Lodge immediately extends the eligible hero's vision")
    army.tile = visits.experience
    check(game.visit_improvement(1, warlord.id) and warlord.experience == 200
        and not game.visit_improvement(1, warlord.id), "the Library awards one 200 XP visit per hero")
    army.tile = visits.defense_bonus
    check(game.visit_improvement(1, warlord.id) and is_equal_approx(warlord.defense_bonus, 0.05)
        and warlord.hp == GameState.Heroes.BASE_HP and not game.visit_improvement(1, warlord.id),
        "the Fountain permanently improves the defense of the hero's troops, once, and not the hero alone")
    game.reset(1)
    check(game.selected_army(1).heroes[0].visited_improvements.is_empty()
        and game.selected_army(1).heroes[0].leadership == 60, "a fresh match resets eligibility and bonuses")

func _test_improvement_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var army: Dictionary = instance.state.selected_army(1)
    army.tile = Vector2i(10, 3)
    instance._refresh()
    check(instance.visit_button.visible, "the map offers a visit while standing at the Library")
    instance.visit_button.pressed.emit()
    check(instance.reward_panel.visible and instance.reward_choices.get_child(0).text.contains("200 XP")
        and instance.reward_picture.texture != null and instance.reward_picture.texture == ArtAssets.site("library")
        and instance.reward_choices.get_child(1).text == "Visit with Aldric",
        "the visit panel describes the benefit and names the eligible hero")
    instance.reward_choices.get_child(1).pressed.emit()
    check(not instance.reward_panel.visible and not instance.visit_button.visible
        and army.heroes[0].experience == 200, "visiting applies the reward and hides the spent option")
    instance.queue_free()
    await process_frame

func _test_neutral_encounters() -> void:
    var game = GameState.new(1, 42)
    var neutral_tiles: Array[Vector2i] = []
    for position: Vector2i in game.locations:
        if game.locations[position].get("neutral_encounter", false):
            neutral_tiles.append(position)
            check(Movement.is_ground_passable(game.terrain, position),
                "the neutral army at %s stands on passable ground" % position)
    check(neutral_tiles.size() == 10, "Extra Small has ten standalone neutral armies before recruitment guards")
    var tile := Vector2i(5, 4)
    game.locations[tile] = {"name": "Road Guardians", "guarded": true, "neutral_encounter": true,
        "guardians": {"spearmen": 1}}
    check(not game.can_attack_neutral(1, Vector2i(11, 3)) and not game.can_attack_neutral(2, tile)
        and not game.move_direction(1, Vector2i.RIGHT) and not game.reachable_tiles(1).has(tile)
        and not game.attack_estimate(1, tile).is_empty(), "visible adjacent guards block ordinary movement and offer an attack")
    var result := game.attack_neutral(1, tile)
    check(result.outcome == Battle.Outcome.ATTACKER_WINS and result.neutral_name == "Road Guardians"
        and not game.locations.has(tile) and game.selected_army(1).tile == tile and game.battle_count == 1
        and game.movement_left(1) == 30, "defeated standalone guards clear the tile and consume approach movement")
    check(game.attack_neutral(1, tile).is_empty() and game.battle_count == 1, "cleared encounters cannot be fought again")
    game.end_turn(1)
    game.end_turn(2)
    check(not game.locations.has(tile) and game.locations.has(neutral_tiles.front()),
        "neutral armies stay put through a complete day without respawning")

    game = GameState.new(1, 42)
    game.locations[tile] = {"name": "Guarded Library", "guarded": true, "guardians": {"spearmen": 6},
        "improvement": {"attribute": "experience", "bonus": 200, "description": "+200 XP"}}
    var army: Dictionary = game.selected_army(1)
    army.troops.clear()
    army.heroes[0].hp = 1
    army.heroes[0].attack = 20
    result = game.attack_neutral(1, tile)
    check(result.outcome == Battle.Outcome.DEFENDER_WINS and game.locations[tile].guarded
        and not result.has("rewards") and game.factions[2].gold == 400
        and game.locations[tile].guardians.spearmen < 6 and game.locations[tile].guardians.spearmen > 0,
        "guards hold the site and retain casualties when the attacker loses")
    check(game.add_scenario_army(1, Scenario.create_warlord_army(3, Vector2i(4, 4), {"archers": 20})),
        "another army can return to the weakened guard")
    game.select_army(1, game.army_id_at(1, Vector2i(4, 4)))
    result = game.attack_neutral(1, tile)
    check(result.outcome == Battle.Outcome.ATTACKER_WINS and game.locations.has(tile)
        and not game.locations[tile].guarded and game.visit_improvement(1, 3),
        "defeating site guards opens the protected interaction without removing the site")

func _test_neutral_battle_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var tile := Vector2i(5, 4)
    instance.state.locations[tile] = {"name": "Road Guardians", "guarded": true,
        "neutral_encounter": true, "guardians": {"spearmen": 1}}
    Tap.press(instance, Vector2i(4, 4))
    instance._on_tile_pressed(tile)
    check(instance.board.forecasts.size() == 1 and instance.state.battle_count == 0,
        "the map shows a forecast before fighting a neutral army")
    instance._on_tile_pressed(tile)
    check(instance.battle_report.visible and instance.battle_report.columns[1].text.contains("Road Guardians"),
        "the existing combat report identifies the defending neutral army")
    check(instance.battle_report.done.is_visible_in_tree()
        and instance._semantic_action_id(instance.battle_report.done) == "battle-report-acknowledge",
        "the visible battle acknowledgment has a stable browser action identity")
    instance.queue_free()
    await process_frame

func _test_protected_reward_confirmation_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var guardian := Vector2i(5, 4)
    var chest := Vector2i(6, 4)
    var hidden := Vector2i(16, 16)
    game.locations[guardian] = {"name": "Guardians", "guarded": true,
        "neutral_encounter": true, "guardians": {"dragons": 40}}
    game.locations[chest] = {"name": "Chest", "guarded": false,
        "chest": {"gold": 10, "experience": 5}, "protected_by": [guardian]}
    game.locations[hidden] = {"name": "Hidden", "guarded": false,
        "chest": {"gold": 100, "experience": 5}, "protected_by": [guardian]}
    game._update_scouting(1)
    Tap.press(instance, Vector2i(4, 4))
    var before := game.snapshot()
    Tap.press(instance, guardian)
    var details: String = instance.attack_confirmation.details.text
    check(instance.attack_confirmation.visible and details.contains("Treasure chest at 6, 4")
        and not details.contains("16, 16") and game.snapshot() == before,
        "guardian confirmation displays only known protected reward categories without mutating state")
    instance.attack_confirmation.cancel_button.pressed.emit()
    game.locations[hidden].chest.gold = 900
    game.locations[hidden].protected_by.clear()
    Tap.press(instance, guardian)
    check(instance.attack_confirmation.details.text == details and game.battle_count == 0,
        "undiscovered reward contents and links do not alter the confirmation")
    instance.attack_confirmation.cancel_button.pressed.emit()
    game._visible[1].erase(chest)
    game.locations.erase(chest)
    Tap.press(instance, guardian)
    check(instance.attack_confirmation.details.text.contains("Treasure chest at 6, 4 (last seen)"),
        "a remembered protected reward is marked last seen despite an unseen removal")
    instance.attack_confirmation.cancel_button.pressed.emit()
    game.factions[1].scouted_landmarks[chest].known_guardians.clear()
    Tap.press(instance, guardian)
    check(not instance.attack_confirmation.details.text.contains("Known protected rewards"),
        "an unknown reward relationship does not appear in the confirmation")
    instance.queue_free()
    await process_frame

func _test_persistent_attack_controls() -> void:
    var fixture = preload("res://tests/targeted_attack_acceptance.gd")
    var game: GameState = fixture._fixture()
    var army: Dictionary = game.selected_army(1)
    army.heroes[0].scouting = 9
    var allowance: int = Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    var order: Dictionary = game.preview_targeted_attack(1, fixture.Target, 13)
    var stopped: Dictionary = game.commit_targeted_attack(1, fixture.Target, order)
    check(stopped.status == "day_stop", "continued attack fixture saves a named order")
    game.end_turn(1)
    game.end_turn(2)
    var instance = _new_main_scene()
    instance.state = game
    _mount_campaign_fixture(instance)
    await process_frame
    instance._refresh()
    var before := game.snapshot()
    check(instance.continue_attack_button.visible and instance.cancel_attack_order_button.visible
        and game.battle_count == 0 and game.snapshot() == before,
        "the returning player can continue or cancel without automatic movement")
    var ordered_id: int = game.targeted_attack_intent(1).army
    var other_id: int = game.army_id_at(1, Vector2i(17, 9))
    game.actions.select(game, 1, other_id)
    instance.continue_attack_button.pressed.emit()
    check(game.battle_count == 1 and instance.battle_report.visible
        and game.targeted_attack_intent(1).is_empty() and game.actions.focus == ordered_id,
        "explicit continuation executes the unchanged named order")
    instance.queue_free()
    await process_frame

    game = fixture._fixture()
    army = game.selected_army(1)
    army.heroes[0].scouting = 9
    allowance = Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    order = game.preview_targeted_attack(1, fixture.Target, 13)
    game.commit_targeted_attack(1, fixture.Target, order)
    game.end_turn(1)
    game.end_turn(2)
    game.selected_army(2).troops = {"spearmen": 80}
    instance = _new_main_scene()
    instance.state = game
    _mount_campaign_fixture(instance)
    await process_frame
    instance._refresh()
    var before_change: Vector2i = game.selected_army(1).tile
    instance.continue_attack_button.pressed.emit()
    check(instance.attack_confirmation.visible and game.selected_army(1).tile == before_change
        and game.battle_count == 0, "a changed disclosed forecast requires fresh confirmation before movement")
    instance.attack_confirmation.cancel_button.pressed.emit()
    instance.queue_free()
    await process_frame

    game = fixture._fixture()
    army = game.selected_army(1)
    army.heroes[0].scouting = 9
    allowance = Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    order = game.preview_targeted_attack(1, fixture.Target, 13)
    game.commit_targeted_attack(1, fixture.Target, order)
    game.end_turn(1)
    game.end_turn(2)
    instance = _new_main_scene()
    instance.state = game
    _mount_campaign_fixture(instance)
    await process_frame
    instance._refresh()
    var position: Vector2i = game.selected_army(1).tile
    instance.cancel_attack_order_button.pressed.emit()
    check(game.targeted_attack_intent(1).is_empty() and game.selected_army(1).tile == position
        and game.battle_count == 0 and not instance.continue_attack_button.visible,
        "cancel discards the saved attack without movement or combat")
    instance.queue_free()
    await process_frame

    game = fixture._fixture()
    army = game.selected_army(1)
    army.heroes[0].scouting = 9
    allowance = Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    order = game.preview_targeted_attack(1, fixture.Target, 13)
    stopped = game.commit_targeted_attack(1, fixture.Target, order)
    const ORDER_SAVE := "user://ui-persistent-order.save"
    var written := CampaignSave.write(game, false, ORDER_SAVE)
    var loaded: Dictionary = CampaignSave.read(ORDER_SAVE)
    DirAccess.remove_absolute(ORDER_SAVE)
    check(written == OK and loaded.error == OK, "the pending UI order survives a save and reload")
    if loaded.error != OK:
        return
    game = loaded.state
    game.end_turn(1)
    instance = _new_main_scene()
    instance.state = game
    _mount_campaign_fixture(instance)
    await process_frame
    instance._show_handoff()
    check(not instance.continue_attack_button.is_visible_in_tree() and game.battle_count == 0,
        "private handoff hides the pending order without executing it")
    instance._accept_handoff()
    check(not instance.continue_attack_button.visible and not instance.cancel_attack_order_button.visible
        and game.battle_count == 0, "the other faction cannot see the saved order")
    game.end_turn(2)
    game.selected_army(2).tile += Vector2i.RIGHT
    game._update_scouting(1)
    instance._show_handoff()
    instance._accept_handoff()
    var last_position: Vector2i = game.selected_army(1).tile
    instance.continue_attack_button.pressed.emit()
    check(game.selected_army(1).tile == last_position and game.battle_count == 0
        and not instance.attack_confirmation.visible
        and not instance.move_hint.text.contains(str(fixture.Target + Vector2i.RIGHT)),
        "a missing target stops without movement, combat or revealing its new position")
    instance.queue_free()
    await process_frame

    game = fixture._fixture()
    army = game.selected_army(1)
    army.heroes[0].scouting = 0
    army.troops = {"spearmen": 26}
    allowance = Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    order = game.preview_targeted_attack(1, fixture.Target)
    stopped = game.commit_targeted_attack(1, fixture.Target, order)
    game.end_turn(1)
    game.end_turn(2)
    var guard: Vector2i = stopped.tile + Vector2i(1, -1)
    game.terrain[guard] = Movement.Terrain.GRASSLAND
    game.locations[guard] = {"name": "Patrol", "guarded": true, "neutral_encounter": true,
        "guardians": {"spearmen": 1}}
    instance = _new_main_scene()
    instance.state = game
    _mount_campaign_fixture(instance)
    await process_frame
    instance._refresh()
    instance.continue_attack_button.pressed.emit()
    check(game.battle_count == 1 and instance.battle_report.visible
        and game.targeted_attack_intent(1).is_empty(),
        "an unexpected guardian interception remains mandatory and presents its report")
    instance.queue_free()
    await process_frame

func _test_selection_after_defeat() -> void:
    var fixture = preload("res://tests/targeted_attack_acceptance.gd")
    var game: GameState = fixture._fixture()
    var attacker: Dictionary = game.selected_army(1)
    attacker.tile = fixture.Target + Vector2i.LEFT
    attacker.troops.clear()
    attacker.heroes[0].hp = 1
    game.selected_army(2).troops = {"dragons": 20}
    game._update_scouting(1)
    var instance = _new_main_scene()
    instance.state = game
    _mount_campaign_fixture(instance)
    await process_frame
    Tap.press(instance, attacker.tile)
    Tap.attack(instance, fixture.Target)
    check(game.battle_count == 1 and not instance.board.selected and not game.selected_army(1).is_empty(),
        "defeat clears selection instead of silently selecting the surviving fallback army")
    instance.queue_free()
    await process_frame

    game = fixture._fixture()
    attacker = game.selected_army(1)
    attacker.heroes[0].scouting = 0
    attacker.heroes[0].hp = 1
    attacker.troops = {"spearmen": 1}
    var allowance: int = Movement.army_allowance(attacker)
    attacker.movement_spent = Vector2i(allowance - 4, allowance)
    var order: Dictionary = game.preview_targeted_attack(1, fixture.Target)
    var stopped: Dictionary = game.commit_targeted_attack(1, fixture.Target, order)
    game.end_turn(1)
    game.end_turn(2)
    var guard: Vector2i = stopped.tile + Vector2i(1, -1)
    game.terrain[guard] = Movement.Terrain.GRASSLAND
    game.locations[guard] = {"name": "Patrol", "guarded": true, "neutral_encounter": true,
        "guardians": {"dragons": 20}}
    instance = _new_main_scene()
    instance.state = game
    _mount_campaign_fixture(instance)
    await process_frame
    instance._refresh()
    instance.continue_attack_button.pressed.emit()
    check(game.battle_count == 1 and not instance.board.selected and not game.selected_army(1).is_empty(),
        "a losing surprise interception clears selection instead of selecting a different army")
    instance.queue_free()
    await process_frame

func _test_queue_merge_decisions() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var home: Vector2i = game.selected_army(1).tile
    var ally := home + Vector2i.RIGHT
    var required_tile := home + Vector2i(2, 0)
    game.add_scenario_army(1, Scenario.create_warlord_army(3, ally, {"spearmen": 1}))
    game.add_scenario_army(1, Scenario.create_warlord_army(4, required_tile, {"spearmen": 1}))
    var required_id: int = game.army_id_at(1, required_tile)
    var ally_id: int = game.army_id_at(1, ally)
    Tap.press(instance, home)
    game.selected_army(1).tile = ally
    instance._refresh()
    game.locations[required_tile] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    instance.merge_here_button.pressed.emit()
    check(game.factions[1].armies.size() == 3 and game.actions.focus == required_id
        and instance.board.focus_tile == required_tile,
        "a different army's mandatory choice stops a merge and focuses that army")
    game.locations.erase(required_tile)
    game.select_army(1, 1)
    instance.board.selected = true
    instance._refresh()
    instance.merge_here_button.pressed.emit()
    check(game.factions[1].armies.size() == 2 and game.actions.focus == ally_id
        and game.selected_army(1).heroes.size() == 2,
        "the merge follows the resulting army after the required reward is resolved")
    instance.queue_free()
    await process_frame

func _test_queue_completion_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var home: Vector2i = game.selected_army(1).tile
    var army_id: int = game.army_id_at(1, home)
    Tap.press(instance, home)
    var gold: int = game.factions[1].gold
    var movement: int = game.movement_left(1)
    instance._step_direction(Vector2i.ZERO)
    instance.queue_done_button.pressed.emit()
    check(game.actions.focus == army_id and game.actions.status(game, 1).entries.has(army_id),
        "Done does not skip the old queue focus after clearing map selection")
    instance._open_kingdom()
    instance._center_from_kingdom(game.factions[2].capital.tile)
    instance.queue_wait_button.pressed.emit()
    check(game.actions.focus == army_id and game.actions.status(game, 1).entries.has(army_id),
        "Wait does not skip the old hero while viewing an unrelated location")
    Tap.press(instance, home)
    instance.queue_wait_button.pressed.emit()
    check(game.actions.focus == home and instance.map_focus_tile == home and game.player == 1
        and game.factions[1].gold == gold and game.movement_left(1) == movement,
        "Wait skips the selected hero and navigates to the next city without taking a turn action")
    instance.queue_done_button.pressed.emit()
    check(game.actions.focus == null and not instance.board.selected and game.player == 1,
        "Done skips the selected city and leaves End Turn explicit when the queue is empty")
    Tap.press(instance, home)
    check(game.actions.focus == army_id and game.actions.status(game, 1).entries.has(army_id),
        "manual selection revisits a skipped hero")
    game.locations[game.selected_army(1).tile] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    instance.queue_done_button.pressed.emit()
    check(game.actions.focus == army_id and instance.board.selected and game.player == 1,
        "Done cannot skip a mandatory hero decision")
    instance.queue_free()
    await process_frame

func _test_queue_end_turn_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var before := game.snapshot()
    instance._end_turn()
    var list: Label = instance.reward_choices.find_child("UnfinishedActions", true, false)
    check(instance.reward_panel.visible and game.player == 1 and game.snapshot() == before
        and list != null and list.text.contains("Hero:") and list.text.contains("City:"),
        "End Turn lists unfinished heroes and cities without advancing")
    instance._end_turn()
    check(game.snapshot() == before and instance.reward_panel.visible,
        "another End Turn input cannot bypass an open warning")
    instance.reward_choices.find_child("EndTurnCancel", true, false).pressed.emit()
    check(instance.board_and_controls.visible and not instance.reward_panel.visible and game.snapshot() == before,
        "canceling the warning leaves the campaign unchanged")
    instance._end_turn()
    game.locations[game.selected_army(1).tile] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    instance.reward_choices.find_child("EndTurnConfirm", true, false).pressed.emit()
    check(game.player == 1 and not instance.handoff.visible and instance.board.selected
        and game.actions.status(game, 1).blocked == "reward",
        "confirmation rechecks and focuses a newly required decision")
    game.locations.erase(game.selected_army(1).tile)
    instance._end_turn()
    instance.reward_choices.find_child("EndTurnConfirm", true, false).pressed.emit()
    var player_after_valid_confirmation := game.player
    instance._confirm_queue_end()
    check(game.player == 2 and player_after_valid_confirmation == game.player
        and instance.handoff.visible and not instance.board.is_visible_in_tree(),
        "confirmed End Turn advances once to a private handoff")
    instance.queue_free()
    await process_frame

    instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    game = instance.state
    game.locations[game.selected_army(1).tile] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    instance._end_turn()
    check(game.player == 1 and not instance.reward_panel.visible and instance.board.selected,
        "an existing mandatory decision blocks End Turn and focuses its hero")
    game.locations.erase(game.selected_army(1).tile)
    game.actions.navigate(game, 1, "refresh")
    game.actions.navigate(game, 1, "done")
    game.actions.navigate(game, 1, "done")
    instance._end_turn()
    check(game.player == 2 and instance.handoff.visible and not instance.reward_panel.visible,
        "an empty queue ends the turn without a warning")
    instance.queue_free()
    await process_frame

func _test_daily_report_and_scoped_confirmation() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    game.end_turn(game.player)
    game.end_turn(game.player)
    var receipt: Dictionary = game.daily_report(game.player, false)
    instance._begin_handoff()
    instance._accept_handoff()
    var report_blocks_map: bool = instance.new_day_report.visible and not instance.board_and_controls.visible
    var exact_receipt_display: bool = instance.new_day_report.details.text.contains("Treasury · %d" % receipt.treasury)
    instance._accept_handoff()
    check(not receipt.is_empty() and report_blocks_map and exact_receipt_display
        and instance.new_day_report.visible,
        "incoming turn presents its authoritative daily receipt before returning to the map")
    instance.new_day_report.done.pressed.emit()
    instance._accept_handoff()
    check(instance.board_and_controls.visible and not instance.new_day_report.visible,
        "one daily receipt acknowledgment restores the map without replaying the same receipt")
    instance.queue_free()
    await process_frame

    instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    game = instance.state
    instance._end_turn()
    var warned_scope: Vector2i = instance.pending_end_turn_scope
    game.end_turn(game.player)
    var changed_scope: Vector2i = game.turn_scope()
    var changed_day := game.day
    instance._confirm_queue_end()
    var player_after_stale_confirmation := game.player
    instance._confirm_queue_end()
    check(warned_scope != changed_scope and player_after_stale_confirmation == changed_scope.x
        and game.player == player_after_stale_confirmation and game.day == changed_day,
        "stale and duplicate End Turn confirmations cannot advance another faction turn")
    instance.queue_free()
    await process_frame

func _test_report_history_navigation() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    game.end_turn(game.player)
    game.end_turn(game.player)
    instance._begin_handoff()
    instance._open_report_history()
    check(not instance.report_history.visible, "report history cannot open behind the handoff curtain")
    instance._accept_handoff()
    instance.new_day_report.done.pressed.emit()
    instance._open_report_history()
    check(instance.report_history.visible and not instance.board_and_controls.visible
        and instance.report_history.entries.get_child_count() == game.report_history(game.player, false).size(),
        "message history displays active audience records from the map")
    instance.report_history.done.pressed.emit()
    check(instance.board_and_controls.visible and not instance.report_history.visible,
        "closing history restores the map")
    instance.queue_free()
    await process_frame

func _test_end_turn_warning_layout() -> void:
    var previous_size := root.size
    for viewport_size: Vector2i in [Vector2i(844, 390), Vector2i(761, 365), Vector2i(390, 844), Vector2i(390, 763)]:
        root.size = viewport_size
        var instance = _new_main_scene()
        _mount_campaign_fixture(instance)
        await process_frame
        instance._end_turn()
        await process_frame
        await process_frame
        var viewport: Rect2 = instance.get_viewport_rect()
        var cancel: Button = instance.reward_choices.find_child("EndTurnCancel", true, false)
        var confirm: Button = instance.reward_choices.find_child("EndTurnConfirm", true, false)
        var list: Label = instance.reward_choices.find_child("UnfinishedActions", true, false)
        var scroll: Control = list.get_parent()
        var fits := viewport.encloses(cancel.get_global_rect()) and viewport.encloses(confirm.get_global_rect()) \
            and viewport.encloses(scroll.get_global_rect())
        for button: Button in [cancel, confirm]:
            var rendered: Vector2 = button.size * Vector2(viewport_size) / viewport.size
            fits = fits and rendered.x >= 43.5 and rendered.y >= 43.5
        check(instance.reward_picture.texture != null and instance.reward_picture.visible == (viewport_size.y > viewport_size.x),
            "End Turn illustrates the first destination on portrait screens at %s" % viewport_size)
        check(fits, "End Turn warning controls and scroll area fit with 44px targets at %s" % viewport_size)
        instance.free()
    root.size = previous_size

## Many heroes and cities still leave every button of the warning on a short phone screen.
func _test_long_end_turn_warning() -> void:
    var previous_size := root.size
    for viewport_size: Vector2i in [Vector2i(390, 664), Vector2i(390, 844), Vector2i(844, 390)]:
        root.size = viewport_size
        var instance = _new_main_scene()
        _mount_campaign_fixture(instance)
        await process_frame
        var entries := []
        var reasons := {}
        for index in 12:
            # The first one is a real hero, whose picture takes room too.
            entries.append(instance.state.factions[1].armies.keys().front() if index == 0 else 100 + index)
            reasons[entries[-1]] = ["Can still move · 8 MP left", "Can recruit 12 Spearmen and build an Archery Range"]
        instance._show_end_turn_warning({"entries": entries, "blocking": entries, "reasons": reasons})
        for frame in 4:
            await process_frame
        var viewport: Rect2 = instance.get_viewport_rect()
        var list: Label = instance.reward_choices.find_child("UnfinishedActions", true, false)
        var fits: bool = viewport.encloses(list.get_parent().get_global_rect()) and list.size.y > list.get_parent().size.y
        for button_name: String in ["EndTurnGo", "EndTurnCancel", "EndTurnConfirm"]:
            fits = fits and viewport.encloses(instance.reward_choices.find_child(button_name, true, false).get_global_rect())
        check(fits, "a long end-turn list scrolls and leaves its buttons on the screen at %s" % viewport_size)
        instance.free()
    root.size = previous_size

func _test_queue_navigation_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var home: Vector2i = game.selected_army(1).tile
    var other := home + Vector2i.RIGHT
    check(game.add_scenario_army(1, Scenario.create_warlord_army(3, other, {"spearmen": 1})),
        "queue navigation fixture has another army")
    var other_id: int = game.army_id_at(1, other)
    Tap.press(instance, home)
    var before := game.snapshot()
    instance.next_hero_button.pressed.emit()
    check(instance.board.selected and game.selected_army(1).tile == other
        and instance.board.focus_tile == other and game.actions.focus == other_id,
        "Next Hero uses the queue and explicitly centers the next army")
    check(game.player == 1 and game.factions[1].gold == before.factions[1].gold,
        "navigation does not spend gold or end the turn")
    instance.next_city_button.pressed.emit()
    check(game.actions.focus == home and instance.map_focus_tile == home
        and instance.board.focus_tile == home and not instance.board.selected,
        "Next City centers the queue's owned settlement")
    Tap.press(instance, other)
    check(game.actions.focus == other_id and instance.board.selected,
        "manual army selection updates queue focus")
    var annex: Dictionary = game.factions[2].capital
    annex.owner = 1
    game._update_scouting(1)
    instance.next_city_button.pressed.emit()
    instance.next_city_button.pressed.emit()
    check(instance.map_focus_tile == annex.tile and instance.troop_button.text.contains(annex.get("name", "Capital")),
        "Next City selects an unvisited owned settlement for management")
    instance.troop_button.pressed.emit()
    check(instance.settlement_management.visible and instance.settlement_management.gate == annex.tile,
        "Manage opens the navigated city rather than the previously selected army's city")
    instance._close_settlement_management()
    Tap.press(instance, home)
    game.locations[other] = {"guarded": false, "chest": {"gold": 10, "experience": 10}}
    instance.next_city_button.pressed.emit()
    check(game.actions.focus == other_id and instance.board.focus_tile == other and instance.board.selected,
        "an off-screen mandatory decision redirects navigation to the required hero")
    instance.queue_free()
    await process_frame

func _test_selected_hero_camera() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var start: Vector2i = game.selected_army(1).tile
    Tap.press(instance, start)
    var board = instance.board
    var midpoint: Vector2 = board.size / 2.0
    board._adjust_camera(midpoint, midpoint + Vector2(30, 10), 1.5)
    var center: Vector2 = board._view_center
    var zoom: float = board._zoom
    instance._step_direction(Vector2i.RIGHT)
    var destination: Vector2i = game.selected_army(1).tile
    check(destination != start and board.selected and board.camera_is_adjusted
        and board._view_center == center and board._zoom == zoom,
        "ordinary movement keeps a manually panned and zoomed camera and the hero selected")
    Tap.press(instance, destination)
    check(board.selected and board._view_center == center and board._zoom == zoom,
        "tapping the selected hero again retains selection, camera and zoom")
    var current_id: int = game.army_id_at(1, destination)
    instance._open_kingdom()
    instance._select_from_kingdom(current_id)
    check(board.selected and board.focus_tile == destination and not board.camera_is_adjusted and board._zoom == 1.0,
        "explicitly selecting the same hero from Kingdom recenters the camera")
    board._adjust_camera(midpoint, midpoint + Vector2(18, 12), 1.4)
    center = board._view_center
    zoom = board._zoom
    instance.troop_button.pressed.emit()
    instance.troop_panel.find_child("TroopDone", true, false).pressed.emit()
    check(board.selected and game.selected_army(1).tile == destination and board._view_center == center
        and board._zoom == zoom, "closing Army management preserves the selected hero and adjusted camera")
    var other := destination + Vector2i.RIGHT
    check(game.add_scenario_army(1, Scenario.create_warlord_army(3, other, {"spearmen": 1})),
        "a second hero is available for explicit camera navigation")
    board._adjust_camera(midpoint, midpoint + Vector2(20, 0), 1.5)
    instance._clear_selection()
    Tap.press(instance, other)
    check(board.selected and game.selected_army(1).tile == other and board.focus_tile == other
        and not board.camera_is_adjusted and board._zoom == 1.0,
        "selecting a different hero explicitly recenters the camera")
    instance._show_handoff()
    check(not board.selected and not board.is_visible_in_tree(),
        "private handoff clears hero selection and hides the map")
    instance.queue_free()
    await process_frame

func _test_neutral_recruitment(first: int) -> void:
    var game := GameState.new(first, 42)
    var other := 3 - first
    var eagle_tile := Vector2i(17, 6)
    var dragon_tile := Vector2i(6, 17)
    var eagle_stock: Dictionary = game.locations[eagle_tile].production.giant_eagles
    var dragon_stock: Dictionary = game.locations[dragon_tile].production.dragons
    check(eagle_stock == {"reserve": 2, "days_remaining": 5} and dragon_stock == {"reserve": 1, "days_remaining": 10},
        "the Nest and Lair begin with independent initial reserves and cycles")
    var army := game.selected_army(first)
    check(game.recruitment_stock(first, eagle_tile).is_empty()
        and not game.recruit_troops(first, eagle_tile, "giant_eagles", 1, true),
        "traveling armies cannot recruit remotely")
    army.tile = eagle_tile
    check(game.recruitment_stock(first, eagle_tile).is_empty()
        and not game.recruit_troops(first, eagle_tile, "giant_eagles", 1, true),
        "the guarded Nest rejects recruitment even from its tile")
    army.tile = eagle_tile + Vector2i.UP
    game._update_scouting(first)
    var battle := game.attack_neutral(first, eagle_tile)
    check(not battle.is_empty() and battle.outcome == Battle.Outcome.ATTACKER_WINS
        and game.neutral_recruitment_site(first).name == "Eagle Nest", "defeating the eagles unlocks their shared reserve")
    var spent: Vector2i = army.movement_spent
    check(not game.recruit_troops(first, eagle_tile, "giant_eagles", 1, false)
        and game.recruit_troops(first, eagle_tile, "giant_eagles", 2, true)
        and army.troops.giant_eagles == 2 and army.movement_spent == spent
        and game.factions[first].gold == 80 and eagle_stock.reserve == 0,
        "neutral recruitment charges the army owner and preserves spent movement without a garrison option")
    army.tile = game.factions[first].capital.tile
    game.selected_army(other).tile = eagle_tile
    game.end_turn(first)
    check(eagle_stock.days_remaining == 5 and dragon_stock.days_remaining == 10
        and game.recruitment_stock(other, eagle_tile).giant_eagles.reserve == 0,
        "the second faction sees the depleted shared stock before a full day has passed")
    game.end_turn(other)
    check(eagle_stock.days_remaining == 4 and dragon_stock.days_remaining == 9,
        "both neutral production clocks tick once per round regardless of first faction")
    _advance_to_day(game, 6)
    check(eagle_stock.reserve == 2 and eagle_stock.days_remaining == 5 and dragon_stock.days_remaining == 5,
        "the Eagle Nest replenishes on Day 6 while the Dragon Lair continues counting down")
    army.tile = dragon_tile + Vector2i.LEFT
    army.troops = {"archers": 20}
    army.heroes[0].attack = 100
    game._update_scouting(first)
    battle = game.attack_neutral(first, dragon_tile)
    check(not battle.is_empty() and battle.outcome == Battle.Outcome.ATTACKER_WINS
        and game.neutral_recruitment_site(first).name == "Dragon Lair"
        and battle.rewards == {"gold": 200, "experience": 200},
        "the Dragon Lair only unlocks after a battle with its guardian")
    game.factions[first].gold = 999
    check(not game.recruit_troops(first, dragon_tile, "dragons", 1, true), "a Dragon costs 1000 gold")
    game.factions[first].gold = 1500
    army.troops = {"spearmen": 41}
    check(not game.recruit_troops(first, dragon_tile, "dragons", 1, true), "a Dragon requires 20 free leadership")
    army.troops = {"spearmen": 40}
    check(game.recruit_troops(first, dragon_tile, "dragons", 1, true)
        and game.factions[first].gold == 500 and dragon_stock.reserve == 0,
        "a visiting hero can buy the only Dragon when capacity and gold allow")
    _advance_to_day(game, 11)
    check(eagle_stock.reserve == 4 and dragon_stock.reserve == 1 and dragon_stock.days_remaining == 10,
        "Day 11 independently replenishes the Dragon and reaches the Eagle reserve cap")
    _advance_to_day(game, 21)
    check(eagle_stock.reserve == 4 and dragon_stock.reserve == 1,
        "both shared reserves stop accumulating at their own caps")

func _test_small_camp_recruitment() -> void:
    var game := GameState.new(1, 42, GameState.SMALL)
    var camp := Vector2i(8, 14)
    var forest := game.map_size - Vector2i.ONE - camp
    var stock: Dictionary = game.locations[camp].production
    var army := game.selected_army(1)
    army.tile = camp
    check(game.recruitment_stock(1, camp).is_empty() and not game.recruit_troops(1, camp, "archers", 1, true),
        "camp guardians prevent purchases from all advertised troop reserves")
    army.tile = camp + Vector2i.LEFT
    army.heroes[0].attack = 100
    game._update_scouting(1)
    check(game.neutral_offer(1, camp).is_empty()
        and game.attack_neutral(1, camp).get("outcome", -1) == Battle.Outcome.ATTACKER_WINS
        and game.recruitment_stock(1, camp) == stock,
        "defeating the Mercenary Camp unlocks all three troop types without a surrender offer")
    army.troops.clear()
    var before: int = game.factions[1].gold
    check(game.recruit_troops(1, camp, "spearmen", 1, true)
        and game.recruit_troops(1, camp, "archers", 1, true)
        and game.recruit_troops(1, camp, "cavalry", 1, true)
        and game.factions[1].gold == before - 95 and army.troops == {"spearmen": 1, "archers": 1, "cavalry": 1},
        "the camp charges standard tier prices and applies the same army recruitment rules")
    army.tile = game.factions[1].capital.tile
    game.selected_army(2).tile = camp
    check(game.end_turn(1) and game.recruitment_stock(2, camp).archers.reserve == 7
        and game.recruit_troops(2, camp, "archers", 1, true)
        and stock.archers == {"reserve": 6, "days_remaining": 5}
        and game.locations[forest].production.archers.reserve == 8,
        "both factions draw from the same camp while the other camp has separate stock")
    var path := "user://neutral-camp-%d.save" % Time.get_ticks_usec()
    check(CampaignSave.write(game, false, path) == OK, "a partially depleted camp can be saved")
    var save := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check(save.error == OK and save.state.locations[camp] == game.locations[camp],
        "a cleared camp resumes with its shared reserves and current countdowns")
    _advance_to_day(game, 6)
    check(stock.archers == {"reserve": 14, "days_remaining": 5}
        and stock.spearmen.reserve == 31 and stock.cavalry.reserve == 7
        and game.locations[forest].production.archers.reserve == 16,
        "one five-day cycle refills all lines using individual caps and each camp's own reserves")
    var roost := Vector2i(12, 26)
    army.tile = roost + Vector2i.LEFT
    army.troops = {"archers": 20}
    game._update_scouting(1)
    check(game.neutral_offer(1, roost).is_empty()
        and game.attack_neutral(1, roost).get("outcome", -1) == Battle.Outcome.ATTACKER_WINS,
        "Eagle guardians must be defeated and never offer to join")
    army.troops.clear()
    game.factions[1].gold = 200
    check(game.recruit_troops(1, roost, "giant_eagles", 1, true) and game.factions[1].gold == 0
        and game.army_origins(army).giant_eagles == {"Human": 1}
        and Movement.can_fly(army.troops) and game.locations[roost].production.giant_eagles.reserve == 3,
        "a Giant Eagle costs 200 gold and flies")

func _test_troop_origins() -> void:
    var game := GameState.new(1, 42, GameState.SMALL)
    var army := game.selected_army(1)
    var annex: Dictionary = game.factions[2].capital
    check(game.army_origins(army).spearmen == {"Human": 8}
        and game.garrison_origins(annex).spearmen == {"Human": 10},
        "scenario forces start with the actual civilization of their troops")
    # Historical captured settlements retain their original recruitment cohorts.
    annex.civilization = "Orc"
    annex.garrison_origins = {"spearmen": {"Orc": 10}}
    annex.owner = 1
    game.selected_army(2).tile = annex.tile + Vector2i.LEFT
    army.tile = annex.tile
    check(game.recruit_troops(1, annex.tile, "spearmen", 4, true)
        and game.army_origins(army).spearmen == {"Human": 8, "Orc": 4},
        "a visiting army recruits the captured settlement's original civilization")
    army.movement_spent = Vector2i(1, 2)
    check(game.transfer_at_capital(1, "spearmen", 6, false)
        and game.garrison_origins(annex).spearmen == {"Human": 4, "Orc": 12}
        and game.army_origins(army).spearmen == {"Human": 4, "Orc": 2},
        "depositing mixed troops carries proportional origin counts into the garrison")
    check(game.transfer_at_capital(1, "spearmen", 6, true)
        and game.garrison_origins(annex).spearmen == {"Human": 2, "Orc": 8}
        and game.army_origins(army).spearmen == {"Human": 6, "Orc": 6}
        and army.movement_spent == Vector2i(1, 2),
        "withdrawing troops preserves both provenance and movement already spent")
    var legacy := game.snapshot()
    legacy.factions[1].armies[1].erase("troop_origins")
    legacy.factions[2].capital.erase("garrison_origins")
    var restored := GameState.new()
    check(restored.restore_snapshot(legacy)
        and restored.army_origins(restored.selected_army(1)).spearmen == {"Unknown": 12}
        and restored.garrison_origins(restored.factions[2].capital).spearmen == {"Unknown": 10},
        "legacy saves preserve unit counts without inferring origin from an owner")
    var path := "user://troop-roster-%d.save" % Time.get_ticks_usec()
    check(CampaignSave.write(game, false, path) == OK, "mixed army and garrison can be saved")
    var saved := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check(saved.error == OK and saved.state.snapshot() == game.snapshot(),
        "a binary save preserves mixed rosters and fatigue")

    var contest := GameState.new(1, 94)
    var attackers := contest.selected_army(1)
    var defenders := contest.selected_army(2)
    defenders.tile = Vector2i(5, 4)
    attackers.troops = {"spearmen": 24, "archers": 14}
    attackers.troop_origins = {"spearmen": {"Human": 16, "Orc": 8}, "archers": {"Human": 14}}
    contest._update_scouting(1)
    var before_battle := contest.snapshot()
    var battle := contest.attack_army(1, defenders.tile)
    var surviving: int = battle.attacker.troops.get("spearmen", 0)
    var cohorts: Dictionary = battle.attacker.troop_origins.get("spearmen", {})
    check(surviving > 0 and surviving < 24 and cohorts.get("Human", 0) + cohorts.get("Orc", 0) == surviving
        and absi(cohorts.get("Human", 0) * 3 - surviving * 2) <= 1,
        "ordinary battle losses are apportioned to same-tier cohorts without changing total survivors")
    check(restored.restore_snapshot(before_battle)
        and restored.attack_army(1, Vector2i(5, 4)) == battle and restored.snapshot() == contest.snapshot(),
        "restoring a battle preserves mixed casualties and the resulting roster deterministically")
    var playback := preload("res://scripts/ui/battle_report.gd").new()
    root.add_child(playback)
    playback.open(battle, "Human", "Orc")
    playback._set_speed(3)
    check(playback.columns[0].text.contains("Spearmen · %d left of 16" % cohorts.get("Human", 0))
        and playback.columns[0].text.contains("Orc Spearmen · %d left of 8" % cohorts.get("Orc", 0)),
        "the final combat report shows remaining troops separately by original civilization")
    playback.free()
    var roster = GameState.TroopRoster
    check(roster.stationed_survivors({"Orc": 1}, {"Human": 1}, {"Orc": 1}, 1).is_empty()
        and roster.stationed_survivors({"Human": 2, "Orc": 1}, {"Human": 2}, {"Human": 2, "Orc": 2}, 1) == {"Human": 1},
        "settlement defense keeps survivors in their original garrison or visiting army")

    var formation_game := GameState.new()
    var formation_army := formation_game.selected_army(1)
    formation_army.heroes.append(GameState.Heroes.create(3, "Ranger", "Scout"))
    formation_army.troops = {"spearmen": 12}
    formation_army.troop_origins = {"spearmen": {"Human": 8, "Orc": 4}}
    var destination := Vector2i(5, 4)
    check(formation_game.split_army(1, 3, {"spearmen": 6}, destination)
        and formation_game.army_origins(formation_army).spearmen == {"Human": 4, "Orc": 2},
        "splitting a mixed army partitions its existing origin counts")
    var split_id := formation_game.army_id_at(1, destination)
    check(formation_game.merge_with_army(1, split_id)
        and formation_game.army_origins(formation_game.selected_army(1)).spearmen == {"Human": 8, "Orc": 4}
        and formation_game.disband_troops(1, "spearmen", 3)
        and formation_game.army_origins(formation_game.selected_army(1)).spearmen == {"Human": 6, "Orc": 3},
        "merging restores exact origin counts and disbanding removes the selected proportion without duplication")

func _test_neutral_recruitment_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var tile := Vector2i(17, 6)
    var army: Dictionary = instance.state.selected_army(1)
    army.tile = tile + Vector2i.UP
    instance.state._update_scouting(1)
    Tap.press(instance, army.tile)
    Tap.attack(instance, tile)
    instance.battle_report.finished.emit()
    check(instance.neutral_recruit_button.visible, "the map offers recruitment after defeating the guardian")
    check(instance.recruitment_panel.visible, "direct guardian victory offers recruitment after the report")
    instance._close_recruitment()
    instance.neutral_recruit_button.pressed.emit()
    var panel = instance.recruitment_panel
    check(panel.visible and panel.summary.text.contains("Eagle Nest") and panel.summary.text.contains("200 gold each")
        and not panel.to_garrison.visible, "the neutral panel offers the advertised price and only army recruitment")
    panel.maximum.button_pressed = true
    panel.to_army.pressed.emit()
    check(army.troops.giant_eagles == 2 and instance.state.factions[1].gold == 80
        and panel.capacity.text.contains("In army 2") and panel.capacity.text.contains("Leadership")
        and panel.to_army.disabled, "Max buys the shared stock and disables further recruitment")
    panel.finished.emit()
    check(instance.board_and_controls.visible and not panel.visible and instance.board.selected
        and instance.state.selected_army(1) == army,
        "exiting neutral recruitment returns to the map with the same army selected")
    instance.state.reset(1, GameState.SMALL)
    var forest: Vector2i = instance.state.map_size - Vector2i.ONE - Vector2i(8, 14)
    instance.state.locations[forest].guarded = false
    instance.state.selected_army(1).tile = forest
    instance._refresh()
    instance.neutral_recruit_button.pressed.emit()
    check(panel.visible and panel.troop_option.get_item_text(0) == "Spearmen"
        and panel.troop_option.get_item_text(1) == "Archers" and panel.troop_option.get_item_text(2) == "Cavalry",
        "the Forest Encampment displays its Human troop names in the recruitment panel")
    panel.troop_option.select(1)
    panel.troop_option.item_selected.emit(1)
    var archers_art: Texture2D = panel.troop_portrait.texture
    check(archers_art == ArtAssets.troop_portrait("archers")
        and panel.capacity.visible and not panel.capacity.text.contains("Garrison"),
        "selecting Archers shows their portrait and only the legal army destination")
    panel.finished.emit()
    var roost := Vector2i(12, 26)
    instance.state.locations[roost].guarded = false
    instance.state.selected_army(1).tile = roost
    instance._refresh()
    instance.neutral_recruit_button.pressed.emit()
    var eagle_art: Texture2D = panel.troop_portrait.texture
    check(panel.visible and panel.troop_option.get_item_text(0) == "Giant Eagles"
        and eagle_art == ArtAssets.troop_portrait("giant_eagles"),
        "the Eagle Roost displays the Human flying troop name and portrait")
    instance.queue_free()
    await process_frame

func _test_neutral_offers() -> void:
    var game := GameState.new()
    var free := Vector2i(11, 3)
    var paid := Vector2i(20, 5)
    var army := game.selected_army(1)
    army.tile = free + Vector2i.DOWN
    game._update_scouting(1)
    check(game.neutral_offer(1, free).price == 0 and game.neutral_offer(2, free).is_empty()
        and not game.move_direction(1, Vector2i.UP),
        "an adjacent active army sees the free offer and cannot walk through it")
    check(game.accept_neutral_offer(1, free) and army.tile == free and army.troops.spearmen == 16
        and game.factions[1].gold == 400 and game.battle_count == 0
        and army.movement_spent != Vector2i(0, 1) and not game.locations.has(free),
        "accepting the free offer claims its troops once and spends only approach movement")
    check(not game.accept_neutral_offer(1, free), "a consumed offer cannot be claimed again")
    army.tile = paid + Vector2i.LEFT
    game._update_scouting(1)
    var offer := game.neutral_offer(1, paid)
    check(offer.price == 165 and offer.restriction.is_empty(), "the paid offer quotes all recruits at settlement prices")
    army.troops = {"spearmen": 60}
    check(not game.accept_neutral_offer(1, paid) and game.neutral_offer(1, paid).restriction == "Not enough leadership",
        "there are no partial recruits when the army cannot fit the entire offer")
    army.troops.clear()
    game.factions[1].gold = 164
    check(not game.accept_neutral_offer(1, paid) and game.neutral_offer(1, paid).restriction == "Not enough gold"
        and game.factions[1].gold == 164 and army.tile != paid, "an unaffordable offer leaves army and gold intact")
    army.tile = game.factions[1].capital.tile
    var orc := game.selected_army(2)
    orc.tile = paid + Vector2i.RIGHT
    game._update_scouting(2)
    game.end_turn(1)
    check(game.neutral_offer(2, paid).price == 165 and game.accept_neutral_offer(2, paid)
        and game.factions[2].gold == 235 and orc.troops == {"spearmen": 12, "archers": 13},
        "leaving the offer available lets the rival faction accept it at the same price")
    var nest := Vector2i(17, 6)
    orc.tile = nest + Vector2i.UP
    game._update_scouting(2)
    check(game.can_attack_neutral(2, nest) and game.neutral_offer(2, nest).is_empty(),
        "rare creature guardians never offer to join")

func _test_neutral_offer_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var tile := Vector2i(20, 5)
    var army: Dictionary = instance.state.selected_army(1)
    army.tile = tile + Vector2i.LEFT
    instance.state._update_scouting(1)
    Tap.press(instance, army.tile)
    var panel = instance.neutral_confirmation
    instance._on_tile_pressed(tile)
    check(not panel.visible and instance.board.forecasts.size() == 1 and instance.board.forecasts[0].tile == tile
        and instance.board.forecasts[0].category == instance.state.battle_forecast(1, tile).category
        and instance.move_hint.text.contains("Willing to join") and instance.state.battle_count == 0,
        "the first tap on an army willing to join shows its battle forecast on the map")
    Tap.press(instance, tile)
    check(panel.visible and panel.attack_button.visible and panel.details.text.contains("Offer: paid")
        and instance.state.locations.has(tile), "contact preview offers recruitment and battle as separate choices")
    check(panel.pictures.visible and panel.pictures.get_child_count() == instance.state.locations[tile].guardians.size(),
        "the offer pictures each scouted troop type")
    panel.attack_button.pressed.emit()
    check(instance.attack_confirmation.visible and instance.state.locations.has(tile) and army.tile != tile,
        "choosing battle opens a separate attack confirmation without recruiting")
    instance.attack_confirmation.cancel_button.pressed.emit()
    Tap.press(instance, tile)
    panel.hide()
    panel.canceled.emit()
    check(instance.state.locations.has(tile) and army.tile != tile, "canceling the offer does not recruit or move")
    Tap.press(instance, tile)
    panel.confirm_button.pressed.emit()
    check(panel.visible and panel.heading.text == "Confirm recruitment" and panel.details.text.contains("Price: 165 gold")
        and instance.state.locations.has(tile), "contact opens an exact quote before any recruitment")
    instance.state.factions[1].gold = 0
    panel.confirm_button.pressed.emit()
    check(panel.visible and panel.confirm_button.disabled and panel.details.text.contains("changed") \
        and panel.details.text.contains("Not enough gold") and instance.state.locations.has(tile),
        "a changed quote is shown again without accepting or moving")
    instance.state.factions[1].gold = 400
    instance._open_neutral_quote()
    panel.confirm_button.pressed.emit()
    check(not instance.join_button.visible and not instance.attack_button.visible
        and not instance.battle_report.visible and army.tile == tile
        and instance.state.factions[1].gold == 235 and instance.board.selected,
        "accepting the offer recruits without combat and keeps the hero selected")
    instance.queue_free()
    await process_frame

func _test_distant_neutral_offer_scene() -> void:
    var fixture = preload("res://tests/targeted_attack_acceptance.gd")
    var game: GameState = fixture._fixture()
    game.selected_army(2).tile = Vector2i(19, 8)
    game.locations[fixture.Target] = {"name": "Travellers", "guarded": true, "neutral_encounter": true,
        "join_offer": "paid", "guardians": {"archers": 3}}
    var army: Dictionary = game.selected_army(1)
    army.heroes[0].scouting = 1
    var allowance: int = Movement.army_allowance(army)
    army.movement_spent = Vector2i(allowance - 4, allowance)
    game._update_scouting(1)
    var instance = _new_main_scene()
    instance.state = game
    _mount_campaign_fixture(instance)
    await process_frame
    Tap.press(instance, army.tile)
    var before := game.snapshot()
    instance._on_tile_pressed(fixture.Target)
    var panel = instance.neutral_confirmation
    check(not panel.visible and instance.board.forecasts.size() == 1 and instance.board.forecasts[0].category == "unknown",
        "an offer too far to scout shows an Unknown forecast first")
    Tap.press(instance, fixture.Target)
    check(panel.visible and panel.details.text.contains("Unknown · 1–20") \
        and panel.details.text.contains("Price: unknown") and not panel.details.text.contains("Archers")
        and not panel.attack_button.visible and game.snapshot() == before,
        "distant offer preview uses only the selected army's poor disclosure and does not mutate state")
    check(not panel.pictures.visible, "an unscouted group shows no troop picture")
    panel.hide()
    panel.canceled.emit()
    check(game.snapshot() == before, "canceling a distant offer leaves movement and campaign state unchanged")
    Tap.press(instance, fixture.Target)
    panel.confirm_button.pressed.emit()
    check(not panel.visible and not game.neutral_approach_intent(1).is_empty() \
        and instance.continue_neutral_button.visible and instance.cancel_neutral_button.visible \
        and game.locations.has(fixture.Target), "confirmed multi-day approach moves only its authorized prefix")
    var restored := GameState.new()
    var saved := game.snapshot()
    var restored_ok := restored.restore_snapshot(saved)
    var stopped: Vector2i = army.tile
    game.end_turn(1)
    instance._refresh()
    check(not instance.continue_neutral_button.visible, "another player cannot see the saved neutral approach")
    game.end_turn(2)
    instance._refresh()
    instance.cancel_neutral_button.pressed.emit()
    check(game.neutral_approach_intent(1).is_empty() and army.tile == stopped,
        "canceling a saved approach does not spend movement")
    instance.queue_free()
    await process_frame
    restored.end_turn(1)
    restored.end_turn(2)
    var resumed = _new_main_scene()
    resumed.state = restored
    _mount_campaign_fixture(resumed)
    await process_frame
    resumed._refresh()
    var resumed_tile: Vector2i = restored.selected_army(1).tile
    check(restored_ok and resumed.continue_neutral_button.visible and restored.locations.has(fixture.Target),
        "a restored approach exposes an explicit continuation control")
    resumed.continue_neutral_button.pressed.emit()
    check(restored.selected_army(1).tile != resumed_tile and restored.locations.has(fixture.Target) \
        and restored.battle_count == 0, "continuation moves the restored order without automatically recruiting")
    resumed.queue_free()
    await process_frame

func _test_neutral_offer_layout() -> void:
    var previous := root.size
    for window_size: Vector2i in [Vector2i(320, 568), Vector2i(844, 390), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1280, 720)]:
        root.size = window_size
        var instance = _new_main_scene()
        _mount_campaign_fixture(instance)
        await process_frame
        var tile := Vector2i(20, 5)
        var army: Dictionary = instance.state.selected_army(1)
        army.tile = tile + Vector2i.LEFT
        instance.state._update_scouting(1)
        Tap.press(instance, army.tile)
        Tap.press(instance, tile)
        await process_frame
        await process_frame
        var panel = instance.neutral_confirmation
        var viewport: Rect2 = panel.get_viewport_rect()
        var scale := Vector2(root.size) / viewport.size
        var fits := true
        for button: Button in [panel.cancel_button, panel.attack_button, panel.confirm_button]:
            fits = fits and button.is_visible_in_tree() and viewport.encloses(button.get_global_rect()) \
                and button.size.x * scale.x >= 43.5 and button.size.y * scale.y >= 43.5
        check(fits, "neutral offer confirmation keeps attack and review actions visible and touch sized at %s" % window_size)
        instance.free()
    root.size = previous

func _test_tutorial_neutral_offer_scene() -> void:
    var instance = _new_main_scene()
    root.add_child(instance)
    await process_frame
    instance._start_tutorial()
    var map := GameState.TutorialScenario
    var army: Dictionary = instance.state.selected_army(1)
    instance.state.locations.erase(map.MONSTERS)
    army.tile = map.MONSTERS
    instance.state._update_scouting(1)
    Tap.press(instance, army.tile)
    Tap.press(instance, map.RIDERS)
    check(instance.neutral_confirmation.visible and instance.tutorial_hint.text.contains("Review offer"),
        "tutorial explains the neutral offer preview")
    instance.neutral_confirmation.confirm_button.pressed.emit()
    check(instance.neutral_confirmation.visible and instance.tutorial_hint.text.contains("press Join"),
        "tutorial explains the separate recruitment confirmation")
    instance.neutral_confirmation.confirm_button.pressed.emit()
    check(not instance.state.locations.has(map.RIDERS), "tutorial can complete the confirmed free offer")
    instance.queue_free()
    await process_frame

func _test_excavation_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var army: Dictionary = instance.state.selected_army(1)
    army.tile = Scenario.BURIAL_TILE
    army.heroes.append(GameState.Heroes.create(3, "Ranger", "Lysa"))
    instance.state._ensure_army_number(1, army)
    Tap.press(instance, army.tile)
    instance.excavate_button.pressed.emit()
    check(instance.excavation_panel.visible and instance.excavator.item_count == 2,
        "the excavation panel lets the player choose the digger")
    instance.excavator.select(1)
    instance._start_excavation()
    check(not instance.excavation_panel.visible and not instance.excavate_button.visible
        and instance.move_hint.text == "Excavation underway.",
        "starting the dig returns to the map and marks the army as spent")
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    instance._accept_handoff()
    if instance.new_day_report.visible:
        instance.new_day_report.done.pressed.emit()
    check(not instance.move_hint.text.contains("Excavation"), "the handoff hides the other faction's dig")
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    instance._accept_handoff()
    if instance.new_day_report.visible:
        instance.new_day_report.done.pressed.emit()
    check(instance.move_hint.text == "Crown Relic recovered. Ancient Forge uncovered.", "the dig outcome appears only on the owner's turn")
    instance._open_kingdom()
    instance.kingdom_overview.tabs.current_tab = instance.kingdom_overview.Tab.HEROES
    check(instance.kingdom_overview.details.text.contains("Lysa")
        and instance.kingdom_overview.details.text.contains("Equipped: Helm of Sovereignty")
        and army.heroes[1].equipment.get("helmet") == GameState.Artifacts.HELM,
        "Kingdom Overview lists the relic on the chosen hero")
    check(army.heroes[0].experience == 150 and army.heroes[1].experience == 150,
        "both heroes share the first recovery XP for the buried Crown Relic")
    instance.queue_free()
    await process_frame

func _test_capital_transfers() -> void:
    var game = GameState.new()
    var faction: Dictionary = game.factions[1]
    var hero: Dictionary = game.selected_army(1)
    var capital: Dictionary = faction.capital
    check(Movement.leadership_used(hero.troops) == 24 and Movement.leadership_used(capital.garrison) == 10,
        "opening containers use 24 and 10 leadership")
    var opening := faction.duplicate(true)
    check(not game.transfer_at_capital(2, "spearmen", 1, true)
        and not game.transfer_at_capital(1, "spearmen", 0, true)
        and not game.transfer_at_capital(1, "spearmen", 11, true)
        and not game.transfer_at_capital(1, "unknown", 1, true)
        and faction == opening, "invalid and inactive transfers are atomic")
    check(game.transfer_at_capital(1, "spearmen", 10, true) and capital.garrison.is_empty()
        and Movement.leadership_used(hero.troops) == 34, "withdrawing the entire garrison is legal")
    check(faction.gold == opening.gold and capital.production.spearmen == opening.capital.production.spearmen,
        "transfers leave gold and recruitment reserves untouched")
    check(game.transfer_at_capital(1, "archers", 8, false)
        and not game.transfer_at_capital(1, "spearmen", 18, false)
        and hero.troops.spearmen == 18 and capital.garrison == {"archers": 8},
        "a garrison capacity failure leaves the requested troops in the army")
    var calibrated := {"spearmen": 30, "archers": 8}
    check(Movement.leadership_used(calibrated) == 46, "maximum opening army uses 46 leadership")
    hero.troops = {"spearmen": 59}
    check(not game.transfer_at_capital(1, "archers", 1, true) and hero.troops.spearmen == 59
        and capital.garrison.archers == 8, "army refuses transfers above its leadership limit")
    hero.troops = {"spearmen": 8}
    capital.garrison = {}
    game.move_direction(1, Vector2i.RIGHT)
    check(not game.transfer_at_capital(1, "spearmen", 8, false) and capital.garrison.is_empty(),
        "troops cannot be sent to the garrison remotely")
    game.move_direction(1, Vector2i.LEFT)
    check(game.movement_left(1) == 28, "moving out and back consumes 1 MP")
    check(game.transfer_at_capital(1, "spearmen", 8, false) and hero.troops.is_empty()
        and game.movement_left(1) == 42, "lone Warlord retains the spent fraction with its 12 MP allowance")
    check(game.transfer_at_capital(1, "spearmen", 8, true) and capital.garrison.is_empty()
        and game.movement_left(1) == 28, "reattaching troops restores zero movement")
    var approach: Vector2i = capital.tile + Vector2i.RIGHT
    game.terrain[approach] = Terrain.GRASSLAND
    game.move_direction(1, Vector2i.RIGHT)
    game.move_direction(1, Vector2i.LEFT)
    game.terrain[approach] = Terrain.ROAD
    check(game.movement_left(1) == 22 and game.transfer_at_capital(1, "spearmen", 8, false)
        and game.movement_left(1) == 33, "spent fraction is preserved after further ground travel")
    check(game.move_direction(1, Vector2i.RIGHT) and game.movement_left(1) == 31,
        "hero can travel without ordinary troops")
    game.end_turn(1)
    game.end_turn(2)
    check(game.movement_left(1) == 48, "independent hero receives a fresh allowance only on its new turn")
    game.reset(1)
    game.selected_army(1).troops = {"spearmen": 8}
    game.factions[1].capital.garrison = {}
    game.move_direction(1, Vector2i.ONE)
    game.move_direction(1, -Vector2i.ONE)
    check(game.movement_left(1) == 23 and game.transfer_at_capital(1, "spearmen", 8, false)
        and game.movement_left(1) == 34 and game.transfer_at_capital(1, "spearmen", 8, true)
        and game.movement_left(1) == 23, "rounded display does not change exact movement carryover")

func _mount_campaign_fixture(instance) -> void:
    root.add_child(instance)
    if instance.start_menu.visible:
        instance._hide_start_menu()
        instance._close_reward()
    elif instance.reward_panel.visible:
        instance._close_reward()

## Presses a control of the start menu's current page by name.
func _press_start_menu(instance, control_name: String) -> void:
    instance.start_menu.find_child(control_name, true, false).pressed.emit()

func _new_main_scene(introduction := false):
    var instance = load("res://scenes/main.tscn").instantiate()
    instance.campaign_path = "user://test-main-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = introduction
    return instance

func _confirm_end_turn_warning(instance) -> void:
    var confirm: Button = instance.reward_choices.find_child("EndTurnConfirm", true, false)
    if instance.reward_panel.visible and confirm != null:
        confirm.pressed.emit()

func _test_main_scene() -> void:
    var scene = load("res://scenes/main.tscn")
    check(scene is PackedScene, "main scene loads")
    if not scene is PackedScene:
        return
    var main_scene_prior_size := root.size
    root.size = Vector2i(390, 844)
    var instance = scene.instantiate()
    instance.campaign_path = "user://test-main-%d.save" % Time.get_ticks_usec()
    instance.show_campaign_introduction = false
    _mount_campaign_fixture(instance)
    await process_frame
    await process_frame
    var end_button: Button = instance.find_child("EndTurn", true, false)
    check(instance.player_label.text == "Player 1 · Blue Kingdom" and instance.day_label.text == "Day 1",
        "UI starts with the Human faction on Day 1")
    check(instance.gold_label.is_visible_in_tree() and instance.gold_label.text == "400",
        "the campaign map shows the active faction treasury")
    instance.troop_button.pressed.emit()
    check(instance.troop_panel.visible and not instance.board.is_visible_in_tree(),
        "capital controls open in place of the map")
    instance.troop_panel.troop_option.select(1)
    instance.troop_panel.quantity.value = 10
    instance.troop_panel.find_child("ToArmy", true, false).pressed.emit()
    check(instance.troop_panel.summary.text.contains("Garrison 0 / 30")
        and instance.state.selected_army(1).troops.spearmen == 18,
        "capital controls can empty the garrison and display the updated leadership")
    instance.troop_panel.quantity.value = 1
    instance.troop_panel.disband_button.pressed.emit()
    var dialog: ConfirmationDialog = instance.troop_panel.confirmation
    check(dialog.visible and instance.state.selected_army(1).troops.spearmen == 18,
        "requesting a disband opens confirmation without removing troops")
    dialog.canceled.emit()
    dialog.hide()
    check(instance.troop_panel.pending_disband.is_empty()
        and instance.state.selected_army(1).troops.spearmen == 18, "cancel preserves the army")
    instance.troop_panel.disband_button.pressed.emit()
    instance.troop_panel.quantity.value = 2
    dialog.confirmed.emit()
    dialog.hide()
    check(instance.state.selected_army(1).troops.spearmen == 17,
        "confirming disbands the quantity quoted in the dialog")
    instance.troop_panel.find_child("TroopDone", true, false).pressed.emit()
    check(instance.board.is_visible_in_tree() and not instance.troop_panel.visible,
        "Done returns to the board")
    var board = instance.board
    var overview_cell: float = board._overview_cell_size()
    _click_tile(board, Vector2i(4, 4))
    check(board.selected and board.reachable.has(Vector2i(5, 4)),
        "tapping the Human marker selects it and highlights destinations")
    var focused_cell: float = board._cell_size()
    # The view is clamped to the map (#474), so a hero near an edge sits off-centre but fully on screen.
    var hero_rect := Rect2(board._origin(focused_cell) + Vector2(4, 4) * focused_cell, Vector2.ONE * focused_cell)
    check(focused_cell > overview_cell and instance.movement_meter.visible
        and instance.movement_meter.value == instance.movement_meter.max_value
        and Rect2(Vector2.ZERO, board.size).encloses(hero_rect),
        "selecting a hero centers and zooms the terrain and displays the full movement meter")
    instance.map_view_button.pressed.emit()
    check(board.selected and board._cell_size() == overview_cell and not instance.dial.visible,
        "players can see the whole map and plan routes while keeping the hero selected")
    instance.map_view_button.pressed.emit()
    var before_preview: Dictionary = instance.state.snapshot()
    _click_tile(board, Vector2i(5, 5))
    check(instance.state.snapshot() == before_preview and instance.follow_button.visible
        and board.preview.path.back() == Vector2i(5, 5),
        "first tap plots a reachable destination without changing campaign state")
    _click_tile(board, Vector2i(5, 4))
    check(instance.state.snapshot() == before_preview and board.preview.path.back() == Vector2i(5, 4),
        "tapping another destination replaces the route without moving")
    _click_tile(board, Vector2i(5, 4))
    check(instance.state.selected_army(1).tile == Vector2i(5, 4) and instance.movement_label.text == "7.5 / 8 MP"
        and instance.movement_meter.value < instance.movement_meter.max_value and board.preview.is_empty(),
        "tapping the same destination again moves and updates the displayed allowance")
    _click_tile(board, Vector2i(5, 4))
    check(instance.troop_button.text == "Manage Army", "traveling army can open troop management")
    instance.troop_button.pressed.emit()
    check(not instance.troop_panel.to_army.visible and not instance.troop_panel.to_garrison.visible,
        "traveling army has no remote garrison transfers")
    instance.troop_panel.find_child("TroopDone", true, false).pressed.emit()
    instance.first_player_option.select(1)
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewCampaign", false, false).pressed.emit()
    check(instance.player_label.text == "Player 2 · Orange Kingdom" and instance.day_label.text == "Day 1",
        "UI can start the Orange faction first on reset")
    check(not board.selected and board.reachable.is_empty(), "reset clears selection and destinations")
    _click_tile(board, Vector2i(19, 19))
    instance.direction_buttons[Vector2i.LEFT].pressed.emit()
    check(instance.state.selected_army(2).tile == Vector2i(18, 19),
        "the selected Warlord moves one step using the direction dial")
    instance.state.selected_army(2).movement_spent = Vector2i(15, 16)
    instance._refresh()
    _click_tile(board, Vector2i(16, 19))
    check(instance.follow_button.visible and board.preview.get("stops", []).size() == 2,
        "tapping a known tile beyond this turn displays a multi-day preview")
    instance.state.selected_army(2).movement_spent = Vector2i(16, 16)
    instance._refresh()
    var before_spent_preview: Dictionary = instance.state.snapshot()
    _click_tile(board, Vector2i(16, 19))
    check(instance.state.snapshot() == before_spent_preview and instance.follow_button.disabled
        and not board.preview.is_empty(),
        "confirming a route without enough movement keeps the preview and campaign state")
    instance.state.factions[1].gold = 1234
    end_button.pressed.emit()
    _confirm_end_turn_warning(instance)
    check(instance.handoff.visible and not board.is_visible_in_tree()
        and not instance.first_player_option.is_visible_in_tree() and not instance.gold_label.is_visible_in_tree(),
        "handoff hides the board and faction controls before Ready")
    _click_tile(board, Vector2i(4, 4))
    check(not board.selected and board.reachable.is_empty() and board.preview.is_empty(),
        "handoff clears selection and routes and blocks map input")
    instance.ready_button.pressed.emit()
    check(instance.player_label.text == "Player 1 · Blue Kingdom" and instance.day_label.text == "Day 1",
        "Ready hands off to the Human faction")
    check(instance.new_day_report.visible and not instance.board_and_controls.visible,
        "Ready presents the mandatory incoming-faction daily report")
    instance.new_day_report.done.pressed.emit()
    check(instance.gold_label.is_visible_in_tree()
        and instance.gold_label.text == str(instance.state.factions[1].gold)
        and instance.state.factions[1].gold != instance.state.factions[2].gold,
        "Ready reveals the incoming faction's treasury after income")
    var orc_gold: int = instance.state.factions[2].gold
    end_button.pressed.emit()
    _confirm_end_turn_warning(instance)
    var orc_income: int = instance.state.daily_income(2)
    instance.ready_button.pressed.emit()
    check(instance.player_label.text == "Player 2 · Orange Kingdom" and instance.day_label.text == "Day 2",
        "UI shows the next day with the Orange faction first")
    if instance.new_day_report.visible:
        instance.new_day_report.done.pressed.emit()
    check(orc_income > 0 and instance.gold_label.text == str(orc_gold + orc_income),
        "the map shows the Orange balance after the next day's income")
    instance.free()
    root.size = main_scene_prior_size

func _test_disbanding() -> void:
    var game = GameState.new()
    var faction: Dictionary = game.factions[1]
    var army: Dictionary = game.selected_army(1).troops
    check(not game.disband_troops(2, "spearmen", 1) and not game.disband_troops(1, "spearmen", 0)
        and not game.disband_troops(1, "spearmen", 9) and army == {"spearmen": 8, "archers": 8},
        "invalid disband commands leave both armies intact")
    game.move_direction(1, Vector2i.RIGHT)
    game.move_direction(1, Vector2i.LEFT)
    check(game.transfer_at_capital(1, "archers", 8, false)
        and game.transfer_at_capital(1, "spearmen", 4, false)
        and not game.transfer_at_capital(1, "spearmen", 4, false),
        "opening troops fill garrison with four spearmen remaining")
    check(game.disband_troops(1, "spearmen", 4) and army.is_empty()
        and game.selected_army(1).heroes[0].level == 1 and faction.gold == 400
        and faction.capital.production.spearmen.reserve == 12
        and faction.capital.garrison == {"spearmen": 14, "archers": 8},
        "disbanding removes only the selected army troops and grants no rewards")
    check(game.movement_left(1) == 42 and game.move_direction(1, Vector2i.RIGHT),
        "disbanding preserves the movement fraction and the lone hero can travel")
    var hero: Dictionary = game.selected_army(1)
    hero.troops = {"giant_eagles": 2}
    for terrain: int in [Terrain.WATER, Terrain.MOUNTAINS]:
        game.terrain[hero.tile] = terrain
        hero.troops.giant_eagles = 2
        check(game.disband_troops(1, "giant_eagles", 1)
            and not game.disband_troops(1, "giant_eagles", 1) and hero.troops.giant_eagles == 1,
            "last flyer cannot be disbanded above %s" % Terrain.keys()[terrain])
    game.terrain[hero.tile] = Terrain.GRASSLAND
    check(game.disband_troops(1, "giant_eagles", 1) and hero.troops.is_empty(),
        "the last flyer can be disbanded on passable terrain away from the capital")

func _test_multiple_armies() -> void:
    var game = GameState.new()
    var second_tile := Vector2i(5, 4)
    var third_tile := Vector2i(7, 4)
    var second := Scenario.create_warlord_army(3, second_tile, {"spearmen": 2})
    second.heroes[0].level = 4
    second.movement_spent = Vector2i(1, 2)
    check(game.add_scenario_army(1, second) and game.add_scenario_army(1,
        Scenario.create_warlord_army(4, third_tile, {})), "faction can field three hero-led armies")
    check(not game.add_scenario_army(1, Scenario.create_warlord_army(5, Vector2i(8, 4), {}))
        and not game.add_scenario_army(2, Scenario.create_warlord_army(3, Vector2i(18, 19), {})),
        "fourth hero and duplicate hero identities are rejected")
    var troops_only := Scenario.create_warlord_army(6, Vector2i(18, 19), {"spearmen": 1})
    troops_only.heroes.clear()
    check(not game.add_scenario_army(2, troops_only), "ordinary troops cannot form a mobile army alone")
    check(game.tile_visibility(1, Vector2i(10, 4)) == Visibility.VISIBLE
        and game.tile_visibility(2, Vector2i(10, 4)) == Visibility.UNEXPLORED,
        "all friendly armies contribute to faction scouting")
    var second_id: int = game.army_id_at(1, second_tile)
    var third_id: int = game.army_id_at(1, third_tile)
    check(not game.select_army(2, second_id), "a player cannot select the other player's army")
    check(game.select_army(1, third_id) and game.move_direction(1, Vector2i.RIGHT)
        and game.selected_army(1).tile == Vector2i(8, 4) and game.factions[1].armies[1].tile == Vector2i(4, 4),
        "selected independent hero moves without relocating the other armies")
    game.select_army(1, 1)
    check(game.merge_with_army(1, second_id), "adjacent friendly armies can merge")
    var merged: Dictionary = game.selected_army(1)
    check(merged.heroes.size() == 2 and merged.heroes[0].id == 3 and merged.heroes[0].level == 4
        and merged.troops == {"spearmen": 10, "archers": 8} and game.leadership(merged) == 120
        and merged.movement_spent == Vector2i(1, 2),
        "merge preserves members and troops and adopts the greatest spent fraction")
    check(merged.combined_number == 1 and game.army_display_name(1, second_id, 1) == "Army 1",
        "merging single heroes assigns the lowest combined army number")
    var before: Dictionary = merged.duplicate(true)
    check(not game.split_army(1, 1, {"spearmen": 11}, Vector2i(5, 5))
        and not game.split_army(1, 1, {}, Vector2i(8, 4)) and merged == before,
        "invalid split leaves the army intact")
    var destination := Vector2i(5, 5)
    check(game.split_army(1, 1, {"spearmen": 4}, destination), "one hero can depart with assigned troops")
    var detached: Dictionary = game.factions[1].armies[game.army_id_at(1, destination)]
    check(detached.heroes[0].id == 1 and detached.troops == {"spearmen": 4}
        and detached.movement_spent == Vector2i(5, 8) and merged.movement_spent == Vector2i(1, 2)
        and merged.troops == {"spearmen": 6, "archers": 8},
        "split conserves troops and charges the departing army for its step")
    check(not merged.has("combined_number") and not detached.has("combined_number"),
        "splitting a pair releases the combined army number")
    game.end_turn(1)
    game.end_turn(2)
    check(detached.movement_spent == Vector2i(0, 1) and merged.movement_spent == Vector2i(0, 1),
        "all of a faction's armies recover movement at the start of its turn")

func _test_adjacent_army_transfer() -> void:
    var game := GameState.new(1, 42, GameState.STANDARD)
    var source := game.selected_army(1)
    source.heroes.append(GameState.Heroes.create(100, "Warden", "A"))
    source.heroes.append(GameState.Heroes.create(101, "Ranger", "B"))
    game._ensure_army_number(1, source)
    source.troops = {"spearmen": 8}
    source.troop_origins = {"spearmen": {"Human": 4, "Orc": 4}}
    source.movement_spent = Vector2i(3, 4)
    var target_tile: Vector2i = source.tile + Vector2i.RIGHT
    var target := Scenario.create_warlord_army(102, target_tile, {})
    target.heroes.append(GameState.Heroes.create(103, "Ranger", "C"))
    target.heroes.append(GameState.Heroes.create(104, "Warden", "D"))
    check(game.add_scenario_army(1, target), "the Standard fixture has two full hero stacks")
    var target_id := game.army_id_at(1, target_tile)
    var source_tile: Vector2i = source.tile
    var source_id := game.army_id_at(1, source_tile)
    var before := game.snapshot()
    check(game.adjacent_transfer_armies(1) == [target_id]
        and not game.transfer_to_army(2, target_id, "spearmen", 1)
        and not game.transfer_to_army(1, source_id, "spearmen", 1)
        and not game.transfer_to_army(1, target_id, "spearmen", 0)
        and not game.transfer_to_army(1, target_id, "spearmen", 9)
        and not game.merge_with_army(1, target_id) and game.snapshot() == before,
        "invalid handoffs are atomic and the three-hero merger restriction still applies")
    target = game.factions[1].armies[target_id]
    check(game.transfer_to_army(1, target_id, "spearmen", 4)
        and game.army_origins(source) == {"spearmen": {"Human": 2, "Orc": 2}}
        and game.army_origins(target) == {"spearmen": {"Human": 2, "Orc": 2}}
        and source.troops == {"spearmen": 4} and target.troops == {"spearmen": 4}
        and source.tile == source_tile and target.tile == target_tile
        and source.heroes.size() == 3 and target.heroes.size() == 3
        and source.movement_spent == Vector2i(3, 4) and target.movement_spent == Vector2i(3, 4),
        "adjacent armies hand off proportional origins without relocating, merging, or refreshing movement")

    var path := "user://army-transfer-%d.save" % Time.get_ticks_usec()
    var written := CampaignSave.write(game, false, path)
    var restored := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check(written == OK and restored.error == OK and restored.state.snapshot() == game.snapshot(),
        "save and reload preserves both troop pools, origins and inherited spent movement")

    target.troops = {"spearmen": game.leadership(target)}
    before = game.snapshot()
    check(not game.transfer_to_army(1, target_id, "spearmen", 1) and game.snapshot() == before,
        "the receiving leadership limit prevents an overcapacity handoff")
    target.tile += Vector2i.RIGHT
    check(not game.adjacent_transfer_armies(1).has(target_id)
        and not game.transfer_to_army(1, target_id, "spearmen", 1), "remote troop handoffs are unavailable")
    source.tile = source_tile + Vector2i.RIGHT * 2
    target.tile = source.tile + Vector2i.ONE
    game.terrain[source.tile + Vector2i.RIGHT] = Terrain.WATER
    game.terrain[source.tile + Vector2i.DOWN] = Terrain.MOUNTAINS
    check(not game.adjacent_transfer_armies(1).has(target_id), "ground armies cannot hand off across a blocked corner")
    source.tile = source_tile
    target.tile = target_tile
    target.troops = {"giant_eagles": 1}
    game.terrain[target_tile] = Terrain.GRASSLAND
    game.terrain[source_tile] = Terrain.WATER
    source.troops = {"giant_eagles": 2}
    check(not game.transfer_to_army(1, target_id, "giant_eagles", 2)
        and game.transfer_to_army(1, target_id, "giant_eagles", 1)
        and source.troops.giant_eagles == 1 and target.troops.giant_eagles == 2,
        "airborne donors retain a flyer when giving troops to an adjacent friendly army")

func _test_adjacent_army_transfer_scene() -> void:
    var previous_size := root.size
    root.size = Vector2i(390, 664)
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var source := game.selected_army(1)
    var original_archers: int = source.troops.get("archers", 0)
    var allied_tile: Vector2i = source.tile + Vector2i.RIGHT
    var ally := Scenario.create_warlord_army(3, allied_tile, {})
    var added := game.add_scenario_army(1, ally)
    source.heroes.front().backpack.append("steel_blade")
    instance.troop_button.pressed.emit()
    var panel = instance.troop_panel
    var allied_id := game.army_id_at(1, allied_tile)
    check(added and panel.visible and panel.to_ally.visible and panel.ally_option.get_selected_id() == allied_id,
        "Manage Army exposes the adjacent friendly recipient and the To Ally action")
    await process_frame
    await process_frame
    check(panel.to_ally.is_visible_in_tree() and panel.ally_option.is_visible_in_tree()
        and panel.to_ally.size.y >= 44 and panel.ally_option.size.y >= 44,
        "portrait shows both the recipient and transfer controls at touch size")
    check(panel.meet_ally.is_visible_in_tree() and panel.meet_ally.size.y >= 44,
        "portrait keeps the shared meeting entry touch-sized beside direct transfer")
    panel.meet_ally.pressed.emit()
    check(instance.meeting_panel.visible and instance.meeting_panel.fixture.meeting.can_meet
        and instance.meeting_panel.fixture.actor.id == game.army_id_at(1, source.tile)
        and instance.meeting_panel.fixture.target.id == allied_id,
        "shared exchange opens from the adjacent army using the authoritative meeting preview")
    var origins: Dictionary = game.army_origins(source)
    var archer_count: int = origins.get("archers", {}).get("Human", 0)
    check(instance.meeting_panel.fixture.exchange.transfers.any(
        func(row: Dictionary) -> bool: return row.type == "archers" and row.origin == "Human" and row.maximum == archer_count),
        "shared exchange exposes fixture quantities with troop origin preserved")
    instance.meeting_panel.canceled.emit()
    check(panel.visible and not instance.meeting_panel.visible,
        "cancel returns from shared exchange to troop management")
    if added:
        var target: Dictionary = game.factions[1].armies[allied_id]
        panel.meet_ally.pressed.emit()
        var exchange = instance.meeting_panel
        var blade_transfer: Button
        for action: Button in exchange.artifact_rows.find_children("*", "Button", true, false):
            if action.text == "Transfer":
                blade_transfer = action
                break
        if blade_transfer != null:
            blade_transfer.pressed.emit()
        check(blade_transfer != null and not source.heroes.front().backpack.has("steel_blade")
            and target.heroes.front().backpack.has("steel_blade"),
            "shared artifact exchange previews and commits a backpack transfer through the engine")
        var actor_input := -1
        var actor_row := 0
        for transfer: Dictionary in exchange.fixture.exchange.transfers:
            if transfer.from_side == "actor":
                if transfer.type == "archers" and transfer.origin == "Human":
                    actor_input = actor_row
                    break
                actor_row += 1
        if actor_input >= 0:
            exchange.quantity_inputs[actor_input].value = 1
        check(actor_input >= 0 and not exchange.confirm_exchange.disabled,
            "shared exchange previews an origin-aware actor-to-target batch with the engine")
        if actor_input >= 0 and not exchange.confirm_exchange.disabled:
            exchange.confirm_exchange.pressed.emit()
        check(source.troops.archers == original_archers - 1 and target.troops.get("archers", 0) == 1
            and game.army_origins(target).get("archers", {}).get("Human", 0) == 1,
            "engine preview and commit move the selected troop and preserve its Human origin: source=%s target=%s origins=%s meeting_visible=%s" % [source.troops, target.troops, game.army_origins(target), exchange.visible])
        panel.meet_ally.pressed.emit()
        exchange = instance.meeting_panel
        exchange._select_side("target")
        var target_input := -1
        var target_row := 0
        for transfer: Dictionary in exchange.fixture.exchange.transfers:
            if transfer.from_side == "target":
                if transfer.type == "archers" and transfer.origin == "Human":
                    target_input = target_row
                    break
                target_row += 1
        if target_input >= 0:
            exchange.quantity_inputs[target_input].value = 1
        check(target_input >= 0 and not exchange.confirm_exchange.disabled,
            "shared exchange previews a separately directed target-to-actor batch")
        if target_input >= 0 and not exchange.confirm_exchange.disabled:
            exchange.confirm_exchange.pressed.emit()
        check(source.troops.archers == original_archers and target.troops.get("archers", 0) == 0,
            "target-to-actor commit restores the original composition without merging: source=%s target=%s origins=%s" % [source.troops, target.troops, game.army_origins(target)])
        panel.quantity.value = 2
        panel.to_ally.pressed.emit()
        check(target.troops == {"archers": 2} and source.troops.archers == 6 and panel.feedback.text == "Troops transferred.",
            "To Ally gives the selected troop and quantity without merging armies")
    instance.free()
    root.size = previous_size

func _touch_press() -> InputEventScreenTouch:
    var press := InputEventScreenTouch.new()
    press.pressed = true
    return press

func _test_settlement_visiting_hero_tabs_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var army: Dictionary = game.selected_army(1)
    var second: Dictionary = GameState.Heroes.create(71, "Warden", "Mira")
    second.level = 10
    second.equipment = {"boots": "boots_of_the_windwalker"}
    army.heroes.append(second)
    army.heroes.append(GameState.Heroes.create(72, "Ranger", "Rowan"))
    var shared_troops: Dictionary = army.troops.duplicate(true)
    var panel = instance.settlement_management
    panel.open(game, game.factions[1].capital.tile)
    var tabs = panel.hero_tabs
    check(tabs.visible and tabs.tabs.get_child_count() == 3, "settlement exposes three visiting hero tabs")
    # #529: a Human hero visiting an Orc-cultured settlement keeps the Human portrait row.
    game.factions[1].capital.civilization = "Orc"
    panel._refresh()
    var visiting_icon: Texture2D = tabs.tabs.get_child(0).icon
    var human_busts: Array = ArtAssets.HERO_CLASSES.map(func(hero_class: String) -> Texture2D:
        return ArtAssets.hero_portrait({"class": hero_class}, "Human"))
    check(game.factions[1].civilization == "Human" and visiting_icon != null and visiting_icon in human_busts,
        "a Human hero in an Orc-cultured settlement keeps the Human portrait")
    game.factions[1].capital.civilization = "Human"
    panel._refresh()
    tabs.tabs.get_child(1).pressed.emit()
    check(tabs.details.text.contains("Mira") and tabs.details.text.contains("Sentinel")
        and tabs.details.text.contains("Boots of the Windwalker"), "selected visiting hero shows personal details and equipment")
    panel._refresh()
    check(tabs.selected_id == 71 and army.troops == shared_troops, "refresh preserves hero selection and the shared troop roster")
    tabs.tabs.get_child(2).pressed.emit()
    check(tabs.details.text.contains("Rowan") and not tabs.details.text.contains("Boots of the Windwalker"),
        "hero tabs keep equipment specific to the selected hero")
    # A card tap opens and closes the full sheet even when a lone visitor leaves no tab row (review finding).
    tabs._card_input(_touch_press())
    check(tabs.details.visible, "tapping the visiting hero card opens the full hero sheet")
    tabs._card_input(_touch_press())
    check(not tabs.details.visible, "tapping the card again closes the sheet")
    # Opened from the tab strip, Build offers the building cards; arriving from a plot opens that building's details.
    panel.tabs.current_tab = 2
    check(panel.build_tab.is_visible_in_tree() and not panel.scene.visible and not panel.building_sheet.visible,
        "the Build tab opened directly shows the building cards in place of the hidden castle")
    panel.tabs.current_tab = 0
    panel._building_tapped("Market")
    check(panel.tabs.current_tab == 2 and panel.building_sheet.visible and panel.building_sheet.building == "Market"
        and not game.factions[1].capital.has("pending_construction"),
        "choosing a plot on the castle opens that building's details and starts nothing")
    panel.close_building()
    panel.tabs.current_tab = 0
    check(panel.slots.army_slots.get_children().all(func(tile): return not tile.empty_slot or tile.disabled),
        "empty stack slots stay disabled whether or not transfers are available")
    army.tile = Vector2i(-1, -1)
    panel._refresh()
    check(tabs.tabs.get_child_count() == 0 and tabs.details.text.contains("No visiting heroes"),
        "a remote settlement does not expose the selected army's heroes")
    instance.free()

func _test_settlement_slot_transfer_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance.troop_button.pressed.emit()
    var panel = instance.troop_panel
    var slots = panel.settlement_slots
    var game = instance.state
    var army: Dictionary = game.selected_army(1)
    var garrison: Dictionary = game.factions[1].capital.garrison
    var before_army: int = army.troops.spearmen
    var before_garrison: int = garrison.spearmen
    check(slots.visible and slots.army_destination.disabled and slots.garrison_destination.disabled,
        "settlement roster requires a source before choosing a destination")
    var source: Button = slots.garrison_slots.get_child(0)
    source.pressed.emit()
    check(not slots.army_destination.disabled and slots.garrison_destination.disabled,
        "selecting a garrison troop enables the army destination")
    var drag := {"kind": "settlement_troop", "troop": "spearmen", "from_army": false}
    check(slots._can_drop(Vector2.ZERO, drag, true) and not slots._can_drop(Vector2.ZERO, drag, false)
        and not slots._can_drop(Vector2.ZERO, {"kind": "other"}, true), "drag accepts only the opposite settlement destination")
    panel.quantity.max_value = 99  # the picker normally caps at the source stack; lift it to exercise the engine message
    panel.quantity.value = before_garrison + 1
    slots._drop(Vector2.ZERO, drag, true)
    check(army.troops.spearmen == before_army and garrison.spearmen == before_garrison
        and slots.hint.text.contains("Only 10 available"), "invalid slot transfer preserves both rosters and reports why")
    panel.quantity.value = 2
    slots._drop(Vector2.ZERO, drag, true)
    check(army.troops.spearmen == before_army + 2 and garrison.spearmen == before_garrison - 2
        and slots.selected_troop.is_empty(), "drag transfer moves the chosen quantity and clears the source")
    army.troop_origins.spearmen = {"Human": 5, "Orc": 5}
    game.factions[1].capital.garrison_origins.spearmen = {"Orc": before_garrison - 2}
    panel._refresh()
    var mixed: Button
    for button: Button in slots.army_slots.get_children():
        if button.get_meta("troop") == "spearmen":
            mixed = button
    var orc: Button = slots.garrison_slots.get_child(0)
    var orc_portrait: Texture2D = orc.portrait
    check(mixed != null and mixed.portrait != null and mixed.text.contains("Human 5") and mixed.text.contains("Orc 5")
        and orc.text.contains("Orc Spearmen") and orc_portrait == ArtAssets.troop_portrait("spearmen", "Orc")
        and orc_portrait != ArtAssets.troop_portrait("spearmen", "Human"),
        "mixed troops show their cohorts with the majority-origin portrait and Orc troops use Orc artwork in a Human capital")
    mixed.pressed.emit()
    panel.quantity.value = 1
    slots.garrison_destination.pressed.emit()
    check(game.army_origins(army).spearmen == {"Human": 4, "Orc": 5}
        and game.garrison_origins(game.factions[1].capital).spearmen == {"Human": 1, "Orc": 8},
        "slot transfer preserves engine-apportioned mixed origin counts")
    # Move-all empties the source stack (its tile disappears) and merging into an existing stack adds to it.
    var troop_before: int = army.troops.spearmen + garrison.spearmen
    var garrison_stack: int = garrison.spearmen
    slots.garrison_slots.get_child(0).pressed.emit()
    panel.quantity.value = garrison_stack
    slots.army_destination.pressed.emit()
    check(not garrison.has("spearmen") and army.troops.spearmen + 0 == troop_before
        and slots.garrison_slots.get_children().all(func(tile): return not tile.has_meta("troop") or tile.get_meta("troop") != "spearmen"),
        "move-all empties the garrison stack, merges into the army stack and removes its tile")
    instance.free()

func _test_settlement_tavern_notice() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    _advance_to_day(game, 2)
    var city: Dictionary = game.factions[1].capital
    instance._refresh()
    instance._open_kingdom()
    instance.kingdom_overview.open_settlement(game, city.tile)
    instance.kingdom_overview.action.pressed.emit()
    var managed = instance.settlement_management
    await process_frame
    var price: int = game.tavern_status(1, city.tile).price
    game.factions[1].gold = price - 1
    managed._refresh()
    check(managed.hire_offer.visible and managed.hire_offer.text.contains("Need 1g more"), "City shows hire shortfall")
    game.factions[1].gold = price
    managed._refresh()
    check(managed.hire_offer.text.contains("%dg · Can hire" % price), "Exact gold permits hire")
    managed.hire_offer.pressed.emit()
    await process_frame
    check(managed.tavern_view.visible and not managed.tavern_view.recruit_button.disabled,
        "the settlement Tavern tab offers a hire")
    var second: Dictionary = game.tavern_status(1, city.tile).candidates[1]
    managed.tavern_view.option.select(1)
    managed.tabs.current_tab = 0
    await process_frame
    check(managed.hire_offer.text.contains(second.name), "City displays the selected candidate")
    managed.hire_offer.pressed.emit()
    await process_frame
    check(managed.tavern_view.option.get_selected_id() == second.id, "City offer opens the advertised hire")
    managed.tavern_view.recruit_button.pressed.emit()
    await process_frame
    check(managed.tavern_view.summary.text.contains("available immediately"),
        "the settlement Tavern tab keeps the immediate hire notice after its refresh")
    instance.free()

func _test_settlement_management_engine_scene() -> void:
    var Panel = preload("res://scripts/ui/settlement_management.gd")
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var city: Dictionary = game.factions[1].capital
    var army: Dictionary = game.selected_army(1)
    instance._open_kingdom()
    instance.kingdom_overview.open_settlement(game, city.tile)
    instance.kingdom_overview.action.pressed.emit()
    var managed = instance.settlement_management
    await process_frame
    await process_frame
    check(managed.visible and managed.gate == city.tile and not instance.board.is_visible_in_tree(),
        "Kingdom action opens full-screen management for the selected settlement")
    check(managed.roster_carousel.get_parent() == managed.body and not managed.roster_carousel.visible,
        "the city screen keeps hero and city switching on the map ribbons, as in the mockup")
    city["turn_updates"] = {"restocked": PackedStringArray(["spearmen"])}
    var annex: Dictionary = game.factions[2].capital
    annex.owner = 1
    var annex_before: Dictionary = game.actions.city_opportunity_state(game, 1, annex)
    managed._refresh()
    var initial_opportunities: Dictionary = game.actions.city_opportunity_state(game, 1, city)
    var day_before_dismissal: int = game.day
    check(not initial_opportunities.get("actionable", []).is_empty()
        and managed.dismiss_available and not managed.dismiss_opportunities.disabled
        and managed.opportunity_details.text.contains("Restocked"),
        "selected settlement exposes actionable categories and advisory turn updates")
    managed.dismiss_opportunities.pressed.emit()
    var dismissed_opportunities: Dictionary = game.actions.city_opportunity_state(game, 1, city)
    var refreshed_city_card: Label = instance.carousel_items.find_child(
        "SettlementOpportunity%d_%d" % [city.tile.x, city.tile.y], true, false)
    check(game.day == day_before_dismissal and dismissed_opportunities.actionable.is_empty()
        and managed.gate == city.tile and managed.opportunity_details.text.contains("Restocked")
        and managed.dismiss_opportunities.disabled and refreshed_city_card != null and refreshed_city_card.text == "i"
        and game.actions.city_opportunity_state(game, 1, annex) == annex_before,
        "dismissing selected-city actions advances no turn, preserves advice, and refreshes its carousel cue")
    var away_from_city := game.move_direction(1, Vector2i.RIGHT)
    var returned_to_city := game.move_direction(1, Vector2i.LEFT)
    managed._refresh()
    var reappeared_opportunities: Dictionary = game.actions.city_opportunity_state(game, 1, city)
    check(away_from_city and returned_to_city and game.day == day_before_dismissal
        and reappeared_opportunities.actionable.any(func(key: String) -> bool: return key.begins_with("visitor:")),
        "a new visitor generation reopens only current selected-city actions without advancing the turn")
    managed.tabs.current_tab = 1
    var embedded_recruitment = managed.recruit_tab
    check(embedded_recruitment.is_visible_in_tree() and embedded_recruitment.footer.is_visible_in_tree(),
        "settlement Recruit tab shows its troop rows and purchase summary")
    var gold_before: int = game.factions[1].gold
    var garrison_before: int = city.garrison.spearmen
    var offer: Dictionary = game.preview_recruit_all(1, city.tile, 0)
    embedded_recruitment.recruit_everything.pressed.emit()
    check(embedded_recruitment.quantities == offer.quantities and embedded_recruitment.preview.total_cost == offer.total_cost
        and offer.total_cost > 0 and managed.shell.visible and game.factions[1].gold == gold_before
        and city.garrison.spearmen == garrison_before,
        "Recruit All fills in the engine's authoritative offer for review and spends nothing")
    embedded_recruitment.garrison_button.pressed.emit()
    check(managed.shell.visible and managed.tabs.current_tab == 1 and embedded_recruitment.recruit_selected.disabled
        and game.selected_army(1).tile == army.tile and game.factions[1].gold == gold_before,
        "clearing the Recruit All selection preserves the settlement tab, selected army and treasury")
    embedded_recruitment.rows["spearmen"].plus.pressed.emit()
    embedded_recruitment.recruit_selected.pressed.emit()
    check(managed.shell.visible and managed.tabs.current_tab == 1
        and game.factions[1].gold == gold_before - 10 and city.garrison.spearmen == garrison_before + 1,
        "Recruit Selected commits an authoritative purchase and stays on the same city tab")
    managed.finished.emit()
    check(instance.kingdom_overview.visible
        and instance.kingdom_overview.targets.get_selected_metadata().tile == city.tile,
        "closing city management returns to the same Kingdom city")
    var panel = Panel.new()
    instance.add_child(panel)
    await process_frame
    var before_army: int = army.troops.spearmen
    var before_city: int = city.garrison.spearmen
    panel.open(game, city.tile)
    panel.quantity.value = 2
    panel._preview_transfer("spearmen", true)
    check(not panel.confirm.disabled and army.troops.spearmen == before_army
        and city.garrison.spearmen == before_city,
        "settlement transfer preview does not mutate visitor or garrison")
    panel._navigate(1)
    panel.discard_dialog.canceled.emit()
    check(panel.gate == city.tile and not panel.confirm.disabled,
        "canceling city navigation keeps its unconfirmed transfer preview")
    panel._navigate(1)
    panel.discard_dialog.confirmed.emit()
    check(panel.gate == annex.tile and panel.confirm.disabled and panel.tabs.current_tab == 0,
        "confirming city navigation discards preview and preserves the tab")
    panel._navigate(-1)
    panel._preview_transfer("spearmen", true)
    panel.slots._choose_source("spearmen", true, "Spearmen")
    check(panel.slots.selected_from_army and not panel.confirm.disabled and panel.message.text.contains("garrison"),
        "choosing a stack previews its move to the other side at once")
    panel.slots.clear_selection()
    check(panel.confirm.disabled, "clearing the selected stack invalidates the previous preview")
    panel._preview_transfer("spearmen", true)
    panel._confirm_transfer()
    check(army.troops.spearmen == before_army + 2 and city.garrison.spearmen == before_city - 2
        and panel.slots.selected_troop.is_empty(),
        "settlement management commits the explicit authoritative garrison transfer")
    panel._preview_transfer("spearmen", true)
    city.garrison.spearmen -= 1
    panel._confirm_transfer()
    check(panel.message.text.contains("state_changed") and army.troops.spearmen == before_army + 2,
        "settlement management rejects stale transfer without moving troops")
    panel.tabs.current_tab = 1
    check(panel.recruit_tab.is_visible_in_tree() and panel.recruit_tab.footer.is_visible_in_tree(),
        "settlement recruitment tab shows its rows and purchase summary")
    panel.tabs.current_tab = 2
    check(panel.build_tab.is_visible_in_tree() and panel.build_tab.cards.size() == GameState.Construction.BUILDINGS.size(),
        "settlement construction tab offers a card for every building")
    panel.tabs.current_tab = 3
    check(panel.tavern_view.visible or not panel.tab_details.text.is_empty(),
        "settlement Tavern tab shows offers or its empty state")
    panel.tabs.current_tab = 0
    panel.scene.building_selected.emit("Market")
    check(panel.tabs.current_tab == 2 and panel.building_sheet.visible and panel.building_sheet.building == "Market"
        and not panel.summary.visible,
        "tapping a city scene building opens its construction card without the troop summary")
    panel.close_building()
    game.factions[1].gold = 400
    panel._refresh()
    check(panel.scene.status_of("Barracks") == "built" and panel.scene.status_of("Stables") == "locked"
        and panel.scene.status_of("Market") == "available",
        "city scene reflects built, locked and available buildings")
    army.tile = Vector2i(-1, -1)
    panel.tabs.current_tab = 0
    panel._refresh()
    check(panel.slots.garrison_slots.get_child_count() > 0 and not panel.slots.transfer_available,
        "remote garrison remains visible with transfers disabled")
    panel.tabs.current_tab = 1
    city.owner = 2
    panel._refresh()
    check(not panel.recruit_tab.is_visible_in_tree() and not panel.recruit_tab.footer.is_visible_in_tree()
        and panel.summary.text.contains("no longer available"),
        "ownership change hides former recruitment details")
    instance.free()
    var restock_scene = _new_main_scene()
    _mount_campaign_fixture(restock_scene)
    await process_frame
    var restock_game: GameState = restock_scene.state
    var restock_city: Dictionary = restock_game.factions[1].capital
    restock_game.factions[1].gold = 10000
    restock_city.production.spearmen.reserve = 1
    restock_city.production.spearmen.days_remaining = 1
    restock_scene._show_settlement_management(restock_city.tile, false)
    var restock_panel = restock_scene.settlement_management
    restock_panel.dismiss_opportunities.pressed.emit()
    restock_game.day = 2
    restock_game._process_settlement_turns([restock_city])
    restock_panel._refresh()
    var restock_card: Label = restock_scene.carousel_items.find_child(
        "SettlementOpportunity%d_%d" % [restock_city.tile.x, restock_city.tile.y], true, false)
    check(restock_game.actions.city_opportunities(restock_game, 1, restock_city).has("garrison:spearmen")
        and restock_panel.opportunity_details.text.contains("Garrison recruitment")
        and restock_panel.opportunity_details.text.contains("Restocked")
        and not restock_panel.dismiss_opportunities.disabled
        and restock_card != null and restock_card.text.is_valid_int(),
        "production restock reopens recruitment in settlement details and carousel")
    restock_scene.free()
    var responsive = Panel.new()
    root.add_child(responsive)
    responsive.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    await process_frame
    var responsive_game := GameState.new()
    responsive.open(responsive_game, responsive_game.factions[1].capital.tile)
    var prior_size := root.size
    for viewport_size: Vector2i in [Vector2i(320, 568), Vector2i(844, 390), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1280, 720)]:
        root.size = viewport_size
        await process_frame
        await process_frame
        var view := responsive.get_viewport_rect()
        var fits := view.encloses(responsive.get_global_rect()) and view.encloses(responsive.shell.heading.get_global_rect())
        for action: Button in responsive.shell.actions.get_children():
            if action.visible:
                fits = fits and view.encloses(action.get_global_rect()) and action.size.y >= 44
        check(fits, "settlement header and footer stay visible at %s" % viewport_size)
        if viewport_size == Vector2i(390, 844):
            responsive._open_transfer("spearmen", true)
            await process_frame
            check(responsive.slots.rosters.vertical and responsive.slots.army_column.visible
                and responsive.slots.garrison_column.visible and not responsive.slots.side_switch.visible
                and responsive.slots.selected_troop == "spearmen" and responsive.sheet.visible
                and responsive.slots.garrison_column.get_global_rect().end.y <= responsive.slots.army_column.get_global_rect().position.y + 1.0,
                "the Move troops sheet stacks the garrison above the army, both visible, retaining the transfer source")
            responsive._close_sheet()
        responsive.tabs.current_tab = 1
        await process_frame
        var recruitment_fits := view.encloses(responsive.recruit_tab.footer.get_global_rect())
        var recruit = responsive.recruit_tab
        for action: Button in [recruit.recruit_everything, recruit.recruit_selected, recruit.garrison_button, recruit.army_button]:
            if action.is_visible_in_tree():
                recruitment_fits = recruitment_fits and view.encloses(action.get_global_rect()) and action.size.y >= 44
        check(recruitment_fits, "embedded recruitment actions stay visible at %s" % viewport_size)
        for tab in [2, 3]:
            responsive.tabs.current_tab = tab
            await process_frame
            var visible_panel: Control = responsive.build_tab if tab == 2 else responsive.tavern_view
            if visible_panel.visible:
                var rect := visible_panel.get_global_rect()
                check(rect.position.x >= view.position.x and rect.end.x <= view.end.x,
                    "settlement tab %d remains horizontally visible at %s" % [tab, viewport_size])
                if tab == 2:
                    check(visible_panel.size.x >= visible_panel.get_parent_control().size.x - 1.0
                        and visible_panel.get_child(0).get_child_count() > 0,
                        "construction cards use the available settlement width at %s" % viewport_size)
    responsive.queue_free()
    await process_frame
    root.size = prior_size

func _test_settlement_reserve_slots_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance.troop_button.pressed.emit()
    var panel = instance.troop_panel
    var slots = panel.settlement_slots
    var reserve_label: Label = slots.reserves.get_child(0).get_child(1)
    check(slots.reserves_heading.visible and slots.open_recruitment.visible \
        and reserve_label.text.contains("12 in reserve") and reserve_label.text.contains("10 gold each"),
        "unbought troops are shown separately with available quantity and price")
    slots.open_recruitment.pressed.emit()
    check(instance.recruitment_panel.visible and not panel.visible, "reserve control opens the authoritative recruitment panel")
    instance.recruitment_panel.to_garrison.pressed.emit()
    instance.recruitment_panel.done.pressed.emit()
    reserve_label = slots.reserves.get_child(0).get_child(1)
    check(panel.visible and reserve_label.text.contains("11 in reserve") \
        and instance.state.factions[1].capital.garrison.spearmen == 11,
        "returning from a purchase refreshes reserve stock and the garrison independently")
    instance.state.factions[1].capital.occupation_turns = 1
    panel._refresh()
    reserve_label = slots.reserves.get_child(0).get_child(1)
    check(slots.open_recruitment.disabled and slots.reserves_heading.text.contains("paused") \
        and reserve_label.text.contains("11 in reserve"),
        "occupation pauses recruitment while preserving the displayed reserve")
    instance.state.factions[1].capital.production.clear()
    panel._refresh()
    check(not slots.reserves_heading.visible and not slots.open_recruitment.visible and slots.reserves.get_child_count() == 0,
        "a settlement without production does not advertise recruitment")
    instance.free()

func _test_garrison_relay() -> void:
    var game = GameState.new()
    var capital: Dictionary = game.factions[1].capital
    var donor: Dictionary = game.selected_army(1)
    donor.movement_spent = Vector2i(1, 2)
    check(game.transfer_at_capital(1, "spearmen", 2, false), "spent army deposits a garrison batch")
    game.move_direction(1, Vector2i.RIGHT)
    check(game.add_scenario_army(1, Scenario.create_warlord_army(3, capital.tile, {})),
        "second hero can visit the vacated capital")
    game.select_army(1, game.army_id_at(1, capital.tile))
    check(game.transfer_at_capital(1, "spearmen", 10, true) and game.movement_left(1) == 32,
        "original garrison troops can be withdrawn at their full allowance")
    check(game.transfer_at_capital(1, "spearmen", 2, true) and game.movement_left(1) == 16
        and capital.garrison.is_empty(), "garrison relay carries the donor's spent fraction")

func _test_formation_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var home: Vector2i = game.selected_army(1).tile
    var ally_tile := home + Vector2i.RIGHT
    game.add_scenario_army(1, Scenario.create_warlord_army(3, ally_tile, {"spearmen": 2}))
    var ally_id: int = game.army_id_at(1, ally_tile)
    var ally_name: String = game.factions[1].armies[ally_id].heroes[0].name
    var board = instance.board
    Tap.press(instance, home)
    check(not instance.merge_here_button.visible, "the map offers no Merge while the other army stands beside the hero")
    instance.troop_button.pressed.emit()
    check(not instance.troop_panel.merge_button.visible and not instance.troop_panel.split_button.visible,
        "a lone hero beside another army has neither Merge nor Split on the hero screen")
    instance.troop_panel.finished.emit()
    Tap.press(instance, ally_tile)
    check(game.selected_army(1).tile == home and game.army_id_at(1, home) == 1
        and instance.move_hint.text.contains("Tap again to join %s" % ally_name),
        "tapping another own hero previews walking to it and says how to switch instead")
    Tap.press(instance, ally_tile)
    check(game.army_ids_at(1, ally_tile) == ([1, ally_id] as Array[int]) and board.selected,
        "a second tap walks onto the other hero's square")
    await process_frame
    game.selected_army(1).movement_spent = Vector2i(1, 1)
    check(instance._shared_movement_accessible_text(game.selected_army(1)).contains("movement 0.00/")
        and not instance._shared_movement_accessible_text(game.factions[1].armies[ally_id]).contains("movement 0.00/"),
        "armies on one square each report their own movement")
    game.selected_army(1).movement_spent = Vector2i(0, 1)
    check(instance.merge_here_button.is_visible_in_tree() and instance.merge_here_button.size.y >= 48.0
        and instance.map_shell.get_global_rect().encloses(instance.merge_here_button.get_global_rect()),
        "sharing a square shows Merge on the map")
    check(instance.dial_toggle.visible and not board.reachable.is_empty(), "movement stays available beside Merge")
    instance._focus_hero_from_carousel(ally_id, 3)
    check(game.army_id_at(1, ally_tile) == ally_id and instance.merge_here_button.visible,
        "hero cards switch between the armies on one square")
    instance._focus_hero_from_carousel(1, 1)
    var midpoint: Vector2 = board.size / 2.0
    board._adjust_camera(midpoint, midpoint + Vector2(20, 10), 1.5)
    var center: Vector2 = board._view_center
    var zoom: float = board._zoom
    instance.troop_button.pressed.emit()
    check(instance.troop_panel.merge_button.is_visible_in_tree(), "the hero screen offers Merge on a shared square too")
    instance.troop_panel.merge_button.pressed.emit()
    check(game.selected_army(1).heroes.size() == 2 and game.factions[1].armies.keys() == [ally_id]
        and instance.board.is_visible_in_tree() and not instance.merge_here_button.visible,
        "one press on Merge joins the armies")
    check(board.selected and board._view_center == center and board._zoom == zoom,
        "merging retains selection and the manually adjusted camera for the surviving heroes")
    check(game.actions.focus == ally_id, "the action queue follows the resulting army after a merge")
    instance.troop_button.pressed.emit()
    check(instance.troop_panel.split_button.visible, "Split is offered when a second hero can leave")
    instance.troop_panel.split_button.pressed.emit()
    check(instance.split_panel.visible and not instance.board.is_visible_in_tree(),
        "split controls open the hero and troop assignment screen")
    check(instance.split_panel.departing_hero_ids() == [1], "the hero who joined last is ready to leave")
    check(instance.split_panel.quantities.spearmen.value > 0, "the split screen suggests a share of the troops")
    check(instance.split_panel.hero_buttons.values().all(func(button: Button) -> bool: return button.icon != null)
        and instance.split_panel.quantities.spearmen.plus.accessibility_name == "More Spearmen leave",
        "the split screen shows each hero's face and names every troop control")
    instance._split_here([1, ally_id + 100], {})
    check(instance.split_panel.visible and instance.split_panel.feedback.visible
        and instance.split_panel.feedback.text.contains("Cannot split"),
        "a refused split keeps the choices on screen and says why")
    var original_size := root.size
    for size: Vector2i in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]:
        root.size = size
        for frame in 3:
            await process_frame
        check(instance.get_viewport_rect().encloses(instance.split_panel.split_button.get_global_rect()),
            "Split stays on a %dx%d screen" % [size.x, size.y])
    root.size = original_size
    for frame in 3:
        await process_frame
    for troop: String in instance.split_panel.quantities:
        instance.split_panel.quantities[troop].value = 4 if troop == "spearmen" else 0
    instance.split_panel._request_split()
    var ids: Array[int] = game.army_ids_at(1, ally_tile)
    check(ids.size() == 2 and ids[0] == ally_id and game.factions[1].armies[ids[1]].troops == {"spearmen": 4}
        and game.factions[1].armies[ids[1]].heroes[0].id == 1 and not instance.split_panel.visible
        and instance.merge_here_button.is_visible_in_tree(),
        "Split leaves two armies on the same square, ready to walk away or merge again")
    instance.free()

## Found on the owner's iPhone: Merge with no army beside the hero locked every movement control.
func _test_merge_never_locks_movement() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var home: Vector2i = game.selected_army(1).tile
    var beside := home + Vector2i.RIGHT
    game.add_scenario_army(1, Scenario.create_warlord_army(3, beside, {"spearmen": 2}))
    var ally_id: int = game.army_id_at(1, beside)
    var ally: Dictionary = game.factions[1].armies[ally_id]
    for hero in [4, 5]:
        ally.heroes.append(GameState.Heroes.create(hero, "Warlord", "Second %d" % hero))
    ally.tile = home
    Tap.press(instance, home)
    instance._on_dial_toggled(true)
    instance._refresh()
    var can_step := func() -> bool:
        return instance.dial.visible and not instance.board.reachable.is_empty() \
            and instance.direction_buttons.keys().any(func(direction: Vector2i) -> bool:
                return direction != Vector2i.ZERO and not instance.direction_buttons[direction].disabled)
    check(can_step.call() and instance.merge_here_button.visible, "a hero sharing a square can step")
    instance.merge_here_button.pressed.emit()
    check(can_step.call() and game.factions[1].armies.size() == 2 and instance.move_hint.text.contains("three heroes"),
        "a refused merge says why and leaves the hero free to move")
    instance.troop_button.pressed.emit()
    if instance.troop_panel.visible:
        instance.troop_panel.merge_button.pressed.emit()
        check(instance.troop_panel.visible and instance.troop_panel.feedback.text.contains("three heroes"),
            "the hero screen explains a refused merge as well")
        instance.troop_panel.finished.emit()
    ally.heroes.resize(1)
    game.selected_army(1).tile = beside
    instance._refresh()
    var walls: Array = game.footprint_cells.keys().filter(func(tile: Vector2i) -> bool:
        return tile != home and game.footprint_cells[tile] == home)
    if game.army_id_at(1, beside) != 1:
        instance._focus_hero_from_carousel(1, 1)
    Tap.press(instance, walls.front())
    check(instance.move_hint.text.contains("Tap again to join"), "any square of a castle stands for the hero in its gate")
    instance.queue_free()

func _test_combat_resolver() -> void:
    var attacker := Scenario.create_warlord_army(1, Vector2i.ZERO, {"spearmen": 8, "archers": 8})
    var defender := Scenario.create_warlord_army(2, Vector2i.ONE, {"spearmen": 8, "archers": 8})
    var original := attacker.duplicate(true)
    var result := Battle.resolve(attacker, defender, 42)
    check(result == Battle.resolve(attacker, defender, 42) and result != Battle.resolve(attacker, defender, 43),
        "combat replays the same rounds and result for the same seed")
    var first: Dictionary = result.rounds[0]
    check(first.attacker_multiplier >= 0.8 and first.attacker_multiplier <= 1.2
        and first.defender_multiplier >= 0.8 and first.defender_multiplier <= 1.2
        and first.attacker_multiplier != first.defender_multiplier,
        "opponents receive independent multipliers in the TAD range")
    check(is_equal_approx(first.attacker_raw / first.attacker_multiplier, 54.0),
        "Warlord bonuses apply to ordinary attacks and preserve personal attack")
    check(attacker == original, "combat calculation leaves input armies unchanged")
    var dragon := {"troops": {"dragons": 1}, "heroes": []}
    var infantry := {"troops": {"spearmen": 1, "archers": 1}, "heroes": []}
    var overflow := Battle.resolve(dragon, infantry, 42)
    var round: Dictionary = overflow.rounds[0]
    check(overflow.rounds.size() == 1 and round.defender_loss.troops == {"spearmen": 1, "archers": 1}
        and is_equal_approx(round.defender_loss.hp, 18.0),
        "raw damage consumes a Spearman's effective durability and carries into Archers")
    check(is_equal_approx(round.defender_raw / round.defender_multiplier, 5.0)
        and round.attacker_loss.hp > 0.0 and overflow.outcome == Battle.Outcome.ATTACKER_WINS,
        "defeated troops deal their full simultaneous-round attack")
    var ranged := {"troops": {"archers": 1}, "heroes": []}
    var fortified := Battle.resolve(ranged, ranged, 42, 5)
    var defended_round: Dictionary = fortified.rounds[0]
    check(is_equal_approx(defended_round.defender_loss.hp, defended_round.attacker_raw / 1.3),
        "walls add five effective defense to defending units")
    var ongoing := Battle.resolve(dragon, dragon, 42)
    check(ongoing.rounds.size() > 1 and ongoing.rounds[0].defender_loss.troops.is_empty()
        and ongoing.rounds[0].defender_loss.hp > 0.0
        and (ongoing.attacker.troops.is_empty() or ongoing.defender.troops.is_empty()),
        "partial damage accumulates between rounds until combatants are eliminated")
    var champion_group := {"troops": {}, "heroes": [
        {"id": 14, "class": "Warlord", "level": 1}, {"id": 2, "class": "Warden", "level": 1},
    ]}
    var hero_loss := Battle.resolve({"troops": {"dragons": 20}, "heroes": []}, champion_group, 42)
    check(hero_loss.rounds[0].defender_loss.hero_ids == [2, 14],
        "equally durable heroes resolve casualty priority by persistent ID")
    champion_group.heroes[0].defense = 8
    hero_loss = Battle.resolve({"troops": {"dragons": 20}, "heroes": []}, champion_group, 42)
    check(hero_loss.rounds[0].defender_loss.hero_ids == [14, 2],
        "effective defense takes precedence over hero identity in casualty order")
    var vulnerable := {"troops": {}, "heroes": [{"id": 3, "class": "Ranger", "hp": 1}]}
    var mutual := Battle.resolve(vulnerable, vulnerable, 42)
    check(mutual.outcome == Battle.Outcome.MUTUAL_ELIMINATION and mutual.rounds.size() == 1
        and mutual.attacker.heroes.is_empty() and mutual.defender.heroes.is_empty(),
        "simultaneous lethal attacks can mutually eliminate both armies")
    var empty := {"troops": {}, "heroes": []}
    var undefended := Battle.resolve(attacker, empty, 42)
    check(undefended.outcome == Battle.Outcome.ATTACKER_WINS and undefended.rounds.is_empty()
        and undefended.attacker.heroes == attacker.heroes,
        "undefended combat completes immediately with full surviving army")

func _test_field_battle() -> void:
    var target := Vector2i(5, 4)
    var game := _field_battle_fixture(42, target)
    check(game.attack_estimate(1, target) == "Favorable"
        and game.attack_estimate(1, Vector2i(19, 19)).is_empty(),
        "difficulty estimates use currently scouted legal targets without revealing unknown forces")
    check(game.attack_army(2, target).is_empty() and game.attack_army(1, Vector2i(6, 4)).is_empty()
        and game.battle_count == 0, "invalid field attacks leave the battle seed and state intact")
    var result := game.attack_army(1, target)
    check(result == _field_battle_fixture(42, target).attack_army(1, target) and game.battle_count == 1,
        "identical valid field attacks produce the same battle result and advance one seed")
    check(result.outcome == Battle.Outcome.ATTACKER_WINS and game.selected_army(1).tile == target
        and game.selected_army(1).heroes[0].id == 1 and game.movement_left(1) == 30,
        "winning field army pays the approach step and occupies the battle tile")
    check(game.selected_army(2).is_empty() and game.factions[2].capital.garrison.spearmen == 10,
        "defeated army is removed while its capital remains intact")
    check(game.disband_troops(1, "archers", 1) and result.attacker.troops.archers == 8,
        "later army changes leave the battle report intact")
    game.end_turn(1)
    check(game.movement_left(2) == 0 and not game.move_direction(2, Vector2i.RIGHT)
        and game.end_turn(2), "a faction without a mobile army can still take its turn")

    game = _field_battle_fixture(42, target)
    game.factions[2].capital.tile = target
    check(game.attack_army(1, target).is_empty() and game.battle_count == 0,
        "field attacks cannot bypass the defending capital garrison")

    game = _field_battle_fixture(42, target)
    game.terrain[target] = Terrain.WATER
    check(game.attack_army(1, target).is_empty(), "a ground army cannot attack a flyer above water")
    var attacker := game.selected_army(1)
    var defender := game.selected_army(2)
    attacker.troops = {"giant_eagles": 1}
    defender.troops = {"giant_eagles": 1}
    attacker.heroes[0].attack = 100
    defender.heroes[0].attack = 50
    var stranded := game.attack_army(1, target)
    check(stranded.outcome == Battle.Outcome.MUTUAL_ELIMINATION
        and stranded.attacker.stranded_hero_ids == [1] and game.selected_army(1).is_empty(),
        "a winning hero is lost if their last flyer dies above impassable terrain")

    game = GameState.new(1, 1)
    game.terrain[target] = Terrain.WATER
    attacker = game.selected_army(1)
    defender = game.selected_army(2)
    defender.tile = target
    attacker.troops = {"giant_eagles": 1}
    defender.troops = {"giant_eagles": 1}
    attacker.heroes[0].attack = 50
    defender.heroes[0].attack = 100
    attacker.heroes[0].backpack.append(GameState.Artifacts.SWORD)
    defender.heroes[0].backpack.append(GameState.Artifacts.RING)
    var defender_gold: int = game.factions[2].gold
    check(Battle.resolve(attacker, defender, 1).outcome == Battle.Outcome.DEFENDER_WINS,
        "the flying defender initially wins the combat rounds")
    stranded = game.attack_army(1, target)
    check(stranded.outcome == Battle.Outcome.MUTUAL_ELIMINATION
        and stranded.defender.get("stranded_hero_ids", []) == [2]
        and not stranded.has("rewards") and game.factions[2].gold == defender_gold,
        "a stranded victorious defender receives no rewards after mutual elimination")
    var dropped: Array = game.artifact_bags.get(target, [])
    check(game.fallen_heroes.size() == 2 and dropped.has(GameState.Artifacts.SWORD)
        and dropped.has(GameState.Artifacts.RING) and game.campaign_outcome == GameState.CampaignOutcome.ONGOING,
        "both flying casualties leave markers and relics while their surviving factions remain in play")

func _test_multi_faction_battles() -> void:
    var first_target := Vector2i(5, 4)
    var second_target := Vector2i(6, 4)
    var game := GameState.new(1, 42)
    for seat in [3, 4]:
        game.factions[seat] = Scenario.create_faction("Human", Vector2i(seat, 10), seat)
        game.factions[seat].recovered_relics = {}
        game._selected_armies[seat] = seat
        game._explored[seat] = {}
    var observer: Dictionary = game.factions[2].duplicate(true)
    var first_defender := game.selected_army(3)
    first_defender.tile = first_target
    first_defender.troops = {}
    first_defender.heroes[0].hp = 1
    var second_defender := game.selected_army(4)
    second_defender.tile = second_target
    second_defender.troops = {"dragons": 6}
    game.terrain[first_target] = Terrain.GRASSLAND
    game.terrain[second_target] = Terrain.GRASSLAND
    game._update_scouting(1)
    check(game.attack_estimate(1, first_target) == "Favorable" and game.preview_route(1, first_target).is_empty()
        and not game.move_direction(1, Vector2i.RIGHT), "a visible third faction is attackable and blocks movement")
    check(not game._can_host_recruit(first_target) and not game._is_free_army_tile(1, first_target, {})
        and game._resurrection_restriction(first_defender, 0) == "Hostile forces occupy this tile",
        "any rival army blocks recruitment, army placement and resurrection")
    game._visible[1].erase(first_target)
    check(game.attack_estimate(1, first_target).is_empty() and not game.preview_route(1, first_target).is_empty()
        and not game.move_direction(1, Vector2i.RIGHT), "a concealed rival remains private and blocks actual movement")
    game._update_scouting(1)
    var first := game.attack_army(1, first_target)
    check(first.get("defender_faction") == 3 and first.get("outcome") == Battle.Outcome.ATTACKER_WINS
        and game.selected_army(3).is_empty() and game.fallen_heroes[3].faction == 3
        and game.selected_army(1).tile == first_target and game.factions[1].gold > 400,
        "victory removes the actual defending army and rewards the attacker")

    var attacker := game.selected_army(1)
    attacker.troops = {}
    attacker.heroes[0].hp = 1
    var relic: String = Scenario.crown_relics().front()
    attacker.heroes[0].backpack.append(relic)
    var second := game.attack_army(1, second_target)
    check(second.get("defender_faction") == 4 and second.get("outcome") == Battle.Outcome.DEFENDER_WINS
        and game.factions[4].gold > 400 and second_defender.heroes[0].experience > 0,
        "a victorious fourth faction receives its gold and hero XP")
    check(relic in second_defender.heroes[0].backpack and game.factions[4].recovered_relics.has(relic),
        "the actual defender stores the recovered relic and gets discovery credit")
    check(game.factions[2] == observer and game.factions[3].gold == 400,
        "uninvolved factions gain no rewards and take no losses")

func _test_battle_rewards() -> void:
    var target := Vector2i(5, 4)
    var game := _field_battle_fixture(42, target)
    var attacker := game.selected_army(1)
    var defender := game.selected_army(2)
    attacker.heroes.append(GameState.Heroes.create(7, "Warden", "Iona"))
    attacker.heroes.append(GameState.Heroes.create(5, "Ranger", "Lysa"))
    defender.troops = {"spearmen": 1, "archers": 2}
    defender.heroes[0].level = 2
    var battle := game.attack_army(1, target)
    check(battle.rewards == {"gold": 62, "experience": 200}
        and game.factions[1].gold == 462 and game.factions[2].gold == 400,
        "only the field victor earns the recruitment-value bounty and level-scaled hero XP")
    var experience_by_id := {}
    for hero: Dictionary in game.selected_army(1).heroes:
        experience_by_id[hero.id] = hero.experience
    check(experience_by_id == {1: 67, 5: 67, 7: 66} and defender.heroes[0].experience == 0,
        "only participating survivors share XP and lower hero IDs receive remainders")
    check(game.attack_army(1, target).is_empty() and game.factions[1].gold == 462,
        "a completed battle cannot pay a second time")

    game = _field_battle_fixture(42, target)
    game.factions[2].capital.tile = target
    game.factions[2].capital.garrison = {"archers": 20}
    game.factions[2].armies.clear()
    attacker = game.selected_army(1)
    attacker.troops = {"spearmen": 2}
    attacker.heroes[0].hp = 1
    battle = game.attack_settlement(1, target)
    check(battle.outcome == Battle.Outcome.DEFENDER_WINS
        and battle.rewards == {"gold": 54, "experience": 0}
        and game.factions[2].gold == 454 and game.factions[1].gold == 400,
        "a victorious garrison earns faction gold without generating XP for remote heroes")

func _test_hero_achievements() -> void:
    var tile := Vector2i(5, 4)
    var game := _field_battle_fixture(42, tile)
    var attacker := game.selected_army(1)
    var defender := game.selected_army(2)
    attacker.heroes[0].attack = 500
    defender.troops = {"dragons": 1}
    var enemy_name: String = defender.heroes[0].name
    var relic := GameState.Artifacts.SWORD
    GameState.Artifacts.receive(defender.heroes[0], relic)
    check(game.attack_army(1, tile).outcome == Battle.Outcome.ATTACKER_WINS,
        "an achievement fixture wins a battle against a dragon and a hero")
    var hero: Dictionary = attacker.heroes[0]
    check(hero.history == [
        {"event": "Won battle", "day": 1, "tile": tile},
        {"event": "Enemy hero defeated", "day": 1, "tile": tile, "detail": enemy_name},
        {"event": "Dragons defeated", "day": 1, "tile": tile, "detail": "1"},
        {"event": "Artifact acquired", "day": 1, "tile": tile, "detail": GameState.Artifacts.ITEMS[relic].name},
    ], "victorious heroes retain contextual records for combat and loot")
    var restored := GameState.new(2, 7)
    check(restored.restore_snapshot(game.snapshot()) and restored.selected_army(1).heroes[0].history == hero.history
        and restored.fallen_heroes[2].hero.history == [{"event": "Fallen", "day": 1, "tile": tile}],
        "both the victor's achievements and the fallen hero's history survive save and reload")

func _test_level_ups() -> void:
    var heroes := GameState.Heroes
    var game := GameState.new(1, 42)
    var army := game.selected_army(1)
    var hero: Dictionary = army.heroes[0]
    heroes.add_experience(hero, 99, game.match_seed)
    check(game.level_up_heroes(1).is_empty() and heroes.experience_for_level(5) == 1000
        and heroes.experience_for_level(20) == 19000, "progression uses the TAD's cumulative thresholds")
    heroes.add_experience(hero, 1, game.match_seed)
    var options: Array = hero.level_options.duplicate()
    var replay := heroes.create(1, hero.class, hero.name)
    heroes.add_experience(replay, 600, 42)
    var distinct := {}
    for option: String in options:
        distinct[option] = true
    check(game.level_up_heroes(1).size() == 1 and game.level_up_heroes(2).is_empty()
        and distinct.size() == 3 and options == replay.level_options,
        "the active army receives three distinct deterministic class-weighted choices")
    heroes.add_experience(hero, 500, game.match_seed)
    check(hero.level_options == options and hero.duplicate(true).level_options == options,
        "gaining more XP preserves the current choices in stored hero state")
    var chosen: String = options.front()
    var before: Variant = hero.get(chosen, 0)
    check(not game.level_up_hero(2, 1, 2, chosen) and not game.level_up_hero(1, 99, 2, chosen)
        and not game.level_up_hero(1, 1, 2, "hp"), "other players, other heroes and unoffered stats cannot level up")
    check(game.level_up_hero(1, 1, 2, chosen) and hero.level == 2
        and is_equal_approx(float(hero[chosen]), before + heroes.IMPROVEMENTS[chosen].amount)
        and hero.level_options.size() == 3 and not game.level_up_hero(1, 1, 2, chosen),
        "one valid choice applies its exact improvement and a queued replay cannot spend the next level")
    for level in [3, 4]:
        check(game.level_up_hero(1, 1, level, hero.level_options.front()),
            "earned level %d is resolved individually" % level)
    check(hero.level_options.is_empty() and hero.hp == heroes.BASE_HP
        and not hero.has("attack") and not hero.has("defense"), "levels leave base personal combat stats intact")
    heroes.add_experience(hero, 25000, 42)
    while not hero.level_options.is_empty():
        if not game.level_up_hero(1, 1, hero.level + 1, hero.level_options.front()):
            break
    check(hero.level == 20 and hero.level_options.is_empty() and hero.experience == 25600,
        "excess XP never generates choices beyond level 20")
    check(hero.history.map(func(event: Dictionary) -> String: return event.detail) ==
        ["Captain", "General", "Field Marshal", "Supreme Commander"],
        "only earned class milestones enter the hero's history")

func _test_class_milestones() -> void:
    var game := GameState.new(1, 42)
    var army := game.selected_army(1)
    var warlord: Dictionary = army.heroes[0]
    var warden := GameState.Heroes.create(3, "Warden", "Iona")
    warden.level = 10
    warlord.level = 4
    check(game.leadership(army) == 60, "level four has no warlord leadership bonus")
    warlord.level = 5
    check(game.leadership(army) == 69, "Captain adds 15% leadership at level five")
    warlord.level = 20
    army.heroes.append(warden)
    check(game.leadership(army) == 156, "Warlord percentages combine additively and stack with Sentinel leadership")
    var attacker := {"troops": {"spearmen": 20}, "heroes": [warlord]}
    var defender := {"troops": {"spearmen": 20}, "heroes": [warden]}
    var field := Battle.resolve(attacker, defender, 42)
    var siege := Battle.resolve(attacker, defender, 42, 0, true)
    check(is_equal_approx(field.rounds[0].attacker_raw / field.rounds[0].attacker_multiplier, 35.0)
        and is_equal_approx(siege.rounds[0].attacker_raw / siege.rounds[0].attacker_multiplier, 40.0),
        "General and Field Marshal improve troop attack without increasing personal attack")
    warden.level = 15
    siege = Battle.resolve(attacker, defender, 42, 0, true)
    var opening: Dictionary = siege.rounds[0]
    check(is_equal_approx(opening.defender_loss.hp, opening.attacker_raw / 1.62)
        and is_equal_approx(opening.attacker_loss.hp, opening.defender_raw / 1.4),
        "Protector improves the defending troops inside an unwalled settlement")
    var wardens := {"troops": {"spearmen": 2}, "heroes": [warden, warden.duplicate(true)]}
    check(is_equal_approx(Battle._bonus(Battle._combatants(wardens), "defense_bonus", "siege_defense"), 0.55),
        "stacking identical abilities keeps the highest effective combat bonus")

    var ranger := GameState.Heroes.create(4, "Ranger", "Lysa")
    army.heroes = [ranger]
    game.locations.clear() # Exercise terrain skills without incidental encounters.
    army.tile = Vector2i(10, 9)
    var start: Vector2i = army.tile
    var forest := start + Vector2i.LEFT
    var swamp := start + Vector2i.UP
    var water := start + Vector2i.DOWN
    game.terrain[forest] = Terrain.FOREST
    game.terrain[swamp] = Terrain.SWAMP
    game.terrain[water] = Terrain.WATER
    game._update_scouting(1)
    ranger.level = 5
    check(game.direction_cost(1, Vector2i.LEFT) == 4
        and game.reachable_tiles(1)[forest] == 4 and game.preview_route(1, forest).path == [forest],
        "Pathfinder applies the same forest cost to the dial, reachable tiles and route planning")
    check(game.follow_route(1, forest) == forest and army.movement_spent == Vector2i(1, 9),
        "following the forest route charges the reduced fixed-point cost")
    army.tile = start
    check(game.direction_cost(1, Vector2i.UP) == 12, "Pathfinder still pays the swamp penalty")
    ranger.level = 10
    game._update_scouting(1)
    check(GameState.Heroes.highest(army.heroes, "scouting") == 6
        and Movement.army_allowance(army) == 40, "Explorer adds two scouting and one movement")
    ranger.level = 15
    check(game.direction_cost(1, Vector2i.UP) == 4 and game.direction_cost(1, Vector2i.DOWN) == 0,
        "Trailblazer removes the swamp penalty and still cannot enter water")
    ranger.level = 20
    check(Movement.army_allowance(army) == 52 and not game.can_excavate(1),
        "Master of the Wild adds three more movement points without changing spent movement or excavation rules")

func _test_grand_guardian() -> void:
    var tile := Vector2i(5, 4)
    var game := _field_battle_fixture(42, tile)
    var attacker := game.selected_army(1)
    var defender := game.selected_army(2)
    attacker.heroes[0].class = "Warden"
    attacker.heroes[0].level = 20
    attacker.troops = {"spearmen": 16, "archers": 16}
    attacker.troop_origins = {"spearmen": {"Human": 8, "Orc": 8}, "archers": {"Human": 8, "Orc": 8}}
    defender.troops = {"spearmen": 14, "archers": 8}
    var expected := Battle.resolve(attacker, defender, 42, 0, false, true)
    var lost := 0
    for troop: String in attacker.troops:
        lost += attacker.troops[troop] - expected.attacker.troops.get(troop, 0)
    var actual := game.attack_army(1, tile)
    var saved := 0
    for troop: String in actual.get("saved_troops", {}):
        var count: int = actual.saved_troops[troop]
        saved += count
        check(game.selected_army(1).troops[troop] == expected.attacker.troops.get(troop, 0) + count,
            "saved soldiers return to the victorious army")
    @warning_ignore("integer_division")
    check(lost >= 5 and actual.outcome == Battle.Outcome.ATTACKER_WINS and saved == lost / 5
        and actual.rounds == expected.rounds,
        "Grand Guardian saves one ordinary troop per five losses after the original battle rounds")
    var proportional := true
    for troop: String in actual.attacker.troops:
        var cohort: Dictionary = actual.attacker.troop_origins[troop]
        var human: int = cohort.get("Human", 0)
        var orc: int = cohort.get("Orc", 0)
        proportional = proportional and human + orc == actual.attacker.troops[troop] and absi(human - orc) <= 1
    check(proportional, "Warden recovery preserves the proportion and total of each surviving same-tier roster")
    check(Battle.save_casualties({"troops": {"spearmen": 4, "archers": 1}}, {"troops": {}, "heroes": []}).is_empty(),
        "a fallen Warden cannot save troops for a surviving garrison")
    var victor := {"troops": {}, "heroes": [GameState.Heroes.create(4, "Warden", "Iona")]}
    victor.heroes[0].level = 20
    check(Battle.save_casualties({"troops": {"spearmen": 4, "archers": 6}}, victor) == {"archers": 2},
        "saves are deterministic across troop types and never recreate heroes")

func _test_resurrection() -> void:
    var tile := Vector2i(5, 4)
    var game := _field_battle_fixture(42, tile)
    var fallen: Dictionary = game.selected_army(2).heroes[0]
    fallen.level = 3
    fallen.scouting = 4
    fallen.leadership = 65
    fallen.max_hp = 60
    fallen.visited_improvements[Vector2i(9, 9)] = true
    fallen.history = [{"event": "Recruited"}]
    GameState.Heroes.add_experience(fallen, 600, game.match_seed)
    GameState.Artifacts.receive(fallen, GameState.Artifacts.HELM)
    var pending: Array = fallen.level_options.duplicate()
    var fight := game.attack_army(1, tile)
    check(fight.outcome == Battle.Outcome.ATTACKER_WINS and game.active_hero_count(2) == 0
        and game.fallen_heroes[2].hero.history.back().event == "Fallen"
        and game.fallen_heroes[2].hero.equipment.is_empty()
        and game.selected_army(1).heroes[0].backpack.has(GameState.Artifacts.HELM),
        "death opens the living slot, records history and preserves the artifact with its new owner")
    check(game.resurrection_options(1).is_empty() and not game.resurrect_hero(2, 2),
        "a marker cannot be used by an enemy or the inactive faction")
    var reserve := Scenario.create_warlord_army(3, Vector2i(6, 4), {"spearmen": 3})
    check(game.add_scenario_army(2, reserve), "a friendly reserve army can travel to the marker")
    game.end_turn(1)
    check(game.select_army(2, game.army_id_at(2, reserve.tile)), "the reserve army can be selected")
    check(game.resurrection_options(2).is_empty() and not game.resurrect_hero(2, 2),
        "resurrection cannot happen remotely")
    game.selected_army(2).tile = tile
    check(game.resurrection_options(2)[0].restriction == "Hostile forces occupy this tile",
        "resurrection is blocked while an enemy army holds the marker")
    game.selected_army(1).tile = Vector2i(4, 4)
    game.factions[2].gold = 649
    check(not game.resurrect_hero(2, 2) and game.fallen_heroes.has(2), "the proposed resurrection price is enforced")
    game.factions[2].gold = 650
    var capital: Dictionary = game.factions[2].capital
    capital.pending_recruits = [{"hero": GameState.Heroes.create(4, "Ranger", "A")},
        {"hero": GameState.Heroes.create(5, "Ranger", "B")}]
    check(game.resurrection_options(2)[0].restriction == "No available hero slot",
        "pending recruitment reserves faction capacity before resurrection")
    capital.erase("pending_recruits")
    var army := game.selected_army(2)
    check(game.resurrect_hero(2, 2) and not game.resurrect_hero(2, 2) and game.factions[2].gold == 0
        and game.movement_left(2) == 0 and army.troops == {"spearmen": 3},
        "on-site resurrection pays once, uses remaining movement and adds no troops")
    check(army.combined_number == 1, "resurrection into a single-hero army assigns a combined number")
    var restored: Dictionary = army.heroes[1]
    check(restored.id == 2 and restored.class == fallen.class and restored.level == 3
        and restored.experience == 600 and restored.level_options == pending and restored.hp == 60
        and restored.leadership == 65 and restored.scouting == 4
        and restored.visited_improvements.has(Vector2i(9, 9)) and restored.history.size() == 3
        and restored.history.back().event == "Resurrected" and restored.equipment.is_empty()
        and restored.backpack.is_empty(), "the same hero returns with full HP and complete persistent progress")
    check(not game.split_army(2, 2, {}, Vector2i(6, 4)), "the resurrected hero cannot split and move immediately")
    game.reset(1)
    check(game.fallen_heroes.is_empty(), "reset removes all prior fallen markers")

func _test_repeat_resurrection_rewards() -> void:
    var game := _field_battle_fixture(42, Vector2i(5, 4))
    var tile := Vector2i(5, 4)
    var reserve := Scenario.create_warlord_army(3, Vector2i(6, 4), {})
    check(game.add_scenario_army(2, reserve), "a reserve hero can resurrect a repeatedly defeated hero")
    game.factions[2].gold = 550
    var first := game.attack_army(1, tile)
    game.selected_army(1).tile = Vector2i(4, 4)
    game.end_turn(1)
    check(game.move_direction(2, Vector2i.LEFT) and game.resurrect_hero(2, 2)
        and game.factions[2].gold == 0, "the first defeated hero returns at the full cost")
    var army := game.selected_army(2)
    army.heroes[0].hp = 1
    army.heroes[1].hp = 1
    game.end_turn(2)
    var repeated := game.attack_army(1, tile)
    check(first.rewards == {"gold": 50, "experience": 125}
        and repeated.rewards == {"gold": 100, "experience": 250} and game.fallen_heroes[2].hero.history.size() == 3,
        "repeat defeat pays another 50 gold and 125 XP per level-one hero while resurrection consumes 550 gold")

func _test_resurrection_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var army := game.selected_army(1)
    var fallen := GameState.Heroes.create(3, "Ranger", "Lysa")
    game._record_fallen(1, army.tile, [fallen], [])
    instance._refresh()
    check(instance.visit_button.visible and instance.visit_button.text == "Resurrect",
        "a friendly fallen marker exposes resurrection on its tile")
    instance.visit_button.pressed.emit()
    check(instance.reward_panel.visible and instance.reward_choices.get_child(1).disabled
        and instance.reward_choices.get_child(1).text.contains("550 gold")
        and instance.reward_picture.texture != null and instance.reward_picture.texture == ArtAssets.site("fallen_hero")
        and instance.reward_choices.get_child(1).text.contains("Not enough gold"),
        "the resurrection chooser shows price and an unaffordable restriction")
    instance._close_reward()
    game.factions[1].gold = 550
    instance.visit_button.pressed.emit()
    instance.reward_choices.get_child(1).pressed.emit()
    check(not instance.reward_panel.visible and not instance.visit_button.visible
        and army.heroes[1].id == 3 and game.movement_left(1) == 0,
        "choosing an affordable hero restores them and closes the consumed marker action")
    instance.queue_free()
    await process_frame

func _test_campaign_victories() -> void:
    var outcomes := GameState.CampaignOutcome
    var tile := Vector2i(5, 4)
    var game := _field_battle_fixture(42, tile)
    var capital: Dictionary = game.factions[2].capital
    capital.tile = tile
    capital.garrison.clear()
    var enemy := game.selected_army(2)
    enemy.tile = Vector2i(6, 4)
    check(game.attack_settlement(1, tile).captured and game.campaign_outcome == outcomes.ONGOING
        and game.victory_progress(1).rivals == 1,
        "taking the last settlement does not eliminate an opponent with a living hero")
    check(game.selected_army(1).heroes[0].history == [
        {"event": "Settlement captured", "day": 1, "tile": tile, "detail": "Orange Capital"},
    ],
        "an undefended capture records the settlement without a battle win")
    check(game.attack_army(1, Vector2i(6, 4)).outcome == Battle.Outcome.ATTACKER_WINS
        and game.campaign_outcome == outcomes.STEEL and game.winner == 1 and game.fallen_heroes.has(2),
        "losing the last living hero without a settlement awards Steel immediately")
    check(game.selected_army(1).heroes[0].history.back() == {
        "event": "Campaign victory", "day": 1, "tile": Vector2i(6, 4),
    }, "the winning faction's living hero records final victory participation")
    check(game.victory_progress(1).rivals == 0 and not game.end_turn(1)
        and not game.move_direction(1, Vector2i.RIGHT) and not game.disband_troops(1, "spearmen", 1)
        and not game.start_construction(1, tile, "Market"), "post-victory actions cannot alter the campaign")

    game = _field_battle_fixture(42, tile)
    check(game.attack_army(1, tile).outcome == Battle.Outcome.ATTACKER_WINS
        and game.campaign_outcome == outcomes.ONGOING and game.victory_progress(1).rivals == 1,
        "an opponent with a settlement and no hero stays in the campaign")

    game = GameState.new(1, 42)
    var relics := GameState.Artifacts
    var army := game.selected_army(1)
    army.heroes.append(GameState.Heroes.create(3, "Ranger", "Lysa"))
    game._ensure_army_number(1, army)
    game._next_hero_id = maxi(game._next_hero_id, 4)
    army.heroes[0].attack = 150
    var sword_tile := Vector2i(8, 10)
    var ring_tile := Vector2i(15, 13)
    army.tile = sword_tile + Vector2i.LEFT
    game._update_scouting(1)
    var sword_approach := game.preview_route(1, Vector2i(8, 9))
    check(sword_approach.get("encounters", []) == [Vector2i(7, 9), sword_tile]
        and game.commit_route(1, Vector2i(8, 9), sword_approach).status == "intercepted"
        and game.move_hero(1, sword_tile) and game.collect_artifact(1, 1) and game.equip_artifact(1, 1, relics.SWORD, false),
        "the first surface relic can be held in a backpack after defeating its guards")
    army.tile = ring_tile + Vector2i.RIGHT
    army.movement_spent = Vector2i(0, 1)
    game._update_scouting(1)
    var ring_approach := game.preview_route(1, Vector2i(15, 14))
    check(ring_approach.get("encounters", []) == [ring_tile, Vector2i(16, 14)]
        and game.commit_route(1, Vector2i(15, 14), ring_approach).status == "intercepted"
        and game.move_hero(1, ring_tile) and game.collect_artifact(1, 3) and game.victory_progress(1).relics == 2
        and game.victory_progress(2).relics == 0 and game.campaign_outcome == outcomes.ONGOING,
        "two surface relics held by different heroes move only their faction toward Crown victory")
    army.tile = Scenario.BURIAL_TILE
    army.movement_spent = Vector2i(0, 1)
    check(game.start_excavation(1, 1) and game.end_turn(1) and game.end_turn(2)
        and game.campaign_outcome == outcomes.CROWN and game.winner == 1
        and game.victory_progress(1).relics == 3 and game.victory_progress(1).rivals == 1,
        "XS excavation wins with distributed relics and a surviving rival")
    var legacy := game.snapshot()
    legacy.campaign_outcome = outcomes.ONGOING
    legacy.winner = 0
    var resumed := GameState.new()
    check(resumed.restore_snapshot(legacy) and resumed.campaign_outcome == outcomes.CROWN and resumed.winner == 1,
        "legacy XS saves with all relics finish on restore")
    game.reset(1)
    check(game.campaign_outcome == outcomes.ONGOING and game.winner == 0
        and game.victory_progress(1) == {"relics": 0, "total_relics": 3, "rivals": 1},
        "a new campaign clears victory and progress")

    game = _field_battle_fixture(42, tile)
    relics.receive(game.selected_army(1).heroes[0], relics.HELM)
    relics.receive(game.selected_army(1).heroes[0], relics.SWORD)
    relics.receive(game.selected_army(2).heroes[0], relics.RING)
    game.factions[2].capital.owner = 1
    game.attack_army(1, tile)
    check(game.campaign_outcome == outcomes.CROWN and game.winner == 1,
        "defeating the last rival awards Crown when it yields the final relic")

    game = GameState.new()
    relics.receive(game.selected_army(1).heroes[0], relics.HELM)
    relics.receive(game.selected_army(1).heroes[0], relics.SWORD)
    game.artifact_bags[tile] = [relics.RING]
    check(game.victory_progress(1).relics == 2 and game.move_direction(1, Vector2i.RIGHT)
        and game.campaign_outcome == outcomes.CROWN,
        "recovering the final relic from a loot bag wins Crown")

func _test_forge_scene() -> void:
    var previous_size := root.size
    root.size = Vector2i(844, 390)
    var instance = _new_main_scene()
    instance.state.scenario_id = GameState.SMALL
    instance.state._scenario = GameState.SCENARIOS[GameState.SMALL]
    var forge: Vector2i = instance.state.burial_tile
    var start := forge + Vector2i.LEFT
    var army: Dictionary = instance.state.selected_army(1)
    army.tile = start
    instance.state.terrain[start] = Terrain.GRASSLAND
    instance.state.buried_relic_recovered = true
    instance.state._update_scouting(1)
    _mount_campaign_fixture(instance)
    await process_frame
    Tap.press(instance, start)
    instance._step_direction(Vector2i.RIGHT)
    await process_frame
    var hint: Label = instance.move_hint
    var width := hint.get_theme_font("font").get_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
        hint.get_theme_font_size("font_size")).x
    check(army.tile == forge and hint.text == "Forge · One hero, all relics" and width <= hint.size.x,
        "arriving at the Forge gives readable assembly guidance in landscape")
    var hero: Dictionary = army.heroes[0]
    for relic: String in Scenario.crown_relics():
        GameState.Artifacts.receive(hero, relic)
    Tap.press(instance, forge)
    check(hint.text == "Ancient Forge · Open Artifacts",
        "selecting the army with the complete hoard directs the player to Artifacts")
    instance._refresh("Route blocked.")
    check(hint.text == "Route blocked.", "location guidance does not hide explicit movement feedback")
    instance._open_artifacts()
    var panel = instance.artifact_panel
    check(panel.forge_button.visible, "selecting a required relic at the forge offers to forge")
    panel.forge_button.pressed.emit()
    check(panel.forge_confirmation.visible, "forging opens an explicit confirmation")
    panel.forge_confirmation.get_cancel_button().pressed.emit()
    await process_frame
    check(not panel.forge_confirmation.visible and instance.state.campaign_outcome == GameState.CampaignOutcome.ONGOING,
        "canceling the forge keeps the inventory open and the campaign ongoing")
    panel.forge_button.pressed.emit()
    panel.forge_confirmation.get_ok_button().pressed.emit()
    await process_frame
    check(not panel.visible and instance.reward_panel.visible
        and instance.reward_choices.get_child(0).text == "Victory of the Crown",
        "confirming forging closes inventory and presents the Crown ending")
    instance.queue_free()
    await process_frame
    root.size = previous_size

func _test_campaign_victory_scene() -> void:
    var instance = _new_main_scene()
    var tile := Vector2i(5, 4)
    instance.state = _field_battle_fixture(42, tile)
    instance.state.factions[2].capital.owner = 1
    _mount_campaign_fixture(instance)
    await process_frame
    check(instance.victory_progress_label.text.contains("Relics 0/3")
        and instance.victory_progress_label.text.contains("Rivals 1"),
        "the map displays both progress counters")
    Tap.press(instance, Vector2i(4, 4))
    Tap.attack(instance, tile)
    await process_frame
    check(instance.battle_report.visible and not instance.reward_panel.visible,
        "the decisive battle report plays before the final campaign presentation")
    instance.battle_report.done.pressed.emit()
    check(instance.reward_panel.visible and instance.reward_choices.get_child(0).text == "Victory of Steel"
        and instance.reward_choices.get_child(1).text == "Blue Kingdom",
        "the campaign ending shows the victory path and winning faction")
    instance.reward_choices.find_child("HeroHistoriesAfterVictory", true, false).pressed.emit()
    var history = instance.kingdom_overview
    check(history.visible and history.heading.text == "Blue Kingdom hero histories"
        and history.details.text.contains("Campaign victory") and not history.action.visible
        and not instance.reward_panel.visible,
        "the victory screen opens a read-only history with the final achievement")
    history.done.pressed.emit()
    await process_frame
    check(instance.reward_panel.visible and not history.visible, "closing the victor history returns to the result")
    instance.reward_choices.find_child("NewCampaignAfterVictory", true, false).pressed.emit()
    check(instance.start_menu.page == "setup" and instance.start_menu.visible
        and instance.state.campaign_outcome != GameState.CampaignOutcome.ONGOING,
        "New Campaign opens the campaign choices and keeps the finished campaign")
    _press_start_menu(instance, "Back")
    check(instance.reward_panel.visible and not instance.start_menu.visible, "Back returns to the finished campaign")
    instance.reward_choices.find_child("MainMenuAfterVictory", true, false).pressed.emit()
    check(instance.confirm_dialog.visible and instance.reward_panel.visible, "leaving an unsaved result asks first")
    instance.confirm_dialog.cancel_button.pressed.emit()
    instance.reward_choices.find_child("NewCampaignAfterVictory", true, false).pressed.emit()
    _press_start_menu(instance, "StartCampaign")
    check(instance.confirm_dialog.visible and instance.state.campaign_outcome != GameState.CampaignOutcome.ONGOING,
        "replacing an unsaved result asks first")
    instance.confirm_dialog.confirm_button.pressed.emit()
    check(not instance.reward_panel.visible and not instance.start_menu.visible and instance.board_and_controls.visible
        and instance.state.campaign_outcome == GameState.CampaignOutcome.ONGOING,
        "the final screen starts a clean campaign")
    instance.queue_free()
    await process_frame

func _mutual_campaign_fixture() -> GameState:
    var game := _field_battle_fixture(42, Vector2i(5, 4))
    for faction_id in [1, 2]:
        var army := game.selected_army(faction_id)
        army.troops.clear()
        army.heroes[0].hp = 1
        game.factions[faction_id].capital.owner = 0
    return game

func _test_campaign_draw() -> void:
    var game := _mutual_campaign_fixture()
    var result := game.attack_army(1, Vector2i(5, 4))
    check(result.outcome == Battle.Outcome.MUTUAL_ELIMINATION and game.campaign_outcome == GameState.CampaignOutcome.DRAW
        and game.winner == 0 and game.fallen_heroes.size() == 2 and not game.end_turn(1),
        "simultaneous elimination of both landless factions ends the campaign in a draw")
    var restored := GameState.new()
    check(restored.restore_snapshot(game.snapshot()) and restored.campaign_outcome == GameState.CampaignOutcome.DRAW
        and restored.winner == 0, "a saved draw resumes with no winner")

## A turn change can end the campaign, for example when the rival's last dig succeeds. The lone player sees the ending at
## once and never the pass-the-device screen (#628).
func _test_campaign_ends_as_the_turn_changes() -> void:
    for winner: int in [1, 2]:
        var instance = _new_main_scene()
        instance.show_campaign_introduction = false
        root.add_child(instance)
        await process_frame
        instance._start_default_campaign()
        instance._hide_start_menu()
        await process_frame
        var game: GameState = instance.state
        if winner == 1:
            game.factions[2].armies.clear()  # nothing of the rival is left when the turn passes
            game.factions[2].capital.owner = 1
        else:
            var digger: int = game.factions[2].armies.keys()[0]
            var army: Dictionary = game.factions[2].armies[digger]
            army.tile = game.burial_tile
            game.factions[2].excavations[digger] = {"tile": game.burial_tile, "hero": army.heroes[0].id}
            for item: String in game._scenario_relics:
                if item != game._scenario.BURIED_RELIC:
                    game._recover_artifact(2, army.heroes[0], item, army.heroes, army.tile)
        check(game.player == 1 and game.campaign_outcome == GameState.CampaignOutcome.ONGOING, "the campaign is still open")
        instance._end_turn()
        if instance.reward_choices.find_child("EndTurnConfirm", true, false) != null:
            instance._confirm_queue_end()
        await process_frame
        await process_frame
        check(game.campaign_outcome != GameState.CampaignOutcome.ONGOING and game.winner == winner, "the turn change ended the campaign")
        check(not instance.handoff.visible and instance.reward_panel.visible
            and (instance.reward_choices.get_child(0).text == "Defeat") == (winner == 2),
            "a campaign that ends as the turn changes shows the %s at once" % ("defeat" if winner == 2 else "victory"))
        instance.free()

## Against the computer, a computer victory is the local player's defeat: the screen says so and summarises the local
## kingdom, never the victor's "you have earned the throne".
func _test_single_player_defeat_screen() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance.state.ai_difficulties = {2: GameState.AiDifficulty.NORMAL}
    instance.state.player = 2
    instance.state.campaign_outcome = GameState.CampaignOutcome.STEEL
    instance.state.winner = 2
    instance._show_finished_campaign()
    await process_frame
    var story: Label = instance.reward_choices.get_node("VictoryNarrative")
    check(instance.reward_choices.get_child(0).text == "Defeat" and story.text.begins_with("Your kingdom has fallen.")
        and story.text.contains(instance.state.faction_label(2)) and not story.text.contains("earned the throne"),
        "a computer victory shows the local player's defeat")
    instance.state.campaign_outcome = GameState.CampaignOutcome.CROWN
    instance._show_finished_campaign()
    await process_frame
    story = instance.reward_choices.get_node("VictoryNarrative")
    check(instance.reward_choices.get_child(0).text == "Defeat" and not story.text.contains("has fallen")
        and story.text.begins_with("The " + instance.state.faction_label(2) + " has forged the Last Crown"),
        "a defeat by the Crown names the Crown and does not claim the local kingdom fell")
    instance.state.campaign_outcome = GameState.CampaignOutcome.STEEL
    instance.state.winner = 1
    instance._show_finished_campaign()
    await process_frame
    check(instance.reward_choices.get_child(0).text == "Victory of Steel", "the local player's victory keeps the victory screen")
    instance.free()

func _test_campaign_victory_narratives() -> void:
    var previous_size := root.size
    root.size = Vector2i(844, 390)
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var presentation := FileAccess.get_file_as_string("res://docs/PRESENTATION.md").replace("\r\n", "\n")
    var steel := _approved_ending(presentation, "Military victory")
    var crown := _approved_ending(presentation, "Artifact victory")
    var outcomes := GameState.CampaignOutcome
    var cases := {
        outcomes.STEEL: ["Victory of Steel", steel],
        outcomes.CROWN: ["Victory of the Crown", crown],
        outcomes.STEEL_AND_CROWN: ["Victory of the Crown and Steel", crown],
        outcomes.DRAW: ["Campaign Draw", "The last rival kingdoms fell together."],
    }
    for outcome: int in cases:
        var expected: Array = cases[outcome]
        instance.state.campaign_outcome = outcome
        instance.state.winner = 0 if outcome == outcomes.DRAW else 1
        instance._show_finished_campaign()
        await process_frame
        var story: Label = instance.reward_choices.get_node("VictoryNarrative")
        check(not expected[1].is_empty() and story.text == expected[1]
            and instance.reward_choices.get_child(0).text == expected[0],
            "%s uses the approved ending text" % expected[0])
        var viewport := story.get_viewport_rect()
        var controls_fit := viewport.encloses(story.get_global_rect())
        var pixels_per_unit := float(root.size.y) / viewport.size.y
        var actions: Array[Node] = instance.reward_choices.find_children("*", "Button", true, false)
        var summary_scroll: Node = instance.reward_choices.get_node_or_null("CampaignSummaryScroll")
        actions = actions.filter(func(button: Node) -> bool: return summary_scroll == null or not summary_scroll.is_ancestor_of(button))
        for button: Button in actions:
            controls_fit = controls_fit and viewport.encloses(button.get_global_rect()) \
                and button.size.y * pixels_per_unit >= 44
        check(controls_fit and actions.size() == (3 if outcome == outcomes.DRAW else 4),
            "%s narrative and actions fit landscape touch controls" % expected[0])
        instance._show_finished_save_feedback("Campaign saved on this device.")
        await process_frame
        var feedback: Label = instance.reward_choices.get_child(-1)
        check(feedback.text == "Campaign saved on this device." and feedback.is_visible_in_tree()
            and viewport.encloses(feedback.get_global_rect()),
            "%s keeps the save confirmation visible" % expected[0])
    instance.free()
    root.size = previous_size

func _approved_ending(presentation: String, section: String) -> String:
    var paragraphs := PackedStringArray()
    var body := presentation.get_slice("## " + section + "\n", 1).get_slice("\n## ", 0)
    for line: String in body.split("\n"):
        if line.begins_with(">"):
            paragraphs.append(line.substr(1).strip_edges())
    return "\n".join(paragraphs).strip_edges()

func _test_campaign_draw_scene() -> void:
    var instance = _new_main_scene()
    instance.state = _mutual_campaign_fixture()
    _mount_campaign_fixture(instance)
    await process_frame
    Tap.press(instance, Vector2i(4, 4))
    Tap.attack(instance, Vector2i(5, 4))
    instance.battle_report.done.pressed.emit()
    check(instance.reward_panel.visible and instance.reward_choices.get_child(0).text == "Campaign Draw"
        and instance.reward_choices.find_child("NewCampaignAfterVictory", true, false).text == "New Campaign",
        "a drawn campaign shows its own ending without declaring a winner")
    instance.queue_free()
    await process_frame

func _test_saved_turns() -> void:
    var path := "user://m9-turn-test-%d.save" % Time.get_ticks_usec()
    var game := GameState.new(2, 472)
    var focus: Dictionary = game.factions[2]
    var capital: Dictionary = focus.capital
    var tile: Vector2i = capital.tile
    focus.gold = 1200
    capital.production.spearmen = {"reserve": 3, "days_remaining": 2}
    var candidate: Dictionary = game.tavern_status(2, tile).candidates.front()
    check(game.start_construction(2, tile, "Archery Range") and _stage_legacy_tavern_recruit(game, tile, candidate.id),
        "the saved turn has paid construction and recruitment jobs pending")
    capital.occupation_turns = 1
    capital.occupied_this_turn = true
    var army := game.selected_army(2)
    var hero: Dictionary = army.heroes[0]
    GameState.Heroes.add_experience(hero, 100, game.match_seed)
    army.tile = Scenario.BURIAL_TILE
    game._update_scouting(2)
    check(game.start_excavation(2, hero.id) and game.end_turn(2), "the saved turn starts an excavation before handing off")
    var previous := game.snapshot()
    check(CampaignSave.write(game, true, path) == OK, "a campaign snapshot is written locally")
    var save := CampaignSave.read(path)
    if save.error != OK:
        check(false, "the written campaign can be read back")
        DirAccess.remove_absolute(path)
        return
    var resumed: GameState = save.state
    check(save.awaiting_handoff and resumed.player == 1 and resumed.first_player() == 2
        and resumed.snapshot() == previous, "round trip preserves the active player, handoff, exact state and private fog")
    check(resumed.factions[2].capital.production.spearmen == {"reserve": 3, "days_remaining": 2}
        and resumed.factions[2].capital.occupied_this_turn and resumed.factions[2].capital.occupation_turns == 1
        and resumed.selected_army(2).movement_spent == Vector2i(1, 1)
        and resumed.selected_army(2).heroes[0].level_options == hero.level_options,
        "stock, occupation, movement fraction and rolled level-up choices are carried through load")
    check(resumed.end_turn(1) and game.end_turn(1) and resumed.snapshot() == game.snapshot()
        and resumed.buried_relic_recovered and resumed.selected_army(2).heroes[0].experience == 400
        and resumed.active_hero_count(2) == 1, "resumed excavation resolves identically while occupation pauses jobs")
    for step in 4:
        var acting_player := game.player
        resumed.end_turn(acting_player)
        game.end_turn(acting_player)
    var completed: Dictionary = resumed.factions[2].capital
    check(resumed.snapshot() == game.snapshot() and resumed.selected_army(2).heroes[0].experience == 400
        and completed.buildings.count("Archery Range") == 1
        and not completed.has("pending_construction") and not completed.has("pending_recruits")
        and resumed.active_hero_count(2) == 2
        and completed.production.spearmen == {"reserve": 19, "days_remaining": 5},
        "occupation lifts and saved construction, recruitment, production and excavation each process once")
    check(resumed.military_completion_day(completed, "Archery Range") == 3,
        "the recorded completion day reflects the actual turn after occupation")
    _advance_to_day(game, 8)
    _advance_to_day(resumed, 8)
    check(resumed.snapshot() == game.snapshot()
        and resumed.factions[2].tavern.generation > previous.factions[2].tavern.generation,
        "future Tavern refreshes and production remain identical after resuming")
    DirAccess.remove_absolute(path)

func _test_military_completion_days() -> void:
    var game := _field_battle_fixture(42, Vector2i(19, 19))
    var captured: Dictionary = game.factions[2].capital
    game.selected_army(1).tile = captured.tile + Vector2i.LEFT
    game._update_scouting(1)
    captured.garrison.clear()
    game.end_turn(1)
    check(game.start_construction(2, captured.tile, "Archery Range") and game.end_turn(2)
        and game.end_turn(1), "military building fixture completes an enemy Archery Range")
    check(game.military_completion_day(captured, "Barracks") == 1
        and game.military_completion_day(captured, "Archery Range") == 2,
        "starting Barracks and newly completed Archery Range record their own completion days")
    game.end_turn(2)
    var result := game.attack_settlement(1, captured.tile)
    check(result.get("captured", false) and game.military_completion_day(captured, "Archery Range") == 2
        and captured.production.archers == {"reserve": 0, "days_remaining": 5},
        "capture retains the completion date and countdown while clearing the reserve")
    var path := "user://military-completion-%d.save" % Time.get_ticks_usec()
    check(CampaignSave.write(game, false, path) == OK, "completed military building can be saved")
    var save := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    if save.error != OK:
        check(false, "completed military building save can be read")
        return
    var loaded: GameState = save.state
    var restored: Dictionary = loaded.factions[2].capital
    check(loaded.military_completion_day(restored, "Archery Range") == 2
        and restored.production.archers == captured.production.archers, "save/resume preserves completion day and production state")
    var earlier := game.snapshot()
    earlier.factions[2].capital.erase("military_completion_days")
    check(loaded.restore_snapshot(earlier) and loaded.military_completion_day(loaded.factions[2].capital, "Barracks") == 1
        and loaded.military_completion_day(loaded.factions[2].capital, "Archery Range") == 0,
        "legacy save recognizes the original Barracks and leaves later dates unspecified")

func _test_saved_combat() -> void:
    var path := "user://m9-combat-test-%d.save" % Time.get_ticks_usec()
    var target := Vector2i(5, 4)
    var game := _field_battle_fixture(155, target)
    game.battle_count = 9
    game.factions[2].capital.owner = 1
    GameState.Artifacts.receive(game.selected_army(2).heroes[0], GameState.Artifacts.HELM)
    check(CampaignSave.write(game, false, path) == OK, "a save can be made immediately before battle")
    var save := CampaignSave.read(path)
    if save.error != OK:
        check(false, "the pre-battle campaign can be reloaded")
        DirAccess.remove_absolute(path)
        return
    var resumed: GameState = save.state
    check(not save.awaiting_handoff and resumed.battle_count == 9 and resumed.match_seed == 155,
        "the saved battle stream and active turn resume")
    var first := game.attack_army(1, target)
    var replay := resumed.attack_army(1, target)
    check(first == replay and first.playback_version == Battle.PLAYBACK_VERSION
        and first.artifact_recovery.hero_id == 1 and first.artifact_recovery.items == [GameState.Artifacts.HELM]
        and first.artifact_recovery.experience_by_relic[GameState.Artifacts.HELM] == {1: GameState.CROWN_RELIC_XP}
        and resumed.snapshot() == game.snapshot() and resumed.battle_count == 10
        and resumed.campaign_outcome == GameState.CampaignOutcome.STEEL
        and resumed.fallen_heroes.has(2) and resumed.victory_progress(1).relics == 1,
        "load cannot reroll combat and preserves its casualties, recovery and campaign result")
    check(CampaignSave.write(resumed, false, path) == OK
        and CampaignSave.read(path).state.snapshot() == resumed.snapshot(),
        "overwriting the slot restores the completed campaign on the next read")
    DirAccess.remove_absolute(path)

func _test_save_errors() -> void:
    var path := "user://m9-error-test-%d.save" % Time.get_ticks_usec()
    var game := GameState.new()
    var initial := game.snapshot()
    check(CampaignSave.read(path).error == ERR_FILE_NOT_FOUND, "a missing save is reported without creating one")
    check(CampaignSave.write(game, false, path) == OK, "a valid save exists before testing a failed write")
    DirAccess.make_dir_absolute(path + ".tmp")
    game.end_turn(1)
    check(CampaignSave.write(game, true, path) != OK and CampaignSave.read(path).state.snapshot() == initial,
        "a failed replacement keeps the previous complete save")
    DirAccess.remove_absolute(path + ".tmp")

    var file := FileAccess.open(path, FileAccess.READ_WRITE)
    file.seek(4)
    file.store_32(CampaignSave.VERSION + 1)
    file.close()
    check(CampaignSave.read(path).error == ERR_UNAVAILABLE, "unknown save versions are rejected separately")
    check(CampaignSave.write(game, true, path) == OK, "a new valid save replaces the incompatible fixture")
    file = FileAccess.open(path, FileAccess.READ_WRITE)
    file.seek_end(-1)
    var last := file.get_8()
    file.seek_end(-1)
    file.store_8(last ^ 1)
    file.close()
    check(CampaignSave.read(path).error == ERR_FILE_CORRUPT, "a damaged save is rejected before restoring fields")
    DirAccess.remove_absolute(path)

    var legacy := initial.duplicate(true)
    legacy.erase("hamlets")
    legacy.erase("scenario_id")
    legacy.erase("burial_tile")
    legacy.erase("ai_difficulties")
    var payload := var_to_bytes({"campaign": legacy, "awaiting_handoff": true})
    file = FileAccess.open(path, FileAccess.WRITE)
    file.store_32(CampaignSave.MAGIC)
    file.store_32(1)
    file.store_buffer(CampaignSave._digest(payload))
    file.store_buffer(payload)
    file.close()
    var migrated := CampaignSave.read(path)
    check(migrated.error == OK and migrated.awaiting_handoff and migrated.state.snapshot() == initial,
        "version-one Extra Small saves migrate with an empty hamlet collection")
    DirAccess.remove_absolute(path)

    var invalid := initial.duplicate(true)
    invalid.erase("day")
    var unchanged := game.snapshot()
    check(not game.restore_snapshot(invalid) and game.snapshot() == unchanged,
        "malformed campaign state is rejected without partially changing the game")

func _test_save_resume_scene() -> void:
    var first = _new_main_scene()
    var path: String = first.campaign_path
    _mount_campaign_fixture(first)
    await process_frame
    check(first.state.move_direction(1, Vector2i.RIGHT), "save fixture moves a hero before saving")
    first.campaign_button.pressed.emit()
    first.reward_choices.find_child("SaveCampaign", false, false).pressed.emit()
    var active_save := CampaignSave.read(path)
    check(active_save.error == OK and not active_save.awaiting_handoff
        and active_save.state.selected_army(1).tile == Vector2i(5, 4)
        and first.reward_choices.get_child(-1).text.contains("Campaign saved"),
        "the map menu saves the active campaign and shows confirmation")
    first._close_reward()
    first.find_child("EndTurn", true, false).pressed.emit()
    _confirm_end_turn_warning(first)
    first.handoff_save.pressed.emit()
    var handoff_save := CampaignSave.read(path)
    check(first.handoff.visible and first.handoff_feedback.text.contains("Campaign saved")
        and handoff_save.error == OK and handoff_save.awaiting_handoff and handoff_save.state.player == 2,
        "the private handoff replaces the slot without revealing the incoming map")
    first.free()

    var resumed = _new_main_scene()
    resumed.campaign_path = path
    root.add_child(resumed)
    await process_frame
    check(resumed.start_menu.visible and not resumed.board.is_visible_in_tree() and not resumed.reward_panel.visible,
        "a reopened game offers resume before showing a board or overwriting the save")
    _press_start_menu(resumed, "ResumeCampaign")
    check(resumed.state.player == 2 and resumed.handoff.visible and not resumed.board.is_visible_in_tree()
        and resumed.handoff_label.text.contains("Pass to the Orange Kingdom"),
        "resuming a saved handoff waits before revealing the correct player's board")
    resumed.ready_button.pressed.emit()
    check(resumed.new_day_report.visible and not resumed.board.is_visible_in_tree(),
        "restored handoff shows the mandatory daily report before revealing the map")
    resumed.new_day_report.done.pressed.emit()
    check(resumed.board.is_visible_in_tree() and resumed.player_label.text.contains("Player 2")
        and resumed.state.selected_army(1).tile == Vector2i(5, 4)
        and not resumed.state.end_turn(1), "accepting the restored handoff preserves movement and turn ownership")
    resumed._open_campaign_menu(true)
    resumed.reward_choices.find_child("NewCampaign", false, false).pressed.emit()
    check(resumed.state.player == 1 and resumed.state.selected_army(1).tile == Vector2i(4, 4)
        and CampaignSave.read(path).awaiting_handoff, "starting a new campaign leaves the saved slot intact")

    var broken := FileAccess.open(path, FileAccess.WRITE)
    broken.store_32(0)
    broken.close()
    var active: Dictionary = resumed.state.snapshot()
    resumed.campaign_button.pressed.emit()
    resumed.reward_choices.find_child("ResumeCampaign", false, false).pressed.emit()
    check(resumed.reward_panel.visible and resumed.reward_choices.get_child(-1).text.contains("Could not read")
        and resumed.state.snapshot() == active, "an unusable save reports the problem and preserves the running game")
    resumed.free()
    DirAccess.remove_absolute(path)

func _test_campaign_introduction() -> void:
    var instance = _new_main_scene(true)
    root.add_child(instance)
    await process_frame
    var intro = instance.campaign_introduction
    var presentation := FileAccess.get_file_as_string("res://docs/PRESENTATION.md")
    check(not intro.visible and instance.start_menu.visible, "launch opens the main menu without the introduction")
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewCampaign", false, false).pressed.emit()
    check(intro.visible and not instance.board.is_visible_in_tree() and not instance.reward_panel.visible
        and instance.state.scenario_id == GameState.EXTRA_SMALL and instance.state.day == 1,
        "a new campaign shows the introduction before the first playable turn")
    var paragraphs_match: bool = intro.PARAGRAPHS.size() == 3
    for paragraph: String in intro.PARAGRAPHS:
        paragraphs_match = paragraphs_match and presentation.contains("> " + paragraph)
        paragraphs_match = paragraphs_match and intro.story.text.contains(paragraph)
    check(paragraphs_match and intro.begin_button.text == "Begin Campaign"
        and intro.skip_button.text == "Skip Introduction",
        "the introduction shows the approved text with Begin Campaign and Skip Introduction")
    var previous_size := root.size
    root.size = Vector2i(390, 664)
    await process_frame
    var viewport: Rect2 = intro.get_viewport_rect()
    var pixels_per_unit := float(root.size.y) / viewport.size.y
    var intro_fits: bool = viewport.encloses(intro.story.get_global_rect())
    for button: Button in [intro.begin_button, intro.skip_button]:
        intro_fits = intro_fits and viewport.encloses(button.get_global_rect()) \
            and button.size.y * pixels_per_unit >= 44
    check(intro_fits, "the introduction text and both 44-pixel touch targets fit a phone with the browser bars showing")
    root.size = previous_size
    await process_frame
    var opening: Dictionary = instance.state.snapshot()
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    check(instance.state.snapshot() == opening and not instance.handoff.visible,
        "End Turn is ignored while the introduction is open")
    intro.begin_button.pressed.emit()
    check(not intro.visible and instance.board.is_visible_in_tree() and instance.state.snapshot() == opening
        and instance.player_label.text == "Player 1 · Blue Kingdom", "Begin Campaign opens the unchanged first turn")

    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewSmallCampaign", false, false).pressed.emit()
    var small_opening: Dictionary = instance.state.snapshot()
    check(intro.visible and instance.state.scenario_id == GameState.SMALL,
        "every new regular campaign shows the introduction")
    intro.skip_button.pressed.emit()
    check(not intro.visible and instance.board.is_visible_in_tree() and instance.state.snapshot() == small_opening,
        "Skip Introduction opens the same unchanged first turn")

    instance._open_campaign_menu(true)
    var computer: OptionButton = instance.reward_choices.find_child("CampaignComputer", true, false)
    computer.select(computer.get_item_index(1))
    instance.reward_choices.find_child("NewCampaign", false, false).pressed.emit()
    check(intro.visible and not instance.handoff.visible and instance.state.is_computer_turn(),
        "a computer-first campaign waits for the introduction before the computer plays")
    intro.skip_button.pressed.emit()
    await _await_enemy_turn(instance)
    check(not instance.handoff.visible and instance.state.player == 2 and instance.state.day == 1,
        "after the introduction the computer's first turn plays in the open and returns control to the human")
    for frame in range(6):
        await process_frame
    check(instance.state.player == 2 and not instance.handoff.visible,
        "the computer hands the first human turn over after the introduction without a pass-the-device screen")
    instance._save_at_handoff()
    var save_path: String = instance.campaign_path
    instance.free()

    instance = _new_main_scene(true)
    instance.campaign_path = save_path
    root.add_child(instance)
    await process_frame
    _press_start_menu(instance, "ResumeCampaign")
    check(not instance.campaign_introduction.visible and not instance.handoff.visible,
        "resuming a saved campaign skips the introduction")
    instance.ready_button.pressed.emit()
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewStandardCampaign", true, false).pressed.emit()
    instance.campaign_setup._start()
    check(instance.campaign_introduction.visible and not instance.campaign_setup.visible
        and not instance.board.is_visible_in_tree() and instance.state.scenario_id == GameState.STANDARD,
        "a configured Standard campaign shows the introduction before its first turn")
    instance.campaign_introduction.begin_button.pressed.emit()
    check(instance.board.is_visible_in_tree() and instance.state.player == 1,
        "the Standard campaign begins on its first human turn")
    instance.free()
    DirAccess.remove_absolute(save_path)

    instance = _new_main_scene(true)
    root.add_child(instance)
    await process_frame
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("StartTutorial", true, false).pressed.emit()
    check(not instance.campaign_introduction.visible and instance.board.is_visible_in_tree(),
        "the guided tutorial does not show the campaign introduction")
    instance.free()

func _test_small_start_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance.first_player_option.select(1)
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewSmallCampaign", false, false).pressed.emit()
    check(instance.state.scenario_id == GameState.SMALL and instance.board.state.map_size == Vector2i(40, 40)
        and instance.state.player == 2 and instance.board_and_controls.visible,
        "campaign menu starts a Small campaign with the configured first faction")
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewSeededCampaign", false, false).pressed.emit()
    var seed_field: LineEdit = instance.reward_choices.find_child("MapSeed", false, false)
    seed_field.text = "0"
    var start_seeded: Button = instance.reward_choices.find_child("StartSeededCampaign", false, false)
    start_seeded.pressed.emit()
    check(instance.reward_panel.visible and instance.state.scenario_id == GameState.SMALL,
        "an out-of-range map seed keeps the current campaign intact")
    seed_field.text = "12345"
    start_seeded.pressed.emit()
    check(instance.state.scenario_id == GameState.SEEDED_SMALL and instance.state.match_seed == 12345
        and instance.state.player == 2 and instance.board.state.map_size == Vector2i(40, 40),
        "generated Small starts with the entered seed and selected first faction")
    instance.campaign_button.pressed.emit()
    check(instance.reward_choices.get_child(0).text.contains("Map seed 12345"),
        "the campaign menu exposes the seed for replay")
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewCampaign", false, false).pressed.emit()
    check(instance.state.scenario_id == GameState.EXTRA_SMALL and instance.board.state.map_size == Vector2i(24, 24),
        "campaign menu switches back to Extra Small")
    instance.free()

## The computer may take the first turn (#609): the human then gets day 1 without a pass-the-device screen.
func _test_computer_starts_scene() -> void:
    var instance = _new_main_scene()
    root.add_child(instance)
    await process_frame
    for human in [1, 2]:
        var game: GameState = preload("res://tests/campaign_choices_acceptance.gd").configured(
            human, 3 - human, GameState.AiDifficulty.NORMAL)
        instance.reward_panel.hide()
        instance.state = game
        instance.board.state = game
        instance._refresh()
        instance._present_new_campaign()
        check(instance.enemy_turn_running and not instance.handoff.visible,
            "the computer's opening turn plays in view when seat %d is human" % human)
        var deadline := Time.get_ticks_msec() + 20000
        while instance.enemy_turn_running and Time.get_ticks_msec() < deadline:
            await process_frame
        check(not instance.enemy_turn_running and game.player == human and game.day == 1
            and not instance.handoff.visible, "seat %d then plays day 1" % human)
        if instance.new_day_report.visible:
            instance.new_day_report.finished.emit()
        check(instance.board.is_visible_in_tree() and game.selected_army(human).tile == game.factions[human].capital.tile
            and not game.reachable_tiles(human).is_empty(), "seat %d can move on day 1 after the computer opened" % human)
    instance.free()

func _test_standard_start_scene() -> void:
    var instance = _new_main_scene()
    root.add_child(instance)
    await process_frame
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewStandardCampaign", true, false).pressed.emit()
    var setup = instance.campaign_setup
    check(setup.visible and setup.colors.size() == 4 and not instance.board.is_visible_in_tree(),
        "the startup Standard setup shows four private faction rows")
    var before: Dictionary = instance.state.snapshot()
    setup.starter.select(2)
    setup._start()
    check(setup.feedback.visible and setup.feedback.text.contains("starting faction")
        and instance.state.snapshot() == before, "Standard rejects an AI starting seat without replacing the campaign")
    setup.controllers[2].select(0)
    setup.colors[2].select(setup.colors[0].selected)
    setup._start()
    check(setup.feedback.text.contains("different color") and instance.state.snapshot() == before,
        "Standard reports a duplicate color without replacing the campaign")
    setup.colors[2].select(2)
    setup.civilizations[2].select(0)
    setup.controllers[3].select(3)
    setup._start()
    check(not setup.visible and instance.board.is_visible_in_tree() and instance.state.scenario_id == GameState.STANDARD
        and instance.state.player == 3 and instance.player_label.text.contains("Green Kingdom")
        and instance.state.faction_label(1) == "Blue Kingdom" and instance.board.is_centered(),
        "Standard starts from the chosen same-civilization human seat with a centered regional map")
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    check(instance.state.player == 4 and instance.state.is_computer_turn()
        and not instance.board.is_visible_in_tree() and not instance.ready_button.visible,
        "the selected Hard AI seat plays behind the private handoff")
    for frame in range(6):
        await process_frame
    check(instance.state.player == 1 and instance.handoff.visible and instance.ready_button.visible
        and not instance.board.is_visible_in_tree(), "Standard hands off from Hard AI to the next human faction")
    instance._save_at_handoff()
    var save_path: String = instance.campaign_path
    var saved := CampaignSave.read(save_path)
    check(saved.error == OK and saved.awaiting_handoff and saved.state.first_player() == 3
        and saved.state.ai_difficulty(4) == GameState.AiDifficulty.HARD
        and saved.state.faction_label(3) == "Green Kingdom", "Standard persists the chosen setup and hidden handoff")
    instance.free()

    instance = _new_main_scene()
    instance.campaign_path = save_path
    root.add_child(instance)
    await process_frame
    _press_start_menu(instance, "ResumeCampaign")
    check(instance.handoff.visible and not instance.board.is_visible_in_tree()
        and instance.handoff_label.text.contains("Blue Kingdom"), "Standard resumes with the next faction's map hidden")
    instance.ready_button.pressed.emit()
    check(instance.new_day_report.visible and not instance.board.is_visible_in_tree(),
        "Standard restored handoff requires daily report acknowledgment")
    instance.new_day_report.done.pressed.emit()
    check(instance.board.is_visible_in_tree() and instance.board.is_centered() and instance.state.player == 1,
        "the resumed human sees their Standard region only after Ready")
    instance.state._finish_victory(1, GameState.CampaignOutcome.STEEL)
    instance._show_finished_campaign()
    var completed: Dictionary = instance.state.snapshot()
    var saved_bytes := FileAccess.get_file_as_bytes(save_path)
    instance._open_campaign_menu(true)
    var standard_button: Button = instance.reward_choices.find_child("NewStandardCampaign", true, false)
    check(standard_button != null and instance.state.snapshot() == completed
        and FileAccess.get_file_as_bytes(save_path) == saved_bytes,
        "the retained setup opens from a Standard ending without changing the finished game or its save slot")
    var two_seat_opponent: OptionButton = instance.reward_choices.find_child("CampaignComputer", true, false)
    check(two_seat_opponent != null and two_seat_opponent.get_selected_id() == 0,
        "an AI in seat four does not leak into the two-seat campaign options")
    if standard_button != null:
        standard_button.pressed.emit()
        setup = instance.campaign_setup
        check(setup.visible and setup.controllers.size() == 4,
            "a new Standard campaign from a victory uses the four-seat setup")
        setup.starter.select(2)
        setup.controllers[2].select(0)
        setup.controllers[3].select(3)
        setup._start()
        check(instance.state.campaign_outcome == GameState.CampaignOutcome.ONGOING
            and instance.state.player == 3 and instance.state.ai_difficulty(4) == GameState.AiDifficulty.HARD
            and instance.state.factions[4].gold == 1000 and FileAccess.get_file_as_bytes(save_path) == saved_bytes,
            "the configured rematch applies the new starter and Hard opening resources while preserving the save slot")
    instance.free()
    DirAccess.remove_absolute(save_path)

func _test_large_start_scene() -> void:
    var instance = _new_main_scene()
    root.add_child(instance)
    await process_frame
    instance._open_campaign_menu(true)
    instance.reward_choices.find_child("NewLargeCampaign", true, false).pressed.emit()
    var setup = instance.campaign_setup
    check(setup.visible and setup.controllers.size() == 6 and not instance.board.is_visible_in_tree(),
        "Large opens the shared six-faction setup")
    setup.starter.select(4)
    setup.controllers[4].select(0)
    setup.civilizations[4].select(0)
    setup.controllers[5].select(3)
    setup._start()
    check(instance.state.scenario_id == GameState.LARGE and instance.state.factions.size() == 6
        and instance.state.player == 5 and instance.board.is_centered()
        and instance.player_label.text.contains("Yellow Kingdom"),
        "Large begins in the chosen fifth faction's region")
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    check(instance.state.player == 6 and instance.state.is_computer_turn()
        and not instance.board.is_visible_in_tree() and not instance.ready_button.visible,
        "the sixth Large faction takes its Hard AI turn with the map hidden")
    for frame in range(6):
        await process_frame
    check(instance.state.player == 1 and instance.handoff.visible and instance.ready_button.visible
        and not instance.board.is_visible_in_tree(), "Large hands off privately to the next human")
    instance._save_at_handoff()
    var save_path: String = instance.campaign_path
    var saved := CampaignSave.read(save_path)
    check(saved.error == OK and saved.awaiting_handoff and saved.state.first_player() == 5
        and saved.state.ai_difficulty(6) == GameState.AiDifficulty.HARD,
        "the Large scene saves the chosen fifth starter and sixth Hard seat")
    instance.free()

    instance = _new_main_scene()
    instance.campaign_path = save_path
    root.add_child(instance)
    await process_frame
    _press_start_menu(instance, "ResumeCampaign")
    check(instance.handoff.visible and not instance.board.is_visible_in_tree(),
        "Large resumes on the concealed handoff")
    instance.ready_button.pressed.emit()
    check(instance.new_day_report.visible and not instance.board.is_visible_in_tree(),
        "Large restored handoff requires daily report acknowledgment")
    instance.new_day_report.done.pressed.emit()
    check(instance.board.is_visible_in_tree() and instance.board.is_centered() and instance.state.player == 1,
        "Ready reveals the incoming human's Large region")
    instance.free()
    DirAccess.remove_absolute(save_path)

func _test_computer_opponent() -> void:
    var human_game := GameState.new()
    var untouched := human_game.snapshot()
    check(not ComputerOpponent.play_turn(human_game) and human_game.snapshot() == untouched,
        "a computer turn cannot run in a hot-seat campaign")
    var game := GameState.new(1, 42)
    game.computer_faction = 1
    game.locations.clear()
    var site := Vector2i(8, 4)
    game.hamlets[site] = GameState.Scenario.Settlement.create(site, "Orc", 0, {"spearmen": 20})
    game.hamlets[site].name = "Bridge Hamlet"
    game.footprint_cells = GameState.Footprints.build(game.snapshot(), game.scenario_id, game.map_size)
    game._record_gate_orientation(game.factions, game.hamlets)
    var legacy_opponent := GameState.new()
    check(legacy_opponent.restore_snapshot(game.snapshot()), "computer controller is included in the campaign snapshot")
    check(ComputerOpponent.play_turn(game) and game.player == 2 and game.day == 1
        and game.hamlets[site].owner == 1 and game.battle_count > 0
        and game.factions[1].capital.garrison == {"spearmen": 10},
        "computer buys legal reinforcements, takes a nearby hamlet and ends its turn without touching the garrison")
    check(ComputerOpponent.play_turn(legacy_opponent) and legacy_opponent.snapshot() == game.snapshot(),
        "deterministic computer replay produces the same battle, economy and movement")
    var after := game.snapshot()
    check(not ComputerOpponent.play_turn(game) and game.snapshot() == after,
        "the computer cannot take the following human turn twice")
    for faction_id: int in [1, 2]:
        game = GameState.new(faction_id, 42, GameState.SEEDED_SMALL)
        game.computer_faction = faction_id
        var initial_vision: int = game.snapshot()._explored[faction_id].size()
        for _turn in range(6):
            if not ComputerOpponent.play_turn(game) or game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
                break
            game.end_turn(3 - faction_id)
        var final_vision: int = game.snapshot()._explored[faction_id].size()
        check(final_vision > initial_vision and game.battle_count > 0,
            "computer faction %d explores and fights in a generated campaign" % faction_id)
    game = GameState.new(1, 42, GameState.SMALL)
    game.computer_faction = 1
    var hidden_change := GameState.new(1, 42, GameState.SMALL)
    hidden_change.computer_faction = 1
    hidden_change.factions[2].armies[2].troops = {"dragons": 2}
    hidden_change.factions[2].capital.garrison = {"heavy_shooters": 2}
    ComputerOpponent.play_turn(game)
    ComputerOpponent.play_turn(hidden_change)
    check(hidden_change.factions[1] == game.factions[1] and hidden_change.battle_count == game.battle_count,
        "changing unseen enemy defenders does not affect computer decisions")
    game = _field_battle_fixture(42, Vector2i(5, 4))
    game.computer_faction = 1
    game.factions[2].capital.owner = 1
    check(ComputerOpponent.play_turn(game) and game.campaign_outcome == GameState.CampaignOutcome.STEEL
        and game.winner == 1, "a computer wins Steel through the shared field battle command")
    game = GameState.new()
    game.computer_faction = 1
    var army := game.selected_army(1)
    army.tile = Vector2i(15, 13)
    game.locations[army.tile].guarded = false
    GameState.Artifacts.receive(army.heroes[0], GameState.Artifacts.SWORD)
    GameState.Artifacts.receive(army.heroes[0], GameState.Artifacts.HELM)
    check(ComputerOpponent.play_turn(game) and game.victory_progress(1).relics == 3
        and game.campaign_outcome == GameState.CampaignOutcome.CROWN,
        "an XS computer collecting the last relic wins immediately")

func _test_computer_crown_assembly() -> void:
    var standard := GameState.new(1, 42, GameState.STANDARD)
    standard.ai_difficulties = {1: GameState.AiDifficulty.NORMAL}
    standard.buried_relic_recovered = true
    var army := standard.selected_army(1)
    var ally := GameState.Heroes.create(100, "Warlord", "Hero 100")
    army.heroes.append(ally)
    var required: Array = GameState.SCENARIOS[GameState.STANDARD].crown_relics()
    for relic: String in required.slice(0, 3):
        GameState.Artifacts.receive(army.heroes.front(), relic)
    for relic: String in required.slice(3):
        GameState.Artifacts.receive(ally, relic)
    ally.level = 20
    army.troops = {"spearmen": standard.leadership(army)}
    standard._update_scouting(1)
    check(not standard.exchange_artifact(1, ally.id, army.heroes.front().id, GameState.Artifacts.HELM),
        "a full stack cannot transfer a Helm whose current wearer supplies more leadership")
    check(standard.known_forge_tile(1) == Vector2i(-1, -1)
        and ComputerOpponent.play_turn(standard)
        and standard.carried_crown_relics(ally) == required
        and standard.campaign_outcome == GameState.CampaignOutcome.ONGOING,
        "a computer can consolidate within one army before it learns the Forge location")
    for faction_id: int in [2, 3, 4]:
        standard.end_turn(faction_id)
    army.tile = standard.burial_tile
    standard._update_scouting(1)
    check(ComputerOpponent.play_turn(standard) and standard.winner == 1
        and standard.campaign_outcome == GameState.CampaignOutcome.CROWN
        and standard.carried_crown_relics(ally) == required,
        "the Standard computer exchanges within the army and forges while other factions survive")

    var large := GameState.new(1, 42, GameState.LARGE)
    large.ai_difficulties = {1: GameState.AiDifficulty.HARD}
    large.buried_relic_recovered = true
    var forge := large.burial_tile
    for offset_y in range(-4, 5):
        for offset_x in range(-6, 7):
            var tile := forge + Vector2i(offset_x, offset_y)
            if large.terrain.has(tile):
                large.terrain[tile] = Terrain.GRASSLAND
                large.locations.erase(tile)
    # The reassembly fixture measures troop conservation without combat.
    for id in large.locations.keys():
        if GameState.Guardians.hostile(large.locations[id]):
            large.locations.erase(id)
    required = GameState.SCENARIOS[GameState.LARGE].crown_relics()
    army = large.selected_army(1)
    army.tile = forge + Vector2i(-4, 0)
    army.heroes.append(GameState.Heroes.create(100, "Warlord", "Hero 100"))
    army.heroes.append(GameState.Heroes.create(101, "Warlord", "Hero 101"))
    large._ensure_army_number(1, army)
    for relic: String in [required[0], required[1], required[6]]:
        GameState.Artifacts.receive(army.heroes.front(), relic)
    army.troops = {"spearmen": large.leadership(army)}
    army.troop_origins = {}
    var donor := Scenario.create_warlord_army(102, forge + Vector2i(4, 0), {})
    donor.heroes.append(GameState.Heroes.create(103, "Warlord", "Hero 103"))
    donor.heroes.append(GameState.Heroes.create(104, "Warlord", "Hero 104"))
    for relic: String in required.slice(2, 4):
        GameState.Artifacts.receive(donor.heroes.front(), relic)
    donor.troops = {"spearmen": large.leadership(donor)}
    var second_donor := Scenario.create_warlord_army(105, forge + Vector2i(0, 3), {})
    for relic: String in required.slice(4, 6):
        GameState.Artifacts.receive(second_donor.heroes.front(), relic)
    var blocker := Scenario.create_warlord_army(106, forge, {})
    check(large.add_scenario_army(1, donor) and large.add_scenario_army(1, second_donor)
        and large.add_scenario_army(1, blocker)
        and large.victory_progress(1) == {"relics": 7, "total_relics": 7, "rivals": 5},
        "the six-faction fixture splits seven relics across three armies and stations an ally at the Forge")
    var initial_troops: int = army.troops.spearmen + donor.troops.spearmen
    var before := large.snapshot()
    var replay := GameState.new()
    check(replay.restore_snapshot(before), "the split-relic computer state restores from a snapshot")
    _run_crown_test_turns(large)
    _run_crown_test_turns(replay)
    var armies: Dictionary = large.factions[1].armies
    var carrier: Dictionary = armies.get(large.army_id_at(1, forge), {})
    check(large.winner == 1 and large.campaign_outcome == GameState.CampaignOutcome.CROWN
        and large.victory_progress(1).rivals == 5 and not carrier.is_empty()
        and carrier.heroes.any(func(hero: Dictionary) -> bool: return large.carried_crown_relics(hero) == required),
        "Large reassembles split holdings through legal army movement and forging with five rivals still alive")
    var surviving_spearmen := 0
    for stack: Dictionary in armies.values():
        surviving_spearmen += int(stack.troops.get("spearmen", 0))
    check(large.active_hero_count(1) == 8 and surviving_spearmen == initial_troops
        and armies.values().all(func(stack: Dictionary) -> bool:
            return (stack.heroes.size() <= GameState.ARMY_HERO_LIMIT
                and Movement.leadership_used(stack.troops) <= large.leadership(stack))),
        "splitting full stacks preserves the heroes, troops and leadership limits")
    check(replay.snapshot() == large.snapshot(), "computer consolidation replays deterministically after restore")

func _run_crown_test_turns(game: GameState) -> void:
    for _turn in range(30):
        if game.campaign_outcome != GameState.CampaignOutcome.ONGOING:
            return
        if game.player == 1:
            ComputerOpponent.play_turn(game)
        else:
            game.end_turn(game.player)

func _test_saved_controllers() -> void:
    var path := "user://test-ai-settings-%d.save" % Time.get_ticks_usec()
    var game := GameState.new(2, 456, GameState.SMALL)
    var difficulties := GameState.AiDifficulty
    game.ai_difficulties = {1: difficulties.HARD, 2: difficulties.EASY}
    check(CampaignSave.write(game, true, path) == OK, "independent AI difficulties can be saved during a handoff")
    var restored := CampaignSave.read(path)
    check(restored.error == OK and restored.awaiting_handoff and restored.state.snapshot() == game.snapshot()
        and restored.state.is_computer_turn(), "resuming preserves both controllers, difficulties and the active seat")
    var invalid := game.snapshot()
    invalid.ai_difficulties[42] = difficulties.NORMAL
    check(not game.restore_snapshot(invalid), "controller settings for an absent faction are rejected")
    invalid = game.snapshot()
    invalid.ai_difficulties[2] = 42
    check(not game.restore_snapshot(invalid), "an unsupported AI difficulty is rejected")

    var legacy := game.snapshot()
    legacy.erase("ai_difficulties")
    legacy.computer_faction = 2
    var payload := var_to_bytes({"campaign": legacy, "awaiting_handoff": true})
    var file := FileAccess.open(path, FileAccess.WRITE)
    file.store_32(CampaignSave.MAGIC)
    file.store_32(5)
    file.store_buffer(CampaignSave._digest(payload))
    file.store_buffer(payload)
    file.close()
    restored = CampaignSave.read(path)
    game.ai_difficulties = {2: difficulties.NORMAL}
    check(restored.error == OK and restored.awaiting_handoff and restored.state.snapshot() == game.snapshot()
        and restored.state.is_computer_turn(), "a version-five computer seat resumes at Normal with the same progress")
    DirAccess.remove_absolute(path)

## The default single-player game plays the rival's turn in the open (banner and cues); wait for it to finish.
func _await_enemy_turn(instance) -> void:
    ReducedMotion.override = 1
    for _frame in range(240):
        if not instance.enemy_turn_running:
            break
        await process_frame
    await process_frame

func _test_computer_handoff_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance._open_campaign_menu(true)
    var starter: OptionButton = instance.reward_choices.find_child("CampaignFirst", true, false)
    var opponent: OptionButton = instance.reward_choices.find_child("CampaignComputer", true, false)
    starter.select(starter.get_item_index(2))
    opponent.select(opponent.get_item_index(2))
    instance.reward_choices.find_child("NewSmallCampaign", false, false).pressed.emit()
    check(not instance.handoff.visible,
        "a computer opening turn plays without a pass-the-device screen")
    await _await_enemy_turn(instance)
    check(instance.state.computer_faction == 2 and instance.state.first_player() == 2 and instance.state.player == 1
        and instance.state.day == 1 and not instance.handoff.visible,
        "computer can start the campaign independently and return control to the human")
    if instance.new_day_report.visible:
        instance.new_day_report.done.pressed.emit()
    check(instance.board.is_visible_in_tree() and not instance.handoff.visible,
        "the human's own map is shown after the computer's turn")
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    await _await_enemy_turn(instance)
    check(instance.state.player == 1 and instance.state.day == 2, "ending the human turn plays the computer turn and returns to the human")
    var waiting := GameState.new()
    waiting.computer_faction = 2
    var ended := waiting.end_turn(waiting.player)
    check(ended and waiting.is_computer_turn(), "a computer turn is pending after the human ends the day")
    var snapshot: Dictionary = waiting.snapshot()
    var pending := GameState.new()
    check(pending.restore_snapshot(snapshot) and CampaignSave.write(pending, true, instance.campaign_path) == OK,
        "saving a pending computer turn preserves the assigned computer seat")
    var path: String = instance.campaign_path
    instance.queue_free()
    await process_frame
    instance = _new_main_scene()
    instance.campaign_path = path
    _mount_campaign_fixture(instance)
    await process_frame
    _press_start_menu(instance, "ResumeCampaign")
    check(not instance.handoff.visible and instance.state.player == 1,
        "loading a pending computer turn plays it at once and returns to the human")
    await _await_enemy_turn(instance)
    check(instance.state.day == 2 and instance.state.player == 1 and not instance.handoff.visible,
        "loading a pending computer turn runs it exactly once")
    DirAccess.remove_absolute(path)
    instance.queue_free()
    await process_frame

func _test_consecutive_computer_turns() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    # Keep the human seat alive for this turn-order test. Hard can now
    # collect the nearby Scout Amulet and reach Blue on the same turn.
    game.factions[1].capital.garrison = {"archers": 15}
    game.factions[1].capital.garrison_origins = {"archers": {"Human": 15}}
    game.factions[3] = Scenario.create_faction("Human", Vector2i(7, 10), 3)
    game.factions[3].tavern = {"generation": 0, "last_recruit_day": 0, "previously_recruited": false}
    game.factions[3].excavations = {}
    game.factions[3].fragments = {}
    game.factions[3].recovered_relics = {}
    game.factions[3].captured_settlements = {}
    game._selected_armies[3] = 3
    game._explored[3] = {}
    game._refresh_candidates(3)
    game._update_scouting(3)
    game.ai_difficulties = {2: GameState.AiDifficulty.EASY, 3: GameState.AiDifficulty.HARD}
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    check(game.player == 1 and not instance.handoff.visible,
        "both computer seats play in one pass with no pass-the-device screen")
    await _await_enemy_turn(instance)
    check(game.player == 1 and game.day == 2 and not instance.handoff.visible,
        "consecutive computer turns stop at the next human turn")
    instance.queue_free()
    await process_frame

func _test_first_capture_experience() -> void:
    var game := GameState.new(1, 42)
    var tile := Vector2i(5, 4)
    var capital: Dictionary = game.factions[2].capital
    capital.tile = tile
    capital.garrison.clear()
    var army := game.selected_army(1)
    army.heroes.append(GameState.Heroes.create(3, "Ranger", "Lysa"))
    var first := game.attack_settlement(1, tile)
    check(first.captured and first.capture_experience == 200 and not first.has("rewards")
        and army.heroes[0].experience == 100 and army.heroes[1].experience == 100
        and army.heroes[0].level_options.size() == 3 and army.heroes[1].level_options.size() == 3,
        "first capture shares 200 XP and opens level choices even when a capital is undefended")
    capital.owner = 2
    army.tile = Vector2i(4, 4)
    var repeat := game.attack_settlement(1, tile)
    check(repeat.captured and not repeat.has("capture_experience")
        and army.heroes[0].experience == 100 and army.heroes[1].experience == 100,
        "recapturing the same settlement grants no additional first-capture XP")

func _test_level_up_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var army: Dictionary = instance.state.selected_army(1)
    Tap.press(instance, army.tile)
    var hero: Dictionary = army.heroes[0]
    GameState.Heroes.add_experience(hero, 100, instance.state.match_seed)
    instance._open_troops()
    check(instance.troop_panel.level_up_button.visible, "army management exposes earned level choices")
    instance.troop_panel.level_up_button.pressed.emit()
    check(instance.reward_panel.visible and instance.reward_choices.get_child_count() == 5
        and instance.reward_choices.get_child(0).text.contains("Level 2"), "the choice screen shows level and all three options")
    instance.reward_choices.get_child(1).pressed.emit()
    check(hero.level == 2 and instance.troop_panel.visible and not instance.reward_panel.visible
        and not instance.troop_panel.level_up_button.visible, "selecting an improvement updates the hero and returns to management")
    instance._close_troops()
    check(instance.board.selected and instance.state.selected_army(1) == army,
        "level-up and closing management retain the selected army")
    instance.queue_free()
    await process_frame

func _field_battle_fixture(battle_seed: int, target: Vector2i) -> GameState:
    var game = GameState.new(1, battle_seed)
    var enemy: Dictionary = game.selected_army(2)
    enemy.tile = target
    enemy.troops = {}
    enemy.heroes[0].hp = 1
    return game

func _test_field_battle_scene() -> void:
    var instance = _new_main_scene()
    instance.state = _field_battle_fixture(42, Vector2i(5, 4))
    _mount_campaign_fixture(instance)
    await process_frame
    _click_tile(instance.board, Vector2i(4, 4))
    instance._on_tile_pressed(Vector2i(5, 4))
    check(instance.state.battle_count == 0 and instance.move_hint.text.contains("Victory")
        and instance.board.forecasts[0].kind == "field",
        "the first tap on an enemy army shows the forecast without starting the battle")
    instance._on_tile_pressed(Vector2i(5, 4))
    check(instance.move_hint.text.begins_with("Victory")
        and instance.state.selected_army(1).tile == Vector2i(5, 4) and instance.board.selected,
        "confirming an attack resolves the battle and keeps the surviving hero selected")
    var playback = instance.battle_report
    check(playback.visible and not instance.board.is_visible_in_tree()
        and playback.columns[0].text.contains("Blue Kingdom") and playback.columns[1].text.contains("Orange Kingdom"),
        "played battle opens a report with both factions")
    instance.find_child("EndTurn", true, false).pressed.emit()
    _confirm_end_turn_warning(instance)
    check(instance.state.player == 1 and playback.speed.item_count == 4,
        "the battle report blocks handoff and offers all four playback speeds")
    playback._set_speed(0)
    var cinematic: float = playback.timer.wait_time
    playback._set_speed(1)
    var normal: float = playback.timer.wait_time
    playback._set_speed(2)
    check(cinematic > normal and normal > playback.timer.wait_time,
        "cinematic, normal and fast playback run at different rates")
    playback._set_speed(3)
    check(playback.round_index == playback.report.rounds.size()
        and playback.columns[1].text.contains("Heroes · 0 left of 1")
        and instance.state.battle_count == 1,
        "instant playback shows final losses without resolving another battle")
    check(playback.columns[0].text.contains("50 gold") and playback.columns[0].text.contains("125")
        and not playback.columns[1].text.contains("Battle reward") and instance.state.factions[1].gold == 450,
        "playback displays the winner's gold and XP without replaying the payout")
    playback.done.pressed.emit()
    check(instance.board.selected, "closing battle results keeps the surviving hero selected")
    instance.find_child("EndTurn", true, false).pressed.emit()
    _confirm_end_turn_warning(instance)
    instance.ready_button.pressed.emit()
    check(instance.movement_label.text == "No field armies" and not instance.troop_button.visible,
        "handoff allows the defeated player to continue with their capital")
    instance.free()

func _test_capital_capture() -> void:
    var tile := Vector2i(5, 4)
    var game := GameState.new(1, 42)
    var capital: Dictionary = game.factions[2].capital
    capital.tile = tile
    capital.garrison.clear()
    capital.buildings.append("City Walls")
    capital.production.spearmen.days_remaining = 3
    capital.pending_construction = {"building": "Town Hall"}
    capital.pending_recruits = [{"class": "Warden"}]
    game.factions[2].gold = 720
    var undefended := game.attack_settlement(1, tile)
    check(undefended.captured and undefended.rounds.is_empty() and not undefended.has("rewards")
        and game.battle_count == 0
        and capital.owner == 1 and game.selected_army(1).tile == tile,
        "an undefended capital is captured immediately without consuming a combat seed")
    check(capital.civilization == "Human" and capital.buildings == ["Tavern", "Barracks", "City Walls"]
        and capital.production.spearmen == {"reserve": 0, "days_remaining": 3}
        and capital.occupation_turns == 1 and game.factions[2].gold == 720
        and not capital.has("pending_construction") and not capital.has("pending_recruits"),
        "capture preserves infrastructure, countdown and treasury while removing jobs and reserves")
    check(game.managed_settlement(1) == capital and game.transfer_at_capital(1, "spearmen", 3, false)
        and capital.garrison.spearmen == 3 and game.factions[1].capital.garrison.spearmen == 10,
        "new owner can manage the captured garrison from that capital")
    check(not game.can_attack_settlement(1, tile), "the occupying army cannot attack its own capital")

    game = _field_battle_fixture(42, tile)
    capital = game.factions[2].capital
    capital.tile = tile
    game.selected_army(1).heroes[0].attack = 100
    game.selected_army(2).heroes[0].backpack.append(GameState.Artifacts.RING)
    game.selected_army(1).heroes[0].backpack.append_array([GameState.Artifacts.HELM, GameState.Artifacts.SWORD])
    var defended := game.attack_settlement(1, tile)
    check(game.campaign_outcome == GameState.CampaignOutcome.CROWN and game.winner == 1
        and game.selected_army(1).heroes[0].backpack.count(GameState.Artifacts.RING) == 1,
        "capturing the final city conserves the defeated hero's Ring and awards Crown before Steel")
    var first: Dictionary = defended.rounds[0]
    check(defended.captured and is_equal_approx(first.defender_raw / first.defender_multiplier, 21.0)
        and capital.garrison.is_empty() and game.selected_army(2).is_empty(),
        "defending garrison and visiting army both attack before conquest")

    game = _field_battle_fixture(42, tile)
    capital = game.factions[2].capital
    capital.tile = tile
    capital.buildings.append("City Walls")
    game.selected_army(1).troops = {}
    game.selected_army(1).heroes[0].hp = 1
    var hold := game.attack_settlement(1, tile)
    var defended_round: Dictionary = hold.rounds[0]
    check(not hold.captured and hold.outcome == Battle.Outcome.DEFENDER_WINS and capital.owner == 2
        and is_equal_approx(defended_round.defender_loss.hp, defended_round.attacker_raw / 1.65),
        "City Walls defend the capital and a defeated assault leaves ownership intact")

    game = _field_battle_fixture(42, tile)
    capital = game.factions[2].capital
    capital.tile = tile
    capital.garrison.clear()
    game.selected_army(1).troops = {}
    game.selected_army(1).heroes[0].hp = 1
    var mutual := game.attack_settlement(1, tile)
    check(mutual.outcome == Battle.Outcome.MUTUAL_ELIMINATION and not mutual.captured and capital.owner == 2
        and not mutual.has("rewards") and game.factions[1].gold == 400 and game.factions[2].gold == 400,
        "mutual elimination leaves the capital with its prior owner")

func _test_hamlet_capture() -> void:
    var settlement_factory = preload("res://scripts/core/settlement.gd")
    var game := GameState.new(1, 42)
    var tile := Vector2i(8, 4)
    game.locations.clear()
    var hamlet := settlement_factory.create(tile, "Orc", 0, {"spearmen": 20})
    hamlet.name = "Bridge Hamlet"
    game.hamlets[tile] = hamlet
    game.footprint_cells = GameState.Footprints.build(game.snapshot(), game.scenario_id, game.map_size)
    game._record_gate_orientation(game.factions, game.hamlets)
    var home: Dictionary = game.factions[1].capital
    check(game.recruit_troops(1, home.tile, "spearmen", 12, true) and game.factions[1].gold == 280
        and home.garrison == {"spearmen": 10}, "the day-one reinforcements come from stock, without garrison withdrawal")
    game._update_scouting(1)
    var outward := game.settlement_gate_facing(tile)
    game.move_direction(1, Vector2i.RIGHT)
    game.move_hero(1, tile + outward)
    check(hamlet.buildings.is_empty() and hamlet.production.is_empty() and hamlet.garrison_capacity == 20
        and game.owned_settlements(1).size() == 1 and not game.move_direction(1, -outward)
        and game.can_attack_settlement(1, tile), "a neutral hamlet has only its defense garrison and blocks movement")
    var battle := game.attack_settlement(1, tile)
    check(battle.captured and battle.neutral_name == "Bridge Hamlet" and battle.capture_experience == 200
        and hamlet.owner == 1 and hamlet.civilization == "Orc" and hamlet.garrison.is_empty()
        and game.managed_settlement(1) == hamlet, "day-one conquest gains the hamlet and preserves its civilization")
    check(game.daily_income(1) == 200 and not game.start_construction(1, tile, "Barracks"),
        "occupation prevents immediate income and rebuilding")
    _advance_to_day(game, 2)
    check(game.daily_income(1) == 200 and hamlet.occupied_this_turn,
        "the hamlet contributes no income during its first owner turn")
    _advance_to_day(game, 3)
    check(game.daily_income(1) == 275 and game.start_construction(1, tile, "Barracks"),
        "the operational hamlet adds 75 gold per day and can build a Barracks")
    var save_path := "user://hamlet-%d.save" % Time.get_ticks_usec()
    check(CampaignSave.write(game, false, save_path) == OK, "the campaign saves its conquered hamlet")
    var loaded := CampaignSave.read(save_path)
    DirAccess.remove_absolute(save_path)
    check(loaded.error == OK and loaded.state.snapshot() == game.snapshot(),
        "saving preserves hamlet ownership and construction")
    _advance_to_day(game, 4)
    check(hamlet.production.spearmen == {"reserve": 16, "days_remaining": 5},
        "the new hamlet Barracks grants one batch under ordinary production rules")
    game.factions[2].capital.owner = 1
    game.factions[2].armies.clear()
    hamlet.owner = 2
    game._evaluate_victory()
    check(game.campaign_outcome == GameState.CampaignOutcome.ONGOING,
        "a faction that owns only a hamlet survives for Victory of Steel")

    game = GameState.new(1, 42)
    tile = Vector2i(5, 4)
    game.hamlets[tile] = settlement_factory.create(tile, "Orc", 0, {"spearmen": 20})
    game.selected_army(1).troops.clear()
    game.selected_army(1).heroes[0].hp = 1
    battle = game.attack_settlement(1, tile)
    check(battle.outcome == Battle.Outcome.DEFENDER_WINS and not battle.captured and game.hamlets[tile].owner == 0,
        "a neutral garrison can defend the hamlet without a player faction")

func _test_capital_capture_scene() -> void:
    var instance = _new_main_scene()
    var capital: Dictionary = instance.state.factions[2].capital
    capital.tile = Vector2i(5, 4)
    capital.garrison.clear()
    _mount_campaign_fixture(instance)
    await process_frame
    _click_tile(instance.board, Vector2i(4, 4))
    instance._on_tile_pressed(Vector2i(5, 4))
    check(capital.owner == 2 and instance.board.forecasts[0].kind == "settlement",
        "enemy capital shows the siege forecast on the map")
    instance._on_tile_pressed(Vector2i(5, 4))
    check(capital.owner == 1 and instance.move_hint.text == "Capital captured · 200 XP shared."
        and instance.troop_button.text == "Manage Capital" and instance.board.selected,
        "capturing the capital keeps the surviving hero selected")
    if instance.battle_report.visible:
        instance.battle_report.finished.emit()
    if instance.pending_capture.is_empty() and instance.reward_panel.visible:
        instance._leave_capture()
    check(instance.troop_button.visible and instance.kingdom_button.visible,
        "settlement management and kingdom navigation remain available with a selected hero")
    instance.troop_button.pressed.emit()
    check(instance.troop_panel.visible and instance.board.selected, "opening settlement management retains hero selection")
    instance._close_troops()
    instance.kingdom_button.pressed.emit()
    check(instance.kingdom_overview.visible and instance.board.selected, "opening kingdom overview retains hero selection")
    instance._close_kingdom()
    check(instance.board.selected, "closing management and kingdom overview retains hero selection")
    instance.free()

func _test_recruitment_and_production() -> void:
    var game = GameState.new()
    var faction: Dictionary = game.factions[1]
    var capital: Dictionary = faction.capital
    var tile: Vector2i = capital.tile
    var stocks: Dictionary = capital.production.spearmen
    var army: Dictionary = game.selected_army(1)
    var opening := faction.duplicate(true)
    check(not game.recruit_troops(2, tile, "spearmen", 1, true)
        and not game.recruit_troops(1, game.factions[2].capital.tile, "spearmen", 1, false)
        and not game.recruit_troops(1, tile, "spearmen", 13, true) and faction == opening,
        "invalid, inactive and hostile recruitment leave faction state unchanged")
    game.move_direction(1, Vector2i.RIGHT)
    check(not game.recruit_troops(1, tile, "spearmen", 1, true)
        and game.recruitment_limit(1, tile, "spearmen", false) == 12,
        "traveling armies cannot receive recruitment remotely")
    game.move_direction(1, Vector2i.LEFT)
    check(game.recruit_troops(1, tile, "spearmen", 12, true) and army.troops.spearmen == 20
        and faction.gold == 280 and stocks.reserve == 0 and stocks.days_remaining == 5
        and game.movement_left(1) == 28, "entire first batch costs 120 gold and preserves countdown and movement")
    check(game.transfer_at_capital(1, "spearmen", 10, true) and capital.garrison.is_empty()
        and army.troops == {"spearmen": 30, "archers": 8} and Movement.leadership_used(army.troops) == 46,
        "paid recruitment and full garrison withdrawal produce the TAD 46-leadership opening army")
    _advance_to_day(game, 2)
    capital.buildings.append("Archery Range")
    capital.production.archers = {"reserve": 8, "days_remaining": 5}
    _advance_to_day(game, 5)
    check(stocks == {"reserve": 0, "days_remaining": 1}, "Barracks has no replacement batch before Day 6")
    _advance_to_day(game, 6)
    check(stocks == {"reserve": 16, "days_remaining": 5}
        and capital.production.archers == {"reserve": 8, "days_remaining": 1},
        "Day 6 replenishes the starting Barracks and leaves the later range on its own countdown")
    _advance_to_day(game, 7)
    check(capital.production.archers == {"reserve": 16, "days_remaining": 5}
        and stocks.days_remaining == 4, "Day 7 replenishes the range independently")
    _advance_to_day(game, 16)
    check(stocks == {"reserve": 32, "days_remaining": 5},
        "full production discards excess without moving the Barracks schedule")
    faction.gold = 9
    check(not game.recruit_troops(1, tile, "spearmen", 1, false) and stocks.reserve == 32,
        "insufficient gold leaves the reserve intact")
    faction.gold = 400
    capital.garrison = {"spearmen": 30}
    check(not game.recruit_troops(1, tile, "spearmen", 1, false) and stocks.reserve == 32,
        "full garrison cannot receive additional troops")
    capital.occupation_turns = 1
    check(not game.recruit_troops(1, tile, "spearmen", 1, true) and stocks.reserve == 32,
        "occupation suspends recruitment")

func _advance_to_day(game: GameState, target_day: int) -> void:
    while game.day < target_day:
        game.end_turn(game.player)

func _test_responsive_troop_layout() -> void:
    var previous_size := root.size
    for window_size: Vector2i in [Vector2i(320, 568), Vector2i(844, 390), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1280, 720)]:
        root.size = window_size
        var instance = _new_main_scene()
        _mount_campaign_fixture(instance)
        await process_frame
        instance.troop_button.pressed.emit()
        await process_frame
        await process_frame
        var panel = instance.troop_panel
        var viewport: Rect2 = panel.get_viewport_rect()
        var scale := Vector2(root.size) / viewport.size
        var done: Button = panel.find_child("TroopDone", true, false)
        var fits: bool = viewport.encloses(panel.shell.content.get_global_rect()) and panel.shell.content.size.y > 0 \
            and viewport.encloses(done.get_global_rect()) and done.is_visible_in_tree() \
            and done.size.x * scale.x >= 43.5 and done.size.y * scale.y >= 43.5
        check(fits, "army management keeps a scrollable body and touch-sized Done at %s" % window_size)
        var slots = panel.settlement_slots
        var slot_bounds: Rect2 = slots.get_global_rect()
        var rosters_fit: bool = slot_bounds.position.x >= viewport.position.x \
            and slot_bounds.end.x <= viewport.end.x
        for control: Control in [slots.army_destination, slots.garrison_destination, slots.army_slots.get_child(0), slots.garrison_slots.get_child(0)]:
            rosters_fit = rosters_fit and control.size.y * scale.y >= 43.5 and control.size.x * scale.x >= 43.5
        check(rosters_fit, "side-by-side rosters fit horizontally with touch-sized targets at %s" % window_size)
        instance.free()
    root.size = previous_size

func _test_responsive_recruitment_layout() -> void:
    var previous_size := root.size
    for window_size: Vector2i in [Vector2i(320, 568), Vector2i(844, 390), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1280, 720)]:
        root.size = window_size
        var instance = _new_main_scene()
        _mount_campaign_fixture(instance)
        await process_frame
        instance.board_and_controls.hide()
        var panel = instance.recruitment_panel
        panel.open(instance.state, instance.state.factions[1].capital.tile)
        await process_frame
        await process_frame
        var viewport: Rect2 = panel.get_viewport_rect()
        var scale := Vector2(root.size) / viewport.size
        var fits: bool = viewport.encloses(panel.scroll.get_global_rect()) and panel.scroll.size.y > 0
        for button: Button in [panel.to_army, panel.to_garrison, panel.done]:
            fits = fits and button.is_visible_in_tree() and viewport.encloses(button.get_global_rect()) \
                and button.size.x * scale.x >= 43.5 and button.size.y * scale.y >= 43.5
        check(fits, "recruitment keeps purchase and Done actions visible and touch sized at %s" % window_size)
        instance.free()
    root.size = previous_size

func _test_recruitment_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance.troop_button.pressed.emit()
    instance.troop_panel.settlement_slots.open_recruitment.pressed.emit()
    var panel = instance.recruitment_panel
    check(panel.visible and panel.summary.text.contains("Available · 12 / 32"),
        "capital recruitment displays the available opening batch")
    var spearman: Texture2D = panel.troop_portrait.texture
    check(panel.troop_portrait.visible and spearman != null and spearman.resource_path.ends_with("troop-spearmen.png")
        and panel.capacity.text == "Army room 36 · Garrison room 20",
        "Human recruitment shows the source portrait and both receiving capacities before purchase")
    panel.quantity.value = 12
    check(panel.summary.text.contains("120 gold total"),
        "recruitment shows the selected quantity's total price")
    panel.to_army.pressed.emit()
    check(panel.summary.text.contains("Treasury · 280 gold") and panel.to_army.disabled
        and instance.state.selected_army(1).troops.spearmen == 20,
        "purchase updates the treasury, army and available reserve together")
    panel.find_child("RecruitmentDone", true, false).pressed.emit()
    check(instance.troop_panel.visible and not panel.visible, "Done returns to capital management")
    instance.free()

func _test_recruitment_capacity_warnings() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var settlement: Dictionary = game.factions[1].capital
    var army := game.selected_army(1)
    army.troops = {"spearmen": 59}
    settlement.garrison.spearmen = 28
    instance.troop_button.pressed.emit()
    instance.troop_panel.settlement_slots.open_recruitment.pressed.emit()
    var panel = instance.recruitment_panel
    panel.quantity.value = 3
    check(panel.to_army.disabled and panel.to_garrison.disabled and panel.restrictions.visible
        and panel.restrictions.text.contains("Army leadership allows 1 more.")
        and panel.restrictions.text.contains("Garrison capacity allows 2 more."),
        "recruitment explains army leadership and garrison capacity separately")
    panel.to_army.pressed.emit()
    check(game.factions[1].gold == 400 and settlement.production.spearmen.reserve == 12
        and army.troops.spearmen == 59, "an over-capacity purchase leaves the treasury, reserve and army intact")
    panel.quantity.value = 2
    check(panel.to_army.disabled and not panel.to_garrison.disabled, "a legal garrison remains available")
    panel.to_garrison.pressed.emit()
    check(settlement.garrison.spearmen == 30 and game.factions[1].gold == 380
        and settlement.production.spearmen.reserve == 10, "the alternative purchase uses the normal command")
    army.tile += Vector2i.RIGHT
    panel._refresh()
    check(panel.restrictions.text.contains("Bring the selected army")
        and panel.restrictions.text.contains("Garrison capacity allows 0"), "remote army and full garrison give distinct reasons")
    settlement.occupied_this_turn = true
    panel._refresh()
    check(panel.restrictions.text == "Recruitment paused during occupation."
        and panel.recruit_all_garrison.disabled and panel.recruit_all_visitor.disabled
        and panel.summary.text.contains("Production paused · 16 per batch"),
        "occupation reports paused production and the shared recruitment restriction")
    panel.recruit_all_panel.open_authoritative(game, settlement.tile, 0, "Garrison")
    check(panel.recruit_all_panel.confirm_button.disabled and not panel.recruit_all_panel.treasury_label.visible
        and not panel.recruit_all_panel.capacity_label.visible
        and panel.recruit_all_panel.feedback.text.contains("Recruitment is unavailable"),
        "an unavailable bulk preview does not present invented gold or capacity")
    settlement.occupied_this_turn = false
    panel._refresh()
    check(not panel.recruit_all_garrison.disabled, "Recruit All reopens after occupation ends")
    panel.recruit_all_panel.open_authoritative(game, settlement.tile, 0, "Garrison")
    check(panel.recruit_all_panel.treasury_label.visible and panel.recruit_all_panel.capacity_label.visible
        and panel.recruit_all_panel.treasury_label.text.contains("380 gold"),
        "a valid bulk preview restores authoritative treasury and capacity after an unavailable preview")
    settlement.garrison.spearmen = 10
    game.factions[1].gold = 5
    panel._refresh()
    check(panel.restrictions.text.contains("Treasury can afford 0"), "insufficient gold gives a price restriction")
    instance.free()

func _test_local_settlement_details() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var settlement: Dictionary = game.factions[1].capital
    check(game.start_construction(1, settlement.tile, "Archery Range"),
        "local settlement fixture starts an ordinary construction project")
    instance.troop_button.pressed.emit()
    var panel = instance.troop_panel
    var details: String = panel.summary.text
    var visitor: String = game.selected_army(1).heroes[0].name
    var candidates: Array = game.tavern_status(1, settlement.tile).candidates
    check(panel.visible and details.contains("Blue Capital") and details.contains("Hamlet")
        and details.contains("Income · 75 gold/day") and details.contains("Visiting heroes · " + visitor)
        and details.contains("Tavern candidates · " + candidates[0].name),
        "local management identifies the settlement, income, visiting heroes and Tavern candidates")
    check(details.contains("Barracks") and details.contains("Archery Range · 1d left")
        and details.contains("Recruitment reserves") and details.contains("12 / 32 available · 5d")
        and details.contains("Garrison 10 / 30") and details.contains("Spearmen · Army 8 · Garrison 10"),
        "local management distinguishes progress, reserves, garrison and troops in the visiting army")
    settlement.occupied_this_turn = true
    panel.open(game)
    details = panel.summary.text
    check(details.contains("Under occupation") and details.contains("Current income · 0")
        and details.contains("available · paused"), "occupied settlements show interrupted income and production")
    panel.build_button.pressed.emit()
    check(instance.construction_panel.visible, "the local action still opens construction details")
    instance.free()

func _test_construction() -> void:
    var game = GameState.new()
    var faction: Dictionary = game.factions[1]
    var home: Dictionary = faction.capital
    var tile: Vector2i = home.tile
    check(not game.start_construction(1, tile, "Barracks")
        and not game.start_construction(1, tile, "Stables")
        and not game.start_construction(2, tile, "Archery Range")
        and not game.start_construction(1, tile, "City Walls") and faction.gold == 400,
        "duplicate, prereq, inactive and unaffordable projects leave the treasury intact")
    check(game.start_construction(1, tile, "Archery Range")
        and not game.start_construction(1, tile, "Market") and faction.gold == 200
        and not home.production.has("archers"),
        "starting a project charges once and does not issue units before completion")
    game.end_turn(1)
    check(not home.buildings.has("Archery Range"), "a project waits for the owner's future faction turn")
    game.end_turn(2)
    check(home.buildings.has("Archery Range") and home.production.archers == {"reserve": 8, "days_remaining": 5}
        and home.production.spearmen == {"reserve": 12, "days_remaining": 4},
        "completion awards the full batch without ticking its new countdown")
    check(game.recruit_troops(1, tile, "archers", 8, true) and faction.gold == 200
        and home.production.archers == {"reserve": 0, "days_remaining": 5},
        "newly completed range permits purchase immediately")
    _advance_to_day(game, 7)
    check(home.production.archers == {"reserve": 8, "days_remaining": 5},
        "the range grants exactly one regular batch five days after completion")
    faction.gold = 5000
    var annex: Dictionary = game.factions[2].capital
    annex.owner = 1
    check(game.start_construction(1, tile, "Town Hall") and game.start_construction(1, annex.tile, "City Walls"),
        "different settlements may construct simultaneously")
    _advance_to_day(game, 9)
    check(annex.buildings.has("City Walls") and annex.garrison_capacity == 50
        and not home.buildings.has("Town Hall"),
        "projects finish on their own schedules and walls increase capacity")
    _advance_to_day(game, 10)
    check(home.garrison_capacity == 40 and game.start_construction(1, tile, "City Hall"),
        "Town Hall increases capacity and satisfies the city upgrade prerequisite")
    _advance_to_day(game, 13)
    check(home.buildings.has("City Hall") and not home.buildings.has("Town Hall")
        and home.garrison_capacity == 60 and not game.start_construction(1, tile, "Town Hall"),
        "City Hall replaces Town Hall and applies its combined garrison bonus")
    home.buildings.append("Stables")
    check(game.start_construction(1, tile, "Siege Workshop"),
        "City Hall satisfies the workshop's Town Hall prerequisite")

func _test_construction_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance.troop_button.pressed.emit()
    instance.troop_panel.build_button.pressed.emit()
    var panel = instance.construction_panel
    check(panel.cards.size() == GameState.Construction.BUILDINGS.size()
        and panel.cards["Barracks"].button.text.contains("Built")
        and panel.cards["Archery Range"].button.text.contains("Available")
        and panel.cards["Stables"].button.text.contains("Locked"),
        "building cards distinguish built, available and prerequisite-locked structures")
    panel.cards["Market"].button.pressed.emit()
    check(panel.building_option.get_item_text(panel.building_option.selected) == "Market"
        and panel.summary.text.contains("+50 gold per day"), "selecting a building card displays its rule-derived effect")
    instance.state.factions[1].gold = 100
    panel._refresh()
    check(panel.cards["Archery Range"].button.text.contains("Need gold")
        and not panel.cards["Archery Range"].button.text.contains("Locked")
        and panel.cards["Archery Range"].button.tooltip_text.contains("Needs 200 gold"),
        "unaffordable building cards explain their restriction")
    instance.state.factions[1].gold = 400
    panel.building_option.select(1)
    panel.building_option.item_selected.emit(1)
    check(panel.visible and panel.summary.text.contains("Cost · 200 gold")
        and panel.summary.text.contains("Requires · Barracks")
        and panel.summary.text.contains("Production · 8 Archers every 5 days"), "Build panel displays cost, prerequisite and authoritative production")
    check(panel.illustration.building == "Archery Range" and panel.illustration.civilization == "Human"
        and panel.illustration.PLANS.size() == GameState.Construction.BUILDINGS.size(),
        "the construction panel displays the Human building and covers every shared building definition")
    panel.start_button.pressed.emit()
    check(panel.status_label.text.contains("Archery Range") and panel.status_label.text.contains("completes Day 2")
        and panel.start_button.disabled and instance.state.factions[1].gold == 200
        and panel.cards["Archery Range"].button.text.contains("Building"),
        "Build panel starts a project and shows its scheduled completion")
    panel.done_button.pressed.emit()
    check(instance.troop_panel.visible and not panel.visible, "Done returns to the capital controls")
    instance.troop_panel.find_child("TroopDone", true, false).pressed.emit()
    check(instance.gold_label.is_visible_in_tree() and instance.gold_label.text == "200",
        "returning to the map after a purchase shows the reduced treasury")
    instance.free()

func _test_responsive_kingdom_layout() -> void:
    var previous_size := root.size
    for window_size: Vector2i in [Vector2i(320, 568), Vector2i(844, 390), Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1280, 720)]:
        root.size = window_size
        var instance = _new_main_scene()
        _mount_campaign_fixture(instance)
        await process_frame
        instance._open_kingdom()
        await process_frame
        await process_frame
        var overview = instance.kingdom_overview
        var viewport: Rect2 = overview.get_viewport_rect()
        var scale_y: float = float(root.size.y) / viewport.size.y
        for tab in [0, 1, 2]:
            overview.tabs.current_tab = tab
            overview._refresh()
            await process_frame
            await process_frame
            var controls: Array[Control] = [overview.tabs, overview.details_scroll, overview.done]
            for control: Control in [overview.action, overview.map_button, overview.next_army, overview.next_city, overview.tavern,
                    overview.previous_entity, overview.next_entity, overview.targets, overview.recruitment_filter, overview.recruitment_sort]:
                if control.is_visible_in_tree():
                    controls.append(control)
            var fits := true
            for control: Control in controls:
                fits = fits and viewport.encloses(control.get_global_rect()) and control.size.y > 0
                if control is Button or control is TabBar:
                    fits = fits and control.size.y * scale_y >= 43.5
            for index in overview.tabs.tab_count:
                var tab_rect: Rect2 = overview.tabs.get_tab_rect(index)
                fits = fits and tab_rect.size.x * float(root.size.x) / viewport.size.x >= 43.5
            check(fits, "Kingdom tab %d keeps visible controls in bounds with touch targets at %s" % [tab, window_size])
        overview.done.pressed.emit()
        check(not overview.visible and instance.board.is_visible_in_tree(), "closing Kingdom returns to the map")
        instance.free()
    root.size = previous_size

func _test_kingdom_overview() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    instance.kingdom_button.pressed.emit()
    var overview = instance.kingdom_overview
    check(overview.visible and not instance.board.is_visible_in_tree()
        and overview.details.text.contains("Blue Capital") and not overview.details.text.contains("Orange Capital")
        and overview.heading.text.contains("200 gold/day"),
        "Kingdom Overview shows only the active faction's controlled settlements")
    var annex: Dictionary = game.factions[2].capital
    annex.owner = 1
    overview.open(game)
    check(overview.targets.item_count == 2 and overview.details.text.contains("Total available · 24 Spearmen"),
        "centralized recruitment summarizes both owned capitals")
    overview.tabs.current_tab = overview.Tab.SETTLEMENTS
    overview.tabs.tab_changed.emit(overview.Tab.SETTLEMENTS)
    overview.targets.select(0)
    var managed_tile: Vector2i = overview.targets.get_selected_metadata().tile
    overview.action.pressed.emit()
    check(instance.settlement_management.visible and instance.settlement_management.gate == managed_tile
        and not overview.visible
        and instance.settlement_management.summary.text.contains("Income ·")
        and instance.settlement_management.summary.text.contains("Defense strength ·")
        and instance.settlement_management.summary.text.contains("available"),
        "Kingdom settlement action opens the contextual management panel for the selected city")
    instance.settlement_management.finished.emit()
    check(overview.visible and overview.targets.get_selected_metadata().tile == managed_tile,
        "closing settlement management returns to the same Kingdom city")
    overview.tabs.current_tab = overview.Tab.SETTLEMENTS
    overview.tabs.tab_changed.emit(overview.Tab.SETTLEMENTS)
    var selected_city: Dictionary = overview.targets.get_selected_metadata()
    var expected_city: Variant = game.navigate_settlement(1, selected_city.tile, 1, false)
    var focus_before: Vector2i = instance.map_focus_tile
    overview.next_entity.pressed.emit()
    check(expected_city is Vector2i and overview.targets.get_selected_metadata().tile == expected_city
        and overview.visible and overview.tabs.current_tab == overview.Tab.SETTLEMENTS
        and instance.map_focus_tile == focus_before,
        "Next City selects the next owned city while preserving the overview tab and map focus")
    var prior_city: Vector2i = overview.targets.get_selected_metadata().tile
    var expected_actionable: Variant = game.navigate_settlement(1, prior_city, 1, true)
    overview.next_city.pressed.emit()
    check((expected_actionable == null and overview.targets.get_selected_metadata().tile == prior_city
        or expected_actionable is Vector2i and overview.targets.get_selected_metadata().tile == expected_actionable)
        and overview.visible and instance.map_focus_tile == focus_before,
        "Next Actionable City uses engine navigation without closing the overview or moving the camera")
    overview.previous_entity.pressed.emit()
    check(overview.visible and overview.tabs.current_tab == overview.Tab.SETTLEMENTS,
        "Previous City preserves the active settlement tab")
    overview.tabs.current_tab = overview.Tab.RECRUITMENT
    overview.tabs.tab_changed.emit(overview.Tab.RECRUITMENT)
    overview.targets.select(1)
    overview.action.pressed.emit()
    var recruitment = instance.settlement_management.recruit_tab
    var garrison_room: String = recruitment.garrison_button.text
    recruitment.rows["spearmen"].most.pressed.emit()
    var rival_spearman: Texture2D = recruitment.rows["spearmen"].portrait.texture
    check(recruitment.is_visible_in_tree() and not recruitment.army_button.visible and not recruitment.recruit_selected.disabled
        and recruitment.quantities == {"spearmen": 12} and recruitment.totals.text == "12 selected · 120 gold"
        and garrison_room == "To garrison 10/30"
        and rival_spearman == ArtAssets.troop_portrait("spearmen"),
        "central recruitment offers a legal maximum and disables remote army recruitment")
    recruitment.recruit_selected.pressed.emit()
    check(annex.garrison.spearmen == 22 and annex.production.spearmen.reserve == 0
        and game.factions[1].gold == 280,
        "overview maximum purchase uses the same reserve and treasury command")
    instance.settlement_management.back_button.pressed.emit()
    overview.tabs.current_tab = overview.Tab.SETTLEMENTS
    overview.tabs.tab_changed.emit(overview.Tab.SETTLEMENTS)
    overview.targets.select(1)
    var construction_city: Vector2i = overview.targets.get_selected_metadata().tile
    overview.action.pressed.emit()
    instance.settlement_management.tabs.current_tab = 2
    instance.settlement_management.tabs.tab_changed.emit(2)
    instance.settlement_management.build_tab.cards["Archery Range"].pressed.emit()
    var construction = instance.settlement_management.building_sheet
    construction.opened_at -= construction.GUARD_MS
    check(construction.city.civilization == "Human" and construction.building == "Archery Range"
        and instance.settlement_management.build_tab.cards["Archery Range"].picture.texture == ArtAssets.texture("building_archery_range_human")
        and construction.action.text == "Build · 200 gold",
        "a rival settlement keeps its architectural style and shared construction price under Human ownership")
    construction.action.pressed.emit()
    check(game.settlement_at(construction_city).pending_construction.building == "Archery Range"
        and game.factions[1].gold == 80,
        "settlement management can initiate construction at the selected owned capital")
    var other_tile := Vector2i(5, 4)
    game.add_scenario_army(1, Scenario.create_warlord_army(3, other_tile, {}))
    game.selected_army(1).heroes[0].history = [{"event": "Recruited"}]
    game.fallen_heroes[4] = {"faction": 1, "tile": other_tile,
        "hero": GameState.Heroes.create(4, "Warden", "Friendly Fallen")}
    game.fallen_heroes[4].hero.history = [{"event": "Fallen", "day": 2, "tile": other_tile}]
    game.fallen_heroes[5] = {"faction": 2, "tile": other_tile,
        "hero": GameState.Heroes.create(5, "Warden", "Hidden Opponent")}
    overview.tabs.current_tab = 2
    check(overview.details.text.contains("Hero 3") and overview.details.text.contains("Recruited")
        and overview.details.text.contains("Friendly Fallen") and overview.details.text.contains("Day 2")
        and not overview.details.text.contains("Hero 2") and not overview.details.text.contains("Hidden Opponent"),
        "Heroes tab shows friendly living and fallen histories and accepts older entries")
    overview.next_army.pressed.emit()
    check(instance.board.is_visible_in_tree() and instance.board.selected
        and game.selected_army(1).tile == other_tile, "Next Available Army selects a friendly army on the map")
    instance.kingdom_button.pressed.emit()
    overview.tabs.current_tab = overview.Tab.HEROES
    var other_army_id: int = game.army_id_at(1, other_tile)
    game.factions[1].armies[other_army_id].heroes.append(
        GameState.Heroes.create(6, "Ranger", "Scout"))
    game._ensure_army_number(1, game.factions[1].armies[other_army_id])
    game.factions[1].armies[other_army_id].troops = {"archers": 3}
    for index in overview.targets.item_count:
        if overview.targets.get_item_metadata(index).army_id == other_army_id:
            overview.targets.select(index)
            overview.targets.item_selected.emit(index)
            break
    overview.action.pressed.emit()
    check(instance.troop_panel.visible and instance.kingdom_detail
        and game.army_id_at(1, other_tile) == other_army_id
        and game.selected_army(1).tile == other_tile,
        "Manage opens shared Army Management for the selected roster entry")
    var shared_troop_entries := 0
    for line: String in instance.troop_panel.summary.text.split("\n"):
        shared_troop_entries += 1 if line.begins_with("Archers · Army") else 0
    check(instance.troop_panel.hero_tabs.get_child_count() == 2 and shared_troop_entries == 1,
        "combined armies show one shared roster and individual hero tabs")
    var scout_tab: Button = instance.troop_panel.hero_tabs.get_child(1)
    scout_tab.pressed.emit()
    check(instance.troop_panel.hero_details.text.contains("Scout · Ranger")
        and instance.troop_panel.hero_details.text.contains("Scouting"),
        "selecting a hero tab shows that hero's management details")
    var troop_panel = instance.troop_panel
    check(troop_panel.hero_card.get_index() < troop_panel.hero_tabs.get_index()
        and troop_panel.hero_tabs.get_index() < troop_panel.hero_details.get_index()
        and troop_panel.hero_details.get_index() < troop_panel.settlement_slots.get_index()
        and troop_panel.settlement_slots.get_index() < troop_panel.management_heading.get_index(),
        "portrait army details lead with the hero card, then tabs, details and the two-sided troop bar")
    check(troop_panel.card_title.text.contains("Scout") and troop_panel.card_leadership.max_value > 0,
        "the hero card shows the selected hero and a leadership bar")
    instance._close_troops()
    check(overview.visible and overview.tabs.current_tab == overview.Tab.HEROES,
        "closing Army Management returns to the Armies tab")
    instance.free()

func _test_kingdom_recruitment_filters() -> void:
    var instance = _new_main_scene()
    instance.state = GameState.new(1, 42, GameState.SMALL)
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var overview = instance.kingdom_overview
    var home: Dictionary = game.factions[1].capital
    var annex: Dictionary = game.factions[2].capital
    annex.owner = 1
    annex.buildings.append("Archery Range")
    annex.production.archers = {"reserve": 0, "days_remaining": 2}
    var hamlet: Dictionary = game.hamlets[Vector2i(9, 5)]
    hamlet.owner = 1
    hamlet.garrison = {"spearmen": 20}
    game.hamlets[Vector2i(6, 13)].owner = 1
    game.hamlets[Vector2i(6, 13)].garrison.clear()
    instance.kingdom_button.pressed.emit()
    check(overview.targets.item_count == 4 and overview.details.text.contains("0 / 16 available")
        and overview.details.text.contains("No recruitment buildings") and overview.heading.text.contains("Crown Relics 0 / 3"),
        "Kingdom recruitment distinguishes zero stock from missing buildings and shows Crown progress")
    overview.recruitment_filter.select(overview.Filter.STOCK)
    overview.recruitment_filter.item_selected.emit(overview.Filter.STOCK)
    check(overview.targets.item_count == 2 and overview.details.text.contains("Total available"),
        "stock filter excludes undeveloped hamlets and retains kingdom totals")
    overview.recruitment_filter.select(overview.Filter.VISITORS)
    overview.recruitment_filter.item_selected.emit(overview.Filter.VISITORS)
    check(overview.targets.item_count == 1 and overview.targets.get_selected_metadata() == home
        and overview.details.text.contains(game.selected_army(1).heroes[0].name), "visitor filter identifies the visiting hero")
    overview.recruitment_filter.select(overview.Filter.SPACE)
    overview.recruitment_filter.item_selected.emit(overview.Filter.SPACE)
    check(overview.targets.item_count == 3 and not overview.details.text.contains("Eastford"),
        "garrison space filter excludes a full hamlet")
    var archers_index: int = overview.Filter.TROOP + GameState.Production.LINES.keys().find("archers")
    overview.recruitment_filter.select(archers_index)
    overview.recruitment_filter.item_selected.emit(archers_index)
    check(overview.targets.item_count == 1 and overview.targets.get_selected_metadata() == annex,
        "troop-type filter finds a producer even at zero stock")
    overview.recruitment_filter.select(overview.Filter.RESTOCKED)
    overview.recruitment_filter.item_selected.emit(overview.Filter.RESTOCKED)
    check(overview.targets.item_count == 0 and overview.action.disabled,
        "opening reserves are not marked as newly replenished")
    _advance_to_day(game, 3)
    overview.open(game)
    check(overview.targets.item_count == 1 and overview.targets.get_selected_metadata() == annex
        and annex.turn_updates.restocked == PackedStringArray(["archers"]),
        "the replenishment filter follows an actual completed production batch")
    overview.recruitment_filter.select(overview.Filter.ALL)
    overview.recruitment_filter.item_selected.emit(overview.Filter.ALL)
    overview.recruitment_sort.select(overview.SortOrder.REPLENISHMENT)
    overview.recruitment_sort.item_selected.emit(overview.SortOrder.REPLENISHMENT)
    check(overview.targets.get_item_metadata(0) == home and overview.targets.get_selected_metadata() == annex,
        "replenishment sort orders by the next batch and retains the selected settlement")
    overview.recruitment_sort.select(overview.SortOrder.VALUE)
    overview.recruitment_sort.item_selected.emit(overview.SortOrder.VALUE)
    check(overview.targets.get_item_metadata(0) == annex, "recruitment value sorts more valuable stock first")
    overview.recruitment_sort.select(overview.SortOrder.STOCK)
    overview.recruitment_sort.item_selected.emit(overview.SortOrder.STOCK)
    check(overview.targets.get_item_metadata(0) == annex, "stock sorting puts the largest stock first")
    game.end_turn(1)
    overview.open(game)
    check(overview.recruitment_filter.selected == overview.Filter.ALL and overview.recruitment_sort.selected == overview.SortOrder.NAME
        and not overview.details.text.contains("Eastford"), "the overview resets filters and keeps settlement details private between players")
    instance.free()

func _test_kingdom_world_actions() -> void:
    var instance = _new_main_scene()
    instance.state = GameState.new(1, 42, GameState.SMALL)
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var overview = instance.kingdom_overview
    var home: Dictionary = game.factions[1].capital
    var hero: Dictionary = game.selected_army(1).heroes[0]
    GameState.Heroes.add_experience(hero, 100, game.match_seed)
    game.factions[1].gold = 900
    var candidate: Dictionary = game.tavern_status(1, home.tile).candidates[0]
    check(game.start_construction(1, home.tile, "Archery Range") and _stage_legacy_tavern_recruit(game, home.tile, candidate.id),
        "turn notification fixture schedules recruitment and construction through normal commands")
    _advance_to_day(game, 2)
    var updates: PackedStringArray = game.settlement_notices(home)
    check(updates.has("Archery Range completed") and updates.has("Archers replenished")
        and updates.has(candidate.name + " recruited") and game.settlement_notices(game.factions[2].capital).is_empty(),
        "notifications report only the active faction's completed turn events")
    var hamlet: Dictionary = game.hamlets[Vector2i(9, 5)]
    hamlet.owner = 1
    hamlet.garrison.clear()
    check(game.settlement_notices(hamlet) == PackedStringArray(["Undefended"]), "an empty settlement has a defense warning")
    instance.kingdom_button.pressed.emit()
    check(overview.details.text.contains("Archers replenished")
        and overview.details.text.contains("Undefended"), "settlement notices appear in the kingdom view")
    # Use the interior hamlet regardless of alphabetical order. Edge capitals clamp the camera.
    for index in overview.targets.item_count:
        if overview.targets.get_item_metadata(index).tile == hamlet.tile:
            overview.targets.select(index)
            break
    var target: Dictionary = overview.targets.get_selected_metadata()
    overview.map_button.pressed.emit()
    await process_frame
    await process_frame
    var cell: float = instance.board._cell_size()
    check(target.tile == hamlet.tile and instance.board.focus_tile == target.tile and instance.whole_map_button.visible
        and Rect2(Vector2.ZERO, instance.board.size).encloses(Rect2(instance.board._tile_center(target.tile, instance.board._origin(cell), cell) - Vector2.ONE * cell * 0.5, Vector2.ONE * cell)),
        "Show on Map brings the selected settlement fully into the viewport (the camera is clamped to the map)")
    instance.whole_map_button.pressed.emit()
    check(instance.board.is_far(), "Map shows the whole map again")
    instance.kingdom_button.pressed.emit()
    var marker_tile := Vector2i(4, 5)
    game.fallen_heroes[99] = {"hero": GameState.Heroes.create(99, "Warden", "Fallen Warden"),
        "tile": marker_tile, "faction": 1}
    overview.tabs.current_tab = overview.Tab.HEROES
    check(overview.details.text.contains("Level-up decision pending") and overview.details.text.contains("Resurrection 550 gold")
        and overview.selected_portrait.visible and overview.selected_portrait.texture != null,
        "hero overview displays portraits, progression choices and fallen resurrection prices")
    overview.targets.select(overview.targets.get_item_index(99))
    overview.targets.item_selected.emit(overview.targets.selected)
    overview.map_button.pressed.emit()
    check(instance.board.focus_tile == marker_tile and game.selected_army(1).heroes.has(hero),
        "a fallen hero can be centered without changing the living army selection")
    instance._end_turn()
    _confirm_end_turn_warning(instance)
    check(instance.handoff.visible and not instance.board.is_centered()
        and not instance.board.is_visible_in_tree(), "handoff clears focused map coordinates and conceals the map")
    game.end_turn(2)
    check(game.settlement_notices(home).is_empty(), "a later turn clears earlier production and completion notices")
    instance.free()

func _test_daily_income_and_occupation() -> void:
    for first in [1, 2]:
        var other: int = 3 - first
        var game = GameState.new(first)
        game.end_turn(first)
        check(game.factions[first].gold == 400 and game.factions[other].gold == 400,
            "neither faction earns recurring income on Day 1 for starter %d" % first)
        game.end_turn(other)
        check(game.factions[first].gold == 600 and game.factions[other].gold == 400,
            "Day 2 first income belongs to the faction beginning its turn")
        game.end_turn(first)
        check(game.factions[first].gold == 600 and game.factions[other].gold == 600,
            "both factions are paid once in each later round")

    var game = GameState.new()
    var home: Dictionary = game.factions[1].capital
    check(game.start_construction(1, home.tile, "Market"), "market can be funded on Day 1")
    _advance_to_day(game, 3)
    check(game.factions[1].gold == 450 and game.daily_income(1) == 250,
        "a completed market contributes to income on its first operational turn")
    home.buildings = ["Market", "City Hall"]
    var batch_cost := 0
    for line: Dictionary in GameState.Production.LINES.values():
        batch_cost += line.price * line.batch
    check(GameState.Economy.settlement_income(home) == 275
        and GameState.Economy.settlement_income(home) * 5 == batch_cost,
        "developed city income covers one full production cycle without the faction subsidy")

    game = GameState.new()
    var annex: Dictionary = game.factions[2].capital
    annex.tile = Vector2i(5, 4)
    annex.garrison.clear()
    annex.production.spearmen.days_remaining = 2
    var siege := game.attack_settlement(1, annex.tile)
    check(siege.captured and GameState.Economy.is_occupied(annex) and game.daily_income(1) == 200,
        "capture restricts the new settlement immediately")
    _advance_to_day(game, 2)
    check(game.factions[1].gold == 600 and annex.production.spearmen == {"reserve": 0, "days_remaining": 2}
        and not game.start_construction(1, annex.tile, "Archery Range"),
        "first owner turn skips the occupied settlement's income, production, and actions")
    _advance_to_day(game, 3)
    check(game.factions[1].gold == 875 and game.factions[2].gold == 400
        and annex.production.spearmen == {"reserve": 0, "days_remaining": 1},
        "second owner turn resumes normally without back pay and the landless faction earns no subsidy")
    _advance_to_day(game, 4)
    check(annex.production.spearmen == {"reserve": 16, "days_remaining": 5},
        "captured Barracks produces only when its preserved countdown ends")

    game = GameState.new()
    annex = game.factions[2].capital
    annex.tile = Vector2i(5, 4)
    annex.garrison.clear()
    annex.production.spearmen.days_remaining = 2
    game.attack_settlement(1, annex.tile)
    game.move_direction(1, Vector2i.LEFT)
    game.selected_army(2).tile = Vector2i(6, 4)
    game._update_scouting(2)
    game.end_turn(1)
    var recapture := game.attack_settlement(2, annex.tile)
    check(recapture.captured and annex.owner == 2 and annex.production.spearmen.reserve == 0,
        "recapture restarts occupation without generating a reserve")
    _advance_to_day(game, 2)
    game.end_turn(1)
    check(game.factions[2].gold == 400 and annex.production.spearmen.days_remaining == 2,
        "recaptured capital skips its next owner's faction turn")
    _advance_to_day(game, 3)
    game.end_turn(1)
    check(game.factions[2].gold == 600 and annex.production.spearmen.days_remaining == 1,
        "recaptured capital resumes ordinary income and countdown after occupation")

func _test_tavern_recruitment() -> void:
    var game = GameState.new(1, 42)
    var home: Dictionary = game.factions[1].capital
    var tile: Vector2i = home.tile
    var first: Dictionary = game.tavern_status(1, tile)
    var classes := []
    var ranger_id := 0
    for candidate: Dictionary in first.candidates:
        classes.append(candidate.class)
        if candidate.class == "Ranger":
            ranger_id = candidate.id
    classes.sort()
    check(classes == ["Ranger", "Warden"] and first.candidates == GameState.new(1, 42).tavern_status(1, tile).candidates,
        "the initial pair is deterministic and offers the two other classes")
    check(first.price == 500 and game.tavern_status(2, tile).is_empty()
        and not game.recruit_hero(1, tile, ranger_id), "Tavern rejects inactive access and insufficient gold")
    _advance_to_day(game, 2)
    check(game.move_direction(1, Vector2i.RIGHT), "the starting army vacates the selected gate")
    var before := game.snapshot()
    check(not game.recruit_hero(1, tile, -1) and game.snapshot() == before,
        "an invalid candidate leaves the full state unchanged")
    game.artifact_bags[tile] = [GameState.Artifacts.RING]
    check(game.recruit_hero(1, tile, ranger_id) and game.factions[1].gold == 100
        and not home.has("pending_recruits") and game.active_hero_count(1) == 2
        and game.artifact_bags.has(tile),
        "hire charges 500 gold and creates a hero immediately")
    before = game.snapshot()
    check(not game.recruit_hero(1, tile, ranger_id) and game.snapshot() == before,
        "a duplicate command leaves the full state unchanged")
    var restored := GameState.new()
    check(restored.restore_snapshot(before) and restored.snapshot() == before
        and not restored.recruit_hero(1, tile, ranger_id),
        "an immediate recruitment and its consumed candidate survive reload")
    restored.factions[1].gold = 1000
    var remaining_offer: Dictionary = restored.tavern_status(1, tile).candidates.front()
    var reloaded := restored.snapshot()
    check(restored.hero_recruitment_restriction(1, tile) == "This faction has already hired a hero today."
        and not restored.recruit_hero(1, tile, remaining_offer.id) and restored.snapshot() == reloaded,
        "reload preserves the daily limit for an affordable remaining candidate")
    var new_army := restored.visiting_army_id(tile)
    check(restored.select_army(1, new_army) and restored.move_direction(1, Vector2i.ONE),
        "a freshly recruited army can move on the same day")
    var annex: Dictionary = game.factions[2].capital
    annex.owner = 1
    var shared: Dictionary = game.tavern_status(1, annex.tile)
    check(shared.candidates == game.tavern_status(1, tile).candidates and shared.candidates.size() == 1
        and shared.price == 1000 and not game.recruit_hero(1, annex.tile, shared.candidates[0].id),
        "Taverns share the candidate pool, pending heroes affect price, and a faction hires only once per day")
    var ranger_army_id: int = game.army_id_at(1, tile)
    game.select_army(1, ranger_army_id)
    var ranger: Dictionary = game.selected_army(1)
    check(ranger.heroes[0].class == "Ranger" and ranger.heroes[0].level == 1 and ranger.troops.is_empty()
        and game.leadership(ranger) == 50 and game.movement_left(1) == 52 and not home.has("pending_recruits"),
        "a vacant gate receives a fresh Ranger with its full 13 MP")
    check(ranger.heroes[0].history == [{"event": "Recruited", "day": 2, "tile": tile}],
        "recruitment appears in history on the command day")
    check(game.tile_visibility(1, Vector2i.ZERO) == Visibility.VISIBLE,
        "the Ranger's wider scouting radius contributes to faction visibility")
    _advance_to_day(game, 4)
    var refreshed: Dictionary = game.tavern_status(1, tile)
    check(refreshed.candidates.size() == 2 and refreshed.candidates[0].id > first.candidates.back().id,
        "the shared pool refreshes on its third faction-turn interval")

    game = GameState.new()
    home = game.factions[1].capital
    check(game.add_scenario_army(1, Scenario.create_warlord_army(3, Vector2i(5, 4), {})),
        "hero cap setup adds a second active army")
    game.factions[1].gold = 1100
    var candidate_id: int = game.tavern_status(1, home.tile).candidates[0].id
    var visitor := game.selected_army(1)
    visitor.movement_spent = Vector2i(1, 2)
    check(game.recruit_hero(1, home.tile, candidate_id) and game.factions[1].gold == 100
        and visitor.heroes.size() == 2 and visitor.movement_spent == Vector2i(1, 2)
        and not game.add_scenario_army(1, Scenario.create_warlord_army(9, Vector2i(6, 4), {})),
        "the third hero costs 1000 gold, joins the visitor and preserves shared movement spent")
    check(visitor.combined_number == 1, "recruitment into a visiting army assigns its combined number")
    _advance_to_day(game, 2)
    check(game.active_hero_count(1) == 3 and game.hero_recruitment_restriction(1, home.tile) == "Faction hero limit reached.",
        "the recruitment cap prevents a fourth active hero")

    game = GameState.new()
    var enemy: Dictionary = game.factions[2]
    enemy.capital.tile = Vector2i(5, 4)
    enemy.capital.garrison.clear()
    enemy.gold = 600
    game.end_turn(1)
    candidate_id = game.tavern_status(2, enemy.capital.tile).candidates[0].id
    check(_stage_legacy_tavern_recruit(game, enemy.capital.tile, candidate_id), "defending faction queues a hero before the capture")
    game.end_turn(2)
    check(game.attack_settlement(1, enemy.capital.tile).captured and enemy.gold == 100
        and not enemy.capital.has("pending_recruits"), "capture cancels the enemy recruitment without refund")
    game.end_turn(1)
    check(game.active_hero_count(2) == 1, "canceled recruitment never creates a hero later")

# Reconstruct the paid job stored by v0.6 for compatibility and capture tests.
func _stage_legacy_tavern_recruit(game: GameState, tile: Vector2i, candidate_id: int) -> bool:
    if not game.hero_recruitment_restriction(game.player, tile).is_empty():
        return false
    var faction: Dictionary = game.factions[game.player]
    var index: int = faction.tavern.candidates.find_custom(func(candidate: Dictionary) -> bool:
        return candidate.id == candidate_id)
    if index < 0:
        return false
    faction.gold -= game.tavern_status(game.player, tile).price
    var candidate: Dictionary = faction.tavern.candidates.pop_at(index)
    var hero := GameState.Heroes.create(game._next_hero_id, candidate.class, candidate.name)
    game._next_hero_id += 1
    faction.tavern.last_recruit_day = game.day
    faction.tavern.previously_recruited = true
    game.settlement_at(tile).pending_recruits = [{"hero": hero, "completes_day": game.day + 1}]
    return true

func _test_tavern_fallen_roster() -> void:
    var game := GameState.new(1, 42)
    var faction: Dictionary = game.factions[1]
    var home: Vector2i = faction.capital.tile
    var tavern: Dictionary = faction.tavern
    var generation: int = tavern.generation
    var starter: Dictionary = game.selected_army(1).heroes.front()
    var future := GameState.Tavern.candidates(game.match_seed, 1, faction.civilization, generation,
        starter.class, false, [starter.name])
    var saved_offer: Dictionary = tavern.candidates[1].duplicate(true)
    var excluded: Dictionary = future[0] if future[0].name != saved_offer.name else future[1]
    var foreign: Dictionary = future[1] if excluded == future[0] else future[0]
    var stale_id: int = tavern.candidates[0].id
    tavern.candidates[0].name = excluded.name
    var fallen := GameState.Heroes.create(100, excluded.class, excluded.name)
    var other_fallen := GameState.Heroes.create(101, foreign.class, foreign.name)
    game._record_fallen(1, home, [fallen], [])
    game._record_fallen(2, game.factions[2].capital.tile, [other_fallen], [])
    game._next_hero_id = 102
    faction.gold = 1000

    var path := "user://tavern-fallen-roster-%d.save" % Time.get_ticks_usec()
    var written := CampaignSave.write(game, false, path)
    var loaded := CampaignSave.read(path)
    DirAccess.remove_absolute(path)
    check(written == OK and loaded.error == OK and loaded.state.snapshot() == game.snapshot(),
        "saved candidate and fallen hero identities survive the Tavern compatibility fixture")
    if written != OK or loaded.error != OK:
        return
    var resumed: GameState = loaded.state
    var old_pool := resumed.tavern_status(1, home)
    var before := resumed.snapshot()
    check(old_pool.candidates == [saved_offer] and old_pool.refresh_day == tavern.refresh_day
        and not resumed.recruit_hero(1, home, stale_id) and resumed.snapshot() == before
        and resumed.resurrection_options(1).front().id == fallen.id,
        "legacy duplicate offers are hidden and cannot be hired, while the fallen hero stays available for resurrection")

    var expected := GameState.Tavern.candidates(game.match_seed, 1, faction.civilization, generation,
        starter.class, false, [starter.name, fallen.name])
    _advance_to_day(resumed, tavern.refresh_day)
    var refreshed := resumed.tavern_status(1, home)
    check(refreshed.candidates == expected and refreshed.refresh_day == tavern.refresh_day + GameState.Tavern.REFRESH_DAYS
        and not refreshed.candidates.any(func(candidate: Dictionary) -> bool: return candidate.name == fallen.name),
        "seeded refresh reserves only the active faction's hero names, including its fallen heroes")
    check(resumed.recruit_hero(1, home, refreshed.candidates[0].id)
        and resumed.fallen_heroes.has(fallen.id) and resumed.active_hero_count(1) == 2,
        "eligible candidates are hireable while the original fallen hero and history remain intact")

func _test_unoccupied_capital_selection() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var home: Vector2i = game.factions[1].capital.tile
    Tap.press(instance, home)
    instance._step_direction(Vector2i.RIGHT)
    check(game.visiting_army_id(home) == 0, "the capital selection fixture moves its visitor away")
    instance._step_direction(Vector2i.ZERO)
    Tap.press(instance, home)
    check(instance.map_focus_tile == home and instance.inspecting_settlement and instance.troop_button.visible,
        "an unoccupied friendly capital can be selected from the map")
    instance.troop_button.pressed.emit()
    check(instance.settlement_management.visible and instance.settlement_management.gate == home,
        "managing the unoccupied capital opens that settlement")
    instance._close_settlement_management()
    var path: String = instance.campaign_path
    check(CampaignSave.write(game, false, path) == OK, "the unoccupied capital fixture saves")
    instance._resume_campaign(false)
    Tap.press(instance, home)
    check(instance.map_focus_tile == home and instance.inspecting_settlement and instance.troop_button.visible,
        "the unoccupied capital remains selectable after reload")
    instance.troop_button.pressed.emit()
    check(instance.settlement_management.visible and instance.settlement_management.gate == home,
        "management still targets the unoccupied capital after reload")
    DirAccess.remove_absolute(path)
    instance.queue_free()
    await process_frame

func _test_capital_selection_after_tavern() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    _advance_to_day(game, 2)
    var home: Vector2i = game.factions[1].capital.tile
    Tap.press(instance, home)
    check(instance.board.selected and game.managed_settlement(1).tile == home,
        "the capital visitor is selectable before a Tavern hire")
    instance._open_kingdom()
    instance.kingdom_overview.tabs.current_tab = 1
    instance.kingdom_overview.tavern.pressed.emit()
    var gold: int = game.factions[1].gold
    instance.tavern_panel.recruit_button.pressed.emit()
    check(game.factions[1].gold == gold - 500, "the Tavern hire command succeeds")
    instance.tavern_panel.done.pressed.emit()
    instance.kingdom_overview.done.pressed.emit()
    instance._step_direction(Vector2i.ZERO)
    Tap.press(instance, home)
    check(instance.board.selected and game.managed_settlement(1).tile == home,
        "the capital visitor is selectable immediately after requesting a Tavern hire")
    var path: String = instance.campaign_path
    check(CampaignSave.write(game, false, path) == OK, "the Tavern selection fixture saves")
    instance._resume_campaign(false)
    Tap.press(instance, home)
    check(instance.board.selected and instance.state.managed_settlement(1).tile == home,
        "the capital visitor is selectable after save and reload")
    instance._clear_selection()
    instance._open_kingdom()
    instance.kingdom_overview.army_selected.emit(instance.state.army_id_at(1, home))
    check(instance.board.selected and instance.board.focus_tile == home and not instance.kingdom_overview.visible,
        "Kingdom navigation returns to the capital visitor")
    DirAccess.remove_absolute(path)
    instance.queue_free()
    await process_frame

func _test_capital_selection_after_immediate_tavern_at_empty_gate() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    _advance_to_day(game, 2)
    var home: Vector2i = game.factions[1].capital.tile
    Tap.press(instance, home)
    instance._step_direction(Vector2i.RIGHT)
    check(game.visiting_army_id(home) == 0, "the immediate Tavern fixture leaves the capital gate empty")

    instance.kingdom_button.pressed.emit()
    instance.kingdom_overview.tabs.current_tab = 1
    instance.kingdom_overview.tavern.pressed.emit()
    var gold: int = game.factions[1].gold
    instance.tavern_panel.recruit_button.pressed.emit()
    var visitor_id: int = game.visiting_army_id(home)
    check(game.factions[1].gold == gold - 500 and visitor_id != 0
        and game.factions[1].armies[visitor_id].heroes.size() == 1,
        "an immediate Tavern hire creates a new hero army at the empty capital gate")
    instance.tavern_panel.done.pressed.emit()
    instance.kingdom_overview.done.pressed.emit()
    instance._focus_hero_from_carousel(visitor_id, game.factions[1].armies[visitor_id].heroes[0].id)
    check(instance.board.selected and game.army_id_at(1, home) == visitor_id
        and game.selected_army(1).tile == home and game.managed_settlement(1).tile == home,
        "the newly recruited capital visitor is selectable and manageable from the map")

    var path: String = instance.campaign_path
    check(CampaignSave.write(game, false, path) == OK, "the immediate Tavern visitor fixture saves")
    instance._resume_campaign(false)
    Tap.press(instance, home)
    check(instance.board.selected and instance.state.army_id_at(1, home) == visitor_id
        and instance.state.managed_settlement(1).tile == home,
        "the new capital visitor remains selectable after save and reload")
    instance._clear_selection()
    instance._open_kingdom()
    instance.kingdom_overview.army_selected.emit(visitor_id)
    check(instance.board.selected and instance.state.selected_army(1).tile == home
        and instance.board.focus_tile == home and not instance.kingdom_overview.visible,
        "Kingdom navigation selects the immediately recruited capital visitor after reload")
    DirAccess.remove_absolute(path)
    instance.queue_free()
    await process_frame

func _test_tavern_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    _advance_to_day(game, 2)
    instance._refresh()
    instance.kingdom_button.pressed.emit()
    instance.kingdom_overview.tabs.current_tab = 1
    instance.kingdom_overview.tavern.pressed.emit()
    var tavern = instance.tavern_panel
    check(tavern.visible and tavern.option.item_count == 2 and tavern.summary.text.contains("500 gold to hire"),
        "Kingdom Overview opens the operational Tavern and displays its candidates and price")
    tavern.recruit_button.pressed.emit()
    check(tavern.recruit_button.disabled and tavern.option.item_count == 1
        and tavern.summary.text.contains("joined the visiting army and is available immediately"),
        "the Tavern removes the hired candidate and blocks a second same-day hire")
    tavern.done.pressed.emit()
    instance.kingdom_overview.done.pressed.emit()
    check(game.selected_army(1).heroes.size() == 2 and game.selected_army(1).troops == {"spearmen": 8, "archers": 8},
        "a recruit joining a visiting army adds a hero without generating troops")
    instance.free()

func _test_hero_marker_privacy() -> void:
    var board := preload("res://scripts/ui/terrain_board.gd").new()
    var game := GameState.new()
    board.state = game
    var human: Dictionary = game.factions[1]
    var enemy: Dictionary = game.factions[2]
    var army: Dictionary = game.selected_army(1)
    check(board._hero_marker_art(human, army) == ArtAssets.hero_sprite("human"), "own Human hero uses the illustrated marker")
    # TAD v0.14: rivals ride the shared mounted art too, but one generic rider whatever their class, so the marker never
    # discloses the enemy's hero composition.
    var enemy_army: Dictionary = game.selected_army(2)
    var generic: Texture2D = board._hero_marker_art(enemy, enemy_army)
    var saved_class: String = enemy_army.heroes[0].class
    enemy_army.heroes[0].class = "Ranger" if saved_class != "Ranger" else "Warden"
    check(generic != null and board._hero_marker_art(enemy, enemy_army) == generic,
        "enemy hero composition does not change the illustrated marker")
    enemy_army.heroes[0].class = saved_class
    check(generic == ArtAssets.hero_sprite(enemy.civilization), "enemy heroes use the generic shared rider")
    var saved_heroes: Array = army.heroes
    army.heroes = []
    check(board._hero_marker_art(human, army) == null, "hero-less armies retain the generic marker")
    army.heroes = saved_heroes
    human.civilization = "Orc"
    check(board._hero_marker_art(human, army) == ArtAssets.hero_sprite("orc"), "own Orc hero uses its illustrated marker")
    human.civilization = "Unknown"
    check(board._hero_marker_art(human, army) == null, "unrecognized civilizations retain the generic marker")
    board.free()

func _test_castle_wall_route() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var gate: Vector2i = game.selected_army(1).tile
    var wall := gate + Vector2i.LEFT
    check(game.move_direction(1, Vector2i.RIGHT), "the visitor can leave the castle gate")
    instance.board.selected = true
    instance._refresh()
    game._visible[1].erase(gate)
    game._explored[1].erase(gate)
    game._visible[1][wall] = true
    game._explored[1][wall] = true
    Tap.press(instance, wall)
    check(instance.preview_destination == wall and instance.board.preview.is_empty(),
        "a known wall with an unknown gate does not expose the gate as a route")
    game._visible[1][gate] = true
    game._explored[1][gate] = true
    var snapshot: Dictionary = game.snapshot()
    Tap.press(instance, wall)
    check(instance.preview_destination == gate and not instance.board.preview.is_empty()
        and game.snapshot() == snapshot, "tapping a known wall previews its known gate without moving")
    Tap.press(instance, wall)
    check(game.selected_army(1).tile == gate, "confirming a wall preview enters through the gate")
    var enemy_gate: Vector2i = game.factions[2].capital.tile
    var enemy_wall := Vector2i(-1, -1)
    for cell_tile: Vector2i in game.footprint_cells:
        if game.footprint_cells[cell_tile] == enemy_gate and cell_tile != enemy_gate:
            enemy_wall = cell_tile
            break
    var army: Dictionary = game.selected_army(1)
    for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
        var position := enemy_gate + direction
        if game.terrain.has(position) and not game.is_wall(position):
            army.tile = position
            if Movement.army_step_cost(game.terrain, position, enemy_gate, army, game._wall_access) > 0:
                break
    game._update_scouting(1)
    game._visible[1][enemy_wall] = true
    game._explored[1][enemy_wall] = true
    instance.board.selected = true
    instance._refresh()
    var before_attack: Dictionary = game.snapshot()
    Tap.press(instance, enemy_wall)
    check(instance.attack_tile == enemy_gate and instance.attack_confirmation.visible
        and game.snapshot() == before_attack, "a visible hostile wall opens gate attack confirmation without attacking")
    instance.attack_confirmation.cancel_button.pressed.emit()
    game._visible[1].erase(enemy_gate)
    Tap.press(instance, enemy_wall)
    var remembered_hint: String = instance.move_hint.text
    var remembered_route: Dictionary = instance.board.preview.duplicate(true)
    game.factions[2].capital.owner = 1
    Tap.press(instance, enemy_wall)
    check(not instance.attack_button.visible and instance.move_hint.text == remembered_hint
        and instance.board.preview == remembered_route,
        "an unseen ownership change does not alter a remembered castle wall response")
    instance.free()

func _test_map_camera() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var board = instance.board
    var game = instance.state
    _click_tile(board, Vector2i(4, 4))
    var position: Vector2 = board.size / 2.0
    var size_before: float = board._cell_size()
    var origin_before: Vector2 = board._origin(size_before)
    var snapshot: Dictionary = game.snapshot()

    var pointer := InputEventMouseButton.new()
    pointer.button_index = MOUSE_BUTTON_LEFT
    pointer.position = position
    pointer.pressed = true
    board._gui_input(pointer)
    var drag := InputEventMouseMotion.new()
    drag.button_mask = MOUSE_BUTTON_MASK_LEFT
    drag.position = position - Vector2(36, 24)
    drag.relative = drag.position - position
    board._gui_input(drag)
    pointer.pressed = false
    pointer.position = drag.position
    board._gui_input(pointer)
    check(board._origin(size_before).is_equal_approx(origin_before + drag.relative)
        and (board.selected and game.snapshot() == snapshot),
        "a desktop drag pans from a selected hero without issuing a tile action")
    instance._focus_hero_from_carousel(game.army_id_at(1, game.selected_army(1).tile), game.selected_army(1).heroes.front().id)
    check(not board.camera_is_adjusted and board._origin(size_before).is_equal_approx(origin_before),
        "tapping the hero card restores the selected hero camera without changing selection")
    await process_frame
    # Take the pinch baseline after that layout has settled.
    position = board.size / 2.0
    size_before = board._cell_size()
    origin_before = board._origin(size_before)

    var first := InputEventScreenTouch.new()
    first.index = 0
    first.position = position - Vector2(30, 0)
    first.pressed = true
    board._gui_input(first)
    var second := InputEventScreenTouch.new()
    second.index = 1
    second.position = position + Vector2(30, 0)
    second.pressed = true
    board._gui_input(second)
    var zoom_drag := InputEventScreenDrag.new()
    zoom_drag.index = 1
    zoom_drag.position = second.position + Vector2(24, 0)
    board._gui_input(zoom_drag)
    var zoomed: float = board._cell_size()
    var focal: Vector2 = (first.position + zoom_drag.position) / 2.0
    var anchor: Vector2 = (position - origin_before) / size_before
    check(zoomed > size_before and ((focal - board._origin(zoomed)) / zoomed).is_equal_approx(anchor),
        "pinch zoom keeps the world point under the moving midpoint")
    first.pressed = false
    board._gui_input(first)
    second.position = zoom_drag.position
    second.pressed = false
    board._gui_input(second)
    check(board.selected and game.snapshot() == snapshot,
        "lifting fingers after a pinch does not select or move an army")
    instance._focus_hero_from_carousel(game.army_id_at(1, game.selected_army(1).tile), game.selected_army(1).heroes.front().id)
    pointer.position = position
    pointer.pressed = true
    board._gui_input(pointer)
    var scroll := InputEventMouseButton.new()
    scroll.button_index = MOUSE_BUTTON_WHEEL_UP
    scroll.position = position
    scroll.pressed = true
    board._gui_input(scroll)
    pointer.pressed = false
    board._gui_input(pointer)
    check(board._cell_size() > size_before and board.selected and game.snapshot() == snapshot,
        "wheel zoom cancels a pending tap without changing campaign state")

    instance._show_handoff()
    check(not board.camera_is_adjusted and not board.is_centered() and instance.handoff.visible,
        "a private handoff discards the outgoing player camera adjustments")
    instance.state = GameState.new(1, 42, GameState.STANDARD)
    board.state = instance.state
    var home: Vector2i = instance.state.selected_army(1).tile
    board.focus_region(home, true)
    board._adjust_camera(position, position + Vector2(20, 20))
    instance.campaign_setup_scenario = GameState.STANDARD
    var seats: Array[Dictionary] = []
    instance._start_configured_campaign(1, seats)
    check(not board.camera_is_adjusted and board.focus_tile == home,
        "starting a configured campaign resets the camera even if the starting tile is unchanged")
    instance.free()

func _test_command_panel_layout() -> void:
    var previous_size := root.size
    # Include the usable canvas sizes after asymmetric phone safe-area insets.
    for viewport_size: Vector2i in [
        Vector2i(320, 568), Vector2i(390, 844), Vector2i(844, 390),
        Vector2i(768, 1024), Vector2i(1280, 720),
        Vector2i(761, 365), Vector2i(390, 763), Vector2i(412, 915), Vector2i(834, 1194),
    ]:
        root.size = viewport_size
        var instance = _new_main_scene()
        _mount_campaign_fixture(instance)
        await process_frame
        Tap.press(instance, instance.state.selected_army(1).tile)
        instance.actions_button.pressed.emit()
        await process_frame
        instance.day_label.text = "Day 123456"
        instance.gold_label.text = "123456"
        instance.victory_progress_label.text = "Relics 3/3 · Rivals 123"
        await process_frame
        await process_frame
        if not instance.dial.visible:
            instance.dial_toggle.pressed.emit()
            await process_frame
            await process_frame
        var flow: Control = instance.status_bar
        var scroller: ScrollContainer = instance.command_scroll
        var panel: Control = instance.command_frame
        var inner := panel.get_global_rect().grow(-7.0)
        var visible_rect: Rect2 = instance.get_viewport_rect()
        var labels_fit := true
        for label: Control in [instance.player_label, instance.day_label, instance.gold_label,
                instance.actions_button, instance.end_turn_button]:
            if not label.visible:
                continue
            labels_fit = labels_fit and flow.get_global_rect().encloses(label.get_global_rect()) \
                and visible_rect.encloses(label.get_global_rect())
        var buttons_fit := true
        var target_sizes_fit := true
        for button: Button in panel.find_children("*", "Button", true, false):
            if button.is_visible_in_tree():
                if scroller.is_ancestor_of(button):
                    scroller.ensure_control_visible(button)
                    await process_frame
                buttons_fit = buttons_fit and inner.encloses(button.get_global_rect())
                buttons_fit = buttons_fit and button.size.y >= button.custom_minimum_size.y
                var rendered_button := button.size * Vector2(viewport_size) / visible_rect.size
                if rendered_button.x < 43.5 or rendered_button.y < 43.5:
                    print("Undersized command button: ", button.text, " ", rendered_button, " at ", viewport_size)
                    target_sizes_fit = false
        var dial_button: Button = instance.direction_buttons[Vector2i.UP]
        var rendered_height: float = dial_button.size.y * float(viewport_size.y) / visible_rect.size.y
        var rendered_width: float = dial_button.size.x * float(viewport_size.x) / visible_rect.size.x
        check(rendered_height >= 43.5 and rendered_width >= 43.5,
            "selected direction control reaches approximately 44 rendered px (%.1f x %.1f) at %s" % [rendered_width, rendered_height, viewport_size])
        var dial_buttons_fit: bool = instance.dial.visible and instance.map_shell.is_ancestor_of(instance.dial) \
            and not instance.command_frame.is_ancestor_of(instance.dial)
        var unique_targets := true
        var direction_controls: Array[Button] = []
        for direction: Vector2i in instance.DIRECTIONS:
            var direction_button: Button = instance.direction_buttons[direction]
            direction_controls.append(direction_button)
            var button_connections: Array = direction_button.pressed.get_connections()
            var bound_direction: Array = []
            if button_connections.size() == 1:
                bound_direction = button_connections.front().callable.get_bound_arguments()
            var rendered_size: Vector2 = direction_button.size * Vector2(viewport_size) / visible_rect.size
            dial_buttons_fit = dial_buttons_fit and direction_button.visible \
                and visible_rect.encloses(direction_button.get_global_rect()) \
                and rendered_size.x >= 43.5 and rendered_size.y >= 43.5 \
                and bound_direction == [direction]
        for first_index: int in direction_controls.size():
            for second_index: int in range(first_index + 1, direction_controls.size()):
                unique_targets = unique_targets and not direction_controls[first_index].get_global_rect().intersects(
                    direction_controls[second_index].get_global_rect())
        check(dial_buttons_fit and unique_targets,
            "all eight permanent direction targets remain visible, separate, and touch-sized at %s" % viewport_size)
        check(target_sizes_fit, "all visible selected-army command buttons reach approximately 44 rendered px at %s" % viewport_size)
        var panel_on_screen := visible_rect.encloses(panel.get_global_rect())
        if not labels_fit or not panel_on_screen:
            print("Panel layout diagnostic: viewport=", viewport_size, " visible=", visible_rect, " frame=", panel.get_global_rect(), " inner=", inner,
                " labels=", instance.day_label.get_global_rect(), ",", instance.gold_label.get_global_rect(), ",", instance.victory_progress_label.get_global_rect())
        check(labels_fit and buttons_fit and panel_on_screen,
            "long command status and controls stay inside the frame and viewport at %s" % viewport_size)
        instance.free()
    root.size = previous_size

func _test_adventure_ribbons() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var army: Dictionary = game.selected_army(1)
    var army_id: int = game.army_id_at(1, army.tile)
    var hero_id: int = army.heroes.front().id
    instance.board.selected = true
    instance._refresh()
    await process_frame
    await process_frame
    var settlement_tile: Vector2i = game.settlement_roster(1, 1).front()
    var hero_card: Button = instance.hero_items.find_child("HeroRibbonCard%d_%d" % [army_id, hero_id], true, false)
    var city_card: Button = instance.city_items.find_child(
        "CityRibbonCard%d_%d" % [settlement_tile.x, settlement_tile.y], true, false)
    check(hero_card != null and city_card != null and instance.hero_scroll.is_visible_in_tree()
        and instance.city_scroll.is_visible_in_tree() and not instance.carousel_scroll.visible,
        "the map shows vertical hero and city ribbons instead of the horizontal roster")
    var cluster: Rect2 = instance.control_cluster.get_global_rect()
    var map_rect: Rect2 = instance.map_shell.get_global_rect()
    check(not instance.dial.visible and instance.dial_toggle.visible
        and instance.hero_scroll.get_global_rect().position.x < instance.city_scroll.get_global_rect().position.x
        and instance.city_scroll.get_global_rect().end.x < instance.dial_toggle.get_global_rect().position.x
        and cluster.position.x - map_rect.position.x < 16.0 and map_rect.end.y - cluster.end.y < 16.0,
        "the hero and city carousels sit left to right in the bottom-left corner and the dial is hidden behind its compass")
    instance.dial_toggle.pressed.emit()
    await process_frame
    await process_frame
    var touch_cells: Array = instance.direction_buttons.values()
    check(touch_cells.all(func(button: Button) -> bool: return button.size.x >= 44.0 and button.size.y >= 44.0)
        and instance.direction_buttons[Vector2i.RIGHT].size.x > 44.0 or instance.map_shell.size.x < 330.0,
        "the dial buttons are larger than the minimum touch size when the screen is wide enough")
    var ring: Control = hero_card.find_child("HeroRibbonMovementRing%d" % hero_id, true, false)
    check(ring != null and ring.army == army and hero_card.text.is_empty() and hero_card.button_pressed
        and hero_card.accessibility_name.begins_with(army.heroes.front().name),
        "hero ribbon cards show the selected hero with the shared movement ring")
    var strip: Rect2 = instance.troop_strip_scroll.get_global_rect()
    check(strip.end.y <= map_rect.position.y + 1.0 and instance.troop_strip_scroll.is_visible_in_tree()
        and instance.troop_strip_items.find_child("SelectedHeroFigure", true, false) != null
        and instance.troop_strip_items.find_child("SelectedHeroTitle", true, false) != null
        and instance.troop_strip_items.find_child("SelectedHeroMovement", true, false) != null
        and instance.troop_strip_items.find_child("SharedArmyMovementRing", true, false) != null
        and instance.troop_strip_items.find_child("TroopSlots", true, false).get_child_count() == 6,
        "the army ribbon above the map shows the hero portrait, name, movement and six troop slots")
    var city_card_name: String = city_card.name
    city_card.pressed.emit()
    check(not instance.settlement_management.visible and instance.map_focus_tile == instance.state.settlement_roster(1, 1).front(),
        "the first tap on a city card selects and centres the city without opening it")
    (instance.city_items.find_child(city_card_name, true, false) as Button).pressed.emit()
    check(instance.settlement_management.visible and instance.carousel_scroll.get_parent() == instance.settlement_management.body
        and not instance.hero_scroll.is_visible_in_tree(),
        "opening a city hands the horizontal roster to the settlement screen")
    instance._close_settlement_management()
    await process_frame
    check(not instance.carousel_scroll.visible and instance.hero_scroll.is_visible_in_tree()
        and instance.city_scroll.is_visible_in_tree(),
        "closing the settlement screen restores the map ribbons")
    instance.free()

func _test_touch_target_audit() -> void:
    # Apple's 44 pt minimum: every visible button on the map and in the city screen at iPhone portrait size.
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var prior_size := root.size
    root.size = Vector2i(390, 664)
    await process_frame
    await process_frame
    var small := PackedStringArray()
    var tile: Vector2i = instance.state.settlement_roster(1, 1).front()
    for stage in ["map", "city"]:
        if stage == "city":
            instance._open_settlement_from_carousel(tile)
            await process_frame
            await process_frame
        for node: Node in instance.find_children("*", "Button", true, false):
            var button := node as Button
            if button.is_visible_in_tree() and not button.disabled:
                var rect := button.get_global_rect()
                if rect.size.x < 43.0 or rect.size.y < 43.0:
                    small.append("%s/%s %s" % [stage, button.name, rect.size])
    print("TOUCH-AUDIT small targets: %s" % ", ".join(small))
    check(small.is_empty(), "every visible button is at least 44 px at 390x664: %s" % ", ".join(small))
    root.size = prior_size
    instance.queue_free()

func _test_portrait_hud_geometry() -> void:
    # TAD v0.10 section 3: representative small, standard and large iPhone portrait sizes.
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    instance.state.computer_faction = 2  # the reference configuration: a single-line top bar
    instance._refresh()
    await process_frame
    var prior_size := root.size
    for portrait_size: Vector2i in [Vector2i(375, 667), Vector2i(390, 664), Vector2i(390, 844), Vector2i(430, 932)]:
        root.size = portrait_size
        await process_frame
        await process_frame
        instance.board.selected = false
        instance._refresh()
        await process_frame
        var view: Rect2 = instance.get_viewport_rect()
        var menu_rect: Rect2 = instance.actions_button.get_global_rect()
        var empty_strip_height: float = instance.troop_strip_scroll.size.y
        var map_before: Rect2 = instance.map_shell.get_global_rect()
        instance.board.selected = true
        instance._refresh()
        await process_frame
        await process_frame
        var map_after: Rect2 = instance.map_shell.get_global_rect()
        var dial_rect: Rect2 = instance.dial_toggle.get_global_rect()
        check(menu_rect.position.x < 60.0 and menu_rect.position.y < 60.0 and instance.actions_button.accessibility_name == "Menu",
            "the hamburger menu sits in the upper-left corner at %s" % portrait_size)
        check(dial_rect.position.x > view.size.x * 0.6 and dial_rect.position.y > view.size.y * 0.5
            and view.encloses(dial_rect), "the dial compass sits in the bottom-right corner at %s" % portrait_size)
        check(view.encloses(instance.hero_scroll.get_global_rect()) and view.encloses(instance.city_scroll.get_global_rect())
            and view.encloses(instance.control_cluster.get_global_rect()),
            "the dial and both vertical ribbons fit the screen at %s" % portrait_size)
        check(instance.troop_strip_scroll.visible and is_equal_approx(instance.troop_strip_scroll.size.y, empty_strip_height)
            and map_before == map_after, "selecting a hero does not change the army ribbon or map dimensions at %s" % portrait_size)
        check(map_before.size.y / view.size.y >= 0.70,
            "the map viewport is at least 70 percent of the screen height at %s (#474; %.1f percent)" % [portrait_size, 100.0 * map_before.size.y / view.size.y])
    root.size = prior_size
    instance.queue_free()

func _test_movement_preview_markers() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var board = instance.board
    var start: Vector2i = instance.state.selected_army(instance.state.player).tile
    var day: int = instance.state.day
    for flies in [false, true]:
        board.preview = {"path": [start + Vector2i.RIGHT, start + Vector2i(2, 0), start + Vector2i(3, 0)],
            "steps": [{"tile": start + Vector2i.RIGHT, "day": day, "cost": 1, "remaining": 0},
                {"tile": start + Vector2i(2, 0), "day": day + 1, "cost": 1, "remaining": 5},
                {"tile": start + Vector2i(3, 0), "day": day + 1, "cost": 1, "remaining": 4}],
            "stops": [{"tile": start + Vector2i.RIGHT, "day": day}, {"tile": start + Vector2i(3, 0), "day": day + 1}],
            "encounters": [], "destination": start + Vector2i(3, 0), "day": day, "flies": flies}
        board.queue_redraw()
        await process_frame
        await process_frame
    check(true, "multi-turn ground and flying route previews draw their markers without errors")
    board.preview = {}
    board.unreachable_tile = start + Vector2i(0, -3)
    board.queue_redraw()
    await process_frame
    check(board.unreachable_tile == start + Vector2i(0, -3), "an unreachable destination draws a marker")
    var flying_plan: Dictionary = instance.state.preview_route(instance.state.player, start + Vector2i.RIGHT)
    check(flying_plan.is_empty() or flying_plan.has("flies"), "engine route previews report the movement type")
    instance.queue_free()

func _test_artifact_pickup_prompt() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var army: Dictionary = game.selected_army(1)
    var site := Vector2i(2, 2)
    check(game.locations.get(site, {}).get("artifact", "") == GameState.Artifacts.IRON_HELM,
        "the extra small map has an unguarded Iron Helm site")
    army.tile = Vector2i(3, 2)
    game._update_scouting(1)
    instance.board.selected = true
    instance._refresh()
    check(not instance.reward_panel.visible, "standing next to a relic asks nothing")
    instance._step_direction(Vector2i.LEFT)
    var pick: Button
    for button: Button in instance.reward_choices.find_children("*", "Button", true, false):
        if button.text.begins_with("Pick up with"):
            pick = button
    check(game.selected_army(1).tile == site and instance.reward_panel.visible and pick != null,
        "stepping onto a relic opens a pick-up prompt")
    var later: Button
    for button: Button in instance.reward_choices.find_children("*", "Button", true, false):
        if button.text == "Later":
            later = button
    later.pressed.emit()
    check(not instance.reward_panel.visible and game.locations.has(site) and instance.board_and_controls.visible,
        "Later leaves the relic on the map and returns to the adventure")
    instance._open_site()
    pick = null
    for button: Button in instance.reward_choices.find_children("*", "Button", true, false):
        if button.text.begins_with("Pick up with"):
            pick = button
    pick.pressed.emit()
    check(not game.locations.has(site) and not instance.reward_panel.visible
        and game.selected_army(1).heroes.front().equipment.values().has(GameState.Artifacts.IRON_HELM),
        "accepting the prompt gives the relic to the chosen hero")
    instance.free()

func _test_adventure_carousel() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game = instance.state
    var army: Dictionary = game.selected_army(1)
    var army_id: int = game.army_id_at(1, army.tile)
    var second_hero: Dictionary = GameState.Heroes.create(900, "Ranger", "Aster")
    second_hero.level_options = ["attack_bonus"]
    army.heroes.append(second_hero)
    army.combined_number = 7
    var second_hero_id: int = army.heroes.back().id
    instance._refresh()
    var group: Control = instance.carousel_items.get_node("ArmyGroup%d" % army_id)
    var group_heading: Label = group.get_child(0)
    var center_button: Button = instance.direction_buttons[Vector2i.ZERO]
    check(not instance.dial.visible and not instance.dial_toggle.visible,
        "the direction pad stays out of the way until a hero is selected (#474)")
    _click_tile(instance.board, army.tile)
    instance._refresh()
    check(not instance.dial.visible and instance.dial_toggle.visible,
        "the movement dial stays hidden by default behind its compass toggle")
    instance.dial_toggle.pressed.emit()
    instance._refresh()
    check(instance.dial.visible and instance.dial.get_child_count() == 9
        and instance.map_shell.is_ancestor_of(instance.dial)
        and center_button.text == "Clear"
        and center_button.accessibility_name == "Move Done"
        and instance.direction_buttons[Vector2i(0, -1)].accessibility_name == "Move North"
        and instance.direction_buttons[Vector2i(1, -1)].accessibility_name == "Move North East",
        "the eight-direction dial stays permanent with a center Done control")
    check(instance.campaign_button.visible and not instance.campaign_button.disabled,
        "A-1 regression: Campaign (save, load) stays reachable from the menu while a hero is selected")
    check(instance.settlement_management.find_child("CityBack", true, false) != null
        and instance.settlement_management.find_child("CityBack", true, false).accessibility_name == "Back to map"
        and instance.settlement_management.find_child("TransferTroops", true, false) != null
        and instance.settlement_management.find_child("CityInfoBar", true, false) != null
        and instance.settlement_management.find_child("ConstructionStatus", true, false) != null,
        "V-1 regression: City Details has a way back to the map, treasury and income, construction status and Transfer troops")
    check(instance.settlement_management.find_child("TransferSheet", true, false) != null
        and instance.settlement_management.find_child("ConfirmTransfer", true, false) != null
        and instance.settlement_management.find_child("BuildingSheet", true, false) != null,
        "V-2/V-4 regression: troop transfer is a Move troops sheet and building screens use the sheet card")
    check(group_heading.text == "Army 7 · 2 heroes"
        and group.find_child("HeroCard%d_%d" % [army_id, army.heroes[0].id], true, false) != null
        and group.find_child("HeroCard%d_%d" % [army_id, second_hero_id], true, false) != null
        and instance.carousel_items.find_child("SettlementGroup%d_%d" % [game.settlement_roster(1, 1).front().x,
            game.settlement_roster(1, 1).front().y], true, false) != null,
        "the unified carousel places grouped persistent-number heroes before owned settlements")
    var army_tile_before: Vector2i = army.tile
    var second_card: Button = instance.carousel_items.find_child("HeroCard%d_%d" % [army_id, second_hero_id], true, false)
    check(second_card.accessibility_name == "Aster · 1 !"
        and second_card.toggle_mode
        and second_card.button_pressed == (second_hero_id == instance.carousel_selected_hero_id),
        "hero semantic name and pressed state mirror the visible card")
    second_card.pressed.emit()
    check(instance.carousel_selected_hero_id == second_hero_id and board_selected(instance)
        and game.selected_army(1).tile == army_tile_before
        and instance.troop_strip_items.find_child("SharedArmyMovementRing", true, false) != null
        and instance.carousel_items.find_child("HeroMovementRing%d" % second_hero_id, true, false) != null,
        "hero navigation preserves campaign state and shows the shared army movement rings")
    var hero_ring: Control = instance.carousel_items.find_child("HeroMovementRing%d" % second_hero_id, true, false)
    var hero_button: Button = instance.carousel_items.find_child("HeroCard%d_%d" % [army_id, second_hero_id], true, false)
    var hero_label: Label = instance.carousel_items.find_child("HeroCardLabel%d_%d" % [army_id, second_hero_id], true, false)
    var troop_ring: Control = instance.troop_strip_items.find_child("SharedArmyMovementRing", true, false)
    var troop_portrait: TextureRect = instance.troop_strip_items.find_child("TroopSlot0", true, false).get_child(1)
    var slot_texture: Texture2D = troop_portrait.texture
    var movement_description: Dictionary = MovementRing.describe(army)
    var expected_remaining: float = float(movement_description.remaining_numerator) \
        / movement_description.denominator / 4.0
    var expected_maximum: float = float(movement_description.allowance_units) / 4.0
    check(hero_ring.army == army and troop_ring != null and troop_ring.army == army,
        "hero and troop movement rings share their army's authoritative movement state")
    check(hero_button.text.is_empty() and hero_ring.get_parent() == hero_button and hero_label != null
        and hero_button.custom_minimum_size == Vector2(52, 48)
        and hero_ring.position == Vector2(3, 2) and hero_ring.size == Vector2(46, 44),
        "the hero movement ring is centered on a separate graphical portrait button")
    check(hero_ring.accessibility_description.contains("shared by all stacks")
        and troop_ring.accessibility_description.contains("shared by all stacks")
        and hero_ring.accessibility_description.contains("%.2f/%.2f" % [expected_remaining, expected_maximum]),
        "hero and troop portraits expose the exact shared movement fraction accessibly")
    instance._open_selected_details()
    var selected_hero_tab: Button = instance.troop_panel.hero_tabs.get_node("HeroTab%d" % second_hero_id)
    check(instance.troop_panel.visible and instance.troop_panel.selected_hero_id == second_hero_id
        and selected_hero_tab.button_pressed and selected_hero_tab.accessibility_name == "Aster",
        "hero details open on the accessibly named selected individual hero tab")
    instance.troop_panel.hide()
    instance.board_and_controls.show()
    var settlement_tile: Vector2i = game.settlement_roster(1, 1).front()
    var settlement_card: Button = instance.carousel_items.find_child(
        "SettlementCard%d_%d" % [settlement_tile.x, settlement_tile.y], true, false)
    var settlement: Dictionary = game.settlement_at(settlement_tile)
    check(settlement_card.accessibility_name == game.settlement_name(settlement),
        "settlement carousel buttons expose the visible settlement name accessibly")
    var opportunity: Dictionary = game.actions.city_opportunity_state(game, 1, settlement)
    var opportunity_cue: Label = instance.carousel_items.find_child(
        "SettlementOpportunity%d_%d" % [settlement_tile.x, settlement_tile.y], true, false)
    check(opportunity_cue != null and opportunity_cue.accessibility_name == "Settlement opportunity"
        and ((not opportunity.actionable.is_empty() and opportunity_cue.text == str(opportunity.actionable.size()))
            or (opportunity.actionable.is_empty() and (not opportunity.updates.is_empty()
                or opportunity.empty_garrison) and opportunity_cue.text == "i")),
        "settlement carousel distinguishes actionable and advisory opportunity states")
    var settlement_army_tile_before: Vector2i = game.selected_army(1).tile
    settlement_card.pressed.emit()
    check(instance.map_focus_tile == settlement_tile and not instance.board.selected
        and game.selected_army(1).tile == settlement_army_tile_before
        and instance.settlement_management.visible and instance.settlement_management.gate == settlement_tile,
        "one settlement-card tap opens its management without moving the selected army")
    var selected_settlement_card: Button = instance.carousel_items.find_child(
        "SettlementCard%d_%d" % [settlement_tile.x, settlement_tile.y], true, false)
    check(selected_settlement_card.accessibility_name == game.settlement_name(settlement)
        and selected_settlement_card.get_meta("current_location", false),
        "the selected settlement card exposes its current-location state")
    instance.free()
    await process_frame
    var shared_portraits: Array = ArtAssets.TROOP_ORDER.map(func(troop: String) -> Texture2D: return ArtAssets.troop_portrait(troop))
    check(slot_texture != null and slot_texture in shared_portraits and slot_texture.get_reference_count() > 0,
        "troop slots draw the manifest's shared cached portrait instead of a per-card copy, which outlives the carousel")
    await _test_ribbon_swipe_isolation()
    await _test_merged_army_ribbon()

func _test_merged_army_ribbon() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var army: Dictionary = game.selected_army(1)
    var army_id: int = game.army_id_at(1, army.tile)
    game.factions[1].armies[700] = Scenario.create_warlord_army(7, army.tile, {"spearmen": 1})
    for id: int in [8, 9]:
        army.heroes.append(GameState.Heroes.create(id, "Ranger", "Aster %d" % id))
    army.heroes[1].level_options = ["scouting"]
    army.troops = {}
    for troop: String in ArtAssets.TROOP_ORDER:
        army.troops[troop] = 3
    instance.board.selected = true
    instance.carousel_selected_hero_id = army.heroes[0].id
    instance._refresh()
    var strip: Control = instance.troop_strip_items
    var part := func(node_name: String) -> Node: return strip.find_child(node_name, true, false)
    var cards: Array = instance.hero_items.get_children()
    var card: Button = instance.hero_items.find_child("HeroRibbonCard%d_*" % army_id, true, false)
    check(cards.size() == 2 and card.find_child("CompanionPortrait", true, false).texture != null
        and card.find_child("ArmyHeroCount", true, false).text == "×3"
        and card.find_child("MergedArmyCard", true, false) != null and card.find_child("LevelUpBadge8", true, false) != null
        and card.accessibility_name == "%s and 2 more · %d !" % [army.heroes[0].name, army.heroes[0].level]
        and card.tooltip_text.contains("Aster 9"),
        "a merged army is one stacked card with its hero count, names and any waiting level-up")
    var other: Button = cards[1] if cards[0] == card else cards[0]
    check(other.find_child("ArmyHeroCount", true, false) == null and other.find_child("MergedArmyCard", true, false) == null
        and not other.button_pressed, "an independent army on the same square keeps its own plain card")
    check(part.call("HeroPager").text == "Next 1/3" and part.call("ShownHeroLevelUp") == null
        and part.call("SelectedHeroTitle").text == army.heroes[0].name, "the ribbon says which of the three heroes is shown")
    check(range(6).all(func(index: int) -> bool: return part.call("TroopSlot%d" % index) is Button)
        and part.call("TroopPage") == null, "five troop tiers and Dragons fill the six slots without a second page")
    var movement: String = part.call("SelectedHeroMovement").text
    var before: Dictionary = game.snapshot()
    var seen: Array = []
    for turn in 3:
        part.call("SelectedHeroFigure").pressed.emit()
        seen.append([part.call("HeroPager").text, part.call("SelectedHeroTitle").text, part.call("ShownHeroLevelUp") != null])
    part.call("SelectedHeroFigure").grab_focus()
    for turn in 3:
        part.call("SelectedHeroFigure").pressed.emit()
        check(part.call("SelectedHeroFigure").has_focus(true), "keyboard focus stays on the portrait from hero to hero")
    part.call("SelectedHeroFigure").grab_focus(true)
    for turn in 3:
        part.call("SelectedHeroFigure").pressed.emit()
        check(part.call("SelectedHeroFigure").has_focus() and not part.call("SelectedHeroFigure").has_focus(true),
            "a touch never leaves a focus frame on the portrait")
    var board = instance.board
    for cell: float in [board.PIPS_SHARED_CELL, 40.0, 60.0]:
        var pip: float = board._hero_pip_radius(cell)
        var rows: Array = [-0.15, 0.15].map(func(shift: float) -> Array:
            return board._hero_pips(3, shift, cell).map(func(spot: Vector2) -> Vector2: return spot + Vector2(shift * cell, 0)))
        var disc := Vector2(0.36, board._army_count_y(cell)) * cell
        check(rows[1][0].x - rows[0][2].x > (rows[0][1].x - rows[0][0].x) * 1.4,
            "two merged armies on one square keep two separate rows of pips at %d px" % cell)
        check(rows[1].all(func(spot: Vector2) -> bool: return spot.distance_to(disc) > maxf(7.0, cell * 0.17) + pip),
            "the army count never covers a hero pip at %d px" % cell)
    check(board._pips_fit(1, 16.0) and board._pips_fit(2, 32.0) and not board._pips_fit(2, 31.0)
        and not board._pips_fit(3, 60.0), "hero pips show only where they stay on their own square")
    for cell: float in [20.0, 24.0, 31.0, 33.0, 60.0]:
        check((board._army_count_y(cell) + 0.35) * cell > maxf(7.0, cell * 0.17) + cell * 0.18,
            "the army count leaves the level-up notice clear at %d px" % cell)
    check(seen == [["Next 2/3", "Aster 8", true], ["Next 3/3", "Aster 9", false], ["Next 1/3", army.heroes[0].name, false]]
        and part.call("SelectedHeroMovement").text == movement and game.snapshot() == before,
        "tapping the portrait steps through the heroes; movement and troops stay the army's")
    part.call("SelectedHeroFigure").pressed.emit()
    card.pressed.emit()
    check(instance.carousel_selected_hero_id == 8 and part.call("HeroPager").text == "Next 2/3",
        "tapping the army's card keeps the hero already shown")
    part.call("RibbonDetails").pressed.emit()
    check(instance.troop_panel.visible and instance.troop_panel.selected_hero_id == 8,
        "the name row opens the hero screen on the shown hero")
    instance.troop_panel.finished.emit()
    army.troops.wyverns = 2
    instance._refresh()
    check(part.call("TroopPage").text == "1/2" and part.call("TroopSlot5") is Button, "an old save's extra troops add a second page")
    part.call("TroopPage").pressed.emit()
    check(part.call("TroopPage").text == "2/2" and part.call("TroopSlot0").tooltip_text == "Wyverns x2"
        and not part.call("TroopSlot1") is Button, "the second page shows the extra troops")
    part.call("TroopSlot0").pressed.emit()
    check(instance.unit_popup.visible and instance.unit_popup_text.text.begins_with("Wyverns x2"),
        "a troop type without statistics still opens its card")
    instance._close_unit_popup()
    part.call("TroopPage").pressed.emit()
    check(part.call("TroopSlot0").tooltip_text.begins_with("Spearmen"), "the pager returns to the first page")
    instance.free()
    check(not GameState.Production.LINES.has("wyverns"), "Wyverns can never be recruited")

func _test_ribbon_swipe_isolation() -> void:
    var previous_size := root.size
    root.size = Vector2i(320, 568)
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var army: Dictionary = game.selected_army(1)
    var army_id: int = game.army_id_at(1, army.tile)
    var first_card: Button = instance.hero_items.find_child(
        "HeroRibbonCard%d_%d" % [army_id, army.heroes.front().id], true, false)
    first_card.pressed.emit()
    for index: int in range(901, 913):
        game.factions[1].armies[index] = Scenario.create_warlord_army(index, army.tile, {"spearmen": 1})
    instance._refresh()
    await process_frame
    await process_frame
    instance._resize_board()
    var overflows: bool = instance.hero_items.size.y > instance.hero_scroll.size.y
    var content_width: float = instance.hero_items.get_combined_minimum_size().y
    var snapshot_before: Dictionary = game.snapshot()
    var preview_before: Dictionary = instance.board.preview.duplicate(true)
    var origin_before: Vector2 = instance.board._origin(instance.board._cell_size())
    var selected_hero_before: int = instance.carousel_selected_hero_id
    var hero_toggle_states: Dictionary = {}
    for candidate: Node in instance.hero_items.find_children("*", "BaseButton", true, false):
        var hero_button := candidate as BaseButton
        if hero_button.toggle_mode:
            hero_toggle_states[hero_button.get_instance_id()] = hero_button.button_pressed
    var rect: Rect2 = instance.hero_scroll.get_global_rect()
    var touch_position: Vector2 = rect.position + Vector2(rect.size.x / 2.0, rect.size.y * 0.85)
    var input_scale: Vector2 = Vector2(root.size) / root.get_visible_rect().size
    var press := InputEventScreenTouch.new()
    press.index = 0
    press.position = touch_position * input_scale
    press.pressed = true
    Input.parse_input_event(press)
    await process_frame
    var drag := InputEventScreenDrag.new()
    drag.index = 0
    for step: int in range(1, 6):
        drag.position = (touch_position - Vector2(0, 24 * step)) * input_scale
        drag.relative = Vector2(0, -24) * input_scale
        drag.screen_relative = drag.relative
        Input.parse_input_event(drag)
        await process_frame
    var release := InputEventScreenTouch.new()
    release.index = 0
    release.position = drag.position
    release.pressed = false
    Input.parse_input_event(release)
    await process_frame
    check(overflows and instance.hero_scroll.mouse_filter == Control.MOUSE_FILTER_STOP,
        "the compact phone fixture has an overflowing ribbon that receives pointer input")
    var blocking_ribbon_controls: Array[Node] = []
    for control: Control in instance.hero_items.find_children("*", "Control", true, false):
        if control.mouse_filter != Control.MOUSE_FILTER_PASS and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
            blocking_ribbon_controls.append(control)
    check(blocking_ribbon_controls.is_empty(),
        "ribbon card controls pass pointer drags to the scroll viewport")
    var blocking_troop_controls: Array[Node] = []
    for control: Control in instance.troop_strip.find_children("*", "Control", true, false):
        if control.mouse_filter != Control.MOUSE_FILTER_PASS and control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
            blocking_troop_controls.append(control)
    check(blocking_troop_controls.is_empty(),
        "contextual troop controls pass pointer drags to the scroll viewport")
    check(instance.hero_scroll.scroll_vertical > 20,
        "a vertical touch drag advances the hero ribbon scroll position")
    check(game.snapshot() == snapshot_before and instance.board.selected
        and instance.carousel_selected_hero_id == selected_hero_before
        and instance.board.preview == preview_before
        and instance.board._origin(instance.board._cell_size()).is_equal_approx(origin_before),
        "a ribbon-area gesture does not select an entity, change route preview, pan the map, or mutate campaign state")
    var toggle_state_changed := false
    var disabled_hero_cards := 0
    for candidate: Node in instance.hero_items.find_children("*", "BaseButton", true, false):
        var hero_button := candidate as BaseButton
        if hero_toggle_states.has(hero_button.get_instance_id()) and hero_button.button_pressed != hero_toggle_states[hero_button.get_instance_id()]:
            toggle_state_changed = true
        if hero_button.disabled:
            disabled_hero_cards += 1
    check(disabled_hero_cards == 0, "ribbon drag leaves hero cards enabled for the next tap")
    check(not toggle_state_changed, "ribbon drag preserves every hero-card toggle state")
    instance.free()
    root.size = previous_size

func board_selected(instance: Node) -> bool:
    return instance.board.selected

func _test_command_panel_drag() -> void:
    var hud_prior_size := root.size
    root.size = Vector2i(390, 844)
    var previous_size := root.size
    root.size = Vector2i(844, 390)
    var instance = _new_main_scene()
    root.add_child(instance)
    await process_frame
    instance._start_tutorial()
    instance.actions_button.pressed.emit()
    await process_frame
    Tap.press(instance, GameState.TutorialScenario.CAPITAL)
    Tap.press(instance, Vector2i(8, 12))
    await process_frame
    var attack: Button = instance.attack_button
    var scroller: ScrollContainer = instance.command_scroll
    scroller.ensure_control_visible(attack)
    await process_frame
    await process_frame
    var before: Dictionary = instance.state.snapshot()
    var position := attack.get_global_rect().get_center()
    # The touch must really start on the enabled, on-screen Attack control, or the test would pass by missing it.
    var targeted: bool = attack.is_visible_in_tree() and not attack.disabled         and instance.get_viewport_rect().has_point(position) and attack.get_global_rect().has_point(position)
    var press := InputEventScreenTouch.new()
    press.index = 0
    press.position = position * Vector2(root.size) / root.get_visible_rect().size
    press.pressed = true
    Input.parse_input_event(press)
    await process_frame
    for step in 5:
        var drag := InputEventScreenDrag.new()
        drag.index = 0
        drag.position = (position - Vector2(0, 20 * (step + 1))) * Vector2(root.size) / root.get_visible_rect().size
        drag.relative = Vector2(0, -20) * Vector2(root.size) / root.get_visible_rect().size
        drag.screen_relative = drag.relative
        Input.parse_input_event(drag)
        await process_frame
    var release := InputEventScreenTouch.new()
    release.index = 0
    release.position = (position - Vector2(0, 100)) * Vector2(root.size) / root.get_visible_rect().size
    release.pressed = false
    Input.parse_input_event(release)
    await process_frame
    check(targeted and instance.state.snapshot() == before
        and instance.attack_button.visible and not instance.battle_report.visible,
        "dragging from an enabled attack control does not change the campaign or start combat")
    instance.free()
    root.size = previous_size
    root.size = hud_prior_size

func _test_terrain_edge_knowledge() -> void:
    var board := preload("res://scripts/ui/terrain_board.gd").new()
    var game := GameState.new()
    board.state = game
    var tile := Vector2i(5, 4)
    game.terrain[tile] = Terrain.FOREST
    check(board._blend_neighbor(tile, Visibility.VISIBLE) == Terrain.FOREST
        and board._blend_neighbor(tile, Visibility.EXPLORED) == -1,
        "terrain edges blend only within the same scouted visibility")
    for kind: int in [Terrain.ROAD, Terrain.WATER, Terrain.MOUNTAINS]:
        game.terrain[tile] = kind
        check(board._blend_neighbor(tile, Visibility.VISIBLE) == -1,
            "roads and impassable terrain retain distinct boundaries")
    var hidden := Vector2i(10, 4)
    game.terrain[hidden] = Terrain.FOREST
    var before := board._blend_neighbor(hidden, Visibility.VISIBLE)
    game.terrain[hidden] = Terrain.SNOW
    check(before == -1 and board._blend_neighbor(hidden, Visibility.VISIBLE) == before,
        "changing an undiscovered neighbor cannot affect a visible terrain edge")
    var road := Vector2i(5, 4)
    var neighbor := road + Vector2i.RIGHT
    game.terrain[neighbor] = Terrain.ROAD
    game._visible[1].erase(neighbor)
    game._explored[1].erase(neighbor)
    var unknown_connections := board._known_road_connections(road)
    game.terrain[neighbor] = Terrain.GRASSLAND
    check(board._known_road_connections(road) == unknown_connections,
        "hidden road changes cannot affect illustrated road connections")
    game.terrain[neighbor] = Terrain.ROAD
    game._explored[1][neighbor] = true
    check(Vector2i.RIGHT in board._known_road_connections(road),
        "a scouted road neighbor contributes its connection")
    for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
        var adjacent: Vector2i = road + direction
        game.terrain[adjacent] = Terrain.GRASSLAND
        game._visible[1][adjacent] = true
        game._explored[1][adjacent] = true
    game.terrain[road + Vector2i.UP] = Terrain.WATER
    game.terrain[road + Vector2i.DOWN] = Terrain.WATER
    check(board._bridge_axis(road) == Vector2i.RIGHT,
        "scouted water north and south gives a horizontal bridge")
    game.terrain[road + Vector2i.UP] = Terrain.GRASSLAND
    game.terrain[road + Vector2i.DOWN] = Terrain.GRASSLAND
    game.terrain[road + Vector2i.LEFT] = Terrain.WATER
    game.terrain[road + Vector2i.RIGHT] = Terrain.WATER
    check(board._bridge_axis(road) == Vector2i.DOWN,
        "scouted water west and east gives a vertical bridge")
    game._visible[1].erase(road + Vector2i.RIGHT)
    game._explored[1].erase(road + Vector2i.RIGHT)
    var unknown_axis := board._bridge_axis(road)
    game.terrain[road + Vector2i.RIGHT] = Terrain.GRASSLAND
    check(unknown_axis == Vector2i.ZERO and board._bridge_axis(road) == unknown_axis,
        "unscouted water changes cannot reveal a bridge orientation")
    board.free()

func _test_castle_art_knowledge() -> void:
    var board := preload("res://scripts/ui/terrain_board.gd").new()
    var game := GameState.new()
    board.state = game
    var gate: Vector2i = game.factions[1].capital.tile
    var cells: Array = []
    for tile: Vector2i in game.footprint_cells:
        if game.footprint_cells[tile] == gate:
            cells.append(tile)
            game._visible[1].erase(tile)
            game._explored[1].erase(tile)
    check(cells.size() == 9, "castle artwork follows the nine-cell engine footprint")
    game._visible[1][cells[0]] = true
    game._explored[1][cells[0]] = true
    game._explored[1][cells[1]] = true
    var known: Array = board._known_castle_cells().get(gate, [])
    var partial: Array = board._castle_art_plan(gate, known)
    check(partial.size() == 2 and partial[0].source == partial[1].source
        and partial[0].tint != partial[1].tint,
        "partial castle artwork paints plain ground (no wall art) with observed fog tint")
    game.footprint_cells[cells[2]] = Vector2i(99, 99)
    game.factions[1].capital.owner = 2
    var changed: Array = board._castle_art_plan(gate, board._known_castle_cells().get(gate, []))
    check(changed == partial, "hidden footprint and ownership changes cannot alter known castle artwork")
    game.footprint_cells[cells[2]] = gate
    for tile: Vector2i in cells:
        game._visible[1][tile] = true
        game._explored[1][tile] = true
    var complete: Array = board._castle_art_plan(gate, board._known_castle_cells()[gate])
    check(complete.size() == 9 and complete[0].source != complete[1].source,
        "fully observed castle cells display distinct portions of the illustration")
    for facing: Vector2i in GameState.Footprints.SIDES:
        var fixture_cells := game.footprint_cells.duplicate()
        for tile: Vector2i in fixture_cells.keys():
            if fixture_cells[tile] == gate:
                fixture_cells.erase(tile)
        var oriented_cells: Array = []
        for offset: Vector2i in GameState.Footprints.centered(facing):
            var tile := gate + offset
            fixture_cells[tile] = gate
            oriented_cells.append(tile)
            game._visible[1][tile] = true
            game._explored[1][tile] = true
        game.footprint_cells = fixture_cells
        var oriented_plan: Array = board._castle_art_plan(gate, oriented_cells)
        var square_cells := oriented_plan.size() == 9
        for part: Dictionary in oriented_plan:
            square_cells = square_cells and part.facing == facing \
                and is_equal_approx(part.source.size.x, part.source.size.y)
        check(game.settlement_gate_facing(gate) == facing,
            "footprint index retains %s facing for presentation" % facing)
        check(square_cells, "castle atlas plan keeps square cells for %s facing" % facing)
        check(board._castle_sprite_for_facing(facing).get_size() == Vector2(384, 384),
            "castle art for %s facing is a square 3x3 illustration" % facing)
    var visitor: Dictionary = game.selected_army(1)
    visitor.tile = gate
    var visitor_center: Vector2 = board._army_badge_center(game.factions[1], visitor, Vector2.ZERO, 40.0)
    check(visitor_center == board._tile_center(gate, Vector2.ZERO, 40.0),
        "gate visitor icon and selection/movement rings share the gate tile center")
    board.free()

func _images_match(expected: Image, actual: Image) -> bool:
    if expected.get_size() != actual.get_size():
        return false
    for y in expected.get_height():
        for x in expected.get_width():
            var first: Color = expected.get_pixel(x, y)
            var second: Color = actual.get_pixel(x, y)
            if not is_equal_approx(first.r, second.r) or not is_equal_approx(first.g, second.g) \
                    or not is_equal_approx(first.b, second.b) or not is_equal_approx(first.a, second.a):
                return false
    return true

func _test_map_settlement_focus() -> void:
    var previous_size := root.size
    root.size = Vector2i(844, 390)
    var instance = _new_main_scene()
    var game = instance.state
    game.reset(1, GameState.SMALL)
    _mount_campaign_fixture(instance)
    await process_frame
    var board = instance.board
    var home := Vector2i(5, 5)
    var site := Vector2i(9, 5)
    _click_tile(board, site)
    check(game.tile_visibility(1, site) == Visibility.UNEXPLORED and board.focus_tile != site,
        "tapping an undiscovered settlement does not reveal it")

    game.move_direction(1, Vector2i.RIGHT)
    var visible_snapshot: Dictionary = game.snapshot()
    _click_tile(board, site)
    var cell: float = board._cell_size()
    var site_rect := Rect2(board._origin(cell) + Vector2(site) * cell, Vector2.ONE * cell)
    check(board.focus_tile == site and Rect2(Vector2.ZERO, board.size).encloses(site_rect)
        and instance.move_hint.text == "Eastford · Neutral" and not board.selected
        and game.snapshot() == visible_snapshot,
        "tapping a scouted village centers it and shows its observed owner without moving an army")
    board._adjust_camera(board.size / 2.0, board.size / 2.0 + Vector2(40, 0))
    _click_tile(board, site)
    check(board.focus_tile == site and not board.camera_is_adjusted,
        "tapping the inspected site again recenters a panned map")

    game.move_direction(1, Vector2i.LEFT)
    game.hamlets[site].owner = 2
    instance.full_map_button.pressed.emit()
    _click_tile(board, site)
    check(board.focus_tile != site and not board.is_far(), "a tap on the whole map only goes to the place")
    _click_tile(board, site)
    check(game.tile_visibility(1, site) == Visibility.EXPLORED and board.focus_tile == site
        and instance.move_hint.text == "Eastford · Neutral (last seen)",
        "a remembered site shows the last observed owner after an unseen capture")

    _click_tile(board, home)
    _click_tile(board, home + Vector2i.RIGHT)
    check(board.selected and board.focus_tile == home and instance.follow_button.visible
        and game.selected_army(1).tile == home,
        "switching from a settlement to a friendly army restores route preview")

    instance._clear_selection()
    game.hamlets[site].name = "Northeast Market"
    game.factions[2].color = "Purple"
    game.factions[2].civilization = "Human"
    game.move_direction(1, Vector2i.RIGHT)
    game.move_direction(1, Vector2i.LEFT)
    instance._refresh()
    _click_tile(board, site)
    await process_frame
    var hint: Label = instance.move_hint
    check(hint.text == "Northeast Market · Purple Kingdom (last seen)" and hint.get_line_count() > 1
        and hint.get_line_count() == hint.get_visible_line_count()
        and hint.get_viewport_rect().encloses(hint.get_global_rect()),
        "a long remembered ownership label wraps fully inside the mobile landscape HUD")
    instance._clear_selection()
    instance._show_full_map()
    var wall := Vector2i(-1, -1)
    for cell_tile: Vector2i in game.footprint_cells:
        if game.footprint_cells[cell_tile] == home and cell_tile != home:
            wall = cell_tile
            break
    check(wall != Vector2i(-1, -1), "the capital has a non-gate footprint cell")
    game._visible[1][wall] = true
    game._explored[1][wall] = true
    game._visible[1].erase(home)
    game._explored[1].erase(home)
    Tap.press(instance, wall)
    check(not board.is_centered(), "a known wall does not expose an unknown gate")
    game._explored[1][home] = true
    var gate_snapshot: Dictionary = game.snapshot()
    Tap.press(instance, wall)
    check(board.focus_tile == home and instance.move_hint.text.contains("last seen")
        and game.snapshot() == gate_snapshot, "a known wall selects its known gate without changing the campaign")
    instance.free()
    root.size = previous_size


func _test_portrait_route_confirmation() -> void:
    var previous_size := root.size
    root.size = Vector2i(600, 850)
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    instance.state.factions[1].gold = 125000
    instance._refresh()
    await process_frame
    check(instance.gold_label.text == "125000"
        and instance.gold_label.get_viewport_rect().encloses(instance.gold_label.get_global_rect()),
        "a six-digit treasury stays inside the portrait campaign viewport")
    var board = instance.board
    _click_tile(board, Vector2i(4, 4))
    await process_frame
    var bounds: Rect2 = board.get_global_rect()
    var cell: float = board._cell_size()
    var destination := Vector2i(5, 4)
    var tap: Vector2 = board._origin(cell) + (Vector2(destination) + Vector2(0.5, 0.5)) * cell
    _click_board_position(board, tap)
    await process_frame
    check(instance.board_and_controls.vertical and board.get_global_rect() == bounds
        and instance.follow_button.visible and instance.state.selected_army(1).tile == Vector2i(4, 4),
        "the portrait Move button appears without shifting the route underneath the tap")
    _click_board_position(board, tap)
    check(instance.state.selected_army(1).tile == destination,
        "the same fixed portrait tap position confirms the previewed destination")
    instance.free()
    root.size = previous_size


func _click_tile(board: Control, tile: Vector2i) -> void:
    var cell_size: float = board._cell_size()
    var position: Vector2 = board._origin(cell_size) + (Vector2(tile) + Vector2(0.5, 0.5)) * cell_size
    _click_board_position(board, position)
    # A battle target first previews crossed swords (#503); the player's next tap opens the confirmation.
    var node: Node = board
    while node != null and not "combat_preview_tile" in node:
        node = node.get_parent()
    if node != null and node.combat_preview_tile != Vector2i(-1, -1):
        _click_board_position(board, position)


func _click_board_position(board: Control, position: Vector2) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = true
    event.position = position
    board._gui_input(event)
    event.pressed = false
    board._gui_input(event)

## How to Play: one recommended tutorial, the Game Guide and the Legend, each with a way back.
func _test_legend_screen() -> void:
    var previous_size := root.size
    var instance = _new_main_scene()
    root.add_child(instance)
    var menu = instance.start_menu
    var snapshot: Dictionary = instance.state.snapshot()
    var lore := FileAccess.get_file_as_string("res://docs/LORE.md").replace("\r\n", "\n")
    var approved := lore.get_slice("## The legend\n", 1).get_slice("\n## ", 0).strip_edges()
    for window_size: Vector2i in [Vector2i(390, 844), Vector2i(390, 664)]:
        root.size = window_size
        await process_frame
        await process_frame
        _press_start_menu(instance, "OpenHowToPlay")
        await process_frame
        await process_frame
        check(_start_page_fits(instance, ["Back", "StartGuidedTutorial", "OpenGameGuide", "OpenLegend"])
            and menu.find_children("*", "Button", true, false).filter(func(button: Button) -> bool:
                return button.text.contains("Tutorial")).size() <= 1,
            "How to Play offers one tutorial, the guide and the Legend at %s" % window_size)
        _press_start_menu(instance, "OpenLegend")
        await process_frame
        await process_frame
        var story: Label = menu.find_child("LegendStory", true, false)
        check(story.text == approved and not approved.is_empty() and not instance.board.is_visible_in_tree()
            and story.size.y >= story.get_combined_minimum_size().y and _start_page_fits(instance, ["Back"]),
            "the Legend shows the complete official text at %s" % window_size)
        _press_start_menu(instance, "Back")
        _press_start_menu(instance, "OpenGameGuide")
        var topics: Array = preload("res://scripts/ui/game_guide.gd").topics()
        for index in topics.size():
            _press_start_menu(instance, "Topic%d" % index)
            await process_frame
            await process_frame
            check(menu.page == "topic" and menu.find_child("Heading", true, false).text == topics[index].title
                and _start_page_fits(instance, ["Back"]),
                "the guide opens %s at %s" % [topics[index].title, window_size])
            _press_start_menu(instance, "Back")
        _press_start_menu(instance, "Back")
        check(menu.page == "how_to", "Back leads from the guide to How to Play")
        _press_start_menu(instance, "Back")
        check(menu.page == "main" and instance.state.snapshot() == snapshot,
            "Back leads to the main menu with the campaign state unchanged")
    instance.free()
    root.size = previous_size

## Every named control is on screen, inside the width, and at least 44 CSS pixels tall.
func _start_page_fits(instance, names: Array) -> bool:
    var viewport: Rect2 = instance.get_viewport_rect().grow(0.5)
    var pixels: float = float(root.size.x) / instance.get_viewport_rect().size.x
    for control_name: String in names:
        var control: Control = instance.start_menu.find_child(control_name, true, false)
        if control == null or not control.is_visible_in_tree() or not viewport.encloses(control.get_global_rect()) \
                or control.size.y * pixels < 43.9 or control.size.x * pixels < 43.9:
            print("does not fit: %s %s in %s" % [control_name, control.get_global_rect() if control != null else null, viewport])
            return false
    return true

func _test_startup_main_menu() -> void:
    var previous_size := root.size
    root.size = Vector2i(390, 664)
    var instance = _new_main_scene()
    var path: String = instance.campaign_path
    root.add_child(instance)
    await process_frame
    await process_frame
    var menu = instance.start_menu
    check(menu.visible and menu.page == "main" and menu.find_child("ResumeCampaign", true, false) == null
        and instance.menu_backdrop.visible and not instance.board.is_visible_in_tree(),
        "startup shows the illustrated menu and hides Continue when no save exists")
    check(_start_page_fits(instance, ["TitleCrest", "OpenNewGame", "OpenHowToPlay", "OpenSettings"]),
        "the title and actions fit with Safari's bars showing")
    var invalid := FileAccess.open(path, FileAccess.WRITE)
    invalid.store_32(0)
    invalid.close()
    instance._open_main_menu()
    check(menu.find_child("ResumeCampaign", true, false) == null and menu.feedback.contains("cannot be read"),
        "an unreadable save hides Continue and says why")
    DirAccess.remove_absolute(path)
    var game := GameState.new(2, 822)
    check(CampaignSave.write(game, false, path) == OK, "main menu test creates a compatible save")
    for window_size: Vector2i in [Vector2i(390, 664), Vector2i(390, 844)]:
        root.size = window_size
        await process_frame
        instance._open_main_menu()
        await process_frame
        await process_frame
        check(_start_page_fits(instance, ["TitleCrest", "ResumeCampaign", "OpenNewGame", "OpenHowToPlay", "OpenSettings"]),
            "the menu with Continue fits %s" % window_size)
    _press_start_menu(instance, "OpenSettings")
    await process_frame
    var version: Label = menu.find_child("VersionText", true, false)
    check(version.text.contains("Version %s" % ProjectSettings.get_setting("application/config/version"))
        and version.text.contains(instance._build_commit())
        and _start_page_fits(instance, ["Back", "AnimationsSystem", "AnimationsOn", "AnimationsOff", "SoundOn", "SoundOff"]),
        "Settings holds the animation choice and About names the version and build")
    _press_start_menu(instance, "Back")
    _press_start_menu(instance, "ResumeCampaign")
    check(instance.state.snapshot() == game.snapshot() and instance.board.is_visible_in_tree() and not menu.visible
        and not instance.menu_backdrop.visible and not instance.campaign_introduction.visible,
        "Continue restores the saved turn without the menu artwork or introduction")
    instance.free()
    DirAccess.remove_absolute(path)
    root.size = previous_size

func _test_default_campaign_menu() -> void:
    var previous_size := root.size
    root.size = Vector2i(390, 664)
    var instance = _new_main_scene()
    var path: String = instance.campaign_path
    root.add_child(instance)
    instance.start_menu.preference_path = "user://test-choices-%d.cfg" % Time.get_ticks_usec()
    instance._open_main_menu()
    await process_frame
    var menu = instance.start_menu
    var labels: Array = menu.find_children("*", "Button", true, false).filter(
        func(button: Button) -> bool: return button.is_visible_in_tree()).map(func(button: Button) -> String: return button.name)
    check(labels == ["OpenNewGame", "OpenHowToPlay", "OpenSettings"],
        "without a save the main menu is New Campaign, How to Play, Settings (got %s)" % [labels])
    _press_start_menu(instance, "OpenNewGame")
    await process_frame
    await process_frame
    check(menu.page == "setup" and menu.choices.kingdom == 1 and menu.choices.difficulty == GameState.AiDifficulty.NORMAL
        and menu.choices.first_turn == 0, "New Campaign opens on Blue, Normal, the player first")
    check(_start_page_fits(instance, ["Back", "MapExtra Small", "MapSmall", "MapStandard", "MapLarge", "KingdomBlue", "KingdomOrange", "DifficultyEasy", "DifficultyNormal",
        "DifficultyHard", "FirstTurnPlayer", "FirstTurnComputer", "FirstTurnRandom", "StartCampaign"]),
        "every campaign choice and Start fit one screen with Safari's bars showing")
    _press_start_menu(instance, "StartCampaign")
    await process_frame
    check(instance.state.scenario_id == GameState.EXTRA_SMALL and instance.state.computer_faction == 2
        and instance.state.player == 1 and not instance.state.is_computer_turn()
        and instance.state.ai_difficulty(2) == GameState.AiDifficulty.NORMAL and instance.board.is_visible_in_tree()
        and not FileAccess.file_exists(path),
        "the defaults start Extra Small against a Normal computer and write no save")

    instance._save_campaign(false, func(_message: String) -> void: pass)
    var first_save := FileAccess.get_file_as_bytes(path)
    check(not instance.confirm_dialog.visible and not first_save.is_empty(), "the first save of a campaign asks nothing")
    check(instance.state.move_direction(1, Vector2i.RIGHT), "the running campaign makes progress")
    instance._save_campaign(false, func(_message: String) -> void: pass)
    first_save = FileAccess.get_file_as_bytes(path)
    check(not instance.confirm_dialog.visible, "saving again over the same campaign asks nothing")
    check(instance.state.move_direction(1, Vector2i.RIGHT), "the running campaign makes unsaved progress")
    var running: Dictionary = instance.state.snapshot()

    instance.campaign_button.pressed.emit()
    instance.reward_choices.find_child("NewCampaign", false, false).pressed.emit()
    _press_start_menu(instance, "KingdomOrange")
    _press_start_menu(instance, "DifficultyHard")
    _press_start_menu(instance, "FirstTurnComputer")
    _press_start_menu(instance, "Back")
    check(not menu.visible and instance.state.snapshot() == running and FileAccess.get_file_as_bytes(path) == first_save,
        "leaving the setup keeps the running campaign and its save")
    instance.reward_choices.find_child("NewCampaign", false, false).pressed.emit()
    _press_start_menu(instance, "KingdomOrange")
    _press_start_menu(instance, "DifficultyHard")
    _press_start_menu(instance, "FirstTurnComputer")
    check(menu.choices.kingdom == 2 and menu.choices.difficulty == GameState.AiDifficulty.HARD
        and menu.choices.first_turn == 1 and not menu.find_child("KingdomBlue", true, false).button_pressed,
        "each choice replaces the one before")
    _press_start_menu(instance, "StartCampaign")
    var dialog = instance.confirm_dialog
    check(dialog.visible and instance.state.snapshot() == running, "starting over unsaved progress asks first")
    dialog.find_child("CancelAction", true, false).pressed.emit()
    check(not dialog.visible and instance.state.snapshot() == running and menu.visible, "Cancel keeps the running campaign")
    menu.find_child("StartCampaign", true, false).grab_focus()
    _press_start_menu(instance, "StartCampaign")
    check(root.gui_get_focus_owner() == dialog.cancel_button and dialog.cancel_button.find_next_valid_focus() == dialog.confirm_button
        and dialog.confirm_button.find_next_valid_focus() == dialog.cancel_button, "Tab stays inside the question")
    var escape := InputEventAction.new()
    escape.action = "ui_cancel"
    escape.pressed = true
    dialog._unhandled_key_input(escape)
    check(not dialog.visible and root.gui_get_focus_owner() == menu.find_child("StartCampaign", true, false),
        "Escape cancels and focus returns to the button that asked")
    _press_start_menu(instance, "StartCampaign")
    dialog.find_child("ConfirmAction", true, false).pressed.emit()
    await _await_enemy_turn(instance)
    check(instance.state.player == 2 and instance.state.day == 1 and instance.state.first_player() == 1
        and instance.state.computer_faction == 1 and instance.state.ai_difficulty(1) == GameState.AiDifficulty.HARD
        and FileAccess.get_file_as_bytes(path) == first_save,
        "Orange against a Hard computer that opens; the older save is untouched")
    check(not instance.new_day_report.visible and instance.board.is_visible_in_tree(),
        "day 1 opens on the map, without an empty report")
    check(not instance._has_unsaved_progress(), "the rival's opening turn is not progress the player can lose")

    instance._save_campaign(false, func(_message: String) -> void: pass)
    check(dialog.visible and FileAccess.get_file_as_bytes(path) == first_save, "replacing another campaign's save asks first")
    dialog.find_child("CancelAction", true, false).pressed.emit()
    check(FileAccess.get_file_as_bytes(path) == first_save, "Keep It leaves the older save")
    instance._save_campaign(false, func(_message: String) -> void: pass)
    dialog.find_child("ConfirmAction", true, false).pressed.emit()
    var replaced := CampaignSave.read(path)
    check(replaced.error == OK and replaced.state.snapshot() == instance.state.snapshot(), "Replace Save stores the running campaign")
    check(not instance._has_unsaved_progress(), "a stored campaign has nothing left to lose")
    instance.opening_rival_turn = true
    instance._resume_campaign(false)
    check(not instance.opening_rival_turn and not instance._has_unsaved_progress(), "a resumed campaign has no opening rival turn")
    instance.save_unconfirmed = true
    instance._resume_campaign(false)
    check(instance._has_unsaved_progress(), "resuming a save the browser never confirmed still asks before leaving")
    instance.save_unconfirmed = false
    instance._open_main_menu()
    _press_start_menu(instance, "OpenNewGame")
    check(menu.choices.kingdom == 2 and menu.choices.difficulty == GameState.AiDifficulty.HARD
        and menu.choices.first_turn == 1 and menu.find_child("KingdomOrange", true, false).button_pressed,
        "the last started choices are remembered")
    menu.find_child("Back", true, false).grab_focus()
    _press_start_menu(instance, "Back")
    check(menu.page == "main" and menu.is_ancestor_of(root.gui_get_focus_owner()), "keyboard focus follows the menu page")
    var openers := {}
    menu.choices.first_turn = 2
    for _draw in 64:
        openers[menu.choices.starting_seat()] = true
    check(openers.size() == 2, "a random first turn can open with either kingdom")
    instance.state.campaign_outcome = GameState.CampaignOutcome.STEEL
    check(instance._has_unsaved_progress(), "an unsaved result is worth asking about too")
    check(menu.saved_summary == "Day 1 · Hard · Orange Kingdom", "Continue describes the saved campaign (got %s)" % menu.saved_summary)
    DirAccess.remove_absolute(menu.preference_path)
    instance.free()
    DirAccess.remove_absolute(path)
    root.size = previous_size

func _test_guided_tutorial_ui() -> void:
    var hud_prior_size := root.size
    root.size = Vector2i(390, 844)
    var instance = _new_main_scene()
    var path: String = instance.campaign_path
    root.add_child(instance)
    await process_frame
    _press_start_menu(instance, "OpenHowToPlay")
    var start: Button = instance.start_menu.find_child("StartGuidedTutorial", true, false)
    check(start != null, "How to Play offers the Guided Tutorial")
    if start == null:
        instance.free()
        DirAccess.remove_absolute(path)
        return
    start.pressed.emit()
    await process_frame
    var bar = instance.guided_bar
    var before := FileAccess.get_file_as_bytes(path)
    check(bar.visible and instance.state.scenario_id == GameState.TUTORIAL and not instance.tutorial_bar.visible
        and bar.progress_label.text.to_upper().contains("STEP 1 OF") and not bar.continue_button.disabled,
        "the Guided Lesson opens on step 1 in its isolated game with Continue enabled")
    var lesson_state: Dictionary = instance.state.snapshot()
    instance.campaign_button.pressed.emit()
    Tap.press(instance, Vector2i.ZERO)
    instance._end_turn()
    instance._save_campaign(false, func(_message: String) -> void: pass)
    await process_frame
    check(not instance.campaign_button.visible and not instance.reward_panel.visible
        and instance.state.snapshot() == lesson_state and FileAccess.get_file_as_bytes(path) == before,
        "the Guided Lesson blocks the Campaign menu, Save, End Turn and board commands")
    var off_target: Vector2i = instance.guided.current().camera + Vector2i(5, 5)
    Tap.press(instance, off_target)
    check(instance.guided.index == 0, "tapping a tile other than the highlighted one does not activate the step")
    Tap.press(instance, instance.guided.current().camera)
    await process_frame
    check(instance.guided.index == 1 and bar.progress_label.text.to_upper().contains("STEP 2 OF"),
        "tapping the highlighted tile activates the current step exactly once")
    instance._restart_guided_tutorial()
    var total: int = instance.guided.current().total
    var steps := 0
    while not instance.guided.current().is_empty() and steps < total + 2:
        var expected: String = instance.guided.current().expected
        bar.continue_button.pressed.emit()
        await process_frame
        steps += 1
        if instance.guided.index != steps:
            check(false, "Continue advances exactly one scripted step (stuck at %s)" % expected)
            break
    check(steps == total and instance.guided.finished and bar.continue_button.disabled
        and bar.progress_label.text == "Lesson complete" and not instance.reward_panel.visible,
        "Continue replays every lesson step and ends on the completion prompt without a campaign-finished dialog")
    bar.restart_button.pressed.emit()
    await process_frame
    check(instance.guided.index == 0 and bar.progress_label.text.to_upper().contains("STEP 1 OF"),
        "Restart Lesson starts a fresh seeded game")
    bar.exit_button.pressed.emit()
    await process_frame
    check(instance.guided == null and not bar.visible and FileAccess.get_file_as_bytes(path) == before,
        "Exit Lesson releases the lesson and leaves the campaign save untouched")
    instance._start_guided_tutorial()
    await process_frame
    for _step in range(4):
        bar.continue_button.pressed.emit()
        await process_frame
    check(instance.guided.index == 4, "four lesson steps complete before exiting")
    var gold_before: int = instance.state.factions[1].gold
    var day_before: int = instance.state.day
    bar.exit_button.pressed.emit()
    await process_frame
    instance._start_guided_tutorial()
    await process_frame
    check(instance.guided.index == 4 and instance.state.factions[1].gold == gold_before
        and instance.state.day == day_before and bar.progress_label.text.to_upper().contains("STEP 5 OF"),
        "re-entering the Guided Lesson resumes at the saved step with the same game state")
    while instance.guided.current().highlight != "map":
        bar.continue_button.pressed.emit()
        await process_frame
    await process_frame
    await process_frame
    await process_frame  # deferred touch-height updates settle before the layout is read
    await process_frame
    await process_frame
    await process_frame
    var coach_target: Rect2 = instance.guided_coach.current_target()
    var tile_rect: Rect2 = instance.board.tile_screen_rect(instance.guided.current().camera)
    check(instance.guided_coach.visible and coach_target.has_area() and coach_target == tile_rect,
        "the coach rings the highlighted tile and follows the camera")
    bar.restart_button.pressed.emit()
    await process_frame
    bar.exit_button.pressed.emit()
    await process_frame
    check(instance._saved_guided_step() == 0 and not instance.guided_coach.visible,
        "restarting clears the resume point and exiting hides the coach")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(instance.GUIDED_PROGRESS_PATH))
    instance.free()
    DirAccess.remove_absolute(path)
    root.size = hud_prior_size

func _test_tutorial_menu() -> void:
    var instance = _new_main_scene()
    var path: String = instance.campaign_path
    var campaign := GameState.new(2, 289)
    check(CampaignSave.write(campaign, false, path) == OK, "tutorial menu test creates a campaign save")
    var saved := FileAccess.get_file_as_bytes(path)
    root.add_child(instance)
    await process_frame
    var can_continue: bool = instance.start_menu.find_child("ResumeCampaign", true, false) != null
    instance._open_campaign_menu(true)
    var start: Button = instance.reward_choices.find_child("StartTutorial", true, false)
    check(can_continue and start != null,
        "the main menu offers Continue and the retained setup starts the practice map")
    if start == null:
        instance.free()
        DirAccess.remove_absolute(path)
        return
    start.pressed.emit()
    await process_frame
    check(instance.state.scenario_id == GameState.TUTORIAL and instance.tutorial_bar.visible
        and instance.board.tutorial_target == GameState.TutorialScenario.CAPITAL,
        "the tutorial opens on its map with an instruction and highlighted Warlord")
    var board = instance.board
    _click_tile(board, GameState.TutorialScenario.CAPITAL)
    var before_step: Dictionary = instance.state.snapshot()
    _click_tile(board, Vector2i(8, 12))
    check(instance.attack_button.visible and instance.state.snapshot() == before_step,
        "known tutorial guardian waits for confirmation without charging the approach")
    instance.attack_button.pressed.emit()
    instance.attack_confirmation.confirm_button.pressed.emit()
    check(not instance.state.locations.has(GameState.TutorialScenario.MONSTERS), "the tutorial step triggers mandatory combat")
    check(instance.battle_report.visible and instance.tutorial_hint.text.contains("battle results"),
        "the battle report displays the tutorial prompt")
    instance.battle_report.done.pressed.emit()
    instance.find_child("EndTurn", true, false).pressed.emit()
    _confirm_end_turn_warning(instance)
    check(instance.state.player == 1 and instance.state.day == 2 and not instance.handoff.visible
        and instance.move_hint.text.contains("Income"),
        "End Turn reports income and advances past the passive rival without a handoff")
    instance._save_campaign(false, func(_message: String) -> void: pass)
    instance._start_tutorial()
    var second := Vector2i(9, 13)
    instance.state.locations[second] = {"name": "Patrol", "guarded": true, "guardians": {"spearmen": 1},
        "neutral_encounter": true}
    Tap.press(instance, GameState.TutorialScenario.CAPITAL)
    Tap.press(instance, Vector2i(8, 12))
    var initial: Dictionary = instance.state.snapshot()
    instance.attack_button.pressed.emit()
    instance.attack_confirmation.confirm_button.pressed.emit()
    check(instance.state.snapshot() == initial and instance.attack_tile == second and instance.attack_button.visible,
        "each known overlapping guardian requires its own confirmation before spending")
    instance.attack_button.pressed.emit()
    instance.attack_confirmation.confirm_button.pressed.emit()
    check(instance.state.battle_count == 2 and instance.pending_interceptions.size() == 1,
        "confirming the second group commits the step and queues both reports")
    instance.battle_report.done.pressed.emit()
    instance.battle_report.done.pressed.emit()
    instance._leave_tutorial()
    check(FileAccess.get_file_as_bytes(path) == saved
        and instance.start_menu.find_child("ResumeCampaign", true, false) != null,
        "tutorial play, restart and exit preserve the save and return to Continue")
    instance.free()
    DirAccess.remove_absolute(path)


func _test_tutorial_forge_scene() -> void:
    var instance = _new_main_scene()
    root.add_child(instance)
    await process_frame
    instance._start_tutorial()
    var game: GameState = instance.state
    var map := GameState.TutorialScenario
    var warlord := game.selected_army(1)
    warlord.tile = map.BURIAL_TILE + Vector2i.DOWN
    var ranger := GameState.Heroes.create(3, "Ranger", "Lysa")
    ranger.visited_improvements[map.LODGE] = true
    GameState.Artifacts.receive(ranger, map.BURIED_RELIC)
    GameState.Artifacts.receive(warlord.heroes[0], GameState.Artifacts.SWORD)
    GameState.Artifacts.receive(warlord.heroes[0], GameState.Artifacts.RING)
    var army := Scenario.create_warlord_army(3, map.BURIAL_TILE, {})
    army.heroes = [ranger]
    check(game.add_scenario_army(1, army), "the forge lesson fixture has two friendly armies beside each other")
    game.hamlets[map.HAMLET].owner = 1
    for tile: Vector2i in [map.MONSTERS, map.RIDERS, map.INFANTRY, map.EXPERIENCE, map.GOLD,
            map.SWORD_SITE, map.RING_SITE]:
        game.locations.erase(tile)
    for tile: Vector2i in map.FRAGMENT_SITES:
        game.factions[1].fragments[tile] = true
    game.buried_relic_recovered = true
    instance._choose_tutorial_route("Crown")
    check(instance.tutorial_hint.text.contains("move onto the Ranger's square"), "the lesson brings the Warlord to the Ranger")
    Tap.press(instance, warlord.tile)
    Tap.press(instance, map.BURIAL_TILE)
    check(warlord.tile == map.BURIAL_TILE and instance.tutorial_hint.text.contains("Press Merge")
        and instance.merge_here_button.is_visible_in_tree(), "the lesson prompts for Merge once both stand on the forge")
    instance.merge_here_button.pressed.emit()
    check(game.selected_army(1).heroes.size() == 2, "Merge joins the Warlord and the Ranger in the lesson")
    instance._open_troops()
    instance.troop_panel.artifacts_button.pressed.emit()
    check(instance.tutorial_hint.text.contains("transfer the Crown Relics"),
        "opening Artifacts prompts for relic transfer")
    var panel = instance.artifact_panel
    panel.hero_picker.select(panel.hero_picker.get_item_index(3))
    panel.hero_picker.item_selected.emit(panel.hero_picker.selected)
    panel.transfer_button.pressed.emit()
    check(instance.tutorial_hint.text.contains("then confirm to win"), "the lesson updates after relic transfer")
    panel.forge_button.pressed.emit()
    panel.forge_confirmation.get_ok_button().pressed.emit()
    await process_frame
    check(instance.reward_choices.get_child(0).text == "Victory of the Crown"
        and instance.tutorial_hint.text.is_empty(), "the tutorial prompts end when the player forges the Crown")
    instance.free()

func _test_first_tap_acts_immediately() -> void:
    # TAD v0.11 #464/#465: with nothing selected, the very first map tap previews a route, and a second
    # tap on the same tile moves the hero. No dial and no preliminary selection tap.
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance._clear_selection()
    instance._refresh()
    var army: Dictionary = instance.state.selected_army(1)
    var start: Vector2i = army.tile
    var reachable: Dictionary = instance.state.reachable_tiles(1)
    var destination := Vector2i(-1, -1)
    for tile: Vector2i in reachable:
        if tile != start and tile.distance_squared_to(start) >= 4 and instance.state.army_id_at(1, tile) == 0:
            destination = tile
            break
    check(destination != Vector2i(-1, -1) and not instance.board.selected, "a distant reachable tile exists and nothing is selected")
    Tap.press(instance, destination)
    check(instance.board.selected and instance.preview_destination == destination and not instance.board.preview.is_empty()
        and instance.state.selected_army(1).tile == start,
        "the first tap selects the active hero and shows a route preview without moving")
    Tap.press(instance, destination)
    check(instance.state.selected_army(1).tile == destination or instance.state.selected_army(1).tile != start,
        "a second tap on the previewed tile confirms and moves the hero")
    instance.queue_free()
    await process_frame

func _test_tap_and_dial_move_identically() -> void:
    # TAD v0.11 #465: the dial is optional; tapping an adjacent tile twice yields the same engine state as one dial step.
    var tapped = _new_main_scene()
    _mount_campaign_fixture(tapped)
    var dialed = _new_main_scene()
    _mount_campaign_fixture(dialed)
    await process_frame
    var start: Vector2i = tapped.state.selected_army(1).tile
    var step := Vector2i.ZERO
    for direction: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
        var candidate: Vector2i = start + direction
        if tapped.state.reachable_tiles(1).has(candidate) and tapped.state.army_id_at(1, candidate) == 0:
            step = direction
            break
    check(step != Vector2i.ZERO, "an adjacent reachable tile exists for the parity check")
    tapped._clear_selection()
    tapped._refresh()
    tapped._on_tile_pressed(start + step)
    tapped._on_tile_pressed(start + step)
    dialed._focus_hero_from_carousel(dialed.state.army_id_at(1, start), dialed.state.selected_army(1).heroes[0].id)
    dialed._step_direction(step)
    var a: Dictionary = tapped.state.selected_army(1)
    var b: Dictionary = dialed.state.selected_army(1)
    check(a.tile == b.tile and a.tile == start + step and a.get("movement", -1) == b.get("movement", -1)
        and tapped.state.factions[1].gold == dialed.state.factions[1].gold,
        "tap-to-move and the dial leave the same position, movement and gold")
    tapped.queue_free()
    dialed.queue_free()
    await process_frame

func _test_settlement_roads_connected() -> void:
    # TAD v0.11 #468, v0.13 #547: every settlement's gate approach is a road, all roads form one network without loose
    # ends, and a map with the same settlements on both sides has the same roads on both sides.
    var Road: int = GameState.Movement.Terrain.ROAD
    var Footprints := GameState.Footprints
    var cases := [[GameState.TUTORIAL, 1], [GameState.EXTRA_SMALL, 1], [GameState.SMALL, 1], [GameState.SMALL, 7]]
    for seed_value in [1, 2, 3, 5, 7, 10, 11]:
        cases.append([GameState.SEEDED_SMALL, seed_value])
    for seed_value in [1, 2, 7]:
        cases.append([GameState.STANDARD, seed_value])
    cases.append([GameState.LARGE, 1])
    for item: Array in cases:
        var game := GameState.new(1, item[1], item[0])
        var access: Array[Vector2i] = []
        var all_roads := true
        for settlement: Dictionary in game.settlements():
            var cell: Vector2i = settlement.tile + game.settlement_gate_facing(settlement.tile)
            access.append(cell)
            all_roads = all_roads and game.terrain.get(cell, -1) == Road
        var roads := _open_roads(game.terrain, game.footprint_cells)
        check(all_roads and _joined_roads(roads, access[0]) == roads.size(),
            "%s seed %d: every settlement gate opens onto the one road network" % [item[0], item[1]])
        var loose := _loose_road_ends(roads, access + game.locations.keys())
        check(loose.is_empty(), "%s seed %d: no road leads nowhere %s" % [item[0], item[1], loose])
        if item[0] in [GameState.EXTRA_SMALL, GameState.SMALL, GameState.SEEDED_SMALL]:
            var last_tile: Vector2i = game.map_size - Vector2i.ONE
            check(roads.keys().all(func(tile: Vector2i) -> bool: return roads.has(last_tile - tile)),
                "%s seed %d: both kingdoms have the same roads" % [item[0], item[1]])
    # Two castles in every pair of directions: in the open, and with one castle against each edge of the map.
    for first: Vector2i in Footprints.SIDES:
        for second: Vector2i in Footprints.SIDES:
            for origin: Vector2i in [Vector2i(4, 4), Vector2i(1, 1), Vector2i(18, 1), Vector2i(1, 18), Vector2i(18, 18)]:
                var terrain := {}
                for y in 20:
                    for x in 20:
                        terrain[Vector2i(x, y)] = GameState.Movement.Terrain.GRASSLAND
                var cells := {}
                var gates := {origin + first: first, Vector2i(10, 10) + second: second}
                for gate: Vector2i in gates:
                    for offset: Vector2i in Footprints.centered(gates[gate]):
                        cells[gate + offset] = gate
                var access := []
                for gate: Vector2i in gates:
                    if terrain.has(gate + gates[gate]):
                        access.append(gate + gates[gate])
                Footprints.connect_roads(terrain, cells)
                var roads := _open_roads(terrain, cells)
                check(access.all(func(tile: Vector2i) -> bool: return roads.has(tile))
                    and _joined_roads(roads, access[0]) == roads.size() and _loose_road_ends(roads, access).is_empty()
                    and cells.keys().all(func(tile: Vector2i) -> bool: return terrain[tile] != Road),
                    "castles at %s facing %s and facing %s share one road outside their walls" % [origin, first, second])
    # A straight road where one fits, and nothing left of a road to nowhere.
    var field := {}
    for y in 9:
        for x in 20:
            field[Vector2i(x, y)] = GameState.Movement.Terrain.GRASSLAND
    for x in range(8, 11):
        field[Vector2i(x, 7)] = Road
    var plots := {}
    for offset: Vector2i in Footprints.centered(Vector2i.RIGHT):
        plots[Vector2i(3, 3) + offset] = Vector2i(3, 3)
    for offset: Vector2i in Footprints.centered(Vector2i.LEFT):
        plots[Vector2i(16, 3) + offset] = Vector2i(16, 3)
    Footprints.connect_roads(field, plots)
    var straight := _open_roads(field, plots)
    check(straight.size() == 12 and straight.keys().all(func(tile: Vector2i) -> bool: return tile.y == 3),
        "two gates in line get one straight road and an unused road returns to grass")
    # A river with no crossing: each gate keeps its approach and generation still ends.
    for y in 9:
        for x in range(9, 11):
            field[Vector2i(x, y)] = GameState.Movement.Terrain.WATER
    for tile: Vector2i in straight:
        if field[tile] == Road:
            field[tile] = GameState.Movement.Terrain.GRASSLAND
    Footprints.connect_roads(field, plots)
    check(_open_roads(field, plots).keys() == [Vector2i(4, 3), Vector2i(15, 3)],
        "gates with no ground route between them keep only their own approach")

func _open_roads(terrain: Dictionary, cells: Dictionary) -> Dictionary:
    var roads := {}
    for tile: Vector2i in terrain:
        if terrain[tile] == GameState.Movement.Terrain.ROAD and not cells.has(tile):
            roads[tile] = true
    return roads

func _joined_roads(roads: Dictionary, start: Vector2i) -> int:
    var seen := {start: true}
    var queue: Array[Vector2i] = [start]
    while not queue.is_empty():
        var tile: Vector2i = queue.pop_front()
        for side: Vector2i in GameState.Footprints.SIDES:
            if roads.has(tile + side) and not seen.has(tile + side):
                seen[tile + side] = true
                queue.append(tile + side)
    return seen.size()

func _loose_road_ends(roads: Dictionary, served: Array) -> Array:
    return roads.keys().filter(func(tile: Vector2i) -> bool:
        return tile not in served and GameState.Footprints.SIDES.filter(func(side: Vector2i) -> bool:
            return roads.has(tile + side)).size() < 2)

func _test_post_battle_position() -> void:
    var tile := Vector2i(5, 4)
    var game := _field_battle_fixture(42, tile)
    var start: Vector2i = game.selected_army(1).tile
    var result := game.attack_army(1, tile)
    check(result.outcome == Battle.Outcome.ATTACKER_WINS and game.selected_army(1).tile == tile
        and game.selected_army(2).is_empty(),
        "a winning attacker ends the battle standing on the defeated army's tile (started at %s)" % start)
    game = _field_battle_fixture(42, tile)
    game.selected_army(1).troops.clear()
    game.selected_army(1).heroes[0].hp = 1
    game.selected_army(2).troops = {"archers": 30}
    result = game.attack_army(1, tile)
    check(result.outcome == Battle.Outcome.DEFENDER_WINS and game.selected_army(1).is_empty()
        and game.selected_army(2).tile == tile, "a defeated attacker leaves the map and the defender holds its tile")

func _test_quantity_picker() -> void:
    var picker := preload("res://scripts/ui/quantity_picker.gd").new()
    root.add_child(picker)
    var seen := []
    picker.value_changed.connect(func(v: float) -> void: seen.append(v))
    picker.set_available(10)
    check(picker.max_value == 10.0 and picker.value == 1.0, "the picker caps at the selected stack")
    picker.preset_all.pressed.emit()
    check(picker.value == 10.0 and picker.plus.disabled and not picker.minus.disabled, "All moves the whole stack")
    picker.preset_half.pressed.emit()
    check(picker.value == 5.0 and picker.heading.text.begins_with("5 to move"), "Half moves half and the heading says so")
    picker.plus.pressed.emit()
    picker.plus.pressed.emit()
    picker.minus.pressed.emit()
    check(picker.value == 6.0, "plus and minus step by one")
    picker.value = 99.0
    check(picker.value == 10.0, "a typed or slid quantity can never exceed the stack")
    picker.preset_one.pressed.emit()
    picker.minus.pressed.emit()
    check(picker.value == 1.0 and picker.minus.disabled, "one is the minimum")
    picker.set_available(3)
    picker.value = 3.0
    picker.set_available(2)
    check(picker.value == 2.0 and seen.size() > 0, "shrinking the stack pulls the quantity down and notifies listeners")
    picker.queue_free()

func _test_settlement_stage_art() -> void:
    var board := preload("res://scripts/ui/terrain_board.gd").new()
    var game := GameState.new()
    board.state = game
    var capital: Dictionary = game.factions[1].capital
    var nine: Array = []
    for tile: Vector2i in game.footprint_cells:
        if game.footprint_cells[tile] == capital.tile:
            nine.append(tile)
    check(board._settlement_stage(capital, 2, nine) == "castle", "a capital is always drawn as a castle")
    var partial: Array = nine.slice(0, 3)
    check(board._settlement_stage(capital, 2, partial) == "castle", "a partly seen settlement keeps the plain-ground plan")
    var hamlet := {"tile": Vector2i(1, 1), "owner": 2, "buildings": []}
    check(board._settlement_stage(hamlet, 2, nine) == "village", "a hamlet without buildings is a village")
    hamlet.buildings = ["Barracks"]
    check(board._settlement_stage(hamlet, 1, nine) == "village",
        "an explored (not visible) foreign hamlet never reveals its buildings through its art")
    check(board._settlement_stage(hamlet, 2, nine) == "town", "a hamlet in view with a building is a town")
    hamlet.owner = game.player
    check(board._settlement_stage(hamlet, 1, nine) == "town", "the owner always sees the town art")
    board.free()

func _test_improvement_spent_marker() -> void:
    var board := preload("res://scripts/ui/terrain_board.gd").new()
    var game := GameState.new()
    board.state = game
    var army: Dictionary = game.selected_army(1)
    var tile := Vector2i(13, 20)
    check(not board._improvement_spent(tile), "an unused improvement site is not drawn as spent")
    for hero: Dictionary in army.heroes:
        hero.get_or_add("visited_improvements", {})[tile] = true
    check(board._improvement_spent(tile), "a site every selected hero has used is drawn as spent")
    board.free()

func _test_improvement_site_art() -> void:
    var board := preload("res://scripts/ui/terrain_board.gd").new()
    var game := GameState.new()
    board.state = game
    var kinds := {}
    for tile: Vector2i in game.locations:
        var site: Dictionary = game.locations[tile]
        if not site.has("improvement"):
            continue
        var attribute := str(site.improvement.attribute)
        check(board.SITE_ART.has(attribute), "%s (%s) has its own site illustration" % [site.name, attribute])
        kinds[attribute] = board.SITE_ART[attribute]
        game._visible[1][tile] = true
        check(str(game.scouted_landmarks(1)[tile].improves) == attribute, "%s is observed as improving %s" % [site.name, attribute])
    check(not kinds.is_empty(), "the default scenario contains at least one improvement site")
    var textures := {}
    for texture: Texture2D in board.SITE_ART.values():
        textures[texture] = true
    check(textures.size() == board.SITE_ART.size(), "every improvement kind uses a different illustration")
    board.free()

func _test_artifact_slot_tap() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var army: Dictionary = instance.state.selected_army(1)
    Tap.press(instance, army.tile)
    var hero: Dictionary = army.heroes[0]
    GameState.Artifacts.receive(hero, GameState.Artifacts.IRON_HELM)
    instance._open_troops()
    var panel = instance.troop_panel
    var sheet: HeroSheet = panel.hero_sheet
    check(sheet.slot_tiles.helmet.item.text == "Iron Helm", "a received helm is worn and shown in its slot")
    sheet.slot_pressed.emit("weapon")
    check(hero.equipment.get("weapon", "").is_empty() and panel.feedback.text.contains("fits"),
        "tapping an empty slot with nothing fitting explains why")
    sheet.slot_pressed.emit("helmet")
    check(not hero.equipment.has("helmet") and hero.backpack == [GameState.Artifacts.IRON_HELM]
        and sheet.slot_tiles.helmet.item.text == "—", "tapping a filled slot returns the item to the backpack")
    sheet.slot_pressed.emit("helmet")
    check(hero.equipment.get("helmet", "") == GameState.Artifacts.IRON_HELM and hero.backpack.is_empty()
        and sheet.slot_tiles.helmet.item.text == "Iron Helm", "tapping an empty slot wears the fitting backpack item")
    instance.queue_free()

func _test_fountain_scene() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var fountain := Vector2i(-1, -1)
    for tile: Vector2i in instance.state.locations:
        if instance.state.locations[tile].get("improvement", {}).get("attribute", "") == "defense_bonus":
            fountain = tile
    check(fountain != Vector2i(-1, -1), "the fixture campaign contains the Fountain of Endurance")
    var army: Dictionary = instance.state.selected_army(1)
    var hero: Dictionary = army.heroes[0]
    var defense_before: float = hero.get("defense_bonus", 0.0)
    army.tile = fountain
    instance._refresh()
    check(instance.visit_button.visible, "the map offers a visit while standing at the Fountain")
    instance.visit_button.pressed.emit()
    check(instance.reward_panel.visible and instance.reward_choices.get_child(0).text.contains("+5% troop defense"),
        "the visit panel describes the troop benefit")
    instance.reward_choices.get_child(1).pressed.emit()
    check(is_equal_approx(hero.defense_bonus, defense_before + 0.05) and not instance.visit_button.visible,
        "visiting the Fountain adds 5% troop defense once and hides the spent option")
    instance.queue_free()
    await process_frame

func _test_crown_progress_dialog() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    instance.victory_progress_label.pressed.emit()
    await process_frame
    var progress = instance.get_node("CrownProgress")
    check(progress.visible and progress.find_children("*", "TextureRect", true, false).size() == 3,
        "the Crown dialog shows all three relic illustrations")
    progress.hide()
    await process_frame
    instance.state = GameState.new(1, 1, GameState.SMALL)
    instance.board.state = instance.state
    var hero: Dictionary = instance.state.selected_army(1).heroes[0]
    hero.backpack = instance.state._scenario_relics.duplicate()
    var last_relic: String = hero.backpack.pop_back()
    instance._refresh()
    await process_frame
    check(not instance.has_node("CrownProgress"), "incomplete set stays quiet")
    var companion := GameState.Heroes.create(99, "Ranger", "Lysa")
    companion.backpack = [last_relic]
    instance.state.selected_army(1).heroes.append(companion)
    instance.reward_panel.show()
    instance._refresh()
    await process_frame
    check(not instance.has_node("CrownProgress"), "wait for reward dismissal")
    instance._close_reward()
    await process_frame
    await process_frame
    var prompt = instance.get_node_or_null("CrownProgress")
    check(prompt != null and prompt.visible and prompt.title == "Crown Victory", "relics split across heroes open Crown guidance")
    if prompt != null:
        prompt.hide()
    await process_frame
    instance._refresh()
    await process_frame
    check(not instance.has_node("CrownProgress") and instance.state.campaign_outcome == GameState.CampaignOutcome.ONGOING,
        "dismissal neither wins nor repeats on refresh")
    instance.queue_free()
    await process_frame

func _test_xs_context() -> void:
    var instance = _new_main_scene()
    _mount_campaign_fixture(instance)
    await process_frame
    var game: GameState = instance.state
    var army := game.selected_army(1)
    var site := Vector2i(5, 4)
    var target := Vector2i(6, 4)
    game.burial_tile = site
    game.terrain[site] = Terrain.GRASSLAND
    game.terrain[target] = Terrain.GRASSLAND
    game.locations.erase(target)
    game._update_scouting(1)
    instance.board.selected = true
    instance.preview_destination = target
    instance._refresh()
    check(game.revealed_burial_tile(1) != site, "no excavation hint before fragment discovery")
    for index in game.fragment_total():
        game.factions[1].fragments[Vector2i(index, 0)] = true
    instance._follow_preview()
    var prompt = instance.get_node_or_null("ExcavationSite")
    check(army.tile == site and prompt != null and prompt.visible, "revealed dig interrupts the route")
    if prompt:
        prompt.get_cancel_button().pressed.emit()
        prompt.hide()
    check(army.tile == target, "Continue Moving resumes the route")
    # The dig site lies just before a guarded square: one question at a time, and no battle without the second one.
    var guard := Vector2i(7, 4)
    var had_guard: Variant = game.locations.get(guard)
    game.terrain[guard] = Terrain.GRASSLAND
    game.locations[guard] = {"name": "Guard", "guarded": true, "guardians": {"dragons": 40}, "neutral_encounter": true}
    await process_frame
    army.tile = Vector2i(4, 4)
    army.movement_spent = Vector2i(0, 1)
    game._update_scouting(1)
    instance.preview_destination = target
    instance._refresh()
    instance._follow_preview()
    prompt = instance.get_node_or_null("ExcavationSite")
    check(army.tile == site and prompt != null and prompt.visible and not instance.attack_confirmation.visible,
        "the dig site and the battle ahead do not ask at the same time")
    if prompt:
        prompt.get_cancel_button().pressed.emit()
        prompt.hide()
    check(army.tile == site and instance.preview_destination == target and instance.move_hint.text.contains("Crushing Defeat")
        and game.battle_count == 0, "moving on from the dig site shows the battle ahead again and starts nothing")
    game.locations.erase(guard)
    if had_guard != null:
        game.locations[guard] = had_guard
    army.tile = target
    game._update_scouting(1)
    instance._refresh()
    await process_frame
    instance._step_direction(Vector2i.LEFT)
    await process_frame
    prompt = instance.get_node_or_null("ExcavationSite")
    if prompt:
        prompt.hide()
    check(army.tile == site and not game.can_excavate(1), "Stop Here preserves movement spent")
    game.end_turn(1)
    game.end_turn(2)
    instance._refresh()
    check(instance.site_action.visible and instance.site_action.text == "Excavate", "fresh turn offers excavation")
    instance.site_action.pressed.emit()
    check(instance.excavation_panel.visible, "the contextual action opens excavation")
    instance._close_excavation()
    army.tile = Vector2i(6, 17)
    game.locations[army.tile].guarded = false
    game.locations[army.tile].guardians.clear()
    instance._refresh()
    instance._offer_site_reward()
    check(instance.recruitment_panel.visible, "Dragon Lair offers recruitment")
    instance._close_recruitment()
    check(instance.site_action.visible and instance.site_action.text == "Recruit Dragons", "dragons remain available")
    instance.site_action.pressed.emit()
    check(instance.recruitment_panel.visible, "Dragon Lair reopens without moving")
    instance.queue_free()
    await process_frame

func _test_xs_names() -> void:
    var game := GameState.new(1, 42)
    var copy := GameState.new()
    check(ArtAssets.hero_portrait(game.selected_army(2).heroes[0], "Human") == ArtAssets.texture("hero_portrait_ranger_human"),
        "Isolde has her own founder portrait")
    check(game.selected_army(1).heroes[0].name == "Aldric" and game.selected_army(2).heroes[0].name == "Isolde"
        and copy.restore_snapshot(game.snapshot()) and copy.factions == game.factions,
        "XS founder and rival names persist alongside seeded recruits")
    game.selected_army(1).heroes[0].name = "Warlord 1"
    game.selected_army(2).heroes[0].name = "Mira"
    check(copy.restore_snapshot(game.snapshot()) and copy.selected_army(1).heroes[0].name == "Aldric"
        and copy.selected_army(2).heroes[0].name == "Mira", "legacy placeholders migrate without renaming named heroes")

func _test_xs_crown_battle() -> void:
    var instance = _new_main_scene()
    var target := Vector2i(5, 4)
    var game := _field_battle_fixture(42, target)
    instance.state = game
    var enemy := game.selected_army(2)
    var army := game.selected_army(1)
    game.buried_relic_recovered = true
    game._recover_artifact(2, enemy.heroes[0], GameState.Artifacts.HELM, enemy.heroes, target)
    for tile: Vector2i in Scenario.GUARDED_RELICS:
        game._recover_artifact(1, army.heroes[0], Scenario.GUARDED_RELICS[tile], army.heroes, tile)
        game.locations.erase(tile)
    _mount_campaign_fixture(instance)
    await process_frame
    check(instance.victory_progress_label.text.contains("2/3"), "rival-held Helm leaves progress at two")
    Tap.press(instance, army.tile)
    Tap.press(instance, target)
    instance.attack_confirmation.confirm_button.pressed.emit()
    await process_frame
    var report = instance.battle_report
    report._set_speed(3)
    var recovered = report.recovery_rows.get_child(-1)
    check(report.columns[0].text.contains("Helm of Sovereignty · +300 XP"), "per-hero relic XP renders as a shared total")
    check(report.visible and not instance.reward_panel.visible and recovered is Button and recovered.icon != null
        and recovered.text.contains("Helm of Sovereignty") and instance.victory_progress_label.text.contains("3/3"),
        "the final Crown relic is illustrated before the ending")
    report.done.pressed.emit()
    check(instance.reward_panel.visible and instance.reward_choices.get_child(0).text == "Victory of the Crown",
        "closing the recovery report reveals Crown victory")
    instance.queue_free()
    await process_frame
