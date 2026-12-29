extends MarginContainer


signal browse_requested(army_id: int, hero_id: int)
var hero_arrows: Array[Button] = []
var swipe_origin := Vector2.INF
var swipe_finger := -1
signal finished
signal merge_requested
signal split_requested
signal city_requested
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
const Artifacts = preload("res://scripts/core/artifacts.gd")
const MovementRing = preload("res://scripts/ui/movement_ring.gd")
const TroopRoster = preload("res://scripts/core/troop_roster.gd")
const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const ArmyStacksPanel = preload("res://scripts/ui/army_stacks.gd")
const UnitStats = preload("res://scripts/core/unit_stats.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const RavenDialog = preload("res://scripts/ui/raven_dialog.gd")
const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const ArmyPace = preload("res://scripts/ui/army_pace.gd")
## From this canvas width the panel has room for the army's heroes inside the card; a tablet or desktop is short, so
## the row they would take is worth saving.
const WIDE := 860.0

var state
var summary: Label
var summary_scroll: ScrollContainer
var feedback: Label
var disband_button: Button
var confirmation: ConfirmationDialog
var pending_disband: Dictionary
var merge_button: Button
var split_button: Button
var city_button: Button
var forge_button: Button
var forge_confirmation: ConfirmationDialog
var level_up_button: Button
var shell: ResponsiveShell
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
var rank_button: Button  # the rank; opens what the ranks give (#733)
var rank_sign: HeroRankSheet.Insignia
var rank_sheet: HeroRankSheet
var _rank_hero := {}
var card_level: Label
var card_movement: ProgressBar
var card_movement_value: Label
var hero_card_frame: PanelContainer
var card_title: Label
var card_health: ProgressBar
var card_health_value: Label
var card_experience: RealmUi.Fact
var next_rank: Label
## Where the movement comes from (#839): the hero alone, the slowest troops, the army with its best bonus, what is left.
var pace_box: VBoxContainer
var pace_heading: Label
var pace_solo: RealmUi.Fact
var pace_slowest: RealmUi.Fact
var pace_army: RealmUi.Fact
var pace_left: RealmUi.Fact
var shared_command := false
var card_stats: Label
## Abilities and whole-army bonuses, opened from the portrait.
var portrait_button: Button
var hero_facts: VBoxContainer
var disband_quantity: QuantityPicker
var disband_text: Label
var card_leadership: ProgressBar
var power_sheet: ArmyPowerSheet
var selected_hero_id := -1

func _ready() -> void:
    shell = ResponsiveShell.new()
    add_child(shell)
    shell.heading.text = tr("Hero and Army")
    shell.use_mockup_header(func() -> void: finished.emit())
    shell.use_realm_style()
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
    feedback = Label.new()
    feedback.text = " "
    feedback.add_theme_font_size_override("font_size", 20)
    feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(feedback)
    # The bottom row stays in view while the page scrolls: Merge, Split army, Open City and Done, as far as they apply.
    merge_button = _add_button(shell.actions, "MergeArmies", "Merge", func() -> void: merge_requested.emit())
    split_button = _add_button(shell.actions, "SplitArmy", "Split army", func() -> void: split_requested.emit())
    RealmUi.style_button(merge_button)
    RealmUi.style_button(split_button)
    # One way into the city; its garrison, recruits, buildings and Tavern are there (#652).
    city_button = _add_button(shell.actions, "OpenCity", tr("Open City"), city_requested.emit)
    RealmUi.style_button(city_button)
    RealmUi.style_button(_add_button(shell.actions, "TroopDone", "Done", func() -> void: finished.emit()), true)
    management_heading.hide()  # the tiles carry the stats; the text summary stays for assistive tools and tests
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
    RealmUi.style_button(forge_button, true, 25)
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
    rank_sheet = HeroRankSheet.new()
    add_child(rank_sheet)
    for dialog: AcceptDialog in [confirmation, forge_confirmation, power_sheet, rank_sheet]:
        dialog.visibility_changed.connect(presentation_changed.emit)
    get_window().size_changed.connect(_reorder_management_sections)
    get_window().size_changed.connect(_refit_sheet)
    _reorder_management_sections()

func _build_hero_card(box: VBoxContainer) -> void:
    hero_card_frame = PanelContainer.new()
    hero_card_frame.name = "HeroCardFrame"
    hero_card_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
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
    portrait_style.bg_color = RealmUi.PLATE_DOWN
    portrait_style.border_color = RealmUi.EDGE
    portrait_style.set_border_width_all(2)
    portrait_style.set_corner_radius_all(4)
    portrait_style.set_content_margin_all(2)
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
    # The name and the level stand in the title row, as on every management screen.
    card_title = shell.heading
    card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    card_level = RealmUi.label("", 23, RealmUi.GOLD, true)
    card_level.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    var title_row := card_title.get_parent()
    title_row.add_child(card_level)
    title_row.move_child(card_level, card_title.get_index() + 1)
    for direction in [-1, 1]:
        var button := Button.new()
        button.icon = UiStyle.glyph("previous" if direction < 0 else "next")
        button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        button.accessibility_name = tr("Previous hero") if direction < 0 else tr("Next hero")
        button.custom_minimum_size = Vector2(56, 44)
        RealmUi.style_button(button, false, 16)
        button.pressed.connect(_browse.bind(direction))
        title_row.add_child(button)
        title_row.move_child(button, card_title.get_index() if direction < 0 else card_level.get_index() + 1)
        shell.track_action(button)
        hero_arrows.append(button)
    title_row.add_theme_constant_override("separation", 6)
    card_title.resized.connect(_fit_hero_name)
    var rank_row := HBoxContainer.new()
    rank_row.add_theme_constant_override("separation", 10)
    column.add_child(rank_row)
    card_class = RealmUi.label("", 23, RealmUi.TEXT, true)
    card_class.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # next to Level Up a long rank gives way, not the screen
    card_class.resized.connect(_fit_rank)
    _build_rank_button(rank_row)
    card_health_value = RealmUi.label("", 20, RealmUi.GOOD)
    rank_row.add_child(card_health_value)
    card_health = ProgressBar.new()
    card_health.name = "HeroHealthBar"
    card_health.accessibility_name = tr("Hero health")
    RealmUi.style_meter(card_health)
    column.add_child(card_health)
    card_experience = RealmUi.Fact.new(tr("Experience"), 20)
    card_experience.title.autowrap_mode = TextServer.AUTOWRAP_OFF
    card_experience.title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    hero_xp_label = card_experience.value
    column.add_child(card_experience)
    hero_xp.reparent(column)
    RealmUi.style_meter(hero_xp)
    card_leadership = ProgressBar.new()
    card_leadership.visible = false  # leadership has its own tile; the bar stays as engine-facing state
    card_leadership.show_percentage = false
    column.add_child(card_leadership)
    level_up_button.reparent(hero_card)
    level_up_button.custom_minimum_size.x = 118
    level_up_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    level_up_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    RealmUi.style_button(level_up_button, true, 22)
    next_rank = RealmUi.label("", 20, RealmUi.QUIET)
    next_rank.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    rows.add_child(next_rank)
    hero_sheet.stats_row.reparent(rows)
    _build_pace(rows)
    hero_facts = VBoxContainer.new()
    hero_facts.name = "HeroFacts"
    rows.add_child(hero_facts)
    card_stats = RealmUi.label("", 18)
    card_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    rows.add_child(card_stats)
    hero_extras.reparent(hero_facts)
    hero_extras.add_theme_font_size_override("font_size", 20)
    hero_extras.add_theme_color_override("font_color", RealmUi.TEXT)
    hero_facts.hide()

func _build_pace(rows: VBoxContainer) -> void:
    pace_box = VBoxContainer.new()
    pace_box.name = "HeroMovement"
    pace_box.add_theme_constant_override("separation", 0)
    rows.add_child(pace_box)
    pace_heading = RealmUi.section(tr("Movement"))
    pace_solo = RealmUi.Fact.new(tr("Hero alone"))
    pace_slowest = RealmUi.Fact.new(tr("Slowest troops"))
    pace_army = RealmUi.Fact.new(tr("Army with hero bonus"))
    pace_left = RealmUi.Fact.new(tr("Remaining this turn"))
    pace_left.title.add_theme_color_override("font_color", RealmUi.GOOD)
    pace_army.title.size_flags_stretch_ratio = 3.0  # names the heroes who give the bonus
    card_movement_value = pace_left.value
    card_movement = ProgressBar.new()
    card_movement.name = "HeroMovementBar"
    card_movement.min_value = 0.0
    card_movement.max_value = 1.0
    card_movement.step = 0.001
    card_movement.accessibility_name = tr("Movement points remaining")
    for part: Control in [pace_heading, pace_solo, pace_slowest, pace_army, pace_left, card_movement]:
        pace_box.add_child(part)

## A long name or rank takes a smaller size before it is ever cut.
func _browse(direction: int) -> void:
    if not is_visible_in_tree() or open_question() != null or not hero_arrows[0].visible:
        return
    var owners := {}
    var armies: Dictionary = state.factions[state.player].armies
    for id in armies:
        for hero: Dictionary in armies[id].heroes:
            owners[hero.id] = id
    var ids := owners.keys()
    ids.sort() # Hero IDs are assigned monotonically at recruitment.
    var index := ids.find(selected_hero_id)
    if index >= 0 and ids.size() > 1:
        var target: int = ids[wrapi(index + direction, 0, ids.size())]
        browse_requested.emit(owners[target], target)

func _input(event: InputEvent) -> void:
    if not event is InputEventScreenTouch or not is_visible_in_tree() or hero_arrows.is_empty():
        return
    if event.pressed:
        if swipe_finger >= 0:
            swipe_finger = -1
        elif event.position.y >= hero_card.global_position.y and event.position.y < pace_box.get_global_rect().end.y:
            swipe_origin = event.position
            swipe_finger = event.index
    elif event.index == swipe_finger:
        swipe_finger = -1
        var delta: Vector2 = event.position - swipe_origin
        if not event.canceled and absf(delta.x) > maxf(2 * absf(delta.y), size.x * 0.15):
            _browse(-signi(int(delta.x)))

func _fit_hero_name() -> void:
    _fit_words(card_title, 40, 20)

func _fit_rank() -> void:
    _fit_words(card_class, 23, 17)

func _fit_words(label: Label, points: int, least: int) -> void:
    var font := label.get_theme_font("font")
    while points > least and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > label.size.x:
        points -= 1
    if label.get_theme_font_size("font_size") != points:
        label.add_theme_font_size_override("font_size", points)

## The other heroes take a row of their own. On a short screen the next rank and the hero's solo pace then move behind the
## portrait, so that the army, the equipment and the backpack stay in view together.
func _fit_hero_card() -> void:
    if pace_left == null:
        return
    var short := CityUi.compact(self)
    _fit_hero_name()
    var tucked := short and shared_command
    _move_to(next_rank, hero_facts if tucked else hero_card.get_parent(), 0 if tucked else 1)
    _move_to(pace_solo, hero_facts if tucked else pace_box, 1)
    var low := UiStyle.room(self).y / CityUi.unit(self) < 800.0  # a tablet held sideways, and every small phone
    hero_sheet.equipment_label.visible = not low  # every slot and every row has its name
    pace_heading.visible = not low
    management_box.add_theme_constant_override("separation", 2 if low else 6)
    hero_card.get_parent().add_theme_constant_override("separation", 3 if low else 6)

func _move_to(part: Control, home: Node, index: int) -> void:
    if part.get_parent() != home:
        part.reparent(home, false)
        home.move_child(part, index)

func _build_rank_button(home: Container) -> void:
    rank_button = Button.new()
    rank_button.name = "HeroRank"
    RealmUi.style_button(rank_button)
    rank_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rank_button.pressed.connect(_open_ranks)
    UiStyle.keep_touch_height(rank_button)
    home.add_child(rank_button)
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
    row.add_theme_constant_override("separation", 8)
    rank_button.add_child(row)
    rank_sign = HeroRankSheet.Insignia.new(0, 38.0)
    row.add_child(rank_sign)
    card_class.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card_class.size_flags_vertical = Control.SIZE_EXPAND_FILL
    card_class.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    card_class.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_child(card_class)

func _open_ranks() -> void:
    if _rank_hero.is_empty():
        return
    rank_sheet.show_ranks(_rank_hero)
    rank_sheet.fit(UiStyle.room(self))
    _ask(rank_sheet)
    _refit_sheet()

## The text has its height a frame after its width; a turned phone needs both again.
func _refit_sheet() -> void:
    await get_tree().process_frame
    for sheet: AcceptDialog in [power_sheet, rank_sheet]:
        if sheet.visible:
            sheet.fit(UiStyle.room(self))
            await get_tree().process_frame
            if sheet.visible:
                sheet.fit(UiStyle.room(self))
                sheet.popup_centered()
                presentation_changed.emit()  # Close may have moved

## The portrait opens what the hero is capable of; a band across its foot says so.
func _build_portrait_button(portrait_frame: PanelContainer) -> void:
    portrait_button = Button.new()
    portrait_button.name = "HeroAbilitiesToggle"
    portrait_button.mouse_filter = Control.MOUSE_FILTER_PASS
    RealmUi.style_button(portrait_button)  # for its focus frame
    for state_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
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
    band.add_theme_color_override("font_color", RealmUi.TEXT)
    var shade := StyleBoxFlat.new()
    shade.bg_color = Color(RealmUi.PLATE_DOWN, 0.82)
    band.add_theme_stylebox_override("normal", shade)
    portrait_button.add_child(band)

func _toggle_facts() -> void:
    hero_facts.visible = not hero_facts.visible
    presentation_changed.emit()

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
    next_rank.text = HeroPresentation.next_milestone(hero)
    next_rank.visible = not next_rank.text.is_empty()
    var health := int(hero.get("hp", Heroes.BASE_HP))
    var most := int(hero.get("max_hp", Heroes.BASE_HP))
    card_health.max_value = maxi(most, 1)
    card_health.value = health
    card_health_value.text = tr("%d / %d HP") % [health, most]
    for part: Control in [card_health, card_health_value, card_experience]:
        part.visible = not hero.is_empty()
    card_class.text = HeroPresentation.class_and_rank(hero) if not hero.is_empty() else ""
    _rank_hero = hero
    if level_up_button.visible and not HeroPresentation.Heroes.unlocked_milestones(hero).is_empty():
        card_class.text = tr(HeroPresentation.title(hero))  # Level Up takes the room of the class
    _fit_rank()
    for arrow: Button in hero_arrows:
        arrow.visible = state.active_hero_count(state.player) > 1 and not hero.is_empty()
    shared_command = army.heroes.size() > 1
    rank_button.visible = not hero.is_empty()
    _fit_hero_card()
    if not hero.is_empty():
        rank_sign.show_rank(HeroPresentation.Heroes.unlocked_milestones(hero).size())
        rank_button.accessibility_name = tr("Rank of %s: %s") % [hero.name, card_class.text]
    card_level.text = tr("Level %d") % hero.level if not hero.is_empty() else ""
    var used := Movement.leadership_used(troops_in_army)
    var limit: int = state.leadership(army)
    card_leadership.max_value = maxf(limit, 1)
    card_leadership.value = used
    var power: Dictionary = state.army_power(state.player, state._selected_armies.get(state.player, 0))
    army_stacks.power_button.visible = not power.is_empty()
    if not power.is_empty():
        army_stacks.show_power(power.total)
    _show_pace(ArmyPace.describe(army, hero))
    # Only the best commander counts, so with several heroes the army's bonus can differ from the shown hero's.
    card_stats.visible = army.heroes.size() > 1
    card_stats.text = (tr("Hero leadership %d") % HeroPresentation.capacity(hero) + " | " if shared_command else "") + tr("Army: Atk +%s, Def +%s, movement +%d") % [
        _format_percent(HeroPresentation.commander_bonus(army.heroes, "attack_bonus")),
        _format_percent(HeroPresentation.commander_bonus(army.heroes, "defense_bonus")),
        Heroes.highest(army.heroes, "movement_bonus")]

func _show_pace(pace: Dictionary) -> void:
    var several: bool = pace.has_troops or shared_command  # otherwise the hero's own pace says it all
    pace_solo.show_value(ArmyPace.solo_text(pace))
    pace_slowest.visible = pace.has_troops
    pace_slowest.title.text = tr("Slowest troops") if pace.slowest.size() > 1 else tr("Slowest troop")
    pace_slowest.show_value(ArmyPace.slowest_text(pace), RealmUi.WARN)
    pace_army.visible = several
    pace_army.show_value(ArmyPace.army_text(pace))
    pace_army.title.text = tr("Army, %s") % ArmyPace.bonus_text(pace) if shared_command and not pace.bonus_heroes.is_empty() \
        else tr("Army with hero bonus")
    pace_left.show_value(ArmyPace.remaining_text(pace))
    card_movement.value = float(pace.ring.remaining_numerator) / float(maxi(pace.ring.allowance_units, 1) * int(pace.ring.denominator))
    RealmUi.style_meter(card_movement, pace.ring.color)

func _reorder_management_sections() -> void:
    if management_box == null or hero_card == null or management_heading == null or forge_button == null:
        return
    _fit_hero_card()
    var wide := UiStyle.room(self).x >= WIDE
    var home: Control = hero_card if wide else management_box
    if hero_tabs.get_parent() != home:
        hero_tabs.reparent(home, false)
        hero_tabs.custom_minimum_size.x = 220.0 if wide else 0.0
        hero_tabs.size_flags_horizontal = Control.SIZE_SHRINK_END if wide else Control.SIZE_EXPAND_FILL
        hero_tabs.size_flags_vertical = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_FILL
    # Who commands and their five values, the army, what the hero carries; in a city then the way into it.
    var order: Array[Control] = [hero_card_frame, forge_button, hero_tabs, hero_details, army_stacks, hero_sheet,
        feedback, management_heading]
    var index := 0
    for section: Control in order:
        if section != null and section.get_parent() == management_box:  # the XP bar now lives inside the hero card
            management_box.move_child(section, index)
            index += 1

func open(game_state) -> void:
    swipe_finger = -1
    state = game_state
    pending_disband.clear()
    hero_facts.hide()
    hero_sheet.select_artifact("")
    army_stacks.clear_selection()
    unit_card.hide()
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
        _clear_stack()  # one thing is chosen at a time: an item or a stack
    for tab: Button in hero_tabs.get_children():
        var takes: bool = not item.is_empty() and tab.get_meta("hero_id") != selected_hero_id
        tab.text = tr("%s\nGive it here") % tab.accessibility_name if takes else tab.get_meta("label")
        _style_tab(tab, takes)

func _style_tab(tab: Button, takes := false) -> void:
    RealmUi.style_button(tab, tab.button_pressed and not takes, 19)
    tab.add_theme_stylebox_override("hover_pressed", tab.get_theme_stylebox("hover"))
    if tab.button_pressed:  # a toggled button draws its pressed look
        tab.add_theme_stylebox_override("pressed", tab.get_theme_stylebox("normal"))
    if takes:
        for state_name: String in ["normal", "hover"]:
            tab.add_theme_stylebox_override(state_name, RealmUi.box(Color("1f4a2c"), RealmUi.GOOD, 4))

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
    var army: Dictionary = state.selected_army(state.player)
    var troops_in_army: Dictionary = army.troops
    var capital: Dictionary = state.managed_settlement(state.player)
    var at_capital := not capital.is_empty()
    var garrison: Dictionary = capital.get("garrison", {})
    var army_origins: Dictionary = state.army_origins(army)
    var garrison_origins: Dictionary = state.garrison_origins(capital) if at_capital else {}
    _reorder_management_sections()
    army_stacks.show_army(troops_in_army, army_origins)
    disband_button.disabled = troops_in_army.is_empty()
    forge_button.visible = not _forger().is_empty()
    level_up_button.visible = not state.level_up_heroes(state.player).is_empty()
    # Merge joins armies on one square; Split needs a second hero to stay behind (#599).
    merge_button.visible = not state.companion_army_ids(state.player).is_empty()
    split_button.visible = army.heroes.size() > 1
    city_button.visible = at_capital
    var troops := troops_in_army.merged(garrison).keys()
    troops.sort()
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
        lines.append("Garrison room %d / %d" % [Movement.leadership_used(garrison), capital.garrison_capacity])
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
    if at_capital:
        lines.append_array(_settlement_details(capital, army.heroes))
    summary.text = "\n".join(lines)
    _refresh_hero_management(army)
    _refresh_hero_card(army, troops_in_army)
    if unit_card.visible:  # an item just worn can change the pace
        _show_unit_card(army_stacks.selected_troop)
    presentation_changed.emit()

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
    for button: Button in hero_tabs.get_children():
        _style_tab(button)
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
        hero_xp_label.text = tr("Level %d ready") % (level + 1)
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
    return ArtAssets.hero_portrait(hero, state.factions[state.player].civilization)

func _select_hero(hero_id: int) -> void:
    selected_hero_id = hero_id
    _refresh()

func _format_movement(display: Dictionary) -> String:
    return MovementFormat.fraction_points(int(display.remaining_numerator), int(display.denominator))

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

func _request_disband() -> void:
    var troop: String = army_stacks.selected_troop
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
    disband_text.add_theme_color_override("font_color", RealmUi.TEXT)
    disband_text.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    disband_text.add_theme_font_size_override("font_size", 23)
    question.add_child(disband_text)
    disband_quantity = QuantityPicker.new()
    disband_quantity.compact = true
    disband_quantity.slider.accessibility_name = tr("How many to disband")
    disband_quantity.minus.accessibility_name = tr("One fewer")
    disband_quantity.plus.accessibility_name = tr("One more")
    disband_quantity.value_label.add_theme_font_size_override("font_size", 25)
    disband_quantity.value_label.add_theme_color_override("font_color", RealmUi.GOLD)
    for step: Button in [disband_quantity.minus, disband_quantity.plus]:
        RealmUi.style_button(step, false, 34)
    question.add_child(disband_quantity)
    disband_quantity.value_changed.connect(func(count: float) -> void:
        if not pending_disband.is_empty():
            pending_disband.quantity = int(count)
            _describe_disband()
            presentation_changed.emit())

## The dialog that covers the screen, or null.
func open_question() -> AcceptDialog:
    for dialog: AcceptDialog in [confirmation, forge_confirmation, power_sheet, rank_sheet]:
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

## Every line the screen shows, for assistive technology.
func visible_text() -> PackedStringArray:
    var shown := PackedStringArray()
    for label: Label in find_children("*", "Label", true, false):
        if label.is_visible_in_tree() and not label.text.strip_edges().is_empty():
            shown.append(label.text)
    return shown

## What the open dialog says, for assistive technology.
func question_text() -> PackedStringArray:
    var question := open_question()
    if question == power_sheet:
        return power_sheet.visible_text()
    if question == rank_sheet:
        return rank_sheet.visible_text()
    return PackedStringArray([question.title, disband_text.text if question == confirmation else question.dialog_text])

func _describe_disband() -> void:
    disband_text.text = tr("Disband %d of %d %s? They leave for good.") % [pending_disband.quantity,
        int(disband_quantity.max_value), SettlementSummary.troop_name(pending_disband.troop, "")]

func _open_power() -> void:
    var power: Dictionary = state.army_power(state.player, state._selected_armies.get(state.player, 0))
    if power.is_empty():
        return
    power_sheet.show_power(power, state.selected_army(state.player), state.factions[state.player].civilization)
    power_sheet.fit(UiStyle.room(self))
    _ask(power_sheet)
    _refit_sheet()

## A question that must not be answered by accident: both answers are large, and the harmless one is ready.
func _ask(dialog: AcceptDialog) -> void:
    RavenDialog.ask(dialog, self)

func _confirm_disband() -> void:
    if pending_disband.is_empty():
        return
    var whole: bool = pending_disband.quantity == int(state.selected_army(state.player).troops.get(pending_disband.troop, 0))
    var success: bool = state.disband_troops(pending_disband.player, pending_disband.troop,
        pending_disband.quantity)
    pending_disband.clear()
    if success:
        _clear_stack()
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
    unit_card_title = RealmUi.label("", 21, RealmUi.GOLD, true)
    column.add_child(unit_card_title)
    unit_card_text = RealmUi.label("", 19)
    unit_card_text.name = "UnitStatsText"
    unit_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(unit_card_text)
    disband_button = _add_button(unit_card, "Disband", tr("Disband…"), _request_disband)
    disband_button.custom_minimum_size.x = 124
    disband_button.size_flags_horizontal = Control.SIZE_SHRINK_END
    disband_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    RealmUi.style_button(disband_button)
    unit_card.hide()
    unit_card.visibility_changed.connect(_swap_detail)
    hero_sheet.detail_area.add_child(unit_card)

## One line about the chosen item or stack: whichever was chosen last.
func _swap_detail() -> void:
    hero_sheet.detail.visible = not unit_card.visible

## What the selected stack is worth (#531). Movement is army-wide; the card says which stack sets the pace.
func _show_unit_card(troop: String) -> void:
    var army: Dictionary = state.selected_army(state.player)
    var facts: Dictionary = UnitStats.describe(army, troop)
    if facts.is_empty():
        unit_card.hide()
        return
    unit_card_title.text = tr("%s · %d · %d leadership") % [SettlementSummary.troop_name(troop, ""), facts.quantity, facts.leadership_total]
    unit_card_text.text = "\n".join(PackedStringArray([
        tr("Attack %d · Defense %d · Health %d") % [facts.attack, facts.defense, facts.hp],
        (tr("Flies %s") if facts.flies else tr("Walks %s")) % facts.base_text + " · " + _pace_note(facts, army),
    ]))
    hero_sheet.select_artifact("")
    unit_card.show()
    _swap_detail()

## The numbers stand in the movement rows above; this says what the stack means for them.
func _pace_note(facts: Dictionary, army: Dictionary) -> String:
    if facts.base_units > Movement.allowance(army.troops):
        return tr("waits for slower troops")
    var kinds: int = army.troops.values().filter(func(count: int) -> bool: return count > 0).size()
    return tr("holds the army back") if facts.limiting.size() < kinds else tr("sets the pace")

func _army_stack_selected(troop: String) -> void:
    _show_unit_card(troop)
    presentation_changed.emit()
    await get_tree().process_frame  # the card has its height only after the next layout
    await get_tree().process_frame
    if unit_card.is_visible_in_tree():
        shell.content.ensure_control_visible(unit_card)

func _clear_stack() -> void:
    army_stacks.clear_selection()
    unit_card.hide()
