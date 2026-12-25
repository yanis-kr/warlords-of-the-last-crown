# Small leftovers after v0.15 (#712)

"Before" is the live version f15ae47 or b43a715 (same scripts); "after" is the web build of PR #793 at fdaaa26. Emulated phones in WebKit, no physical device.

- `battle.jpg`: the tutorial's last battle at 390x844 (before, after) and 320x568 (before, after). Orange's spearmen wear orange. The tutorial darkens the screen.
- `orange.jpg`: a campaign as Orange at 390x844: hero screen (before, after) and map (before, after).
- `level-up.jpg`: drawn by the engine at 844x390, alone and in the tutorial, after the change only. The web version does not show this layout: it asks a phone to be turned upright, and its page stays taller than a low window.

Keyboard: in the live version the focus was lost after pressing "Max Spearmen", which disables that button. In the PR's build it moves to the nearest usable button; `tests/web/portrait-hud.spec.cjs` checks this.
- `dial.jpg`: drawn by the engine at 320x568 with the dial open and four place buttons: lists open (before, after) and minimized (before, after). Here "before" is main at fedf5ae.

## A rival against a player who holds every relic and waits

Extra Small, 6 map seeds per row, up to 40 days. The player starts with all three relics and only ends turns.

| Player's capital | Rival | Result in all 6 games |
|---|---|---|
| normal garrison | Easy | does not attack; the campaign goes on |
| normal garrison | Normal | conquers the player on day 14 to 17 |
| normal garrison | Hard | conquers the player on day 10 |
| 60 Spearmen, 30 Archers | Easy, Normal, Hard | does not attack; the campaign goes on |

No turn got stuck. Normal and Hard rivals come for the relics when they can win; otherwise the campaign waits for the player, who can begin to forge at any time. Limits: one scripted player who never moves, one map size.
