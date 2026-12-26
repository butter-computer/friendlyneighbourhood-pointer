# Working on Pointer Pals

Run commands from the repository root. The Swift build targets macOS 14 and uses the macOS 26 SDK for the glass controls. A Metal-capable Mac is required for the Biscuit and Puddle renderer.

## Verify a change

```sh
./install.sh --test
exe=".build/Pointer Pals.app/Contents/MacOS/PointerPals"
"$exe" --verify-all
"$exe" --verify-turns
"$exe" --verify-rolls
Scripts/check-picker.sh
```

The first command builds and tests without installing. The remaining commands check each action in eight directions, the run cycle at one-degree intervals and the roll in 24 directions. The menu bar check opens a test picker with isolated preferences and exercises all three pointer modes. It briefly hides and restores the arrow. If allowed by macOS, it captures only the picker window to `Previews/MenuBar.png`.

Use [the character skill](../Skills/pointer-pal-creator/SKILL.md) and [drawing contract](../Contract.md) to add a pal. The picker uses the ordered IDs in [Collection.swift](../Characters/Collection.swift). Preserve IDs to keep existing selections. Update the build inputs and roster assertions when adding characters.

## Render the demos

The [showcase](../Scripts/Showcase) draws the scenery, windows and pointer path locally. The clips run through the app’s own Motion, PointerTracking, PointerAnchor and Overlay code. The renderer checks that the characters sprint and make contact, and that the cat triggers hearts and picks up the file. Eevee walks, runs and rolls in both scroll directions while the trail list moves. No desktop recording is involved.

```sh
Scripts/showcase.sh --stills
Scripts/showcase.sh
Scripts/readme-loops.sh
```

Stills go under `.build/showcase`. The second command needs FFmpeg with libx264 and exports four silent clips and one combined MP4. The last command needs FFmpeg and WebP’s `img2webp` encoder. Animated previews and videos live in [Media](Media).

Open `Docs/Watch.html` locally to watch the reel or jump to a specific pal. Run `Scripts/movement.sh` for the separate side-by-side motion comparison of all nine pals.

Run `Scripts/footwork.sh` to export `Previews/Footwork.mp4`. The floor marks follow each pal’s displayed position. The dot shows the actual click point through the turn, yarn pickup and menu resize. Menu hover and volume events are simulated.

Run `Scripts/reactions.sh` to render the Black Cat gesture grid and the side-by-side reaction preview for all nine pals. The still and both 60 fps videos are saved in `Previews/`. These previews use sampled poses, with each gesture on its own clock.

For a closer look, run `Scripts/range.sh` with FFmpeg installed. It checks eight actions in one-degree steps for clipping, detached pixels and missed contact. It also exports a drag test with two turns across the left screen margin. The images, video and log go to `Previews/Audit`.

## Rendering sources

The Swift rigs use projected joints and continuous silhouettes. Eevee adapts supplied artwork. The source sprite sheet isn’t required or bundled. Pokémon and the character names belong to their respective owners.

Biscuit and Puddle use the Tagalong character engine in [Scripts/Pocket](../Scripts/Pocket), JavaScriptCore and Metal. The checked-in JS bundle includes [Three.js](../Resources/Three-LICENSE.txt). Only changes to the JavaScript sources require rebuilding it. To do that, install the matching developer dependencies in a scratch directory and regenerate the resources.

```sh
mkdir -p .build/pocket
npm install --prefix .build/pocket esbuild@0.28.2 three@0.188.0
TAGALONG="$PWD/.build/pocket" bash Scripts/Pocket/build.sh
```

[AppIcon.swift](../Sources/AppIcon.swift) uses High Five by default. The other designs are Companion, Peek and Dash. All four draw the Black Cat from the app. Run `Scripts/icons.sh` for a comparison at full and small sizes.

## Browser playground

Serve the checked-in site from the repository root. It runs without a package install or build step.

```sh
python3 -m http.server 4173 --bind 127.0.0.1 --directory Site
```

Open [Pawsy](http://127.0.0.1:4173/). The whole page is interactive. Black Cat, Puddle, Gastly and Eevee perch on the wordmark. Hover or tab to reveal a portrait. Click, tap or press Enter to select a pal. You can also drag a portrait anywhere on the page to carry a file and switch pals on release. Press Escape to cancel. A heart marks the current pal. Drag the selected pet’s toy and the folder to move them, scroll in either direction to spin the pinwheel and roll your pal, or draw a circle and pause for hearts. Keyboard controls include arrows for movement, Space to tap, R to roll and H for hearts.

The four loops on the wordmark use 64 frames each in an 8 × 8 grid. Run `Scripts/web-pals.sh --perches-only` to regenerate just these loops. The typing demo switches from a preset rhythm to the intervals between key presses. The site stores no typed characters. The page uses a self-hosted Latin subset of [Allo](https://github.com/joshpuckett/allo) with maximum rounding, optical size 20 and variable weight.

After changing the rigs, run `Scripts/web-pals.sh` from the root on a Mac with the app build tools and `cwebp` installed (`brew install webp`). It renders lossless WebP sheets and records contact coordinates from the Mac pointer anchors. The tap sheets sample the app’s stroke, reach and click glint at 60 Hz. The web player mirrors 19 views for walking and running and 13 for paw gestures. Side rolls use 64 frames at each of eight levels of crouch. The browser and Mac versions share the same acceleration, reversal and landing curves. The installed app renders continuous turns and responds to system events.

Open [More pets](http://127.0.0.1:4173/#pets) to preview all nine pets across six actions. Run `Scripts/web-pals.sh --proof` to render the toy, gesture and roll sheets in `Previews/`.

Run `node Scripts/WebPals/test.mjs` with Node 22.12+ to check the web catalog, gesture recognition and motion at several refresh rates.
