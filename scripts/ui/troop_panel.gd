extends MarginContainer


signal finished
signal merge_requested
signal split_requested
signal ally_meeting_requested(target_id: int)
signal recruitment_requested
signal construction_requested
signal tavern_requested
## The Lost Crown was forged: the campaign is won.
signal crown_forged
signal level_up_requested
## What the panel shows changed without the panel opening or closing; assistive tools are told again.
signal presentation_changed

const Construction = preload("res://scripts/core/construction.gd")
const Economy = preload("res://scripts/core/economy.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const QuantityPicker = preload("res://scripts/ui/quantity_picker.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const Movement = preload("res://scripts/core/movement.gd")
const MovementFormat = preload("res://scripts/core/movement_format.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const Battle = preload("res://scripts/core/battle.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const MovementRing = preload("res://scripts/ui/movement_ring.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const SettlementTroopSlots = preload("res://scripts/ui/settlement_troop_slots.gd")
const ArmyStacksPanel = preload("res://scripts/ui/army_stacks.gd")
const UnitStats = preload("res://scripts/core/unit_stats.gd")
const HERO_PORTRAITS = preload("res://assets/heroes/hero-portraits.png")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
## From this canvas width the panel has room for the army's heroes inside the card; a tablet or desktop is short, so
## the row they would take is worth saving.
const WIDE := 860.0
const HERO_CLASSES := ["Warlord", "Warden", "Ranger"]

var state
var summary: Label
var summary_scroll: ScrollContainer
var troop_option: ChoiceStrip
var quantity: QuantityPicker
var feedback: Label
var to_army: Button
var to_garrison: Button
var to_ally: Button
var meet_ally: Button
var ally_option: ChoiceStrip
var disband_button: Button
var confirmation: ConfirmationDialog
var pending_disband: Dictionary
var merge_button: Button
var split_button: Button
var build_button: Button
var tavern_button: Button
var forge_button: Button
var forge_confirmation: ConfirmationDialog
var level_up_button: Button
var shell: ResponsiveShell
var settlement_slots: SettlementTroopSlots
var hero_tabs: HFlowContainer
var hero_details: Label
var hero_xp: ProgressBar
var hero_sheet: HeroSheet
var army_stacks: ArmyStacksPanel
var unit_card: HBoxContainer
var unit_card_title: Label
var unit_card_text: Label
var hero_extras: Label
var hero_xp_label: Label
var management_box: VBoxContainer
var management_heading: HBoxContainer
var hero_card: HBoxContainer
var card_portrait: TextureRect
var card_class: Label
var card_level: Label
var card_movement: ProgressBar
var card_movement_value: Label
var hero_card_frame: PanelContainer
var card_title: Label
var card_stats: Label
## Abilities and whole-army bonuses, opened from the portrait.
var portrait_button: Button
var hero_facts: VBoxContainer
var disband_quantity: QuantityPicker
var disband_text: Label
var card_leadership: ProgressBar
var power_sheet: ArmyPowerSheet
var transfer_controls: VBoxContainer
var action_grid: GridContainer
## A garrison stack's values stand below the garrison, where it was tapped; an army stack's in the hero sheet.
var garrison_card: PanelContainer
var formation_grid: GridContainer
var selected_hero_id := -1

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    shell.heading.text = tr("Hero and Army")
    shell.use_mockup_header(func() -> void: finished.emit())
    RavenTheme.title_label(shell.heading, 38)
    management_box = VBoxContainer.new()
    var box := management_box
    box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_theme_constant_override("separation", 5)
    shell.content.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE  # the slot rows need a constant width (SlotRow)
    shell.content.add_child(box)
    management_heading = HBoxContainer.new()
    var heading := management_heading
    box.add_child(heading)
    summary_scroll = ScrollContainer.new()
    summary_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summary_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    heading.add_child(summary_scroll)
    summary = Label.new()
    summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary_scroll.add_child(summary)
    level_up_button = _add_button(heading, "OpenLevelUp", "Level Up", func() -> void: level_up_requested.emit())
    level_up_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    hero_tabs = HFlowContainer.new()
    hero_tabs.name = "ArmyHeroTabs"
    hero_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_child(hero_tabs)
    hero_details = Label.new()
    hero_details.name = "SelectedHeroDetails"
    hero_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hero_details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    box.add_child(hero_details)
    hero_xp = ProgressBar.new()
    hero_xp.name = "HeroExperienceBar"
    hero_xp.custom_minimum_size = Vector2(0, 18)
    hero_xp.accessibility_name = tr("Hero experience toward the next level")
    hero_xp.show_percentage = false
    hero_xp_label = Label.new()
    hero_xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hero_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hero_xp_label.add_theme_font_size_override("font_size", 12)
    hero_xp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hero_xp.add_child(hero_xp_label)
    box.add_child(hero_xp)
    hero_sheet = HeroSheet.new()
    hero_sheet.slot_pressed.connect(_slot_pressed)
    hero_sheet.backpack_pressed.connect(_backpack_pressed)
    hero_sheet.give_pressed.connect(_give_artifact)
    hero_sheet.presentation_changed.connect(presentation_changed.emit)
    hero_sheet.recipient_controls = _hero_tab_controls
    hero_sheet.drag.blocked = func() -> bool: return open_question() != null
    box.add_child(hero_sheet)
    hero_sheet.places_marked.connect(_mark_recipients)
    army_stacks = ArmyStacksPanel.new()
    army_stacks.stack_selected.connect(_army_stack_selected)
    army_stacks.power_pressed.connect(_open_power)
    box.add_child(army_stacks)
    _build_unit_card()
    hero_extras = Label.new()
    hero_extras.name = "HeroAbilities"
    hero_extras.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(hero_extras)
    hero_details.hide()  # the sheet shows the same facts as tiles; the text stays for assistive tools and tests
    _build_hero_card(box)
    var transfer_details := VBoxContainer.new()
    transfer_controls = transfer_details
    transfer_details.name = "TroopTransferControls"
    box.add_child(transfer_details)
    troop_option = ChoiceStrip.new()
    troop_option.name = "TransferTroop"
    troop_option.visible = false  # the stack tiles below are the selector (#473)
    box.add_child(troop_option)
    shell.track_touch(troop_option)
    quantity = QuantityPicker.new()
    quantity.name = "TransferQuantity"
    quantity.set_idle(true)
    quantity.min_value = 1
    quantity.max_value = 99
    quantity.value = 1
    quantity.prefix = "Quantity"
    quantity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    transfer_details.add_child(quantity)
    shell.track_touch(quantity)
    ally_option = ChoiceStrip.new()
    ally_option.name = "TransferRecipient"
    ally_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    transfer_details.add_child(ally_option)
    shell.track_touch(ally_option)
    ally_option.item_selected.connect(_recipient_selected)
    var ally_buttons := HBoxContainer.new()
    ally_buttons.add_theme_constant_override("separation", 8)
    transfer_details.add_child(ally_buttons)
    to_ally = _add_button(ally_buttons, "ToAlly", tr("To Ally"), _transfer_to_ally)
    meet_ally = _add_button(ally_buttons, "MeetAlly", tr("Meet / Exchange"), _meet_with_ally)
    UiStyle.steel_button(to_ally)
    UiStyle.steel_button(meet_ally)
    to_ally.custom_minimum_size.x = 104
    var actions := GridContainer.new()
    actions.columns = 2
    action_grid = actions
    box.add_child(actions)
    to_army = _add_button(actions, "ToArmy", "To Army", _transfer.bind(true))
    to_garrison = _add_button(actions, "ToGarrison", "To Garrison", _transfer.bind(false))
    settlement_slots = SettlementTroopSlots.new()
    settlement_slots.transfer_requested.connect(_transfer_slot)
    settlement_slots.selection_changed.connect(_limit_quantity)
    settlement_slots.recruitment_requested.connect(func() -> void: recruitment_requested.emit())
    box.add_child(settlement_slots)
    settlement_slots.set_compact_switching(true)  # portrait: army above garrison, full-width stacks
    feedback = Label.new()
    feedback.text = " "
    feedback.add_theme_font_size_override("font_size", 20)
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(feedback)
    var formation := GridContainer.new()
    formation.columns = 2
    formation_grid = formation
    box.add_child(formation)
    merge_button = _add_button(formation, "MergeArmies", "Merge", func() -> void: merge_requested.emit())
    split_button = _add_button(formation, "SplitArmy", "Split army", func() -> void: split_requested.emit())
    UiStyle.steel_button(split_button)
    build_button = _add_button(formation, "BuildCapital", "Build", func() -> void: construction_requested.emit())
    tavern_button = _add_button(formation, "OpenTavern", "Tavern", func() -> void: tavern_requested.emit())
    # Bottom row as in the hero mockup: Split army (when a second hero can leave) and Done.
    split_button.reparent(shell.actions)
    merge_button.reparent(shell.actions)
    shell.actions.move_child(merge_button, 0)
    UiStyle.steel_button(merge_button)
    UiStyle.gold_button(_add_button(shell.actions, "TroopDone", "Done", func() -> void: finished.emit()))
    management_heading.hide()  # the tiles carry the stats; the text summary stays for assistive tools and tests
    quantity.hide()
    action_grid.hide()
    confirmation = ConfirmationDialog.new()
    confirmation.title = tr("Disband troops")
    confirmation.ok_button_text = tr("Disband")
    _build_disband_question()
    confirmation.transient = true
    confirmation.exclusive = true
    confirmation.confirmed.connect(_confirm_disband)
    confirmation.canceled.connect(func() -> void: pending_disband.clear())
    add_child(confirmation)
    forge_button = _add_button(box, "ForgeCrown", tr("Forge the Lost Crown"), func() -> void: _ask(forge_confirmation))
    UiStyle.gold_button(forge_button)
    forge_button.add_theme_font_size_override("font_size", 25)
    forge_confirmation = ConfirmationDialog.new()
    forge_confirmation.title = tr("Ancient Forge")
    forge_confirmation.dialog_text = tr("Forge the Lost Crown and win the campaign?")
    forge_confirmation.ok_button_text = tr("Forge the Lost Crown")
    forge_confirmation.transient = true
    forge_confirmation.exclusive = true
    forge_confirmation.confirmed.connect(_confirm_forge)
    add_child(forge_confirmation)
    power_sheet = ArmyPowerSheet.new()
    add_child(power_sheet)
    for dialog: AcceptDialog in [confirmation, forge_confirmation, power_sheet]:
        dialog.visibility_changed.connect(presentation_changed.emit)
    get_window().size_changed.connect(_reorder_management_sections)
    _reorder_management_sections()

func _bar_style(fill: Color) -> Array[StyleBoxFlat]:
    var background := StyleBoxFlat.new()
    background.bg_color = Color("2a2420")
    background.border_color = RavenTheme.BRASS_DARK
    background.set_border_width_all(2)
    background.set_corner_radius_all(4)
    var bar := StyleBoxFlat.new()
    bar.bg_color = fill
    bar.border_color = RavenTheme.BRASS_DARK
    bar.set_border_width_all(2)
    bar.set_corner_radius_all(4)
    return [background, bar]

func _style_bar(bar: ProgressBar, fill: Color) -> void:
    var styles := _bar_style(fill)
    bar.add_theme_stylebox_override("background", styles[0])
    bar.add_theme_stylebox_override("fill", styles[1])

func _build_hero_card(box: VBoxContainer) -> void:
    hero_card_frame = PanelContainer.new()
    hero_card_frame.name = "HeroCardFrame"
    var frame: StyleBoxTexture = RavenTheme.page_style().duplicate()
    frame.content_margin_left = 22.0
    frame.content_margin_right = 22.0
    frame.content_margin_top = 18.0
    frame.content_margin_bottom = 22.0
    hero_card_frame.add_theme_stylebox_override("panel", frame)
    box.add_child(hero_card_frame)
    var rows := VBoxContainer.new()
    rows.add_theme_constant_override("separation", 6)
    hero_card_frame.add_child(rows)
    hero_card = HBoxContainer.new()
    hero_card.name = "HeroCard"
    hero_card.add_theme_constant_override("separation", 14)
    rows.add_child(hero_card)
    var portrait_frame := PanelContainer.new()
    var portrait_style := StyleBoxFlat.new()
    portrait_style.bg_color = RavenTheme.NAVY_DEEP
    portrait_style.border_color = RavenTheme.BRASS
    portrait_style.set_border_width_all(4)
    portrait_style.set_corner_radius_all(4)
    portrait_style.shadow_color = Color(RavenTheme.INK, 0.6)
    portrait_style.shadow_size = 3
    portrait_style.set_content_margin_all(4)
    portrait_frame.add_theme_stylebox_override("panel", portrait_style)
    portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    hero_card.add_child(portrait_frame)
    card_portrait = TextureRect.new()
    card_portrait.custom_minimum_size = Vector2(128, 128)
    card_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    card_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    portrait_frame.add_child(card_portrait)
    _build_portrait_button(portrait_frame)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    column.add_theme_constant_override("separation", 3)
    hero_card.add_child(column)
    card_title = _ink_label(32)
    card_title.clip_text = true
    card_title.add_theme_font_override("font", RavenTheme.display_font())
    card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var title_row := HBoxContainer.new()
    title_row.add_theme_constant_override("separation", 12)
    title_row.add_child(card_title)
    column.add_child(title_row)
    card_class = _ink_label(23, true)
    card_class.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # next to Level Up a long rank gives way, not the screen
    column.add_child(card_class)
    card_level = _ink_label(23)
    title_row.add_child(card_level)
    hero_xp.reparent(column)
    hero_xp.custom_minimum_size = Vector2(0, 28)
    _style_bar(hero_xp, Color("d9a93c"))
    _bar_text(hero_xp_label)
    card_movement = ProgressBar.new()
    card_movement.name = "HeroMovementBar"
    card_movement.show_percentage = false
    card_movement.min_value = 0.0
    card_movement.max_value = 1.0
    card_movement.step = 0.001
    card_movement.custom_minimum_size = Vector2(0, 28)
    card_movement.accessibility_name = tr("Movement points remaining")
    column.add_child(card_movement)
    card_movement_value = Label.new()
    card_movement.add_child(card_movement_value)
    _bar_text(card_movement_value)
    card_leadership = ProgressBar.new()
    card_leadership.visible = false  # leadership has its own tile; the bar stays as engine-facing state
    card_leadership.show_percentage = false
    column.add_child(card_leadership)
    level_up_button.reparent(hero_card)
    level_up_button.custom_minimum_size.x = 118
    level_up_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    level_up_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    UiStyle.gold_button(level_up_button)
    level_up_button.add_theme_font_size_override("font_size", 22)
    var values := MarginContainer.new()  # clear of the ornaments in the lower corners
    for side: String in ["margin_left", "margin_right"]:
        values.add_theme_constant_override(side, 12)
    rows.add_child(values)
    hero_sheet.stats_row.reparent(values)
    hero_facts = VBoxContainer.new()
    hero_facts.name = "HeroFacts"
    var facts_area := MarginContainer.new()
    facts_area.add_theme_constant_override("margin_left", 20)
    facts_area.add_child(hero_facts)
    rows.add_child(facts_area)
    card_stats = _ink_label(20)
    card_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hero_facts.add_child(card_stats)
    hero_extras.reparent(hero_facts)
    hero_extras.add_theme_font_size_override("font_size", 20)
    hero_extras.add_theme_color_override("font_color", RavenTheme.INK)
    hero_extras.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    hero_facts.visibility_changed.connect(func() -> void: facts_area.visible = hero_facts.visible)
    hero_facts.hide()

## The portrait opens what the hero is capable of; a band across its foot says so.
func _build_portrait_button(portrait_frame: PanelContainer) -> void:
    portrait_button = Button.new()
    portrait_button.name = "HeroAbilitiesToggle"
    portrait_button.focus_mode = Control.FOCUS_NONE
    portrait_button.mouse_filter = Control.MOUSE_FILTER_PASS
    for state_name: String in ["normal", "hover", "pressed", "disabled", "focus"]:
        portrait_button.add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
    portrait_button.pressed.connect(_toggle_facts)
    portrait_frame.add_child(portrait_button)
    var band := Label.new()
    band.text = tr("Abilities")
    band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    band.offset_top = -26.0
    band.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    band.mouse_filter = Control.MOUSE_FILTER_IGNORE
    band.add_theme_font_size_override("font_size", 17)
    band.add_theme_color_override("font_color", RavenTheme.CREAM)
    var shade := StyleBoxFlat.new()
    shade.bg_color = Color(RavenTheme.NAVY_DEEP, 0.82)
    band.add_theme_stylebox_override("normal", shade)
    portrait_button.add_child(band)

func _toggle_facts() -> void:
    hero_facts.visible = not hero_facts.visible
    presentation_changed.emit()

func _ink_label(font_size: int, bold := false) -> Label:
    return HeroSheet._label("", font_size, bold)

## The value of a bar, written on the bar.
func _bar_text(label: Label) -> void:
    label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_override("font", RavenTheme.body_font(true))
    label.add_theme_font_size_override("font_size", 20)
    label.add_theme_color_override("font_color", Color.WHITE)
    label.add_theme_color_override("font_outline_color", RavenTheme.INK)
    label.add_theme_constant_override("outline_size", 6)

func _refresh_hero_card(army: Dictionary, troops_in_army: Dictionary) -> void:
    var hero: Dictionary = {}
    for candidate: Dictionary in army.heroes:
        if candidate.id == selected_hero_id:
            hero = candidate
    if hero.is_empty() and not army.heroes.is_empty():
        hero = army.heroes.front()
    card_portrait.texture = _hero_portrait(hero) if not hero.is_empty() else null
    portrait_button.accessibility_name = tr("Abilities of %s") % hero.get("name", "")
    card_title.text = str(hero.name) if not hero.is_empty() else _display_army_name(army)
    card_class.text = HeroPresentation.class_and_rank(hero) if not hero.is_empty() else ""
    card_level.text = tr("Level %d") % hero.level if not hero.is_empty() else ""
    var used := Movement.leadership_used(troops_in_army)
    var limit: int = state.leadership(army)
    card_leadership.max_value = maxf(limit, 1)
    card_leadership.value = used
    army_stacks.heading.text = tr("Army · %d of %d leadership") % [used, limit]
    var power: Dictionary = state.army_power(state.player, state._selected_armies.get(state.player, 0))
    army_stacks.power_button.visible = not power.is_empty()
    if not power.is_empty():
        army_stacks.show_power(power.total)
    var movement := MovementRing.describe(army)
    var allowance_units: int = maxi(int(movement.allowance_units), 1)
    card_movement.value = float(movement.remaining_numerator) / float(allowance_units * int(movement.denominator))
    _style_bar(card_movement, movement.color)
    card_movement_value.text = tr("%s / %s movement") % [_format_movement(movement), MovementFormat.from_units(Movement.army_allowance(army))]
    # Only the best commander counts, so with several heroes the army's bonus can differ from the shown hero's.
    card_stats.visible = army.heroes.size() > 1
    card_stats.text = tr("Whole army: troop attack +%s, troop defense +%s") % [
        _format_percent(HeroPresentation.commander_bonus(army.heroes, "attack_bonus")),
        _format_percent(HeroPresentation.commander_bonus(army.heroes, "defense_bonus"))]

func _reorder_management_sections() -> void:
    if management_box == null or hero_card == null or settlement_slots == null or management_heading == null or forge_button == null:
        return
    var wide := get_viewport_rect().size.x >= WIDE
    var home: Control = hero_card if wide else management_box
    if hero_tabs.get_parent() != home:
        hero_tabs.reparent(home, false)
        hero_tabs.custom_minimum_size.x = 250.0 if wide else 0.0
        hero_tabs.size_flags_horizontal = Control.SIZE_SHRINK_END if wide else Control.SIZE_EXPAND_FILL
        hero_tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_FILL
    # Who commands and their four values, the army, what the hero carries; then the older transfer controls until the
    # exchange and garrison screens replace them (#660, #661).
    var order: Array[Control] = [hero_card_frame, forge_button, hero_tabs, hero_details, army_stacks, hero_sheet,
        feedback, transfer_controls, troop_option, settlement_slots, garrison_card, action_grid, formation_grid, management_heading]
    var index := 0
    for section: Control in order:
        if section != null and section.get_parent() == management_box:  # the XP bar now lives inside the hero card
            management_box.move_child(section, index)
            index += 1

func open(game_state) -> void:
    state = game_state
    pending_disband.clear()
    hero_facts.hide()
    hero_sheet.select_artifact("")
    settlement_slots.clear_selection()
    quantity.value = 1
    feedback.text = " "
    _refresh()
    summary_scroll.scroll_vertical = 0
    show()
    shell.content.scroll_vertical = 0

func _add_button(parent: Container, node_name: String, label: String, action: Callable) -> Button:
    var button := Button.new()
    button.name = node_name
    button.text = label
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    parent.add_child(button)
    shell.track_action(button)
    return button

## Tap a backpack item: wear it, replacing whatever occupies its slot (#471).
func _backpack_pressed(artifact_id: String) -> void:
    var item: Dictionary = Artifacts.ITEMS[artifact_id]
    _move_artifact(artifact_id, "backpack", selected_hero_id, item.slot, tr("%s equipped.") % item.name)

## Hand an item to another hero of this army; it goes into the backpack (#556).
func _give_artifact(artifact_id: String, from_place: String, hero_id: int) -> void:
    for hero: Dictionary in state.selected_army(state.player).heroes:
        if hero.id == hero_id:
            _move_artifact(artifact_id, from_place, hero_id, "backpack",
                tr("%s is now in %s's backpack.") % [Artifacts.ITEMS[artifact_id].name, hero.name])
            return

## Move one artifact by the engine's rules and say what came of it where the player is looking. Changing the hero's own
## equipment keeps the army's standing order; a hand-over between heroes follows the management rules.
func _move_artifact(artifact_id: String, from_place: String, to_hero: int, to_place: String, done: String) -> void:
    var result: Dictionary = state.preview_artifact(state.player, selected_hero_id, from_place, to_hero, to_place, artifact_id)
    var moved := false
    if result.available and to_hero == selected_hero_id:
        moved = state.equip_artifact(state.player, to_hero, artifact_id, to_place != "backpack")
    elif result.available:
        result = state.change_artifact(state.player, selected_hero_id, from_place, to_hero, to_place, artifact_id, result)
        moved = result.success
        if result.reason == "mandatory_decision":
            result.message = tr("Choose the waiting reward first.")
    var answer := done
    if not moved:
        answer = tr("%s must stay: the troops need its leadership. Free %d first.") % [
            tr(Artifacts.ITEMS[result.artifact].name), result.shortfall] if result.get("reason", "") == "capacity" \
            else tr(str(result.get("message", "That change is not allowed here.")))
    feedback.text = " "
    _refresh()
    if moved:
        hero_sheet.select_artifact("")  # let go, so that a tap on another hero shows that hero again
    hero_sheet.show_answer(answer)

## The other heroes of the army take the chosen or carried item: their portraits are marked and say so.
func _mark_recipients(item: Dictionary) -> void:
    if not item.is_empty() and unit_card.visible:
        settlement_slots.clear_selection()  # one thing is chosen at a time: an item or a stack
    for tab: Button in hero_tabs.get_children():
        var takes: bool = not item.is_empty() and tab.get_meta("hero_id") != selected_hero_id
        tab.text = tr("%s\nGive it here") % tab.accessibility_name if takes else tab.get_meta("label")
        for state_name: String in ["normal", "hover"]:
            if takes:
                var box := StyleBoxFlat.new()
                box.bg_color = Color("1f4a2c")
                box.border_color = Color("6fd08c")
                box.set_border_width_all(4)
                box.set_corner_radius_all(4)
                box.set_content_margin_all(8)
                tab.add_theme_stylebox_override(state_name, box)
            else:
                tab.remove_theme_stylebox_override(state_name)

## With an item chosen, a tap on another hero hands it over; otherwise it shows that hero.
func _hero_tab_pressed(hero_id: int) -> void:
    var item := hero_sheet.chosen()
    if item.is_empty() or hero_id == selected_hero_id:
        _select_hero(hero_id)
    else:
        _give_artifact(item.id, item.place, hero_id)

## The hero of this army who can forge the Lost Crown here, as {hero_id, artifact}; {} when nobody can.
func _forger() -> Dictionary:
    for hero: Dictionary in state.selected_army(state.player).get("heroes", []):
        for artifact_id: String in state.carried_crown_relics(hero):
            if state.can_forge_crown(state.player, hero.id, artifact_id):
                return {"hero_id": hero.id, "artifact": artifact_id}
    return {}

func _confirm_forge() -> void:
    var forger := _forger()
    if not forger.is_empty() and state.forge_crown(state.player, forger.hero_id, forger.artifact):
        crown_forged.emit()

func _hero_tab_controls() -> Dictionary:
    var controls := {}
    for tab: Node in hero_tabs.get_children():
        controls[tab.get_meta("hero_id")] = tab
    return controls

## Tap an artifact slot: wear the first fitting backpack item, or return the worn one (#471).
func _slot_pressed(slot: String) -> void:
    var army: Dictionary = state.selected_army(state.player)
    for hero: Dictionary in army.heroes:
        if hero.id != selected_hero_id:
            continue
        var worn: String = hero.get("equipment", {}).get(slot, "")
        var wanted := worn
        var equip := worn.is_empty()
        if equip:
            for candidate: String in hero.get("backpack", []):
                if HeroSheet.Artifacts.ITEMS[candidate].slot == slot:
                    wanted = candidate
                    break
            if wanted.is_empty():
                hero_sheet.show_answer(tr("Nothing in the backpack fits the %s slot.") % slot)
                return
        _move_artifact(wanted, "backpack" if equip else slot, hero.id, slot if equip else "backpack",
            tr("%s %s.") % [Artifacts.ITEMS[wanted].name, tr("equipped") if equip else tr("returned to the backpack")])
        return

func _refresh() -> void:
    var faction: Dictionary = state.factions[state.player]
    var army: Dictionary = state.selected_army(state.player)
    var troops_in_army: Dictionary = army.troops
    var capital: Dictionary = state.managed_settlement(state.player)
    var at_capital := not capital.is_empty()
    var garrison: Dictionary = capital.get("garrison", {})
    var army_origins: Dictionary = state.army_origins(army)
    var garrison_origins: Dictionary = state.garrison_origins(capital) if at_capital else {}
    settlement_slots.visible = at_capital
    _reorder_management_sections()
    army_stacks.show_army(troops_in_army, army_origins)
    if at_capital:
        settlement_slots.show_rosters(troops_in_army, garrison, army_origins, garrison_origins)
        settlement_slots.show_reserves(capital.get("production", {}), capital.civilization, Economy.is_occupied(capital))
    to_army.visible = at_capital
    to_garrison.visible = at_capital
    _refresh_transfer_recipients(faction.armies)
    disband_button.disabled = troops_in_army.is_empty()
    forge_button.visible = not _forger().is_empty()
    level_up_button.visible = not state.level_up_heroes(state.player).is_empty()
    # Merge joins armies on one square; Split needs a second hero to stay behind (#599).
    merge_button.visible = not state.companion_army_ids(state.player).is_empty()
    split_button.visible = army.heroes.size() > 1
    build_button.visible = at_capital
    tavern_button.visible = at_capital and capital.buildings.has("Tavern")
    var troops := troops_in_army.merged(garrison).keys()
    troops.sort()
    var selected: String = troop_option.get_selected_metadata() if troop_option.selected >= 0 else ""
    troop_option.clear()
    var lines := PackedStringArray()
    summary_scroll.custom_minimum_size.y = 156 if at_capital else 96
    if at_capital:
        var occupation := " · Occupied" if Economy.is_occupied(capital) else ""
        lines.append("%s · %s · %s%s" % [
            state.settlement_name(capital), capital.civilization, Construction.classification(capital.buildings), occupation,
        ])
    var army_name := _display_army_name(army)
    lines.append("%s · %d / %d leadership" % [
        army_name, Movement.leadership_used(troops_in_army), state.leadership(army),
    ])
    var movement := MovementRing.describe(army)
    lines.append("Movement · %s / %s MP · Scouting %d" % [
        _format_movement(movement), MovementFormat.from_units(Movement.army_allowance(army)),
        Heroes.highest(army.heroes, "scouting"),
    ])
    var attack_bonus := HeroPresentation.commander_bonus(army.heroes, "attack_bonus")
    var defense_bonus := HeroPresentation.commander_bonus(army.heroes, "defense_bonus")
    lines.append("Commander bonuses · Troop attack %s · Troop defense %s" % [
        _format_percent(attack_bonus), _format_percent(defense_bonus),
    ])
    if at_capital:
        lines.append("Garrison %d / %d leadership" % [Movement.leadership_used(garrison), capital.garrison_capacity])
        if garrison.is_empty():
            lines.append("No garrison will remain when this army leaves.")
    lines.append("")
    for troop: String in troops:
        var label := SettlementSummary.troop_name(troop, "")
        var entry := "%s · Army %d" % [label, troops_in_army.get(troop, 0)]
        if at_capital:
            entry += " · Garrison %d" % garrison.get(troop, 0)
        lines.append(entry)
        var army_cohort: Dictionary = army_origins.get(troop, {})
        var garrison_cohort: Dictionary = garrison_origins.get(troop, {})
        if _has_distinct_origin(army_cohort) or _has_distinct_origin(garrison_cohort):
            for origin: String in TroopRoster.ORIGINS:
                if army_cohort.has(origin) or garrison_cohort.has(origin):
                    var detail := "  %s · %d" % [SettlementSummary.cohort_name(troop, origin), army_cohort.get(origin, 0)]
                    if at_capital:
                        detail += " / %d" % garrison_cohort.get(origin, 0)
                    lines.append(detail)
        troop_option.add_item(label)
        troop_option.set_item_metadata(troop_option.item_count - 1, troop)
        if troop == selected:
            troop_option.select(troop_option.item_count - 1)
    if not at_capital and army_stacks.selected_troop.is_empty():
        troop_option.select(-1)  # no highlighted stack means nothing is chosen for disband or transfer
    if at_capital:
        lines.append_array(_settlement_details(capital, army.heroes))
    summary.text = "\n".join(lines)
    _refresh_hero_management(army)
    _refresh_hero_card(army, troops_in_army)
    if unit_card.visible:  # an item just worn can change the pace
        if at_capital:
            _show_unit_card(settlement_slots.selected_troop, settlement_slots.selected_from_army)
        else:
            _show_unit_card(army_stacks.selected_troop)
    _limit_army_actions()

func _display_army_name(army: Dictionary) -> String:
    if army.heroes.size() == 1:
        return str(army.heroes.front().name)
    var number: Variant = army.get("combined_number", army.get("army_number", null))
    return "Army %d" % int(number) if number is int and int(number) > 0 else tr("Combined army")

func _refresh_hero_management(army: Dictionary) -> void:
    for child: Node in hero_tabs.get_children():
        if child is Control:
            shell.untrack_touch(child)
        hero_tabs.remove_child(child)
        child.queue_free()
    if army.heroes.is_empty():
        selected_hero_id = -1
        hero_tabs.hide()
        hero_details.hide()
        hero_xp.hide()
        hero_sheet.hide()
        hero_extras.hide()
        return
    hero_tabs.show()
    hero_details.show()
    hero_xp.show()
    hero_sheet.show()
    hero_details.hide()
    var selected: Dictionary = {}
    for hero: Dictionary in army.heroes:
        var button := Button.new()
        button.name = "HeroTab%d" % hero.id
        button.set_meta("hero_id", hero.id)
        button.text = tr("%s\n%s · Level %d") % [hero.name, tr(hero.class), hero.level]
        button.set_meta("label", button.text)
        button.add_theme_font_size_override("font_size", 19)
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        button.tooltip_text = "%s · %s · Level %d" % [hero.name, hero.class, hero.level]
        button.accessibility_name = hero.name
        button.accessibility_description = "%s · %s · Level %d" % [hero.name, hero.class, hero.level]
        button.toggle_mode = true
        button.button_pressed = hero.id == selected_hero_id
        button.custom_minimum_size = Vector2(104, 56)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.icon = _hero_portrait(hero)
        button.expand_icon = true
        button.pressed.connect(_hero_tab_pressed.bind(hero.id))
        hero_tabs.add_child(button)
        shell.track_action(button)
        if hero.id == selected_hero_id:
            selected = hero
    if selected.is_empty():
        selected = army.heroes.front()
        selected_hero_id = selected.id
        for button: Button in hero_tabs.get_children():
            button.button_pressed = button.name == "HeroTab%d" % selected_hero_id
    hero_details.text = HeroPresentation.details(selected)
    var level: int = selected.level
    var floor_xp := Heroes.experience_for_level(level)
    var next_xp := Heroes.experience_for_level(level + 1)
    hero_xp.min_value = floor_xp
    hero_xp.max_value = next_xp
    hero_xp.value = clampi(selected.get("experience", 0), floor_xp, next_xp)
    hero_xp.tooltip_text = "%d XP to level %d" % [maxi(next_xp - selected.get("experience", 0), 0), level + 1]
    var experience: int = selected.get("experience", 0)
    if not selected.get("level_options", []).is_empty():
        hero_xp_label.text = tr("Ready for level %d") % (level + 1)
    elif level >= Heroes.MAX_LEVEL:
        hero_xp_label.text = tr("%d XP · Highest level") % experience
    else:
        hero_xp_label.text = tr("%d / %d XP") % [experience, next_xp]
    hero_sheet.show_hero(selected, Movement.leadership_used(army.troops), state.leadership(army) if army.heroes.size() > 1 else -1,
        army.heroes.filter(func(hero: Dictionary) -> bool: return hero.id != selected.id))
    hero_extras.text = "\n".join(HeroPresentation.abilities(selected))
    hero_extras.visible = not hero_extras.text.is_empty()
    hero_tabs.visible = army.heroes.size() > 1

func _hero_portrait(hero: Dictionary) -> Texture2D:
    var column: int = HERO_CLASSES.find(hero.class)
    if column < 0:
        return null
    var faction: Dictionary = state.factions[state.player]
    # Raven Crown busts (the same art as the HUD ribbon and carousel); the older atlas is the fallback.
    var painted := ArtAssets.hero_portrait(hero, faction.civilization)
    if painted != null:
        return painted
    var row := 1 if faction.civilization == "Orc" else 0
    var cell := Vector2(HERO_PORTRAITS.get_width() / 3.0, HERO_PORTRAITS.get_height() / 2.0)
    var portrait := AtlasTexture.new()
    portrait.atlas = HERO_PORTRAITS
    portrait.region = Rect2(Vector2(column, row) * cell, cell)
    return portrait

func _select_hero(hero_id: int) -> void:
    selected_hero_id = hero_id
    _refresh()

func _format_movement(display: Dictionary) -> String:
    return MovementFormat.fraction_points(int(display.remaining_numerator), int(display.denominator))

func _gcd(a: int, b: int) -> int:
    if a == 0:
        return maxi(b, 1)
    while b != 0:
        var remainder: int = a % b
        a = b
        b = remainder
    return a

func _format_percent(value: float) -> String:
    return "%d%%" % roundi(value * 100.0)

func _has_distinct_origin(cohort: Dictionary) -> bool:
    return not cohort.is_empty() and not (cohort.size() == 1 and cohort.has("Human"))

func _settlement_details(settlement: Dictionary, visitors: Array) -> PackedStringArray:
    var names := PackedStringArray()
    for hero: Dictionary in visitors:
        names.append(hero.name)
    var lines := PackedStringArray(["", "Visiting heroes · " + ", ".join(names), "", "Recruitment reserves"])
    lines.append_array(SettlementSummary.stock(settlement))
    lines.append("")
    lines.append_array(SettlementSummary.development(settlement, state.day))
    var tavern: Dictionary = state.tavern_status(state.player, settlement.tile)
    var candidates := PackedStringArray()
    for candidate: Dictionary in tavern.get("candidates", []):
        candidates.append("%s (%s)" % [candidate.name, candidate.class])
    if not candidates.is_empty():
        lines.append("Tavern candidates · " + ", ".join(candidates))
    return lines

func _transfer(to_army: bool) -> void:
    if troop_option.selected < 0:
        return
    var troop: String = troop_option.get_selected_metadata()
    if state.transfer_at_capital(state.player, troop, int(quantity.value), to_army):
        settlement_slots.clear_selection()
        feedback.text = "Troops transferred."
        _refresh()
    else:
        feedback.text = "Check troop count and capacity."

func _transfer_slot(troop: String, to_army: bool) -> void:
    if state.transfer_at_capital(state.player, troop, int(quantity.value), to_army):
        settlement_slots.clear_selection()
        feedback.text = tr("Troops transferred.")
        _refresh()
    else:
        var site: Dictionary = state.managed_settlement(state.player)
        var army: Dictionary = state.selected_army(state.player)
        var source: Dictionary = site.get("garrison", {}) if to_army else army.get("troops", {})
        var available: int = source.get(troop, 0)
        if int(quantity.value) > available:
            feedback.text = tr("Only %d available in the selected source.") % available
        else:
            feedback.text = tr("The destination does not have enough capacity.")
        settlement_slots.hint.text = feedback.text

func _refresh_transfer_recipients(armies: Dictionary) -> void:
    var selected := ally_option.get_selected_id()
    ally_option.clear()
    var adjacent: Array[int] = state.adjacent_transfer_armies(state.player)
    var recipients: Array = state.army_roster(state.player, state.player)
    var selected_army_id: int = state.army_id_at(state.player, state.selected_army(state.player).tile)
    recipients.erase(selected_army_id)
    ally_option.visible = not recipients.is_empty()
    meet_ally.visible = ally_option.visible
    for army_id: int in recipients:
        var army: Dictionary = armies[army_id]
        var hero: Dictionary = army.heroes.front()
        var tile: Vector2i = army.tile
        ally_option.add_item(tr("%s (%d, %d)") % [hero.name, tile.x, tile.y], army_id)
        if army_id == selected:
            ally_option.select(ally_option.item_count - 1)
    to_ally.disabled = state.selected_army(state.player).troops.is_empty()
    _recipient_selected(ally_option.selected)

func _recipient_selected(_index: int) -> void:
    if to_ally == null or ally_option == null:
        return
    to_ally.visible = ally_option.visible and state.adjacent_transfer_armies(state.player).has(ally_option.get_selected_id())

func _transfer_to_ally() -> void:
    if troop_option.selected < 0 or ally_option.selected < 0:
        return
    var troop: String = troop_option.get_selected_metadata()
    if state.transfer_to_army(state.player, ally_option.get_selected_id(), troop, int(quantity.value)):
        settlement_slots.clear_selection()
        feedback.text = tr("Troops transferred.")
        _refresh()
    else:
        feedback.text = tr("Check troop count, capacity and terrain.")

func _meet_with_ally() -> void:
    if ally_option.selected < 0:
        return
    ally_meeting_requested.emit(ally_option.get_selected_id())

func _request_disband() -> void:
    if troop_option.selected < 0:
        return
    var troop: String = troop_option.get_selected_metadata()
    var held: int = state.selected_army(state.player).troops.get(troop, 0)
    if held < 1:
        return
    pending_disband = {"player": state.player, "troop": troop, "quantity": 1}
    disband_quantity.set_available(held)
    disband_quantity.value = 1
    disband_quantity.visible = held > 1
    _describe_disband()
    _ask(confirmation)

func _build_disband_question() -> void:
    var question := VBoxContainer.new()
    question.add_theme_constant_override("separation", 12)
    confirmation.add_child(question)
    disband_text = Label.new()
    disband_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    disband_text.custom_minimum_size.x = 440
    disband_text.add_theme_color_override("font_color", RavenTheme.INK)
    disband_text.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    disband_text.add_theme_font_size_override("font_size", 23)
    question.add_child(disband_text)
    disband_quantity = QuantityPicker.new()
    disband_quantity.compact = true
    disband_quantity.slider.accessibility_name = tr("How many to disband")
    disband_quantity.minus.accessibility_name = tr("One fewer")
    disband_quantity.plus.accessibility_name = tr("One more")
    disband_quantity.value_label.add_theme_font_size_override("font_size", 25)
    disband_quantity.value_label.add_theme_color_override("font_color", RavenTheme.INK)
    for step: Button in [disband_quantity.minus, disband_quantity.plus]:
        step.add_theme_font_size_override("font_size", 34)
    question.add_child(disband_quantity)
    disband_quantity.value_changed.connect(func(count: float) -> void:
        if not pending_disband.is_empty():
            pending_disband.quantity = int(count)
            _describe_disband()
            presentation_changed.emit())

## The dialog that covers the screen, or null.
func open_question() -> AcceptDialog:
    for dialog: AcceptDialog in [confirmation, forge_confirmation, power_sheet]:
        if dialog != null and dialog.visible:
            return dialog
    return null

func question_buttons() -> Array[Button]:
    var question := open_question()
    var buttons: Array[Button] = [question.get_ok_button()]
    if question is ConfirmationDialog:
        buttons.append(question.get_cancel_button())
    if question == confirmation and disband_quantity.visible:
        buttons.append_array([disband_quantity.minus, disband_quantity.plus])
    return buttons

## What the open dialog says, for assistive technology.
func question_text() -> PackedStringArray:
    var question := open_question()
    if question == power_sheet:
        return power_sheet.visible_text()
    return PackedStringArray([question.title, disband_text.text if question == confirmation else question.dialog_text])

func _describe_disband() -> void:
    disband_text.text = tr("Disband %d of %d %s? They leave for good.") % [pending_disband.quantity,
        int(disband_quantity.max_value), SettlementSummary.troop_name(pending_disband.troop, "")]

func _open_power() -> void:
    var power: Dictionary = state.army_power(state.player, state._selected_armies.get(state.player, 0))
    if power.is_empty():
        return
    power_sheet.show_power(power, state.selected_army(state.player), state.factions[state.player].civilization)
    power_sheet.fit(get_viewport_rect().size)
    _ask(power_sheet)
    await get_tree().process_frame
    if power_sheet.visible:
        power_sheet.fit(get_viewport_rect().size)
        power_sheet.popup_centered()
        presentation_changed.emit()  # Close may have moved

## A question that must not be answered by accident: both answers are large, and the harmless one is ready.
func _ask(dialog: AcceptDialog) -> void:
    dialog.add_theme_stylebox_override("panel", RavenTheme.page_style())
    dialog.add_theme_font_override("title_font", RavenTheme.display_font())
    dialog.add_theme_font_size_override("title_font_size", 25)
    dialog.add_theme_constant_override("title_height", 44)
    var border := StyleBoxFlat.new()
    border.bg_color = RavenTheme.NAVY_DEEP
    border.border_color = RavenTheme.BRASS
    border.set_border_width_all(3)
    border.set_corner_radius_all(4)
    border.expand_margin_top = 48.0
    for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
        border.set_expand_margin(side, 4.0)
    dialog.add_theme_stylebox_override("embedded_border", border)
    dialog.add_theme_stylebox_override("embedded_unfocused_border", border)
    dialog.get_label().add_theme_color_override("font_color", RavenTheme.INK)
    dialog.get_label().add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    dialog.get_label().add_theme_font_size_override("font_size", 23)
    var cancel: Button = dialog.get_cancel_button() if dialog is ConfirmationDialog else dialog.get_ok_button()
    for button: Button in [dialog.get_ok_button(), cancel]:
        button.add_theme_font_size_override("font_size", 23)
    dialog.add_theme_constant_override("buttons_min_width", 170)
    dialog.add_theme_constant_override("buttons_min_height", int(UiStyle.touch_px(self)))
    dialog.reset_size()
    dialog.popup_centered()
    cancel.grab_focus()

func _confirm_disband() -> void:
    if pending_disband.is_empty():
        return
    var whole: bool = pending_disband.quantity == int(state.selected_army(state.player).troops.get(pending_disband.troop, 0))
    var success: bool = state.disband_troops(pending_disband.player, pending_disband.troop,
        pending_disband.quantity)
    pending_disband.clear()
    if success:
        settlement_slots.clear_selection()
        feedback.text = tr("Troops disbanded.")
        _refresh()
    else:
        # Only an army over water or mountains is refused: without a flyer it could not stay there.
        var over_ground: bool = Movement.is_ground_passable(state.terrain, state.selected_army(state.player).tile)
        unit_card_text.text = tr("They cannot be disbanded now.") if over_ground \
            else tr("At least one must stay: only flying troops can hold this square.") if whole \
            else tr("They must stay: only flying troops can hold this square.")

## The chosen stack in the place of the chosen item, with Disband beside its values.
func _build_unit_card() -> void:
    unit_card = HBoxContainer.new()
    unit_card.name = "UnitStatsCard"
    unit_card.add_theme_constant_override("separation", 12)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    column.add_theme_constant_override("separation", 0)
    unit_card.add_child(column)
    unit_card_title = _ink_label(21, true)
    column.add_child(unit_card_title)
    unit_card_text = _ink_label(19)
    unit_card_text.name = "UnitStatsText"
    unit_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(unit_card_text)
    disband_button = _add_button(unit_card, "Disband", tr("Disband…"), _request_disband)
    disband_button.custom_minimum_size.x = 124
    disband_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    disband_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    RavenTheme.apply_wood_button(disband_button, 20)
    unit_card.hide()
    unit_card.visibility_changed.connect(_swap_detail)
    hero_sheet.detail_area.add_child(unit_card)
    garrison_card = PanelContainer.new()
    garrison_card.add_theme_stylebox_override("panel", RavenTheme.page_style())
    garrison_card.hide()
    management_box.add_child(garrison_card)

## One line about the chosen item or stack: whichever was chosen last.
func _swap_detail() -> void:
    var below := unit_card.get_parent() == garrison_card
    hero_sheet.detail.visible = below or not unit_card.visible
    garrison_card.visible = below and unit_card.visible

## What the selected stack is worth (#531). Movement is army-wide; the card says which stack sets the pace.
## Garrisoned troops belong to no army, so only their own pace applies to them.
func _show_unit_card(troop: String, from_army := true) -> void:
    var army: Dictionary = state.selected_army(state.player)
    var site: Dictionary = state.managed_settlement(state.player)
    var group: Dictionary = army if from_army else {"troops": site.get("garrison", {}), "heroes": [], "movement_spent": Vector2i(0, 1)}
    var facts: Dictionary = UnitStats.describe(group, troop)
    if facts.is_empty():
        unit_card.hide()
        return
    unit_card_title.text = tr("%s · %d · %d leadership") % [SettlementSummary.troop_name(troop, ""), facts.quantity, facts.leadership_total]
    unit_card_text.text = "\n".join(PackedStringArray([
        tr("Attack %d · Defense %d · Health %d") % [facts.attack, facts.defense, facts.hp],
        (tr("Flies %s") if facts.flies else tr("Walks %s")) % facts.base_text + " · " + (facts.explanation if from_army else tr("Garrison troops stay until a hero takes them.")),
    ]))
    disband_button.visible = from_army
    hero_sheet.select_artifact("")
    var place: Container = hero_sheet.detail_area if from_army else garrison_card
    if unit_card.get_parent() != place:
        unit_card.reparent(place, false)
    unit_card.show()
    _swap_detail()

func _army_stack_selected(troop: String) -> void:
    if settlement_slots.visible:
        settlement_slots.select_stack(troop, true)  # one selection for both rows; _limit_quantity shows it
        return
    _show_unit_card(troop)
    _choose_troop(troop)
    var army: Dictionary = state.selected_army(state.player)
    quantity.set_idle(false)
    quantity.visible = ally_option.visible  # nobody else to send troops to: Disband asks for its own number
    quantity.set_available(int(army.troops.get(troop, 1)))

## Disband and To Ally take troops from the army, so in a settlement they need one of its stacks tapped: a tapped
## garrison stack must never cost the army its troops.
func _limit_army_actions() -> void:
    var from_army: bool = not settlement_slots.visible \
        or (settlement_slots.selected_from_army and not settlement_slots.selected_troop.is_empty())
    var idle: bool = not from_army or state.selected_army(state.player).get("troops", {}).is_empty()
    disband_button.disabled = idle
    to_ally.disabled = idle
    # A troop can only go to the side it is not on.
    var chosen := not settlement_slots.selected_troop.is_empty()
    to_army.disabled = not chosen or settlement_slots.selected_from_army
    to_garrison.disabled = not chosen or not settlement_slots.selected_from_army
    presentation_changed.emit()

## Disband and the transfer buttons act on the stack that was tapped, in the field and in a settlement.
func _choose_troop(troop: String) -> void:
    for index in troop_option.item_count:
        if troop_option.get_item_metadata(index) == troop:
            troop_option.select(index)

## Cap the quantity picker at what the selected stack holds (#473).
func _limit_quantity() -> void:
    if settlement_slots.selected_troop.is_empty():
        army_stacks.clear_selection()
        unit_card.hide()
        if not settlement_slots.visible:
            troop_option.select(-1)
        quantity.set_idle(true)
        quantity.hide()
        action_grid.hide()
        quantity.set_available(99)
        _limit_army_actions()
        return
    quantity.show()
    action_grid.show()
    army_stacks.select(settlement_slots.selected_troop if settlement_slots.selected_from_army else "")
    var site: Dictionary = state.managed_settlement(state.player)
    var army: Dictionary = state.selected_army(state.player)
    var source: Dictionary = army.get("troops", {}) if settlement_slots.selected_from_army else site.get("garrison", {})
    quantity.set_idle(false)
    quantity.set_available(int(source.get(settlement_slots.selected_troop, 1)))
    _choose_troop(settlement_slots.selected_troop)
    _limit_army_actions()
    _show_unit_card(settlement_slots.selected_troop, settlement_slots.selected_from_army)
