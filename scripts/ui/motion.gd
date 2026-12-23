extends RefCounted

## Three short, optional movements (#564): a page fades in, a verdict settles, a changed number glows.
## Each control has its final place and answers taps from the first frame, nothing waits for a movement, and none
## repeats. Reduced motion skips them all.

const ReducedMotion = preload("res://scripts/ui/reduced_motion.gd")

const PAGE_SECONDS := 0.18
const VERDICT_SECONDS := 0.28
const GLOW_SECONDS := 0.6
const GLOW := Color(1.7, 1.45, 0.8)

## Fades a page in where it stands; it never shifts, so a tap lands where the page is drawn.
static func arrive(page: Control) -> void:
    var tween := _begin(page)
    if tween != null:
        page.modulate.a = 0.0
        tween.tween_property(page, "modulate:a", 1.0, PAGE_SECONDS)

## For a caption nobody taps: it lands slightly larger and settles to its size.
static func settle(caption: Control) -> void:
    var tween := _begin(caption)
    if tween != null:
        caption.pivot_offset = caption.size / 2.0
        caption.scale = Vector2.ONE * 1.18
        tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        # Set anew in every step: a container that sorts its children puts their scale back to one.
        tween.tween_property(caption, "scale", Vector2.ONE, VERDICT_SECONDS).from(Vector2.ONE * 1.18)

static func glow(number: Control) -> void:
    var tween := _begin(number)
    if tween != null:
        number.modulate = GLOW
        tween.tween_property(number, "modulate", Color.WHITE, GLOW_SECONDS)

## Ends an earlier movement of the control in its final state; null when nothing should move.
static func _begin(control: Control) -> Tween:
    var earlier: Variant = control.get_meta("motion") if control.has_meta("motion") else null
    if earlier is Tween and earlier.is_valid():
        earlier.kill()
    control.modulate = Color.WHITE
    control.scale = Vector2.ONE
    if not control.is_inside_tree() or ReducedMotion.enabled():
        return null
    var tween := control.create_tween()
    control.set_meta("motion", tween)
    return tween
