# Presentation

This document defines the game's presentation and identifies future work. [LORE.md](LORE.md) is authoritative for mythology; the [TAD](TAD.md) governs gameplay rules. Store player-facing strings so that future localization is possible. Start with static artwork and simple transitions; defer cinematic animation, music, voice narration and advanced effects.

## Main menu

The start screens (title, New Campaign, Settings, How to Play) are specified in [TAD 4.1 and 37](TAD.md#37-start-screens-story-and-tutorial). Do not show the full legend automatically on every launch.

## The Legend

Show the [official legend](LORE.md#the-legend) over the main artwork or another appropriate background, with a simple way back to the main menu.

## New campaign introduction

### Illustrated introduction

[#898](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/898) tells the legend in six paintings (0.26.0). They are shown after campaign configuration and before the first playable turn of every new campaign (1.0.0, [#923](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/923)). Loaded saves and the tutorials go straight to the game, and **Watch the Story** in The Legend replays it. The pictures turn by themselves: each stays 5 seconds, or longer where its caption takes more at 200 words a minute, and the last one waits for **Begin Campaign** ([#927](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/927)). The time stops while the app or the browser tab is hidden, and where the platform reports an active screen reader the pictures wait for Next. Every picture has **Next** and **Skip Introduction**; on the last, **Begin Campaign** takes the place of Next (**Close** in a replay). A tap on the painting also turns the page, but never begins the campaign. Skip opens a small window with a ticked box, **Show the story when a campaign starts**, and **OK**, which saves the choice on this device and goes to the first turn; the story stands still meanwhile, and Escape or a tap beside the window leads back to it. **Settings** has the same choice as Story, On or Off. Off means that new campaigns start at the first turn. In The Legend the story always plays, and Skip asks nothing. There is no voice narration.

| # | Scene | Caption |
| --- | --- | --- |
| 1 | The First Kingdom | Long ago, the First King united the rival kingdoms beneath a single Crown. |
| 2 | The fall | When he died, every lord reached for the Crown, and the First Kingdom fell. |
| 3 | The breaking of the Crown | At the Ancient Forge, its guardians broke the Crown, sealed its power in relics and scattered them across the land. |
| 4 | The first relic | Centuries later, a wanderer uncovers a relic, and its light wakes again. |
| 5 | The war for the relics | Rival warlords march. The way to the other relics leads through their armies. |
| 6 | The Crown reforged | It is said that one ruler will reforge the Crown and unite the land. Conquer your rivals or reclaim the Crown. The fate of the kingdom is yours to decide. |

Each painting is one 2:3 portrait that fades into the page color: above the caption on an upright phone, beside it on a wide screen. A 0.6 s crossfade and a very slow zoom are enough, and Reduce Motion turns both off. Captions are live text, never painted. The image prompts are in [design/story-intro/prompts.md](design/story-intro/prompts.md).

## Military victory

**Victory of Steel**

> Every rival kingdom has fallen. Through courage, strategy and military strength, you have united the land.
>
> You have earned the throne.

## Artifact victory

At the Ancient Forge, selecting a Crown Relic on a hero carrying the full required set offers **Forge the Lost Crown**. Ask for confirmation before showing the ending. On Extra Small the question comes as soon as the player's heroes hold all relics, and Not Now leaves Forge Crown on the map. A yes begins the forging, which takes a day: the map says so, Crown Relics repeats it, and the other kingdoms' day reports open with the warning and the way to each hero who holds a relic (#789).

**Victory of the Crown**

> Across the land, ancient monuments awaken. Forgotten guardians rise, and the power of the First Kingdom returns.
>
> The Last Crown has awakened beneath your banner.
>
> The Age of Warlords is over.

## Winning scenes

A won campaign opens with a scene of five to six seconds (#962), then the final screen fades in. It plays when a campaign is won or a won save is opened, not again when the final screen is built anew. Defeat and draw have none.

| Victory | Scene |
| --- | --- |
| Steel | Two swords clash in a burst of sparks. The warlord of painting 5 appears, banners in the winner's color unroll, and a gleam runs up the raised sword. |
| Crown, also with the last rival conquered | The campaign's Crown Relics circle into the fire. In a flash painting 6 appears: the forged Crown with turning rays of light and rising motes. |

Continue, a tap anywhere or any key ends it, except in the first 0.4 seconds, when a tap was meant for the screen before. Reduce Motion, or Animations off, goes straight to the final screen. Steel sounds the clash and then the fanfare; the Crown sounds the fanfare as it is forged. The title is live text, and a wide screen keeps the sword or the Crown in view.

Both victory screens should eventually provide access to campaign statistics and the main menu. Their visuals do not add rules or an additional victory phase.
