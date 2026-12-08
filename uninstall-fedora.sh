#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Visual design inspired by WinterLock by Mithun A (Fizzy444).
# Remove the local Fedora adaptation by moving it aside, never deleting it.
set -Eeuo pipefail
umask 077
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
(( EUID != 0 )) || die "Do not run this script with sudo or as root."
data=${XDG_DATA_HOME:-"$HOME/.local/share"}
[[ "$data" = /* && "$data" != / ]] || die "Invalid XDG_DATA_HOME."
target="$data/plasma/shells/org.kde.plasma.desktop"
[[ ! -L "$target" ]] || die "The destination is a symbolic link and will not be changed."
if [[ ! -e "$target" ]]; then
    echo "No local Plasma shell is installed."
    exit 0
fi
[[ -d "$target" && -f "$target/.winterlock-fedora-managed" && ! -L "$target/.winterlock-fedora-managed" ]] || die "This shell is not managed by this script. Nothing was changed."
# Move outside the shell search path; old copy remains recoverable.
backup="$data/winterlock-fedora/backups"
mkdir -p -- "$backup"
slot=$(mktemp -d "$backup/removed.XXXXXXXX")
mv -T -- "$target" "$slot/org.kde.plasma.desktop"
printf 'WinterLock disabled. Backup: %s\n' "$slot"
echo "Please log out and back in (or reboot)."
echo "The global theme, widgets and desktop layout remain unchanged."
