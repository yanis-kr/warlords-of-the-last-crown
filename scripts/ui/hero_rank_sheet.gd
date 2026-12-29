class_name HeroRankSheet
extends AcceptDialog

## A hero's four ranks (#733): what the earned ones give together, then every rank with its level and bonus, the coming
## ones greyed out. All of it is read from Heroes.MILESTONES.

const RavenTheme = preload("res://scripts/ui/raven_theme.gd")
const HeroPresentation = preload("res://scripts/ui/hero_presentation.gd")
const Heroes = preload("res://scripts/core/heroes.gd")
const FADED := Color("93a0b1")
const SUMS := {
    "leadership_percent": ["+%d%% leadership", 1.0], "attack_bonus": ["+%d%% troop attack", 100.0],
    "siege_attack": ["+%d%% troop attack against settlements", 100.0], "defense_bonus": ["+%d%% troop defense", 100.0],
    "siege_defense": ["+%d%% troop defense in settlements", 100.0], "scouting": ["+%d scouting", 1.0],
    "movement_bonus": ["+%d movement", 1.0], "casualty_recovery": ["%d%% of the troops lost in a victory return", 1.0],
}
## Powers without a number.
const POWERS := {
    "forest_travel": "No forest movement penalty", "rough_travel": "No hills, snow or swamp movement penalties",
    "wind_travel": "The whole army crosses mountains and water",
    "first_strike": "First strike: enemies deal no damage in the first round",
}

## A shield with one chevron for each earned rank; empty before the first.
class Insignia extends Control:
    var rank := 0
    var faded := false

    func _init(chevrons: int, side: float, grey := false) -> void:
        rank = chevrons
        faded = grey
        custom_minimum_size = Vector2.ONE * side
        size_flags_vertical = Control.SIZE_SHRINK_CENTER
        mouse_filter = Control.MOUSE_FILTER_IGNORE

    func show_rank(chevrons: int) -> void:
        rank = chevrons
        queue_redraw()

    func _draw() -> void:
        var side := minf(size.x, size.y)
        var at := func(x: float, y: float) -> Vector2: return Vector2(x, y) * side + (size - Vector2.ONE * side) * 0.5
        var shield := PackedVector2Array([at.call(0.1, 0.06), at.call(0.9, 0.06), at.call(0.9, 0.55), at.call(0.75, 0.8),
            at.call(0.5, 0.96), at.call(0.25, 0.8), at.call(0.1, 0.55)])
        draw_colored_polygon(shield, RealmUi.PLATE_DOWN if faded else RealmUi.PLATE)
        shield.append(shield[0])
        draw_polyline(shield, RealmUi.EDGE if faded else RealmUi.GOLD_FILL, maxf(1.5, side * 0.07), true)
        for index in rank:
            var y := 0.68 - index * 0.14
            draw_polyline(PackedVector2Array([at.call(0.26, y), at.call(0.5, y - 0.13), at.call(0.74, y)]),
                FADED if faded else RealmUi.GOLD, maxf(1.5, side * 0.075), true)

var rows: VBoxContainer
var scroll: ScrollContainer

func _init() -> void:
    name = "HeroRankSheet"
    ok_button_text = tr("Close")
    transient = true
    exclusive = true
    scroll = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    add_child(scroll)
    var page := MarginContainer.new()
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    for side: String in ["left", "right"]:
        page.add_theme_constant_override("margin_" + side, 6)
    page.add_theme_constant_override("margin_top", 10)
    scroll.add_child(page)
    rows = VBoxContainer.new()
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rows.add_theme_constant_override("separation", 12)
    page.add_child(rows)

## What the earned ranks give together, equal kinds added up.
static func together(hero: Dictionary) -> PackedStringArray:
    var lines := PackedStringArray()
    var earned := Heroes.unlocked_milestones(hero)
    for attribute: String in SUMS:
        var total := 0.0
        for rank: Dictionary in earned:
            total += rank.get(attribute, 0) * SUMS[attribute][1]
        if total > 0.0:
            lines.append(TranslationServer.translate(SUMS[attribute][0]) % roundi(total))
    for power: String in POWERS:
        if earned.any(func(rank: Dictionary) -> bool: return rank.has(power)):
            lines.append(TranslationServer.translate(POWERS[power]))
    return lines

func show_ranks(hero: Dictionary) -> void:
    for child: Node in rows.get_children():
        rows.remove_child(child)
        child.queue_free()
    title = "%s · %s" % [hero.name, tr(HeroPresentation.title(hero))]
    var bonuses := together(hero)
    var ranks: Dictionary = Heroes.MILESTONES.get(hero.class, {})
    rows.add_child(RealmUi.section(tr("Bonuses now")))
    rows.add_child(_words("\n".join(bonuses) if not bonuses.is_empty() else tr("None yet. The first rank comes at level %d.") % ranks.keys().min(), 21))
    rows.add_child(RealmUi.rule())
    var number := 0
    for level: int in ranks:
        number += 1
        var earned: bool = int(hero.level) >= level
        var row := HBoxContainer.new()
        row.name = "Rank%d" % level
        row.set_meta("earned", earned)
        row.add_theme_constant_override("separation", 12)
        row.add_child(Insignia.new(number, 60.0, not earned))
        var words := VBoxContainer.new()
        words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        words.add_theme_constant_override("separation", 0)
        row.add_child(words)
        var color := RealmUi.TEXT if earned else FADED
        words.add_child(_words(tr(ranks[level].title), 23, true, color))
        words.add_child(_words(tr(ranks[level].description), 21, false, color))
        words.add_child(_words(tr("Earned at level %d") % level if earned else tr("Comes at level %d") % level, 19, false, color))
        rows.add_child(row)

## As wide as the screen allows and as tall as its text; a longer sheet scrolls. Call again once the text is laid out.
func fit(screen: Vector2) -> void:
    scroll.custom_minimum_size = Vector2(minf(screen.x - 90.0, 620.0),
        minf(rows.get_combined_minimum_size().y + 14.0, screen.y - (330.0 if screen.y > screen.x else 230.0)))
    reset_size()

func _words(text: String, font_size: int, bold := false, color := RealmUi.TEXT) -> Label:
    var label := Label.new()
    label.text = text
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_override("font", RavenTheme.body_font(bold))
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
    return label

## Everything the sheet says, for assistive technology and tests.
func visible_text() -> PackedStringArray:
    var parts := PackedStringArray([title])
    for row: Node in rows.get_children():
        if row is Label:
            parts.append(row.text)
        elif row is HBoxContainer:
            var words := PackedStringArray()
            for label: Label in row.find_children("*", "Label", true, false):
                words.append(label.text)
            parts.append(" · ".join(words))
    return parts
