# Small leftovers after v0.15 (#712)

"Before" is the live version f15ae47 or b43a715 (same scripts); "after" is the web build of PR #793 at fdaaa26. Emulated phones in WebKit, no physical device.

- `battle.jpg`: the tutorial's last battle at 390x844 (before, after) and 320x568 (before, after). Orange's spearmen wear orange. The tutorial darkens the screen.
- `orange.jpg`: a campaign as Orange at 390x844: hero screen (before, after) and map (before, after).
- `level-up.jpg`: drawn by the engine at 844x390, alone and in the tutorial, after the change only. The web version does not show this layout: it asks a phone to be turned upright, and its page stays taller than a low window.

Keyboard: in the live version the focus was lost after pressing "Max Spearmen", which disables that button. In the PR's build it moves to the nearest usable button; `tests/web/portrait-hud.spec.cjs` checks this.
