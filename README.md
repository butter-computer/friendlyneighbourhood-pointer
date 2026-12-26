<p align="center">
  <img src="Docs/Media/icon.png" width="128" height="128" alt="Black Cat raising a paw to high-five the pointer">
</p>

<h1 align="center">Pawsy</h1>

<p align="center">A tiny companion for your Mac. Pick one of nine pals and watch it run, tap, roll and carry your files.</p>

<p align="center">
  <a href="https://pawsy-eta.vercel.app/">Play with Pawsy</a> · <a href="#install">Install</a> · <a href="agentinstall.md">Agent instructions</a>
</p>

[![Black Cat runs in circles, sends hearts and drags Lookout.jpg into a folder](Docs/Media/black-cat.webp)](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/black-cat.mp4)

<p align="center"><strong>Black Cat</strong> · Draw a circle and pause for hearts. Drag a file and the cat carries a tiny copy.</p>

## Install

You’ll need macOS 14 or later, a Metal-capable Mac and Apple Command Line Tools or Xcode with the macOS 26 SDK or newer.

**With a coding agent** · Copy this into an agent that runs on your Mac.

```text
Install Pawsy on my Mac from https://github.com/butter-computer/friendlyneighbourhood-pointer. Follow agentinstall.md, explain any permission prompts and verify that the high-five cat opens the menu bar picker.
```

**In Terminal** · If you need Apple’s developer tools, run `xcode-select --install` first.

```sh
git clone https://github.com/butter-computer/friendlyneighbourhood-pointer.git
cd friendlyneighbourhood-pointer
./install.sh
```

The installer builds from source, runs the checks and opens `~/Applications/Pawsy.app`. It signs the build locally. The app isn’t notarized and doesn’t start at login.

## Meet the pets

[Play with Black Cat](https://pawsy-eta.vercel.app/). Type a few letters to set the pace, drag the yarn or scroll to roll. The Mac app includes all nine pets.

![All nine Mac pets showing their toys, typing, rolling, napping, sending hearts and waving](Docs/Media/pals.png)

## Add a custom pet

Click the menu-bar cat, then **+ Add**. Paste the copied prompt into a coding agent on your Mac and describe the pet you want. The agent can design a four-legged companion, animate its details and test every action using the installed app. Reopen the menu and choose the new tile.

Pawsy saves [custom designs](Docs/CustomPals.md) in `~/Library/Application Support/Pawsy/Pals/` so they survive app updates. Move a pet’s JSON file out of that folder and reopen the menu to remove it.

## Reactions

- Your pal follows even small pointer movements. Move faster to quicken the walk and eventually sprint.
- Scroll to tuck down and roll sideways at an angle. Keep scrolling to turn continuously, reverse to brake and roll the other way, or stop to land upright.
- Type in a supported text field with Accessibility enabled and your pal perches on its top edge with a tiny keyboard. Their paws speed up and slow down with you. Pause after a burst for hearts. Move the pointer, click or scroll to bring it back immediately. It returns on its own after a short pause.
- Click for a tap with the closer paw, right-click for a side reach or middle-click for a raised paw. Hold still for a little over a second and release for hearts.
- Drag a file or text to carry a tiny page. On other drags, your pal rolls a favorite toy. The cats have yarn, Bunny has a radish, Eevee has an acorn, Shiba has a tennis ball, Gastly has a tiny moon, Clover has a strawberry, Puddle has a beach ball and Biscuit has a cookie.
- Change direction to turn while walking. Fast sweeps keep the pal with the pointer.
- Shake the pointer gently for a hop and turn. A wider, faster shake sends the pal spinning onto its side before it gets up.
- Adjust the Mac’s output volume to see a tiny level meter and a listening reaction. Muting shows a cross. Availability depends on the audio device. The pal waits during slower app launches. With existing Accessibility access, it can also notice when the foreground app reports it is busy or stops responding.
- Leave the pointer still to sit, stretch, curl up and sleep. Move it again to wake up.

## Make it yours

Click the **high-five cat** in the menu bar. Choose a pal, set its size from 28 to 100 points and choose a pointer style. Turn **Click feedback** on or off to show a tiny gold spark where the paw lands. Changes save automatically.

| Pointer | What you see |
| --- | --- |
| Normal | Your usual Mac cursor and a pal |
| Dot | A small dot marking the exact click point |
| Disabled | Just the pal |

The pal shrinks to 76% of its usual size over the menu bar, supported menus and the Dock. The click point stays fixed. The standard cursor returns while the picker is open. Right-click the cat icon to quit.

**Optional Accessibility access** lets your pal find the focused text field and recognize buttons that keep the arrow cursor. You can enable it for Pawsy in System Settings → Privacy & Security → Accessibility. Without it, clicks and common cursor shapes still trigger a reach.

The app runs offline. The typing animation uses changes to the system key-down count and the focused field’s role and bounds. It skips fields marked secure or protected. It never reads key codes, typed characters or the contents of a field. Editors that don’t expose an editable field through macOS Accessibility may not trigger the animation.

It checks control roles, enabled states, actions and menu window geometry for hover detection. It listens for output volume and mute changes without recording sound. It checks app launch status and, if authorized, the busy flag on focused controls and their parents. During a drag it checks the types offered on the drag pasteboard. It doesn’t read file paths, dragged text or file contents.

## Update or remove

From a clean checkout on `main`, run `git pull --ff-only && ./install.sh`. The installer migrates the previous Pointer Pals app, keeps your settings and saves the old copy under `.build/`. macOS may ask you to approve Accessibility again for Pawsy.

To uninstall, quit from the cat menu and move `~/Applications/Pawsy.app` to the Trash.

[Build and test](Docs/Development.md) · [Create a pal](Skills/pointer-pal-creator/SKILL.md) · [Agent install guide](agentinstall.md) · [Development instructions for agents](AGENTS.md)
