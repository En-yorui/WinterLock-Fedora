#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
set -euo pipefail
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
(( EUID != 0 )) || die "Run as your regular user, without sudo."
target=/usr/share/plasma/wallpapers/io.github.enyorui.winterlock.login
config=/etc/plasmalogin.conf.d/99-winterlock-fedora-login.conf
sudo -v
if sudo test -e "$target"; then
    sudo test -d "$target" && sudo test ! -L "$target" && sudo test -f "$target/.winterlock-login-managed" || die "Not a managed wallpaper; refusing to touch it."
fi
if sudo test -e "$config"; then
    sudo test -f "$config" && sudo test ! -L "$config" || die "Config is not a regular file."
    expected=$'# Managed by WinterLock Fedora Login\n[Greeter]\nWallpaperPluginId=io.github.enyorui.winterlock.login\nShowClock=false'
    current=$(sudo cat -- "$config")
    [[ "$current" == "$expected" ]] || die "Configuration was modified; review it manually. Nothing removed."
fi
if ! sudo test -e "$target" && ! sudo test -e "$config"; then
    printf 'Nothing to uninstall.\n'; exit 0
fi
sudo install -d -m 0700 /var/lib/winterlock-fedora-login
backup=$(sudo mktemp -d /var/lib/winterlock-fedora-login/backup-XXXXXXXX)
if sudo test -e "$config"; then sudo mv -- "$config" "$backup/"; fi
if sudo test -e "$target"; then sudo mv -- "$target" "$backup/"; fi
printf 'Original PLM settings are active again on next login. Backup: %s\n' "$backup"
printf 'Save work and reboot when ready.\n'
