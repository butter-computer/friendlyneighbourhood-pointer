# Pawsy

For a Mac installation or update, follow [agentinstall.md](agentinstall.md). For a personal pet, use the installed app and [CustomPals.md](Docs/CustomPals.md). Personal pets live outside Git and require no rebuild. For development, work from the checkout root. Check `git status --short` first and keep unrelated edits intact.

## Mac app

- `./install.sh --test` builds, signs and tests without replacing the installed app. Use a signed-in Mac with Metal, macOS 14 or later and the macOS 26 SDK or newer. Run as the current user without sudo.
- `Sources/Desktop.swift` owns the menu bar and overlay. Keep `local.nihal.pointerpals` as the bundle identifier for existing preferences. Only the installer migrates the original Pointer Pals bundle.
- `Characters/Collection.swift` defines the nine built-in pets and their stable IDs. The other family files are inactive examples. For built-in roster changes, follow [the character guide](Skills/pointer-pal-creator/SKILL.md) and update the explicit Swift inputs and roster checks together.
- `Sources/CustomPals.swift` loads local designs at launch and when the picker opens. Keep the format data-only, bounded and compatible with saved JSON. Keep the copied prompt, bundled guide and example in sync. Test with a temporary directory and private pasteboard.
- Keep the click point fixed when turning, tapping or changing size. Restore the system pointer when the menu opens, during typing and at quit. Use key counts and field geometry only. Never read typed content, log keystrokes or change privacy permissions.
- After changes to motion, rigs or rendering, run the following checks on the same build. Review the sheets at small sizes. Look for detached limbs, clipped tips, foot sliding and seams in rolls.

```sh
exe=".build/Pawsy.app/Contents/MacOS/Pawsy"
"$exe" --verify-all
"$exe" --verify-turns
"$exe" --verify-rolls
mkdir -p Previews
"$exe" --sheets "$PWD/Previews"
```

For menu, import and cursor changes, run `"$exe" --check-app` in a desktop session. This opens the test picker with isolated preferences and briefly hides the cursor. See [development notes](Docs/Development.md) for captures. Install only when requested. `Scripts/install.sh` installs the already tested build.

## Website

`Site/` is the complete static site. Serve it with `python3 -m http.server 4173 --bind 127.0.0.1 --directory Site`. No package installation is required.

- Keep the site focused on Black Cat. Check the cat on the P, hover-only heart, pointer movement, dragging, scroll, typing, reduced motion and the install dialog. Keep the install prompt in `Site/page.js` aligned with the README and the repository URL.
- Run `node Scripts/WebPals/test.mjs` and `git diff --check`. Check desktop and narrow layouts. Update asset version queries at import sites when changing cached modules.
- Regenerate native sprite sheets only for artwork changes with `Scripts/web-pals.sh` on macOS with `cwebp`. Review the generated diff. Use `Scripts/web-pals.sh --proof` for a local review of the desktop roster.
- When publishing is requested, confirm the target project is `pawsy` and deploy from `Site/` with `vercel deploy --prod`. Verify the production alias, static modules and install link. GitHub Pages also runs on relevant pushes to `main`. Keep local credentials, `.vercel/`, builds and previews out of Git.
