<p align="center">
  <img src="Docs/Media/icon.png" width="128" height="128" alt="Black Cat raising a paw to high-five the pointer">
</p>

<h1 align="center">Friendly Neighbourhood Pointer</h1>

<p align="center">A tiny companion for your Mac. Pick one of 14 pals and watch it run, tap, roll and carry your files.</p>

<p align="center">
  <a href="https://butter-computer.github.io/friendlyneighbourhood-pointer/">Play with Pawsy</a> · <a href="#install">Install</a> · <a href="agentinstall.md">Agent instructions</a> · <a href="https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/friendlyneighbourhood-pointer.mp4">Download all four demos in one video</a>
</p>

[![Black Cat runs in circles, sends hearts and drags Lookout.jpg into a folder](Docs/Media/black-cat.webp)](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/black-cat.mp4)

<p align="center"><strong>Black Cat</strong> · Draw a circle and pause for hearts. Drag a file and the cat carries a tiny copy.</p>

## Install

You’ll need macOS 14 or later, a Metal-capable Mac and Apple Command Line Tools or Xcode with the macOS 26 SDK or newer. The app is called **Pointer Pals** in Applications.

**With a coding agent** · Copy this into an agent that runs on your Mac.

```text
Install Friendly Neighbourhood Pointer on my Mac from https://github.com/butter-computer/friendlyneighbourhood-pointer. Follow agentinstall.md, explain any permission prompts and verify that the high-five cat opens the menu bar picker.
```

**In Terminal** · If you need Apple’s developer tools, run `xcode-select --install` first.

```sh
git clone https://github.com/butter-computer/friendlyneighbourhood-pointer.git
cd friendlyneighbourhood-pointer
./install.sh
```

The installer builds from source, runs the checks and opens `~/Applications/Pointer Pals.app`. It signs the build locally. The app isn’t notarized and doesn’t start at login.

## Meet three more pals

[![Gastly uses its tongue to check off four pieces of camera gear](Docs/Media/gastly.webp)](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/gastly.mp4)

<p align="center"><strong>Gastly</strong> · Each click lands on the tip of its tongue.</p>

[![Puddle races around a music player, taps Next and rolls on scroll](Docs/Media/puddle.webp)](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/puddle.mp4)

<p align="center"><strong>Puddle</strong> · Flick the pointer to sprint. Scroll up or down to roll in opposite directions.</p>

[![Eevee runs across the desktop, rolls as a trail guide scrolls down and back up, then saves a walk](Docs/Media/eevee.webp)](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/eevee.mp4)

<p align="center"><strong>Eevee</strong> · Walk, sprint, turn and roll along with the page.</p>

The camera zooms in on the action. The previews use the app’s animation code, scripted movements and fictional desktops. Select a preview for its full 60 fps video.

[Compare all 14 pals side by side](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/movement.mp4) as they follow the same path, turn, carry a file and roll. [Check foot placement, yarn, menu scaling and volume](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/footwork.mp4) with the click point and ground marked.

## Reactions

[Watch the Black Cat gesture grid](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/reactions.mp4) · [Compare the reactions of all 14 pals](https://raw.githubusercontent.com/butter-computer/friendlyneighbourhood-pointer/main/Docs/Media/all-pals.mp4)

- Your pal follows even small pointer movements. Move faster to quicken the walk and eventually sprint.
- Scroll to roll forward or backward along the direction your pal faces. Keep scrolling to turn continuously, reverse to brake and roll the other way, or stop to land upright.
- Type in a supported text field with Accessibility enabled and your pal perches on its top edge with a tiny keyboard. Move the pointer, click or scroll to bring it back immediately. It returns on its own after a short pause.
- Click for a tap with the closer paw, right-click for a side reach or middle-click for a raised paw. Gastly uses its tongue.
- Drag a file or text to carry a tiny page. On other drags, the pal rolls a ball of yarn between both paws. The far paw and ball slip behind the body as the pal turns. Gastly guides the ball with its tongue.
- Change direction to turn while walking. Fast sweeps keep the pal with the pointer.
- Shake the pointer gently for a hop and turn. A wider, faster shake sends the pal spinning onto its side before it gets up.
- Adjust the Mac’s output volume to see a tiny level meter and a listening reaction. Muting shows a cross. Availability depends on the audio device. The pal waits during slower app launches. With existing Accessibility access, it can also notice when the foreground app reports it is busy or stops responding.
- Leave the pointer still to sit, stretch, curl up and sleep. Move it again to wake up.

## Make it yours

Click the **high-five cat** in the menu bar. Choose a pal, set its size from 28 to 100 points and choose a pointer style. Turn **Click feedback** on or off to show a tiny gold spark where the paw or tongue lands. Changes save automatically.

| Pointer | What you see |
| --- | --- |
| Normal | Your usual Mac cursor and a pal |
| Dot | A small dot marking the exact click point |
| Disabled | Just the pal |

The pal shrinks to 76% of its usual size over the menu bar, supported menus and the Dock. The click point stays fixed. The standard cursor returns while the picker is open. Right-click the cat icon to quit.

**Optional Accessibility access** lets your pal find the focused text field and recognize buttons that keep the arrow cursor. You can enable it for Pointer Pals in System Settings → Privacy & Security → Accessibility. Without it, clicks and common cursor shapes still trigger a reach.

The app runs offline. The typing animation uses changes to the system key-down count and the focused field’s role and bounds. It skips fields marked secure or protected. It never reads key codes, typed characters or the contents of a field. Editors that don’t expose an editable field through macOS Accessibility may not trigger the animation.

It checks control roles, enabled states, actions and menu window geometry for hover detection. It listens for output volume and mute changes without recording sound. It checks app launch status and, if authorized, the busy flag on focused controls and their parents. During a drag it checks the types offered on the drag pasteboard. It doesn’t read file paths, dragged text or file contents.

## Update or remove

From a clean checkout on `main`, run `git pull --ff-only && ./install.sh`. The installer restarts the app, keeps your settings and saves the previous copy under `.build/`.

To uninstall, quit from the cat menu and move `~/Applications/Pointer Pals.app` to the Trash.

[Build and test](Docs/Development.md) · [Create a pal](Skills/pointer-pal-creator/SKILL.md) · [Agent install guide](agentinstall.md)
