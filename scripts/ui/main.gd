extends Control

const RosterNames = preload("res://scripts/ui/settlement_summary.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")

const Tutorial = preload("res://scripts/ui/tutorial.gd")
const GuidedTutorial = preload("res://scripts/core/guided_tutorial.gd")
const GuidedTutorialBar = preload("res://scripts/ui/guided_tutorial_bar.gd")
const GuidedCoach = preload("res://scripts/ui/guided_coach.gd")
const GuidedLesson = preload("res://scripts/ui/guided_lesson.gd")
const GUIDED_SYNC_FRAMES := 6  # how often the lesson looks at what the player did
const GameState = preload("res://scripts/core/game_state.gd")
const ComputerOpponent = preload("res://scripts/core/computer_opponent.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const Outcome = GameState.Battle.Outcome
const TerrainBoard = preload("res://scripts/ui/terrain_board.gd")
const TroopPanel = preload("res://scripts/ui/troop_panel.gd")
const BlockingWindow = preload("res://scripts/ui/blocking_window.gd")
const TouchScroll = preload("res://scripts/ui/touch_scroll.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const ArmySplitPanel = preload("res://scripts/ui/army_split_panel.gd")
const BattleReport = preload("res://scripts/ui/battle_report.gd")
const CaptureCard = preload("res://scripts/ui/capture_card.gd")
const Sounds = preload("res://scripts/ui/sounds.gd")
const Music = preload("res://scripts/ui/music.gd")
const GainNotice = preload("res://scripts/ui/gain_notice.gd")
const NewDayReport = preload("res://scripts/ui/new_day_report.gd")
const DailyTips = preload("res://scripts/ui/daily_tips.gd")
const DailyRumors = preload("res://scripts/ui/daily_rumors.gd")
const AttackConfirmation = preload("res://scripts/ui/attack_confirmation.gd")
const NeutralOfferConfirmation = preload("res://scripts/ui/neutral_offer_confirmation.gd")
const RecruitmentPanel = preload("res://scripts/ui/recruitment_panel.gd")
const WorldArmory = preload("res://scripts/ui/world_armory.gd")
const KingdomOverview = preload("res://scripts/ui/kingdom_overview.gd")
const ReportHistory = preload("res://scripts/ui/report_history.gd")
const WatchtowerPanel = preload("res://scripts/ui/watchtower_panel.gd")
const SettlementManagement = preload("res://scripts/ui/settlement_management.gd")
const CampaignSetup = preload("res://scripts/ui/campaign_setup.gd")
const CampaignIntroduction = preload("res://scripts/ui/campaign_introduction.gd")
const VictoryScene = preload("res://scripts/ui/victory_scene.gd")
const StartMenu = preload("res://scripts/ui/start_menu.gd")
const ConfirmDialog = preload("res://scripts/ui/confirm_dialog.gd")
const MenuBackdrop = preload("res://scripts/ui/menu_backdrop.gd")
const CampaignChoices = preload("res://scripts/ui/campaign_choices.gd")
const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")
const RavenDialog = preload("res://scripts/ui/raven_dialog.gd")
const Motion = preload("res://scripts/ui/motion.gd")
const ATTACK_ICON = preload("res://assets/ui/attack-icon.svg")
const HUD_GOLD_ICON = preload("res://assets/ui/hud-gold.svg")
const HUD_DAY_ICON = preload("res://assets/ui/hud-day.svg")
const MapDock = preload("res://scripts/ui/map_dock.gd")
const HUD_CROWN_ICON = preload("res://assets/ui/hud-crown.png")
const DIRECTIONS := [
    Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
    Vector2i(-1, 0), Vector2i.ZERO, Vector2i(1, 0),
    Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]
const DIRECTION_LABELS := ["NW", "N", "NE", "W", "Done", "E", "SW", "S", "SE"]
const DIRECTION_NAMES := ["Northwest", "North", "Northeast", "West", "Done", "East", "Southwest", "South", "Southeast"]
const CAROUSEL_TOUCH_DEADZONE := 8.0
const HallOfFame = preload("res://scripts/core/hall_of_fame.gd")
const CampaignScore = preload("res://scripts/core/campaign_score.gd")
const ScoreText = preload("res://scripts/ui/score_text.gd")
const CampaignSlots = preload("res://scripts/core/campaign_slots.gd")
const CampaignSave = preload("res://scripts/core/campaign_save.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const MovementRing = preload("res://scripts/ui/movement_ring.gd")
const HudIcons = preload("res://scripts/ui/hud_icons.gd")
const MovementRingOverlay = preload("res://scripts/ui/movement_ring_overlay.gd")
const CityAlert = preload("res://scripts/ui/city_alert.gd")
const UnitStats = preload("res://scripts/core/unit_stats.gd")
const Construction = preload("res://scripts/core/construction.gd")
const Economy = preload("res://scripts/core/economy.gd")

const CROWN_NARRATIVE := (
    "Across the land, ancient monuments awaken. "
    + "Forgotten guardians rise, and the power of the First Kingdom returns.\n\n"
    + "The Last Crown has awakened beneath your banner.\n\n"
    + "The Age of Warlords is over."
)
# 55 logical pixels stay at least 44 pixels tall in the 390-pixel landscape web canvas.
const PRESENTATION_ACTION_MIN_HEIGHT := 55.0
const RIBBON_GAP := 6.0
const TROOP_SLOT_GAP_CSS := 3.0
const DIAL_BUTTON_CSS_PX := 50.0
const TROOP_SLOTS := 6
# HUD sizes are authored in CSS px (what a finger sees) and converted with ui_unit, the logical px per CSS px.
const RIBBON_PORTRAIT_CSS := 58.0
const RIBBON_WIDTH_CSS := 420.0
const LOW_SCREEN_CSS := 480.0
const DETAILS_WIDTH_CSS := 64.0
const CARD_CSS := 48.0
const CARD_GAP_CSS := 4.0
const MAX_HERO_CARDS := 5
const MAX_CITY_CARDS := 4
const VICTORY_PRESENTATION := {
    GameState.CampaignOutcome.STEEL: {
        "heading": "Victory of Steel",
        "narrative": (
            "Every rival kingdom has fallen. "
            + "Through courage, strategy and military strength, you have united the land.\n\n"
            + "You have earned the throne."
        ),
    },
    GameState.CampaignOutcome.CROWN: {
        "heading": "Victory of the Crown",
        "narrative": CROWN_NARRATIVE,
    },
    GameState.CampaignOutcome.STEEL_AND_CROWN: {
        "heading": "Victory of the Crown and Steel",
        "narrative": CROWN_NARRATIVE,
    },
    GameState.CampaignOutcome.DRAW: {
        "heading": "Campaign Draw",
        "narrative": "The last rival kingdoms fell together.",
    },
}

var state = GameState.new()
var tutorial: Tutorial
var tutorial_bar: HBoxContainer
var guided: GuidedTutorial
var guided_bar: GuidedTutorialBar
var guided_coach: GuidedCoach
var guided_done := ""  # what the last step achieved
var guided_went_back := false  # a step could not be finished: the card keeps offering to start again
var guided_resumed := false  # only then the card offers to start again
var guided_reveal_until := 0  # a new screen may scroll while it opens; after that the player scrolls
var guided_reveal_frame := 0  # and at least until this frame: a slow device draws only a few in that time
var guided_reveal_far := false  # also a target that is off the screen, not only one behind a list
var guided_stood := TerrainBoard.NO_FOCUS  # where the lesson's hero was when the lesson last looked
var guided_next := {}  # GuidedLesson.next: what to tap and why
var guided_presses := []  # what Next tapped in this step
var pre_lesson_state: GameState
var tutorial_hint: Label
var campaign_path := CampaignSave.PATH
var hall_path := HallOfFame.PATH
var player_label: Label
var day_label: Label
var gold_label: Label
## Whose treasury the top bar last showed, and how much: [state, player, gold].
var _shown_treasury: Array = []
## The campaign whose ending has already faded in; saving or reading histories builds the page again.
var _ending_seen := 0
var _ending_scroll: ScrollContainer  # the totals of the ending built last
var victory_progress_label: Button
var loot_here: Button
var place_box: GridContainer  # what can be done where the hero stands, beside the movement dial (#682)
var place_buttons := {}  # action of the place -> its button, in the order shown
var site_action: Button:  # the first one shown
    get:
        for button: Button in place_buttons.values():
            if button.visible:
                return button
        return place_buttons.values().front()
var board: TerrainBoard
var status_bar: HFlowContainer
var top_bar: PanelContainer
var top_spacer: Control
var carousel_scroll: ScrollContainer
var carousel_items: HBoxContainer
var hero_scroll: ScrollContainer
var hero_items: VBoxContainer
var city_scroll: ScrollContainer
var city_items: VBoxContainer
var control_cluster: HBoxContainer
var adventure_column: VBoxContainer
var carousel_touch_scroll: ScrollContainer
var carousel_touch_index := -1
var carousel_touch_start := Vector2.ZERO
var carousel_touch_scroll_start := 0.0
var carousel_touch_dragging := false
var suppress_carousel_emulated_release := false
var carousel_touch_button: BaseButton
var troop_strip: HBoxContainer
var troop_strip_scroll: ScrollContainer
var troop_strip_items: HBoxContainer
var carousel_selected_hero_id := 0
var troop_page := 0  # page of the ribbon's troop slots; only an old save can need a second one
var actions_button: Button
var close_actions_button: Button
var end_turn_button: Button
var full_map_button: Button
var movement_label: Label
var movement_meter: ProgressBar
var map_view_button: Button
var focus_selected_army := true
var seat_views := {}
var camera_army_id := 0  # the selected army and its square when the map was last shown
var camera_army_tile := TerrainBoard.NO_FOCUS
var map_focus_tile := TerrainBoard.NO_FOCUS
var inspecting_settlement := false
var move_hint: Label
var board_and_controls: BoxContainer
var map_shell: Control
var world_window: BlockingWindow  # the large world map of City Management
var world_map: SettlementManagement.WorldMap
var command_frame: BlockingWindow  # the menu: it blocks the game until it is closed
var command_scroll: ScrollContainer
var command_box: VBoxContainer
var dial: GridContainer
var dial_toggle: Button
var whole_map_button: Button
var dial_dock: MapDock
var ui_unit := 1.64
## Developer snapshots only (tools/hud_snapshot.gd): treat the window as this many CSS px, like a retina browser.
var css_window_override := Vector2.ZERO
## Tests only: the device's own edges in logical px (left, top, right, bottom), as the iOS app reports them.
var safe_insets_override := Vector4.ZERO
var _fitted_insets := Vector4.ZERO
var background: ColorRect
var card_px := 79.0
var card_gap := 7.0
var hero_column: PanelContainer
var city_column: PanelContainer
var hero_chip: Button
var city_chip: Button
## Session only: the route a carousel was reopened over, so tapping its chip keeps it open until the route changes.
var ribbon_reopened := {}
## Makes both lists small, so that the map beneath them can be used (#790). The choice is a preference of this device.
var minimize_button: Button
var lists_minimized := false
var unit_popup: PanelContainer
var unit_popup_art: TextureRect
var unit_popup_text: Label
var unit_popup_close: Button
var unit_popup_troop := ""
# The movement dial is optional: tap movement is primary, so it starts hidden each session.
var dial_user_hidden := true
var direction_buttons: Dictionary
var semantic_controls: Array[Button] = []
var semantic_callback: JavaScriptObject
var semantic_focus_callback: JavaScriptObject
var semantic_escape_callback
var semantic_refresh_callback
var semantic_advanced_callback
var semantic_sync_pending := false
var save_row: HBoxContainer
var save_warning: Label  # the last autosave did not work
var main_menu_button: Button
var seed_label: Label
var encounter_actions: HBoxContainer
var follow_button: Button
var continue_attack_button: Button
var cancel_attack_order_button: Button
var attack_order_label: Label
var neutral_order_label: Label
var continue_neutral_button: Button
var cancel_neutral_button: Button
var attack_button: Button
var join_button: Button
var excavate_button: Button
var excavator: OptionButton
var excavation_panel: CenterContainer
var fit_excavation := Callable()  # sizes the dig question for the screen it opens on
var chest_button: Button
var visit_button: Button
var neutral_recruit_button: Button
var recruiting_at_neutral := false
const LOCAL_BUILD := "local build"
var menu_backdrop: MenuBackdrop
var reward_panel: CenterContainer
var reward_choices: VBoxContainer
## The card around the choices; the campaign menu and the ending fill the screen without it.
var reward_frame: PanelContainer
## A picture of what the choice is about, above the heading.
var reward_picture: TextureRect
var campaign_setup: CampaignSetup
var campaign_setup_scenario := GameState.STANDARD
var campaign_introduction: CampaignIntroduction
var victory_scene: VictoryScene
var start_menu: StartMenu
var confirm_dialog: ConfirmDialog
var write_revision := 0  # browser confirmations can arrive after a new campaign starts
var autosave_warning := ""
const SAVED_MESSAGE := "Campaign saved on this device."
var save_worked := false  # the last save the player asked for; unsaved progress alone does not tell (#893)
var saved_progress := 0  # that campaign as last saved, resumed or started
var unconfirmed_slots := {}  # path to pending or failed browser write revision
var opening_rival_turn := false  # the computer has the first turn and the player has not acted yet
## Shows the story before each new regular campaign. Tests unrelated to the introduction turn it off.
var show_campaign_introduction := true
var handoff: CenterContainer
var handoff_label: Label
var ready_button: Button
var handoff_save: Button
var handoff_feedback: Label
var saving_campaign := false
var preview_destination := Vector2i(-1, -1)
var troop_button: Button
var troop_panel: TroopPanel
var split_panel: ArmySplitPanel
var exchange_panel: ExchangePanel
var exchange_opener: Control  # the city screen to return to; null for the map
var battle_report: BattleReport
## A city just taken by the acting player, shown once the battle report is closed; {} when there is none.
var pending_capture: Dictionary = {}
var new_day_report: NewDayReport
var presented_daily_turn_scope := Vector2i(-1, -1)
var opening_day := false  # a campaign has just begun and its first player has not started day 1 yet
var pending_end_turn_scope := Vector2i(-1, -1)
var pending_end_turn_state
var attack_confirmation: AttackConfirmation
var neutral_confirmation: NeutralOfferConfirmation
var neutral_preview: Dictionary
# Tile whose battle is previewed on the map (crossed swords); the next tap on it opens the attack confirmation.
var combat_preview_tile := Vector2i(-1, -1)
## What the first tap on a target showed. Only an unchanged picture lets the second tap attack.
var combat_tap: Array = []
const BattleForecast = preload("res://scripts/ui/battle_forecast.gd")
## From best to worst for the player; an unknown enemy counts as the worst.
const FORECAST_ORDER := ["decisive_victory", "likely_victory", "close_battle", "likely_defeat", "crushing_defeat", "unknown"]
const FAVORABLE_FORECASTS := ["decisive_victory", "likely_victory", "close_battle"]
var neutral_quote: Dictionary
var confirmed_attack_forecast: Dictionary
var confirmed_attack_army: Dictionary
var targeted_attack_order: Dictionary
var attacking_army_id := 0
var pending_interceptions: Array = []
var pending_recruitment_tile := TerrainBoard.NO_FOCUS
var recruitment_panel: RecruitmentPanel
var kingdom_overview: KingdomOverview
var report_history: ReportHistory
var watchtower_panel: WatchtowerPanel
var watchtower_shell: PanelContainer
var watchtower_visits := {}  # [player, army] -> the tower where that army was already offered the transfer screen
var report_history_button: Button
var settlement_management: SettlementManagement
var screen_margin: MarginContainer
var kingdom_button: Button
var world_button: Button
var places_row: HBoxContainer
var orders_label: Label
var queue_navigation: HBoxContainer
var next_hero_button: Button
var next_city_button: Button
var queue_completion: HBoxContainer
var queue_done_button: Button
var queue_wait_button: Button
var _city_opened := TerrainBoard.NO_FOCUS
var kingdom_detail := false
## The city was opened from the hero screen, and leads back to it.
var city_from_hero := false
var merge_here_button: Button
var meet_here_button: Button
const PLACE_ACTIONS: Array[String] = ["enter", "watchtower", "recruit_city", "recruit_site", "chest", "excavate", "forge", "burial", "raise"]
var encounter_ids: Array[Vector2i] = []
var encounter_step := TerrainBoard.NO_FOCUS
var encounter_on_the_way := false  # the zone was only a stop before another battle question
var attack_tile := Vector2i(-1, -1)

func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton and suppress_carousel_emulated_release:
        var mouse_button := event as InputEventMouseButton
        if mouse_button.device == InputEvent.DEVICE_ID_EMULATION and not mouse_button.pressed:
            suppress_carousel_emulated_release = false
            get_viewport().set_input_as_handled()
            return
    var scrolls := _gesture_scrolls()
    if scrolls.is_empty():
        _drop_carousel_touch()
        return
    if event is InputEventScreenTouch:
        var touch := event as InputEventScreenTouch
        if touch.pressed:
            carousel_touch_index = -1
            carousel_touch_dragging = false
            carousel_touch_button = null
            carousel_touch_scroll = null
            for scroll: ScrollContainer in scrolls:
                var local_position := _scroll_local_point(scroll, touch.position)
                # ScrollContainer's range can still be stale on the first input
                # frame after roster reflow. Capture the gesture by viewport bounds;
                # scrolling itself remains clamped by ScrollContainer as usual.
                if not Rect2(Vector2.ZERO, scroll.size).has_point(local_position):
                    continue
                carousel_touch_scroll = scroll
                carousel_touch_index = touch.index
                carousel_touch_start = local_position
                carousel_touch_scroll_start = float(scroll.scroll_vertical if _scroll_is_vertical(scroll)
                    else scroll.scroll_horizontal)
                for candidate: Node in scroll.find_children("*", "BaseButton", true, false):
                    var button := candidate as BaseButton
                    var button_position := button.get_global_transform_with_canvas().affine_inverse() * touch.position
                    if button.is_visible_in_tree() and not button.disabled and Rect2(Vector2.ZERO, button.size).has_point(button_position):
                        carousel_touch_button = button
                        break
                break
        elif touch.index == carousel_touch_index:
            if carousel_touch_dragging:
                suppress_carousel_emulated_release = true
                get_viewport().set_input_as_handled()
            if is_instance_valid(carousel_touch_button):
                carousel_touch_button.disabled = false
            carousel_touch_index = -1
            carousel_touch_dragging = false
            carousel_touch_button = null
    elif event is InputEventScreenDrag:
        var drag := event as InputEventScreenDrag
        if drag.index != carousel_touch_index or carousel_touch_scroll == null:
            return
        var vertical := _scroll_is_vertical(carousel_touch_scroll)
        var delta := _scroll_local_point(carousel_touch_scroll, drag.position) - carousel_touch_start
        var along := delta.y if vertical else delta.x
        var across := delta.x if vertical else delta.y
        if not carousel_touch_dragging:
            var in_menu := carousel_touch_scroll == command_scroll  # there a drag in any direction presses nothing
            if not in_menu and absf(across) > CAROUSEL_TOUCH_DEADZONE and absf(across) > absf(along):
                carousel_touch_index = -1
                return
            if (delta.length() if in_menu else absf(along)) < CAROUSEL_TOUCH_DEADZONE:
                return
            carousel_touch_dragging = true
            # Godot emits a compatibility mouse release after touch input. Once
            # this gesture is a drag, do not let that release activate a card.
            suppress_carousel_emulated_release = true
            if is_instance_valid(carousel_touch_button):
                # Cancel the compatibility mouse press captured by the card.
                carousel_touch_button.disabled = true
        get_viewport().set_input_as_handled()
        if vertical:
            carousel_touch_scroll.scroll_vertical = roundi(carousel_touch_scroll_start - along)
        else:
            carousel_touch_scroll.scroll_horizontal = roundi(carousel_touch_scroll_start - along)

func _drop_carousel_touch() -> void:
    carousel_touch_index = -1
    carousel_touch_dragging = false
    if is_instance_valid(carousel_touch_button):
        carousel_touch_button.disabled = false
    carousel_touch_button = null
    carousel_touch_scroll = null
    suppress_carousel_emulated_release = false

func _gesture_scrolls() -> Array[ScrollContainer]:
    var scrolls: Array[ScrollContainer] = []
    if BlockingWindow.front() != null:
        if BlockingWindow.front() == command_frame:
            scrolls.append(command_scroll)
        return scrolls
    for scroll: ScrollContainer in [carousel_scroll, hero_scroll, city_scroll]:
        if scroll != null and scroll.is_visible_in_tree():
            scrolls.append(scroll)
    return scrolls

func _scroll_is_vertical(scroll: ScrollContainer) -> bool:
    return scroll in [hero_scroll, city_scroll, command_scroll]

func _scroll_local_point(scroll: ScrollContainer, viewport_position: Vector2) -> Vector2:
    # InputEvent positions are in viewport space; ribbon geometry and scroll
    # offsets are in Control space. The canvas transform differs substantially
    # on compact portrait profiles, so compare and apply touch deltas in the
    # ribbon's local coordinates.
    return scroll.get_global_transform_with_canvas().affine_inverse() * viewport_position

func _own_kingdom() -> String:
    return state.faction_color_name(state.player) if state != null else ""

## The kingdom whose troops the player sees on `tile`, or "" when they are neutral or out of sight.
func _kingdom_seen_at(tile: Vector2i) -> String:
    if state.tile_visibility(state.player, tile) != GameState.Visibility.VISIBLE:
        return ""
    for faction_id: int in state.factions:
        if faction_id != state.player and state.army_id_at(faction_id, tile) != 0:
            return state.faction_color_name(faction_id)
    var settlement: Dictionary = state.settlement_at(tile)
    if not settlement.is_empty():
        return state.faction_color_name(state.scouted_settlement_owner(state.player, settlement))
    return state.faction_color_name(state.known_towers(state.player).get(tile, {}).get("owner", 0))

func _open_battle_report(result: Dictionary, defender_name: String) -> void:
    battle_report.kingdoms = [_own_kingdom(), state.faction_color_name(result.get("defender_faction", 0))]
    battle_report.open(result, state.faction_label(state.player), defender_name)

func _ready() -> void:
    ArtAssets.own_kingdom = _own_kingdom
    TouchScroll.watch(get_tree())  # first, so that it sees every control made after it
    add_child(Sounds.new())  # first, so that it sees every button made after it
    add_child(Music.new())
    theme = RealmUi.theme()
    background = ColorRect.new()
    background.color = RealmUi.PAGE
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(background)
    menu_backdrop = MenuBackdrop.new()
    menu_backdrop.name = "MainMenuBackdrop"
    add_child(menu_backdrop)
    menu_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_backdrop.hide()
    var margin := MarginContainer.new()
    screen_margin = margin
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side in ["left", "top", "right", "bottom"]:
        margin.add_theme_constant_override("margin_" + side, 8)  # near full-bleed like the mockup (about 5 CSS px)
    add_child(margin)
    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 12)
    margin.add_child(layout)
    tutorial_bar = HBoxContainer.new()
    tutorial_bar.hide()
    layout.add_child(tutorial_bar)
    tutorial_hint = Label.new()
    tutorial_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tutorial_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    tutorial_bar.add_child(tutorial_hint)
    var tutorial_options := Button.new()
    tutorial_options.text = tr("Tutorial Options")
    tutorial_options.custom_minimum_size.y = 44
    tutorial_options.pressed.connect(_open_tutorial_options)
    RealmUi.style_button(tutorial_options, false, 16)
    tutorial_bar.add_child(tutorial_options)
    guided_bar = GuidedTutorialBar.new()
    guided_bar.hide()
    guided_bar.continue_pressed.connect(_guided_continue)
    guided_bar.restart_pressed.connect(_restart_guided_tutorial)
    guided_bar.exit_pressed.connect(_leave_tutorial)
    layout.add_child(guided_bar)
    guided_coach = GuidedCoach.new()
    add_child(guided_coach)
    status_bar = HFlowContainer.new()
    status_bar.name = "AdventureStatusBar"
    status_bar.add_theme_constant_override("separation", 8)
    status_bar.add_theme_constant_override("h_separation", 5)
    status_bar.add_theme_constant_override("v_separation", 4)
    # The compact toolbar (01-map.png): menu, gold, day and End Turn on one night-blue plate.
    top_bar = PanelContainer.new()
    top_bar.name = "AdventureTopBar"
    var top_bar_style := RealmUi.box(RealmUi.PAGE.lightened(0.03), RealmUi.EDGE, 1, 4.0)
    top_bar_style.content_margin_left = 6.0
    top_bar_style.content_margin_right = 6.0
    top_bar.add_theme_stylebox_override("panel", top_bar_style)
    layout.add_child(top_bar)
    top_bar.add_child(status_bar)
    player_label = Label.new()
    player_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    player_label.add_theme_font_size_override("font_size", _font(12))
    player_label.clip_text = true  # hot-seat only: the label shrinks so End Turn never wraps to a second toolbar row
    player_label.custom_minimum_size.x = 8.0
    status_bar.add_child(player_label)
    gold_label = Label.new()
    status_bar.add_child(_toolbar_divider("GoldDivider"))
    status_bar.add_child(_hud_icon(HUD_GOLD_ICON, "GoldIcon"))
    gold_label.add_theme_color_override("font_color", RealmUi.GOLD)
    gold_label.add_theme_font_size_override("font_size", _font(17))
    status_bar.add_child(gold_label)
    day_label = Label.new()
    day_label.add_theme_font_size_override("font_size", _font(17))
    status_bar.add_child(_toolbar_divider("DayDivider"))
    status_bar.add_child(_hud_icon(HUD_DAY_ICON, "DayIcon"))
    status_bar.add_child(day_label)
    actions_button = Button.new()
    actions_button.name = "AdventureActions"
    # Hamburger menu in the upper-left corner (TAD 31.1).
    actions_button.icon = _hamburger_icon()
    actions_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    actions_button.accessibility_name = tr("Menu")
    actions_button.tooltip_text = tr("Menu")
    actions_button.custom_minimum_size = Vector2(52, 44)
    actions_button.pressed.connect(_toggle_command_drawer)
    status_bar.add_child(actions_button)
    status_bar.move_child(actions_button, 0)
    end_turn_button = Button.new()
    end_turn_button.name = "EndTurn"
    end_turn_button.text = tr("End Turn")
    end_turn_button.custom_minimum_size = Vector2(86, 44)
    end_turn_button.pressed.connect(_end_turn)
    top_spacer = Control.new()
    top_spacer.name = "TopBarSpacer"
    top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    status_bar.add_child(top_spacer)
    status_bar.move_child(player_label, status_bar.get_child_count() - 1)
    status_bar.add_child(_toolbar_divider("EndTurnDivider"))
    status_bar.add_child(end_turn_button)
    RealmUi.style_button(actions_button)
    RealmUi.style_button(end_turn_button, true)
    end_turn_button.add_theme_font_size_override("font_size", _font(17))
    board_and_controls = BoxContainer.new()
    board_and_controls.name = "AdventureMapShell"
    board_and_controls.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board_and_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    layout.add_child(board_and_controls)
    adventure_column = VBoxContainer.new()
    adventure_column.name = "AdventureColumn"
    # A size that changes while the column is being laid out would otherwise be missed for some frames (#744).
    adventure_column.resized.connect(adventure_column.queue_sort, CONNECT_DEFERRED)
    adventure_column.add_theme_constant_override("separation", 4)
    adventure_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    adventure_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board_and_controls.add_child(adventure_column)
    map_shell = Control.new()
    map_shell.name = "AdventureMapOverlay"
    map_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
    adventure_column.add_child(map_shell)
    map_shell.resized.connect(_resize_board)
    var map_window := MarginContainer.new()
    map_window.name = "AdventureMapViewport"
    map_window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_window.clip_contents = true
    map_window.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_window.size_flags_vertical = Control.SIZE_EXPAND_FILL
    map_shell.add_child(map_window)
    board = TerrainBoard.new()
    board.state = state
    board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    board.size_flags_vertical = Control.SIZE_EXPAND_FILL
    board.tile_pressed.connect(_on_tile_pressed)
    board.hold_opens = _hold_square
    board.resized.connect(_defer_web_semantics_sync)  # the mirror publishes the board rectangle
    map_window.add_child(board)
    full_map_button = Button.new()
    full_map_button.text = "Full Map"
    full_map_button.position = Vector2(8, 8)
    full_map_button.custom_minimum_size = Vector2(88, 44)
    UiStyle.keep_touch_height(full_map_button)
    RealmUi.style_button(full_map_button, false, 16)
    full_map_button.pressed.connect(_show_full_map)
    board.add_child(full_map_button)
    _build_world_window()
    command_frame = BlockingWindow.new()
    command_frame.name = "AdventureActionDrawer"
    command_frame.frame = PanelContainer.new()
    var menu_plate := RealmUi.box(RealmUi.PAGE, RealmUi.EDGE, 2, 14.0)
    menu_plate.content_margin_left = 18.0
    menu_plate.content_margin_right = 18.0
    command_frame.frame.add_theme_stylebox_override("panel", menu_plate)
    command_frame.add_child(command_frame.frame)
    add_child(command_frame)
    var close_actions_button := Button.new()
    close_actions_button.name = "CloseActions"
    close_actions_button.text = tr("Resume")
    close_actions_button.custom_minimum_size.y = 44
    close_actions_button.pressed.connect(_toggle_command_drawer)
    command_frame.first_focus = close_actions_button
    command_frame.spared = [guided_bar]
    var box := VBoxContainer.new()
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_theme_constant_override("separation", 8)
    command_frame.frame.add_child(box)
    # The title and Resume stay; everything under them scrolls.
    var menu_header := HBoxContainer.new()
    box.add_child(menu_header)
    var menu_title := Label.new()
    menu_title.text = tr("Menu")
    menu_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    RealmUi.style_title(menu_title, _font(22))
    menu_header.add_child(menu_title)
    menu_header.add_child(close_actions_button)
    command_scroll = ScrollContainer.new()
    command_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    command_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    box.add_child(command_scroll)
    command_box = VBoxContainer.new()
    command_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    command_box.add_theme_constant_override("separation", 5)
    command_scroll.add_child(command_box)
    command_box.minimum_size_changed.connect(_fit_menu)
    box = command_box
    # What every player looks for in a menu comes first and is always in the same place; the orders follow.
    save_row = _menu_row(box)
    _menu_command(save_row, "SaveCampaign", tr("Save Campaign"), _save_from_menu)
    _menu_command(save_row, "LoadCampaign", tr("Load Campaign"), _open_slots.bind(false))
    save_warning = Label.new()
    save_warning.name = "SaveWarning"
    save_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    save_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    save_warning.add_theme_color_override("font_color", RealmUi.GOLD)
    box.add_child(save_warning)
    var help_row := _menu_row(box)
    _menu_command(help_row, "Settings", tr("Settings"), _open_settings)
    _menu_command(help_row, "GameGuide", tr("Game Guide"), _open_game_guide)
    var campaign_status := HFlowContainer.new()
    campaign_status.alignment = FlowContainer.ALIGNMENT_CENTER
    campaign_status.add_theme_constant_override("h_separation", 8)
    campaign_status.add_theme_constant_override("v_separation", 4)
    box.add_child(campaign_status)
    victory_progress_label = Button.new()
    victory_progress_label.flat = true
    victory_progress_label.pressed.connect(_show_crown_progress)
    campaign_status.add_child(_hud_icon(HUD_CROWN_ICON, "CrownIcon"))
    victory_progress_label.add_theme_font_size_override("font_size", 15)
    campaign_status.add_child(victory_progress_label)
    move_hint = Label.new()
    move_hint.name = "AdventureMessage"
    move_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    move_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    move_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    move_hint.offset_left = 8
    move_hint.offset_right = -8
    move_hint.offset_top = 8
    move_hint.offset_bottom = 56
    move_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
    # Outcome messages (relic equipped, income, movement results) reach VoiceOver and browser tests as a live region.
    move_hint.accessibility_live = AccessibilityServer.LIVE_POLITE
    map_shell.add_child(move_hint)
    carousel_scroll = ScrollContainer.new()
    carousel_scroll.name = "AdventureCarouselViewport"
    carousel_scroll.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    carousel_scroll.offset_left = 8
    carousel_scroll.offset_right = -8
    carousel_scroll.offset_top = 92
    carousel_scroll.offset_bottom = 176
    carousel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    carousel_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    carousel_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
    map_shell.add_child(carousel_scroll)
    carousel_scroll.hide()
    carousel_scroll.get_h_scroll_bar().value_changed.connect(_queue_web_semantics_sync)
    carousel_items = HBoxContainer.new()
    carousel_items.add_theme_constant_override("separation", 8)
    carousel_scroll.add_child(carousel_items)
    troop_strip_scroll = ScrollContainer.new()
    troop_strip_scroll.name = "ContextualTroopStripViewport"
    troop_strip_scroll.custom_minimum_size.y = 60
    # No scrollbar: it would change the ribbon's height and shift the map. Touch drag still scrolls.
    troop_strip_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    troop_strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    troop_strip_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
    troop_strip_scroll.add_theme_stylebox_override("panel", _ribbon_style())
    adventure_column.add_child(troop_strip_scroll)
    adventure_column.move_child(troop_strip_scroll, 0)
    troop_strip = HBoxContainer.new()
    troop_strip.name = "ContextualTroopStrip"
    troop_strip.add_theme_constant_override("separation", 6)
    troop_strip_scroll.add_child(troop_strip)
    troop_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    troop_strip_items = HBoxContainer.new()
    troop_strip_items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    troop_strip_items.add_theme_constant_override("separation", 8)
    troop_strip.add_child(troop_strip_items)
    # Places to go come first, then the orders for the selected hero or city, then the way out (#801).
    places_row = _menu_row(box)
    var orders := HBoxContainer.new()
    box.add_child(orders)
    orders_label = Label.new()
    orders_label.text = tr("Orders")
    orders_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    orders_label.add_theme_color_override("font_color", RealmUi.GOLD)
    orders.add_child(orders_label)
    var movement_status := HBoxContainer.new()
    movement_status.alignment = BoxContainer.ALIGNMENT_CENTER
    movement_status.add_theme_constant_override("separation", 12)
    orders.add_child(movement_status)
    movement_label = Label.new()
    movement_label.add_theme_color_override("font_color", RealmUi.TEXT)
    movement_status.add_child(movement_label)
    map_view_button = Button.new()
    map_view_button.custom_minimum_size.y = 30
    map_view_button.pressed.connect(_toggle_map_view)
    movement_status.add_child(map_view_button)
    movement_meter = ProgressBar.new()
    RealmUi.style_meter(movement_meter)
    box.add_child(movement_meter)
    dial = GridContainer.new()
    dial.columns = 3
    box.add_child(dial)
    for index in DIRECTIONS.size():
        var direction: Vector2i = DIRECTIONS[index]
        var direction_button := Button.new()
        direction_button.text = DIRECTION_LABELS[index]
        direction_button.accessibility_name = "Move %s" % DIRECTION_NAMES[index].replace("Northwest", "North West").replace("Northeast", "North East").replace("Southwest", "South West").replace("Southeast", "South East")
        RealmUi.style_button(direction_button, false, 18 if direction != Vector2i.ZERO else 16)
        direction_button.add_theme_stylebox_override("disabled", RealmUi.box(RealmUi.PLATE_DOWN, Color(RealmUi.EDGE, 0.5)))  # the map does not show through
        if direction != Vector2i.ZERO:
            # High contrast between legal and illegal steps: a legal direction has a gold edge and gold words, an illegal
            # one is dim, so the shape of the available moves reads at a glance. Filled gold stays with End Turn.
            direction_button.add_theme_stylebox_override("normal", RealmUi.box(RealmUi.PLATE.lightened(0.08), RealmUi.GOLD))
        direction_button.custom_minimum_size = Vector2(48, 48)
        direction_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        direction_button.pressed.connect(_step_direction.bind(direction))
        direction_button.set_meta("own_sound", true)  # a step is heard as a step, not as a click too
        dial.add_child(direction_button)
        direction_buttons[direction] = direction_button
    command_box.remove_child(dial)
    control_cluster = HBoxContainer.new()
    control_cluster.name = "AdventureControlCluster"
    control_cluster.z_index = 12
    control_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
    control_cluster.add_theme_constant_override("separation", int(RIBBON_GAP))
    control_cluster.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
    control_cluster.grow_vertical = Control.GROW_DIRECTION_BEGIN
    map_shell.add_child(control_cluster)
    var hero_parts := _make_carousel("Heroes", "HeroRibbon")
    hero_column = hero_parts.column
    hero_scroll = hero_parts.scroll
    hero_items = hero_parts.items
    var city_parts := _make_carousel("Cities", "CityRibbon")
    city_column = city_parts.column
    city_scroll = city_parts.scroll
    city_items = city_parts.items
    hero_chip = _make_carousel_chip("HeroRibbonChip", "Show the hero list", "heroes")
    city_chip = _make_carousel_chip("CityRibbonChip", "Show the city list", "cities")
    for part: Control in [hero_column, hero_chip.get_parent(), city_column, city_chip.get_parent()]:
        control_cluster.add_child(part)
    minimize_button = Button.new()
    minimize_button.name = "MinimizeLists"
    minimize_button.icon = HudIcons.minimize()
    minimize_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    minimize_button.accessibility_name = tr("Minimize the Heroes and Cities lists")
    minimize_button.tooltip_text = minimize_button.accessibility_name
    minimize_button.size_flags_vertical = Control.SIZE_SHRINK_END
    RealmUi.style_button(minimize_button)
    minimize_button.pressed.connect(_set_lists_minimized.bind(true))
    control_cluster.add_child(minimize_button)
    lists_minimized = _saved_lists_minimized()
    board.camera_adjusted.connect(_sync_carousel_collapse)
    board.camera_adjusted.connect(_sync_dial_dock)
    board.resized.connect(_sync_dial_dock)
    _build_unit_popup()
    # The movement dial is optional (tap movement is primary): a compass toggle in the bottom-right corner reveals it.
    dial_dock = MapDock.new()
    dial_dock.name = "MovementDialDock"
    dial_dock.z_index = 12
    dial_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
    dial_dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    dial_dock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    dial_dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
    dial_dock.offset_right = -8.0
    dial_dock.offset_bottom = -8.0
    map_shell.add_child(dial_dock)
    dial_toggle = Button.new()
    dial_toggle.name = "DialToggle"
    dial_toggle.icon = HudIcons.compass()
    dial_toggle.expand_icon = true
    dial_toggle.accessibility_name = "Show or hide the movement dial"
    dial_toggle.tooltip_text = "Movement dial"
    dial_toggle.focus_mode = Control.FOCUS_ALL
    dial_toggle.custom_minimum_size = Vector2(48, 48)
    dial_toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
    RealmUi.style_button(dial_toggle)
    dial_toggle.pressed.connect(func() -> void: _on_dial_toggled(dial_user_hidden))
    # Shown only while another of the player's armies shares the selected army's square (#599).
    merge_here_button = Button.new()
    merge_here_button.name = "MergeHere"
    merge_here_button.text = "Merge"
    merge_here_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    RealmUi.style_button(merge_here_button)
    merge_here_button.pressed.connect(_merge_here)
    merge_here_button.hide()
    # For heroes on one square, or on neighboring squares in contact (#660).
    meet_here_button = Button.new()
    meet_here_button.name = "MeetHere"
    meet_here_button.text = tr("Meet Hero")
    meet_here_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    RealmUi.style_button(meet_here_button)
    meet_here_button.pressed.connect(_meet_here)
    meet_here_button.hide()
    loot_here = Button.new()
    loot_here.text = tr("Collect Loot")
    loot_here.custom_minimum_size.y = 44
    RealmUi.style_button(loot_here)
    loot_here.hide()
    loot_here.pressed.connect(func() -> void:
        if state.collect_loot(state.player):
            _refresh(tr("Loot added to backpack")))
    whole_map_button = Button.new()
    whole_map_button.name = "WholeMap"
    whole_map_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    RealmUi.style_button(whole_map_button)
    whole_map_button.pressed.connect(_toggle_whole_map)
    whole_map_button.hide()
    var view_row := HBoxContainer.new()
    view_row.size_flags_horizontal = Control.SIZE_SHRINK_END
    view_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    view_row.add_theme_constant_override("separation", 6)
    dial_dock.add_child(view_row)
    view_row.add_child(whole_map_button)
    view_row.add_child(dial_toggle)
    place_box = GridContainer.new()
    place_box.name = "PlaceActions"
    place_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    place_box.add_theme_constant_override("h_separation", 6)
    place_box.add_theme_constant_override("v_separation", 6)
    dial_dock.add_child(place_box)
    for action: String in PLACE_ACTIONS:
        var place_button := Button.new()
        place_button.name = "Place" + action.to_pascal_case()
        place_button.expand_icon = true
        place_button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
        place_button.add_theme_constant_override("icon_max_width", 28)
        RealmUi.style_button(place_button)
        place_button.pressed.connect(_use_place.bind(action))
        place_button.hide()
        place_buttons[action] = place_button
        place_box.add_child(place_button)
    for here: Button in [meet_here_button, merge_here_button, loot_here]:
        place_box.add_child(here)
    for here: Button in place_box.get_children():
        here.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    dial_dock.add_child(dial)
    dial_dock.view_row = view_row
    dial_dock.place_box = place_box
    dial_dock.dial = dial
    dial.name = "PermanentDirectionDial"
    dial.size_flags_horizontal = Control.SIZE_SHRINK_END  # two columns of place buttons do not stretch it over the lists (#712)
    _sync_adventure_message()
    dial.add_theme_constant_override("h_separation", 3)
    dial.add_theme_constant_override("v_separation", 3)
    encounter_actions = HBoxContainer.new()
    box.add_child(encounter_actions)
    follow_button = Button.new()
    follow_button.name = "FollowRoute"
    follow_button.text = "Move to Today’s Stop"
    follow_button.custom_minimum_size.y = 56
    follow_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    follow_button.pressed.connect(_follow_preview)
    encounter_actions.add_child(follow_button)
    attack_order_label = Label.new()
    attack_order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(attack_order_label)
    var order_actions := HBoxContainer.new()
    box.add_child(order_actions)
    continue_attack_button = Button.new()
    continue_attack_button.name = "ContinueAttackOrder"
    continue_attack_button.text = tr("Continue attack")
    continue_attack_button.custom_minimum_size.y = 44
    continue_attack_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    continue_attack_button.pressed.connect(_continue_attack_order)
    order_actions.add_child(continue_attack_button)
    cancel_attack_order_button = Button.new()
    cancel_attack_order_button.name = "CancelAttackOrder"
    cancel_attack_order_button.text = tr("Cancel attack")
    cancel_attack_order_button.custom_minimum_size.y = 44
    cancel_attack_order_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cancel_attack_order_button.pressed.connect(_cancel_attack_order)
    order_actions.add_child(cancel_attack_order_button)
    neutral_order_label = Label.new()
    neutral_order_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(neutral_order_label)
    var neutral_actions := HBoxContainer.new()
    box.add_child(neutral_actions)
    continue_neutral_button = Button.new()
    continue_neutral_button.name = "ContinueNeutralApproach"
    continue_neutral_button.text = tr("Continue offer approach")
    continue_neutral_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    continue_neutral_button.pressed.connect(_continue_neutral_approach)
    neutral_actions.add_child(continue_neutral_button)
    cancel_neutral_button = Button.new()
    cancel_neutral_button.name = "CancelNeutralApproach"
    cancel_neutral_button.text = tr("Cancel approach")
    cancel_neutral_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cancel_neutral_button.pressed.connect(_cancel_neutral_approach)
    neutral_actions.add_child(cancel_neutral_button)
    attack_button = Button.new()
    attack_button.name = "AttackArmy"
    attack_button.text = "Attack"
    attack_button.custom_minimum_size.y = 44
    attack_button.pressed.connect(_open_attack_confirmation)
    attack_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    encounter_actions.add_child(attack_button)
    join_button = Button.new()
    join_button.custom_minimum_size.y = 44
    join_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    join_button.pressed.connect(_join_neutrals)
    encounter_actions.add_child(join_button)
    chest_button = Button.new()
    chest_button.text = "Open Treasure Chest"
    chest_button.custom_minimum_size.y = 44
    chest_button.pressed.connect(_open_chest)
    box.add_child(chest_button)
    var turn_actions := HBoxContainer.new()
    box.add_child(turn_actions)
    excavate_button = Button.new()
    excavate_button.text = "Excavate"
    excavate_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    excavate_button.pressed.connect(_open_excavation)
    turn_actions.add_child(excavate_button)
    visit_button = Button.new()
    visit_button.text = "Visit"
    visit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    visit_button.pressed.connect(_open_site)
    turn_actions.add_child(visit_button)
    neutral_recruit_button = Button.new()
    neutral_recruit_button.text = "Recruit"
    neutral_recruit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    neutral_recruit_button.pressed.connect(_open_neutral_recruitment)
    turn_actions.add_child(neutral_recruit_button)
    troop_button = Button.new()
    troop_button.name = "ManageTroops"
    troop_button.text = "Manage Capital"
    troop_button.custom_minimum_size.y = 44
    troop_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    troop_button.pressed.connect(_open_troops)
    box.add_child(troop_button)
    kingdom_button = Button.new()
    kingdom_button.name = "MyKingdom"
    kingdom_button.text = tr("My Kingdom")
    kingdom_button.icon = ArtAssets.city_thumbnail(false)
    kingdom_button.pressed.connect(_open_kingdom)
    places_row.add_child(kingdom_button)
    world_button = Button.new()
    world_button.name = "World"
    world_button.text = tr("World")
    world_button.icon = HUD_CROWN_ICON
    world_button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    world_button.pressed.connect(_open_kingdoms)
    places_row.add_child(world_button)
    for place: Button in [kingdom_button, world_button]:
        place.expand_icon = true
        place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    queue_navigation = _menu_row(box)
    next_hero_button = Button.new()
    next_hero_button.name = "NextHero"
    next_hero_button.text = tr("Next Hero")
    next_hero_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    next_hero_button.pressed.connect(_navigate_queue.bind("next_hero"))
    queue_navigation.add_child(next_hero_button)
    next_city_button = Button.new()
    next_city_button.name = "NextCity"
    next_city_button.text = tr("Next City")
    next_city_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    next_city_button.pressed.connect(_navigate_queue.bind("next_city"))
    queue_navigation.add_child(next_city_button)
    queue_completion = _menu_row(box)
    queue_done_button = Button.new()
    queue_done_button.name = "QueueDone"
    queue_done_button.text = tr("Done Today")
    queue_done_button.accessibility_description = tr("Nothing more to do today for the selected hero or city")
    queue_done_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    queue_done_button.pressed.connect(_finish_queue_action.bind("done"))
    queue_completion.add_child(queue_done_button)
    queue_wait_button = Button.new()
    queue_wait_button.name = "QueueWait"
    queue_wait_button.text = tr("Skip for Now")
    queue_wait_button.accessibility_description = tr("Go on to the next hero or city and come back to this one")
    queue_wait_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    queue_wait_button.pressed.connect(_finish_queue_action.bind("wait"))
    queue_completion.add_child(queue_wait_button)
    var records := _menu_row(box)
    report_history_button = Button.new()
    report_history_button.name = "MessageHistory"
    report_history_button.text = "Journal"
    report_history_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    report_history_button.pressed.connect(_open_report_history)
    records.add_child(report_history_button)
    main_menu_button = _menu_command(records, "MainMenu", tr("Main Menu"), _leave_for_main_menu)
    seed_label = Label.new()
    seed_label.name = "MapSeed"
    seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    seed_label.add_theme_color_override("font_color", RealmUi.QUIET)
    box.add_child(seed_label)
    for command: Button in command_frame.find_children("*", "Button", true, false):
        RealmUi.style_button(command, command == close_actions_button)
    for command: Button in command_box.find_children("*", "Button", true, false):
        RealmUi.focus_inside(command)
        command.pressed.connect(command_frame.hide)  # after its own work, so the map or the new screen is free
    _add_handoff(layout)
    reward_panel = CenterContainer.new()
    reward_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(reward_panel)
    reward_choices = VBoxContainer.new()
    reward_choices.add_theme_constant_override("separation", 8)
    reward_frame = PanelContainer.new()
    reward_panel.add_child(reward_frame)
    var reward_column := VBoxContainer.new()
    reward_column.add_theme_constant_override("separation", 8)
    reward_frame.add_child(reward_column)
    reward_picture = TextureRect.new()
    reward_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    reward_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    reward_picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    reward_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    reward_column.add_child(reward_picture)
    reward_column.add_child(reward_choices)
    reward_panel.hide()
    campaign_setup = CampaignSetup.new()
    campaign_setup.size_flags_vertical = Control.SIZE_EXPAND_FILL
    campaign_setup.started.connect(_start_configured_campaign)
    campaign_setup.cancelled.connect(_cancel_campaign_setup)
    layout.add_child(campaign_setup)
    campaign_setup.hide()
    campaign_introduction = CampaignIntroduction.new()
    campaign_introduction.name = "CampaignIntroduction"
    campaign_introduction.finished.connect(_introduction_finished)
    campaign_introduction.presentation_changed.connect(_defer_web_semantics_sync)
    campaign_introduction.hide()
    start_menu = StartMenu.new()
    start_menu.name = "StartMenu"
    start_menu.css_unit = func() -> float: return ui_unit
    start_menu.version_text = _version_text()
    start_menu.continue_requested.connect(_open_slots.bind(true))
    start_menu.restore_requested.connect(_request_restore)
    start_menu.campaign_requested.connect(_start_chosen_campaign)
    start_menu.tutorial_requested.connect(_start_guided_tutorial)
    start_menu.closed.connect(_return_from_setup)
    start_menu.story_requested.connect(_replay_story)
    start_menu.presentation_changed.connect(_start_menu_changed)
    add_child(campaign_introduction)
    add_child(start_menu)
    victory_scene = VictoryScene.new()
    victory_scene.name = "VictoryScene"
    add_child(victory_scene)
    confirm_dialog = ConfirmDialog.new()
    confirm_dialog.name = "ConfirmDialog"
    confirm_dialog.z_index = BlockingWindow.Z + 1  # over the movement dial and the place buttons
    confirm_dialog.css_unit = func() -> float: return ui_unit
    confirm_dialog.visibility_changed.connect(_defer_web_semantics_sync)
    _add_excavation(layout)
    troop_panel = TroopPanel.new()
    troop_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    troop_panel.finished.connect(_close_troops)
    troop_panel.browse_requested.connect(func(army_id: int, hero_id: int):
        if tutorial or handoff.visible or not state.actions.select(state, state.player, army_id):
            return
        _clear_encounter_preview()
        carousel_selected_hero_id = hero_id
        troop_panel.selected_hero_id = hero_id
        map_focus_tile = TerrainBoard.NO_FOCUS
        inspecting_settlement = false
        board.selected = true
        board.focus_region(state.selected_army(state.player).tile, true)
        troop_panel.open(state))
    troop_panel.merge_requested.connect(_merge_here)
    troop_panel.split_requested.connect(_begin_split)
    troop_panel.city_requested.connect(_open_city_from_hero)
    troop_panel.crown_forged.connect(_crown_forged)
    troop_panel.level_up_requested.connect(func() -> void:
        level_from_map = false
        _open_level_up())
    troop_panel.presentation_changed.connect(_defer_web_semantics_sync)
    layout.add_child(troop_panel)
    troop_panel.hide()
    split_panel = ArmySplitPanel.new()
    split_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    split_panel.split_requested.connect(_split_here)
    split_panel.canceled.connect(_cancel_split_setup)
    split_panel.presentation_changed.connect(_defer_web_semantics_sync)
    split_panel.visibility_changed.connect(_defer_web_semantics_sync)
    layout.add_child(split_panel)
    split_panel.hide()
    exchange_panel = ExchangePanel.new()
    exchange_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    exchange_panel.finished.connect(_close_exchange)
    exchange_panel.presentation_changed.connect(_defer_web_semantics_sync)
    layout.add_child(exchange_panel)
    watchtower_shell = PanelContainer.new()
    watchtower_shell.add_theme_stylebox_override("panel", RealmUi.page_style())
    watchtower_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
    watchtower_panel = WatchtowerPanel.new()
    watchtower_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    watchtower_shell.add_child(watchtower_panel)
    watchtower_panel.closed.connect(_close_watchtower)
    watchtower_panel.transfer_requested.connect(_transfer_watchtower)
    watchtower_panel.presentation_changed.connect(_defer_web_semantics_sync)
    watchtower_shell.visibility_changed.connect(_defer_web_semantics_sync)
    layout.add_child(watchtower_shell)
    watchtower_shell.hide()
    battle_report = BattleReport.new()
    battle_report.size_flags_vertical = Control.SIZE_EXPAND_FILL
    battle_report.finished.connect(_close_battle_report)
    battle_report.presented.connect(_sync_web_semantics)
    layout.add_child(battle_report)
    battle_report.hide()
    new_day_report = NewDayReport.new()
    new_day_report.size_flags_vertical = Control.SIZE_EXPAND_FILL
    new_day_report.finished.connect(_close_new_day_report)
    new_day_report.settlement_selected.connect(_report_open_settlement)
    new_day_report.hero_selected.connect(_report_open_hero)
    new_day_report.sighting_selected.connect(_report_sighting_location)
    new_day_report.tips_hidden.connect(func() -> void:
        DailyTips.save(false, start_menu.preference_path)
        _defer_web_semantics_sync())
    new_day_report.rumors_hidden.connect(func() -> void:
        DailyRumors.save(false, start_menu.preference_path)
        _defer_web_semantics_sync())
    layout.add_child(new_day_report)
    new_day_report.hide()
    attack_confirmation = AttackConfirmation.new()
    attack_confirmation.size_flags_vertical = Control.SIZE_EXPAND_FILL
    attack_confirmation.confirmed.connect(_confirm_attack)
    attack_confirmation.canceled.connect(_cancel_attack_confirmation)
    layout.add_child(attack_confirmation)
    attack_confirmation.hide()
    neutral_confirmation = NeutralOfferConfirmation.new()
    neutral_confirmation.size_flags_vertical = Control.SIZE_EXPAND_FILL
    neutral_confirmation.confirmed.connect(_confirm_neutral_offer)
    neutral_confirmation.canceled.connect(_cancel_neutral_confirmation)
    neutral_confirmation.attack_requested.connect(_attack_neutral_offer)
    layout.add_child(neutral_confirmation)
    recruitment_panel = RecruitmentPanel.new()
    recruitment_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    recruitment_panel.finished.connect(_close_recruitment)
    recruitment_panel.purchase_completed.connect(_defer_web_semantics_sync)
    layout.add_child(recruitment_panel)
    recruitment_panel.hide()
    kingdom_overview = KingdomOverview.new()
    kingdom_overview.size_flags_vertical = Control.SIZE_EXPAND_FILL
    kingdom_overview.finished.connect(_close_kingdom)
    kingdom_overview.recruitment_requested.connect(_recruit_from_kingdom)
    kingdom_overview.garrison_requested.connect(_garrison_from_kingdom)
    kingdom_overview.construction_requested.connect(_build_from_kingdom)
    kingdom_overview.settlement_manage_requested.connect(_manage_settlement_from_kingdom)
    kingdom_overview.tavern_requested.connect(_tavern_from_kingdom)
    kingdom_overview.army_selected.connect(_select_from_kingdom)
    kingdom_overview.army_manage_requested.connect(_manage_from_kingdom)
    kingdom_overview.location_selected.connect(_center_from_kingdom)
    kingdom_overview.presentation_changed.connect(_defer_web_semantics_sync)
    layout.add_child(kingdom_overview)
    kingdom_overview.hide()
    report_history = ReportHistory.new()
    report_history.finished.connect(_close_report_history)
    report_history.sighting_selected.connect(_history_sighting_location)
    report_history.presentation_changed.connect(_defer_web_semantics_sync)
    layout.add_child(report_history)
    settlement_management = SettlementManagement.new()
    settlement_management.size_flags_vertical = Control.SIZE_EXPAND_FILL
    settlement_management.finished.connect(_close_settlement_management)
    settlement_management.presentation_changed.connect(_defer_web_semantics_sync)
    settlement_management.presentation_changed.connect(_refresh_tutorial)  # its tabs and a hire change the next step
    settlement_management.opportunities_changed.connect(_refresh_adventure_carousel)
    settlement_management.manage_requested.connect(func(hero_id: int) -> void: _open_garrison(settlement_management.gate, hero_id))
    settlement_management.world_requested.connect(_open_world_map)
    settlement_management.visibility_changed.connect(func() -> void: world_window.hide())
    layout.add_child(settlement_management)
    settlement_management.hide()
    resized.connect(_resize_board)
    board_and_controls.visibility_changed.connect(_sync_adventure_status)
    board_and_controls.visibility_changed.connect(_fit_panels)
    board_and_controls.visibility_changed.connect(_defer_web_semantics_sync)
    board_and_controls.visibility_changed.connect(func() -> void:
        if not board_and_controls.is_visible_in_tree():
            command_frame.hide())
    command_frame.visibility_changed.connect(_menu_changed)
    guided_bar.resized.connect(_fit_menu)
    guided_bar.resized.connect(_fit_world_window)
    _resize_board()
    # The canvas reaches its real phone size after startup (and on rotation), so touch targets must follow it.
    get_window().size_changed.connect(_resize_board)
    if OS.has_feature("ios"):  # iOS tells the safe area after the start and after a turn, without a signal
        var watch := Timer.new()
        watch.timeout.connect(func() -> void:
            if _device_insets() != UiStyle.safe_insets:
                _resize_board())
        add_child(watch)
        watch.start(0.5)
    _resize_board.call_deferred()
    for panel: Control in [troop_panel, exchange_panel, battle_report, kingdom_overview, settlement_management, reward_panel,
            troop_panel.forge_button, report_history]:
        panel.visibility_changed.connect(_refresh_tutorial)
        panel.visibility_changed.connect(_defer_web_semantics_sync)
    attack_confirmation.visibility_changed.connect(_defer_web_semantics_sync)
    battle_report.visibility_changed.connect(func() -> void:
        if battle_report.visible:
            _show_quiet_backdrop()
        else:
            menu_backdrop.hide())
    Music.follow(battle_report)
    neutral_confirmation.visibility_changed.connect(_defer_web_semantics_sync)
    board_and_controls.visibility_changed.connect(_note_treasury, CONNECT_DEFERRED)
    # What heroes gained while a window covered the map, such as a new City Hall overnight or a captured one (#933).
    board_and_controls.visibility_changed.connect(_show_gold_found, CONNECT_DEFERRED)
    reward_panel.visibility_changed.connect(_show_gold_found, CONNECT_DEFERRED)
    campaign_introduction.visibility_changed.connect(_defer_web_semantics_sync)
    victory_scene.visibility_changed.connect(_defer_web_semantics_sync)
    reward_panel.visibility_changed.connect(func() -> void:
        if not reward_panel.visible:
            victory_scene.close())
    layout.move_child(guided_bar, -1)  # the lesson card stays below every screen
    add_child(confirm_dialog)  # above everything else
    _refresh()
    if state.is_computer_turn():
        _begin_handoff()
    else:
        _open_main_menu()

func _add_excavation(layout: VBoxContainer) -> void:
    excavation_panel = CenterContainer.new()
    excavation_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(excavation_panel)
    var frame := PanelContainer.new()
    excavation_panel.add_child(frame)
    var choices := VBoxContainer.new()
    choices.add_theme_constant_override("separation", 8)
    frame.add_child(choices)
    var instructions := Label.new()
    instructions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    instructions.text = "Excavation uses all army movement.\nIt completes on your next turn."
    choices.add_child(instructions)
    excavator = OptionButton.new()
    choices.add_child(excavator)
    var start := Button.new()
    start.name = "StartExcavation"
    start.text = "Start Excavation"
    start.pressed.connect(_start_excavation)
    choices.add_child(start)
    var cancel := Button.new()
    cancel.name = "CancelExcavation"
    cancel.text = "Cancel"
    cancel.pressed.connect(_close_excavation)
    choices.add_child(cancel)
    fit_excavation = func() -> void:
        frame.add_theme_stylebox_override("panel", RealmUi.window_style(14.0))
        instructions.add_theme_font_size_override("font_size", _font(17))
        instructions.add_theme_color_override("font_color", RealmUi.TEXT)
        instructions.custom_minimum_size.x = _reward_width(300)
        for button: Button in [excavator, start, cancel]:
            RealmUi.style_button(button, button == start, _font(16))
            button.custom_minimum_size.y = _u(48)
    fit_excavation.call()
    excavation_panel.hide()

func _open_excavation() -> void:
    if not state.can_excavate(state.player):
        return
    excavator.clear()
    var army: Dictionary = state.selected_army(state.player)
    for hero: Dictionary in army.heroes:
        excavator.add_item(hero.name, hero.id)
    # One hero needs every Crown Relic, so the one with the most of them is proposed.
    var relics: Array = army.heroes.map(func(hero: Dictionary) -> int: return state.carried_crown_relics(hero).size())
    excavator.select(relics.find(relics.max()))
    fit_excavation.call()
    board_and_controls.hide()
    excavation_panel.show()

func _start_excavation() -> void:
    if state.start_excavation(state.player, excavator.get_selected_id()):
        _close_excavation("Excavation underway.")

func _close_excavation(hint := "") -> void:
    excavation_panel.hide()
    _refresh(hint)
    board_and_controls.show()

const CHEST_ART := preload("res://assets/map-markers/treasure-chest.png")

## Shows what the choice is about above the heading. A short, wide screen keeps its height for the buttons.
func _picture_reward(picture: Texture2D, side := 96) -> void:
    reward_picture.texture = picture
    reward_picture.custom_minimum_size = Vector2.ONE * _u(side)
    reward_picture.visible = picture != null and UiStyle.room(self).y > UiStyle.room(self).x

func _open_chest() -> void:
    var status: Dictionary = state.chest_status(state.player)
    if status.present and not status.available:
        # Guarded: say why nothing happened instead of showing a bare "stopped".
        var locked_army: Dictionary = state.selected_army(state.player)
        _show_reward(state.locations[locked_army.tile].name)
        _picture_reward(CHEST_ART)
        var why := Label.new()
        why.name = "ChestLocked"
        why.text = status.reason
        why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        why.custom_minimum_size.x = _u(280)
        why.add_theme_font_size_override("font_size", _font(16))
        why.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        reward_choices.add_child(why)
        _add_reward_choice("OK", _close_reward)
        return
    var rewards: Dictionary = state.chest_rewards(state.player)
    if rewards.is_empty():
        return
    var army: Dictionary = state.selected_army(state.player)
    _show_reward(state.locations[army.tile].name)
    _picture_reward(CHEST_ART)
    _add_reward_choice("Take %d gold" % rewards.gold, _claim_chest.bind(GameState.ChestReward.GOLD)).name = "TakeGold"
    for hero: Dictionary in army.heroes:
        _add_reward_choice("Give %d XP to %s" % [rewards.experience, hero.name],
            _claim_chest.bind(GameState.ChestReward.EXPERIENCE, hero.id))
    _add_reward_choice("Later", _close_reward)

func _open_site() -> void:
    var artifact_id: String = state.available_artifact(state.player)
    var visit: Dictionary = state.improvement_visit(state.player)
    var has_site: bool = not artifact_id.is_empty() or not visit.get("heroes", []).is_empty()
    var has_marker: bool = _menu_resurrects()
    if has_marker and has_site:
        _show_reward("Choose an action on this tile")
        _picture_reward(ArtAssets.site("fallen_hero"))
        _add_reward_choice("Resurrect Hero", _open_resurrection)
        if artifact_id.is_empty():
            _add_reward_choice("Visit %s" % visit.name, _visit_improvement)
        else:
            _add_reward_choice("Collect Artifact", _open_artifact_site.bind(artifact_id))
        _add_reward_choice("Back", _close_reward)
    elif has_marker:
        _open_resurrection()
    elif artifact_id.is_empty():
        _visit_improvement()
    else:
        _open_artifact_site(artifact_id)

## The menu has Resurrect only where the button beside the dial is missing: without a selected hero and in the short tutorial.
func _menu_resurrects() -> bool:
    return not state.resurrection_options(state.player).is_empty() and not place_buttons["raise"].visible

func _open_resurrection() -> void:
    var options: Array[Dictionary] = state.resurrection_options(state.player)
    if options.is_empty():
        return
    _show_reward("Resurrect a fallen hero")
    _picture_reward(ArtAssets.site("fallen_hero"))
    for option in options:
        var label: String = "%s · %d gold" % [option.name, option.cost]
        var available: bool = option.restriction.is_empty()
        if not available:
            label += "\n%s" % option.restriction
        var button := _add_reward_choice(label, _resurrect_hero.bind(option.id, option.name))
        button.name = "Resurrect%d" % option.id
        button.disabled = not available
    _add_reward_choice("Back", _close_reward)

func _resurrect_hero(hero_id: int, hero_name: String) -> void:
    if state.resurrect_hero(state.player, hero_id):
        _close_reward("%s returns. Army movement is spent." % hero_name)
        for hero: Dictionary in state.selected_army(state.player).get("heroes", []):
            if hero.id == hero_id:
                _show_gain(HeroPresentation.portrait(hero, state.factions[state.player].civilization), tr("%s returns") % hero_name,
                    [tr("Army movement is spent for today.")])

## The gain card over the map; the turn's next message or gain takes its place.
func _show_gain(picture: Texture2D, title: String, lines: Array) -> void:
    if board_and_controls.visible and not reward_panel.visible:
        Sounds.play("reward")
        var notice := GainNotice.present(map_shell, picture, title, PackedStringArray(lines.filter(func(line: String) -> bool: return not line.is_empty())))
        notice.tree_exited.connect(_gain_left)  # the mirrored text leaves with the card
        _defer_web_semantics_sync()

func _gain_left() -> void:
    if is_inside_tree() and not is_queued_for_deletion():
        _defer_web_semantics_sync()

func _level_up_line(hero: Dictionary) -> String:
    return tr("%s can level up") % hero.name if not hero.get("level_options", []).is_empty() else ""

func _open_artifact_site(artifact_id: String) -> void:
    var actor: int = state.player
    var army: Dictionary = state.selected_army(actor)
    if army.is_empty() or state.available_artifact(actor) != artifact_id:
        return
    var army_id: int = state.army_id_at(actor, army.tile)
    if army_id == 0:
        return
    var campaign = state
    var scope: Vector2i = state.turn_scope()
    var tile: Vector2i = army.tile
    var item: Dictionary = GameState.Artifacts.ITEMS[artifact_id]
    _show_reward("Pick up %s? %s" % [item.name, item.description])
    _picture_reward(ArtAssets.artifact_icon(artifact_id))
    for hero: Dictionary in army.heroes:
        _add_reward_choice("Pick up with %s" % hero.name,
            _collect_artifact.bind(campaign, actor, scope, army_id, tile, artifact_id, hero.id)).name = "PickUp%d" % army.heroes.find(hero)
    _add_reward_choice("Later", _close_reward)

func _collect_artifact(campaign, actor: int, scope: Vector2i, army_id: int, tile: Vector2i,
        artifact_id: String, hero_id: int) -> void:
    if state != campaign or state.player != actor or state.turn_scope() != scope:
        return
    var army: Dictionary = state.selected_army(actor)
    if army.is_empty() or army.tile != tile or state.army_id_at(actor, tile) != army_id \
            or state.available_artifact(actor) != artifact_id \
            or not army.heroes.any(func(hero: Dictionary) -> bool: return hero.id == hero_id):
        return
    if state.collect_artifact(actor, hero_id):
        var item: Dictionary = GameState.Artifacts.ITEMS[artifact_id]
        _close_reward("Recovered %s." % item.name)
        _show_gain(ArtAssets.artifact_icon(artifact_id), tr(item.name), [tr(item.description),
            GainNotice.holder_line(state.selected_army(actor).get("heroes", []), artifact_id)])

var site_news := []  # where and when a place last gave something, for _offer_site_reward

## Arriving applies the bonus by itself. This is for heroes who came to stand here in another way, such as by a merge.
func _visit_improvement() -> void:
    if state.visit_with_all(state.player):
        _close_reward()
        _show_gold_found()

func _show_reward(heading: String, framed := true) -> void:
    _hide_start_menu()
    _show_quiet_backdrop()
    reward_picture.hide()
    reward_frame.add_theme_stylebox_override("panel", RealmUi.window_style(14.0) if framed else StyleBoxEmpty.new())
    for child in reward_choices.get_children():
        reward_choices.remove_child(child)
        child.queue_free()
    var title := Label.new()
    title.text = heading
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    if framed:
        RealmUi.style_title(title, _font(26))
        title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        title.custom_minimum_size.x = _reward_width(300)
    reward_choices.add_child(title)
    board_and_controls.hide()
    reward_panel.show()
    _defer_web_semantics_sync()

## Points across for a question's text and buttons; the smallest phone is 320 points wide, frame included.
func _reward_width(points: float) -> float:
    return minf(_u(points), size.x - 100.0)

func _add_reward_choice(label: String, action: Callable, container: Container = null) -> Button:
    var button := Button.new()
    button.text = label
    button.custom_minimum_size = Vector2(_reward_width(300), _u(48))
    RealmUi.style_button(button, false, _font(16))
    button.pressed.connect(action)
    if container == null:
        container = reward_choices
    container.add_child(button)
    return button

func _claim_chest(reward: GameState.ChestReward, hero_id: int = 0) -> void:
    var tile: Vector2i = state.selected_army(state.player).get("tile", TerrainBoard.NO_FOCUS)
    var offered: Dictionary = state.chest_rewards(state.player)
    if state.claim_chest(state.player, reward, hero_id):
        if tutorial and ((tile == Tutorial.Map.EXPERIENCE and reward != GameState.ChestReward.EXPERIENCE) \
                or (tile == Tutorial.Map.GOLD and reward != GameState.ChestReward.GOLD)):
            tutorial.wrong_reward = true
        _close_reward("Treasure claimed.")
        if reward == GameState.ChestReward.GOLD:
            _show_gain(CHEST_ART, tr("+%d gold") % offered.gold, [tr("Treasury %d") % state.factions[state.player].gold])
        else:
            for hero: Dictionary in state.selected_army(state.player).heroes:
                if hero.id == hero_id:
                    _show_gain(CHEST_ART, tr("+%d XP for %s") % [offered.experience, hero.name], [_level_up_line(hero)])

func _close_reward(hint := "") -> void:
    reward_panel.hide()
    menu_backdrop.hide()
    pending_end_turn_scope = Vector2i(-1, -1)
    pending_end_turn_state = null
    _refresh(hint)
    board_and_controls.show()

## Whichever way the selected army came to stand on another square, the map is centered on it. The zoom stays. A square
## that was in view before, such as the start of a large campaign, no longer holds the map.
func _follow_moved_hero(army: Dictionary) -> void:
    var tile: Vector2i = army.get("tile", TerrainBoard.NO_FOCUS)
    var army_id: int = 0 if army.is_empty() else state.army_id_at(state.player, tile)
    if board.selected and army_id != 0 and army_id == camera_army_id and tile != camera_army_tile:
        map_focus_tile = TerrainBoard.NO_FOCUS
        inspecting_settlement = false
        board.follow_region(tile)
    camera_army_id = army_id
    camera_army_tile = tile

func _after_movement(hint: String, original_army_id := 0) -> void:
    if original_army_id != 0 and not state.factions[state.player].armies.has(original_army_id):
        _clear_selection()
    _refresh(hint)
    pending_interceptions = state.last_interceptions.duplicate()
    if not _play_interception():
        _offer_site_reward()

## A gold pile is taken in passing: the usual card says how much, and nothing has to be answered (#745). So are an Ancient
## Tome and a place that improves heroes, for everyone in the army (#892).
## While a window covers the map the news waits; closing the window brings it.
func _show_gold_found() -> void:
    if not is_inside_tree() or state == null or not board_and_controls.visible or reward_panel.visible \
            or handoff.visible or enemy_turn_running or state.is_computer_turn():
        return
    var gold: int = state.take_gold_found(state.player)
    if gold > 0:
        _show_gain(ArtAssets.site("gold_pile"), tr("+%d gold") % gold, [tr("Treasury %d") % state.factions[state.player].gold])
    var cards := []
    for gain: Dictionary in state.take_site_gains(state.player):
        # A new hall also teaches heroes of armies that are not selected (#933).
        var heroes := []
        for army: Dictionary in state.factions[state.player].armies.values():
            var gained: Array = army.heroes.filter(func(hero: Dictionary) -> bool: return gain.heroes.has(hero.id))
            if not gained.is_empty() and army == state.selected_army(state.player):
                site_news = [army.tile, state.day]
            heroes.append_array(gained)
        var lines := [tr(gain.description), ", ".join(heroes.map(func(hero: Dictionary) -> String: return hero.name))]
        lines.append_array(heroes.map(_level_up_line))
        var picture: Texture2D = CityUi.building_art(gain.picture, "") if gain.picture in ["town_hall", "city_hall"] \
            else ArtAssets.site(TerrainBoard.IMPROVEMENT_SITE_KEYS.get(gain.picture, ""))
        cards.append([picture, tr(gain.name), lines])
    if cards.size() == 1:
        _show_gain(cards[0][0], cards[0][1], cards[0][2])
    elif not cards.is_empty():  # one card replaces another, so places that gave something at the same time share one
        var all := []
        for card: Array in cards:
            all.append("%s · %s" % [card[1], card[2][0]])
            all.append_array(card[2].slice(1))
        _show_gain(cards[0][0], tr("Experience gained"), all)

# Standing on a chest or a relic asks the player straight away; "Later" keeps the
# site for the Visit action in the drawer.
func _offer_site_reward() -> void:
    _forget_left_watchtowers()
    _show_gold_found()
    _open_chest()
    if reward_panel.visible or tutorial != null \
            or state.campaign_outcome != GameState.CampaignOutcome.ONGOING:
        return
    if not state.available_artifact(state.player).is_empty():
        _open_site()
    elif not state.improvement_visit(state.player).get("heroes", []).is_empty():
        _visit_improvement()
    elif not state.neutral_recruitment_site(state.player).is_empty():
        _open_neutral_recruitment()
    elif _offer_watchtower():
        return
    else:
        var note: String = state.site_feedback(state.player)
        # Nobody who has just gained something here is told that everybody has been here before.
        if not note.is_empty() and site_news != [state.selected_army(state.player).get("tile"), state.day]:
            _refresh(note)

## A hero that comes to a tower is asked at once which troops stay there (#775). Once per visit:
## afterwards the Watchtower button opens the same screen.
func _offer_watchtower() -> bool:
    var army: Dictionary = state.selected_army(state.player)
    _forget_left_watchtowers()
    if army.is_empty() or not board_and_controls.visible or state.tower_garrison(state.player, army.tile).is_empty():
        return false
    var visitor := [state.player, state.army_id_at(state.player, army.tile)]
    if watchtower_visits.has(visitor):
        return false
    watchtower_visits[visitor] = army.tile
    _open_watchtower()
    return true

func _forget_left_watchtowers() -> void:
    for visitor: Array in watchtower_visits.keys():
        var armies: Dictionary = state.factions.get(visitor[0], {}).get("armies", {})
        if armies.get(visitor[1], {}).get("tile") != watchtower_visits[visitor]:
            watchtower_visits.erase(visitor)

func _add_handoff(layout: VBoxContainer) -> void:
    handoff = CenterContainer.new()
    handoff.size_flags_vertical = Control.SIZE_EXPAND_FILL
    layout.add_child(handoff)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 16)
    handoff.add_child(content)
    handoff_label = Label.new()
    handoff_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    handoff_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(handoff_label)
    ready_button = Button.new()
    ready_button.name = "Ready"
    ready_button.text = "Ready"
    ready_button.pressed.connect(_accept_handoff)
    var actions := HBoxContainer.new()
    actions.alignment = BoxContainer.ALIGNMENT_CENTER
    actions.add_theme_constant_override("separation", 8)
    content.add_child(actions)
    actions.add_child(ready_button)
    handoff_save = Button.new()
    handoff_save.name = "SaveAtHandoff"
    handoff_save.pressed.connect(_save_at_handoff)
    actions.add_child(handoff_save)
    handoff_feedback = Label.new()
    handoff_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    handoff_feedback.hide()
    content.add_child(handoff_feedback)
    _fit_handoff()
    handoff.hide()

func _fit_handoff() -> void:
    RealmUi.style_title(handoff_label, _font(28))
    handoff_label.custom_minimum_size.x = _u(300)
    RealmUi.style_button(ready_button, true, _font(20))
    ready_button.custom_minimum_size = Vector2(_u(120), _u(56))
    RealmUi.style_button(handoff_save, false, _font(17))
    handoff_save.custom_minimum_size = Vector2(_u(160), _u(56))
    handoff_feedback.add_theme_font_size_override("font_size", _font(15))

func _on_dial_toggled(shown: bool) -> void:
    dial_user_hidden = not shown
    dial_toggle.modulate = Color(1.0, 0.88, 0.55) if shown else Color.WHITE
    dial.visible = (shown and board.selected) or tutorial != null
    _resize_board()
    _sync_dial_dock()
    _defer_web_semantics_sync()  # the direction buttons appear in or leave the accessibility mirror with the dial

## Re-applies everything that was sized from ui_unit when the window changes shape.
func _apply_hud_scale() -> void:
    if gold_label == null or hero_column == null:
        return
    for label: Label in [gold_label, day_label]:
        label.add_theme_font_size_override("font_size", _font(17))
    for icon_name: String in ["GoldIcon", "DayIcon"]:
        var icon: Control = status_bar.find_child(icon_name, false, false)
        if icon != null:
            icon.custom_minimum_size = Vector2.ONE * _u(20.0)
    for divider_name: String in ["GoldDivider", "DayDivider", "EndTurnDivider"]:
        var rule: Control = status_bar.find_child(divider_name, false, false)
        if rule != null:
            rule.custom_minimum_size = Vector2(maxf(2.0, _u(1.5)), _u(24.0))
    end_turn_button.add_theme_font_size_override("font_size", _font(16))
    end_turn_button.custom_minimum_size.x = _u(98.0)
    player_label.add_theme_font_size_override("font_size", _font(12))
    for scroll: ScrollContainer in [hero_scroll, city_scroll]:
        RealmUi.style_button(scroll.get_meta("up"), false, _font(11))
        RealmUi.style_button(scroll.get_meta("down"), false, _font(11))
        scroll.get_meta("up").add_theme_constant_override("icon_max_width", int(_u(18.0)))
        scroll.get_meta("down").add_theme_constant_override("icon_max_width", int(_u(18.0)))
    if state != null and board != null and state.day > 0:
        _refresh_contextual_troop_strip()
        _refresh_roster_ribbons()

## Logical px for a size authored in CSS px.
func _u(css: float) -> float:
    return ceilf(css * ui_unit)

func _font(css: int) -> int:
    return int(round(float(css) * ui_unit))

## Logical px per CSS px of the stretched canvas (the inverse of the canvas scale). Returns true when it changed.
func _update_ui_unit() -> bool:
    var canvas_scale := _canvas_scale()
    var unit := clampf(1.0 / canvas_scale, 0.5, 2.0)
    var changed := not is_equal_approx(unit, ui_unit)
    ui_unit = unit
    if board != null:
        board.focus_touch_size = _u(44)
    card_px = maxf(_u(CARD_CSS), clampf(ceilf(44.0 * unit), 44.0, 96.0))
    card_gap = _u(CARD_GAP_CSS)
    return changed

## Points per logical px.
func _canvas_scale() -> float:
    var points := UiStyle.window_points(get_window()) if css_window_override == Vector2.ZERO else css_window_override
    return UiStyle.scale_of(points, get_viewport_rect().size)

## A larger screen gets a larger logical canvas instead of larger controls (TAD 30).
func _fit_canvas() -> void:
    if not OS.has_feature("web") and not OS.has_feature("ios"):
        return
    var wanted := UiStyle.canvas_size(UiStyle.window_points(get_window()))
    if get_window().content_scale_size != wanted:
        get_window().content_scale_size = wanted

func _device_insets() -> Vector4:
    if not OS.has_feature("ios"):
        return safe_insets_override
    # Godot gives the safe area in the pixels of the screen, which is this window's view on iOS.
    return UiStyle.insets_of(DisplayServer.screen_get_size(), DisplayServer.get_display_safe_area(),
        get_viewport_rect().size.x / maxf(get_window().size.x, 1.0))

## Everything the player reads or touches stays inside the safe area; the backgrounds reach the edges of the device.
func _fit_safe_area() -> void:
    var insets := _device_insets()
    var moved := insets != _fitted_insets
    UiStyle.safe_insets = insets
    if not moved:
        return
    _fitted_insets = insets
    for control: Control in [background, menu_backdrop, guided_coach, victory_scene]:
        UiStyle.cover_window(control)
    offset_left = insets.x
    offset_top = insets.y
    offset_right = -insets.z
    offset_bottom = -insets.w

## The map uses the whole screen; every other screen is a column in the middle.
func _fit_panels() -> void:
    var edges := Vector2(8, 8) if board_and_controls.visible else UiStyle.panel_margin(size, 8.0)
    if exchange_panel != null and exchange_panel.visible and size.x > size.y:
        edges.x = maxf(8.0, floorf((size.x - ExchangePanel.WIDE) * 0.5))  # two armies side by side
    for edge: String in ["left", "right", "top", "bottom"]:
        screen_margin.add_theme_constant_override("margin_" + edge, int(edges.x if edge in ["left", "right"] else edges.y))
    if board_and_controls.visible:
        menu_backdrop.hide()
    elif edges.x > 8.0 and not menu_backdrop.visible:
        _show_quiet_backdrop()

func _resize_board() -> void:
    if map_shell == null or not is_instance_valid(map_shell):
        return
    _fit_canvas()
    _fit_safe_area()
    _fit_panels()
    if _update_ui_unit():
        _apply_hud_scale()
        _fit_handoff()
        if fit_excavation.is_valid():
            fit_excavation.call()
        campaign_introduction.fit(ui_unit)
        victory_scene.fit(ui_unit)
    if reward_panel.visible:
        _refit_realm_menu.call_deferred()
    var portrait := size.x < size.y
    _name_seat()
    board_and_controls.vertical = portrait
    # 44 points in logical px.
    # Cap the scale: an extreme canvas stretch must not let touch targets consume the map.
    var touch_height := clampf(ceilf(44.0 / _canvas_scale()), 44.0, 96.0)
    victory_progress_label.custom_minimum_size.y = touch_height
    save_warning.add_theme_font_size_override("font_size", _font(15))
    seed_label.add_theme_font_size_override("font_size", _font(14))
    for here: Button in place_box.get_children():
        here.custom_minimum_size = Vector2(_u(100.0), maxf(touch_height, 48.0))
        here.add_theme_font_size_override("font_size", _font(14))
    for button: Button in command_frame.find_children("*", "Button", true, false):
        button.add_theme_font_size_override("font_size", _font(16))
        button.mouse_filter = Control.MOUSE_FILTER_PASS
        button.custom_minimum_size.y = touch_height
    command_frame.first_focus.custom_minimum_size.x = touch_height * 1.6
    map_view_button.custom_minimum_size.y = touch_height
    for place: Button in places_row.get_children():
        place.custom_minimum_size.y = touch_height * 1.35
        place.add_theme_constant_override("icon_max_width", int(_u(36.0)))
    orders_label.add_theme_font_size_override("font_size", _font(16))
    movement_label.add_theme_font_size_override("font_size", _font(16))
    actions_button.custom_minimum_size.y = touch_height
    actions_button.custom_minimum_size.x = maxf(actions_button.custom_minimum_size.x, touch_height)
    end_turn_button.custom_minimum_size.y = touch_height
    for button: Button in carousel_scroll.find_children("*", "Button", true, false):
        button.custom_minimum_size.y = touch_height + 6.0  # the card's drawn face is inset from its box, so pad it to keep the visible card at 44pt
    # Reserve the ribbon's height (portrait plus margins) so selection never moves the map (TAD 31.1).
    var portrait_px := maxf(_u(RIBBON_PORTRAIT_CSS), touch_height)
    for button: Button in troop_strip.find_children("SelectedHeroFigure", "Button", true, false):
        button.custom_minimum_size = Vector2.ONE * portrait_px
    for slot: Control in troop_strip.find_children("TroopSlot?", "Control", true, false):
        if slot.name != "TroopSlots":
            slot.custom_minimum_size = _troop_slot_size()
    # On a wide screen the ribbon's content stays as wide as on a phone, in the middle.
    var ribbon_width := _u(RIBBON_WIDTH_CSS)
    var wide := size.x > ribbon_width + _u(60.0)
    troop_strip_items.size_flags_horizontal = Control.SIZE_EXPAND | (Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_FILL)
    troop_strip_items.custom_minimum_size.x = ribbon_width if wide else 0.0
    troop_strip_scroll.custom_minimum_size.y = maxf(portrait_px, _ribbon_heading_height() + _u(3.0) + _troop_slot_size().y) + 10.0
    # Carousel cards and their scroll controls keep at least 44 CSS px on either axis.
    card_px = maxf(_u(CARD_CSS), touch_height)
    card_gap = _u(CARD_GAP_CSS)
    for items: Control in [hero_items, city_items]:
        for card: Button in items.find_children("*", "Button", true, false):
            card.custom_minimum_size = Vector2(card_px, card_px)
    for scroll: ScrollContainer in [hero_scroll, city_scroll]:
        for arrow: Button in [scroll.get_meta("up"), scroll.get_meta("down")]:
            arrow.custom_minimum_size = Vector2(card_px + 4.0, maxf(touch_height, _u(46.0 if arrow == scroll.get_meta("up") else 44.0)))
    # The optional dial sits in the bottom-right corner and never takes more than a third of the map width.
    var dial_button := clampf(floorf((map_shell.size.x * 0.4 - 8.0) / 3.0), touch_height, ceilf(DIAL_BUTTON_CSS_PX * touch_height / 44.0))
    if size.y < _u(LOW_SCREEN_CSS):
        dial_button = touch_height  # leaves room beside the dial for the place buttons (#862)
    for direction: Vector2i in direction_buttons:
        direction_buttons[direction].custom_minimum_size = Vector2(dial_button, dial_button)
    var dial_extent := dial_button * 3.0 + 6.0
    dial.custom_minimum_size = Vector2(dial_extent, dial_extent)
    dial_toggle.custom_minimum_size = Vector2.ONE * maxf(touch_height, 48.0)
    minimize_button.custom_minimum_size = Vector2.ONE * maxf(touch_height, _u(44.0))
    # Narrower on a low screen, where it takes the empty place beside a long text such as Recruit Dragons (#862).
    whole_map_button.custom_minimum_size = Vector2(_u(52.0 if size.y < _u(LOW_SCREEN_CSS) else 64.0), maxf(touch_height, 48.0))
    whole_map_button.add_theme_font_size_override("font_size", _font(16))
    control_cluster.offset_left = 8.0
    control_cluster.offset_right = 8.0
    control_cluster.offset_bottom = -8.0
    control_cluster.offset_top = -8.0
    _fit_ribbons(_carousel_budget())
    for fit: Callable in [_fit_menu, _fit_world_window]:
        fit.call()
        fit.call_deferred()  # the lesson's card has its new place only after the layout

## At the upper left: over the menu button and nearly as wide as the screen on a phone, a panel under the button on
## larger screens. As tall as its content, or as the screen allows; in the lesson the card below stays free.
func _fit_menu() -> void:
    if not command_frame.visible:
        return
    var free := command_frame.get_parent_area_size()
    if guided != null and guided_bar.is_visible_in_tree():
        free.y = guided_bar.get_global_rect().position.y - global_position.y
    command_frame.offset_bottom = free.y - command_frame.get_parent_area_size().y
    var edge := 8.0
    var top := edge
    var wide := free.x - edge * 2.0
    if free.x > _u(600.0):
        wide = _u(360.0)
        top = maxf(edge, actions_button.get_global_rect().end.y - global_position.y + edge)
    var panel := command_frame.frame
    var needed := panel.get_combined_minimum_size().y + command_box.get_combined_minimum_size().y
    panel.position = Vector2(edge, top)
    panel.size = Vector2(wide, minf(needed, free.y - top - edge))

func _menu_row(box: VBoxContainer) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 5)
    box.add_child(row)
    return row

func _menu_command(row: HBoxContainer, id: String, words: String, action: Callable) -> Button:
    var button := Button.new()
    button.name = id
    button.text = words
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    row.add_child(button)
    return button

func _build_world_window() -> void:
    world_window = BlockingWindow.new()
    world_window.name = "CityWorldWindow"
    world_window.spared = [guided_bar]
    var frame := PanelContainer.new()
    world_window.frame = frame
    world_window.add_child(frame)
    add_child(world_window)
    var column := VBoxContainer.new()
    frame.add_child(column)
    var header := HBoxContainer.new()
    column.add_child(header)
    var title := Label.new()
    title.name = "WorldTitle"
    title.text = tr("Your cities")
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    var close := Button.new()
    close.name = "CloseWorldMap"
    close.text = tr("Close")
    close.pressed.connect(world_window.hide)
    header.add_child(close)
    world_window.first_focus = close
    world_map = SettlementManagement.WorldMap.new()
    world_map.name = "LargeWorldMap"
    world_map.large = true
    world_map.city_chosen.connect(func(tile: Vector2i) -> void:
        world_window.hide()
        settlement_management.show_other(tile))
    column.add_child(world_map)
    world_window.visibility_changed.connect(_defer_web_semantics_sync)

func _open_world_map() -> void:
    world_window.show()
    world_map.show_world(state, settlement_management.gate)
    _fit_world_window()
    _defer_web_semantics_sync()

## In the middle of the screen, as large as it allows; in the lesson the card below stays free.
func _fit_world_window() -> void:
    if world_window == null or not world_window.visible:
        return
    var free := world_window.get_parent_area_size()
    if guided != null and guided_bar.is_visible_in_tree():
        free.y = guided_bar.get_global_rect().position.y - global_position.y
    world_window.offset_bottom = free.y - world_window.get_parent_area_size().y
    var frame: PanelContainer = world_window.frame
    var close: Button = world_window.first_focus
    frame.add_theme_stylebox_override("panel", RealmUi.window_style(_u(10.0)))
    RealmUi.style_title(frame.find_child("WorldTitle", true, false), int(_u(22.0)))
    RealmUi.style_button(close, false, int(_u(15.0)))
    close.custom_minimum_size = Vector2(_u(72.0), _u(44.0))
    var around := Vector2(_u(20.0), _u(20.0 + 44.0 + 4.0))
    var side := minf(minf(free.x - _u(16.0) - around.x, free.y - _u(16.0) - around.y), _u(620.0))
    world_map.custom_minimum_size = Vector2.ONE * side
    frame.reset_size()
    frame.position = ((free - frame.size) * 0.5).max(Vector2.ZERO)

func _menu_changed() -> void:
    if command_frame.visible:
        save_warning.text = autosave_warning
        save_warning.visible = save_row.visible and not autosave_warning.is_empty()
        command_scroll.scroll_vertical = 0
        _fit_menu()
        _fit_menu.call_deferred()  # wrapped texts know their height only at the new width
        board._cancel_pointers()  # a finger that is still on the map does nothing more
        _drop_carousel_touch()
    _defer_web_semantics_sync()

func _toggle_command_drawer() -> void:
    if not board_and_controls.visible or handoff.visible:
        return
    command_frame.visible = not command_frame.visible

func _sync_adventure_status() -> void:
    if status_bar == null:
        return
    var active_adventure: bool = board_and_controls.visible and state.day > 0 and not handoff.visible
    status_bar.visible = active_adventure
    top_bar.visible = active_adventure

func _sync_adventure_message() -> void:
    if move_hint == null or map_shell == null:
        return
    move_hint.offset_left = 8.0 if size.x < size.y else 360.0
    move_hint.offset_right = -8.0 if size.x < size.y else -360.0
    move_hint.offset_top = 8.0
    move_hint.offset_bottom = 76.0 if size.x < size.y else 52.0
    # A one-line status sits on a dark translucent bar so it stays readable over any terrain or sprite.
    var single_line := move_hint.autowrap_mode == TextServer.AUTOWRAP_OFF and not move_hint.text.is_empty()
    if single_line:
        move_hint.offset_bottom = move_hint.offset_top + _u(24.0)
        # A compact pill sized to its text and centred over the map, so it hides as little of the board as possible.
        var font: Font = move_hint.get_theme_font("font")
        var text_width: float = font.get_string_size(move_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
            move_hint.get_theme_font_size("font_size")).x + _u(24.0)
        var spare := maxf((map_shell.size.x - text_width) * 0.5, 8.0)
        move_hint.offset_left = spare
        move_hint.offset_right = -spare
        move_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        var bar := StyleBoxFlat.new()
        bar.bg_color = Color(0.07, 0.05, 0.03, 0.72)
        bar.set_corner_radius_all(int(_u(8.0)))
        bar.content_margin_left = _u(10.0)
        bar.content_margin_right = _u(10.0)
        move_hint.add_theme_stylebox_override("normal", bar)
        board.hint_area = Rect2(map_shell.global_position - board.global_position + Vector2(spare, move_hint.offset_top),
            Vector2(map_shell.size.x - spare * 2.0, move_hint.offset_bottom - move_hint.offset_top))
    else:
        board.hint_area = Rect2()
        move_hint.vertical_alignment = VERTICAL_ALIGNMENT_TOP
        move_hint.remove_theme_stylebox_override("normal")

## The menu's Manage button: the city it names, or the hero screen of an army in the field.
func _open_troops() -> void:
    if handoff.visible:
        return
    var city: Vector2i = map_focus_tile if _inspected_friendly_settlement() \
        else state.managed_settlement(state.player).get("tile", TerrainBoard.NO_FOCUS)
    if city != TerrainBoard.NO_FOCUS:
        _clear_encounter_preview()
        _show_settlement_management(city, false)
    else:
        _open_hero()

func _open_hero() -> void:
    if not handoff.visible:
        board_and_controls.hide()
        troop_panel.open(state)

func _open_watchtower() -> void:
    if handoff.visible:
        return
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty():
        return
    var projection: Dictionary = state.tower_garrison(state.player, army.tile)
    if projection.is_empty():
        return
    var tower: Dictionary = state.known_towers(state.player).get(army.tile, {})
    board_and_controls.hide()
    _show_quiet_backdrop()
    watchtower_shell.show()
    watchtower_panel.present(projection, int(tower.get("defense", 0)))
    _defer_web_semantics_sync()

func _close_watchtower() -> void:
    watchtower_shell.hide()
    watchtower_panel.present({}, 0)
    if handoff.visible:
        return
    menu_backdrop.hide()
    board_and_controls.show()
    _refresh()

func _transfer_watchtower(troop: String, quantity: int, to_army: bool) -> void:
    if handoff.visible:
        watchtower_shell.hide()
        watchtower_panel.present({}, 0)
        return
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty():
        _close_watchtower()
        return
    state.transfer_at_tower(state.player, army.tile, troop, quantity, to_army)
    var projection: Dictionary = state.tower_garrison(state.player, army.tile)
    if projection.is_empty():
        _close_watchtower()
        return
    var tower: Dictionary = state.known_towers(state.player).get(army.tile, {})
    watchtower_panel.present(projection, int(tower.get("defense", 0)))
    board.queue_redraw()
    _defer_web_semantics_sync()

func _make_adventure_button(parent: Container, node_name: String, label: String, action: Callable, base := 44.0) -> Button:
    var button := Button.new()
    button.name = node_name
    button.text = label
    button.custom_minimum_size.y = base
    button.focus_mode = Control.FOCUS_ALL
    UiStyle.keep_touch_height(button, base, true)  # roster cards and carousel buttons reach 44pt wide on small phones
    button.pressed.connect(action)
    parent.add_child(button)
    return button

func _focus_hero_from_carousel(army_id: int, hero_id: int) -> void:
    if not tutorial and not state.actions.select(state, state.player, army_id):
        _focus_queue_requirement()
        return
    var army: Dictionary = state.factions[state.player].armies.get(army_id, {})
    if army.is_empty():
        return
    # A route pending for the previous selection must not move a carousel between the two taps of a double tap.
    _clear_encounter_preview()
    state.select_army(state.player, army_id)
    board.selected = true
    focus_selected_army = true
    map_focus_tile = TerrainBoard.NO_FOCUS
    inspecting_settlement = false
    troop_panel.selected_hero_id = hero_id
    carousel_selected_hero_id = hero_id
    board.focus_region(army.tile, true)
    _refresh()
    call_deferred("_reveal_selected_hero_card")

func _reveal_selected_hero_card() -> void:
    if carousel_scroll == null or carousel_selected_hero_id <= 0:
        return
    var card: Control
    for candidate: Button in carousel_items.find_children("HeroCard*", "Button", true, false):
        if candidate.name.ends_with("_%d" % carousel_selected_hero_id):
            card = candidate
            break
    if card != null:
        carousel_scroll.ensure_control_visible(card)

func _focus_settlement_from_carousel(tile: Vector2i) -> void:
    var settlement: Dictionary = state.settlement_at(tile)
    if settlement.is_empty():
        return
    if not state.actions.select(state, state.player, tile):
        _focus_queue_requirement()
        return
    board.selected = false
    map_focus_tile = tile
    inspecting_settlement = true
    board.focus_region(tile, true)
    _refresh()

func _open_settlement_from_carousel(tile: Vector2i) -> void:
    _focus_settlement_from_carousel(tile)
    if not map_focus_tile == tile:
        return
    board_and_controls.hide()
    _show_settlement_management(tile, false)

func _open_selected_details() -> void:
    if _inspected_friendly_settlement():
        _open_troops()
        return
    if not state.selected_army(state.player).is_empty():
        troop_panel.selected_hero_id = carousel_selected_hero_id
        _open_hero()

func _refresh_adventure_carousel() -> void:
    if carousel_items == null:
        return
    for child: Node in carousel_items.get_children():
        carousel_items.remove_child(child)
        child.queue_free()
    var faction: Dictionary = state.factions[state.player]
    for army_id: int in state.army_roster(state.player, state.player):
            var army: Dictionary = faction.armies.get(army_id, {})
            if army.is_empty() or army.heroes.is_empty():
                continue
            var group := VBoxContainer.new()
            group.name = "ArmyGroup%d" % army_id
            group.custom_minimum_size = Vector2(184, 80)
            group.add_theme_constant_override("separation", 2)
            carousel_items.add_child(group)
            var identity: String = "Army %d · %d heroes" % [army.get("combined_number", army_id), army.heroes.size()] \
                if army.heroes.size() > 1 else army.heroes.front().name
            var title := Label.new()
            title.text = identity
            title.clip_text = true
            title.tooltip_text = identity
            group.add_child(title)
            var hero_row := HBoxContainer.new()
            group.add_child(hero_row)
            for hero: Dictionary in army.heroes:
                var hero_card := VBoxContainer.new()
                hero_card.name = "HeroPortraitCard%d_%d" % [army_id, hero.id]
                hero_card.custom_minimum_size = Vector2(88, 64)
                hero_card.add_theme_constant_override("separation", 0)
                hero_row.add_child(hero_card)
                var button := _make_adventure_button(hero_card, "HeroCard%d_%d" % [army_id, hero.id], "",
                    _focus_hero_from_carousel.bind(army_id, hero.id))
                button.tooltip_text = "%s · %s · Level %d%s" % [hero.name, hero.class, hero.level,
                    " · Level-up pending" if not hero.get("level_options", []).is_empty() else ""]
                button.icon = _hero_portrait(hero, faction.civilization)
                button.expand_icon = true
                button.custom_minimum_size = Vector2(52, 48)
                button.toggle_mode = true
                button.button_pressed = hero.id == carousel_selected_hero_id
                var portrait_ring: Control = load("res://scripts/ui/movement_ring_overlay.gd").new()
                portrait_ring.name = "HeroMovementRing%d" % hero.id
                portrait_ring.position = Vector2(3, 2)
                portrait_ring.size = Vector2(46, 44)
                portrait_ring.set_army(army)
                button.add_child(portrait_ring)
                portrait_ring.accessibility_name = "%s shared army movement" % hero.name
                portrait_ring.accessibility_description = _shared_movement_accessible_text(army)
                portrait_ring.tooltip_text = portrait_ring.accessibility_description
                button.tooltip_text = "%s · %s · Level %d%s\n%s" % [hero.name, hero.class, hero.level,
                    " · Level-up pending" if not hero.get("level_options", []).is_empty() else "",
                    _shared_movement_accessible_text(army)]
                var hero_label := Label.new()
                hero_label.name = "HeroCardLabel%d_%d" % [army_id, hero.id]
                hero_label.text = "%s · %d%s" % [hero.name, hero.level,
                    " !" if not hero.get("level_options", []).is_empty() else ""]
                button.accessibility_name = hero_label.text
                hero_label.tooltip_text = button.tooltip_text
                hero_label.clip_text = true
                hero_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                hero_label.add_theme_font_size_override("font_size", 11)
                hero_card.add_child(hero_label)
                if army.tile == state.selected_army(state.player).get("tile", TerrainBoard.NO_FOCUS):
                    button.set_meta("selected_army", true)
    if not state.settlement_roster(state.player, state.player).is_empty():
        var separator := VBoxContainer.new()
        separator.name = "SettlementRosterSeparator"
        separator.custom_minimum_size = Vector2(108, 80)
        separator.alignment = BoxContainer.ALIGNMENT_CENTER
        carousel_items.add_child(separator)
        var divider := HSeparator.new()
        separator.add_child(divider)
        var section := Label.new()
        section.text = "Settlements"
        section.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        section.add_theme_font_size_override("font_size", 14)
        separator.add_child(section)
        for tile: Vector2i in state.settlement_roster(state.player, state.player):
            var settlement: Dictionary = state.settlement_at(tile)
            var card := VBoxContainer.new()
            card.name = "SettlementGroup%d_%d" % [tile.x, tile.y]
            card.custom_minimum_size = Vector2(164, 80)
            card.add_theme_constant_override("separation", 2)
            carousel_items.add_child(card)
            var header := HBoxContainer.new()
            card.add_child(header)
            var icon := TextureRect.new()
            icon.custom_minimum_size = Vector2(40, 40)
            icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
            icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
            icon.texture = load("res://assets/map-markers/village.png") if state.hamlets.has(tile) \
                else load("res://assets/map-markers/castle-v2.png")
            header.add_child(icon)
            var navigate := _make_adventure_button(header, "SettlementCard%d_%d" % [tile.x, tile.y],
                state.settlement_name(settlement), _open_settlement_from_carousel.bind(tile))
            navigate.tooltip_text = state.settlement_name(settlement)
            navigate.accessibility_name = state.settlement_name(settlement)
            navigate.set_meta("current_location", inspecting_settlement and map_focus_tile == tile)
            navigate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            var opportunity: Dictionary = state.actions.city_opportunity_state(state, state.player, settlement)
            var cue_text := ""
            var cue_tooltip := ""
            var cue_color := Color.WHITE
            if not opportunity.get("actionable", []).is_empty():
                cue_text = str(opportunity.actionable.size())
                cue_tooltip = "%d settlement action(s) available" % opportunity.actionable.size()
                cue_color = Color("e8bb62")
            elif opportunity.get("available", false) and (opportunity.get("empty_garrison", false)
                    or not opportunity.get("updates", {}).is_empty()):
                cue_text = "i"
                cue_tooltip = "Settlement update or advisory available"
                cue_color = Color("9bb6c8")
            if not cue_text.is_empty():
                var cue := Label.new()
                cue.text = cue_text
                cue.tooltip_text = cue_tooltip
                cue.add_theme_color_override("font_color", cue_color)
                cue.name = "SettlementOpportunity%d_%d" % [tile.x, tile.y]
                cue.accessibility_name = "Settlement opportunity"
                cue.accessibility_description = cue_tooltip
                cue.custom_minimum_size.x = 34
                cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
                cue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
                header.add_child(cue)
    _refresh_contextual_troop_strip()
    _refresh_roster_ribbons()
    _allow_scroll_drag_bubbling(carousel_items)
    _allow_scroll_drag_bubbling(troop_strip)

func _ribbon_style() -> StyleBox:
    var style := RealmUi.box(RealmUi.PAGE.lightened(0.03), RealmUi.EDGE, 1, 4.0)
    style.content_margin_right = 9.0  # as much room as the portrait has on the left
    return style

func _carousel_style() -> StyleBox:
    return RealmUi.box(RealmUi.PAGE.lightened(0.03), RealmUi.EDGE, 1, 5.0)

## One vertical carousel (01-map.png): a header that doubles as the scroll-up control, up to five portrait cards in
## a clipped viewport, and a scroll-down control. Returns {column, up, scroll, items, down}.
func _make_carousel(heading: String, node_name: String) -> Dictionary:
    var column := PanelContainer.new()
    column.name = node_name + "Column"
    column.size_flags_vertical = Control.SIZE_SHRINK_END
    column.add_theme_stylebox_override("panel", _carousel_style())
    column.hide()
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 3)
    column.add_child(box)
    var up := Button.new()
    up.name = node_name + "Up"
    up.text = heading
    up.icon = HudIcons.chevron(true)
    up.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    up.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
    up.add_theme_constant_override("icon_max_width", int(_u(18.0)))
    up.accessibility_name = "%s, scroll up" % heading
    up.custom_minimum_size = Vector2(card_px + 4.0, _u(46.0))
    RealmUi.style_button(up, false, _font(11))
    box.add_child(up)
    var scroll := ScrollContainer.new()
    scroll.name = node_name + "Viewport"
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
    scroll.mouse_filter = Control.MOUSE_FILTER_STOP
    scroll.custom_minimum_size = Vector2(card_px + 4.0, 0.0)
    scroll.get_v_scroll_bar().value_changed.connect(_queue_web_semantics_sync)
    scroll.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: _sync_carousel_arrows(scroll))
    box.add_child(scroll)
    var items := VBoxContainer.new()
    items.name = node_name + "Items"
    items.add_theme_constant_override("separation", int(card_gap))
    items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    items.alignment = BoxContainer.ALIGNMENT_BEGIN
    scroll.add_child(items)
    # Absorbs the difference when the two columns are equalised, so both footers line up as in 01-map.png.
    var filler := Control.new()
    filler.name = node_name + "Filler"
    filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
    filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
    box.add_child(filler)
    var down := Button.new()
    down.name = node_name + "Down"
    down.icon = HudIcons.chevron(false)
    down.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    down.add_theme_constant_override("icon_max_width", int(_u(18.0)))
    down.accessibility_name = "%s, scroll down" % heading
    down.custom_minimum_size = Vector2(card_px + 4.0, _u(44.0))
    RealmUi.style_button(down, false, _font(11))
    box.add_child(down)
    up.pressed.connect(_scroll_carousel.bind(scroll, -1))
    down.pressed.connect(_scroll_carousel.bind(scroll, 1))
    scroll.set_meta("up", up)
    scroll.set_meta("down", down)
    return {"column": column, "up": up, "scroll": scroll, "items": items, "down": down}

## Scroll by one card; the arrows disable themselves at either end (a disabled control is not a touch target).
func _scroll_carousel(scroll: ScrollContainer, direction: int) -> void:
    var step := int(card_px + card_gap)
    var maximum := int(scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page)
    scroll.scroll_vertical = clampi(scroll.scroll_vertical + direction * step, 0, maxi(maximum, 0))
    _sync_carousel_arrows(scroll)

func _sync_carousel_arrows(scroll: ScrollContainer) -> void:
    if scroll == null or not is_instance_valid(scroll) or not scroll.has_meta("up"):
        return
    var bar := scroll.get_v_scroll_bar()
    var overflow: bool = bar.max_value - bar.page > 0.5
    var up: Button = scroll.get_meta("up")
    var down: Button = scroll.get_meta("down")
    up.disabled = not overflow or scroll.scroll_vertical <= 0
    down.disabled = not overflow or scroll.scroll_vertical >= int(bar.max_value - bar.page) - 1

## Cards a carousel shows at once: at most five heroes or four cities, fewer when the screen cannot hold them.
func _fit_ribbons(max_height: float) -> void:
    if hero_scroll == null:
        return
    var chrome := _u(46.0 + 44.0 + 6.0 + 10.0)  # header, footer, separations and the frame
    for entry: Array in [[hero_column, hero_scroll, hero_items, MAX_HERO_CARDS], [city_column, city_scroll, city_items, MAX_CITY_CARDS]]:
        var column: Control = entry[0]
        var scroll: ScrollContainer = entry[1]
        var items: Control = entry[2]
        var cap: int = entry[3]
        var count := items.get_child_count()
        column.set_meta("has_cards", count > 0)
        var fit := int(floor((max_height - chrome + card_gap) / (card_px + card_gap)))
        # Two at least, but only one where the second would push the list over the strip above the map (#862).
        var least := 2 if chrome + 2.0 * card_px + card_gap <= map_shell.size.y else 1
        var shown := clampi(mini(count, cap), 1, maxi(fit, least))
        scroll.custom_minimum_size = Vector2(card_px + 4.0, shown * (card_px + card_gap) - card_gap)
        _sync_carousel_arrows.call_deferred(scroll)
    # Both columns share one height (the taller list), so their headers and chevrons align; the shorter list keeps its
    # own card cap and leaves the remainder empty.
    var tallest := maxf(hero_scroll.custom_minimum_size.y, city_scroll.custom_minimum_size.y)
    for column: Control in [hero_column, city_column]:
        column.custom_minimum_size.y = tallest + chrome
    _sync_carousel_collapse()

## A carousel shrinks to a chip while the previewed route or its crossed swords would sit beneath it (TAD 31.1), so
## every tile the player must read or tap again is uncovered. Runs on each refresh and each camera change. The rectangle
## tested is always that of the open carousel, and the chip's slot keeps that size, so collapsing never changes the answer.
func _sync_carousel_collapse() -> void:
    if hero_chip == null or city_chip == null or state == null or board == null:
        return
    var marks: Array[Vector2i] = _route_marks()
    if marks.is_empty():
        ribbon_reopened.clear()  # the same route ordered again later collapses the carousel again
        if not lists_minimized and minimize_button.visible and not hero_chip.visible and not city_chip.visible and hero_column.visible == hero_column.get_meta("has_cards", false) \
                and city_column.visible == city_column.get_meta("has_cards", false):
            return
    var route_key := str(marks)
    var left := map_shell.get_global_rect().position.x + control_cluster.offset_left
    var bottom := map_shell.get_global_rect().end.y + control_cluster.offset_bottom
    var changed := false
    for entry: Array in [[hero_column, hero_chip], [city_column, city_chip]]:
        var column: PanelContainer = entry[0]
        var chip: Button = entry[1]
        var present: bool = column.get_meta("has_cards", false)
        var column_size := column.get_combined_minimum_size()
        var open_rect := Rect2(Vector2(left, bottom - column_size.y), column_size)
        if present:
            left += column_size.x + RIBBON_GAP
        var covered := false
        var cells: Array[Rect2] = []
        if present and (lists_minimized or ribbon_reopened.get(chip.name, "") != route_key):
            for tile: Vector2i in marks:
                var cell: Rect2 = board.tile_screen_rect(tile)
                if cell.has_area() and open_rect.intersects(cell.grow(-minf(cell.size.x, cell.size.y) * 0.1)):
                    covered = true
                    cells.append(cell)
        covered = covered or (lists_minimized and present)
        changed = changed or chip.visible != covered
        column.visible = present and not covered
        chip.visible = covered
        var slot: Control = chip.get_parent()
        slot.visible = covered
        slot.custom_minimum_size = column_size
        chip.custom_minimum_size = Vector2.ONE * minf(_u(54.0), column_size.x)
        if covered:
            chip.size = chip.custom_minimum_size
            chip.position = _chip_position(open_rect, chip.size, cells)
            _refresh_carousel_chip(chip, hero_items if chip == hero_chip else city_items)
    # The button beside the lists makes way for a route as well.
    var beside := Rect2(Vector2(left, bottom - minimize_button.custom_minimum_size.y), minimize_button.custom_minimum_size)
    var offered := (hero_column.visible or city_column.visible) and not marks.any(func(tile: Vector2i) -> bool:
        return board.tile_screen_rect(tile).intersects(beside))
    changed = changed or minimize_button.visible != offered
    minimize_button.visible = offered
    if changed:
        _defer_web_semantics_sync()

## The player's own choice: it stays through moves, turns and loading until the player changes it.
func _set_lists_minimized(small: bool) -> void:
    var focused := minimize_button.has_focus() or hero_chip.has_focus() or city_chip.has_focus()
    lists_minimized = small
    var config := ConfigFile.new()
    config.load(ReducedMotion.PREFERENCE_PATH)
    config.set_value("map", "lists_minimized", small)
    config.save(ReducedMotion.PREFERENCE_PATH)
    _sync_carousel_collapse()
    _sync_dial_dock()
    if focused:
        for button: Button in [hero_chip, city_chip, minimize_button]:
            if button.is_visible_in_tree():
                button.grab_focus()
                break

static func _saved_lists_minimized() -> bool:
    var config := ConfigFile.new()
    var saved: Variant = config.get_value("map", "lists_minimized", false) if config.load(ReducedMotion.PREFERENCE_PATH) == OK else false
    return saved is bool and saved

## Maps larger than Extra Small get one button between the whole map and the place the player works at.
func _sync_whole_map_button() -> void:
    var was := [whole_map_button.visible, whole_map_button.text]
    whole_map_button.visible = board.is_large_map() and tutorial == null and guided == null
    map_view_button.visible = board.selected and not whole_map_button.visible  # the map has its own button there
    var far := whole_map_button.visible and board.is_far()
    whole_map_button.text = tr("Back") if far else tr("Map")
    whole_map_button.accessibility_name = tr("Back from the whole map") if far else tr("Show the whole map")
    _sync_full_map_button()
    if was != [whole_map_button.visible, whole_map_button.text]:
        _defer_web_semantics_sync()

func _toggle_whole_map() -> void:
    if not board.is_far():
        board.show_whole_map()
        return
    var army: Dictionary = state.selected_army(state.player)
    if board.is_centered():
        board.look_at_tile(board.focus_tile)
    elif not army.is_empty():
        board.look_at_tile(army.tile)
    else:
        var homes: Array = state.owned_settlements(state.player)
        board.look_at_tile(homes[0].tile if not homes.is_empty() else state.map_size / 2)

## The movement pad and its compass never cover the selected hero's square (#555). They sit in the lower right corner and
## step above the square, or to its left where the map is too short, only while it would lie beneath them.
func _sync_dial_dock() -> void:
    if dial_dock == null or state == null:
        return
    _sync_whole_map_button()
    var shown := place_box.get_children().filter(func(button: Button) -> bool: return button.visible).size()
    place_box.visible = shown > 0
    var army: Dictionary = state.selected_army(state.player)
    var tile := board.tile_screen_rect(army.tile) if board.selected and not army.is_empty() else Rect2()
    var corner := Vector2(-8.0, -8.0)
    var dock_size := Vector2.ZERO
    # The first place that keeps the hero's square free: the corner, the corner with one column fewer or more, above the
    # square, beside it.
    var columns: int = 2 if shown > 3 else 1
    var places := [[columns, 0], [3 - columns, 0], [columns, 1], [3 - columns, 1], [3 - columns, 2], [columns, 2]]
    var map := map_shell.get_global_rect()
    # On a map too low for the dial with everything above it, the rest stands to the left of the dial (#862).
    dial_dock.arrange(2, false)
    var low := dial_dock.get_combined_minimum_size().y > map.size.y - 16.0
    # A place that also keeps the Heroes and Cities lists free comes first (#712). Each entry: columns, place, whether it
    # must keep the lists free, whether it must keep the hero's square free.
    var attempts: Array = []
    if low:
        for free: Array in [[true, true], [true, false], [false, true], [false, false]]:
            for count: int in [2, 3, 1]:
                for place: int in ([0, 2] if free[1] else [0]):
                    attempts.append([count, place] + free)
        attempts.append([2, 0, false, false])
    else:
        for free: bool in [true, false]:
            for place: Array in places:
                attempts.append(place + [free, true])
        attempts.append([columns, 0, false, true])
    var lists := _open_lists_rect()
    for attempt: Array in attempts:
        dial_dock.arrange(attempt[0], low)
        dock_size = dial_dock.get_combined_minimum_size()
        corner = Vector2(-8.0, -8.0)
        if not low and not tile.has_area() and not attempt[2]:
            break
        if attempt[1] != 0 and not tile.has_area():
            continue
        if attempt[1] == 1:
            corner.y = tile.position.y - map.end.y - 8.0
        elif attempt[1] == 2:
            corner.x = tile.position.x - map.end.x - 8.0
        var place := Rect2(map.end + corner - dock_size, dock_size)
        if map.encloses(place) and not (attempt[3] and place.intersects(tile)) and not (attempt[2] and place.intersects(lists)):
            break
    dial_dock.offset_left = corner.x - dock_size.x
    dial_dock.offset_top = corner.y - dock_size.y
    dial_dock.offset_right = corner.x
    dial_dock.offset_bottom = corner.y

## The part of the screen the Heroes and Cities lists take, from their sizes, so it is right before they are laid out:
## open with the button beside them, or as the small buttons when the player minimized them.
func _open_lists_rect() -> Rect2:
    var map := map_shell.get_global_rect()
    var left := map.position.x + control_cluster.offset_left
    var bottom := map.end.y + control_cluster.offset_bottom
    var taken := Rect2()
    for entry: Array in [[hero_column, hero_chip], [city_column, city_chip]]:
        if not entry[0].get_meta("has_cards", false):
            continue
        var needed: Vector2 = entry[0].get_combined_minimum_size()
        var place := Rect2(Vector2(left, bottom - needed.y), needed)
        if lists_minimized:
            place = Rect2(place.position + entry[1].position, entry[1].size)
        if entry[0].visible or lists_minimized:
            taken = taken.merge(place) if taken.has_area() else place
        left += needed.x + RIBBON_GAP
    if minimize_button.visible:
        var side := minimize_button.custom_minimum_size
        taken = taken.merge(Rect2(Vector2(left, bottom - side.y), side))
    return taken

## The chip's place within its carousel's area: the lowest one clear of the route, or else the one that covers least of the
## route's last square, which the player taps again. `cells` holds the route's squares beneath the carousel, in route order.
static func _chip_position(area: Rect2, chip_size: Vector2, cells: Array[Rect2]) -> Vector2:
    var lowest := area.size.y - chip_size.y
    var x := (area.size.x - chip_size.x) / 2.0
    if cells.is_empty():
        return Vector2(x, lowest)
    var last: Rect2 = cells.back()
    var heights: Array[float] = [lowest, lowest / 2.0, 0.0]
    for beside: float in [last.end.y - area.position.y + 1.0, last.position.y - area.position.y - chip_size.y - 1.0]:
        heights.append(clampf(beside, 0.0, lowest))
    var best := lowest
    var least := INF
    for y: float in heights:
        var place := Rect2(area.position + Vector2(x, y), chip_size)
        if not cells.any(func(cell: Rect2) -> bool: return place.intersects(cell)):
            return Vector2(x, y)
        var hidden := place.intersection(last).get_area()
        if hidden < least:
            least = hidden
            best = y
    return Vector2(x, best)

## Every map square a pending order draws on: route dots, its end, stops for encounters and the crossed swords.
func _route_marks() -> Array[Vector2i]:
    var marks: Array[Vector2i] = []
    for preview: Dictionary in [board.preview, board.combat_preview]:
        for step: Dictionary in preview.get("steps", []):
            marks.append(step.tile)
        for key: String in ["path", "encounters"]:
            for tile: Vector2i in preview.get(key, []):
                marks.append(tile)
        for key: String in ["destination", "battle_tile"]:
            if preview.get(key) is Vector2i:
                marks.append(preview[key])
    # The square to tap again comes last. A guarded target can lie beyond the end of the drawn route.
    for target: Vector2i in [preview_destination, combat_preview_tile]:
        if target != TerrainBoard.NO_FOCUS and not marks.is_empty():
            marks.append(target)
    return marks

func _make_carousel_chip(node_name: String, label: String, what: String) -> Button:
    var chip := Button.new()
    chip.name = node_name
    chip.expand_icon = true
    chip.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    chip.accessibility_name = label
    chip.tooltip_text = label
    chip.set_meta("what", what)
    _style_card(chip)
    var badge := Label.new()
    badge.name = "ChipCount"
    badge.add_theme_color_override("font_color", RealmUi.TEXT)
    badge.add_theme_font_size_override("font_size", _font(11))
    badge.add_theme_stylebox_override("normal", _count_badge_style())
    badge.custom_minimum_size = Vector2.ONE * _u(17.0)
    badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _pin_badge(badge, Control.PRESET_BOTTOM_RIGHT)
    chip.add_child(badge)
    var level_up := StatusBadge.make("levelup", _u(18.0))
    level_up.name = "ChipLevelUp"
    level_up.accessibility_name = tr("Level-up available")
    _pin_badge(level_up, Control.PRESET_TOP_RIGHT)
    level_up.hide()
    chip.add_child(level_up)
    chip.pressed.connect(_reopen_carousel.bind(chip))
    chip.hide()
    # The slot is as large as the open carousel and lets touches through, so the chip can sit clear of the route.
    var slot := Control.new()
    slot.name = node_name + "Slot"
    slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
    slot.hide()
    slot.add_child(chip)
    return chip

func _reopen_carousel(chip: Button) -> void:
    if lists_minimized:
        for each: Button in [hero_chip, city_chip]:
            ribbon_reopened[each.name] = str(_route_marks())
        _set_lists_minimized(false)
    else:
        ribbon_reopened[chip.name] = str(_route_marks())
        _sync_carousel_collapse()
    _reveal_selected_ribbon_cards.call_deferred()

## The chip shows the selected card (or the first one) and how many the carousel holds.
func _refresh_carousel_chip(chip: Button, items: Control) -> void:
    var cards: Array = items.get_children()
    if cards.is_empty():
        return
    var shown: Button = cards.front()
    for card: Button in cards:
        if card.button_pressed:
            shown = card
    chip.icon = shown.icon
    var count := 0
    for card: Button in cards:
        count += int(card.get_meta("count", 1))
    (chip.get_node("ChipCount") as Label).text = str(count)
    var level_up: bool = not items.find_children("LevelUpBadge*", "", true, false).is_empty()
    chip.get_node("ChipLevelUp").visible = level_up
    chip.accessibility_description = "%d %s%s" % [count, chip.get_meta("what"),
        ". " + tr("Level-up available") if level_up else ""]

## Pin a small badge just inside one corner of its card.
func _pin_badge(badge: Control, corner: Control.LayoutPreset) -> void:
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    badge.set_anchors_and_offsets_preset(corner)
    var right := corner in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT]
    var bottom := corner in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT]
    badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN if right else Control.GROW_DIRECTION_END
    badge.grow_vertical = Control.GROW_DIRECTION_BEGIN if bottom else Control.GROW_DIRECTION_END
    var inset := Vector2(-4.0 if right else 4.0, -4.0 if bottom else 4.0)
    badge.offset_left = inset.x
    badge.offset_right = inset.x
    badge.offset_top = inset.y
    badge.offset_bottom = inset.y

func _refresh_roster_ribbons() -> void:
    if hero_items == null:
        return
    for container: Container in [hero_items, city_items]:
        for child: Node in container.get_children():
            container.remove_child(child)
            child.queue_free()
    var faction: Dictionary = state.factions[state.player]
    for army_id: int in state.army_roster(state.player, state.player):
        var army: Dictionary = faction.armies.get(army_id, {})
        if army.is_empty():
            continue
        if not army.heroes.is_empty():
            _add_hero_ribbon_card(army_id, army, faction.civilization)
    var reports: Array = state.report_history_view(state.player, handoff.visible)
    for tile: Vector2i in state.settlement_roster(state.player, state.player):
        _add_city_ribbon_card(tile, reports)
    _allow_scroll_drag_bubbling(hero_items)
    _allow_scroll_drag_bubbling(city_items)
    _fit_ribbons(_carousel_budget())
    call_deferred("_reveal_selected_ribbon_cards")

## Vertical space the carousels may use: the lower part of the map, leaving the top of the map free to read.
func _carousel_budget() -> float:
    return maxf(map_shell.size.y * 0.62, 150.0)

# Keep the selected hero and city visible in their vertical carousels (TAD 31.1).
# Single tap selects and centers; a second tap on the same entity within DOUBLE_TAP_MSEC opens its details.
const DOUBLE_TAP_MSEC := TerrainBoard.DOUBLE_TAP_MSEC
var _located_obelisk := TerrainBoard.NO_FOCUS
var burial_shown := false  # the player has been shown the burial site; the lesson asks
var _last_tap_key := ""
var _last_tap_msec := 0
var _last_tap_frame := 0

func _register_tap(key: String) -> bool:
    var now := Time.get_ticks_msec()
    var double := key == _last_tap_key and TerrainBoard.in_double_tap(_last_tap_msec, _last_tap_frame)
    _last_tap_key = "" if double else key
    _last_tap_msec = now
    _last_tap_frame = Engine.get_process_frames()
    # The player answers what is on screen, so the window opens when this tap's response has been drawn. Otherwise a slow
    # redraw uses up the window and a quick double tap counts as two single ones.
    if not double and not RenderingServer.frame_post_draw.is_connected(_on_tap_drawn):
        RenderingServer.frame_post_draw.connect(_on_tap_drawn, CONNECT_ONE_SHOT)
    return double

func _on_tap_drawn() -> void:
    _last_tap_msec = Time.get_ticks_msec()

func _ribbon_hero_tapped(army_id: int) -> void:
    var double := _register_tap("army%d" % army_id)
    var hero_id: int = _shown_hero(state.factions[state.player].armies.get(army_id, {})).get("id", 0)
    _focus_hero_from_carousel(army_id, hero_id)
    if double and carousel_selected_hero_id == hero_id:
        _open_selected_details()

## The hero of `army` the player looks at: the one last chosen in it, or else its leader.
func _shown_hero(army: Dictionary) -> Dictionary:
    var heroes: Array = army.get("heroes", [])
    for hero: Dictionary in heroes:
        if hero.id == carousel_selected_hero_id:
            return hero
    return {} if heroes.is_empty() else heroes.front()

## In a merged army the ribbon portrait steps through its heroes (TAD 31.3); troops and movement stay the army's.
func _show_next_hero() -> void:
    var army: Dictionary = state.selected_army(state.player)
    var heroes: Array = army.get("heroes", [])
    if heroes.is_empty():
        return
    carousel_selected_hero_id = heroes[(heroes.find(_shown_hero(army)) + 1) % heroes.size()].id
    troop_panel.selected_hero_id = carousel_selected_hero_id
    var old: Button = troop_strip_items.find_child("SelectedHeroFigure", true, false)
    var focused := old != null and old.has_focus()
    var focus_shown := focused and old.has_focus(true)
    _redraw_troop_strip()
    if focused:
        troop_strip_items.find_child("SelectedHeroFigure", true, false).grab_focus(not focus_shown)

func _show_next_troop_page() -> void:
    troop_page += 1
    _redraw_troop_strip()

func _redraw_troop_strip() -> void:
    _refresh_contextual_troop_strip()
    _allow_scroll_drag_bubbling(troop_strip)
    _defer_web_semantics_sync()

## Like a hero card: one tap selects and centres the city, a second tap within DOUBLE_TAP_MSEC opens City Details.
func _ribbon_city_tapped(tile: Vector2i) -> void:
    var double := _register_tap("city%d_%d" % [tile.x, tile.y])
    _focus_settlement_from_carousel(tile)
    if double and map_focus_tile == tile:
        _open_settlement_from_carousel(tile)

func _reveal_selected_ribbon_cards() -> void:
    if hero_scroll == null or not is_instance_valid(hero_scroll):
        return
    for card: Node in hero_items.find_children("HeroRibbonCard*", "Button", true, false):
        if (card as Button).button_pressed:
            hero_scroll.ensure_control_visible(card as Control)
            break
    for card: Node in city_items.find_children("CityRibbonCard*", "Button", true, false):
        if (card as Button).button_pressed:
            city_scroll.ensure_control_visible(card as Control)
            break
    _sync_carousel_arrows(hero_scroll)
    _sync_carousel_arrows(city_scroll)

## Skin a portrait card: a blue-edged recess, with a bright gold border while selected.
func _style_card(button: Button) -> void:
    for style_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
        var box := StyleBoxFlat.new()
        box.bg_color = RealmUi.PLATE_DOWN
        box.set_corner_radius_all(3)
        var selected := style_name in ["pressed", "hover_pressed"]
        box.border_color = RealmUi.GOLD if selected else RealmUi.EDGE
        box.set_border_width_all(3 if selected else 2)
        box.set_content_margin_all(3.0)
        button.add_theme_stylebox_override(style_name, box)
    var focus := StyleBoxFlat.new()
    focus.draw_center = false
    focus.border_color = Color.WHITE
    focus.set_border_width_all(2)
    focus.set_corner_radius_all(3)
    button.add_theme_stylebox_override("focus", focus)

func _selection_mark() -> Polygon2D:
    var mark := Polygon2D.new()
    mark.name = "SelectionMark"
    mark.polygon = PackedVector2Array([Vector2(7, 7), Vector2(18, 13), Vector2(7, 19)])
    mark.color = Color("f4d27a")
    return mark

## One card per army: its leader, and for a merged army a second card behind and the number of heroes. Armies that only
## share a square keep a card each.
func _add_hero_ribbon_card(army_id: int, army: Dictionary, civilization: String) -> void:
    var hero: Dictionary = army.heroes.front()
    var group: int = army.heroes.size()
    var waiting: Array = army.heroes.filter(func(other: Dictionary) -> bool: return not other.get("level_options", []).is_empty())
    var level_pending := not waiting.is_empty()
    var button := _make_adventure_button(hero_items, "HeroRibbonCard%d_%d" % [army_id, hero.id], "",
        _ribbon_hero_tapped.bind(army_id), card_px)
    button.set_meta("count", group)
    button.icon = _hero_portrait(hero, civilization)
    button.expand_icon = true
    button.add_theme_constant_override("icon_max_width", int(card_px) - 8)
    button.custom_minimum_size = Vector2(card_px, card_px)
    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.toggle_mode = true
    button.button_pressed = army.heroes.any(func(other: Dictionary) -> bool: return other.id == carousel_selected_hero_id)
    _style_card(button)
    var ring: Control = MovementRingOverlay.new()
    ring.name = "HeroRibbonMovementRing%d" % hero.id
    ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ring.line_width = _u(4.0)
    ring.set_army(army)
    button.add_child(ring)
    if button.button_pressed:
        button.add_child(_selection_mark())
    var movement_text := _shared_movement_accessible_text(army)
    ring.accessibility_name = "%s shared army movement" % hero.name
    ring.accessibility_description = movement_text
    var lines := PackedStringArray()
    for other: Dictionary in army.heroes:
        lines.append("%s · %s · Level %d%s" % [other.name, other.class, other.level,
            " · Level-up pending" if other in waiting else ""])
    lines.append(movement_text)
    button.tooltip_text = "\n".join(lines)
    button.accessibility_name = "%s%s · %d%s" % [hero.name, " and %d more" % (group - 1) if group > 1 else "", hero.level,
        " !" if level_pending else ""]
    if group > 1:
        button.accessibility_description = button.tooltip_text
        var behind := Panel.new()
        behind.name = "MergedArmyCard"
        behind.show_behind_parent = true
        behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
        behind.add_theme_stylebox_override("panel", button.get_theme_stylebox("pressed" if button.button_pressed else "normal"))
        behind.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        behind.offset_left = _u(3.0)
        behind.offset_top = _u(3.0)
        behind.offset_right = _u(3.0)
        behind.offset_bottom = _u(3.0)
        button.add_child(behind)
        var companion := TextureRect.new()
        companion.name = "CompanionPortrait"
        companion.texture = _hero_portrait(army.heroes[1], civilization)
        companion.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        companion.custom_minimum_size = Vector2.ONE * floorf(card_px * 0.46)
        _pin_badge(companion, Control.PRESET_BOTTOM_LEFT)
        button.add_child(companion)
        var count := _badge_text("×%d" % group)
        count.name = "ArmyHeroCount"
        count.add_theme_stylebox_override("normal", _count_badge_style())
        _pin_badge(count, Control.PRESET_BOTTOM_RIGHT)
        button.add_child(count)
    if level_pending:
        var badge := StatusBadge.make("levelup", _u(18.0))
        badge.name = "LevelUpBadge%d" % waiting.front().id
        badge.accessibility_name = tr("Level-up available")
        _pin_badge(badge, Control.PRESET_TOP_RIGHT)
        button.add_child(badge)

func _city_thumbnail(tile: Vector2i) -> Texture2D:
    return ArtAssets.settlement_thumbnail(state, tile)

func _add_city_ribbon_card(tile: Vector2i, reports: Array) -> void:
    var settlement: Dictionary = state.settlement_at(tile)
    var city_name: String = state.settlement_name(settlement)
    var button := _make_adventure_button(city_items, "CityRibbonCard%d_%d" % [tile.x, tile.y], "",
        _ribbon_city_tapped.bind(tile), card_px)
    button.icon = _city_thumbnail(tile)
    button.expand_icon = true
    button.add_theme_constant_override("icon_max_width", int(card_px) - 8)
    button.custom_minimum_size = Vector2(card_px, card_px)
    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.toggle_mode = true
    var current: bool = inspecting_settlement and map_focus_tile == tile
    button.button_pressed = current
    button.set_meta("current_location", current)
    _style_card(button)
    if current:
        button.add_child(_selection_mark())
    button.tooltip_text = city_name
    button.accessibility_name = city_name
    # TAD 31.7: numbers sit in a strip along the bottom, days left then troops ready; an alert that needs a
    # decision is the only badge top-right, visiting heroes stand on the left. The city art keeps the rest.
    var strip := HBoxContainer.new()
    strip.name = "CityStrip"
    strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
    strip.add_theme_constant_override("separation", 0)
    button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
    var cue: Dictionary = CityAlert.describe(state, state.player, settlement, reports)
    var spoken := PackedStringArray()
    if cue.alert != CityAlert.NONE:
        var working: bool = cue.alert == CityAlert.IN_PROGRESS
        var alert: Control = _strip_cell("building", tr("%dd") % cue.days, Color("1d4a80")) if working else StatusBadge.make(CityAlert.GLYPHS[cue.alert], _u(18.0))
        alert.name = "CityAlert%d_%d" % [tile.x, tile.y]
        alert.set_meta("alert", cue.alert)
        alert.accessibility_name = cue.text
        if working:
            strip.add_child(alert)
        else:
            _pin_badge(alert, Control.PRESET_TOP_RIGHT)
            button.add_child(alert)
        spoken.append(cue.text)
    if cue.reserve > 0:
        var troops := _strip_cell("troops", str(cue.reserve), RealmUi.SPENT if cue.full else Color("145050"))
        troops.name = "CityTroops%d_%d" % [tile.x, tile.y]
        troops.set_meta("full", cue.full)
        troops.accessibility_name = tr("%d troops ready to recruit") % cue.reserve + (" · " + tr("Garrison full") if cue.full else "")
        strip.add_child(troops)
        spoken.append(troops.accessibility_name)
    if strip.get_child_count() > 0:
        button.add_theme_constant_override("icon_max_width", int(card_px - _u(13.0)))
        strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
        strip.grow_vertical = Control.GROW_DIRECTION_BEGIN
        button.add_child(strip)
    else:
        strip.queue_free()
    if cue.visitors > 0:
        var visitors := StatusBadge.make("visitor", _u(17.0))
        visitors.name = "CityVisitors%d_%d" % [tile.x, tile.y]
        var count: String = CityAlert.visitor_count_text(cue.visitors)
        visitors.accessibility_name = "%s visiting hero%s" % [count, "" if cue.visitors == 1 else "es"]
        _pin_badge(visitors, Control.PRESET_BOTTOM_LEFT)
        if cue.reserve > 0 or cue.alert == CityAlert.IN_PROGRESS:
            visitors.offset_top -= _u(14.0)
            visitors.offset_bottom -= _u(14.0)
        var number := _badge_text(count)
        number.name = "CityVisitorCount"
        number.add_theme_color_override("font_color", Color("173a6b"))
        number.add_theme_constant_override("outline_size", 0)
        number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        visitors.add_child(number)
        button.add_child(visitors)
        spoken.append(visitors.accessibility_name)
    button.accessibility_description = ". ".join(spoken)
    if not spoken.is_empty():
        button.tooltip_text = "%s\n%s" % [city_name, "\n".join(spoken)]

## One cell of the strip under a city picture: a small sign and its number.
func _strip_cell(glyph: String, text: String, fill: Color) -> PanelContainer:
    var cell := PanelContainer.new()
    cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
    cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var skin := CityUi.box(fill, RealmUi.EDGE, 1, 2, 0.0)
    cell.add_theme_stylebox_override("panel", skin)
    var pair := HBoxContainer.new()
    pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pair.alignment = BoxContainer.ALIGNMENT_CENTER
    pair.add_theme_constant_override("separation", int(_u(0.5)))
    pair.add_child(StatusBadge.make(glyph, _u(8.0)))
    var number := _badge_text(text)
    number.name = "CityStripNumber"
    pair.add_child(number)
    cell.add_child(pair)
    return cell

func _badge_text(text: String) -> Label:
    var label := Label.new()
    label.text = text
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_size_override("font_size", _font(11))
    label.add_theme_color_override("font_color", RealmUi.TEXT)
    label.add_theme_color_override("font_outline_color", RealmUi.PLATE_DOWN)
    label.add_theme_constant_override("outline_size", 5)
    return label

## The round blue-rimmed count shared by troop slots and city cards.
func _count_badge_style() -> StyleBoxFlat:
    var badge_box := StyleBoxFlat.new()
    badge_box.bg_color = Color(RealmUi.PLATE_DOWN, 0.92)
    badge_box.border_color = RealmUi.EDGE
    badge_box.set_border_width_all(maxi(1, int(_u(1.0))))
    badge_box.set_corner_radius_all(int(_u(10.0)))
    badge_box.content_margin_left = _u(3.0)
    badge_box.content_margin_right = _u(3.0)
    badge_box.content_margin_top = 0.0
    badge_box.content_margin_bottom = 0.0
    return badge_box

func _hamburger_icon() -> Texture2D:
    var image := Image.create(24, 24, false, Image.FORMAT_RGBA8)
    for bar_y: int in [5, 11, 17]:
        image.fill_rect(Rect2i(3, bar_y, 18, 3), Color("eef2f7"))
    return ImageTexture.create_from_image(image)

func _allow_scroll_drag_bubbling(content: Control) -> void:
    # Let the ScrollContainer see pointer movement that starts on a card, label or icon.
    content.mouse_filter = Control.MOUSE_FILTER_PASS
    for control: Control in content.find_children("*", "Control", true, false):
        if control.mouse_filter != Control.MOUSE_FILTER_IGNORE:
            control.mouse_filter = Control.MOUSE_FILTER_PASS

func _hero_portrait(hero: Dictionary, civilization: String) -> Texture2D:
    return ArtAssets.hero_portrait(hero, civilization)

func _refresh_contextual_troop_strip() -> void:
    for child: Node in troop_strip_items.get_children():
        troop_strip_items.remove_child(child)
        child.queue_free()
    var army: Dictionary = state.selected_army(state.player) if board.selected else {}
    var settlement_selected := _inspected_friendly_settlement()
    # The ribbon keeps its row and its height whatever is selected, so selection never shifts the map (TAD 31.1).
    troop_strip.visible = true
    troop_strip_scroll.visible = true
    var civilization: String = state.factions[state.player].civilization
    var title_text := "Select a hero"
    var movement_text := ""
    var portrait: Texture2D = null
    var details_name := ""
    var shown_army: Dictionary = {}
    var movement_army: Dictionary = {}
    var selected_hero: Dictionary = {}
    var group := 1
    if settlement_selected:
        var settlement: Dictionary = state.settlement_at(map_focus_tile)
        title_text = state.settlement_name(settlement)
        movement_text = _city_ribbon_status(settlement)
        portrait = _city_thumbnail(map_focus_tile)
        details_name = "Manage %s" % title_text
        # The six slots hold the garrison; visiting heroes are the blue shield on the city's card.
        shown_army = {"troops": settlement.garrison}
    elif not army.is_empty():
        selected_hero = _shown_hero(army)
        carousel_selected_hero_id = selected_hero.get("id", carousel_selected_hero_id)
        group = army.heroes.size()
        title_text = selected_hero.get("name", "")
        var remaining: Dictionary = MovementRing.describe(army)
        movement_text = "%s MP" % (str(int(remaining.mp)) if is_equal_approx(remaining.mp, round(remaining.mp)) else String.num(remaining.mp, 2))
        portrait = ArtAssets.hero_portrait(selected_hero, civilization)
        details_name = "Hero and army details"
        shown_army = army
        movement_army = army
    var figure := Button.new()
    figure.name = "SelectedHeroFigure"
    figure.custom_minimum_size = Vector2.ONE * _u(RIBBON_PORTRAIT_CSS)
    figure.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    figure.focus_mode = Control.FOCUS_ALL
    figure.disabled = details_name.is_empty()
    var hero_number: int = army.heroes.find(selected_hero) + 1 if group > 1 else 1
    figure.accessibility_name = "Next hero, %d of %d shown" % [hero_number, group] if group > 1 \
        else (details_name if not details_name.is_empty() else "No hero selected")
    figure.tooltip_text = ("%s, %s" if settlement_selected else "%s, %s remaining") % [title_text, movement_text.replace("\n", ", ")] if not details_name.is_empty() and not movement_text.is_empty() else figure.accessibility_name
    figure.accessibility_description = figure.tooltip_text
    figure.icon = portrait
    figure.expand_icon = true
    figure.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    figure.add_theme_constant_override("icon_max_width", int(_u(RIBBON_PORTRAIT_CSS)) - 10)
    for style_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
        figure.add_theme_stylebox_override(style_name, _portrait_box(style_name == "focus"))
    figure.pressed.connect(_show_next_hero if group > 1 else _open_selected_details)
    troop_strip_items.add_child(figure)
    if not movement_army.is_empty():
        var ring: Control = MovementRingOverlay.new()
        ring.name = "SharedArmyMovementRing"
        ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        ring.line_width = _u(4.0)
        ring.set_army(movement_army)
        ring.accessibility_name = "Army movement"
        ring.accessibility_description = _shared_movement_accessible_text(movement_army)
        figure.add_child(ring)
    if group > 1:
        var pager := _badge_text(tr("Next %d/%d") % [hero_number, group])
        pager.name = "HeroPager"
        pager.add_theme_stylebox_override("normal", _count_badge_style())
        _pin_badge(pager, Control.PRESET_BOTTOM_RIGHT)
        figure.add_child(pager)
        if not selected_hero.get("level_options", []).is_empty():
            var waiting := StatusBadge.make("levelup", _u(18.0))
            waiting.name = "ShownHeroLevelUp"
            waiting.accessibility_name = tr("Level-up available")
            _pin_badge(waiting, Control.PRESET_TOP_RIGHT)
            figure.add_child(waiting)
    var summary := VBoxContainer.new()
    summary.name = "SelectedHeroSummary"
    summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    summary.add_theme_constant_override("separation", int(_u(3.0)))
    troop_strip_items.add_child(summary)
    var heading := HBoxContainer.new()
    heading.custom_minimum_size.y = _ribbon_heading_height()
    summary.add_child(heading)
    # The name row opens the details too: in a merged army the portrait steps through the heroes instead.
    var name_row := Button.new()
    name_row.name = "RibbonDetails"
    name_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    name_row.focus_mode = Control.FOCUS_NONE
    name_row.disabled = details_name.is_empty()
    name_row.accessibility_name = details_name
    for style_name: String in ["normal", "hover", "pressed", "disabled"]:
        name_row.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
    name_row.pressed.connect(_open_selected_details)
    heading.add_child(name_row)
    var name_parts := HBoxContainer.new()
    name_parts.mouse_filter = Control.MOUSE_FILTER_IGNORE
    name_parts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    name_row.add_child(name_parts)
    var title := Label.new()
    title.name = "SelectedHeroTitle"
    title.text = title_text
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    title.add_theme_font_size_override("font_size", _font(18))
    title.add_theme_color_override("font_color", RealmUi.TEXT)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    name_parts.add_child(title)
    if not movement_army.is_empty():
        _add_ribbon_power(name_parts, title, movement_text,
            shown_army.troops.keys().any(func(troop: String) -> bool: return not ArtAssets.TROOP_ORDER.has(troop)))
    var movement := Label.new()
    movement.name = "SelectedHeroMovement"
    movement.text = movement_text
    # A city shows its status over its income in the space of the hero's movement points; the row height is fixed.
    movement.add_theme_font_size_override("font_size", _font(11 if settlement_selected else 16))
    movement.add_theme_constant_override("line_spacing", -int(_u(2.0)))  # two lines stay inside the fixed heading
    movement.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    movement.add_theme_color_override("font_color", RealmUi.GOLD)
    name_parts.add_child(movement)
    var edge_gap := Control.new()  # keeps "8 MP" off the ribbon frame
    edge_gap.custom_minimum_size.x = _u(8.0)
    edge_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    name_parts.add_child(edge_gap)
    var slots := HBoxContainer.new()
    slots.name = "TroopSlots"
    slots.add_theme_constant_override("separation", int(_u(TROOP_SLOT_GAP_CSS)))
    summary.add_child(slots)
    var stacks: Array = []
    if not shown_army.is_empty():
        var roster: Dictionary = shown_army.troops
        var origins: Dictionary = state.garrison_origins(state.settlement_at(map_focus_tile)) if settlement_selected \
            else state.army_origins(shown_army)
        # Tier order (TAD 36): Spearmen, Archers, Cavalry, Giant Eagles, Ballista Squads, then the special Dragons.
        for troop: String in ArtAssets.TROOP_ORDER:
            if int(roster.get(troop, 0)) > 0:
                var origin := SettlementTroopSlots.dominant_origin(origins.get(troop, {}))
                stacks.append([troop, int(roster[troop]), origin if not origin.is_empty() else civilization])
        # Only an old save can hold a troop type outside the six. It waits on a second page, so nothing is hidden.
        var others: Array = roster.keys().filter(func(troop: String) -> bool:
            return int(roster[troop]) > 0 and not ArtAssets.TROOP_ORDER.has(troop))
        others.sort()
        while not others.is_empty() and stacks.size() < TROOP_SLOTS:
            stacks.append([])
        for troop: String in others:
            stacks.append([troop, int(roster[troop]), civilization])
    var pages := maxi(1, ceili(float(stacks.size()) / TROOP_SLOTS))
    troop_page = troop_page % pages
    if pages > 1:
        heading.add_child(_troop_page_button(pages))
    # Six fixed slots (TAD 31.1): unused ones stay visible as empty recesses so the army's capacity reads at a glance.
    for index in TROOP_SLOTS:
        var place := troop_page * TROOP_SLOTS + index
        slots.add_child(_troop_slot(index, stacks[place] if place < stacks.size() else [], civilization))
    if group > 1 and _ribbon_has_details_button():
        var details := Button.new()
        details.name = "HeroDetails"
        details.text = tr("Details")
        details.accessibility_name = details_name
        details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        RealmUi.style_button(details, false, _font(14))
        details.custom_minimum_size = Vector2(_u(DETAILS_WIDTH_CSS), _u(44.0))
        details.pressed.connect(_open_selected_details)
        troop_strip_items.add_child(details)
    _refresh_unit_popup()

## The army's power beside the hero's name, left out where the name needs the room (#651).
func _add_ribbon_power(parts: HBoxContainer, title: Label, movement_text: String, paged: bool) -> void:
    var power: Dictionary = state.army_power(state.player, state._selected_armies.get(state.player, 0))
    if power.is_empty():
        return
    var label := Label.new()
    label.name = "SelectedArmyPower"
    label.text = tr("Power %d") % power.total
    label.accessibility_name = tr("Army Power %d") % power.total
    label.add_theme_font_size_override("font_size", _font(14))
    label.add_theme_color_override("font_color", RealmUi.TEXT)
    var room := size.x - _u(RIBBON_PORTRAIT_CSS) - _u(88.0 if paged else 44.0)
    var needed := 0.0
    for part: Array in [[title.text, 18], [label.text, 14], [movement_text, 16]]:
        needed += get_theme_default_font().get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, _font(part[1])).x + _u(6.0)
    if needed > room:
        label.free()
        return
    parts.add_child(label)
    var gap := Control.new()
    gap.custom_minimum_size.x = _u(6.0)
    gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parts.add_child(gap)

func _troop_page_button(pages: int) -> Button:
    var button := Button.new()
    button.name = "TroopPage"
    button.text = "%d/%d" % [troop_page + 1, pages]
    button.accessibility_name = "More troops, page %d of %d" % [troop_page + 1, pages]
    button.focus_mode = Control.FOCUS_NONE
    button.custom_minimum_size.x = _u(44.0)
    button.add_theme_font_size_override("font_size", _font(12))
    for style_name: String in ["normal", "hover", "pressed"]:
        button.add_theme_stylebox_override(style_name, _count_badge_style())
    button.pressed.connect(_show_next_troop_page)
    return button

## On a phone held upright the name row is a full touch target: it opens the details of a merged army, where the portrait
## steps through the heroes. Wider screens have a Details button for that and keep the row low (#862).
func _ribbon_heading_height() -> float:
    return _u(27.0 if _ribbon_has_details_button() else 44.0)

func _ribbon_has_details_button() -> bool:
    return size.x > _u(RIBBON_WIDTH_CSS + 40.0)

## Troop slots are full 44 CSS px touch targets; on a screen too narrow for six they share what there is.
func _troop_slot_size() -> Vector2:
    var available := size.x - maxf(_u(RIBBON_PORTRAIT_CSS), 44.0) - _u(5.0 * TROOP_SLOT_GAP_CSS) - 24.0
    return Vector2(clampf(floorf(available / TROOP_SLOTS), 1.0, _u(44.0)), _u(44.0))

## Two short lines: what the city is doing, then its income. Under occupation the current and normal income are separate.
func _city_ribbon_status(settlement: Dictionary) -> String:
    var tile: Vector2i = settlement.tile
    var is_capital: bool = state.factions.values().any(func(faction: Dictionary) -> bool: return faction.capital.tile == tile)
    var kind: String = "Capital" if is_capital else Construction.classification(settlement.buildings)
    if Economy.is_occupied(settlement):
        return "Occupied until day %d\nNow +0 · Normal +%d" % [Economy.resume_day(settlement, state.day), Economy.normal_income(settlement)]
    var doing := "Idle"
    if settlement.has("pending_construction"):
        doing = "Building, %dd left" % maxi(0, int(settlement.pending_construction.completes_day) - state.day)
    elif CityAlert.is_actionable(state, state.player, tile):
        doing = "Can build"
    return "%s · %s\n+%d gold/day" % [kind, doing, Economy.settlement_income(settlement)]

## 1250 reads "1.2k": a count never outgrows its badge. Rounded down, so it never promises troops that are not there.
static func short_count(count: int) -> String:
    if count <= 999:
        return str(count)
    @warning_ignore("integer_division")
    var tenths := count / 100
    @warning_ignore("integer_division")
    var whole := tenths / 10
    return "%dk" % whole if whole >= 10 or tenths % 10 == 0 else "%d.%dk" % [whole, tenths % 10]

func _build_unit_popup() -> void:
    unit_popup = PanelContainer.new()
    unit_popup.name = "RibbonUnitCard"
    unit_popup.z_index = 14
    unit_popup.add_theme_stylebox_override("panel", RealmUi.window_style(12.0))
    unit_popup.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    unit_popup.offset_left = 8.0
    unit_popup.offset_right = -8.0
    unit_popup.offset_top = 6.0
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", int(_u(8.0)))
    unit_popup.add_child(row)
    unit_popup_art = TextureRect.new()
    unit_popup_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    unit_popup_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    row.add_child(unit_popup_art)
    unit_popup_text = Label.new()
    unit_popup_text.name = "RibbonUnitCardText"
    unit_popup_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    unit_popup_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    unit_popup_text.add_theme_color_override("font_color", RealmUi.TEXT)
    row.add_child(unit_popup_text)
    unit_popup_close = Button.new()
    unit_popup_close.name = "RibbonUnitCardClose"
    unit_popup_close.text = "×"
    unit_popup_close.accessibility_name = "Close unit card"
    unit_popup_close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    RealmUi.style_button(unit_popup_close, false, _font(18))
    unit_popup_close.pressed.connect(_close_unit_popup)
    row.add_child(unit_popup_close)
    unit_popup.hide()
    map_shell.add_child(unit_popup)

func _close_unit_popup() -> void:
    unit_popup_troop = ""
    if unit_popup.visible:
        unit_popup.hide()
        _sync_full_map_button()
        _defer_web_semantics_sync()

## The stack card lies over the Full Map button, so the button waits until the card is closed.
func _sync_full_map_button() -> void:
    full_map_button.visible = map_focus_tile != TerrainBoard.NO_FOCUS and not unit_popup.visible and not whole_map_button.visible

## Tapping a troop slot opens that stack's card over the top of the map; tapping it again closes it.
func _troop_slot_tapped(troop: String) -> void:
    if unit_popup.visible and unit_popup_troop == troop:
        _close_unit_popup()
        return
    unit_popup_troop = troop
    _refresh_unit_popup()

## Follows the ribbon: the card updates with the selection and closes when that army or garrison has no such stack.
func _refresh_unit_popup() -> void:
    if unit_popup == null or unit_popup_troop.is_empty():
        return
    var garrisoned := _inspected_friendly_settlement()
    var army: Dictionary = state.selected_army(state.player) if board.selected else {}
    var origins: Dictionary = {}
    if garrisoned:
        var settlement: Dictionary = state.settlement_at(map_focus_tile)
        army = {"troops": settlement.garrison, "heroes": [], "movement_spent": Vector2i(0, 1)}
        origins = state.garrison_origins(settlement)
    elif not army.is_empty():
        origins = state.army_origins(army)
    var lines := PackedStringArray()
    if int(army.get("troops", {}).get(unit_popup_troop, 0)) > 0:
        lines = UnitStats.summary_lines(army, unit_popup_troop, RosterNames.troop_name(unit_popup_troop, ""), garrisoned)
        if lines.is_empty():  # a type only an old save holds has no statistics
            lines.append("%s x%d" % [RosterNames.troop_name(unit_popup_troop, ""), int(army.troops[unit_popup_troop])])
            lines.append(tr("From an older campaign"))
    if lines.is_empty():
        _close_unit_popup()
        return
    var origin: String = SettlementTroopSlots.dominant_origin(origins.get(unit_popup_troop, {}))
    unit_popup_art.texture = SettlementTroopSlots.portrait_for(unit_popup_troop, origin)
    unit_popup_art.custom_minimum_size = Vector2(_u(52.0), _u(64.0))
    unit_popup_close.custom_minimum_size = Vector2.ONE * _u(44.0)
    unit_popup_text.add_theme_font_size_override("font_size", _font(13))
    unit_popup_text.text = "\n".join(lines)
    unit_popup.show()
    _sync_full_map_button()
    _defer_web_semantics_sync()

func _portrait_box(focus: bool) -> StyleBox:
    var box := StyleBoxFlat.new()
    box.set_corner_radius_all(2)
    box.border_color = Color.WHITE if focus else RealmUi.EDGE
    box.set_border_width_all(2)
    box.bg_color = RealmUi.PLATE_DOWN
    box.draw_center = not focus
    return box

func _troop_slot(index: int, stack: Array, civilization: String) -> Control:
    # A filled slot is a button (its card shows the stack's stats); an empty one is only a recess, not a touch target.
    var slot: Control = Control.new() if stack.is_empty() else Button.new()
    slot.name = "TroopSlot%d" % index
    slot.custom_minimum_size = _troop_slot_size()
    slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slot.add_child(_troop_slot_frame())
    if stack.is_empty():
        return slot
    for style_name: String in ["normal", "hover", "pressed", "disabled"]:
        slot.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())
    (slot as Button).pressed.connect(_troop_slot_tapped.bind(stack[0]))
    var picture := TextureRect.new()
    picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    picture.offset_left = 2.0
    picture.offset_top = 2.0
    picture.offset_right = -2.0
    picture.offset_bottom = -2.0
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    picture.texture = ArtAssets.troop_portrait(stack[0], stack[2] if stack.size() > 2 else civilization)
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    slot.add_child(picture)
    if picture.texture == null:
        var troop_label := _badge_text(RosterNames.troop_name(stack[0], ""))
        troop_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        troop_label.clip_text = true
        slot.add_child(troop_label)
    # Count in a round blue-rimmed badge on the lower-right corner (01-map.png), clear of the portrait's subject.
    var badge := PanelContainer.new()
    badge.name = "TroopCountBadge"
    badge.add_theme_stylebox_override("panel", _count_badge_style())
    badge.custom_minimum_size = Vector2.ONE * _u(17.0)
    badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
    badge.offset_right = -_u(1.0)
    badge.offset_bottom = -_u(1.0)
    badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var quantity := Label.new()
    quantity.name = "TroopCount"
    quantity.text = short_count(stack[1])
    quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    quantity.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    quantity.add_theme_font_size_override("font_size", _font(11))
    quantity.add_theme_color_override("font_color", RealmUi.TEXT)
    quantity.mouse_filter = Control.MOUSE_FILTER_IGNORE
    badge.add_child(quantity)
    slot.add_child(badge)
    slot.tooltip_text = "%s x%d" % [RosterNames.troop_name(stack[0], ""), stack[1]]
    slot.accessibility_name = slot.tooltip_text
    return slot

func _troop_slot_frame() -> Panel:
    var frame := Panel.new()
    frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
    frame.show_behind_parent = true
    frame.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE_DOWN, RealmUi.EDGE, 1))
    return frame

func _shared_movement_accessible_text(army: Dictionary) -> String:
    # Read from the army itself: a square can hold several.
    var remaining := 0.0
    var maximum := 0.0
    if not army.is_empty():
        var spent: Vector2i = army.movement_spent
        maximum = Movement.army_allowance(army) / 4.0
        remaining = maximum * (spent.y - spent.x) / spent.y
        if army.has("troop_spent"):
            remaining = Movement.army_remaining(army) / 4.0
    return "Army movement %.2f/%.2f, shared by all stacks" % [remaining, maximum]

## The exchange screen for two of the player's armies on one square or in contact (#660).
func _open_exchange(first_id: int, second_id: int) -> void:
    if tutorial != null or handoff.visible or not state.can_exchange(state.player, first_id, second_id):
        return
    _clear_encounter_preview()
    preview_destination = Vector2i(-1, -1)
    _show_exchange(first_id, second_id, null)

func _show_exchange(army_id: int, with: Variant, opener: Control, hero_id := 0) -> void:
    exchange_opener = opener
    for screen: Control in [troop_panel, settlement_management, board_and_controls]:
        screen.hide()
    exchange_panel.open(state, army_id, with, hero_id)
    _refresh_tutorial()  # only now the screen knows its two sides
    _fit_panels()

## All armies of a city beside its garrison, from the city screen (#661, #888). `hero_id` stands above, 0 for the visitor.
func _open_garrison(gate: Vector2i, hero_id := 0) -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.owner != state.player:
        return
    var army_id: int = state.lane(state.player, hero_id).get("army", 0)
    if army_id == 0:
        army_id = state.visiting_army_id(gate)
    _show_exchange(army_id, gate, settlement_management, hero_id)

func _meet_here() -> void:
    var partners := _exchange_partners()
    if not partners.is_empty():
        _open_exchange(state.army_id_at(state.player, state.selected_army(state.player).tile), partners.front())

## Armies the selected one can trade with now, those on its own square first.
func _exchange_partners() -> Array[int]:
    var ids: Array[int] = []
    var army: Dictionary = state.selected_army(state.player)
    if tutorial != null or not board.selected or army.is_empty():
        return ids
    ids = ExchangePanel.partner_ids(state, state.army_id_at(state.player, army.tile))
    var here: Array[int] = state.companion_army_ids(state.player)
    ids.sort_custom(func(a: int, b: int) -> bool:
        return a < b if here.has(a) == here.has(b) else here.has(a))
    return ids

func _close_exchange() -> void:
    if not exchange_panel.visible:
        return
    exchange_panel.hide()
    var opener := exchange_opener
    exchange_opener = null
    _refresh()
    if opener == settlement_management:
        settlement_management.show()
        settlement_management._refresh()
    else:
        board_and_controls.show()
    _fit_panels()

## A hero sent to another own hero: the exchange opens once battles, rewards and questions are closed, unless the
## player has gone on by then.
func _offer_exchange(army_id: int, tile: Vector2i) -> void:
    if tutorial != null or not state.factions[state.player].armies.has(army_id):
        return
    var campaign: int = state.get_instance_id()
    var seat: int = state.player
    while is_inside_tree() and state.get_instance_id() == campaign and state.player == seat \
            and state.campaign_outcome == GameState.CampaignOutcome.ONGOING and board.selected:
        if level_from_map:  # a level-up question may select another army until it is answered
            await get_tree().process_frame
            continue
        var army: Dictionary = state.selected_army(seat)
        if army.is_empty() or army.tile != tile or state.army_id_at(seat, tile) != army_id:
            return
        var here: Array[int] = state.companion_army_ids(seat)
        if here.is_empty():
            return
        if _map_is_free():
            _open_exchange(army_id, here.front())
            return
        await get_tree().process_frame

func _close_troops() -> void:
    troop_panel.hide()
    if kingdom_detail:
        kingdom_detail = false
        kingdom_overview.open(state)
        return
    _refresh()
    board_and_controls.show()

func _open_neutral_recruitment() -> void:
    var site: Dictionary = state.neutral_recruitment_site(state.player)
    if site.is_empty():
        return
    recruiting_at_neutral = true
    board_and_controls.hide()
    recruitment_panel.open(state, state.selected_army(state.player).tile, site.name)
    _defer_web_semantics_sync()

func _close_recruitment() -> void:
    recruitment_panel.hide()
    recruiting_at_neutral = false
    _refresh()
    board_and_controls.show()
    _defer_web_semantics_sync()

func _open_level_up(hero_id: int = 0) -> void:
    var heroes: Array[Dictionary] = state.level_up_heroes(state.player)
    if heroes.is_empty():
        return
    troop_panel.hide()
    for hero: Dictionary in heroes:
        level_asked[hero.id] = hero.level
    var wide := _reward_width(320)
    if hero_id == 0 and heroes.size() > 1:
        _show_reward(tr("Choose a hero to level up"))
        _picture_reward(HeroPresentation.portrait(heroes.front(), state.factions[state.player].civilization))
        if not level_news.is_empty():
            _add_level_line(level_news)
        for hero: Dictionary in heroes:
            _add_reward_choice(hero.name, _open_level_up.bind(hero.id))
    else:
        var hero: Dictionary = heroes.front()
        for candidate: Dictionary in heroes:
            if candidate.id == hero_id:
                hero = candidate
                break
        var rank: Dictionary = HeroPresentation.next_rank(hero)
        var small := size.y < _u(600)
        # On its side a phone has no height for three lines and tall buttons.
        var lying := UiStyle.room(self).x > UiStyle.room(self).y and CityUi.shallow(self)
        var line_break := " " if lying else "\n"
        var news := tr("reaches Level %d") % (hero.level + 1)
        if not rank.is_empty():
            news += line_break + tr("and becomes %s") % tr(rank.title)
        _show_reward(hero.name + line_break + news)
        _picture_reward(HeroPresentation.portrait(hero, state.factions[state.player].civilization), 150 if guided == null else 84)
        if small and (guided != null or not rank.is_empty()):
            reward_picture.hide()  # the smallest phone also has to show the lesson card, or what the rank gives
        if not level_news.is_empty():
            _add_level_line(level_news)
        if not rank.is_empty():
            _add_level_line(tr("%s: %s") % [tr(rank.title), tr(rank.description)])
        # Three choices under each other are higher than a phone held sideways, so there they stand side by side (#712).
        var row: HBoxContainer = null
        if lying:
            wide = _reward_width(600)
            row = HBoxContainer.new()
            row.add_theme_constant_override("separation", 8)
            reward_choices.add_child(row)
        for option: String in hero.level_options:
            var change: Dictionary = HeroPresentation.improvement(hero, option)
            var effect := HeroPresentation.improvement_effect(hero, option, state.selected_army(state.player).heroes)
            var choice := _add_reward_choice("%s\n%s" % [tr("%s: %s to %s") % [tr(change.name), change.before, change.after], effect],
                _choose_level_up.bind(hero.id, hero.level + 1, option), row)
            choice.name = "LevelOption%d" % hero.level_options.find(option)
            RealmUi.style_button(choice, false, _font(17 if small else 19))
            var beside: int = hero.level_options.size() if lying else 1
            choice.custom_minimum_size = Vector2(floorf((wide - 8.0 * (beside - 1)) / beside), _u(50.0 if lying else 56.0 if small else 68.0))
            choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # the smallest phone needs a third line
    if hero_id == 0 and heroes.size() > 1:
        for button: Button in reward_choices.find_children("*", "Button", true, false):
            RealmUi.style_button(button, false, _font(19))
            button.custom_minimum_size = Vector2(wide, _u(52))
    var back := _add_reward_choice(tr("Decide Later"), _close_level_up)
    RealmUi.style_button(back, false, _font(17))
    back.custom_minimum_size = Vector2(wide, _u(48))

## A hero with enough experience is asked about at once: as soon as the report, reward or question that brought it has
## closed. "Decide Later" is remembered for that level until the campaign is loaded again; Level Up stays on the hero screen.
var level_asked := {}
var level_campaign := 0
var level_waiting := false
var level_news := ""  # what the hero just gained, repeated in the question that takes the gain card's place
var level_from_map := false
var level_return_army := 0
var level_return_selected := false

func _check_level_up() -> void:
    if level_campaign != state.get_instance_id():
        level_campaign = state.get_instance_id()
        level_asked.clear()
        level_from_map = false
    if tutorial or guided != null or state.is_computer_turn() or level_waiting or _unasked_level_army() == 0:
        return
    level_waiting = true
    _offer_level_up.call_deferred()

## The player's army with a hero nobody was asked about yet, the selected one first; 0 for none.
func _unasked_level_army() -> int:
    var armies: Dictionary = state.factions[state.player].armies
    var ids: Array = armies.keys()
    var chosen: Dictionary = state.selected_army(state.player)
    if not chosen.is_empty():
        var chosen_id: int = state.army_id_at(state.player, chosen.tile)
        ids.erase(chosen_id)
        ids.push_front(chosen_id)
    for army_id: int in ids:
        for hero: Dictionary in armies.get(army_id, {}).get("heroes", []):
            if not hero.get("level_options", []).is_empty() and level_asked.get(hero.id, 0) != hero.level:
                return army_id
    return 0

func _offer_level_up() -> void:
    while is_inside_tree() and not tutorial and guided == null and not state.is_computer_turn() and state.campaign_outcome == GameState.CampaignOutcome.ONGOING \
            and level_campaign == state.get_instance_id():
        var army_id := _unasked_level_army()
        if army_id == 0:
            break
        if _map_is_free() and not crown_question_waiting:  # a campaign that can be won now is asked about first
            _show_gold_found()  # the question repeats what the hero just gained
            var chosen: Dictionary = state.selected_army(state.player)
            level_return_army = state.army_id_at(state.player, chosen.tile) if not chosen.is_empty() else 0
            level_return_selected = board.selected
            if state.select_army(state.player, army_id):
                level_from_map = true
                var gained := GainNotice.current(map_shell)
                level_news = gained.news() if gained != null and state.level_up_heroes(state.player).any(func(hero: Dictionary) -> bool:
                    return gained.says(hero.name)) else ""
                GainNotice.dismiss(map_shell)
                _open_level_up()
                level_news = ""
            break
        await get_tree().process_frame
    level_waiting = false

func _add_level_line(text: String) -> void:
    var line := Label.new()
    line.text = text
    line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    line.add_theme_font_size_override("font_size", _font(16))
    reward_choices.add_child(line)

func _choose_level_up(hero_id: int, target_level: int, attribute: String) -> void:
    if state.level_up_hero(state.player, hero_id, target_level, attribute):
        if state.level_up_heroes(state.player).is_empty():
            _close_level_up()
        else:
            _open_level_up()

func _close_level_up() -> void:
    if level_from_map:
        level_from_map = false
        if level_return_army != 0 and state.factions[state.player].armies.has(level_return_army):
            state.select_army(state.player, level_return_army)
        board.selected = level_return_selected
        _close_reward()
        return
    reward_panel.hide()
    menu_backdrop.hide()
    _fit_panels()
    troop_panel.open(state)

func _crown_forged() -> void:
    troop_panel.hide()
    kingdom_detail = false
    board_and_controls.show()
    _refresh()

func _open_kingdom() -> void:
    board_and_controls.hide()
    kingdom_overview.open(state)

func _open_report_history() -> void:
    if not board_and_controls.visible or handoff.visible:
        return
    var records: Array = state.report_history(state.player, handoff.visible)
    board_and_controls.hide()
    _show_quiet_backdrop()
    # The player's cities, and places named in their own records, also after they changed hands.
    var places := {}
    for own: Dictionary in state.owned_settlements(state.player):
        places[own.tile] = state.settlement_name(own)
    for record: Dictionary in records:
        for tile: Vector2i in record.payload.get("settlements", {}).keys() + [record.payload.get("tile", TerrainBoard.NO_FOCUS)]:
            var settlement: Dictionary = state.settlement_at(tile)
            if not settlement.is_empty():
                places[tile] = state.settlement_name(settlement)
    for event: Dictionary in state.eliminations(state.player, handoff.visible):
        var index := records.size()
        while index > 0:
            var prior: Dictionary = records[index - 1]
            var payload: Dictionary = prior.payload
            if payload.get("day", payload.get("turn", Vector2i.ZERO).y) <= event.day:
                break
            index -= 1
        records.insert(index, {"kind": "fall", "text": _proclamation(event), "payload": {"day": event.day}})
    var factions := {}
    for faction_id: int in state.factions:
        factions[faction_id] = state.faction_label(faction_id)
    report_history.open(records, state.player, places, factions)
    _sync_web_semantics()

func _close_report_history() -> void:
    menu_backdrop.hide()
    board_and_controls.show()
    _sync_web_semantics()

func _history_sighting_location(tile: Vector2i) -> void:
    report_history.hide()
    _close_report_history()
    map_focus_tile = tile
    inspecting_settlement = false
    board.focus_region(tile, true)
    _refresh()

func _close_kingdom() -> void:
    kingdom_overview.hide()
    _refresh()
    board_and_controls.show()
    _sync_web_semantics()

func _show_settlement_management(tile: Vector2i, return_to_kingdom: bool, tab := 0) -> void:
    kingdom_detail = return_to_kingdom
    city_from_hero = false
    _last_tap_key = ""  # a tap after leaving the city is never the second one of a tap before it
    kingdom_overview.hide()
    # The city takes the whole screen from every route, including notices that first bring the map back (TAD 32.1).
    board_and_controls.hide()
    settlement_management.attach_roster_carousel(carousel_scroll)
    carousel_scroll.show()
    state.acknowledge_settlement_notices(tile)
    _city_opened = tile
    settlement_management.name_way_back(return_to_kingdom)
    settlement_management.open(state, tile, tab)
    _sync_web_semantics()

## The city the selected hero stands in; its header button leads back to the hero, whose Done still leads where it did.
func _open_city_from_hero() -> void:
    var city: Dictionary = state.managed_settlement(state.player)
    if city.is_empty():
        return
    var from_report := kingdom_detail
    troop_panel.hide()
    _show_settlement_management(city.tile, false)
    kingdom_detail = from_report
    city_from_hero = true
    settlement_management.name_way_back(false, true)

func _manage_settlement_from_kingdom(tile: Vector2i) -> void:
    _show_settlement_management(tile, true)

func _close_settlement_management() -> void:
    settlement_management.hide()
    settlement_management.detach_roster_carousel()
    if carousel_scroll.get_parent() != map_shell:
        var previous_parent := carousel_scroll.get_parent()
        if previous_parent != null:
            previous_parent.remove_child(carousel_scroll)
        map_shell.add_child(carousel_scroll)
        carousel_scroll.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
        carousel_scroll.offset_left = 8.0
        carousel_scroll.offset_right = -8.0
        carousel_scroll.custom_minimum_size = Vector2.ZERO
        carousel_scroll.hide()
        _resize_board()
    _refresh()
    # The header button names where it leads: the hero screen or the Kingdom Report when the city was opened there, else the map (TAD 31.3).
    if city_from_hero:
        city_from_hero = false
        troop_panel.open(state)
    elif kingdom_detail:
        kingdom_detail = false
        kingdom_overview.open_settlement(state, settlement_management.gate)
    else:
        board_and_controls.show()
        if settlement_management.gate != _city_opened and state.actions.status(state, state.player, "").blocked == "":
            _focus_settlement_from_carousel(settlement_management.gate)  # the city shown last is the selected one
    _sync_web_semantics()

func _recruit_from_kingdom(tile: Vector2i) -> void:
    _show_settlement_management(tile, true, SettlementManagement.TAB_RECRUIT)

func _garrison_from_kingdom(tile: Vector2i) -> void:
    _show_settlement_management(tile, true)
    _open_garrison(tile)

func _build_from_kingdom(capital: Dictionary) -> void:
    _show_settlement_management(capital.tile, true, SettlementManagement.TAB_BUILD)

func _tavern_from_kingdom(tile: Vector2i) -> void:
    _show_settlement_management(tile, true, SettlementManagement.TAB_TAVERN)

func _select_from_kingdom(army_id: int) -> void:
    preview_destination = Vector2i(-1, -1)
    if (state.select_army(state.player, army_id) if tutorial else state.actions.select(state, state.player, army_id)):
        board.selected = true
        focus_selected_army = true
        map_focus_tile = TerrainBoard.NO_FOCUS
        board.focus_region(state.selected_army(state.player).tile, true)
        _close_kingdom()
    elif not tutorial:
        _focus_queue_requirement()

func _manage_from_kingdom(army_id: int) -> void:
    preview_destination = Vector2i(-1, -1)
    var selected: bool = state.select_army(state.player, army_id) if tutorial \
        else state.actions.select(state, state.player, army_id)
    if not selected:
        if not tutorial:
            _focus_queue_requirement()
        return
    board.selected = true
    focus_selected_army = true
    map_focus_tile = TerrainBoard.NO_FOCUS
    board.focus_region(state.selected_army(state.player).tile, true)
    kingdom_detail = true
    kingdom_overview.hide()
    troop_panel.open(state)

func _focus_queue_requirement() -> void:
    var status: Dictionary = state.actions.status(state, state.player, "")
    if status.required is int and state.actions.select(state, state.player, status.required, ""):
        kingdom_overview.hide()
        board_and_controls.show()
        _focus_queue_army(status.required)
        _refresh(tr("Resolve the pending decision before navigating."))

func _focus_queue_army(army_id: int) -> void:
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty():
        return
    _clear_encounter_preview()
    map_focus_tile = TerrainBoard.NO_FOCUS
    inspecting_settlement = false
    board.selected = true
    focus_selected_army = true
    board.focus_region(army.tile, true)

func _inspected_friendly_settlement() -> bool:
    return inspecting_settlement and map_focus_tile != TerrainBoard.NO_FOCUS \
        and state.tile_visibility(state.player, map_focus_tile) == GameState.Visibility.VISIBLE \
        and state.settlement_at(map_focus_tile).get("owner") == state.player

func _navigate_queue(command: String) -> void:
    if tutorial or not board_and_controls.visible:
        return
    var before: Dictionary = state.actions.status(state, state.player, "")
    if before.blocked.is_empty() and not before.entries.any(func(key):
            return (key is int) == (command == "next_hero")):
        _refresh(tr("No available actions of that type."))
        return
    var result: Dictionary = state.actions.navigate(state, state.player, command, "")
    if not result.blocked.is_empty():
        _focus_queue_requirement()
        return
    _present_queue_focus(result.focus)

func _finish_queue_action(command: String) -> void:
    if tutorial or not board_and_controls.visible:
        return
    var before: Dictionary = state.actions.status(state, state.player, "")
    if not before.blocked.is_empty():
        _focus_queue_requirement()
        return
    var visible_focus := false
    if before.focus is int and board.selected and map_focus_tile == TerrainBoard.NO_FOCUS:
        var army: Dictionary = state.selected_army(state.player)
        visible_focus = not army.is_empty() and state.army_id_at(state.player, army.tile) == before.focus
    elif before.focus is Vector2i:
        visible_focus = _inspected_friendly_settlement() and map_focus_tile == before.focus
    if not visible_focus:
        _refresh(tr("Select a hero or city first."))
        return
    var result: Dictionary = state.actions.navigate(state, state.player, command, "")
    _present_queue_focus(result.focus)

func _present_queue_focus(focus: Variant) -> void:
    if focus is int:
        _focus_queue_army(focus)
    elif focus is Vector2i:
        _clear_selection()
        map_focus_tile = focus
        inspecting_settlement = true
        board.focus_region(focus, true)
    else:
        _clear_selection()
    _refresh()

func _center_from_kingdom(tile: Vector2i) -> void:
    map_focus_tile = tile
    _close_kingdom()

func _show_full_map() -> void:
    map_focus_tile = TerrainBoard.NO_FOCUS
    inspecting_settlement = false
    focus_selected_army = false
    board.focus_region(TerrainBoard.NO_FOCUS, true)
    _refresh()

## Joins the selected army with another one on its square. The other army keeps its number and is selected afterwards.
func _merge_here() -> void:
    if handoff.visible or _reorganizing_blocked():
        return
    var companions: Array[int] = state.companion_army_ids(state.player)
    if companions.is_empty():
        return
    var source_id: int = state.army_id_at(state.player, state.selected_army(state.player).tile)
    # With several armies here, join the first one that can take this one in; otherwise explain the first refusal.
    var target_id := companions[0]
    for id in companions:
        if state.preview_merge(state.player, source_id, id).available:
            target_id = id
            break
    var result: Dictionary = state.merge(state.player, source_id, target_id,
        state.preview_merge(state.player, source_id, target_id))
    if not result.get("success", false):
        _refuse_reorganizing(_formation_failure(true, str(result.get("reason", "unavailable"))))
        return
    if not tutorial:
        state.actions.select(state, state.player, target_id, "")
    _finish_reorganizing(target_id, "Armies merged.")

func _begin_split() -> void:
    troop_panel.hide()
    var actor: int = state.player
    var source: Dictionary = state.selected_army(actor)
    split_panel.open(source, state.factions[actor].civilization)

func _cancel_split_setup() -> void:
    split_panel.hide()
    troop_panel.open(state)

## The chosen heroes form their own army with their own troops on the same square; the exchange screen then lets the
## player adjust the shares. The army that stays remains selected.
func _split_here(hero_ids: Array) -> void:
    if _reorganizing_blocked():
        split_panel.hide()
        return
    var source: Dictionary = state.selected_army(state.player)
    var source_id: int = state.army_id_at(state.player, source.tile)
    var shares: Dictionary = state.own_split(state.player, source_id, hero_ids, source.tile)
    var result: Dictionary = shares
    if shares.available:
        var batches: Dictionary = TroopRoster.select_counts(state.army_origins(source), shares.departing_troops)
        result = state.split(state.player, source_id, hero_ids, batches, source.tile,
            state.preview_split(state.player, source_id, hero_ids, batches, source.tile))
    if not result.get("success", false):
        split_panel.refuse(_formation_failure(false, str(result.get("reason", "unavailable"))))
        return
    split_panel.hide()
    _finish_reorganizing(source_id, "Army split.")
    _open_exchange(source_id, result.new_army_id)

func _reorganizing_blocked() -> bool:
    if tutorial:
        return false
    var status: Dictionary = state.actions.status(state, state.player, "")
    if status.blocked.is_empty():
        return false
    if status.required is int:
        kingdom_detail = false
        _close_troops()
        _focus_queue_requirement()
    else:
        _refuse_reorganizing(tr("Resolve the pending decision before reorganizing."))
    return true

func _finish_reorganizing(army_id: int, message: String) -> void:
    _clear_encounter_preview()
    kingdom_detail = false
    board.selected = true
    _close_troops()
    _refresh(message)

func _refuse_reorganizing(message: String) -> void:
    if troop_panel.visible:
        troop_panel.feedback.text = message
    else:
        board_and_controls.show()
        _refresh(message)

func _formation_failure(merged: bool, reason: String) -> String:
    var action := "merge" if merged else "split"
    var explanations := {
        "hero_limit": "an army holds at most %d heroes" % GameState.ARMY_HERO_LIMIT,
        "capacity": "the troops together need more leadership",
        "terrain": "the resulting army cannot occupy that tile",
        "hero_selection": "choose who goes and leave at least one hero behind",
        "state_changed": "the army changed; review the action and try again",
        "mandatory_decision": "resolve the pending decision before reorganizing",
    }
    return "Cannot %s: %s." % [action, explanations.get(reason, "the action is unavailable")]

func _version_text() -> String:
    var commit := _build_commit()
    return tr("Version %s · %s") % [ProjectSettings.get_setting("application/config/version"),
        commit if commit == LOCAL_BUILD else tr("Build %s") % commit]

func _build_commit() -> String:
    if FileAccess.file_exists("res://build_commit.txt"):
        return FileAccess.get_file_as_string("res://build_commit.txt").strip_edges().substr(0, 12)
    return LOCAL_BUILD

func _end_turn() -> void:
    if enemy_turn_running:
        return
    if not board_and_controls.visible or handoff.visible or battle_report.visible or reward_panel.visible or campaign_setup.visible or excavation_panel.visible \
            or campaign_introduction.visible or start_menu.visible or confirm_dialog.visible or _open_dialog() != null or BlockingWindow.front() != null:
        return
    if tutorial:
        if not state.end_turn(state.player):
            return
        var before: int = state.factions[1].gold
        state.end_turn(2)
        _clear_selection()
        _accept_handoff()
        move_hint.text = tr("Your turn begins. Income: %d gold.") % (state.factions[1].gold - before)
        return
    _request_queue_end(false)

func _request_queue_end(confirmed: bool) -> void:
    var scope: Vector2i = state.turn_scope()
    if confirmed:
        if pending_end_turn_state != state or pending_end_turn_scope == Vector2i(-1, -1):
            return
        scope = pending_end_turn_scope
        pending_end_turn_scope = Vector2i(-1, -1)
        pending_end_turn_state = null
    var outgoing: int = state.player
    var view := board.camera_snapshot()
    var result: Dictionary = state.actions.request_end_for_turn(state, scope, confirmed, "")
    if result.ended:
        if guided == null:
            seat_views[outgoing] = view
        if guided != null:  # the lesson's rival does nothing on its turn
            state.end_turn(state.player)
            _clear_selection()
            _accept_handoff()
            return
        _checkpoint_turn()
        _begin_handoff()
    elif result.blocked == "stale_turn":
        return
    elif not result.blocked.is_empty():
        _focus_queue_requirement()
    elif result.warning:
        pending_end_turn_scope = scope
        pending_end_turn_state = state
        _show_end_turn_warning(result)

func _show_end_turn_warning(result: Dictionary) -> void:
    _show_reward(tr("Before you end the turn"))
    # Only decisions that would be lost are listed (TAD 28.6); optional advice never blocks.
    var blocking: Array = result.get("blocking", result.entries)
    var reasons: Dictionary = result.get("reasons", {})
    var frame := PanelContainer.new()
    frame.name = "UnfinishedFrame"
    frame.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE_DOWN, RealmUi.EDGE, 1, 14.0))
    frame.custom_minimum_size.x = _u(300)
    reward_choices.add_child(frame)
    var list := Label.new()
    list.name = "UnfinishedActions"
    list.add_theme_font_size_override("font_size", _font(15))
    list.add_theme_color_override("font_color", RealmUi.TEXT)
    list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    # A long list scrolls inside the page, so the buttons below always stay on the screen.
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.add_child(list)
    frame.add_child(scroll)
    var tallest := UiStyle.room(self).y * 0.42
    if guided_bar.visible:  # the lesson's card needs its place below the buttons
        tallest = clampf(UiStyle.room(self).y - maxf(guided_bar.size.y, _u(120)) - _u(316), _u(80), tallest)
    var fit := func() -> void: scroll.custom_minimum_size.y = minf(list.get_minimum_size().y, tallest)
    list.minimum_size_changed.connect(fit)
    list.resized.connect(fit)
    var first_entry: Variant = null
    var first_name := ""
    var lines := PackedStringArray()
    for entry in blocking:
        var heading := ""
        var who := ""
        if entry is int:
            var army: Dictionary = state.factions[state.player].armies.get(entry, {})
            var heroes: Array = army.get("heroes", [])
            who = str(heroes[0].get("name", tr("Army"))) if not heroes.is_empty() else tr("Army")
            if first_entry == null and not heroes.is_empty():
                _picture_reward(HeroPresentation.portrait(heroes[0], state.factions[state.player].civilization), 64)
            heading = tr("Hero: %s") % who
        elif entry is Vector2i:
            who = state.settlement_name(state.settlement_at(entry))
            if first_entry == null:
                _picture_reward(_city_thumbnail(entry), 64)
            heading = tr("City: %s") % who
        if first_entry == null:
            first_entry = entry
            first_name = who
        lines.append("%s\n%s" % [heading, "; ".join(PackedStringArray(reasons.get(entry, [])))])
    var tall := UiStyle.room(self).y > UiStyle.room(self).x
    list.text = ("\n\n" if tall else "\n").join(lines)
    var actions: BoxContainer = null
    if not tall:  # a wide screen is short: the buttons stand side by side
        frame.custom_minimum_size.x = _u(560)
        actions = HBoxContainer.new()
        reward_choices.add_child(actions)
    if first_entry != null:
        var go := _add_reward_choice(tr("Go to %s") % first_name, _go_to_unfinished.bind(first_entry), actions)
        go.name = "EndTurnGo"
    var cancel := _add_reward_choice(tr("Continue playing"), _close_reward, actions)
    cancel.name = "EndTurnCancel"
    var confirm := _add_reward_choice(tr("End Turn"), _confirm_queue_end, actions)
    confirm.name = "EndTurnConfirm"
    RealmUi.style_button(confirm, true, _font(16))
    if actions != null:
        for button: Button in actions.get_children():
            button.custom_minimum_size.x = 0
            button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _go_to_unfinished(entry: Variant) -> void:
    reward_panel.hide()
    menu_backdrop.hide()
    pending_end_turn_scope = Vector2i(-1, -1)
    pending_end_turn_state = null
    board_and_controls.show()
    if entry is int:
        if state.actions.select(state, state.player, entry, ""):
            _focus_queue_army(entry)
        _refresh()
    elif entry is Vector2i:
        _show_settlement_management(entry, false)

func _confirm_queue_end() -> void:
    if pending_end_turn_state != state or pending_end_turn_scope == Vector2i(-1, -1) \
            or pending_end_turn_scope != state.turn_scope():
        return
    reward_panel.hide()
    menu_backdrop.hide()
    board_and_controls.show()
    _request_queue_end(true)

## The people still in the campaign. When one of two players has fallen, the other plays on as a lone player.
func _human_seats() -> Array:
    var humans: Array = state.factions.keys().filter(func(seat: int) -> bool: return not state.ai_difficulties.has(seat))
    var standing := humans.filter(func(seat: int) -> bool: return state._faction_survives(seat))
    return humans if standing.is_empty() else standing

func _sole_human_seat() -> bool:
    return _human_seats().size() == 1

func _hot_seat() -> bool:
    return state.factions.size() - state.ai_difficulties.size() > 1

var device_seat := 0  # the player who last had the map on this device; 0 when nobody has yet
var read_turn := Vector2i(-1, -1)  # the turn that was resumed after its report had been read

## There are people in this campaign and all their kingdoms have fallen.
func _all_fallen() -> bool:
    return state.ai_difficulties.size() < state.factions.size() and not _human_seats().any(state._faction_survives)

## One human against computer seats has nobody to hide the map from, so the pass-the-device screen is skipped. A player
## who falls while holding the device still hands it over once.
func _plays_alone() -> bool:
    return _sole_human_seat() and (device_seat == _human_faction() or (device_seat == 0 and not _hot_seat()))

## Every human player has fallen and computer rivals fight on: nobody here has a turn any more, so the campaign ends.
func _show_all_fallen() -> void:
    handoff.hide()
    _hide_enemy_banner()
    _show_reward(tr("Defeat"))
    var story := CityUi.label(tr("Your kingdoms have fallen. Your rivals fight on without you.") if _hot_seat()
        else tr("Your kingdom has fallen. Your rivals fight on without you."), _font(17))
    story.name = "AllFallen"
    story.set_meta("public_fall", true)  # screen readers in the browser get it too
    story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story.custom_minimum_size.x = _reward_width(280)
    reward_choices.add_child(story)
    var leave := _add_reward_choice(tr("Main Menu"), _open_main_menu)
    leave.name = "MainMenuAfterFall"
    leave.grab_focus()

func _begin_handoff() -> void:
    _located_obelisk = TerrainBoard.NO_FOCUS
    _forget_gains()
    preview_destination = Vector2i(-1, -1)
    if state.campaign_outcome != GameState.CampaignOutcome.ONGOING:
        # The turn change itself can end the campaign, for example with the last relic dug up: nobody plays on.
        handoff.hide()
        _show_finished_campaign()
        return
    if state.is_computer_turn() and _all_fallen():
        _show_all_fallen()
        return
    if not state.is_computer_turn() and state.campaign_outcome == GameState.CampaignOutcome.ONGOING \
            and _plays_alone() and not state.ai_difficulties.is_empty():
        _clear_selection()
        _accept_handoff()
        if opening_rival_turn:
            # The rival opened; the player has done nothing yet, so there is no progress of theirs to lose.
            opening_rival_turn = false
            _mark_progress()
        return
    if state.is_computer_turn() and _plays_alone():
        _run_visible_computer_turn()
        return
    _show_handoff()
    if state.is_computer_turn():
        handoff_label.text = "Computer playing as the %s" % state.faction_label(state.player)
        ready_button.hide()
        handoff_save.hide()
        _run_computer_turn.call_deferred()
    elif opening_rival_turn:
        opening_rival_turn = false
        _mark_progress()

var enemy_overlay: BlockingWindow
var enemy_banner: Label
const ENEMY_CUE_LIMIT := 14
var enemy_turn_running := false

func _human_faction() -> int:
    var humans := _human_seats()
    return 0 if humans.is_empty() else humans.front()

func _show_enemy_banner(text: String) -> void:
    if enemy_overlay == null:
        enemy_overlay = BlockingWindow.new()  # no commands while the rival is acting
        enemy_overlay.name = "EnemyTurnOverlay"
        enemy_overlay.closes_outside = false
        enemy_overlay.can_leave = false
        enemy_overlay.get_node("Shade").hide()  # the player watches the map
        var panel := PanelContainer.new()
        panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
        panel.grow_horizontal = Control.GROW_DIRECTION_BOTH  # the words come later and widen it to both sides
        panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
        panel.add_theme_stylebox_override("panel", RealmUi.window_style(10.0))
        enemy_banner = Label.new()
        enemy_banner.name = "EnemyTurnBanner"
        enemy_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        enemy_banner.add_theme_color_override("font_color", RealmUi.GOLD)
        enemy_banner.accessibility_live = AccessibilityServer.LIVE_POLITE
        panel.add_child(enemy_banner)
        enemy_overlay.frame = panel
        enemy_overlay.add_child(panel)
        add_child(enemy_overlay)
    enemy_banner.add_theme_font_size_override("font_size", _font(15))
    enemy_banner.text = text
    enemy_overlay.show()
    _defer_web_semantics_sync()

func _hide_enemy_banner() -> void:
    if enemy_overlay != null:
        enemy_overlay.hide()
    board.enemy_cues = []
    board.queue_redraw()

## One human against the computer: the rival's turn plays without a pass-the-device screen. The turn itself is
## decided at once by the same rules as the human's; what the human watches is only what was in sight at the time.
func _run_visible_computer_turn() -> void:
    if not state.is_computer_turn():
        return
    var human := _human_faction()
    var rival_name: String = state.faction_label(state.player)
    var several: bool = state.ai_difficulties.size() > 1
    var current_day: int = state.day
    _clear_selection()
    handoff.hide()
    var cues: Array = []
    var watcher := func(kind: String, data: Dictionary) -> void:
        # Only what the human can see now: the destination (or struck tile) must be in sight. An army that walks
        # into fog, or a strike on a hidden tile, shows nothing; one that walks into sight shows only its arrival.
        var landing: Vector2i = data.tile if kind == "attack" else data.to
        if state.tile_visibility(human, landing) != GameState.Visibility.VISIBLE or cues.size() >= ENEMY_CUE_LIMIT:
            return
        var origin: Vector2i = data.from if state.tile_visibility(human, data.from) == GameState.Visibility.VISIBLE else landing
        cues.append({"kind": kind, "from": origin, "to": landing, "color": state.faction_color(state.player), "name": state.faction_label(state.player)})
    # One pass round the seats at most, and no further than the fall of the last human player.
    for _seat in range(state.factions.size()):
        if not state.is_computer_turn():
            break
        ComputerOpponent.play_turn(state, watcher)
        if _all_fallen():
            break
    _checkpoint_turn()
    if state.campaign_outcome != GameState.CampaignOutcome.ONGOING:
        _show_finished_campaign()
        return
    if state.is_computer_turn() and _all_fallen():
        _show_all_fallen()  # before the board is drawn: it would show the rival's view
        return
    enemy_turn_running = true
    if opening_rival_turn:
        _focus_campaign_region()
    menu_backdrop.hide()
    board_and_controls.show()
    _refresh("")
    _show_enemy_banner("Your rivals · Day %d\nThey are deciding their moves…" % current_day if several
        else "%s · Day %d\nThe enemy is deciding its moves…" % [rival_name, current_day])
    await get_tree().create_timer(0.2 if ReducedMotion.enabled() else 0.7).timeout
    var delay := 0.2 if ReducedMotion.enabled() else 0.6
    var shown: Array = []
    for cue: Dictionary in cues.slice(0, ENEMY_CUE_LIMIT):
        shown.append(cue)
        board.enemy_cues = shown
        board.follow_region(cue.to)
        board.queue_redraw()
        enemy_banner.text = "%s attacks!" % cue.name if cue.kind == "attack" else "%s army on the move" % cue.name
        await get_tree().create_timer(delay).timeout
    if cues.is_empty():
        enemy_banner.text = "Your rivals keep out of sight…" if several else "The enemy keeps out of sight…"
        await get_tree().create_timer(delay).timeout
    _hide_enemy_banner()
    enemy_turn_running = false
    _begin_handoff()

func _run_computer_turn() -> void:
    await get_tree().process_frame
    if not state.is_computer_turn():
        return
    ComputerOpponent.play_turn(state)
    _checkpoint_turn()
    if state.campaign_outcome == GameState.CampaignOutcome.ONGOING:
        _begin_handoff()
    else:
        handoff.hide()
        _show_finished_campaign()

func _show_handoff() -> void:
    if reward_choices.has_node("PublicNews") and reward_choices.has_node("BackToMap"):
        reward_panel.hide()
        CityUi.clear(reward_choices)
    report_history.hide()
    watchtower_shell.hide()
    watchtower_panel.present({}, 0)
    board_and_controls.hide()
    board.focus_region(TerrainBoard.NO_FOCUS, true)
    _clear_selection()
    focus_selected_army = true  # the next player starts at their own army
    _show_quiet_backdrop()
    handoff_save.text = tr("Save Campaign")
    handoff_feedback.hide()
    handoff_label.text = "Pass to the %s
Day %d" % [state.faction_label(state.player), state.day]
    handoff.show()
    handoff_save.show()
    ready_button.show()
    ready_button.grab_focus()
    _defer_web_semantics_sync()

func _accept_handoff() -> void:
    if state.is_computer_turn() or new_day_report.visible:
        return
    device_seat = state.player
    handoff.hide()
    var hint := ""
    match state.excavation_result:
        GameState.ExcavationResult.EMPTY:
            hint = "Excavation found nothing."
        GameState.ExcavationResult.INTERRUPTED:
            hint = "An excavation was interrupted."
        GameState.ExcavationResult.RECOVERED:
            hint = "Crown Relic recovered. Ancient Forge uncovered."
    _focus_campaign_region()
    _refresh(hint)
    if not _open_day_report():
        menu_backdrop.hide()
        board_and_controls.show()

## The Kingdom Report of the day that begins, or false when there is nothing to show. Day 1 has no news: it opens with
## its tip alone (#889), or not at all when tips are off.
func _open_day_report() -> bool:
    var tip: String = DailyTips.for_day(state.day, state.scenario_id) if tutorial == null and guided == null \
        and DailyTips.enabled(start_menu.preference_path) else ""
    var opening := opening_day
    opening_day = false
    var receipt: Dictionary = state.daily_report(state.player, false)
    var receipt_scope: Vector2i = receipt.get("turn", Vector2i(-1, -1))
    # The first day may have nothing to report yet.
    var nothing_yet: bool = state.day == 1 and receipt.get("gold_received", 0) == 0 and receipt.get("events", []).is_empty() and receipt.get("sightings", []).is_empty()
    var falls: Array = state.eliminations(state.player, handoff.visible, true)
    var news: bool = not receipt.is_empty() and (not nothing_yet or not falls.is_empty())
    # The player who opens a campaign has no receipt at all; one who resumes in the middle of day 1 has read the tip.
    var tip_only: bool = not news and not tip.is_empty() and state.day == 1 and (opening or not receipt.is_empty())
    if receipt.is_empty() and tip_only:
        receipt_scope = state.turn_scope()
        receipt = {"turn": receipt_scope}
    if (news or tip_only) and receipt_scope != presented_daily_turn_scope:
        presented_daily_turn_scope = receipt_scope
        var settlement_names := {}
        for settlement: Dictionary in state.owned_settlements(state.player):
            settlement_names[settlement.tile] = state.settlement_name(settlement)
        board_and_controls.hide()
        var hero_names := {}
        for army: Dictionary in state.factions[state.player].armies.values():
            for hero: Dictionary in army.heroes:
                hero_names[hero.id] = hero.name
        _show_quiet_backdrop()
        Sounds.play("day")
        var context := _report_context(receipt, settlement_names)
        context.proclamations = falls.map(_proclamation)
        context.forging = state.crown_forgers(state.player)
        context.tip = tip
        context.tip_only = tip_only
        context.rumors = []
        if tutorial == null and guided == null and DailyRumors.enabled(start_menu.preference_path):
            context.rumors = state.rumors(state.player, false).map(func(rumor: Dictionary) -> String:
                return DailyRumors.line(rumor, state.faction_label(rumor.faction)))
        new_day_report.open(receipt, state.faction_label(state.player), settlement_names, hero_names, context)
        _defer_web_semantics_sync()
        return true
    return false

## What the Kingdom Report shows beside the engine's receipt, read from the state as it is now.
func _report_context(receipt: Dictionary, settlement_names: Dictionary) -> Dictionary:
    var context := {"viewer": state.player, "factions": {}, "heroes": {}, "castles": [], "fallen": []}
    context.civilization = state.factions[state.player].civilization
    for faction_id: int in state.factions:
        context.factions[faction_id] = state.faction_label(faction_id)
        context.castles.append(state.factions[faction_id].capital.tile)
    for army: Dictionary in state.factions[state.player].armies.values():
        for hero: Dictionary in army.heroes:
            context.heroes[hero.id] = hero
    for marker: Dictionary in state.fallen_heroes.values():
        var history: Array = marker.hero.get("history", [])
        if marker.faction != state.player or history.is_empty() or history[-1].event != "Fallen":
            continue
        # Told once, beside the battle it happened in, whichever kingdom opens the day.
        # A hero beaten at a wall lies on the square in front of it.
        for event: Dictionary in receipt.get("events", []):
            if (event.tile - history[-1].tile).length_squared() <= 2 and int(event.day) == int(history[-1].day):
                context.fallen.append(marker)
                break
    # A city lost since the last report is no longer owned but still has a name.
    for event: Dictionary in receipt.get("events", []):
        var place: Dictionary = state.settlement_at(event.tile)
        if not place.is_empty():
            settlement_names[event.tile] = state.settlement_name(place)
    return context

func _report_open_settlement(tile: Vector2i) -> void:
    _acknowledge_falls()
    new_day_report.hide()
    menu_backdrop.hide()
    board_and_controls.show()
    var settlement: Dictionary = state.settlement_at(tile)
    if not settlement.is_empty() and settlement.owner == state.player:
        _show_settlement_management(tile, false)
    else:
        board.focus_region(tile, true)

func _report_open_hero(hero_id: int) -> void:
    _acknowledge_falls()
    new_day_report.hide()
    menu_backdrop.hide()
    board_and_controls.show()
    for army_id: int in state.factions[state.player].armies:
        for hero: Dictionary in state.factions[state.player].armies[army_id].heroes:
            if hero.id == hero_id and state.actions.select(state, state.player, army_id, ""):
                _focus_queue_army(army_id)
    _refresh()

func _close_new_day_report() -> void:
    _acknowledge_falls()
    menu_backdrop.hide()
    board_and_controls.show()
    _defer_web_semantics_sync()
    _show_finished_campaign()

func _report_sighting_location(tile: Vector2i) -> void:
    _acknowledge_falls()
    new_day_report.hide()
    menu_backdrop.hide()
    board_and_controls.show()
    map_focus_tile = tile
    inspecting_settlement = false
    board.focus_region(tile, true)
    _refresh()

func _open_slots(startup: bool, message := "") -> void:
    _hide_for_start_menu()
    start_menu.open_slots(CampaignSlots.catalog(campaign_path), not startup, message)

func _open_settings() -> void:
    _hide_for_start_menu()
    start_menu.open_settings()

func _open_game_guide() -> void:
    _hide_for_start_menu()
    start_menu.open_guide()

## Out of a campaign. Progress that is not saved can be saved on the way.
func _leave_for_main_menu() -> void:
    command_frame.hide()  # first: while it is open only the menu can have the focus
    if not _has_unsaved_progress():
        _open_main_menu()
        return
    var save_first := _save_campaign.bind(false, func(message: String) -> void: _show_save_result(message, _open_main_menu))
    var answers: Array[Dictionary] = [
        {"name": "SaveAndLeave", "text": tr("Save and Leave"), "action": save_first, "default": true},
        {"name": "LeaveWithoutSaving", "text": tr("Leave Without Saving"), "action": _open_main_menu},
    ]
    confirm_dialog.choose(tr("Leave This Campaign?"), tr("You have progress that is not saved."), answers, tr("Cancel"))

## Loading is deliberate: one yes or no, only when there is progress to lose, and no offer to keep it elsewhere (#910).
func _request_restore(path: String) -> void:
    var action := _resume_campaign.bind(not start_menu.over_campaign, path)
    var losing := tr("Your current progress will be lost.") if start_menu.over_campaign and _has_unsaved_progress() else ""
    if losing.is_empty() and path != CampaignSlots.auto_path(campaign_path):
        var risk := CampaignSlots.unkept_autosave(campaign_path)
        if not risk.is_empty():
            losing = tr("Your current progress (day %d, %s) will be lost.") % [risk.day, risk.kingdom]
    if losing.is_empty():
        action.call()
    else:
        confirm_dialog.ask(tr("Load this save?"), losing, tr("Yes"), tr("No"), action)

## The three slots as answers. A filled one asks before `pick` gets its path.
func _slot_answers(pick: Callable) -> Array[Dictionary]:
    var answers: Array[Dictionary] = []
    for entry in CampaignSlots.catalog(campaign_path):
        if entry.automatic:
            continue
        var slot := tr("Slot %d") % entry.slot
        var content := tr("Day %d · %s") % [entry.day, entry.kingdom] if entry.status == "saved" \
            else tr("Cannot be read") if entry.status == "unreadable" else tr("Empty")
        answers.append({"name": "SaveSlot%d" % entry.slot, "text": "%s · %s" % [slot, content],
            "action": pick.bind(entry.path) if entry.status == "empty" else func() -> void:
                confirm_dialog.ask(tr("Replace %s?") % slot, tr("%s will be replaced.") % content
                    if entry.status == "saved" else tr("It holds a save this version cannot read."),
                    tr("Replace Save"), tr("Keep It"), pick.bind(entry.path))})
    return answers

func _open_main_menu(feedback := "") -> void:
    _hide_for_start_menu()
    ReducedMotion.apply_saved()
    var summary := _saved_campaign_summary()
    if feedback.is_empty() and summary.is_empty() and CampaignSlots.any_exists(campaign_path):
        feedback = tr("The saved campaign cannot be read by this version.")
    start_menu.open_main(summary, feedback)

func _hide_for_start_menu() -> void:
    reward_panel.hide()
    board_and_controls.hide()
    menu_backdrop.show()

## Screens that cover the map keep the landscape, quiet enough to read on.
func _show_quiet_backdrop() -> void:
    menu_backdrop.veil = 0.6
    menu_backdrop.show()

func _hide_start_menu() -> void:
    start_menu.hide()
    menu_backdrop.hide()
    _defer_web_semantics_sync()

## The landscape is bright behind the title and quieter behind screens that are read.
func _start_menu_changed() -> void:
    menu_backdrop.veil = 0.0 if start_menu.page == "main" else 0.35
    _defer_web_semantics_sync()

## "Day 8 · Normal · Blue Kingdom", or "" when there is no save that can be continued.
func _saved_campaign_summary() -> String:
    var latest := CampaignSlots.newest(CampaignSlots.catalog(campaign_path))
    if latest.is_empty():
        return ""
    var saved := CampaignSlots.read(latest.path)
    return CampaignChoices.describe(saved.state) if saved.error == OK else ""

func _open_new_campaign_setup() -> void:
    _hide_for_start_menu()
    start_menu.open_setup(_saved_campaign_summary(), true)

## Back on a screen that was opened over a campaign returns to that campaign, untouched.
func _return_from_setup() -> void:
    _hide_start_menu()
    _close_reward()
    _show_finished_campaign()  # shows nothing while the campaign goes on, nor over a lesson

var opens_with_handoff := false  # a Hot Seat campaign names the kingdom that starts before it shows a map (#807)

## Starts at once, without a question (owner, 2026-12-30, #920). The new campaign takes the autosave; the slots stay.
func _start_chosen_campaign(choices: CampaignChoices) -> void:
    var candidate: GameState = choices.create()
    if candidate == null:
        push_error("The chosen campaign could not be created.")
        return
    opens_with_handoff = choices.hot_seat()
    _adopt_new_campaign(candidate)

func _has_unsaved_progress() -> bool:
    return _progress_mark() != saved_progress

func _progress_mark() -> int:
    return state.snapshot().hash()

func _mark_progress() -> void:
    saved_progress = _progress_mark()

func _news_list() -> VBoxContainer:
    var scroll := ScrollContainer.new()
    scroll.name = "PublicNews"
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.custom_minimum_size = Vector2(_reward_width(300), minf(_u(370), UiStyle.room(self).y * 0.45))
    reward_choices.add_child(scroll)
    var list := VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", int(_u(6)))
    scroll.add_child(list)
    return list

func _refit_realm_menu() -> void:
    if not reward_panel.visible or handoff.visible or reward_choices.get_child_count() == 0:
        return
    var title := reward_choices.get_child(0)
    if not title.has_meta("realm_size") or title.get_meta("realm_size") == Vector3(size.x, size.y, ui_unit):
        return
    var focus := get_viewport().gui_get_focus_owner()
    var key := String(focus.name) if focus != null and reward_choices.is_ancestor_of(focus) else ""
    var offset: int = reward_choices.get_node("PublicNews").scroll_vertical
    _open_kingdoms()
    reward_choices.get_node("PublicNews").set_deferred("scroll_vertical", offset)
    if not key.is_empty():
        var replacement := reward_choices.find_child(key, true, false) as Control
        if replacement != null:
            replacement.grab_focus()

func _open_kingdoms() -> void:
    var kingdoms: Array = state.kingdom_status(state.player, handoff.visible)
    if kingdoms.is_empty():
        return
    var place := func(row: Dictionary) -> int: return 0 if row.faction == state.player else 200 + row.faction if row.eliminated else row.faction
    kingdoms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return place.call(a) < place.call(b))
    _show_reward(tr("World · Day %d") % state.day)
    reward_choices.get_child(0).set_meta("realm_size", Vector3(size.x, size.y, ui_unit))
    reward_frame.add_theme_stylebox_override("panel", RealmUi.page_style())
    var list := _news_list()
    list.get_parent().follow_focus = true
    list.get_parent().focus_mode = Control.FOCUS_ALL
    list.add_child(_world_line(tr("The buried relic has been dug up.") if state.buried_relic_recovered \
        else tr("The buried relic is still in the ground. All %d obelisks together show where.") % state.fragment_total()))
    var relics: int = state.victory_progress(state.player).total_relics
    for row: Dictionary in kingdoms:
        WorldArmory.add_row(list, row, state.player, relics, state.fragment_total(), ui_unit)
    var back := _add_reward_choice(tr("Back"), _close_reward)
    RealmUi.style_button(back, false, _font(16))
    back.name = "BackToMap"
    back.accessibility_description = _public_news_text()
    back.grab_focus()
    # As tall as the kingdoms need, or as the screen allows; the first line knows its height only at its width.
    await get_tree().process_frame
    if is_instance_valid(list) and list.is_inside_tree():
        list.get_parent().custom_minimum_size.y = minf(list.get_combined_minimum_size().y, UiStyle.room(self).y * 0.6)

func _world_line(words: String) -> Label:
    var line := CityUi.label(words, _font(15))
    line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    line.custom_minimum_size.x = _reward_width(280)
    return line

func _proclamation(event: Dictionary) -> String:
    var words := tr("Day %d · The %s has fallen.") % [event.day, state.faction_label(event.faction)]
    if event.victor:
        words += " " + tr("The %s struck the final blow.") % state.faction_label(event.victor)
    return words

func _acknowledge_falls() -> void:
    for event: Dictionary in state.eliminations(state.player, handoff.visible, true):
        state.acknowledge_elimination(state.player, event.faction)

## The configurations kept for tests and older saves; nothing in the interface leads here (TAD 37.1).
func _open_advanced_setup() -> void:
    _show_reward("Campaign", false)
    var title: Label = reward_choices.get_child(0)
    RealmUi.style_title(title, _font(28))
    var setup := HBoxContainer.new()
    reward_choices.add_child(setup)
    var starter := OptionButton.new()
    starter.name = "CampaignFirst"
    starter.add_item("Blue starts", 1)
    starter.add_item("Orange starts", 2)
    var opponent := OptionButton.new()
    starter.select(maxi(0, starter.get_item_index(state.first_player())))
    opponent.name = "CampaignComputer"
    opponent.add_item("Two human players", 0)
    opponent.add_item("Computer as Blue", 1)
    opponent.add_item("Computer as Orange", 2)
    opponent.select(maxi(0, opponent.get_item_index(state.computer_faction)))
    for option: OptionButton in [starter, opponent]:
        option.custom_minimum_size.y = 44
        option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        setup.add_child(option)
    _add_reward_choice("New Extra Small Campaign", func() -> void:
        _start_configured_game(GameState.EXTRA_SMALL, starter.get_selected_id(), opponent.get_selected_id())
    ).name = "NewCampaign"
    _add_reward_choice("New Small Campaign", func() -> void:
        _start_configured_game(GameState.SMALL, starter.get_selected_id(), opponent.get_selected_id())
    ).name = "NewSmallCampaign"
    _add_reward_choice("New Generated Small Map", func() -> void:
        _open_seed_menu(starter.get_selected_id(), opponent.get_selected_id())
    ).name = "NewSeededCampaign"
    var larger_campaigns := HBoxContainer.new()
    reward_choices.add_child(larger_campaigns)
    var standard := _add_reward_choice(tr("New Standard Campaign"),
        _open_campaign_setup.bind(GameState.STANDARD), larger_campaigns)
    standard.name = "NewStandardCampaign"
    var large := _add_reward_choice(tr("New Large Campaign"),
        _open_campaign_setup.bind(GameState.LARGE), larger_campaigns)
    large.name = "NewLargeCampaign"
    for button: Button in [standard, large]:
        button.custom_minimum_size.x = 0
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var navigation := HBoxContainer.new()
    reward_choices.add_child(navigation)
    var tutorial_button := _add_reward_choice(tr("Start Tutorial"), _start_tutorial, navigation)
    tutorial_button.name = "StartTutorial"
    var back := _add_reward_choice(tr("Back"), _open_main_menu, navigation)
    back.name = "ReturnToMainMenu"
    for button: Button in [tutorial_button, back]:
        button.custom_minimum_size = Vector2(0, PRESENTATION_ACTION_MIN_HEIGHT)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

## The default single-player game: Blue against a Normal computer on the Extra Small map, the player first.
func _start_default_campaign() -> void:
    _start_configured_game(GameState.EXTRA_SMALL, 1, 2)

func _open_campaign_setup(scenario_id: String) -> void:
    campaign_setup_scenario = scenario_id
    reward_panel.hide()
    board_and_controls.hide()
    var title := tr("Large Campaign") if scenario_id == GameState.LARGE else tr("Standard Campaign")
    campaign_setup.open(title, GameState.SCENARIOS[scenario_id].FACTION_COUNT)

func _cancel_campaign_setup() -> void:
    campaign_setup.hide()
    _open_advanced_setup()

func _start_configured_campaign(starter: int, seats: Array[Dictionary]) -> void:
    var candidate := GameState.new(1, randi_range(1, 2147483647))
    if not candidate.reset(starter, campaign_setup_scenario, seats):
        campaign_setup.show_error(tr("Check the faction settings before starting."))
        return
    campaign_setup.hide()
    _adopt_new_campaign(candidate)

## Puts a freshly created campaign on the board and opens it.
func _adopt_new_campaign(candidate: GameState) -> void:
    _located_obelisk = TerrainBoard.NO_FOCUS
    _forget_gains()
    watchtower_visits.clear()
    seat_views.clear()
    state = candidate
    presented_daily_turn_scope = Vector2i(-1, -1)
    pending_end_turn_scope = Vector2i(-1, -1)
    pending_end_turn_state = null
    board.state = state
    board.focus_region(TerrainBoard.NO_FOCUS, true)
    _hide_start_menu()
    _clear_selection()
    _focus_campaign_region()
    _refresh()
    _present_new_campaign()

func _focus_campaign_region() -> void:
    if guided != null or tutorial != null:
        return
    camera_army_id = 0
    map_focus_tile = TerrainBoard.NO_FOCUS
    if board.restore_camera(seat_views.get(state.player, {})):
        focus_selected_army = board.is_centered()
        return
    var faction: Dictionary = state.factions[state.player]
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty() and not faction.armies.is_empty():
        army = faction.armies.values().front()
    focus_selected_army = true
    board.focus_region(army.get("tile", faction.capital.tile), true)

func _open_seed_menu(starter: int, opponent: int) -> void:
    _show_reward("Generated Small Map")
    var seed_input := LineEdit.new()
    seed_input.name = "MapSeed"
    seed_input.placeholder_text = "Map seed (blank for random)"
    seed_input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
    seed_input.custom_minimum_size.y = 44
    reward_choices.add_child(seed_input)
    var feedback := Label.new()
    feedback.text = "Use a seed from 1 to 2,147,483,647."
    feedback.hide()
    _add_reward_choice("Start Campaign", _start_seeded_campaign.bind(seed_input, feedback, starter, opponent)).name = "StartSeededCampaign"
    _add_reward_choice("Back", _open_advanced_setup)
    reward_choices.add_child(feedback)

func _start_seeded_campaign(seed_input: LineEdit, feedback: Label, starter: int, opponent: int) -> void:
    var entered := seed_input.text.strip_edges()
    if entered.is_empty():
        state.match_seed = randi_range(1, 2147483647)
    elif not entered.is_valid_int() or entered.to_int() < 1 or entered.to_int() > 2147483647:
        feedback.show()
        return
    else:
        state.match_seed = entered.to_int()
    _start_configured_game(GameState.SEEDED_SMALL, starter, opponent)

func _start_configured_game(scenario_id: String, starter: int, opponent: int) -> void:
    state.computer_faction = opponent
    _restart_campaign(scenario_id, starter)

func _add_save_feedback(message: String) -> void:
    var label := Label.new()
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.text = message
    reward_choices.add_child(label)

func _save_campaign(awaiting_handoff: bool, show_feedback: Callable) -> void:
    if tutorial or guided != null:
        show_feedback.call(tr("Tutorial progress is separate from campaign saves."))
        return
    if saving_campaign:
        return
    save_worked = false
    var browser: JavaScriptObject
    if OS.has_feature("web"):
        browser = JavaScriptBridge.get_interface("window")
        if not OS.is_userfs_persistent() or browser == null or not browser.isSecureContext \
                or browser.confirmCampaignSave == null:
            show_feedback.call("Browser storage is unavailable.")
            return
    confirm_dialog.choose(tr("Save Campaign"), "", _slot_answers(func(path: String) -> void:
        _write_campaign(awaiting_handoff, show_feedback, browser, path)), tr("Back"))

func _write_campaign(awaiting_handoff: bool, show_feedback: Callable, browser: JavaScriptObject, path: String) -> void:
    save_worked = false
    if CampaignSlots.write(state, awaiting_handoff, path) != OK:
        show_feedback.call("Could not save the campaign.")
        return
    write_revision += 1
    var written := _progress_mark()
    if browser == null:
        _note_saved(written)
        show_feedback.call(SAVED_MESSAGE)
        return
    unconfirmed_slots[path] = write_revision
    saving_campaign = true
    show_feedback.call("Saving campaign…")
    var stored: bool = await _browser_stored(path, browser)
    saving_campaign = false
    if stored:
        _note_saved(written)
    show_feedback.call(SAVED_MESSAGE if stored else "Could not confirm the browser save.")

func _note_saved(progress: int) -> void:
    save_worked = true
    saved_progress = progress
    autosave_warning = ""  # the player has done what it asks for

## Whether the browser itself has the file, not only the game's memory.
func _browser_stored(path: String, browser: JavaScriptObject) -> bool:
    var digest := FileAccess.get_sha256(path)
    if digest.is_empty():
        return false
    JavaScriptBridge.force_fs_sync()
    var save_status: JavaScriptObject = browser.confirmCampaignSave(ProjectSettings.globalize_path(path), digest)
    while not save_status.done:
        await get_tree().create_timer(0.05).timeout
    if save_status.saved:
        unconfirmed_slots.erase(path)
    return save_status.saved

## End Turn has committed. Computer turns are synchronous until the next
## human seat, so do not serialize an opponent's private intermediate state.
func _checkpoint_turn() -> void:
    if state.is_computer_turn() and state.campaign_outcome == GameState.CampaignOutcome.ONGOING and not _all_fallen():
        return
    _autosave()

func _autosave() -> void:
    if tutorial != null or guided != null:
        return
    write_revision += 1
    var revision := write_revision
    var path := CampaignSlots.auto_path(campaign_path)
    var waiting: bool = state.campaign_outcome == GameState.CampaignOutcome.ONGOING
    if CampaignSlots.write(state, waiting, path) != OK:
        autosave_warning = tr("Autosave failed. Please save manually.")
        return
    var written := _progress_mark()
    if OS.has_feature("web"):
        unconfirmed_slots[path] = revision
        var browser := JavaScriptBridge.get_interface("window")
        if not OS.is_userfs_persistent() or browser == null or not browser.isSecureContext or browser.confirmCampaignSave == null:
            autosave_warning = tr("Browser autosave unavailable.")
            return
        JavaScriptBridge.force_fs_sync()
        var status: JavaScriptObject = browser.confirmCampaignSave(
            ProjectSettings.globalize_path(path), FileAccess.get_sha256(path), true)
        while not status.done and unconfirmed_slots.get(path) == revision:
            await get_tree().create_timer(0.25).timeout
            if not status.done and unconfirmed_slots.get(path) == revision:
                # Another pending IDBFS flush can delay a rapid second handoff.
                JavaScriptBridge.force_fs_sync()
        if status.saved and unconfirmed_slots.get(path) == revision:
            unconfirmed_slots.erase(path)
        if revision != write_revision:
            return
        if not status.saved:
            autosave_warning = tr("Browser autosave unconfirmed.")
            return
    autosave_warning = ""
    saved_progress = written

func _save_from_menu() -> void:
    command_frame.hide()  # first: while it is open only the menu can have the focus
    _save_campaign(false, _show_save_result)

## On the map a save says briefly that it worked. While the browser stores it nothing else can be done, and a save that
## did not work waits for an answer. `then` runs only after a good one.
func _show_save_result(message: String, then := Callable()) -> void:
    if saving_campaign:
        confirm_dialog.wait(message)
        return
    if confirm_dialog.visible:
        confirm_dialog.done()
    if not save_worked:
        confirm_dialog.ask(tr("Not Saved"), message, tr("Try Again"), tr("Back"),
            _save_campaign.bind(false, func(again: String) -> void: _show_save_result(again, then)), true)
    elif then.is_valid():
        then.call()
    else:
        _refresh(message)
        move_hint.text = message  # also where a route or an offer has a hint of its own
        _sync_adventure_message()
        _sync_web_semantics()

func _save_at_handoff() -> void:
    _save_campaign(read_turn != state.turn_scope(), _show_handoff_save_feedback)

func _show_handoff_save_feedback(message: String) -> void:
    handoff_feedback.text = message
    handoff_feedback.show()
    handoff_save.disabled = saving_campaign
    _defer_web_semantics_sync()
    ready_button.disabled = saving_campaign

func _lock_save_choices() -> void:
    if saving_campaign:
        for choice: Button in reward_choices.find_children("*", "Button", true, false):
            choice.disabled = true

## Nothing gained by one player or campaign is shown to the next.
func _forget_gains() -> void:
    pending_capture = {}
    site_news = []
    GainNotice.dismiss(map_shell)

func _resume_campaign(startup: bool, path: String) -> void:
    var saved := CampaignSlots.read(path)
    if saved.error != OK:
        var message := "Could not read the saved campaign."
        if saved.error == ERR_UNAVAILABLE and not saved.get("incompatible_campaign", false):
            message = "This save uses an unsupported version."
        if startup:
            _open_main_menu(message)
        else:
            _open_slots(false, message)
        return
    write_revision += 1
    autosave_warning = ""
    _forget_gains()
    watchtower_visits.clear()
    _hide_start_menu()
    seat_views.clear()
    state = saved.state
    device_seat = 0
    read_turn = Vector2i(-1, -1) if saved.awaiting_handoff else state.turn_scope()
    opening_day = saved.awaiting_handoff and state.day == 1  # closed before the first player got past the tip
    opening_rival_turn = false
    _mark_progress()
    if unconfirmed_slots.has(path):
        saved_progress = -1
    presented_daily_turn_scope = Vector2i(-1, -1)
    pending_end_turn_scope = Vector2i(-1, -1)
    pending_end_turn_state = null
    board.state = state
    board.focus_region(TerrainBoard.NO_FOCUS, true)
    reward_panel.hide()
    # Anyone may have opened a shared save: name whose turn it is before the map shows.
    var shared: bool = state.campaign_outcome == GameState.CampaignOutcome.ONGOING and _hot_seat()
    if saved.awaiting_handoff or state.is_computer_turn() or shared:
        _begin_handoff()
    else:
        _clear_selection()
        _focus_campaign_region()
        board_and_controls.show()
        _refresh("Campaign resumed.")

func _play_interception() -> bool:
    if pending_interceptions.is_empty():
        return false
    var result: Dictionary = pending_interceptions.pop_front()
    board_and_controls.hide()
    _open_battle_report(result, result.get("neutral_name", state.faction_label(result.get("defender_faction", 0))))
    _refresh_tutorial()
    return true

## The player's own capture, once, when the campaign goes on: what the city gives and what it needs.
func _show_capture() -> bool:
    var capture := pending_capture
    pending_capture = {}
    if capture.is_empty() or state.campaign_outcome != GameState.CampaignOutcome.ONGOING:
        return false
    var city: Dictionary = state.settlement_at(capture.tile)
    if city.is_empty() or city.owner != state.player:
        return false
    var captors := []
    for army: Dictionary in state.factions[state.player].armies.values():
        if army.tile == city.tile:
            captors.append_array(army.heroes)
    Sounds.play("reward")
    _show_reward(tr("%s is yours") % state.settlement_name(city))
    _picture_reward(_city_thumbnail(city.tile), 96 if guided == null else 64)
    var frame := PanelContainer.new()
    frame.name = "CaptureFacts"
    frame.add_theme_stylebox_override("panel", RealmUi.box(RealmUi.PLATE_DOWN, RealmUi.EDGE, 1, 14.0))
    frame.custom_minimum_size.x = _u(300)
    reward_choices.add_child(frame)
    var list := VBoxContainer.new()
    list.add_theme_constant_override("separation", int(_u(6)))
    frame.add_child(list)
    for entry: Array in CaptureCard.rows(city, state.day, capture.result, captors):
        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", int(_u(8)))
        row.add_child(StatusBadge.make(entry[0], _u(20)))
        var words := CityUi.label(entry[1], _font(15), RealmUi.TEXT)
        words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        row.add_child(words)
        list.add_child(row)
    _add_reward_choice(tr("Enter City"), _enter_captured.bind(city.tile))
    RealmUi.style_button(_add_reward_choice(tr("Continue"), _leave_capture), true, _font(16))
    Motion.settle(reward_choices.get_child(0))
    return true

func _enter_captured(tile: Vector2i) -> void:
    pending_recruitment_tile = TerrainBoard.NO_FOCUS
    _close_reward()
    _open_settlement_from_carousel(tile)

func _leave_capture() -> void:
    _close_reward()
    _offer_pending_recruitment()

func _offer_pending_recruitment() -> bool:
    var tile := pending_recruitment_tile
    pending_recruitment_tile = TerrainBoard.NO_FOCUS
    if tile == TerrainBoard.NO_FOCUS or state.campaign_outcome != GameState.CampaignOutcome.ONGOING \
            or state.selected_army(state.player).get("tile") != tile or state.neutral_recruitment_site(state.player).is_empty():
        return false
    _open_neutral_recruitment()
    return true

func _close_battle_report() -> void:
    if _play_interception():
        return
    if tutorial and state.hamlets[Tutorial.Map.HAMLET].owner == 1:
        tutorial.siege_reviewed = true
    board_and_controls.show()
    _refresh_tutorial()
    if state.campaign_outcome != GameState.CampaignOutcome.ONGOING:
        _show_finished_campaign()
        return
    var falls: Array = state.eliminations(state.player, handoff.visible, true)
    if not falls.is_empty():
        _show_reward(tr("Fallen kingdoms"))
        var news := _news_list()
        for event: Dictionary in falls:
            var notice := CityUi.label(_proclamation(event), _font(17))
            notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            news.add_child(notice)
        _add_reward_choice(tr("Continue"), func() -> void:
            _acknowledge_falls()
            _close_reward()
            _after_battle_news()).grab_focus()
        return
    _after_battle_news()

func _after_battle_news() -> void:
    if _show_capture():
        return
    if _offer_pending_recruitment():
        return
    _show_gold_found()  # found on the way, or on the square that was attacked
    if not state.last_interceptions.is_empty() and not state.is_wall(state.last_interceptions.back().trigger_tile) \
            and state.selected_army(state.player).get("tile") == state.last_interceptions.back().trigger_tile:
        _offer_site_reward()
    elif board.selected and state.selected_army(state.player) == state.factions[state.player].armies.get(attacking_army_id):
        _offer_watchtower()  # the army that fought, never the hero selected after its defeat

func _show_finished_campaign() -> void:
    if guided != null or handoff.visible or battle_report.visible or state.campaign_outcome == GameState.CampaignOutcome.ONGOING:
        return
    var ending: Dictionary = VICTORY_PRESENTATION[state.campaign_outcome]
    # Single player: when the computer kingdom wins, the local player has lost, so the screen is a defeat rather
    # than the victor's narrative (hot-seat keeps the winner's screen; both seats are local there).
    if state.winner != 0 and state.ai_difficulties.has(state.winner) and state.ai_difficulties.size() < state.factions.size():
        var loss := tr("Your kingdom has fallen. The %s now rules the land.\n\nRaise a new banner and try again.")
        if _hot_seat():
            loss = tr("Your kingdoms have fallen. The %s now rules the land.\n\nRaise new banners and try again.")
        # A rival that conquers everybody with the relics in hand wins by the Crown too, but nothing was forged (#712).
        if state.campaign_outcome == GameState.CampaignOutcome.CROWN and state.victory_progress(state.winner).rivals > 0:
            loss = tr("The %s has forged the Last Crown and now rules the land.\n\nRaise a new banner and try again.")
        ending = {"heading": "Defeat", "narrative": loss % state.faction_label(state.winner)}
    _show_reward(tr(ending.heading), false)
    RealmUi.style_title(reward_choices.get_child(0), _font(34))
    # The illuminated chronicle opens the ending where the screen has the height for it.
    if UiStyle.room(self).y > UiStyle.room(self).x and not CityUi.compact(self):
        var chronicle := CityUi.picture(ArtAssets.plate("journal_spread"), _u(250), _u(104))
        chronicle.name = "VictoryChronicle"
        chronicle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        chronicle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        reward_choices.add_child(chronicle)
    # A defeat already names the kingdom that won.
    if state.winner != 0 and ending.heading != "Defeat":
        var victor := Label.new()
        victor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        victor.text = state.faction_label(state.winner)
        victor.add_theme_font_size_override("font_size", _font(15))
        reward_choices.add_child(victor)
    var facts: Dictionary = {} if tutorial else CampaignScore.facts(state)
    var hall: HallOfFame = HallOfFame.open(hall_path) if not facts.is_empty() else null
    var rank := hall.enter(facts, int(Time.get_unix_time_from_system())) if hall != null else -1
    var story := Label.new()
    story.name = "VictoryNarrative"
    var portrait_layout := UiStyle.room(self).y > UiStyle.room(self).x
    story.custom_minimum_size.x = minf(590.0, UiStyle.room(self).x - 24.0) if portrait_layout else 520.0
    if portrait_layout:
        story.add_theme_font_size_override("font_size", _font(15))
    story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    story.text = tr(ending.narrative)
    reward_choices.add_child(story)
    if portrait_layout:
        _balance_lines(story)
    if not tutorial:
        # The viewer's own totals and timeline; a hot-seat winner screen shows the seat that is on screen.
        var summary := CampaignSummary.new()
        # Scrolls inside a bounded box so the narrative and the action buttons always stay on screen.
        var summary_scroll := ScrollContainer.new()
        summary_scroll.name = "CampaignSummaryScroll"
        summary_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        var summary_height := clampf(UiStyle.room(self).y * 0.37, 70.0, _u(300)) if portrait_layout else 44.0
        summary_scroll.custom_minimum_size = Vector2(minf(590.0, UiStyle.room(self).x - 24.0) if portrait_layout else 300.0, summary_height)
        summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var inset := MarginContainer.new()
        inset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        inset.add_child(summary)
        summary_scroll.add_child(inset)
        reward_choices.add_child(summary_scroll)
        # Against the computer the summary always belongs to the local kingdom, even if the game ended on its turn.
        var viewer: int = state.player
        if state.ai_difficulties.has(viewer):
            for faction_id: int in state.factions:
                if not state.ai_difficulties.has(faction_id):
                    viewer = faction_id
                    break
        summary.show_summary(state.campaign_stats(viewer), state.report_history(viewer, false), viewer)
        var index := 0
        for event: Dictionary in state.eliminations(viewer, handoff.visible, true):
            var notice := CityUi.label(_proclamation(event), _font(16), RealmUi.GOLD, true)
            notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            notice.set_meta("public_fall", true)
            summary.add_child(notice)
            summary.move_child(notice, index)
            index += 1
        if not facts.is_empty():
            var place := tr("Not among the ten best on this map") if rank < 0 else tr("%s · No. %d on this map") % [hall.entries[rank].player, hall.place(rank)]
            summary.show_score(facts, place)
        _ending_scroll = summary_scroll
        _next_frame(_grow_summary)
    var actions := GridContainer.new()  # two by two: four names do not fit one row on a phone
    actions.columns = 1 if tutorial else 2 if portrait_layout or facts.is_empty() else 3
    var actions_inset := MarginContainer.new()
    actions_inset.name = "EndingActions"
    actions_inset.add_child(actions)
    reward_choices.add_child(actions_inset)
    if tutorial:
        _add_reward_choice(tr("Return to Main Menu"), _leave_tutorial, actions)
    else:
        var again := _add_reward_choice("New Campaign", _open_new_campaign_setup, actions)
        again.name = "NewCampaignAfterVictory"
        RealmUi.style_button(again, true, _font(16))
        _add_reward_choice(tr("Main Menu"), _leave_for_main_menu, actions).name = "MainMenuAfterVictory"
        _add_reward_choice(tr("Save Campaign"), _save_finished_campaign, actions)
        if state.winner != 0:
            _add_reward_choice("Hero Histories", _show_victor_history, actions).name = "HeroHistoriesAfterVictory"
        if not facts.is_empty():
            _add_reward_choice(tr("Hall of Fame"), func() -> void:
                _hide_for_start_menu()
                start_menu.hall_path = hall_path
                start_menu.open_hall(true, ScoreText.map_index(facts.scenario_id) + 1), actions).name = "HallOfFameAfterVictory"
            var naming := _add_reward_choice(tr("Change Name"), _ask_player_name.bind(facts), actions)
            naming.name = "NameAfterVictory"
            naming.disabled = rank < 0
    if _ending_seen != state.get_instance_id():
        _ending_seen = state.get_instance_id()
        # Once per campaign, not each time the screen is built again; a draw is neither a triumph nor a loss.
        if ending.heading == "Defeat" or state.winner == 0:
            Sounds.play("defeat" if ending.heading == "Defeat" else "day")
        else:
            var steel: bool = state.campaign_outcome == GameState.CampaignOutcome.STEEL
            victory_scene.play(VictoryScene.Kind.STEEL if steel else VictoryScene.Kind.CROWN, tr(ending.heading),
                state.faction_label(state.winner), state.faction_color(state.winner), state._scenario_relics, ui_unit)
        Motion.arrive(reward_choices)
    for button: Button in actions.get_children():
        button.custom_minimum_size = Vector2(0, PRESENTATION_ACTION_MIN_HEIGHT)
        UiStyle.keep_touch_height(button, PRESENTATION_ACTION_MIN_HEIGHT)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        if button.name != "NewCampaignAfterVictory":
            RealmUi.style_button(button, false, _font(16))

## The narrowest width that needs no more lines, so that no word stands alone on the last one.
func _balance_lines(label: Label) -> void:
    var font := label.get_theme_font("font")
    var points := label.get_theme_font_size("font_size")
    var high := func(width: float) -> float: return font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, width, points).y
    var width := label.custom_minimum_size.x
    var wanted: float = high.call(width)
    while width > 160.0 and high.call(width - 8.0) <= wanted:
        width -= 8.0
    label.custom_minimum_size.x = minf(width + 4.0, label.custom_minimum_size.x)
    label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

## Unlike `await`, a connection ends quietly with this screen. A second build in the same frame shares the call.
func _next_frame(action: Callable) -> void:
    if not get_tree().process_frame.is_connected(action):
        get_tree().process_frame.connect(action, CONNECT_ONE_SHOT)

## The totals take the height that the rest of the ending leaves free.
func _grow_summary() -> void:
    if not is_instance_valid(_ending_scroll):
        return
    var scroll := _ending_scroll
    if scroll.is_inside_tree() and reward_panel.is_visible_in_tree():
        var spare := UiStyle.room(self).y - reward_frame.size.y - _u(16.0)
        scroll.custom_minimum_size.y = maxf(scroll.custom_minimum_size.y,
            minf(scroll.get_child(0).get_combined_minimum_size().y, scroll.custom_minimum_size.y + spare))
        _next_frame(_align_ending)

func _align_ending() -> void:
    if not is_instance_valid(_ending_scroll):
        return
    var scroll := _ending_scroll
    if scroll.is_inside_tree():
        # The totals keep the width of the buttons under them, with or without a scroll bar.
        var bar: VScrollBar = scroll.get_v_scroll_bar()
        var side := int(bar.size.x) if bar.visible else 0
        scroll.get_child(0).add_theme_constant_override("margin_left", side)
        for edge: String in ["margin_left", "margin_right"]:
            reward_choices.get_node("EndingActions").add_theme_constant_override(edge, side)
        _defer_web_semantics_sync()

## Safari opens its keyboard only for its own fields, so the web version asks with the browser's question.
func _ask_player_name(facts: Dictionary) -> void:
    var hall: HallOfFame = HallOfFame.open(hall_path)
    var index: int = hall.find(facts)
    if index < 0:
        return
    var question := tr("Your name for the Hall of Fame")
    if OS.has_feature("web"):
        var answer: Variant = JavaScriptBridge.eval("window.prompt(%s,%s)" % [JSON.stringify(question), JSON.stringify(hall.entries[index].player)])
        if answer is String:
            hall.rename(index, answer)
            _show_finished_campaign()
        return
    var dialog := ConfirmationDialog.new()
    dialog.name = "PlayerName"
    dialog.title = question
    var field := LineEdit.new()
    field.name = "Name"
    field.max_length = HallOfFame.NAME_LENGTH
    field.text = hall.entries[index].player
    field.select_all_on_focus = true
    field.custom_minimum_size = Vector2(minf(_u(280), size.x - 80.0), UiStyle.touch_px(self))
    dialog.add_child(field)
    dialog.register_text_enter(field)
    add_child(dialog)
    dialog.confirmed.connect(func() -> void:
        hall.rename(index, field.text)
        _show_finished_campaign())
    dialog.visibility_changed.connect(func() -> void:
        if not dialog.visible:
            dialog.queue_free())
    RavenDialog.ask(dialog, self, dialog.get_ok_button())
    field.grab_focus()

func _show_victor_history() -> void:
    reward_panel.hide()
    menu_backdrop.hide()
    board_and_controls.hide()
    _fit_panels()
    kingdom_overview.open(state, state.winner)

func _save_finished_campaign() -> void:
    _save_campaign(false, _show_finished_save_feedback)

func _show_finished_save_feedback(message: String) -> void:
    _show_finished_campaign()
    _add_save_feedback(message)
    _lock_save_choices()

func _start_tutorial() -> void:
    _hide_tutorial_panels()
    tutorial = Tutorial.new()
    state = GameState.new(1, 1, GameState.TUTORIAL)
    board.state = state
    board.focus_region(Vector2i(11, 11), true)
    _clear_selection()
    tutorial_bar.show()
    _close_reward()

## Decorative HUD icon beside a text label; never an input surface.
## A thin rule between toolbar sections (01-map.png): menu | gold | day | End Turn. Decorative only.
func _toolbar_divider(divider_name: String) -> ColorRect:
    var rule := ColorRect.new()
    rule.name = divider_name
    rule.color = RealmUi.RULE
    rule.custom_minimum_size = Vector2(2, 26)
    rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return rule

func _hud_icon(texture: Texture2D, icon_name: String) -> TextureRect:
    var icon := TextureRect.new()
    icon.name = icon_name
    icon.texture = texture
    icon.custom_minimum_size = Vector2(22, 22)
    icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
    icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    return icon

func _start_guided_tutorial() -> void:
    _hide_start_menu()
    _hide_tutorial_panels()
    reward_panel.hide()
    tutorial = null
    tutorial_bar.hide()
    if guided == null:
        pre_lesson_state = state
    guided = GuidedTutorial.new()
    guided_resumed = guided.resume()
    guided_went_back = false
    guided_done = tr("Welcome back. The lesson goes on where you left it.") if guided_resumed else ""
    _guided_begin()

func _restart_guided_tutorial() -> void:
    if guided == null:
        return
    guided.restart()
    guided_resumed = false
    guided_went_back = false
    guided_done = ""
    _guided_begin()

## Shows the lesson's campaign from the beginning of the current step.
func _guided_begin() -> void:
    _close_guided_screens()
    state = guided.game
    board.state = state
    guided_presses = []
    guided_next = {}
    burial_shown = false
    _clear_selection()
    board.focus_region(guided.army().get("tile", TerrainBoard.NO_FOCUS), true)
    guided_bar.show()
    guided_coach.start(_guided_target_rect)
    guided.store()
    _close_reward()
    _guided_sync()

func _close_guided_screens() -> void:
    _hide_tutorial_panels()
    for panel: Control in [settlement_management, attack_confirmation, new_day_report, command_frame, world_window, confirm_dialog]:
        panel.hide()
    _guided_free_questions(true)

## A question over a screen keeps every tap for itself. In the lesson the card below it must still work.
func _guided_free_questions(close := false) -> void:
    for asking: Control in [troop_panel, exchange_panel, settlement_management]:
        var question: AcceptDialog = asking.open_question()
        if question == null:
            continue
        if question.exclusive:
            question.exclusive = false
            question.visibility_changed.connect(question.set.bind("exclusive", true), CONNECT_ONE_SHOT | CONNECT_DEFERRED)
        if close:
            question.hide()

## Reads the screen again: which step is this, what comes next and where is it. Whatever the player did counts.
func _guided_sync() -> void:
    if guided == null or enemy_turn_running:
        return
    _guided_free_questions()
    if not battle_report.visible and not new_day_report.visible:  # the card does not tell the result before the battle does
        var achieved := guided.advance()
        if not achieved.is_empty():
            guided_done = tr(achieved)
            guided_presses = []
            guided.store()
    if guided.finished:
        if guided_bar.show_finished(guided_done):
            guided_next = {}
            guided_coach.stop()
            board.tutorial_target = TerrainBoard.NO_FOCUS
            _defer_web_semantics_sync()
        return
    var next := GuidedLesson.next(self, guided)
    var revealing := Time.get_ticks_msec() < guided_reveal_until or Engine.get_process_frames() < guided_reveal_frame
    # The view goes with a hero who walks, so a list can come to lie over the place the lesson asks for (#906). A place that
    # is off the screen comes back only for a new request: another target, or new words after a walk. New words alone move
    # nothing: they also come when the player looks at another square.
    var stands: Vector2i = guided.army().get("tile", TerrainBoard.NO_FOCUS)
    var worded: bool = next.get("text") != guided_next.get("text")
    var asked: bool = next.get("tile") != guided_next.get("tile") or next.get("control") != guided_next.get("control")
    if asked or stands != guided_stood:
        guided_reveal_far = asked or worded or (revealing and guided_reveal_far)
        guided_reveal_until = Time.get_ticks_msec() + 700
        guided_reveal_frame = Engine.get_process_frames() + 3 * GUIDED_SYNC_FRAMES
        guided_stood = stands
        revealing = true
    if revealing and (guided_reveal_far or (next.has("tile") and guided_target_covered(next.tile))):
        _guided_reveal(next)
    if next == guided_next and guided_bar.shows(guided.current(), guided_done):
        return
    var moved: bool = next.get("tile") != guided_next.get("tile") or next.get("control") != guided_next.get("control")
    guided_next = next
    guided_bar.show_step(guided.current(), next.text, guided_done)
    guided_bar.restart_button.visible = (guided_resumed or guided_went_back) and board_and_controls.visible
    if moved:
        board.tutorial_target = next.get("tile", TerrainBoard.NO_FOCUS)
        board.queue_redraw()
    _defer_web_semantics_sync()

## Brings what the lesson asks for into view.
func _guided_reveal(next: Dictionary) -> void:
    if next.has("tile"):
        if not _guided_in_sight(next.tile):
            # The card with the last gain can reach the middle, and at the edge of the map the view cannot go further up: then sideways.
            for aside: Vector2i in [Vector2i.ZERO, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.LEFT * 2, Vector2i.RIGHT * 2,
                    Vector2i.LEFT * 4, Vector2i.RIGHT * 4, Vector2i.ZERO]:
                board.look_at_tile(next.tile + aside)
                if _guided_in_sight(next.tile):
                    return
            if _guided_covers(GainNotice.current(map_shell), next.tile):  # on a phone it is about as wide as the map
                GainNotice.dismiss(map_shell)
    elif next.has("control"):
        var parent: Node = next.control.get_parent()
        while parent != null and parent != self:
            if parent is ScrollContainer:
                parent.ensure_control_visible(next.control)
            parent = parent.get_parent()

## Whether the whole square is on the screen and nothing lies over it.
func _guided_in_sight(tile: Vector2i) -> bool:
    var seen: Vector2 = board.tile_screen_rect(tile).size
    return minf(seen.x, seen.y) >= board._cell_size() - 1.0 and not guided_target_covered(tile)

## Whether the hero list, the city list or the card with the last gain lies over the square the lesson asks for.
func guided_target_covered(tile: Vector2i = guided_next.get("tile", TerrainBoard.NO_FOCUS)) -> bool:
    return [hero_column, city_column, GainNotice.current(map_shell)].any(_guided_covers.bind(tile))

func _guided_covers(cover: Control, tile: Vector2i) -> bool:
    var target: Rect2 = board.tile_screen_rect(tile)
    return target.has_area() and cover != null and cover.is_visible_in_tree() and cover.get_global_rect().intersects(target.grow(-1.0))

## Where the coach points: the square or the button the lesson asks for next.
func _guided_target_rect() -> Rect2:
    if guided == null:
        return Rect2()
    if Engine.get_process_frames() % GUIDED_SYNC_FRAMES == 0:
        _guided_sync()
    guided_coach.bottom_inset = maxf(0.0, guided_coach.size.y - guided_bar.get_global_rect().position.y) if guided_bar.is_visible_in_tree() else 0.0
    battle_report.below = guided_bar.size.y + 12.0
    guided_coach.from_below = not board.combat_preview.is_empty()  # the forecast stands above the square
    if guided_next.has("tile"):
        return board.tile_screen_rect(guided_next.tile) if board.is_visible_in_tree() else Rect2()
    var control: Variant = guided_next.get("control")
    if not is_instance_valid(control) or not control.is_visible_in_tree():
        return Rect2()
    var target: Rect2 = control.get_global_rect()
    if control.get_window() != get_window():
        target.position += Vector2(control.get_window().position)  # inside a dialog
    return target

## Next: shows the tap, then does exactly what that tap does.
func _guided_continue() -> void:
    if guided == null or guided_coach.tapping():
        return
    _guided_sync()
    if guided.finished:
        _leave_tutorial()
        return
    var press := [guided_next.text, state.snapshot().hash()]
    guided_presses.append(press)
    var known: bool = guided_next.has("tile") or guided_next.has("control") or guided_next.has("close")
    if not known or guided_presses.count(press) > 3:  # the same tap again and again without effect: no way on from here
        var step := guided.index
        guided.rewind()
        guided_done = tr("Back at the beginning of this step.") if guided.index == step else tr("Back at an earlier step, to try another way.")
        guided_went_back = true
        _guided_begin()
        return
    guided_done = ""
    guided_resumed = false
    guided_coach.tap(_guided_press.bind(guided_next))

func _guided_press(next: Dictionary) -> void:
    _guided_sync()
    if guided == null or next != guided_next:
        return  # the player was faster
    if next.has("tile"):
        board.tile_pressed.emit(next.tile)
    elif next.has("control"):
        if is_instance_valid(next.control) and next.control.is_visible_in_tree() and not next.control.disabled:
            next.control.pressed.emit()
    else:
        _close_guided_screens()
        _hide_start_menu()  # Settings or the Game Guide
        _close_reward()
    _guided_sync()

func _open_tutorial_options() -> void:
    _hide_tutorial_panels()
    _show_reward(tr("Tutorial Options"))
    _add_reward_choice(tr("Back to Map"), _close_reward)
    if state.fragment_count(1) == Tutorial.Map.FRAGMENT_COUNT:
        _add_reward_choice(tr("Pursue Crown Victory"), _choose_tutorial_route.bind("Crown"))
        _add_reward_choice(tr("Pursue Steel Victory"), _choose_tutorial_route.bind("Steel"))
    _add_reward_choice(tr("Restart Tutorial"), _start_tutorial)
    _add_reward_choice(tr("Return to Main Menu"), _leave_tutorial)

func _choose_tutorial_route(route: String) -> void:
    tutorial.victory_route = route
    _close_reward()

func _hide_tutorial_panels() -> void:
    for panel: Control in [troop_panel, split_panel, exchange_panel, battle_report, recruitment_panel,
            kingdom_overview, excavation_panel, handoff, neutral_confirmation, report_history]:
        panel.hide()
    recruiting_at_neutral = false
    kingdom_detail = false
    city_from_hero = false
    if settlement_management.visible:
        _close_settlement_management()

func _leave_tutorial() -> void:
    _hide_tutorial_panels()
    tutorial = null
    if guided != null:
        _close_guided_screens()
        guided = null
        guided_next = {}
        battle_report.below = 0.0
    guided_coach.stop()
    guided_bar.hide()
    tutorial_bar.hide()
    state = pre_lesson_state if pre_lesson_state != null else GameState.new()
    pre_lesson_state = null
    board.state = state
    board.focus_region(TerrainBoard.NO_FOCUS, true)
    _clear_selection()
    _refresh()
    _open_main_menu()

func _refresh_tutorial() -> void:
    if tutorial:
        tutorial_hint.text = tutorial.instruction(self)
        board.tutorial_target = tutorial.target
    elif guided == null:
        board.tutorial_target = TerrainBoard.NO_FOCUS
    board.queue_redraw()

func _restart_campaign(scenario_id: String, starter: int) -> void:
    reward_panel.hide()
    _forget_gains()
    watchtower_visits.clear()
    state.reset(starter, scenario_id)
    seat_views.clear()
    board.focus_region(TerrainBoard.NO_FOCUS, true)
    _clear_selection()
    _focus_campaign_region()
    _refresh()
    _present_new_campaign()

## Opens a newly created campaign on its first turn, after the story (#898, #923).
func _present_new_campaign() -> void:
    if state.campaign_id <= 0:
        state.campaign_id = randi_range(1, 2147483647)
    autosave_warning = ""
    _mark_progress()
    _autosave()
    if show_campaign_introduction and CampaignIntroduction.enabled(start_menu.preference_path):
        campaign_introduction.preference_path = start_menu.preference_path
        board_and_controls.hide()
        campaign_introduction.open(ui_unit)
    else:
        _begin_first_turn()

func _replay_story() -> void:
    start_menu.hide()
    campaign_introduction.open(ui_unit, true)

func _introduction_finished() -> void:
    if campaign_introduction.replay:
        start_menu.open_legend()
    else:
        _begin_first_turn()

func _begin_first_turn() -> void:
    menu_backdrop.hide()
    var pass_first := opens_with_handoff
    opens_with_handoff = false
    device_seat = 0
    read_turn = Vector2i(-1, -1)
    opening_day = true
    presented_daily_turn_scope = Vector2i(-1, -1)
    opening_rival_turn = state.is_computer_turn()
    if pass_first or state.is_computer_turn():
        _fit_panels()
        _begin_handoff()
    else:
        device_seat = state.player
        if not _open_day_report():
            board_and_controls.show()

## With an army selected, tapping a friend it can walk to plans that walk instead of switching to the friend (#599).
func _can_join_friend(army: Dictionary, tile: Vector2i) -> bool:
    if not board.selected or army.is_empty() or army.tile == tile:
        return false
    if tutorial:
        # Earlier lessons ask the player to select the Ranger by tapping it; only the last one brings the two together.
        return state.buried_relic_recovered and tile == GameState.TutorialScenario.BURIAL_TILE \
            and board.reachable.has(tile)
    return not state.preview_route(state.player, tile).is_empty()

## Another selected hero has a way to the gate and movement left to take a first step on it today.
func _can_set_out(gate: Vector2i) -> bool:
    var army: Dictionary = state.selected_army(state.player)
    return _can_join_friend(army, gate) and state.preview_route(state.player, gate).stops.front().tile != army.tile

## The gate of the player's own city on this square, or NO_FOCUS. Both squares must be known.
func _own_city_at(tile: Vector2i) -> Vector2i:
    var gate: Vector2i = state.footprint_cells.get(tile, tile)
    return gate if state.settlement_at(gate).get("owner", -1) == state.player \
        and state.tile_visibility(state.player, tile) != GameState.Visibility.UNEXPLORED \
        and state.tile_visibility(state.player, gate) != GameState.Visibility.UNEXPLORED else TerrainBoard.NO_FOCUS

## Opening a city gives no order: the way shown by the first tap goes away, and the selection stays.
func _open_city_from_map(gate: Vector2i, tab := SettlementManagement.TAB_CITY) -> void:
    var pending: Dictionary = state.actions.status(state, state.player, "")
    if pending.blocked != "" and not is_same(pending.required, gate):
        _focus_queue_requirement()
        return
    _clear_encounter_preview()
    _show_settlement_management(gate, false, tab)

## Holding an own city opens it, whoever is selected (#932), and holding an enemy hero the battle estimate (#969).
## False on every other square, which shows its note.
func _hold_square(tile: Vector2i) -> bool:
    if tutorial or handoff.visible or enemy_turn_running:
        return false
    var gate := _own_city_at(tile)
    if gate == TerrainBoard.NO_FOCUS:
        return _open_battle_estimate(tile)
    _close_unit_popup()
    _last_tap_key = ""
    _open_city_from_map(gate)
    return true

## Takes the map to the place the obelisks tell of, also when nobody has seen that land yet (#897).
func _show_burial_site() -> void:
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    if not state.terrain.has(burial):
        return
    burial_shown = true
    map_focus_tile = burial
    inspecting_settlement = false
    board.fly_to(burial)
    _refresh(tr("Buried relic here · Go closer to find a way") if state.tile_visibility(state.player, burial) == GameState.Visibility.UNEXPLORED
        else tr("Buried relic: dig on the marked square."))

func _on_tile_pressed(tile: Vector2i) -> void:
    if handoff.visible:
        return
    _close_unit_popup()  # the map answers a touch with a hint where the stack card lies
    # Revisit the same square to select a hero, attack or plan a route normally.
    if tile != _located_obelisk:
        _located_obelisk = TerrainBoard.NO_FOCUS
    if not tutorial and tile != _located_obelisk and state.has_fragment(state.player, tile) and state.army_id_at(state.player, tile) == 0:
        var burial: Vector2i = state.revealed_burial_tile(state.player)
        if state.terrain.has(burial):
            _last_tap_key = ""
            _located_obelisk = tile
            _show_burial_site()
            return
    # A double tap on any square of an own city sends the selected hero there (owner, 2026-12-30, #932). With nobody to
    # send, it opens the city, also when a hero stands in it (TAD 31.3).
    var own_city := TerrainBoard.NO_FOCUS if tutorial else _own_city_at(tile)
    if own_city != TerrainBoard.NO_FOCUS and _register_tap("place%d_%d" % [own_city.x, own_city.y]) \
            and not _can_set_out(own_city):
        _open_city_from_map(own_city)
        return
    if board.selected and not tutorial and state.tile_visibility(state.player, tile) != GameState.Visibility.UNEXPLORED:
        var gate: Vector2i = state.footprint_cells.get(tile, tile)
        if state.tile_visibility(state.player, gate) != GameState.Visibility.UNEXPLORED:
            tile = gate
    var army: Dictionary = state.selected_army(state.player)
    attack_tile = Vector2i(-1, -1)
    encounter_step = TerrainBoard.NO_FOCUS
    var army_id: int = state.army_id_at(state.player, tile)
    var settlement_gate: Vector2i = state.footprint_cells.get(tile, tile)
    if own_city == TerrainBoard.NO_FOCUS:
        if army_id == 0:
            _last_tap_key = ""  # a move/attack tap ends any pending double-tap
        elif not tutorial and _register_tap("tile%d_%d" % [tile.x, tile.y]) and board.selected and army.get("tile") == tile:
            _open_selected_details()
            return
    if army_id == 0 and state.settlement_at(settlement_gate).is_empty() and not board.selected and not tutorial \
            and not inspecting_settlement and not army.is_empty():
        # The map responds to the very first touch (TAD 31.2, #464): with nothing selected, the active
        # hero is engaged implicitly so a destination tap previews, attacks or recruits immediately.
        var active_id: int = state.army_id_at(state.player, army.tile)
        if active_id != 0 and state.actions.select(state, state.player, active_id):
            board.selected = true
            if not army.heroes.any(func(hero: Dictionary): return hero.id == carousel_selected_hero_id):
                carousel_selected_hero_id = army.heroes.front().id if not army.heroes.is_empty() else 0
    if army_id != 0 and not _can_join_friend(army, tile):
        if not tutorial and not state.actions.select(state, state.player, army_id):
            _focus_queue_requirement()
            return
        var explicit_navigation: bool = map_focus_tile != TerrainBoard.NO_FOCUS or not board.selected \
            or army_id != state.army_id_at(state.player, army.get("tile", TerrainBoard.NO_FOCUS))
        if explicit_navigation:
            board.focus_region(tile, true)
        map_focus_tile = TerrainBoard.NO_FOCUS
        inspecting_settlement = false
        board.selected = true
        state.select_army(state.player, army_id)
        if not army.heroes.any(func(hero: Dictionary): return hero.id == carousel_selected_hero_id):
            carousel_selected_hero_id = army.heroes.front().id if not army.heroes.is_empty() else 0
        preview_destination = Vector2i(-1, -1)
        combat_preview_tile = Vector2i(-1, -1)
        _refresh()
    elif board.selected:
        # First tap on a battle target previews the route and the forecast; the second tap attacks, unless the
        # forecast is a defeat or unknown, which needs the confirmation dialog (#503, #562).
        var combat: Dictionary = {} if tutorial else state.preview_combat_route(state.player, tile)
        # A settlement is attacked from beside it: the second tap first walks the previewed road to its gate.
        var siege_road: Array = combat.path.slice(0, -1) if combat.get("siege", false) else []
        var target: bool = combat.get("kind", "") == "target"
        # An army willing to join can be fought as well, so its first tap shows the forecast too; the second its offer.
        var neutral_order: Dictionary = state.inspect_neutral_offer(state.player, tile)
        if target or (neutral_order.has("target") and not tutorial):
            var tap := [tile, army.tile, state.army_id_at(state.player, army.tile),
                state.battle_forecast(state.player, tile).get("category", "")]
            if combat_preview_tile != tile or combat_tap != tap:
                combat_preview_tile = tile
                combat_tap = tap
                preview_destination = Vector2i(-1, -1)
                _refresh()
                return
        combat_preview_tile = Vector2i(-1, -1)
        if not siege_road.is_empty():
            preview_destination = siege_road.back()
            _refresh()
            _follow_preview(true)
            if pending_interceptions.is_empty() and board_and_controls.visible and not reward_panel.visible:
                if state.can_attack_settlement(state.player, tile):
                    attack_tile = tile
                    _open_attack_confirmation()
                elif state.selected_army(state.player).get("tile", tile) == siege_road.back():
                    _refresh(tr("At the gate, but not enough movement left to attack today."))
            return
        if neutral_order.has("target"):
            preview_destination = Vector2i(-1, -1)
            attack_tile = tile
            _open_neutral_preview(neutral_order)
            return
        var field_order: Dictionary = state.preview_targeted_attack(state.player, tile)
        if field_order.has("target"):
            preview_destination = Vector2i(-1, -1)
            attack_tile = tile
            encounter_step = TerrainBoard.NO_FOCUS
            _open_attack_confirmation(field_order, target)
            return
        if _visible_adjacent_hostile(tile):
            preview_destination = Vector2i(-1, -1)
            attack_tile = tile
            encounter_step = TerrainBoard.NO_FOCUS
            _open_attack_confirmation({}, target)
            return
        if state.can_attack_army(state.player, tile) or state.can_attack_settlement(state.player, tile) \
                or state.can_attack_neutral(state.player, tile):
            preview_destination = Vector2i(-1, -1)
            attack_tile = tile
            var estimate: String = state.attack_estimate(state.player, tile)
            _refresh("Estimated difficulty · %s" % estimate if not estimate.is_empty() else "Attack this target?")
            if state.neutral_offer(state.player, tile).is_empty():
                _open_attack_confirmation()
            return
        if tutorial and board.reachable.has(tile):
            preview_destination = Vector2i(-1, -1)
            var danger: Array = state.known_interceptors(state.player, tile)
            if not danger.is_empty() and state.direction_cost(state.player, tile - army.tile) > 0:
                encounter_step = tile
                encounter_ids.assign(danger)
                attack_tile = danger.front()
                _refresh()
                return
            var original_id: int = state.army_id_at(state.player, army.tile)
            var moved: bool = state.move_hero(state.player, tile)
            if moved:
                Sounds.play("step")
            _after_movement(_movement_result(army.tile != tile, moved), original_id)
        elif tile == preview_destination and not board.preview.is_empty():
            if _can_set_out(tile):
                _last_tap_key = ""  # the order is given: another quick tap must not open the city as well
            _follow_preview()  # a second tap on the previewed destination confirms it (TAD 31.2)
        else:
            preview_destination = tile
            var seen: Dictionary = {} if tutorial else state.battle_forecast(state.player, tile)
            _refresh(tr("No known route to that tile.") if seen.is_empty() \
                else tr("%s · Out of sight. Scout closer.") % _forecast_label(seen.category) \
                if state.tile_visibility(state.player, tile) != GameState.Visibility.VISIBLE \
                else tr("%s · No way to reach it now.") % _forecast_label(seen.category))
    elif not tutorial:
        # A discovered wall may select its gate only when both cells are known.
        # Otherwise the gate's location would leak through the camera and HUD.
        var gate: Vector2i = state.footprint_cells.get(tile, tile)
        if state.tile_visibility(state.player, tile) == GameState.Visibility.UNEXPLORED:
            return
        var settlement_hint := _scouted_settlement_hint(gate)
        if not settlement_hint.is_empty():
            var settlement: Dictionary = state.settlement_at(gate)
            if state.tile_visibility(state.player, gate) == GameState.Visibility.VISIBLE \
                    and settlement.get("owner") == state.player \
                    and not state.actions.select(state, state.player, gate):
                _focus_queue_requirement()
                return
            map_focus_tile = gate
            inspecting_settlement = true
            board.focus_region(gate, true)
            _refresh()

func _scouted_settlement_hint(tile: Vector2i) -> String:
    var visibility: int = state.tile_visibility(state.player, tile)
    if visibility == GameState.Visibility.UNEXPLORED:
        return ""
    var settlement: Dictionary = state.settlement_at(tile)
    if settlement.is_empty():
        return ""
    var owner: int = state.scouted_settlement_owner(state.player, settlement)
    var affiliation := tr("Owner unknown")
    if owner == 0:
        affiliation = tr("Neutral")
    elif state.factions.has(owner):
        affiliation = state.faction_label(owner)
    var label := tr("%s · %s (last seen)") if visibility == GameState.Visibility.EXPLORED else tr("%s · %s")
    return label % [state.settlement_name(settlement), affiliation]

func _step_direction(direction: Vector2i) -> void:
    if handoff.visible or not board.selected:
        return
    if direction == Vector2i.ZERO:
        _clear_selection()
        _refresh()
        return
    var destination: Vector2i = state.selected_army(state.player).tile + direction
    var neutral_order: Dictionary = state.inspect_neutral_offer(state.player, destination)
    if neutral_order.has("target"):
        attack_tile = destination
        encounter_step = TerrainBoard.NO_FOCUS
        encounter_ids.clear()
        _open_neutral_preview(neutral_order)
        return
    if _visible_adjacent_hostile(destination) or _is_adjacent_hostile(destination):
        attack_tile = destination
        encounter_step = TerrainBoard.NO_FOCUS
        encounter_ids.clear()
        if state.neutral_offer(state.player, destination).is_empty():
            _open_attack_confirmation()
        else:
            _refresh()
        return
    if not tutorial and state.direction_cost(state.player, direction) > 0 \
            and _risky_zone(state.known_interceptors(state.player, destination), destination):
        _open_zone_confirmation(destination)
        return
    var original_id: int = state.army_id_at(state.player, state.selected_army(state.player).tile)
    if state.move_direction(state.player, direction):
        Sounds.play("step")
        preview_destination = Vector2i(-1, -1)
        attack_tile = Vector2i(-1, -1)
        encounter_step = TerrainBoard.NO_FOCUS
        _after_movement(_movement_result(), original_id)
        _offer_dig_stop(destination)
        _offer_exchange(original_id, destination)

## `on_the_way`: the walk only leads up to a battle question, so meeting an own hero there opens nothing.
func _follow_preview(on_the_way := false) -> void:
    if handoff.visible or board.preview.is_empty():
        return
    if _ask_before_guardian_zone(on_the_way):
        return
    var today_stop: Vector2i = board.preview.stops.front().tile
    var start: Vector2i = state.selected_army(state.player).tile
    var original_id: int = state.army_id_at(state.player, start)
    if today_stop == start:
        _refresh(tr("Not enough movement left today. End the turn to continue."))
        return
    var target := preview_destination
    var reached: Vector2i = state.follow_route(state.player, preview_destination)
    if reached != start:
        Sounds.play("step")
    preview_destination = Vector2i(-1, -1)
    _after_movement(_movement_result(reached != today_stop and reached != state.revealed_burial_tile(state.player), reached != start), original_id)
    if reached != start:
        _offer_dig_stop(target, Callable(), Callable(), on_the_way)
        if reached == target and not on_the_way:
            _offer_exchange(original_id, target)

## A route that ends today in a guardian zone starts a battle there. With a defeat or an unknown outcome ahead the
## hero stops one square short and the player decides in the attack confirmation.
func _ask_before_guardian_zone(on_the_way: bool) -> bool:
    var guards: Array = board.preview.get("encounters", [])
    var path: Array = board.preview.get("path", [])
    if tutorial or guards.is_empty() or board.preview.today != path.size():
        return false
    if not _risky_zone(guards, path.back()):
        return false
    if path.size() > 1:
        preview_destination = path[-2]
        _refresh()
        _follow_preview(true)
        # A dig site on the way asks its own question. One at a time: moving on shows the battle again.
        var dig := get_node_or_null("ExcavationSite") as ConfirmationDialog
        if dig != null and dig.visible:
            dig.get_cancel_button().pressed.connect(func() -> void:
                if board_and_controls.visible and pending_interceptions.is_empty():
                    preview_destination = path.back()
                    _refresh())
            return true
        if not pending_interceptions.is_empty() or not board_and_controls.visible or reward_panel.visible \
                or state.selected_army(state.player).get("tile") != path[-2]:
            return true
    _open_zone_confirmation(path.back(), on_the_way)
    return true

## The forecast categories of the fights that start on this square, one for each guard.
func _zone_forecasts(guards: Array, tile: Vector2i) -> Array:
    return guards.map(func(guard: Vector2i) -> String:
        return GameState.CombatPrediction.category(state.engagement_prediction(state.player, guard, tile)))

## Several guards fight one after another, and each forecast assumes an army without losses, so they always ask.
func _risky_zone(guards: Array, tile: Vector2i) -> bool:
    return guards.size() > 1 or _zone_forecasts(guards, tile).any(func(category: String) -> bool:
        return category not in FAVORABLE_FORECASTS)

## Asks about every guard known now: the walk to this point may have discovered another one.
func _open_zone_confirmation(tile: Vector2i, on_the_way := false) -> void:
    encounter_on_the_way = on_the_way
    var guards: Array = state.known_interceptors(state.player, tile)
    _clear_encounter_preview()
    if guards.is_empty():
        _refresh()
        return
    encounter_step = tile
    encounter_ids.assign(guards)
    attack_tile = guards.front()
    _open_attack_confirmation()

func _join_neutrals() -> void:
    if handoff.visible:
        return
    _open_neutral_quote()

func _open_neutral_preview(order: Dictionary) -> void:
    if handoff.visible or not order.has("target"):
        return
    neutral_preview = order.duplicate(true)
    neutral_quote.clear()
    attack_tile = order.target
    board_and_controls.hide()
    neutral_confirmation.known_power = state.known_army_power(state.player, attack_tile)
    neutral_confirmation.open_preview(neutral_preview, state.can_attack_neutral(state.player, attack_tile))
    _refresh_tutorial()
    _sync_web_semantics()

func _open_neutral_quote(changed := false) -> void:
    var quote: Dictionary = state.neutral_offer(state.player, attack_tile)
    if quote.is_empty():
        board_and_controls.show()
        _refresh(tr("The offer is no longer available. Select it again."))
        return
    neutral_preview.clear()
    neutral_quote = quote.duplicate(true)
    board_and_controls.hide()
    neutral_confirmation.open_quote(neutral_quote, state.can_attack_neutral(state.player, attack_tile), changed)
    _refresh_tutorial()
    _sync_web_semantics()

func _cancel_neutral_confirmation() -> void:
    neutral_preview.clear()
    neutral_quote.clear()
    board_and_controls.show()
    _refresh()
    _show_gold_found()

func _attack_neutral_offer() -> void:
    neutral_preview.clear()
    neutral_quote.clear()
    board_and_controls.show()
    _open_attack_confirmation()

func _confirm_neutral_offer() -> void:
    board_and_controls.show()
    if not neutral_quote.is_empty():
        var accepted := neutral_quote.duplicate(true)
        neutral_quote.clear()
        if state.confirm_neutral_recruitment(state.player, attack_tile, accepted):
            _clear_encounter_preview()
            _after_movement(tr("Neutral troops joined your army."))
        else:
            _open_neutral_quote(true)
        return
    if neutral_preview.is_empty():
        return
    var accepted := neutral_preview.duplicate(true)
    neutral_preview.clear()
    attacking_army_id = accepted.army
    _handle_neutral_approach_result(state.commit_neutral_approach(state.player, attack_tile, accepted))

## The army that continues an order comes into view first, when another hero or a city was selected.
func _show_ordered_army(army_id: int) -> void:
    if not board.selected or camera_army_id != army_id:
        _focus_queue_army(army_id)
        _refresh()

func _continue_neutral_approach() -> void:
    var intent: Dictionary = state.neutral_approach_intent(state.player)
    if handoff.visible or intent.is_empty():
        return
    if not state.actions.select(state, state.player, intent.army, ""):
        _focus_queue_requirement()
        return
    _show_ordered_army(intent.army)
    attacking_army_id = intent.army
    attack_tile = intent.target
    _handle_neutral_approach_result(state.continue_neutral_approach(state.player))

func _cancel_neutral_approach() -> void:
    if not handoff.visible and state.cancel_neutral_approach(state.player):
        _refresh(tr("Offer approach canceled."))

func _handle_neutral_approach_result(result: Dictionary) -> void:
    match result.status:
        "dig_stop":
            _refresh()
            _offer_dig_stop(attack_tile, _continue_neutral_approach, _cancel_neutral_approach)
        "contact":
            _open_neutral_quote()
        "day_stop":
            _after_movement(tr("Approach paused for the day. Continue on a later turn."), attacking_army_id)
        "intercepted":
            _after_movement(tr("The approach was intercepted."), attacking_army_id)
        "reconfirm":
            var updated: Dictionary = result.get("preview", {})
            if updated.has("target"):
                _open_neutral_preview(updated)
            else:
                _refresh(tr("Offer or route changed. Select an available offer again."))
        "pending":
            _refresh(tr("Resolve the pending %s decision first.") % result.get("reason", ""))
        _:
            _refresh(tr("The approach could not proceed. Review the offer and route."))

func _is_adjacent_hostile(tile: Vector2i) -> bool:
    return state.can_attack_army(state.player, tile) or state.can_attack_settlement(state.player, tile) \
        or state.can_attack_neutral(state.player, tile) or state.can_attack_tower(state.player, tile)

# Observation is separate from command legality: an enemy remains identifiable
# when the attacker lacks movement or the final step is otherwise blocked.
func _visible_adjacent_hostile(tile: Vector2i) -> bool:
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty() or state.tile_visibility(state.player, tile) != GameState.Visibility.VISIBLE:
        return false
    var offset: Vector2i = (tile - army.tile).abs()
    if maxi(offset.x, offset.y) != 1:
        return false
    var tower: Dictionary = state.known_towers(state.player).get(tile, {})
    if tower.get("staffed", false) and tower.owner != state.player:
        return true
    var settlement: Dictionary = state.settlement_at(tile)
    if not settlement.is_empty() and state.scouted_settlement_owner(state.player, settlement) != state.player:
        return true
    var site: Dictionary = state.locations.get(tile, {})
    if site.get("guarded", false) and not site.get("guardians", {}).is_empty() and not site.has("join_offer"):
        return true
    for faction_id in state.factions:
        if faction_id != state.player and state.army_id_at(faction_id, tile) != 0:
            return true
    return false

## The prediction for the attack being confirmed, on the square where that battle would be fought.
func _attack_forecast() -> Dictionary:
    return state.engagement_prediction(state.player, attack_tile, encounter_step)

func _open_attack_confirmation(order: Dictionary = {}, second_tap := false) -> void:
    if handoff.visible or not board.selected or state.selected_army(state.player).is_empty():
        return
    if order.is_empty() and encounter_step == TerrainBoard.NO_FOCUS:
        order = state.preview_targeted_attack(state.player, attack_tile)
        if not order.has("target"):
            order = {}
    if order.is_empty() and encounter_step == TerrainBoard.NO_FOCUS \
            and not _visible_adjacent_hostile(attack_tile) and not _is_adjacent_hostile(attack_tile):
        return
    targeted_attack_order = order.duplicate(true)
    confirmed_attack_army = state.selected_army(state.player).duplicate(true)
    attacking_army_id = state.army_id_at(state.player, confirmed_attack_army.tile)
    confirmed_attack_forecast = order.prediction if order.has("prediction") else _attack_forecast()
    var target_name := tr("Army at %d, %d") % [attack_tile.x, attack_tile.y]
    if order.get("target", {}).get("kind") == "tower" or state.can_attack_tower(state.player, attack_tile):
        target_name = tr("Watchtower at %d, %d") % [attack_tile.x, attack_tile.y]
    elif not state.settlement_at(attack_tile).is_empty() and _visible_adjacent_hostile(attack_tile):
        target_name = state.settlement_name(state.settlement_at(attack_tile))
    elif state.tile_visibility(state.player, attack_tile) == GameState.Visibility.VISIBLE \
            and state.locations.get(attack_tile, {}).get("guarded", false):
        var neutral_name := tr("Neutral army")
        if confirmed_attack_forecast.get("tier", GameState.CombatPrediction.Tier.POOR) > GameState.CombatPrediction.Tier.POOR:
            neutral_name = str(state.locations[attack_tile].get("name", neutral_name))
        target_name = neutral_name + " (%d, %d)" % [attack_tile.x, attack_tile.y]
    var note := ""
    var can_confirm := true
    var approaches := false
    if not order.is_empty():
        can_confirm = order.status in ["ready", "approach"]
        approaches = not order.get("route", {}).is_empty()
        if can_confirm:
            note = tr("Expected contact: Day %d. Movement may stop earlier if a danger appears.") % order.contact_day
        elif order.status == "pending":
            note = tr("Resolve the pending %s decision first.") % order.reason
        elif order.status == "insufficient":
            note = tr("Not enough movement to begin the approach this turn.")
        elif order.get("reason") == "guardian":
            note = tr("A known guardian blocks the approach and needs separate confirmation.")
        elif order.get("reason") == "several":
            note = tr("Several enemies guard the way there. Tap a square beside them to face them all.")
        else:
            note = tr("No legal approach is currently available.")
    elif encounter_step == TerrainBoard.NO_FOCUS and not _is_adjacent_hostile(attack_tile):
        can_confirm = false
        var reach: Dictionary = state.attack_movement(state.player, attack_tile)
        note = (tr("Not enough movement. ") + reach.reason if reach.required_units > 0 else reach.reason) if not reach.reason.is_empty() else tr("Not enough movement or terrain prevents this attack.")
    var bonus := _watch_defense_note(attack_tile)
    if not bonus.is_empty():
        note = bonus if note.is_empty() else note + "\n" + bonus
    var category: String = GameState.CombatPrediction.category(confirmed_attack_forecast)
    if second_tap and can_confirm and not tutorial and category in FAVORABLE_FORECASTS \
            and order.get("status", "ready") == "ready":
        _confirm_attack()
        return
    _prepare_attack_window(attack_tile)
    attack_confirmation.open(confirmed_attack_army, target_name, confirmed_attack_forecast,
        _known_protected_reward_labels(attack_tile), note, can_confirm, approaches, state.factions[state.player].civilization)
    if category in ["likely_defeat", "crushing_defeat"]:
        attack_confirmation.confirm_button.text = tr("Attack Anyway")
    _refresh_tutorial()
    _sync_web_semantics()

## The window of an attack for reading only: what a tap on this enemy hero would forecast for the selected army, from any
## distance and without an order (#969). Like a tap, it takes the active army when nothing is selected. False without
## an enemy hero in sight here or an own army to compare with.
func _open_battle_estimate(tile: Vector2i) -> bool:
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty() or state.army_faction_seen(state.player, tile) == 0:
        return false
    var town: Dictionary = state.settlement_at(tile)
    var order: Dictionary = state.preview_targeted_attack(state.player, tile) if town.is_empty() else {}
    var prediction: Dictionary = order.get("prediction", {})
    if prediction.is_empty():
        prediction = state.engagement_prediction(state.player, tile)
    if prediction.is_empty():
        return false
    _close_unit_popup()
    _last_tap_key = ""
    _prepare_attack_window(tile)
    attack_confirmation.open_estimate(army, tr("Army at %d, %d") % [tile.x, tile.y] if town.is_empty() else state.settlement_name(town),
        prediction, _watch_defense_note(tile), state.factions[state.player].civilization)
    _sync_web_semantics()
    return true

func _prepare_attack_window(tile: Vector2i) -> void:
    board_and_controls.hide()
    attack_confirmation.show_power(state.army_power(state.player, state._selected_armies.get(state.player, 0)),
        state.known_army_power(state.player, tile), not state.settlement_at(tile).is_empty())
    attack_confirmation.enemy_kingdom = _kingdom_seen_at(tile)

func _watch_defense_note(tile: Vector2i) -> String:
    var tower: Dictionary = state.known_towers(state.player).get(tile, {})
    if tower.is_empty() or state.tile_visibility(state.player, tile) != GameState.Visibility.VISIBLE:
        return ""
    return tr("Watchtower defense: +%d.") % int(tower.get("defense", 0))

func _known_protected_reward_labels(guardian: Vector2i) -> Array[String]:
    var labels: Array[String] = []
    for reward: Dictionary in state.known_protected_rewards(state.player, guardian):
        var kind := tr("Object")
        match reward.kind:
            GameState.Landmark.FRAGMENT:
                kind = tr("Obelisk")
            GameState.Landmark.IMPROVEMENT:
                kind = tr("Improvement site")
            GameState.Landmark.ARTIFACT:
                kind = tr("Crown Relic") if reward.ultimate else tr("Artifact")
            GameState.Landmark.CHEST:
                kind = tr("Treasure chest")
            GameState.Landmark.GOLD:
                kind = tr("Gold pile")
            GameState.Landmark.TOME:
                kind = tr("Ancient Tome")
            GameState.Landmark.RECRUITMENT:
                kind = tr("Recruitment site")
        var tile: Vector2i = reward.tile
        var label := tr("%s at %d, %d") % [kind, tile.x, tile.y]
        if reward.remembered:
            label += tr(" (last seen)")
        labels.append(label)
    return labels

func _cancel_attack_confirmation() -> void:
    board_and_controls.show()
    _refresh()
    _show_gold_found()

func _confirm_attack() -> void:
    board_and_controls.show()
    if not targeted_attack_order.is_empty():
        var result: Dictionary = state.commit_targeted_attack(state.player, attack_tile, targeted_attack_order)
        targeted_attack_order.clear()
        _handle_targeted_attack_result(result)
        return
    var current := _attack_forecast()
    if confirmed_attack_army != state.selected_army(state.player) or current != confirmed_attack_forecast \
            or (encounter_step == TerrainBoard.NO_FOCUS and not _is_adjacent_hostile(attack_tile)):
        _refresh(tr("Attack changed. Review it again."))
        return
    if encounter_step == TerrainBoard.NO_FOCUS:
        var other_guardians: Array = state.known_guardians(state.player, attack_tile)
        other_guardians.erase(attack_tile)
        if not other_guardians.is_empty():
            _refresh(tr("Another known guardian can intercept. Choose another approach."))
            return
    _attack_army()

func _continue_attack_order() -> void:
    var intent: Dictionary = state.targeted_attack_intent(state.player)
    if handoff.visible or intent.is_empty():
        return
    if not state.actions.select(state, state.player, intent.army, ""):
        _focus_queue_requirement()
        return
    _show_ordered_army(intent.army)
    attacking_army_id = intent.army
    attack_tile = intent.target.tile
    encounter_step = TerrainBoard.NO_FOCUS
    _handle_targeted_attack_result(state.continue_targeted_attack(state.player))

func _cancel_attack_order() -> void:
    if not handoff.visible and state.cancel_targeted_attack(state.player):
        _refresh(tr("Attack order canceled."))

func _handle_targeted_attack_result(result: Dictionary) -> void:
    match result.status:
        "dig_stop":
            _refresh()
            _offer_dig_stop(attack_tile, _continue_attack_order, _cancel_attack_order)
        "attacked":
            _present_attack_result(result.battle)
        "day_stop":
            _after_movement(tr("Approach paused for the day. Continue the attack on a later turn."), attacking_army_id)
        "intercepted":
            _after_movement(tr("The approach was intercepted."), attacking_army_id)
        "reconfirm", "stale":
            var updated: Dictionary = result.get("preview", {})
            if updated.has("target"):
                _open_attack_confirmation(updated)
            else:
                _refresh(tr("Target or route changed. Select an available target again."))
            _show_gold_found()
        "pending":
            _refresh(tr("Resolve the pending %s decision first.") % result.get("reason", ""))
        _:
            _refresh(tr("The attack could not proceed. Review the target and route."))

func _attack_army() -> void:
    if handoff.visible:
        return
    if encounter_step != TerrainBoard.NO_FOCUS:
        var army: Dictionary = state.selected_army(state.player)
        var destination := encounter_step
        var danger: Array = state.known_interceptors(state.player, destination)
        var confirmed := danger == encounter_ids and danger.has(attack_tile)
        if confirmed and attack_tile != danger.back():
            attack_tile = danger[danger.find(attack_tile) + 1]
            _refresh()
            if not tutorial:
                _open_attack_confirmation()
            return
        _clear_encounter_preview()
        if confirmed and not army.is_empty() and state.move_direction(state.player, destination - army.tile):
            Sounds.play("step")
            _after_movement(_movement_result(), attacking_army_id)
            if not encounter_on_the_way:
                _offer_exchange(attacking_army_id, destination)
        else:
            _refresh()
        return
    var result: Dictionary
    if state.can_attack_settlement(state.player, attack_tile):
        result = state.attack_settlement(state.player, attack_tile)
    elif state.can_attack_neutral(state.player, attack_tile):
        result = state.attack_neutral(state.player, attack_tile)
    elif state.can_attack_tower(state.player, attack_tile):
        result = state.attack_tower(state.player, attack_tile)
    else:
        result = state.attack_army(state.player, attack_tile)
    _present_attack_result(result)

func _present_attack_result(result: Dictionary) -> void:
    if attacking_army_id == 0 or not state.factions[state.player].armies.has(attacking_army_id) \
            or state.selected_army(state.player) != state.factions[state.player].armies[attacking_army_id]:
        _clear_selection()
    else:
        _clear_encounter_preview()
    if result.is_empty():
        _refresh("Cannot attack this army.")
        return
    pending_capture = {}
    if result.get("captured", false):
        if tutorial == null:
            # The engine has already fought any ambush at the gate, so the captor may be gone or no longer selected.
            var ambushes: Array = result.get("interceptions", [])
            pending_capture = {"result": result, "tile": ambushes.back().trigger_tile if not ambushes.is_empty()
                else state.selected_army(state.player).get("tile", TerrainBoard.NO_FOCUS)}
        if result.has("capture_experience"):
            _refresh("%s captured · %d XP shared." % [result.capture_target, result.capture_experience])
        else:
            _refresh("%s captured." % result.capture_target)
    else:
        match result.outcome:
            Outcome.ATTACKER_WINS:
                _refresh("Victory. Another army still holds the square." if result.get("held", false)
                    else "Victory · %d rounds" % result.rounds.size())
            Outcome.DEFENDER_WINS:
                _refresh("Defeat · %d rounds" % result.rounds.size())
            Outcome.MUTUAL_ELIMINATION:
                _refresh("Both armies defeated.")
    pending_recruitment_tile = TerrainBoard.NO_FOCUS
    if tutorial == null and result.outcome == Outcome.ATTACKER_WINS \
            and not result.get("held", false) and not state.neutral_recruitment_site(state.player).is_empty():
        pending_recruitment_tile = state.selected_army(state.player).tile
    pending_interceptions = result.get("interceptions", []).duplicate()
    if result.rounds.is_empty():
        if not _play_interception() and not _show_capture():
            _offer_pending_recruitment()
    else:
        board_and_controls.hide()
        _open_battle_report(result, result.get("neutral_name", state.faction_label(result.defender_faction)))

func _clear_selection() -> void:
    _clear_encounter_preview()
    map_focus_tile = TerrainBoard.NO_FOCUS
    inspecting_settlement = false
    board.selected = false
    board.reachable = {}

func _clear_encounter_preview() -> void:
    encounter_ids.clear()
    encounter_step = TerrainBoard.NO_FOCUS
    board.preview = {}
    board.forecasts = []
    preview_destination = Vector2i(-1, -1)
    attack_tile = Vector2i(-1, -1)
    combat_preview_tile = Vector2i(-1, -1)

func _movement_result(blocked := false, moved := true) -> String:
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty():
        return ""
    if moved and state.scenario_id != GameState.EXTRA_SMALL and army.tile == state.known_forge_tile(state.player):
        return ""
    if blocked:
        return "Route blocked."
    if state.has_fragment(state.player, army.tile):
        var found: Vector2i = state.revealed_burial_tile(state.player)
        if state.terrain.has(found):
            if tutorial != null:  # the short tutorial has no buttons for places
                return "Burial site revealed at %d, %d." % [found.x + 1, found.y + 1]
            return tr("All obelisks visited · Tap Burial Site")
        return tr("Obelisks: %d / %d") % [
            state.fragment_count(state.player), state.fragment_total(),
        ]
    if state.locations.has(army.tile):
        return "%s · stopped" % state.locations[army.tile].name
    return ""

## "Likely victory (Power 120–180)" as far as scouting allows; the forecast alone otherwise.
func _with_known_power(forecast: String, tile: Vector2i) -> String:
    var power := ArmyPowerSheet.known_text(state.known_army_power(state.player, tile))
    return forecast if power.is_empty() else tr("%s (Power %s)") % [forecast, power]

func _forecast_label(category: String) -> String:
    return BattleForecast.label(category)

func _worst_forecast() -> String:
    var worst := 0
    for forecast: Dictionary in board.forecasts:
        worst = maxi(worst, FORECAST_ORDER.find(forecast.category))
    return FORECAST_ORDER[worst]

func _toggle_map_view() -> void:
    focus_selected_army = not focus_selected_army
    var army: Dictionary = state.selected_army(state.player)
    if focus_selected_army and not army.is_empty():
        board.focus_region(army.tile, true)
    else:
        board.focus_region(TerrainBoard.NO_FOCUS, true)
    _refresh()

## Glows once when the player sees a changed treasury: after a purchase in a city or the daily report, back on the map.
## Always called deferred: at the end of the frame it is settled which screen is in view.
func _note_treasury() -> void:
    if not board_and_controls.visible or new_day_report.visible or enemy_turn_running:
        return
    var treasury := [state.get_instance_id(), state.player, int(state.factions[state.player].gold)]
    if _shown_treasury.slice(0, 2) == treasury.slice(0, 2) and _shown_treasury[2] != treasury[2]:
        Motion.glow(gold_label)
    _shown_treasury = treasury

## Whose turn it is, when several people share the device. An upright phone has room for the color only.
func _name_seat() -> void:
    # People are counted among themselves: the second one is Player 2 in any seat (#915).
    var people: Array = state.factions.keys().filter(func(seat: int) -> bool: return not state.ai_difficulties.has(seat))
    var number: int = people.find(state.player) + 1 if people.has(state.player) else state.player
    var full := "Player %d · %s" % [number, state.faction_label(state.player)]
    player_label.text = full if size.x >= size.y else tr(str(state.factions[state.player].get("color", full)))
    player_label.accessibility_name = full

func _refresh(hint: String = "") -> void:
    var faction: Dictionary = state.factions[state.player]
    var army: Dictionary = state.selected_army(state.player)
    _name_seat()
    # A single human against the computer needs no seat label (01-map.png); hot-seat games keep it.
    player_label.visible = CampaignChoices.local_seat(state) == 0 and guided == null  # several people share the device
    top_spacer.visible = not player_label.visible
    day_label.text = "Day %d" % state.day
    gold_label.visible = not tutorial
    gold_label.text = str(faction.gold)  # the coin beside it names the currency, as in 01-map.png
    gold_label.accessibility_name = tr("%d gold") % faction.gold
    _note_treasury.call_deferred()
    _sync_adventure_status()
    var progress: Dictionary = state.victory_progress(state.player)
    _check_crown_prompt(progress)
    _check_level_up()
    var progress_format := tr("Crown Relics %d / %d · Rivals %d") if tutorial else tr("Relics %d/%d · Rivals %d")
    victory_progress_label.text = progress_format % [
        progress.relics, progress.total_relics, progress.rivals,
    ]
    if state.campaign_outcome != GameState.CampaignOutcome.ONGOING:
        _show_finished_campaign.call_deferred()
    movement_label.text = "No field armies"
    if not army.is_empty():
        movement_meter.max_value = Movement.army_allowance(army)
        movement_meter.value = state.movement_left(state.player)
        movement_label.text = MovementFormat.remaining_of_max(int(movement_meter.value), int(movement_meter.max_value))
    var ordinary_move := board.selected
    _follow_moved_hero(army)
    if map_focus_tile != TerrainBoard.NO_FOCUS and board.focus_tile != map_focus_tile:
        board.focus_region(map_focus_tile)
    if board.focus_tile == TerrainBoard.NO_FOCUS:
        if map_focus_tile != TerrainBoard.NO_FOCUS:
            board.focus_region(map_focus_tile)
        elif board.selected and focus_selected_army and not army.is_empty():
            board.focus_region(army.tile)
        elif focus_selected_army and not army.is_empty() and tutorial == null:
            # Fogged campaign maps are unreadable when fitted whole on a phone: frame the current army.
            board.focus_region(army.tile)
        else:
            board.focus_region()
    map_view_button.visible = ordinary_move and not whole_map_button.visible
    map_view_button.text = tr("Map Overview") if focus_selected_army else tr("Focus Hero")
    movement_meter.visible = ordinary_move
    board.reachable = state.reachable_tiles(state.player) if ordinary_move else {}
    board.preview = state.preview_route(state.player, preview_destination) if ordinary_move else {}
    board.combat_preview = state.preview_combat_route(state.player, combat_preview_tile)         if ordinary_move and combat_preview_tile != Vector2i(-1, -1) else {}
    var tapped := combat_preview_tile if combat_preview_tile != TerrainBoard.NO_FOCUS else preview_destination
    board.forecasts = state.battle_forecasts(state.player, tapped) \
        if ordinary_move and not tutorial and tapped != TerrainBoard.NO_FOCUS else []
    board.unreachable_tile = preview_destination if ordinary_move and board.preview.is_empty()         and preview_destination != Vector2i(-1, -1) else TerrainBoard.NO_FOCUS
    _sync_carousel_collapse()
    _sync_place_buttons(army)  # the menu leaves out what they offer
    var visit: Dictionary = state.improvement_visit(state.player)
    var can_collect: bool = not state.available_artifact(state.player).is_empty()
    var can_visit: bool = not visit.get("heroes", []).is_empty()
    var has_marker: bool = _menu_resurrects()
    visit_button.text = "Actions" if has_marker and (can_collect or can_visit) else "Resurrect" if has_marker \
        else "Collect" if can_collect else "Visit"
    visit_button.visible = has_marker or can_collect or can_visit
    excavate_button.visible = ordinary_move and state.can_excavate(state.player)
    # The pad and its toggle are only useful with a hero selected; unselected they were a dead, dimmed block (#474).
    dial.visible = (board.selected and not dial_user_hidden) or tutorial != null
    dial_toggle.visible = board.selected or tutorial != null
    loot_here.visible = board.selected and not army.is_empty() and state.artifact_bags.has(army.tile)
    merge_here_button.visible = board.selected and not state.companion_army_ids(state.player).is_empty()
    meet_here_button.visible = not _exchange_partners().is_empty()
    _sync_dial_dock()
    direction_buttons[Vector2i.ZERO].disabled = not board.selected
    for direction: Vector2i in direction_buttons:
        if direction != Vector2i.ZERO:
            direction_buttons[direction].disabled = not ordinary_move
    # The place buttons do the same; the menu has these only where there are none, as in the short tutorial.
    chest_button.visible = not state.chest_rewards(state.player).is_empty() and not place_buttons.chest.visible
    neutral_recruit_button.visible = not state.neutral_recruitment_site(state.player).is_empty() and not place_buttons.recruit_site.visible
    # A lesson is never saved and has its own way out.
    for part: Control in [save_row, main_menu_button]:
        part.visible = not tutorial and guided == null
    seed_label.visible = main_menu_button.visible and (state.scenario_id == GameState.SEEDED_SMALL or state.factions.size() > 2)
    seed_label.text = tr("Map seed %d") % state.match_seed
    # The lesson asks for it by name. In a campaign the city's own row and Enter City do this (#801).
    troop_button.visible = tutorial != null and (not army.is_empty() or _inspected_friendly_settlement())
    world_button.visible = not tutorial and guided == null
    kingdom_button.visible = true
    orders_label.visible = not tutorial
    queue_navigation.visible = not tutorial
    queue_completion.visible = not tutorial
    direction_buttons[Vector2i.ZERO].text = tr("Done") if tutorial else tr("Clear")
    _sync_full_map_button()
    var settlement: Dictionary = state.managed_settlement(state.player)
    if _inspected_friendly_settlement():
        settlement = state.settlement_at(map_focus_tile)
    troop_button.text = "Manage Army" if settlement.is_empty() else "Manage " + settlement.get("name", "Capital")
    if ordinary_move:
        for index in DIRECTIONS.size():
            var direction: Vector2i = DIRECTIONS[index]
            if direction != Vector2i.ZERO:
                var cost: int = state.direction_cost(state.player, direction)
                var button: Button = direction_buttons[direction]
                var target: Vector2i = army.tile + direction
                var hostile := _visible_adjacent_hostile(target)
                button.disabled = cost == 0 and not hostile
                button.icon = ATTACK_ICON if hostile else null
                button.tooltip_text = "%s · %s MP" % [
                    DIRECTION_NAMES[index], cost / float(Movement.UNITS_PER_POINT),
                ] if cost else DIRECTION_NAMES[index]
                if hostile:
                    button.tooltip_text = tr("Attack target to the %s") % DIRECTION_NAMES[index]
    follow_button.visible = not board.preview.is_empty()
    var saved_order: Dictionary = state.targeted_attack_intent(state.player)
    var has_attack_order := not saved_order.is_empty()
    attack_order_label.visible = has_attack_order
    continue_attack_button.visible = has_attack_order
    cancel_attack_order_button.visible = has_attack_order
    if has_attack_order:
        var ordered_army: Dictionary = faction.armies.get(saved_order.army, {})
        var heroes: Array = ordered_army.get("heroes", [])
        var hero_name := str(heroes[0].get("name", tr("Hero"))) if not heroes.is_empty() else tr("Army")
        var target_tile: Vector2i = saved_order.target.tile
        attack_order_label.text = tr("%s · target last seen at %d, %d") % [hero_name, target_tile.x, target_tile.y]
    var neutral_intent: Dictionary = state.neutral_approach_intent(state.player)
    var has_neutral_order := not neutral_intent.is_empty()
    neutral_order_label.visible = has_neutral_order
    continue_neutral_button.visible = has_neutral_order
    cancel_neutral_button.visible = has_neutral_order
    if has_neutral_order:
        var neutral_army: Dictionary = faction.armies.get(neutral_intent.army, {})
        var visitors: Array = neutral_army.get("heroes", [])
        var neutral_hero := str(visitors[0].get("name", tr("Hero"))) if not visitors.is_empty() else tr("Army")
        var neutral_target: Vector2i = neutral_intent.target
        neutral_order_label.text = tr("%s · offer last seen at %d, %d") % [neutral_hero, neutral_target.x, neutral_target.y]
    var siege: bool = state.can_attack_settlement(state.player, attack_tile)
    var neutral: bool = state.can_attack_neutral(state.player, attack_tile)
    if ordinary_move and encounter_step != TerrainBoard.NO_FOCUS and not army.is_empty():
        var step_cost: int = state.direction_cost(state.player, encounter_step - army.tile)
        neutral = step_cost > 0 and state.known_interceptors(state.player, encounter_step) == encounter_ids \
            and encounter_ids.has(attack_tile)
        if neutral:
            movement_label.text = tr("Cost %s MP") % (step_cost / float(Movement.UNITS_PER_POINT))
    var offer: Dictionary = state.neutral_offer(state.player, attack_tile) if ordinary_move else {}
    attack_button.visible = ordinary_move and (not offer.is_empty() or encounter_step != TerrainBoard.NO_FOCUS) \
        and (siege or neutral or state.can_attack_army(state.player, attack_tile))
    join_button.visible = not offer.is_empty()
    if join_button.visible:
        var recruits := PackedStringArray()
        for troop: String in offer.joining:
            recruits.append("%d %s" % [offer.joining[troop], RosterNames.troop_name(troop, "")])
        hint = "Offered troops: %s" % ", ".join(recruits)
        join_button.disabled = not offer.restriction.is_empty()
        if join_button.disabled:
            join_button.text = offer.restriction
        else:
            join_button.text = "Join Free" if offer.price == 0 else "Join for %d gold" % offer.price
    if siege:
        attack_button.text = "Attack " + state.settlement_at(attack_tile).get("name", "Capital")
    else:
        attack_button.text = tr("Attack %s") % state.locations.get(attack_tile, {}).get("name", tr("army"))
    var show_inspection := hint.is_empty() and inspecting_settlement
    if show_inspection:
        hint = _scouted_settlement_hint(map_focus_tile)
    if follow_button.visible:
        var stops: Array = board.preview.stops
        follow_button.disabled = stops.front().tile == army.tile
        follow_button.text = tr("Move") if stops.size() == 1 else tr("Move to Today’s Stop")
        if follow_button.disabled:
            hint = tr("Route to Day %d · No move today") % stops.back().day
        elif stops.size() > 1:
            hint = tr("Route to Day %d · %d stops") % [stops.back().day, stops.size()]
        else:
            hint = tr("Tap again or press Move.")
            var guards: Array = board.preview.encounters
            if guards.size() > 1:
                hint = tr("%d battles there · Tap again to decide.") % guards.size()
            elif not guards.is_empty():
                hint = tr("Battle there: %s · Tap again.") % _forecast_label(_zone_forecasts(guards, stops.back().tile).front())
            elif not board.forecasts.is_empty():
                hint = tr("Enemy nearby: %s · Tap again.") % _forecast_label(_worst_forecast())
            var friend_id: int = state.army_id_at(state.player, stops.back().tile)
            if friend_id != 0:
                hint = tr("Tap again to join %s. To switch, tap the hero card.") \
                    % faction.armies[friend_id].heroes.front().name
    elif hint.is_empty() and combat_preview_tile != TerrainBoard.NO_FOCUS and board.forecasts.is_empty():
        hint = tr("Combat ahead. Tap again to attack.")
    elif hint.is_empty() and combat_preview_tile != TerrainBoard.NO_FOCUS:
        var category: String = _worst_forecast()
        hint = (tr("%s · Willing to join. Tap again.") if board.forecasts.front().get("offer", false) \
            else tr("%s · No way to reach it now.") if not board.combat_preview.get("reachable", true) \
            else tr("%s · Tap again to attack.") if category in FAVORABLE_FORECASTS \
            else tr("%s · Tap again to decide.")) % _with_known_power(_forecast_label(category), combat_preview_tile)
    elif hint.is_empty() and not army.is_empty():
        if state.scenario_id != GameState.EXTRA_SMALL and army.tile == state.known_forge_tile(state.player):
            var ready: bool = army.heroes.any(func(hero: Dictionary) -> bool:
                return state.carried_crown_relics(hero).size() == progress.total_relics)
            hint = tr("Ancient Forge · Tap Forge Crown") if place_buttons.forge.visible else tr("Ancient Forge · Tap the hero's name") if ready else tr("Forge · One hero, all relics")
        else:
            hint = "Tap a tile to move." if board.selected else "Tap your Warlord to select."
    move_hint.clip_text = not show_inspection
    move_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if show_inspection else TextServer.AUTOWRAP_OFF
    move_hint.text = hint
    _sync_adventure_message()
    _refresh_adventure_carousel()
    _refresh_tutorial()
    _sync_web_semantics()

## The terrain board's rectangle as fractions of the window (x, y, width, height), published on the accessibility mirror
## so acceptance tests can assert the map's share of the screen from authoritative geometry (#474).
func _map_viewport_fraction() -> String:
    var window_size := Vector2(get_viewport_rect().size)
    if board == null or not board.is_visible_in_tree() or window_size.x <= 0.0 or window_size.y <= 0.0:
        return ""
    var rect := board.get_global_rect()
    return "%.4f,%.4f,%.4f,%.4f" % [rect.position.x / window_size.x, rect.position.y / window_size.y,
        rect.size.x / window_size.x, rect.size.y / window_size.y]

## The part of a control a finger can actually reach: its rectangle clipped by every scrolling or clipping ancestor.
func _visible_touch_rect(control: Control) -> Rect2:
    var box := control.get_global_rect()
    var node := control.get_parent()
    while node is Control:
        var parent: Control = node
        if parent is ScrollContainer or parent.clip_contents:
            box = box.intersection(parent.get_global_rect())
        node = parent.get_parent()
    return box

## Only copy labels of the currently displayed public list, never a hidden report.
func _public_news_text() -> String:
    var lines := PackedStringArray()
    if not reward_panel.is_visible_in_tree() or handoff.visible:
        return ""
    var list := reward_choices.get_node_or_null("PublicNews")
    for label: Label in reward_choices.find_children("*", "Label", true, false):
        if label.is_visible_in_tree() and (label.has_meta("public_fall") or label.get_parent().has_meta("score") or (list != null and list.is_ancestor_of(label))):
            if label.has_meta("world_summary"):
                lines.append(label.get_meta("world_summary"))
            elif not label.has_meta("world_stat"):
                lines.append(label.text)
    return "\n".join(lines)

func _sync_web_semantics() -> void:
    if not OS.has_feature("web"):
        return
    if carousel_scroll == null or dial == null or direction_buttons.is_empty():
        return
    var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
    if window == null:
        return
    if semantic_callback == null:
        semantic_callback = JavaScriptBridge.create_callback(_activate_semantic_control)
        window.set("wotlcActivateVisibleControl", semantic_callback)
        semantic_focus_callback = JavaScriptBridge.create_callback(_focus_semantic_control)
        window.set("wotlcFocusVisibleControl", semantic_focus_callback)
        semantic_escape_callback = JavaScriptBridge.create_callback(_semantic_escape)
        window.set("wotlcEscape", semantic_escape_callback)
        # Acceptance tests ask for a fresh mirror once layout has settled, so published rectangles are final geometry.
        semantic_refresh_callback = JavaScriptBridge.create_callback(_refresh_semantic_rects)
        window.set("wotlcRefreshTouchRects", semantic_refresh_callback)
        # Suspended modes keep their browser coverage without an entry in the interface (TAD 37.1).
        semantic_advanced_callback = JavaScriptBridge.create_callback(func(_args: Array) -> void:
            if start_menu.visible and not start_menu.over_campaign:  # never over a running campaign
                _open_advanced_setup())
        window.set("wotlcOpenAdvancedSetup", semantic_advanced_callback)
    var entries := _semantic_entries()
    var route_status := ""
    if follow_button.is_visible_in_tree() or (move_hint.is_visible_in_tree() \
            and (not board.forecasts.is_empty() or move_hint.text == SAVED_MESSAGE)):
        route_status = move_hint.text
    if attack_confirmation.is_visible_in_tree():
        route_status = attack_confirmation.visible_text()
    elif neutral_confirmation.is_visible_in_tree():
        route_status = neutral_confirmation.heading.text + " " + neutral_confirmation.details.text
    elif report_history.is_visible_in_tree():
        route_status = report_history.visible_text()
    elif reward_panel.is_visible_in_tree() and not handoff.visible:
        route_status = _public_news_text()
    # Only mirror text actually rendered by the currently open owned settlement
    # presentation. This makes the same values available to assistive technology
    # without exposing hidden game state or a parallel test-only data source.
    var settlement_text := PackedStringArray()
    if recruitment_panel.is_visible_in_tree():
        for shown: Label in [recruitment_panel.summary, recruitment_panel.troop_size, recruitment_panel.capacity, recruitment_panel.restrictions, recruitment_panel.feedback]:
            if shown.is_visible_in_tree():
                settlement_text.append(shown.text)
    if watchtower_shell.is_visible_in_tree():
        for label: Label in watchtower_panel.find_children("*", "Label", true, false):
            if label.is_visible_in_tree() and not label.text.strip_edges().is_empty():
                settlement_text.append(label.text)
    if campaign_introduction.is_visible_in_tree():  # read aloud when the page turns
        route_status = campaign_introduction.story.text
    for screen: Control in [start_menu, confirm_dialog, campaign_introduction.question, guided_bar, handoff]:
        if screen.is_visible_in_tree():
            for label: Label in screen.find_children("*", "Label", true, false):
                if label.is_visible_in_tree() and not label.text.is_empty():
                    settlement_text.append(label.text)
    if new_day_report.is_visible_in_tree():
        # The Kingdom Report is mirrored row by row so tests assert what is actually drawn, not just that a dialog opened.
        settlement_text.append(new_day_report.heading.text)
        for label: Label in new_day_report.rows.find_children("*", "Label", true, false):
            if label.is_visible_in_tree() and not label.text.strip_edges().is_empty():
                settlement_text.append(label.text)
    var gain := GainNotice.current(map_shell)
    if gain != null and gain.is_visible_in_tree():
        settlement_text.append_array([gain.heading.text, gain.lines.text])
    if battle_report.is_visible_in_tree():
        # The battle presenter is mirrored too: round heading, each side's roster and the result lines.
        settlement_text.append(battle_report.heading.text)
        for title: Label in battle_report.stage.side_titles:
            settlement_text.append(title.text)
        if battle_report.round_panel.visible:
            settlement_text.append_array(battle_report.round_panel.spoken)
            if battle_report.round_panel.details_open:
                for source: Label in battle_report.round_panel._sources.get_children():
                    settlement_text.append(source.text)
        for column: Label in battle_report.columns:
            settlement_text.append(column.text)
        for shown: Label in [battle_report.drops, battle_report.outcome_label]:
            # The verdict keeps its place on screen before the last round but says nothing yet.
            if shown.is_visible_in_tree() and battle_report.outcome_banner.modulate.a > 0.0:
                settlement_text.append(shown.text)
    if settlement_management.is_visible_in_tree() and settlement_management.open_question() == null:
        for label: Label in settlement_management.find_children("*", "Label", true, false):
            if label.is_visible_in_tree() and not label.text.strip_edges().is_empty():
                settlement_text.append(label.text)
        var recruiting := settlement_management.recruit_tab
        if recruiting.is_visible_in_tree():
            for troop: String in recruiting.rows:
                settlement_text.append("%s. %s" % [recruiting.rows[troop].title.text, recruiting.size_words(troop)])
                if recruiting.rows[troop].controls.visible:
                    settlement_text.append(tr("%s · Selected %d") % [recruiting.rows[troop].title.text, recruiting.quantities.get(troop, 0)])
    for screen: Control in [troop_panel, exchange_panel]:
        if screen.is_visible_in_tree() and screen.open_question() == null:  # a question is read alone
            settlement_text.append_array(screen.visible_text())
    for asking: Control in [troop_panel, exchange_panel, settlement_management]:
        if asking.open_question() != null:
            settlement_text.append_array(asking.question_text())
    var front := BlockingWindow.front()
    if front != null:
        settlement_text.clear()
        route_status = ""
        for label: Label in front.find_children("*", "Label", true, false) + guided_bar.find_children("*", "Label", true, false):
            if label.is_visible_in_tree() and not label.text.is_empty():
                settlement_text.append(label.text)
    var dialog := _open_dialog()
    if dialog != null:
        settlement_text = PackedStringArray([dialog.title])
        route_status = ""
        for label: Label in dialog.find_children("*", "Label", true, false):
            if label.visible and not label.text.is_empty():
                settlement_text.append(label.text)
    # Publish each control's drawn rectangle (fractions of the window) so acceptance tests can assert the effective touch
    # target after canvas scaling from authoritative geometry (#463 touch targets).
    var window_size := Vector2(get_viewport_rect().size)
    if window_size.x > 0.0 and window_size.y > 0.0:
        for index in mini(entries.size(), semantic_controls.size()):
            var full := semantic_controls[index].get_global_rect()
            var box := _visible_touch_rect(semantic_controls[index])
            if semantic_controls[index].get_window() != get_window():
                box.position += Vector2(semantic_controls[index].get_window().position)  # inside a dialog
            entries[index].rect = "%.5f,%.5f,%.5f,%.5f,%d" % [box.position.x / window_size.x, box.position.y / window_size.y,
                box.size.x / window_size.x, box.size.y / window_size.y, 0 if box.size.is_equal_approx(full.size) else 1]
            entries[index].focus = semantic_controls[index].has_focus()
    var payload := JSON.stringify(entries)
    var script := "(()=>{let r=document.getElementById('wotlc-visible-controls');if(!r){r=document.createElement('div');r.id='wotlc-visible-controls';r.setAttribute('role','region');r.setAttribute('aria-label','Adventure map');r.style.cssText='position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%%);white-space:nowrap';document.body.appendChild(r);r.addEventListener('keydown',e=>{if(e.key==='Escape')window.wotlcEscape()})};const focused=document.activeElement,focusIndex=[...r.children].indexOf(focused),same=b=>b?.getAttribute('data-key')||b?.getAttribute('aria-label'),focusName=same(focused);r.replaceChildren();r.setAttribute('data-map-viewport',%s);r.setAttribute('data-battle-motion',%s);JSON.parse(%s).forEach((x,i)=>{const b=document.createElement('button');b.type='button';b.textContent=x.label;b.setAttribute('aria-label',x.name);if(x.action_id)b.setAttribute('data-game-action',x.action_id);if(x.key)b.setAttribute('data-key',x.key);b.disabled=x.disabled;if(x.rect)b.setAttribute('data-rect',x.rect);if(x.pressed_state)b.setAttribute('aria-pressed',String(x.selected));if(x.current)b.setAttribute('aria-current','location');b.addEventListener('focus',()=>window.wotlcFocusVisibleControl(i));b.addEventListener('click',()=>window.wotlcActivateVisibleControl(i));r.appendChild(b)});const kept=r.children[focusIndex],stays=!!kept&&same(kept)===focusName;if(stays&&!kept.disabled)kept.focus();else if(focusIndex>=0||(r.hasAttribute('data-focus-kept')&&document.activeElement===document.body)){const all=JSON.parse(%s);let at=stays?all.reduce((best,x,i)=>x.disabled||(best>=0&&Math.abs(best-focusIndex)<=Math.abs(i-focusIndex))?best:i,-1):all.findIndex(x=>x.focus&&!x.disabled);if(at<0)at=all.findIndex(x=>!x.disabled);const free=focusIndex>=0||document.hasFocus();r.toggleAttribute('data-focus-kept',at<0||!free);if(at>=0&&free)r.children[at].focus()}else r.removeAttribute('data-focus-kept');const t=JSON.parse(%s);if(t.length){const s=document.createElement('div');s.setAttribute('role','region');s.setAttribute('aria-label','Settlement details');t.forEach(v=>{const p=document.createElement('p');p.textContent=v;s.appendChild(p)});r.appendChild(s)}if(%s){const s=document.createElement('div');s.setAttribute('role','status');s.setAttribute('aria-live','polite');s.textContent=%s;r.appendChild(s)}})()" % [JSON.stringify(_map_viewport_fraction()), JSON.stringify("reduced" if battle_report.stage.reduced_motion else "full"), JSON.stringify(payload), JSON.stringify(payload), JSON.stringify(JSON.stringify(settlement_text)), JSON.stringify(not route_status.is_empty()), JSON.stringify(route_status)]
    JavaScriptBridge.eval(script)

## What a keyboard or a screen reader can use now. Fills semantic_controls in the same order.
func _semantic_entries() -> Array[Dictionary]:
    semantic_controls.clear()
    var entries: Array[Dictionary] = []
    for direction: Vector2i in DIRECTIONS:
        var control: Button = direction_buttons[direction]
        if control.is_visible_in_tree():
            semantic_controls.append(control)
            var accessible_name := control.accessibility_name if direction != Vector2i.ZERO else control.text
            entries.append({"name": accessible_name, "label": control.text,
                "disabled": control.disabled, "pressed_state": false, "selected": control.button_pressed})
    var roster_buttons: Array[Node] = carousel_items.find_children("*", "Button", true, false)
    roster_buttons.append_array(hero_items.find_children("*", "Button", true, false))
    roster_buttons.append_array(city_items.find_children("*", "Button", true, false))
    for control: Button in roster_buttons:
        if not control.is_visible_in_tree():
            continue
        # Expose the complete owned roster to assistive technology. ScrollContainer
        # clips offscreen cards visually, while these controls remain actionable and
        # their callbacks scroll the requested hero or settlement into view.
        var label := control.accessibility_name if not control.accessibility_name.is_empty() else control.text
        if label.is_empty():
            continue
        semantic_controls.append(control)
        if control.name.begins_with("HeroCard") or control.name.begins_with("HeroRibbonCard"):
            entries.append({"name": label, "label": label,
                "disabled": control.disabled, "pressed_state": true,
                "selected": control.button_pressed})
        else:
            entries.append({"name": label, "label": label,
                "disabled": control.disabled, "pressed_state": false, "selected": false,
                "current": control.get_meta("current_location", false)})
    var strip_controls: Array[Button] = [victory_progress_label, whole_map_button, dial_toggle, hero_chip, city_chip, minimize_button, unit_popup_close]
    strip_controls.append_array(place_box.get_children())
    for scroll: ScrollContainer in [hero_scroll, city_scroll]:
        strip_controls.append(scroll.get_meta("up"))
        strip_controls.append(scroll.get_meta("down"))
    var figure: Button = troop_strip_items.find_child("SelectedHeroFigure", true, false)
    if figure != null:
        strip_controls.append(figure)
    # For a lone hero or a city the portrait already does what the name row does; only a merged army needs both.
    var name_row: Button = troop_strip_items.find_child("HeroDetails", true, false)
    if name_row == null:
        name_row = troop_strip_items.find_child("RibbonDetails", true, false)
    if name_row != null and figure != null and name_row.accessibility_name != figure.accessibility_name and not name_row.disabled:
        strip_controls.append(name_row)
    var page_button: Button = troop_strip_items.find_child("TroopPage", true, false)
    if page_button != null:
        strip_controls.append(page_button)
    for slot: Node in troop_strip_items.find_children("TroopSlot?", "Button", true, false):
        strip_controls.append(slot as Button)
    for control: Button in strip_controls:
        if control.is_visible_in_tree():
            semantic_controls.append(control)
            var strip_label := control.accessibility_name if not control.accessibility_name.is_empty() else control.text
            var strip_entry := {"name": strip_label, "label": strip_label, "disabled": control.disabled,
                "pressed_state": control == dial_toggle, "selected": control == dial_toggle and not dial_user_hidden}
            if control == figure or control == page_button:
                strip_entry.key = control.name  # the name counts along ("2 of 3"), so focus follows the control instead
            entries.append(strip_entry)
    for control: Button in [actions_button, visit_button, excavate_button, chest_button, neutral_recruit_button,
            end_turn_button, follow_button, attack_button, continue_attack_button,
            cancel_attack_order_button, continue_neutral_button, cancel_neutral_button,
            next_hero_button, next_city_button, queue_done_button, queue_wait_button,
            attack_confirmation.confirm_button,
            attack_confirmation.cancel_button, neutral_confirmation.confirm_button,
            neutral_confirmation.cancel_button, neutral_confirmation.attack_button,
            battle_report.done, report_history_button]:
        if control != null and control.is_visible_in_tree():
            semantic_controls.append(control)
            var control_label := control.accessibility_name if not control.accessibility_name.is_empty() else control.text
            var entry := {"name": control_label, "label": control_label,
                "disabled": control.disabled, "pressed_state": false, "selected": control.button_pressed}
            var action_id := _semantic_action_id(control)
            if not action_id.is_empty():
                entry.action_id = action_id
            entries.append(entry)
    for panel: Control in [recruitment_panel, troop_panel, split_panel, exchange_panel, watchtower_shell, kingdom_overview, settlement_management, report_history,
            battle_report, reward_panel, command_frame, world_window, new_day_report, start_menu, campaign_introduction, guided_bar, handoff]:
        if not panel.is_visible_in_tree():
            continue
        for control: Button in panel.find_children("*", "Button", true, false):
            if not control.is_visible_in_tree() or semantic_controls.has(control):
                continue
            var label := control.accessibility_name if not control.accessibility_name.is_empty() else control.text
            if label.is_empty():
                continue
            semantic_controls.append(control)
            entries.append({"name": label, "label": label, "disabled": control.disabled,
                "pressed_state": control.toggle_mode or control.has_meta("chosen"), "selected": control.button_pressed or bool(control.get_meta("chosen", false))})
    for asking: Control in [troop_panel, exchange_panel, settlement_management]:
        if asking.open_question() == null:
            continue
        entries.clear()
        semantic_controls.clear()
        for control: Button in asking.question_buttons():
            semantic_controls.append(control)
            var answer := control.accessibility_name if not control.accessibility_name.is_empty() else control.text
            entries.append({"name": answer, "label": answer, "disabled": control.disabled, "pressed_state": false, "selected": false})
        if guided != null:
            for control: Button in [guided_bar.continue_button, guided_bar.exit_button]:
                semantic_controls.append(control)
                var card_label := control.accessibility_name if not control.accessibility_name.is_empty() else control.text
                entries.append({"name": card_label, "label": card_label, "disabled": false, "pressed_state": false, "selected": false})
    var front := BlockingWindow.front()
    if front != null:  # it blocks everything but itself and the card of the lesson
        for index in range(semantic_controls.size() - 1, -1, -1):
            if not front.is_ancestor_of(semantic_controls[index]) and not guided_bar.is_ancestor_of(semantic_controls[index]):
                semantic_controls.remove_at(index)
                entries.remove_at(index)
    if victory_scene.visible:  # the final screen waits beneath it
        entries.assign([{"name": victory_scene.skip_button.text, "label": victory_scene.skip_button.text, "disabled": false,
            "pressed_state": false, "selected": false}])
        semantic_controls.assign([victory_scene.skip_button])
    var dialog := _open_dialog()
    if dialog != null:
        entries.clear()
        semantic_controls.clear()
        for control: Button in dialog.find_children("ShowBearer*", "Button", true, false) + [dialog.get_ok_button(), dialog.get_cancel_button() if dialog is ConfirmationDialog else null]:
            if control != null:
                semantic_controls.append(control)
                entries.append({"name": control.text, "label": control.text, "disabled": control.disabled, "pressed_state": false, "selected": false})
    if confirm_dialog.visible:
        # The question covers everything, so nothing else can be reached.
        entries.clear()
        semantic_controls.clear()
        for control: Button in confirm_dialog.buttons():
            semantic_controls.append(control)
            entries.append({"name": control.text, "label": control.text, "disabled": false, "pressed_state": false, "selected": false})
    return entries

func _refresh_semantic_rects(_args: Array) -> void:
    _sync_web_semantics()
    JavaScriptBridge.eval("document.getElementById('wotlc-visible-controls')?.setAttribute('data-map-camera',%s)" % JSON.stringify(_map_camera_fraction()))

## Where the map is drawn, for browser tests that touch squares: the corner of square 0,0 and the size of a square, as
## fractions of the window's width and height, then the map size and the selected army's square.
func _map_camera_fraction() -> String:
    if not board.is_visible_in_tree() or state == null:
        return ""
    var view := get_viewport_rect().size
    var cell: float = board._cell_size()
    var corner: Vector2 = board.global_position + board._origin(cell)
    var army: Dictionary = state.selected_army(state.player)
    var at: Vector2i = army.get("tile", TerrainBoard.NO_FOCUS)
    return "%.6f,%.6f,%.6f,%.6f,%d,%d,%d,%d" % [corner.x / view.x, corner.y / view.y, cell / view.x, cell / view.y,
        state.map_size.x, state.map_size.y, at.x, at.y]

func _semantic_action_id(control: Button) -> String:
    if control == battle_report.done:
        return "battle-report-acknowledge"
    return ""

func _queue_web_semantics_sync(_value: float) -> void:
    _defer_web_semantics_sync()

func _defer_web_semantics_sync() -> void:
    if semantic_sync_pending:
        return
    semantic_sync_pending = true
    call_deferred("_flush_web_semantics_sync")

func _flush_web_semantics_sync() -> void:
    semantic_sync_pending = false
    if guided != null and guided.finished:
        _guided_free_questions()  # nothing else watches the screen after the last step
    _sync_web_semantics()

func _activate_semantic_control(args: Array) -> void:
    var index := int(args[0]) if not args.is_empty() else -1
    if index >= 0 and index < semantic_controls.size():
        var control := semantic_controls[index]
        if is_instance_valid(control) and control.is_visible_in_tree() and not control.disabled:
            if control is OptionButton:
                control.show_popup()
                return
            if control.toggle_mode:  # as a tap does: switch first, or a button of a group stays on
                control.button_pressed = control.button_group != null or not control.button_pressed
            if is_instance_valid(control):
                control.pressed.emit()

## Escape in the web list does what it does in the game: the window in front closes, and nothing else.
func _semantic_escape(_args: Array) -> void:
    var dialog := _open_dialog()
    if dialog != null:
        dialog.hide()
    elif confirm_dialog.visible:
        confirm_dialog.cancel()
    elif BlockingWindow.front() != null:
        BlockingWindow.front().dismiss()

func _focus_semantic_control(args: Array) -> void:
    var index := int(args[0]) if not args.is_empty() else -1
    if index >= 0 and index < semantic_controls.size():
        var control := semantic_controls[index]
        if is_instance_valid(control) and control.is_visible_in_tree() and control.focus_mode != Control.FOCUS_NONE:
            control.grab_focus()

# Track each human seat independently. Reloading a campaign starts a new session.
var crown_prompted := {}
var crown_campaign_id := 0
var crown_question_waiting := false

func _check_crown_prompt(progress: Dictionary) -> void:
    if tutorial or guided != null or state.is_computer_turn():
        return
    if crown_campaign_id != state.get_instance_id():
        crown_campaign_id = state.get_instance_id()
        crown_prompted.clear()
    if progress.total_relics == 0 or progress.relics != progress.total_relics or state.is_forging(state.player):
        crown_prompted.erase(state.player)
    elif not crown_prompted.has(state.player):
        crown_prompted[state.player] = true
        crown_question_waiting = true
        _offer_crown_victory.call_deferred(crown_campaign_id, state.player)

func _offer_crown_victory(campaign_id: int, seat: int) -> void:
    while is_inside_tree() and state.get_instance_id() == campaign_id and state.player == seat \
            and state.campaign_outcome == GameState.CampaignOutcome.ONGOING and crown_prompted.has(seat):
        if _map_is_free():
            crown_question_waiting = false
            if state.can_forge_xs_crown(seat):
                _ask_to_forge_xs()
            elif state.scenario_id != GameState.EXTRA_SMALL:
                _show_crown_progress(true)
            else:  # a relic was lost while the question waited
                break
            return
        await get_tree().process_frame
    crown_question_waiting = false
    if campaign_id == crown_campaign_id:
        crown_prompted.erase(seat)

## Extra Small: the relics are together, and only the player's yes begins the forging.
func _ask_to_forge_xs() -> void:
    var campaign_id: int = state.get_instance_id()
    var seat: int = state.player
    var names := PackedStringArray()
    for relic: String in state.crown_holders(seat):
        names.append(tr(GameState.Artifacts.ITEMS[relic].name))
    confirm_dialog.ask(tr("Forge the Lost Crown?"), tr("Your heroes hold all three Crown Relics:") + "\n" + "\n".join(names) + "\n\n" + tr("Forging takes a day. You win when your next turn begins, if you still hold all three.\n\nThe other kingdoms are warned and see the heroes who hold the relics. If one is lost, the forging stops."),
        tr("Forge Crown"), tr("Not Now"), func() -> void:
            if state.get_instance_id() == campaign_id and state.forge_xs_crown(seat):
                _refresh(tr("The Crown is being forged. Guard the relics until your next turn."))
            else:
                _refresh())
    # Neither answer loses progress, so the one the player worked for stands out.
    RealmUi.style_button(confirm_dialog.confirm_button, true, _font(18))
    RealmUi.style_button(confirm_dialog.cancel_button, false, _font(18))

## A question of the map in a window of its own: the Crown Relics or the excavation site.
func _open_dialog() -> AcceptDialog:
    for child: Node in get_children():
        if child is AcceptDialog and child.visible:
            return child
    return null

## Nothing covers the map and no question or battle is waiting for an answer.
func _map_is_free() -> bool:
    if not board_and_controls.visible or enemy_turn_running or not pending_interceptions.is_empty():
        return false
    for panel: Control in [handoff, battle_report, reward_panel, new_day_report, excavation_panel, troop_panel,
            kingdom_overview, campaign_introduction, start_menu, split_panel, exchange_panel, report_history,
            attack_confirmation, neutral_confirmation, recruitment_panel,
            settlement_management, campaign_setup, command_frame, confirm_dialog, watchtower_shell]:
        if panel.visible:
            return false
    return not get_children().any(func(child): return child is Window and child.visible)

## The Crown Relics, or on larger maps the news that they are together. Wide screens put the rule beside the relics.
func _show_crown_progress(prompt := false) -> void:
    var room := UiStyle.room(self)
    var lying: bool = room.x > room.y
    var small: bool = state.scenario_id == GameState.EXTRA_SMALL
    var dialog := AcceptDialog.new()
    dialog.name = "CrownProgress"
    dialog.title = tr("Crown Victory") if prompt else tr("Crown Relics")
    dialog.ok_button_text = tr("Close")
    var scroll := ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    dialog.add_child(scroll)
    var parts := BoxContainer.new()
    parts.vertical = not lying or prompt
    parts.add_theme_constant_override("separation", int(_u(12)))
    scroll.add_child(parts)
    var width := minf(_u(600.0 if lying and not prompt else 330.0), room.x - _u(28.0)) - 32.0
    var column_width := floorf((width - _u(12)) / 2.0) if lying and not prompt else width
    var forgers: Array = [] if prompt else state.crown_forgers(state.player)
    var texts := VBoxContainer.new()
    texts.add_theme_constant_override("separation", int(_u(8)))
    if not prompt:
        var rows := VBoxContainer.new()
        parts.add_child(rows)
        var holders: Dictionary = state.crown_holders(state.player)
        for relic: String in holders:
            var row := HBoxContainer.new()
            row.add_theme_constant_override("separation", int(_u(8)))
            rows.add_child(row)
            var art := CityUi.picture(ArtAssets.artifact_icon(relic), _u(48), _u(48))
            row.add_child(art)
            var held: bool = holders[relic] != ""
            row.add_child(_crown_text(tr(GameState.Artifacts.ITEMS[relic].name) + "\n" + (tr("Held by %s") % holders[relic] if held else tr("Missing")),
                16, column_width - _u(56), held))
    parts.add_child(texts)
    var burial: Vector2i = state.revealed_burial_tile(state.player)
    var forge: Vector2i = TerrainBoard.NO_FOCUS if small else state.known_forge_tile(state.player)
    if state.terrain.has(burial) or state.terrain.has(forge):
        var place := Button.new()
        place.name = "ShowCrownPlace"
        place.text = tr("Show the burial site") if state.terrain.has(burial) else tr("Show the Ancient Forge")
        place.custom_minimum_size.y = _u(44)
        RealmUi.style_button(place, false, _font(15))
        place.pressed.connect(func() -> void:
            dialog.hide()
            command_frame.hide()
            if state.terrain.has(burial):
                _show_burial_site()
            else:
                map_focus_tile = forge
                inspecting_settlement = false
                board.fly_to(forge)
                _refresh())
        texts.add_child(place)
    for forger: Dictionary in forgers:
        texts.add_child(_crown_text(tr("The %s is forging the Crown! They win when their next turn begins. Take a relic from them first.") % state.faction_label(forger.faction), 16, column_width, true))
        for bearer: Dictionary in forger.bearers:
            var button := Button.new()
            button.name = "ShowBearer%d" % texts.get_child_count()
            button.text = tr("Show %s on the map") % bearer.name
            button.custom_minimum_size.y = _u(44)
            RealmUi.style_button(button, false, _font(15))
            button.pressed.connect(func() -> void:
                dialog.hide()
                board.focus_region(bearer.tile, true))
            texts.add_child(button)
    var rule: String
    if small and state.is_forging(state.player):
        rule = tr("Your Crown is being forged. You win when your next turn begins, if your heroes still hold all three relics.")
    elif small:
        rule = tr("Hold all three across your heroes, then select a hero and tap Forge Crown on the map. Forging takes a day, and the other kingdoms are warned. Rivals may remain.")
    else:
        rule = tr("You have all the Crown Relics! You can now pursue Crown victory.") + "\n\n" if prompt else ""
        rule += tr("1. Give one hero all the relics. Backpack items count.\n2. Move that hero to the Ancient Forge at the excavation site.\n3. Tap Forge Crown there and confirm to win.")
    texts.add_child(_crown_text(rule, 15, column_width))
    add_child(dialog)
    dialog.visibility_changed.connect(func() -> void:
        if not dialog.visible:
            dialog.queue_free()
            _defer_web_semantics_sync())
    # The labels know their height once their width is set; the title bar and the answer need the rest.
    scroll.custom_minimum_size = Vector2(width, minf(parts.get_combined_minimum_size().y, room.y - UiStyle.touch_px(self) - 130.0))
    RavenDialog.ask(dialog, self)
    # Centered without its title bar, so a tall window goes down by half of it, and stays on the screen.
    dialog.position.y = maxi(mini(dialog.position.y + 24, int(room.y) - dialog.size.y - 6), 50)
    _defer_web_semantics_sync()

func _crown_text(words: String, points: int, width: float, strong := false) -> Label:
    var label := CityUi.label(words, _font(points), RealmUi.TEXT, strong)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.custom_minimum_size.x = width
    label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    label.size.x = width
    return label

## Everything the selected hero can do where it stands: action -> [caption, picture, what it does].
func _place_actions(army: Dictionary) -> Dictionary:
    var found := {}
    if tutorial != null or state.is_computer_turn():
        return found
    var actor: int = state.player
    var burial: Vector2i = state.revealed_burial_tile(actor)
    if state.terrain.has(burial) and army.get("tile") != burial and state.campaign_outcome == GameState.CampaignOutcome.ONGOING:
        found.burial = [tr("Burial Site"), ArtAssets.site("buried_relic"), _show_burial_site]
    if not board.selected or army.is_empty():
        return found
    var city: Dictionary = state.settlement_at(army.tile)
    if city.get("owner", 0) == actor:
        found.enter = [tr("Enter City"), ArtAssets.city_thumbnail(false), _open_city_from_map.bind(army.tile)]
        if not Economy.is_occupied(city) and CityUi.reserve_total(city) > 0:
            found.recruit_city = [tr("Recruit · Full") if state.is_recruitment_full(actor, army.tile) else tr("Recruit"), null, _recruit_in_city.bind(army.tile)]
    if not state.tower_garrison(actor, army.tile).is_empty():
        found.watchtower = [tr("Watchtower"), null, _open_watchtower]
    var site: Dictionary = state.neutral_recruitment_site(actor)
    if not site.is_empty() and not site.production.is_empty():
        var troop: String = site.production.keys()[0]
        var caption := tr("Recruit Dragons") if troop == "dragons" else tr("Recruit Eagles") if troop == "giant_eagles" else tr("Recruit")
        found.recruit_site = [caption, ArtAssets.troop_portrait(troop), _open_neutral_recruitment]
    if not state.chest_rewards(actor).is_empty():
        found.chest = [tr("Open Chest"), HUD_GOLD_ICON, _open_chest]
    if army.tile == state.revealed_burial_tile(actor) and state.can_excavate(actor):
        found.excavate = [tr("Excavate"), HUD_CROWN_ICON, _open_excavation]
    if state.can_forge_xs_crown(actor):
        found.forge = [tr("Forge Crown"), HUD_CROWN_ICON, _ask_to_forge_xs]
    elif _forging_hero(army) != 0:
        found.forge = [tr("Forge Crown"), HUD_CROWN_ICON, _ask_to_forge]
    if not state.resurrection_options(actor).is_empty():
        found["raise"] = [tr("Resurrect"), ArtAssets.site("fallen_hero"), _open_resurrection]
    return found

func _sync_place_buttons(army: Dictionary) -> void:
    var found := _place_actions(army)
    for action: String in place_buttons:
        var button: Button = place_buttons[action]
        button.visible = found.has(action)
        if button.visible:
            button.text = found[action][0]
            button.icon = found[action][1]
            if action == "recruit_city":
                var full: bool = state.is_recruitment_full(state.player, army.tile)
                button.accessibility_name = "%s · %s" % [tr("Recruit"), tr("Garrison full")] if full else ""
                if button.get_meta("full", false) != full:
                    button.set_meta("full", full)
                    var size := button.get_theme_font_size("font_size")
                    if full:
                        RealmUi.style_spent(button, size)
                    else:
                        RealmUi.style_button(button, false, size)

## The rules are asked again at the press: a button that no longer applies does nothing and goes.
func _use_place(action: String) -> void:
    var found := _place_actions(state.selected_army(state.player))
    if found.has(action):
        found[action][2].call()
    else:
        _refresh()

func _recruit_in_city(tile: Vector2i) -> void:
    _open_city_from_map(tile, SettlementManagement.TAB_RECRUIT)

## The hero of the selected army who can forge the Lost Crown here; 0 when nobody can.
func _forging_hero(army: Dictionary) -> int:
    if state.scenario_id == GameState.EXTRA_SMALL or army.tile != state.known_forge_tile(state.player):
        return 0
    for hero: Dictionary in army.heroes:
        for relic: String in state.carried_crown_relics(hero):
            if state.can_forge_crown(state.player, hero.id, relic):
                return hero.id
    return 0

func _ask_to_forge() -> void:
    troop_panel.selected_hero_id = _forging_hero(state.selected_army(state.player))
    board_and_controls.hide()
    troop_panel.open(state)  # always the hero, also when a city was looked at last
    if troop_panel.forge_button.is_visible_in_tree():
        troop_panel.forge_button.pressed.emit()

func _offer_dig_stop(destination: Vector2i, resume := Callable(), stop := Callable(), on_the_way := false) -> void:
    if tutorial != null or guided != null or not state.last_interceptions.is_empty() or not board_and_controls.visible:
        return
    var army: Dictionary = state.selected_army(state.player)
    if army.is_empty() or army.tile != state.revealed_burial_tile(state.player):
        return
    if state.can_excavate(state.player):
        _open_excavation()
        return
    var dialog := ConfirmationDialog.new()
    dialog.name = "ExcavationSite"
    dialog.title = tr("Excavation Site")
    dialog.dialog_text = tr("Excavation requires a fresh turn.\nWould you like to stop here and\nexcavate next turn?")
    dialog.ok_button_text = tr("Stop Here")
    dialog.cancel_button_text = tr("Continue Moving")
    dialog.get_label().add_theme_font_size_override("font_size", _font(15))
    for choice: Button in [dialog.get_ok_button(), dialog.get_cancel_button()]:
        choice.custom_minimum_size.y = _u(44)
    if stop.is_valid():
        dialog.confirmed.connect(stop)
    dialog.get_cancel_button().pressed.connect(func() -> void:
        if resume.is_valid():
            resume.call()
        elif army.tile != destination:
            preview_destination = destination
            _refresh()
            _follow_preview(on_the_way))
    dialog.visibility_changed.connect(func() -> void:
        if not dialog.visible:
            dialog.queue_free()
            _defer_web_semantics_sync())
    add_child(dialog)
    RavenDialog.ask(dialog, self, dialog.get_ok_button())
    dialog.get_ok_button().grab_focus()
    _defer_web_semantics_sync()
