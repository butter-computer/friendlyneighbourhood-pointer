# Create a Pawsy pet without rebuilding

Use the installed app and a local JSON file. The included `pebble.json` is a working example. Ask the user which animal and features they want if they haven't said. Choose an original design or adapt artwork they supply. Keep the built-in pets, settings and installed app intact.

## Workflow

1. Use a temporary working directory. Inspect the example and existing IDs. Use a new lowercase slug and a distinct display name.

```sh
app="$HOME/Applications/Pawsy.app/Contents"
exe="$app/MacOS/Pawsy"
work=$(mktemp -d)
cat "$app/Resources/pebble.json"
"$exe" --list-pals
```

2. Write the design to `"$work/pet.json"`. Preview it before adding it. Every run checks 19 actions in eight directions. Open the image and inspect the ears, eye clearance, markings, roll and silhouette. Adjust and use a new preview filename for each iteration.

```sh
"$exe" --preview-pal "$work/pet.json" "$work/preview.png"
```

3. Once the design looks right, add it and confirm it appears in the list. The app validates again before saving. This command refuses to replace an existing ID.

```sh
"$exe" --add-pal "$work/pet.json"
"$exe" --list-pals
```

4. Tell the user the saved path. Close and reopen Pawsy’s menu to see the new pet at the top of the grid. Click its tile to use it. The prior selection stays active until changed. No restart or new permissions are required.

To update an existing custom pet on request, preview an edited copy with the same ID. Back up the previous JSON outside the pet directory and replace it atomically after validation. To remove a custom pet, move its JSON out of `~/Library/Application Support/Pawsy/Pals/` and reopen the menu. If the selected pet disappears, Pawsy switches to Black Cat.

## Format version 1

This format uses Pawsy’s four-legged rig. Pawsy supplies the continuous body, eyes, gait, paw placement, turns, rolls, typing, carrying and reactions. Customize proportions, appendages, markings and motion tracks. Keep everything in one regular UTF-8 JSON file up to 64 KiB. It contains data only.

| Required key | Value |
| --- | --- |
| `version` | Number `1` |
| `id` | 1–40 lowercase ASCII letters, digits or hyphens, starting with a letter. Pawsy adds `custom-` to the filename and saved ID. |
| `name` | Display name, 1–18 characters |
| `coat`, `eyes` | Six hex digits each, without a hash mark |
| `gait` | `amble`, `bound`, `canter`, `gallop`, `scurry` or `trot` |
| `toy` | `acorn`, `radish`, `yarn`, `lavenderYarn`, `beachBall`, `berry`, `cookie`, `moon` or `tennis` |
| `parts` | Array of up to 40 details |

Optional fields include `head` (16–22), `leg` (16–23), `bounce` (0.6–1.6), `tail` (0–44, zero hides it), `plume` (1–8), `curl` (0–2.5), `tailTip` and `outline` (six hex digits). Reserve the outline for pale coats.

Each part needs `anchor` (`head` or `body`), `at` (three numbers in −26…26), `radius` (0.3–10) and `color` (six hex digits). Coordinates are local to the moving joint. Positive X goes right in front view, Y goes up and Z goes toward the nose. The head is roughly 18 units wide on each side. Start an ear inside its surface so the root stays joined. Set `mirror` to true for a symmetric pair.

A single point creates a sphere. Add `end` (three numbers in −30…30) for a tapered segment with an optional `tip` radius (0.3–10). Add `motion` to animate the sphere or the free end of the segment. Each key is an action name. Supply 2–16 evenly spaced XYZ offsets per action, each component in −8…8. Use [0,0,0] as the first and last sample. Pawsy interpolates between samples. Use matching tracks for details that move together. Keep paws and the face clear.

Action names are `idle`, `walk`, `run`, `stretch`, `left`, `right`, `both`, `hold`, `drag`, `release`, `scroll`, `loading`, `gentle`, `dizzy`, `volume`, `sit`, `lieDown`, `sleep` and `wake`. The base motion is always present. Only add tracks for secondary motion such as an ear flick or a nodding antenna.
