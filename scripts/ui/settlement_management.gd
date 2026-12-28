extends MarginContainer

## Settlement identity and roster are explicit: inspecting a remote city never
## changes the selected army or permits a remote troop transfer.
signal finished
signal presentation_changed
signal opportunities_changed
## The garrison is to be shown beside the visiting army, with this troop chosen ("" for none) (#661).
signal garrison_requested(troop: String)
## The visiting army wants to trade with another own hero within reach.
signal meet_requested
## The large world map is wanted (TAD v0.15 9.3).
signal world_requested

const ResponsiveShell = preload("res://scripts/ui/responsive_shell.gd")
const SettlementHeroTabs = preload("res://scripts/ui/settlement_hero_tabs.gd")
const Movement = preload("res://scripts/core/movement.gd")
const Economy = preload("res://scripts/core/economy.gd")
const Construction = preload("res://scripts/core/construction.gd")
const BuildTab = preload("res://scripts/ui/city_build_tab.gd")
const BuildingDetails = preload("res://scripts/ui/city_building_sheet.gd")
const RecruitTab = preload("res://scripts/ui/city_recruit_tab.gd")
const StatusBanner = preload("res://scripts/ui/city_status_banner.gd")
const TabStrip = preload("res://scripts/ui/city_tab_strip.gd")
const TavernPanel = preload("res://scripts/ui/tavern_panel.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const UiStyle = preload("res://scripts/ui/ui_style.gd")
const CitySceneView = preload("res://scripts/ui/city_scene.gd")
const WorldMap = preload("res://scripts/ui/city_world_map.gd")
const GarrisonStrip = preload("res://scripts/ui/garrison_strip.gd")
## `tabs` keeps the order the rest of the game uses; the visible strip shows City, Build and Recruit.
const TAB_CITY := 0
const TAB_RECRUIT := 1
const TAB_BUILD := 2
const TAB_TAVERN := 3

var state
var gate := Vector2i(-1, -1)
var shell: ResponsiveShell
var tabs: TabBar
var navigation: HBoxContainer
var roster_carousel: ScrollContainer
var body: VBoxContainer
var summary: Label
var scene: CitySceneView
var tab_strip: TabStrip
var banner: StatusBanner
var build_tab: BuildTab
var building_sheet: BuildingDetails
var recruit_tab: RecruitTab
var recruit_focus := ""
var opportunity_details: Label
var dismiss_opportunities: Button
var hero_tabs: SettlementHeroTabs
var tab_details: Label
var hire_offer := Button.new()
var tavern_view: TavernPanel
var visitor_id := 0
## Whether heroes may meet in this campaign; the short tutorial does without.
var can_meet := true
var back_button: Button
var previous_city: Button
var next_city: Button
var world: WorldMap
var place_button: Button  # name and place: a tap shows the city on the large world map
var head_row: HBoxContainer
var _way_back := ""
var info_bar: VBoxContainer
var info_gold: Label
var info_coin: TextureRect
var info_tier: Label
var info_income: Label
var strip: GarrisonStrip
var dismiss_available := false
var sub_card: PanelContainer
const PRIMARY_ACTIONS := ["Hire"]

## Opaque to every edge of the screen, past the page margin, so no map shows around the city.
func _draw() -> void:
    # On a phone the city covers the screen's edges too; on a larger screen it is a panel over the landscape.
    var beside := get_viewport_rect().size.x > UiStyle.PANEL_SIZE.x
    draw_rect(Rect2(Vector2.ZERO, size) if beside else Rect2(-global_position, get_viewport_rect().size), RealmUi.PAGE)

func _ready() -> void:
    resized.connect(queue_redraw)
    visibility_changed.connect(queue_redraw)
    shell = ResponsiveShell.new()
    add_child(shell)
    shell.use_realm_style()
    navigation = HBoxContainer.new()
    shell.add_header(navigation)
    navigation.add_theme_constant_override("separation", 10)
    back_button = _header_button("back", tr("Back to map"))
    back_button.name = "CityBack"
    back_button.text = tr("Map")
    back_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
    back_button.pressed.connect(_back)
    navigation.add_child(back_button)
    previous_city = _header_button("previous", "")
    previous_city.name = "PreviousCity"
    previous_city.pressed.connect(_change_city.bind(-1))
    navigation.add_child(previous_city)
    place_button = Button.new()
    place_button.name = "CityPlace"
    place_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for style: String in ["normal", "hover", "pressed", "disabled"]:
        place_button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
    place_button.pressed.connect(func() -> void: world_requested.emit())
    navigation.add_child(place_button)
    var names := VBoxContainer.new()
    names.mouse_filter = Control.MOUSE_FILTER_IGNORE
    names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    names.alignment = BoxContainer.ALIGNMENT_CENTER
    names.add_theme_constant_override("separation", -2)
    place_button.add_child(names)
    shell.heading.reparent(names)
    shell.heading.clip_text = true
    shell.heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
    shell.heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    shell.heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    info_tier = CityUi.label("", 13, RealmUi.QUIET)
    info_tier.clip_text = true
    info_tier.mouse_filter = Control.MOUSE_FILTER_IGNORE
    names.add_child(info_tier)
    next_city = _header_button("next", "")
    next_city.name = "NextCity"
    next_city.pressed.connect(_change_city.bind(1))
    navigation.add_child(next_city)
    _build_info_bar()
    banner = StatusBanner.new()
    head_row = HBoxContainer.new()
    shell.add_header(head_row)
    var head_column := VBoxContainer.new()
    head_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    head_column.alignment = BoxContainer.ALIGNMENT_CENTER
    head_row.add_child(head_column)
    head_column.add_child(banner)
    banner.choose_pressed.connect(func() -> void: tabs.current_tab = TAB_BUILD)
    tab_strip = TabStrip.new()
    head_column.add_child(tab_strip)
    tab_strip.tab_chosen.connect(func(tab: int) -> void: tabs.current_tab = tab)
    tabs = TabBar.new()
    for title: String in ["City", "Recruit", "Build", "Tavern"]:
        tabs.add_tab(tr(title))
    tabs.tab_changed.connect(_tab_changed)
    shell.add_header(tabs)
    tabs.hide()  # the model behind the visible strip; the Tavern is reached from its building
    body = VBoxContainer.new()
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    shell.content.add_child(body)
    scene = CitySceneView.new()
    scene.name = "CityScene"
    scene.building_selected.connect(_building_tapped)
    hire_offer.name = "CityHireOffer"
    hire_offer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    hire_offer.pressed.connect(func() -> void: tabs.current_tab = TAB_TAVERN)
    body.add_child(hire_offer)
    body.add_child(scene)
    world = WorldMap.new()
    world.name = "CityWorldMap"
    world.pressed.connect(func() -> void: world_requested.emit())
    scene.add_child(world)
    scene.resized.connect(func() -> void: _place_world.call_deferred())
    summary = Label.new()
    summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summary.add_theme_font_size_override("font_size", 12)
    summary.add_theme_color_override("font_color", RealmUi.QUIET)
    body.add_child(summary)
    opportunity_details = Label.new()
    opportunity_details.name = "SettlementOpportunityDetails"
    opportunity_details.accessibility_name = tr("Settlement actions and updates")
    opportunity_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_child(opportunity_details)
    dismiss_opportunities = Button.new()
    dismiss_opportunities.name = "DismissSettlementOpportunities"
    dismiss_opportunities.text = tr("Not now")
    dismiss_opportunities.accessibility_description = tr("Dismisses this settlement's current actionable opportunities without ending the turn.")
    dismiss_opportunities.custom_minimum_size.y = 44
    dismiss_opportunities.pressed.connect(_dismiss_opportunities)
    body.add_child(dismiss_opportunities)
    shell.track_touch(dismiss_opportunities)
    hero_tabs = SettlementHeroTabs.new()
    hero_tabs.presentation_changed.connect(func() -> void: presentation_changed.emit())
    hero_tabs.transfer_pressed.connect(func() -> void: garrison_requested.emit(""))
    hero_tabs.meet_pressed.connect(meet_requested.emit)
    body.add_child(hero_tabs)
    strip = GarrisonStrip.new()
    strip.stack_pressed.connect(garrison_requested.emit)
    body.add_child(strip)
    body.move_child(strip, hero_tabs.get_index())
    body.move_child(summary, body.get_child_count() - 1)  # details trail the scene, garrison strip and visiting card
    tab_details = Label.new()
    tab_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_child(tab_details)
    build_tab = BuildTab.new()
    build_tab.building_chosen.connect(open_building)
    body.add_child(build_tab)
    recruit_tab = RecruitTab.new()
    body.add_child(recruit_tab)
    shell.add_footer(recruit_tab.footer)
    recruit_tab.purchased.connect(func(_message: String) -> void: _refresh())
    recruit_tab.building_requested.connect(open_building)
    recruit_tab.changed.connect(func() -> void: presentation_changed.emit())
    tavern_view = TavernPanel.new()
    body.add_child(tavern_view)
    tavern_view.presentation_changed.connect(func() -> void: presentation_changed.emit())
    tavern_view.done.hide()
    tavern_view.get_child(0).custom_minimum_size.x = 288  # wide enough for the candidate rows; fits a 320 px phone
    tavern_view.summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tavern_view.recruit_button.pressed.connect(_refresh)
    tavern_view.hide()
    sub_card = PanelContainer.new()
    sub_card.name = "TavernCard"
    sub_card.add_theme_stylebox_override("panel", _card_style())
    body.add_child(sub_card)
    var sub_box := VBoxContainer.new()
    sub_box.add_theme_constant_override("separation", 8)
    sub_card.add_child(sub_box)
    for sub_view: Control in [tab_details, tavern_view]:
        sub_view.reparent(sub_box)
    sub_card.hide()
    shell.actions.hide()  # navigation lives in the header
    building_sheet = BuildingDetails.new()
    add_child(building_sheet)
    building_sheet.closed.connect(close_building)
    building_sheet.building_chosen.connect(open_building)
    building_sheet.build_requested.connect(_start_building)
    building_sheet.visit_requested.connect(_visit)
    CityUi.on_resize(self, func() -> void:
        if visible and state != null:
            _refresh.call_deferred())

func _header_button(kind: String, accessible: String) -> Button:
    var button := Button.new()
    button.icon = UiStyle.glyph(kind)
    button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    button.accessibility_name = accessible
    button.tooltip_text = accessible
    button.custom_minimum_size = Vector2(56, 44)
    UiStyle.keep_touch_height(button, 44.0, true)
    RealmUi.style_button(button, false, 16)
    shell.track_action(button)
    return button

## Treasury and daily income at the right of the header; they stay on every tab (TAD v0.13 7.1).
func _build_info_bar() -> void:
    info_bar = VBoxContainer.new()
    info_bar.name = "CityInfoBar"
    info_bar.alignment = BoxContainer.ALIGNMENT_CENTER
    info_bar.add_theme_constant_override("separation", -2)
    navigation.add_child(info_bar)
    var treasury := HBoxContainer.new()
    treasury.alignment = BoxContainer.ALIGNMENT_END
    info_bar.add_child(treasury)
    info_coin = CityUi.picture(CityUi.COIN, 0, 0)
    treasury.add_child(info_coin)
    info_gold = CityUi.label("", 18, RealmUi.GOLD, true)
    info_gold.name = "CityTreasury"
    treasury.add_child(info_gold)
    info_income = CityUi.label("", 13)
    info_income.name = "CityIncome"
    info_income.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    info_bar.add_child(info_income)

func _update_info_bar(city: Dictionary) -> void:
    var points := CityUi.unit(self)
    # Where height is scarce the construction status shares the header's row.
    var home: Container = navigation if CityUi.shallow(self) else tab_strip.get_parent()
    if banner.get_parent() != home:
        banner.reparent(home, false)
        home.move_child(banner, next_city.get_index() + 1 if home == navigation else tab_strip.get_index())
    banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    banner.size_flags_stretch_ratio = 1.6
    RealmUi.style_title(shell.heading, int(23 * points))
    RealmUi.style_button(back_button, false, int(15 * points))
    # A phone held upright has no room for the word beside the arrows; the accessible name says it.
    var narrow := minf(UiStyle.room(self).x, UiStyle.PANEL_SIZE.x) / points < 480.0 or CityUi.shallow(self)  # its own size is not settled yet when it opens
    back_button.text = "" if narrow else _way_back
    back_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if narrow else HORIZONTAL_ALIGNMENT_LEFT
    back_button.custom_minimum_size = Vector2(44 if narrow else 76, 44) * points
    navigation.add_theme_constant_override("separation", int((5 if narrow else 8) * points))
    info_tier.add_theme_font_size_override("font_size", int(13 * points))
    info_gold.add_theme_font_size_override("font_size", int(18 * points))
    info_income.add_theme_font_size_override("font_size", int(13 * points))
    info_coin.custom_minimum_size = Vector2(20, 20) * points
    info_gold.text = str(state.factions[state.player].gold)
    var tier := "Castle"
    if state.hamlets.has(city.tile):
        tier = Construction.classification(city.get("buildings", []))
    info_tier.text = tr(tier)
    var cities: Array = state.settlement_roster(state.player, state.player)
    if cities.size() > 1:
        info_tier.text += " · %d/%d" % [cities.find(gate) + 1, cities.size()]
    info_income.text = tr("+%d per day") % Economy.settlement_income(city)
    info_income.accessibility_name = info_income.text
    if Economy.is_occupied(city):
        info_income.text = (tr("Income: Day %d") if narrow else tr("No income until Day %d")) % Economy.resume_day(city, state.day)
        info_income.accessibility_name = tr("No income until Day %d") % Economy.resume_day(city, state.day)

func _card_style() -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = RealmUi.PLATE_DOWN
    box.border_color = RealmUi.EDGE
    box.set_border_width_all(2)
    box.set_corner_radius_all(14)
    box.set_content_margin_all(12)
    return box

## The header button says where it leads.
func name_way_back(to_report: bool, to_hero := false) -> void:
    _way_back = tr("Hero") if to_hero else tr("Kingdom") if to_report else tr("Map")
    if state != null and visible:
        _refresh()
    back_button.accessibility_name = tr("Back to hero") if to_hero else tr("Back to Kingdom") if to_report else tr("Back to map")
    back_button.tooltip_text = back_button.accessibility_name

func _back() -> void:
    close_building()
    finished.emit()

func open(game_state, tile: Vector2i, tab := TAB_CITY) -> void:
    state = game_state
    gate = tile
    recruit_focus = ""
    building_sheet.hide()
    tabs.set_block_signals(true)
    tabs.current_tab = tab
    tabs.set_block_signals(false)
    recruit_tab.open(state, gate)
    _refresh()
    show()
    shell.content.scroll_vertical = 0
    presentation_changed.emit()

func attach_roster_carousel(carousel: ScrollContainer) -> void:
    if not is_instance_valid(carousel) or shell == null:
        return
    roster_carousel = carousel
    if carousel.get_parent() != body:
        var previous_parent := carousel.get_parent()
        if previous_parent != null:
            previous_parent.remove_child(carousel)
        body.add_child(carousel)
    carousel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
    carousel.offset_left = 0.0
    carousel.offset_top = 0.0
    carousel.offset_right = 0.0
    carousel.offset_bottom = 0.0
    carousel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    carousel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    carousel.custom_minimum_size = Vector2(0, 84)
    # Keep the city tabs in their established upper strip for touch controls;
    # place roster navigation at the top of the scrollable management content.
    body.move_child(carousel, summary.get_index())  # after the castle, garrison strip and visiting card (#472)

func detach_roster_carousel() -> void:
    if not is_instance_valid(roster_carousel):
        return
    if roster_carousel.get_parent() == body:
        body.remove_child(roster_carousel)
    roster_carousel = null

## The arrows lead through the player's own cities in the order of the Cities carousel (TAD v0.15 9.2).
func _show_arrows() -> void:
    var points := CityUi.unit(self)
    for entry: Array in [[previous_city, -1, tr("Previous city: %s")], [next_city, 1, tr("Next city: %s")]]:
        var button: Button = entry[0]
        var there: Variant = state.navigate_settlement(state.player, gate, entry[1])
        button.visible = there is Vector2i and there != gate
        if not button.visible:
            continue
        button.accessibility_name = entry[2] % state.settlement_name(state.settlement_at(there))
        button.tooltip_text = button.accessibility_name
        RealmUi.style_button(button, false, int(15 * points))
        button.custom_minimum_size = Vector2(44, 44) * points

func _refresh() -> void:
    _show_arrows()
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        shell.heading.text = tr("Settlement unavailable")
        shell.heading.tooltip_text = ""
        summary.text = tr("This settlement is no longer available.")
        world.hide()
        place_button.disabled = true
        strip.hide()
        hero_tabs.hide()
        scene.hide()
        hire_offer.hide()
        banner.hide()
        tab_strip.hide()
        info_bar.hide()
        info_tier.hide()
        building_sheet.hide()
        sub_card.hide()
        build_tab.hide()
        recruit_tab.hide()
        recruit_tab.footer.hide()
        tab_details.hide()
        summary.show()
        tavern_view.hide()
        opportunity_details.hide()
        dismiss_opportunities.hide()
        return
    for control: Control in [banner, tab_strip, info_bar, info_tier]:
        control.show()
    place_button.disabled = false
    shell.heading.text = state.settlement_name(city)
    shell.heading.tooltip_text = shell.heading.text
    place_button.tooltip_text = shell.heading.text
    place_button.accessibility_name = tr("%s, show it on the world map") % shell.heading.text
    visitor_id = state.visiting_army_id(gate)
    var visitor: Dictionary = state.factions[state.player].armies.get(visitor_id, {})
    var visitor_troops: Dictionary = visitor.get("troops", {})
    var garrison: Dictionary = city.get("garrison", {})
    scene.show_city(state, city)
    _update_info_bar(city)
    _update_summary()
    strip.show_garrison(garrison, state.garrison_origins(city), not visitor.is_empty())
    hero_tabs.meet_button.visible = can_meet and not visitor.is_empty() and not ExchangePanel.partner_ids(state, visitor_id).is_empty()
    var troop_names := PackedStringArray()
    var visitor_origins: Dictionary = state.army_origins(visitor) if not visitor.is_empty() else {}
    for troop: String in visitor_troops.keys():
        var cohort: Dictionary = visitor_origins.get(troop, {})
        var origin: String = cohort.keys().front() if cohort.size() == 1 else ""
        troop_names.append("%d %s" % [visitor_troops[troop], (SettlementSummary.cohort_name(troop, origin) if not origin.is_empty() else SettlementSummary.troop_name(troop, "")).to_upper()])
    # A hero's portrait follows the hero's own kingdom, never the culture of the settlement visited (#529).
    hero_tabs.show_heroes(visitor.get("heroes", []), state.factions[state.player].civilization, " · ".join(troop_names))
    _apply_tab()
    _place_world()
    _place_world.call_deferred()  # the picture has its size only after the layout
    opportunities_changed.emit()
    presentation_changed.emit()

## A large page keeps the small map beside the construction status and the tabs. A phone has room for it only in the
## picture of the city, in an upper corner clear of every building; without such a corner a tap on the name opens the large one.
func _place_world() -> void:
    if state == null or not state.settlement_roster(state.player, state.player).has(gate):
        return
    var points := CityUi.unit(self)
    var beside := minf(UiStyle.room(self).x, UiStyle.PANEL_SIZE.x) / points >= 480.0 and not CityUi.shallow(self)
    var home: Node = head_row if beside else scene
    if world.get_parent() != home:
        world.reparent(home, false)
        if beside:
            head_row.move_child(world, 0)
    head_row.add_theme_constant_override("separation", int(8 * points))
    tab_strip.get_parent().add_theme_constant_override("separation", int(6 * points))
    if beside:
        world.custom_minimum_size = Vector2.ONE * 110.0 * points
        world.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        world.show()
    else:
        world.custom_minimum_size = Vector2.ZERO
        var corner := scene.free_corner(44.0, 72.0)
        world.visible = corner.has_area()
        world.position = corner.position
        world.size = corner.size
    world.show_world(state, gate)

func _update_summary() -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        _refresh()
        return
    var current_visitor: int = state.visiting_army_id(gate)
    var visitor: Dictionary = state.factions[state.player].armies.get(current_visitor, {})
    var lines := PackedStringArray([tr("%s\nGarrison · Room %d / %d  |  Visiting army · %s") % [
        state.settlement_name(city), Movement.leadership_used(city.get("garrison", {})), city.garrison_capacity,
        tr("none") if visitor.is_empty() else str(Movement.leadership_used(visitor.get("troops", {}))) + " / " + str(state.leadership(visitor)),
    ]])
    lines.append_array(SettlementSummary.development(city, state.day))
    lines.append_array(SettlementSummary.stock(city))
    var defense: Dictionary = state.settlement_defense_strength(state.player, gate, state.player)
    if defense.get("available", false):
        lines.append(tr("Defense strength · %d") % defense.value)
    var opportunity: Dictionary = state.actions.city_opportunity_state(state, state.player, city)
    if opportunity.get("available", false):
        lines.append(tr("City opportunities · %d available") % opportunity.get("actionable", []).size())
    _update_opportunity_details(city, opportunity)
    summary.text = "\n".join(lines)

func _update_opportunity_details(city: Dictionary, opportunity: Dictionary) -> void:
    dismiss_opportunities.visible = opportunity.get("available", false)
    var actionable: Array = opportunity.get("actionable", [])
    dismiss_opportunities.disabled = actionable.is_empty()
    dismiss_available = opportunity.get("available", false)
    var lines := PackedStringArray()
    if not actionable.is_empty():
        lines.append(tr("Available actions · %d") % actionable.size())
        var kinds := {}
        for key: String in actionable:
            if key.begins_with("build:"):
                kinds["Construction"] = true
            elif key == "tavern":
                kinds["Tavern"] = true
            elif key.begins_with("garrison:"):
                kinds["Garrison recruitment"] = true
            elif key.begins_with("visitor:"):
                kinds["Visiting army recruitment"] = true
        var kind_names: Array = kinds.keys()
        kind_names.sort()
        for kind: String in kind_names:
            lines.append("• " + tr(kind))
    if opportunity.get("empty_garrison", false):
        lines.append(tr("Advisory · Settlement garrison is empty"))
    var updates: Dictionary = opportunity.get("updates", {})
    if updates.has("building"):
        lines.append(tr("Turn update · Completed %s") % str(updates.building))
    if updates.has("recruit"):
        lines.append(tr("Turn update · %s recruited") % str(updates.recruit))
    var restocked: Variant = updates.get("restocked", [])
    if not restocked.is_empty():
        var troop_names := PackedStringArray()
        for troop: String in restocked:
            troop_names.append(SettlementSummary.troop_name(troop, city.civilization))
        lines.append(tr("Turn update · Restocked %s") % ", ".join(troop_names))
    opportunity_details.text = "  ·  ".join(lines)
    opportunity_details.add_theme_font_size_override("font_size", 14)
    opportunity_details.visible = not lines.is_empty()

func _dismiss_opportunities() -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        _refresh()
        return
    var opportunity: Dictionary = state.actions.city_opportunity_state(state, state.player, city)
    if opportunity.get("actionable", []).is_empty():
        _refresh()
        return
    state.actions.dismiss_city(state, state.player, city)
    _refresh()

func _show_hire_offer(on_city: bool) -> void:
    hire_offer.hide()
    if not on_city:
        return
    var status: Dictionary = state.tavern_status(state.player, gate)
    if status.get("candidates", []).is_empty():
        return
    var reason: String = state.hero_recruitment_restriction(state.player, gate)
    var missing: int = status.price - state.factions[state.player].gold
    var availability := tr("Can hire") if reason.is_empty() else tr(reason)
    if reason == "Insufficient gold.":
        availability = tr("Need %dg more") % missing
    var scale_unit := CityUi.unit(self)
    hire_offer.custom_minimum_size.y = 44 * scale_unit
    # Gold only while a hero can really be hired.
    if reason.is_empty():
        RealmUi.style_button(hire_offer, true, int(16 * scale_unit))
    else:
        RealmUi.style_button(hire_offer, false, int(15 * scale_unit))
    var candidate: Dictionary = status.candidates.front()
    var chosen := tavern_view.selected_candidate_id(gate)
    for available: Dictionary in status.candidates:
        if available.id == chosen:
            candidate = available
            break
    hire_offer.text = tr("Tavern · %s · %dg · %s") % [candidate.name, status.price, availability]
    hire_offer.show()

func _apply_tab() -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty() or city.get("owner", 0) != state.player:
        _refresh()
        return
    var tab := tabs.current_tab
    if tab == TAB_CITY:
        _update_summary()
    summary.hide()
    opportunity_details.hide()
    if is_instance_valid(roster_carousel):
        roster_carousel.visible = false  # hero and city switching live on the map ribbons, not on the city screen
    _show_hire_offer(tab == TAB_CITY)
    scene.visible = tab == TAB_CITY
    strip.visible = tab == TAB_CITY
    hero_tabs.visible = tab == TAB_CITY and visitor_id != 0
    build_tab.visible = tab == TAB_BUILD
    recruit_tab.visible = tab == TAB_RECRUIT
    recruit_tab.footer.visible = tab == TAB_RECRUIT
    sub_card.visible = tab == TAB_TAVERN
    tab_details.hide()
    tavern_view.hide()
    banner.show_status(state, city, tab != TAB_BUILD)
    tab_strip.show_tabs(tab, CityUi.startable(state, city), CityUi.reserve_total(city))
    _place_dismiss(tab)
    match tab:
        TAB_RECRUIT:
            recruit_tab.refresh()
        TAB_BUILD:
            build_tab.show_city(state, city)
        TAB_TAVERN:
            if city.get("buildings", []).has("Tavern"):
                tavern_view.open(state, gate)
            else:
                tab_details.text = tr("No tavern is available here.")
                tab_details.show()
    if building_sheet.visible:
        building_sheet.city = city
        building_sheet.refresh()
    _style_actions()
    if tab == TAB_TAVERN:
        var points := CityUi.unit(self)
        tavern_view.fit_width(minf(size.x - 84.0, 420.0 * points))
        CityUi.readable(sub_card, points, 15.0)
        _style_candidates(points)
        tavern_view.heading.add_theme_font_size_override("font_size", int(18 * points))

## Gold for the main actions, blue for the rest. Tiles draw themselves.
func _style_actions() -> void:
    for button: Button in sub_card.find_children("*", "Button", true, false):
        if button is StackTile or button is CheckButton or button.flat:
            continue
        RealmUi.style_button(button, PRIMARY_ACTIONS.any(func(prefix: String) -> bool: return button.text.begins_with(prefix)), 18)
        button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, UiStyle.touch_px(self))

