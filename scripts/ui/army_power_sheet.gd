class_name ArmyPowerSheet
extends AcceptDialog

## What an army's power consists of (#651): every troop and hero, then the abilities and artifacts behind them. All numbers
## come from GameState.army_power; nothing is calculated here except the rounding for the screen.

const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const ArtAssets = preload("res://scripts/ui/art_assets.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const SettlementSummary = preload("res://scripts/ui/settlement_summary.gd")
const RoundPanel = preload("res://scripts/ui/battle_round_panel.gd")
const CityUi = preload("res://scripts/ui/city_ui.gd")
const Artifacts = preload("res://scripts/core/artifacts.gd")
const PICTURE := 52.0
const FIGURE := 104.0

var rows: VBoxContainer
var scroll: ScrollContainer

func _init() -> void:
    name = "ArmyPowerSheet"
    ok_button_text = tr("Close")
    transient = true
    exclusive = true
    scroll = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    add_child(scroll)
    rows = VBoxContainer.new()
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rows.add_theme_constant_override("separation", 6)
    var page := MarginContainer.new()
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for side: String in ["left", "right"]:
        page.add_theme_constant_override("margin_" + side, 18)  # clear of the ornaments
    page.add_theme_constant_override("margin_top", 10)
    scroll.add_child(page)
    page.add_child(rows)

## "120–180", "150", or "" when scouting does not allow a number.
static func known_text(known: Dictionary) -> String:
    if known.is_empty():
        return ""
    return str(known.low) if known.exact else "%d–%d" % [known.low, known.high]

func show_power(power: Dictionary, army: Dictionary, civilization: String) -> void:
    for child: Node in rows.get_children():
        rows.remove_child(child)
        child.queue_free()
    title = tr("Army Power %d") % power.total
    _row(null, "", tr("Attack"), tr("Endurance"), 18)
    for troop: String in ArtAssets.ranked(power.by_troop.keys()):
        var part: Dictionary = power.by_troop[troop]
        _row(ArtAssets.troop_portrait(troop, civilization), "%d %s" % [part.count, CityUi.counted(SettlementSummary.troop_name(troop, ""), part.count)],
            str(roundi(part.attack)), str(roundi(part.durability)))
    var heroes := {}
    for hero: Dictionary in army.heroes:
        heroes[hero.id] = hero
    for part: Dictionary in power.heroes:
        var hero: Dictionary = heroes[part.hero_id]
        _row(HeroPresentation.portrait(hero, civilization), str(hero.name), str(roundi(part.attack)), str(roundi(part.durability)))
    _row(null, tr("Together"), str(roundi(power.attack)), str(roundi(power.durability)), 21, true)
    _heading(tr("Abilities and artifacts"))
    for entry: Array in [[tr("Troop attack"), power.attack_detail], [tr("Troop defense"), power.defense_detail]]:
        var commander: Dictionary = entry[1].get("commander", {})
        if commander.is_empty():
            _line(tr("%s: no bonus") % entry[0])
            continue
        _line("%s %s: %s, %s" % [entry[0], RoundPanel.percent(entry[1].troop_bonus), heroes[commander.hero_id].name,
            ", ".join(RoundPanel.bonus_parts(commander))])
    for hero: Dictionary in army.heroes:
        var attack := int(Artifacts.bonus(hero, "attack"))
        var defense := int(Artifacts.bonus(hero, "defense"))
        if attack != 0 or defense != 0:
            _line(tr("%s fights with +%d attack and +%d defense from artifacts") % [hero.name, attack, defense])
    if army.heroes.size() > 1:
        _line(tr("Every hero fights. For the troops only the best hero's bonus counts."))
    _line(tr("All values are rounded."))
    _line(tr("Walls, terrain and luck are not included. Before a battle, the colored forecast says who is likely to win."))

## As wide as the screen allows and as tall as its text; a longer sheet scrolls. The text has its height only once it is
## laid out at its width, so call this again a frame after the first time.
func fit(screen: Vector2) -> void:
    scroll.custom_minimum_size = Vector2(minf(screen.x - 90.0, 620.0),
        minf(rows.get_combined_minimum_size().y + 14.0, screen.y - (330.0 if screen.y > screen.x else 200.0)))
    reset_size()

func _row(picture: Texture2D, title_text: String, attack: String, endurance: String, font_size := 21, bold := false) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    if picture != null:
        var art := TextureRect.new()
        art.texture = picture
        art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        art.custom_minimum_size = Vector2(PICTURE, PICTURE)
        row.add_child(art)
    var caption := _ink(title_text, font_size, bold)
    caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(caption)
    for text: String in [attack, endurance]:
        var figure := _ink(text, font_size, bold or picture != null)
        figure.custom_minimum_size.x = FIGURE
        figure.autowrap_mode = TextServer.AUTOWRAP_OFF
        figure.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        row.add_child(figure)
    rows.add_child(row)

func _heading(text: String) -> void:
    rows.add_child(HSeparator.new())
    rows.add_child(_ink(text, 21, true))

func _line(text: String) -> void:
    rows.add_child(_ink(text, 19))

func _ink(text: String, font_size: int, bold := false) -> Label:
    var label := Label.new()
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.size_flags_horizontal = Control.SIZE_FILL
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.add_theme_font_override("font", RavenTheme.body_font(bold))
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", RavenTheme.INK)
    label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    return label

## Everything the sheet says, for assistive technology and tests.
func visible_text() -> PackedStringArray:
    var parts := PackedStringArray([title])
    for row: Node in rows.get_children():
        if row is Label:
            parts.append(row.text)
        else:
            var words := PackedStringArray()
            for label: Node in row.get_children():
                if label is Label and not label.text.is_empty():
                    words.append(label.text)
            if not words.is_empty():
                parts.append(" · ".join(words))
    return parts
