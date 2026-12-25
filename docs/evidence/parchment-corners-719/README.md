# Parchment corners keep their shape (#719)

Rendered on 2026-12-25 with Godot on Windows, not on a physical device. Left before, right after.

- [panels.jpg](panels.jpg): the bare sheet at 376x84, 376x150, 180x60 and 376x400 logical pixels.
- [hero.jpg](hero.jpg): the hero screen at the size of an iPhone 17 Pro (402x874 points). The black and the white bar are drawn in for the Dynamic Island and the home indicator. "Before" was rendered at the content of `9b6e231`.

`tests/parchment_page_acceptance.gd` checks on every test run that the ornaments are as wide as they are high.
