extends RefCounted

## Reduced motion preference (TAD v0.12 section 6). The browser reports `prefers-reduced-motion`; native
## builds and tests use the `override` below. Presentation code asks once and never changes game state.

static var override := -1  # -1 = ask the platform, 0 = force off, 1 = force on

const PREFERENCE_PATH := "user://preferences.cfg"
const PREFERENCE_QUERY := "window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'reduce' : ''"

## Saved player choice (Settings). Maps the stored mode onto `override`.
static func apply_saved(path := PREFERENCE_PATH) -> int:
    var mode := saved_mode(path)
    set_mode(mode)
    return mode

static func saved_mode(path := PREFERENCE_PATH) -> int:
    var config := ConfigFile.new()
    if config.load(path) != OK:
        return 0
    var saved: Variant = config.get_value("display", "reduced_motion", 0)
    return clampi(int(saved), 0, 2) if typeof(saved) == TYPE_INT else 0

static func set_mode(mode: int) -> void:
    override = [-1, 1, 0][clampi(mode, 0, 2)]

static func save_mode(mode: int, path := PREFERENCE_PATH) -> void:
    var config := ConfigFile.new()
    config.load(path)
    config.set_value("display", "reduced_motion", mode)
    config.save(path)
    set_mode(mode)

static func enabled() -> bool:
    if override >= 0:
        return override == 1
    if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
        # Ask for text. A JavaScript boolean does not arrive as a bool, and comparing it with one ends this function
        # without a result in a web release: the preference was ignored, and the caller's next conditions failed too.
        var answer: Variant = JavaScriptBridge.eval(PREFERENCE_QUERY)
        return answer is String and answer == "reduce"
    return false
