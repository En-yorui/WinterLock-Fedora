# WinterLock for Fedora KDE Plasma

A Fedora-friendly adaptation of [WinterLock](https://github.com/Fizzy444/plasma-winterlock) for KDE Plasma 6.

> **New:** Separate boot-time login screen support for Fedora's Plasma Login Manager (PLM), tested by the maintainer on Fedora KDE Plasma 6.8.3. See [Login screen installation](#optional-login-screen-after-reboot).

## Screenshots

### Lock screen

![WinterLock clock and snowy forest background on Fedora KDE Plasma](screenshots/lockscreen.webp)

### Unlock screen

![WinterLock with the standard KDE Plasma password interface on Fedora](screenshots/unlock-screen.webp)

Original visual design by [Fizzy444](https://github.com/Fizzy444/plasma-winterlock). Screenshots show the Fedora adaptation; the displayed account name has been hidden for privacy.

## Why this project exists

I really liked the original WinterLock design by **Mithun A (Fizzy444)**, but when I installed it on Fedora KDE Plasma, my panels and application launcher stopped working. I could still open applications using keyboard shortcuts, but the desktop interface was no longer usable.

I adapted the installation scripts so they use the Plasma shell already installed on Fedora instead of replacing it with the complete shell from the original project. The animated winter background and Orbitron-inspired clock remain, while the existing desktop layout, global theme, panels, widgets, and Fedora authentication logic are intended to stay intact.

This is an independent compatibility adaptation, not the original WinterLock project and not an official KDE or Fedora project. Full credit for the original visual concept and assets goes to the original creator.

## Features

- Animated winter video background and Orbitron clock.
- Uses the locally installed Fedora Plasma shell as its starting point.
- Patches two visual declarations in the original lock screen QML; does not replace password or authentication files.
- Checks the Fedora Qt Multimedia package through RPM.
- A temporary, 30-second preview that does not install the theme.
- Refuses to overwrite an existing local shell.
- Reversible installation; the uninstaller moves the adaptation to a backup rather than deleting it.
- The session lock-screen installer does not write to `/usr/share` or modify the global theme.
- Optional, separate PLM login wallpaper with looping video and Orbitron clock after reboot.

## Requirements

- Fedora KDE Plasma 6 (traditional RPM-based Fedora, not tested on Kinoite).
- KScreenLocker, Qt 6 Multimedia, Python 3, Git and Bash.
- An original WinterLock checkout for the video and font.

The adaptation was used successfully on Fedora Plasma 6.8.3 by the maintainer. Other versions have not been verified. The installer checks the expected QML structure, but that does not guarantee compatibility with future versions.

```bash
sudo dnf install qt6-qtmultimedia kscreenlocker python3 git
```

## Lock screen installation

First, uninstall the original WinterLock if it is still installed. Do not delete any unrelated local shell.

Clone the original project to obtain its assets:

```bash
git clone https://github.com/Fizzy444/plasma-winterlock.git
```

Download or clone this repository as a separate directory next to `plasma-winterlock`, open its directory in a terminal, and run the following.

### 1. Preview first

```bash
bash install-fedora.sh --repo ../plasma-winterlock --preview
```

The preview closes after 30 seconds and does not actually lock your session. Do not enter your password. Move your mouse to check that the original authentication interface, the video and clock are visible. If the preview fails, do not install.

### 2. Install

```bash
bash install-fedora.sh --repo ../plasma-winterlock --install
```

Type `YES` to confirm, then log out and back in (or reboot). Check that your desktop and panels work before testing the real lock screen.

**Do not run either script with sudo.**

### Optional: use your own video

Pass the same `--video` argument during preview and installation:

```bash
bash install-fedora.sh --repo ../plasma-winterlock --preview --video "/path/to/background.mp4"
bash install-fedora.sh --repo ../plasma-winterlock --install --video "/path/to/background.mp4"
```

## Optional: login screen after reboot

The lock screen and the boot-time login screen are separate. This optional extension uses Plasma Login Manager's wallpaper plugin system, preserving KDE's original login and authentication UI. It can be installed independently of the session lock screen.

**Tested:** the maintainer confirmed both the preview and the installed boot-time login screen on Fedora with Plasma Login Manager 6.8.3. Other releases and hardware have not been verified.

### Preview

```bash
sudo dnf install qt6-qtmultimedia qt6-qtdeclarative-devel
bash install-login-fedora.sh --preview --repo ../plasma-winterlock
```

The 30-second preview runs as an ordinary desktop window and changes no system files. It shows only the wallpaper and clock, not a simulated password prompt.

### Install for the next boot

Only continue after the preview works. Run as your regular user (not with `sudo`):

```bash
bash install-login-fedora.sh --install --repo ../plasma-winterlock
```

Type `YES` to confirm. The script requests sudo only for a system-wide wallpaper plugin and its separate PLM configuration file. It refuses conflicting explicit greeter settings rather than overwriting them. Save your work and reboot. Do not restart the display manager from your running session.

### Remove the login wallpaper

```bash
bash uninstall-login-fedora.sh
```

Reboot afterwards. If graphical login is unavailable, use Ctrl+Alt+F3, sign in to your own account and run the login uninstaller using its full path. The existing session lock screen is unaffected.

See [LOGIN.md](LOGIN.md) for additional details, limitations and rollback information.

## Uninstall the session lock screen

```bash
bash uninstall-fedora.sh
```

Log out and back in or reboot. The uninstaller moves only the locally managed shell to a backup under `$XDG_DATA_HOME/winterlock-fedora/backups` (or `~/.local/share/winterlock-fedora/backups` by default).

If you need to recover from a broken Plasma desktop, open Konsole using the application runner or sign in to your own account from a text console using Ctrl+Alt+F3. Run the uninstall script by its full path, then reboot.

Use this repository's uninstaller, not the upstream WinterLock uninstaller, for this adaptation.

## Updates and limitations

The local shell is based on a copy of the installed version of Plasma. **Uninstall before every Plasma update**, then preview and reinstall on the new version. The original authentication and desktop components are kept in the copied shell; the visual QML modifications still have to be compatible with the installed version.

For the separate PLM extension, uninstall before upgrading Plasma Login Manager and preview again on the new version. The login manager may blur the clock and wallpaper while showing the password field.

The appearance is inspired by WinterLock, not an exact reproduction; for example, the original WinterFader is not copied in its entirety. Video playback may depend on Qt Multimedia's codecs and graphics support.

## Credits and licensing

- **Mithun A (Fizzy444)** — original WinterLock design, project and visual assets: [plasma-winterlock](https://github.com/Fizzy444/plasma-winterlock).
- **KDE contributors** — Plasma, Breeze and KScreenLocker.
- **The Orbitron Project Authors** — Orbitron font, licensed under the SIL Open Font License 1.1.

The adaptation scripts are distributed under GPL-2.0-or-later; see [LICENSE](LICENSE). System KDE files are copied locally when installing and retain their original notices and licenses. The upstream project's assets are not redistributed in this repository.

See [ASSETS.md](ASSETS.md) for details and the upstream asset notices.
