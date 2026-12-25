# Mounted hero identity (#765)

Captured on 2026-12-24 from a local web build of `c8256c7e4d72629977c94e04ebbd02a2da868b61`. The commit that adds this folder changes no scripts or assets.

**These are emulated profiles, not physical devices.** Nothing here is acceptance on a real iPhone, iPad or desktop browser of the owner, and only live.jpg shows the deployed build.

| Profile | Browser | Window | Pixel ratio |
| --- | --- | --- | --- |
| iPhone | Playwright WebKit, iPhone 13 profile | 390x844 | 3 |
| iPad | Playwright WebKit, iPad (gen 11) profile | 656x944 | 2.5 |
| desktop | Playwright Chromium | 1280x720 | 2 |

- [iphone.jpg](iphone.jpg), [ipad.jpg](ipad.jpg), [desktop.jpg](desktop.jpg): all six class and portrait combinations, each unselected, selected, zoomed in, at the closest and the farthest zoom, and on the hero screen.
- [riders-close.jpg](riders-close.jpg): the riders cut from those pictures and scaled to one size.
- [portraits.jpg](portraits.jpg): the hero screens' portraits, from top to bottom iPhone, iPad, desktop.

Every combination has its own kingdom color. Male and female Wardens share one helmeted rider on purpose (#765); their portraits differ.

## Deployed build

[live.jpg](live.jpg): captured on 2026-12-24 from the deployed game at `924134fc6b5aaa9212b366c37ab924e72cd0eb56` (the version the site reported before each run), closest zoom and hero screen. Rows from top to bottom: iPhone, iPad, desktop, and iPhone again with two older saves. Emulated profiles, as above. All four runs passed.

In the last row the female Warlord and the male Ranger come from saves without a stored identity for that hero (`mounted-legacy-*.save`); the other four are the ordinary saves. To repeat, set `WARLORDS_WEB_URL` and `WARLORDS_EXPECTED_SHA` and run one `--project` at a time.

## Repeat

1. Export and package the web build of this commit into `build/web`.
2. Write the saves: `godot --headless --path . --script res://tests/fixtures/generate_mounted_identity_saves.gd -- <absolute path>/build/test-fixtures`
3. `npx playwright test -c playwright.mounted-visual.config.cjs --trace off`

The run uses its own port, refuses a build whose scripts or assets differ from the checkout, needs the whole rider inside the map area and three different zoom levels, and stops at the first browser error. Looking at the pictures remains a person's job: earlier runs passed their numeric checks while showing an old build.
