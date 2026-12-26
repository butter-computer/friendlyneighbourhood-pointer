---
name: pointer-pal-creator
description: Build, animate, test, or coordinate batches of original or user-supplied Pawsy characters and evolution families in the native Swift macOS app. Use when extending the roster, assigning separate character tasks, or reviewing new character motion.
---

# Pawsy character creator

For personal pets in an installed Pawsy app, follow [the local JSON workflow](../../Docs/CustomPals.md) first. The following instructions cover built-in characters in the repository.

Run commands at the root of the Pawsy checkout. Read `Contract.md`, `Sources/Kit.swift` and `Sources/Gait.swift`. Declare each family in `Characters/soft<name>.swift` as `family_soft<name>: [Pal]`. Only IDs in `Characters/Collection.swift` are shown. Keep one catalog with size, pointer mode and click feedback controls. Only change the nine built-in pets if requested. Update the explicit source lists in the relevant build and export scripts and the roster tests in Sources/main.swift during integration. Use lowercase slugs prefixed with soft, followed by letters or digits. One file owns one family. Use private helper types and no imports beyond AppKit. Keep new submissions independent so workers can validate them separately.

## Silhouettes

The current app ships only minimalist silhouettes. Name the file and slug with the prefix `soft`. Read `SoftRig.md`, `Sources/SoftRig.swift` and `Characters/softfox.swift`. Choose SoftRig for quadrupeds, StarterRig for upright animals and PocketRig for compact bipeds or floating forms. Read the chosen source and example listed in SoftRig.md. Set up a rig per stage and pass its draw method to Pal. Its inverse kinematics, floor contacts, projected skeleton, body motion and development joint overlay are shared. Attach features in part-local coordinates. Use the shared continuous surface for the torso, neck and limbs. Preserve one flat body color in every view, including the far legs. Leave off drop shadows, highlights on joints and glow. Keep the defining markings and eyes. Keep eye contrast, the profile and back silhouette legible. Review front, side and back views and check that the muzzle does not hide the eyes. For custom silhouettes check for occlusion at the end of a step, tail crossings, motion through the ground and visible joint seams.

Choose an anatomical gait from `Sources/Gait.swift` when configuring the rig. Review the walk and run in profile and use the shared Travel cycle for secondary motion. Keep the shoulder and hip contacts, and check that tail tips stay inside the frame. Avoid adding a white rim or glow. Frame tests use 32 phase samples spanning eight directions for every action. The full app also checks unique names, unique IDs and valid roster entries.

## User-supplied artwork

If the user supplies a sprite sheet, examine its relevant cells for proportions and distinguishing features. Use the geometry of the sheet supplied in that task. Build the motion with anchored parts, contact points and a continuous stride clock. Keep unused cells and the full source image out of the bundle. For this project’s Gen 1 and 2 sheet the zero-based column is (number - 1) % 41 and row is (number - 1) // 41. Each cell is 120 by 112. Pokémon IDs are dex- followed by three digits from 001 through 251. Use an ordinary lowercase slug ID for original characters. The active roster includes Eevee and Gastly. Keep separate evolution lines distinct.

## One worker

1. Claim only the assigned slug. Read existing names and IDs. Choose a distinct silhouette, outline, accent and gait. Use original designs or source material the user supplies for adaptation. Keep each stage recognizable while changing the anatomy and markings. Give each Pal a unique name and lowercase kebab ID. Stage numbers for an evolving family run from 1 in order. Standalone pals use stage 1.
2. Implement all actions in pal.actions using the provided Pose. Draw at the origin with y down. Use the direction vector to change facing and depth order, including back views. Anchor feet on contact and let the spine lead the motion. Review the transition from a click to a hold, then through drag and release. Check that stretching, lying down and waking move the entire silhouette. For this collection set power to an empty string for every pal. Keep the 19 natural motions free of power closures, sparkles, floating symbols and sound effects. Preserve the anatomical details that distinguish a form from its evolutions. Return to a neutral silhouette at the end. Avoid disk reads, audio, timers and persistent mutable state in draw functions.
3. Run `Scripts/review.sh SLUG`. Inspect BOTH generated sheets under `.build/reviews/SLUG/`. Check normal size, the back view, paw or weapon visibility, resting expressions, and the outer edge of the biggest effect. Fix any clipping or identical frames. Re-run until clean. Report the owned file, character IDs, preview paths, and any limitations. Do not edit the manifest, other workers' files or shared sources. Do not build, sign, install or restart the whole app in a worker.

## Batch coordination

When parallel character work is requested, use the bundled `scripts/plan.py` to split a plain UTF-8 file of unique lines formatted `slug brief` into separate Markdown work orders. Provide an empty output directory and run from the app root. For example, run `python3 Skills/pointer-pal-creator/scripts/plan.py briefs.txt .build/orders`. This creates assignments only. Give each available agent one order and this skill. Refill available slots in waves within the host limit. Keep one writer per slug and avoid checking incomplete files from other workers.

When workers are done, review sheets, resolve name and ID collisions, then run `Scripts/build.sh` and `".build/Pawsy.app/Contents/MacOS/Pawsy" --test`. Create `Previews/` and generate the full roster with `".build/Pawsy.app/Contents/MacOS/Pawsy" --sheets "$PWD/Previews"`. Install once via `Scripts/install.sh` when the user asks to update their local app. Never overwrite another app with the same name.


For integration run `--verify-all`, `--verify-rolls` and `--verify-turns` on the built binary, then `Scripts/check-picker.sh` and `Scripts/demo.sh`. Inspect the single grid, check the actual installed binary and confirm the saved selection. Keep inactive art outside the live collection.
