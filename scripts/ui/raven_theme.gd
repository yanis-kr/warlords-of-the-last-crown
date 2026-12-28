class_name RavenTheme
extends RefCounted

## The two typefaces of the game: Gelasio for words and Pirata One for display titles. Colors, plates and the default theme
## are in `RealmUi`.

const FONT_REGULAR := "res://assets/fonts/gelasio-regular.ttf"
const FONT_BOLD := "res://assets/fonts/gelasio-bold.ttf"
const FONT_DISPLAY := "res://assets/fonts/pirata-one.ttf"

static var _cache: Dictionary = {}

static func body_font(bold: bool) -> Font:
    var key := "font_bold" if bold else "font_regular"
    if _cache.has(key):
        return _cache[key]
    var variation := FontVariation.new()
    var base: Font = load(FONT_BOLD if bold else FONT_REGULAR)
    variation.base_font = base
    variation.opentype_features = {"lnum": 1, "pnum": 1}  # lining, proportional figures
    _cache[key] = variation
    return variation

static func display_font() -> Font:
    if not _cache.has("font_display"):
        _cache["font_display"] = load(FONT_DISPLAY)
    return _cache["font_display"]
