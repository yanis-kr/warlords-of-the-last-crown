# Last Light Valley

[Approved sources, prompts and artwork notes](https://github.com/yanis-kr/warlords-of-the-last-crown/tree/0d3a39bd30e6763ffc6d6fdfe72a1e2e40809128/docs/evidence/787-approved) for [#787](https://github.com/yanis-kr/warlords-of-the-last-crown/issues/787). The owner selected the Sword layout and the supplied crown. The paintings were made with OpenAI ImageGen, which did not expose a model version. The SVG is original project work. See the linked record for use and provenance. The existing Pirata One and Gelasio faces are licensed under the SIL OFL.

The background is the 852 × 1846 last-light.png encoded as WebP at quality 92. Godot crops it to the viewport. The menu draws the heading with live fonts and uses assets/ui/menu-sword.svg beneath its primary action. Both PNG menu mockups are references only.

To rebuild the platform files, download iOS-App-Icon.png and launch@2x.png from the approved sources into one directory and run `node tools/ios/build-app-art.cjs <directory>` with Playwright Chromium installed. Only the crown is resized. The launch image is the supplied text-free portrait. No font or campaign data changes are required.
