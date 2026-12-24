extends RefCounted

## Lets a finger scroll a page wherever the drag starts (#719). Panels and buttons keep every touch for themselves by
## default, so a page made of them stands still under a finger, although the mouse wheel works. A drag that scrolls
## cancels the press of the button it started on.

## Applies the rule to everything that enters a ScrollContainer from now on.
static func watch(tree: SceneTree) -> void:
    if not tree.node_added.is_connected(_added):
        tree.node_added.connect(_added)

static func _added(node: Node) -> void:
    if not node is Control or node.mouse_filter != Control.MOUSE_FILTER_STOP or _needs_own_drag(node):
        return
    var parent := node.get_parent()
    while parent is Control:
        if parent is ScrollContainer:
            node.mouse_filter = Control.MOUSE_FILTER_PASS
            return
        parent = parent.get_parent()

static func _needs_own_drag(node: Control) -> bool:
    return node is Range or node is LineEdit or node is TextEdit
