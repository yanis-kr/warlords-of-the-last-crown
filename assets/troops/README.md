# Troop recruitment portraits

[troop-portraits.png](troop-portraits.png) is an original 4 × 3 sprite atlas generated for Warlords of the Last Crown on December 11, 2026 with the built-in OpenAI ImageGen tool. The generation used no reference images or third-party art. The project stores the unmodified source with no separate asset license. Godot imports a compressed 512-pixel copy for the game.

The neutral guard occupies the last cell. Keep the atlas intact for the original source and map figure crops. The remaining unused cells are historical artwork.

## Map figures

`tools/raven_crown/build_neutral_sprites.py` cuts six figures from this atlas, sets each on a drawn stone base and writes them to `assets/raven_crown/neutrals/` (#613). No other source is used.
