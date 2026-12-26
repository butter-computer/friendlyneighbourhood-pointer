# Install Pawsy on a Mac

For a coding agent with terminal access to the user’s Mac. When the user asks for an install or update, build the app, run the checks and verify the installed copy yourself. Leave macOS approvals to the user. The app appears as **Pawsy** in Applications and System Settings.

## What to tell the user

> I’ll build Pawsy on your Mac and install it in your Applications folder. It runs from the menu bar, follows your pointer and reacts to clicks, scrolling and drags. It works offline and doesn’t start at login. The build is signed locally and hasn’t been notarized by Apple.
>
> Accessibility is optional. It enables the typing animation in supported fields and helps your pal recognize controls that keep the arrow cursor. Without it, your pal still reacts to clicks and familiar cursor shapes. You can try it first without granting access.

## 1. Check the Mac

Use a signed-in desktop session with Metal, macOS 14 or newer and Apple Command Line Tools or Xcode with the macOS 26 SDK or newer. The glass controls use that SDK at build time. Earlier macOS versions use a translucent backdrop.

```sh
sw_vers -productVersion
xcrun --find swiftc
xcrun --sdk macosx --show-sdk-version
```

If the tools are missing, run `xcode-select --install`, let the user complete Apple’s dialog and repeat the checks. For an older SDK, check Software Update or the selected Xcode toolchain.

## 2. Build and install

From a writable folder, clone [butter-computer/friendlyneighbourhood-pointer](https://github.com/butter-computer/friendlyneighbourhood-pointer) if needed. The public repository can be cloned without signing in.

```sh
git clone https://github.com/butter-computer/friendlyneighbourhood-pointer.git
cd friendlyneighbourhood-pointer
```

For an update, use `git pull --ff-only` in a clean checkout of `main` from this repository. If the checkout has changes or has diverged, clone into a separate folder and keep the original untouched.

Review [install.sh](install.sh), [the build](Scripts/build.sh) and [the installer](Scripts/install.sh). Run as the signed-in user without sudo.

```sh
git rev-parse HEAD
./install.sh
```

The installer builds, signs and tests the app, verifies a staged copy, then opens `~/Applications/Pawsy.app`. Updates restart the matching app and keep preferences. The installer recognizes the former `~/Applications/Pointer Pals.app` by its identifier and executable. It backs up the previous bundle under `.build/`. Personal pets and settings stay in place. To build and test only, run `./install.sh --test`.

If installation fails, report the failing step and any staging folder. Keep backups and leave unrelated apps alone. Let the user review any first-launch warning. Don’t change system security settings or remove quarantine flags.

## 3. Verify and hand off

```sh
(
  set -eu
  app="$HOME/Applications/Pawsy.app"
  codesign --verify --strict "$app"
  plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist"
  ps -ax -o comm= | grep -Fx "$app/Contents/MacOS/Pawsy"
)
```

Expect a zero exit status, a version and the exact executable path. If you have desktop access, open the high-five cat in the menu bar, check the picker and close it without changing any preferences. Report the version, commit, installation path and which checks passed.

Tell the user to click the **high-five cat** to pick a pal, change its size or choose **Normal**, **Dot** or **Disabled** for the pointer. To quit, right-click the cat icon. To uninstall, quit and move the app to the Trash.

For a custom pet, use **+ Add** and the [local pet format](Docs/CustomPals.md). Run `"$HOME/Applications/Pawsy.app/Contents/MacOS/Pawsy" --list-pals` to check the available pets.

## 4. Optional Accessibility approval

If the user wants typing or enhanced hover detection, request approval from the installed, signed app. A new local signature can require fresh approval after an update.

```sh
open -n "$HOME/Applications/Pawsy.app" --args --request-accessibility
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
```

Ask the user to enable **Pawsy**. If the old name appears, reveal the installed app with `open -R "$HOME/Applications/Pawsy.app"` so they can add it. Leave the approval to them. Never reset the permission database. Verify after approval with a temporary control window.

```sh
(
  set -eu
  check=$(mktemp -d)
  open -n -g "$HOME/Applications/Pawsy.app" --args --check-controls "$check/result"
  for i in {1..50}; do
    if [ -s "$check/result" ]; then break; fi
    sleep 0.1
  done
  cat "$check/result"
  grep -q 'AX trusted: true' "$check/result"
  rm "$check/result"
  rmdir "$check"
)
```

Check the trust flag independently of the button tests. The test window belongs to Pawsy, so its controls can work even when access to other apps is unavailable. If the flag is false, report the remaining limitation. The basic pointer companion still works.
