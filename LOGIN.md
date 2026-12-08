# WinterLock Fedora — Plasma Login Manager

**Experimental — maintainer-tested on Fedora with PLM 6.8.3, including a successful login screen after reboot.** Other versions and systems are not verified. Keep this separate from the original WinterLock Fedora lock-screen installer. It targets Fedora Plasma Login Manager 6.8.x and leaves KDE's authentication UI and current lock screen alone.

The login extension contains only scripts; the original video and Orbitron font are loaded from your own checkout of [Fizzy444/plasma-winterlock](https://github.com/Fizzy444/plasma-winterlock). Original visual design by Mithun A (Fizzy444).

## Step 1: preview, without sudo

```bash
sudo dnf install qt6-qtmultimedia qt6-qtdeclarative-devel
bash install-login-fedora.sh --preview --repo ../plasma-winterlock
```

A full-screen regular desktop window displays the looping video and clock for 30 seconds (Esc to close). No login or password prompt is simulated. This checks video and font rendering, **not** the actual PLM integration, greeter blur or SELinux behavior.

## Step 2: install for the next boot

Only proceed after the preview works. Save your work, make sure you can log in to a text console with Ctrl+Alt+F3, and keep the uninstall script accessible.

```bash
bash install-login-fedora.sh --install --repo ../plasma-winterlock
```

Type YES to confirm. The script uses sudo for a root-owned wallpaper package and one separate configuration file under /etc/plasmalogin.conf.d. It refuses any existing explicit conflicting Greeter keys rather than overwriting them. It does not alter PAM, the password UI, other settings or system service files. Reboot after saving your work; do not restart the display manager while logged in.

The native greeter clock is disabled for this test to avoid duplicate clocks. The login manager may blur the video and clock when presenting the password field; this differs from the lock screen. The maintainer confirmed that the installed login wallpaper worked after reboot on Fedora PLM 6.8.3. Runtime support and video decoding may vary between systems.

## Rollback

```bash
bash uninstall-login-fedora.sh
```

The script removes only the managed configuration and wallpaper by moving them into a root-only backup directory. Then reboot. If the graphical login fails, use Ctrl+Alt+F3, log in to your own account and run the uninstaller via its full path.

The setup is independent of the session lock screen; do not run the original lock-screen uninstall script for this test.
