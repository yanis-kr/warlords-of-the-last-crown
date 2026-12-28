# 0.17.10: the plain gold crown in the interface (#872)

`menu.png` is the Menu window rendered by Godot on Windows for a 390 x 844 screen. It does not show how sharp the crown is on a phone, and it is not from a physical phone.

`assets/ui/hud-crown.png` is cut out of the approved app icon by `tools/build-crown-icon.py`. `tests/menu_look_acceptance.gd` checks that neither picture has gems and that both show the same crown.
