# Parchment corners keep their shape (#719)

Captured on 2026-12-25, not on a physical device. The first two are Godot renders on Windows: left before, right after.

- [panels.jpg](panels.jpg): the bare sheet at 376x84, 376x150, 180x60 and 376x400 logical pixels.
- [hero.jpg](hero.jpg): the hero screen at the size of an iPhone 17 Pro (402x874 points). The black and the white bar are drawn in for the Dynamic Island and the home indicator. "Before" was rendered at the content of `9b6e231`.
- [screens.jpg](screens.jpg): after the change, the web build of `1da56d6` in emulated iPhone 13 WebKit at 390x844: battle report, map, crown question, victory and the crown relics dialog. The last one is not on parchment; it is a plain gray window.

`tests/parchment_page_acceptance.gd` checks on every test run that the ornaments are as wide as they are high.