## The chosen hero stands out by a gold row, as the chosen tab and destination do.
func _style_candidates(points: float) -> void:
    for row: Node in tavern_view.option.get_children():
        var button := row as Button
        button.add_theme_constant_override("icon_max_width", int(48 * points))
        button.custom_minimum_size.y = 56 * points
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        for style: String in ["pressed", "hover_pressed"]:
            button.add_theme_stylebox_override(style, CityUi.box(RealmUi.GOLD_FILL, RealmUi.GOLD, 3, int(8 * points), 4 * points))
        for color_name: String in ["font_pressed_color", "font_hover_pressed_color"]:
            button.add_theme_color_override(color_name, RealmUi.ON_GOLD)

## Puts off this city's suggestions: "Not now" takes the place of Choose once the buildings are in view. While something is
## being built only troops can still be suggested, so the offer moves to Recruit and says what it hides.
func _place_dismiss(tab: int) -> void:
    if dismiss_opportunities.get_parent() != banner.extra:
        dismiss_opportunities.reparent(banner.extra, false)
    var points := CityUi.unit(self)
    RealmUi.style_button(dismiss_opportunities, false, int(14 * points))
    dismiss_opportunities.custom_minimum_size = Vector2(74, 44) * points
    var building: bool = state.settlement_at(gate).has("pending_construction")
    dismiss_opportunities.text = tr("Hide troop\nalert") if building else tr("Hide city\nalerts")
    dismiss_opportunities.accessibility_name = dismiss_opportunities.text.replace("\n", " ")
    dismiss_opportunities.visible = dismiss_available and not dismiss_opportunities.disabled and tab == (TAB_RECRUIT if building else TAB_BUILD)

