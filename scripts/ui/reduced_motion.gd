extends RefCounted

## Reduced motion preference (TAD v0.12 section 6). The browser reports `prefers-reduced-motion`; native
## builds and tests use the `override` below. Presentation code asks once and never changes game state.

static var override := -1  # -1 = ask the platform, 0 = force off, 1 = force on

static func enabled() -> bool:
    if override >= 0:
        return override == 1
    if OS.has_feature("web") and ClassDB.class_exists("JavaScriptBridge"):
        var answer: Variant = JavaScriptBridge.eval("window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches")
        return answer == true
    return false
