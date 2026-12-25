# Main menu on the smallest iPhone (#776)

Not a physical device. All pictures are 320 points wide, with a save.

- Left: before, 320x454 points (Safari's bars showing) with a message. Settings is cut off, and the castle almost touches the words.
- Middle: the same after the change.
- Right: after the change, 320x568 points, without a message.

The first two are Godot renders on Windows; the third is the web build in emulated iPhone WebKit.

`tests/menu_acceptance.gd` checks the four actions, their 44 points and the space beside the castle.
