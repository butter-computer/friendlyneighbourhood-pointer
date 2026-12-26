# Install Friendly Neighbourhood Pointer on a Mac

For a coding agent with terminal access to the user’s Mac. When the user asks for an install or update, build the app, run the checks and verify the installed copy yourself. Leave macOS approvals to the user. The app appears as **Pointer Pals** in Applications and System Settings.

## What to tell the user

> I’ll build Pointer Pals on your Mac and install it in your Applications folder. It runs from the menu bar, follows your pointer and reacts to clicks, scrolling and drags. It works offline and doesn’t start at login. The build is signed locally and hasn’t been notarized by Apple.
>
> Accessibility is optional. It helps your pal recognize controls that keep the arrow cursor. Without it, your pal still reacts to clicks and familiar cursor shapes. You can try it first without granting access.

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

The installer builds, signs and tests the app, verifies a staged copy, then opens `~/Applications/Pointer Pals.app`. Updates restart the matching app and keep preferences. A previous bundle is saved under `.build/`. To build and test only, run `./install.sh --test`.

If installation fails, report the failing step and any staging folder. Keep backups and leave unrelated apps alone. Let the user review any first-launch warning. Don’t change system security settings or remove quarantine flags.

## 3. Verify and hand off

```sh
(
  set -eu
  app="$HOME/Applications/Pointer Pals.app"
  codesign --verify --strict "$app"
  plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist"
  ps -ax -o comm= | grep -Fx "$app/Contents/MacOS/PointerPals"
)
```

Expect a zero exit status, a version and the exact executable path. If you have desktop access, open the high-five cat in the menu bar, check the picker and close it without changing any preferences. Report the version, commit, installation path and which checks passed.

Tell the user to click the **high-five cat** to pick a pal, change its size or choose **Normal**, **Dot** or **Disabled** for the pointer. To quit, right-click the cat icon. To uninstall, quit and move the app to the Trash.

If the user wants more hover detection, they can add the installed app in **System Settings → Privacy & Security → Accessibility**. Pointer Pals checks control roles, enabled state and actions under the pointer. The user can revoke access in the same pane.