func _building_tapped(building: String) -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty():
        return
    if scene.status_of(building) == "built" and (building == "Tavern" or not CityUi.troop_of(building).is_empty()):
        _visit(building)
    else:
        open_building(building)

## Shows a building's details over the Build tab. Looking never spends anything.
func open_building(building: String) -> void:
    var city: Dictionary = state.settlement_at(gate)
    if city.is_empty():
        return
    tabs.current_tab = TAB_BUILD
    building_sheet.open(state, city, building)
    presentation_changed.emit()

func close_building() -> void:
    building_sheet.hide()
    presentation_changed.emit()

func _start_building(building: String) -> void:
    if state.start_construction(state.player, gate, building):
        close_building()
    _refresh()

func _visit(building: String) -> void:
    building_sheet.hide()
    if building == "Tavern":
        tabs.current_tab = TAB_TAVERN
        return
    recruit_focus = CityUi.troop_of(building)
    tabs.current_tab = TAB_RECRUIT

func _tab_changed(_index: int) -> void:
    building_sheet.hide()
    if state != null:
        if tabs.current_tab == TAB_RECRUIT:
            recruit_tab.open(state, gate, recruit_focus)
        recruit_focus = ""
        _apply_tab()
        shell.content.scroll_vertical = 0
    presentation_changed.emit()

## Shows the next own city on the same tab. Nothing chosen for the city before it stays.
func _change_city(direction: int) -> void:
    var next: Variant = state.navigate_settlement(state.player, gate, direction)
    if next is Vector2i:
        show_other(next)

func show_other(next: Vector2i) -> void:
    if next == gate or not state.settlement_roster(state.player, state.player).has(next):
        return
    var tab := tabs.current_tab
    if tab == TAB_TAVERN and not state.settlement_at(next).get("buildings", []).has("Tavern"):
        tab = TAB_CITY
    state.acknowledge_settlement_notices(next)
    open(state, next, tab)
