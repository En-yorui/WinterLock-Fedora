#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Visual design inspired by WinterLock by Mithun A (Fizzy444).
# Fedora-compatible WinterLock visual adaptation; no changes to system files.
set -Eeuo pipefail
umask 077
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
usage() {
    cat <<'HELP'
Usage (without sudo):
  bash install-fedora.sh --preview [--repo PATH] [--video FILE]
  bash install-fedora.sh --install [--repo PATH] [--video FILE]
Default: --preview. The preview ends automatically after 30 seconds.
--repo: WinterLock Git checkout (default: the script directory).
--video: optional MP4 instead of the bundled video.
HELP
}
mode=preview
repo=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
video=
while (( $# )); do
    case "$1" in
        --preview) mode=preview; shift ;;
        --install) mode=install; shift ;;
        --repo) (( $# >= 2 )) || die "--repo requires a path"; repo=$2; shift 2 ;;
        --video) (( $# >= 2 )) || die "--video requires a path"; video=$2; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $1" ;;
    esac
done
(( EUID != 0 )) || die "Do not run this script with sudo or as root."
for cmd in rpm plasmashell python3 timeout cp mv mktemp; do
    command -v "$cmd" >/dev/null || die "Missing command: $cmd"
done
rpm -q qt6-qtmultimedia >/dev/null || die "Please run: sudo dnf install qt6-qtmultimedia"
rpm -q kscreenlocker >/dev/null || die "Please run: sudo dnf install kscreenlocker"
version=$(plasmashell --version) || die "Could not determine the Plasma version."
[[ "$version" =~ ^plasmashell[[:space:]]+6\. ]] || die "This script requires Plasma 6: $version"
printf 'Detected: %s\n' "$version"

data=${XDG_DATA_HOME:-"$HOME/.local/share"}
[[ "$data" = /* && "$data" != / ]] || die "Invalid XDG_DATA_HOME."
stock=/usr/share/plasma/shells/org.kde.plasma.desktop
parent="$data/plasma/shells"
target="$parent/org.kde.plasma.desktop"
[[ ! -e "$target" && ! -L "$target" ]] || die "A local Plasma shell already exists. Uninstall an earlier WinterLock installation first; existing customizations will not be overwritten."
[[ -f "$stock/metadata.json" && -d "$stock/contents/views" ]] || die "The original Fedora shell was not found."
[[ -f "$stock/contents/lockscreen/LockScreenUi.qml" && ! -L "$stock/contents/lockscreen/LockScreenUi.qml" && ! -L "$stock/contents/lockscreen" && ! -L "$stock/contents" ]] || die "Unexpected stock lock screen structure."
repo=$(cd -- "$repo" && pwd) || die "WinterLock directory not found."
assets="$repo/look-and-feel/io.github.fizzy444.winterlock/contents/lockscreen/assets"
font="$assets/fonts/Orbitron-VariableFont_wght.ttf"
[[ -n "$video" ]] || video="$assets/background.mp4"
[[ -s "$video" && -f "$video" ]] || die "Missing MP4: $video"
[[ -s "$font" && -f "$font" ]] || die "Missing Orbitron font: $font"
if command -v ffprobe >/dev/null; then
    ffprobe -v error -select_streams v:0 -show_entries stream=codec_name -of csv=p=0 "$video" | grep -q . || die "The MP4 contains no readable video stream."
fi

# Stage in the target filesystem for a non-clobbering atomic rename.
if [[ "$mode" == install ]]; then
    mkdir -p -- "$parent"
    stage=$(mktemp -d "$parent/.winterlock-stage.XXXXXXXX")
else
    stage=$(mktemp -d)
fi
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
package="$stage/plasma/shells/org.kde.plasma.desktop"
mkdir -p -- "$(dirname -- "$package")"
cp -a -- "$stock" "$package"
lock="$package/contents/lockscreen"
# New names; never replace Fedora's authentication files or assets.
for name in WinterLockFedoraVideo.qml WinterLockFedoraClock.qml winterlock-fedora-assets; do
    [[ ! -e "$lock/$name" && ! -L "$lock/$name" ]] || die "File name conflicts with Fedora: $name"
done
mkdir -- "$lock/winterlock-fedora-assets"
cp -- "$video" "$lock/winterlock-fedora-assets/background.mp4"
cp -- "$font" "$lock/winterlock-fedora-assets/Orbitron.ttf"

cat > "$lock/WinterLockFedoraVideo.qml" <<'QML'
import QtQuick
import QtMultimedia

Item {
    id: winterVideo
    property real dim: 0
    clip: true
    // Preserve the original wallpaper on playback/decoder errors.
    visible: player.hasVideo && player.error === MediaPlayer.NoError
             && player.playbackState === MediaPlayer.PlayingState
    MediaPlayer {
        id: player
        source: Qt.resolvedUrl("winterlock-fedora-assets/background.mp4")
        loops: MediaPlayer.Infinite
        videoOutput: output
        Component.onCompleted: play()
    }
    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
    }
    Rectangle {
        anchors.fill: parent
        color: "#06101d"
        opacity: 0.28 + 0.46 * Math.max(0, Math.min(1, winterVideo.dim))
    }
}
QML

cat > "$lock/WinterLockFedoraClock.qml" <<'QML'
import QtQuick

Item {
    id: winterClock
    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight
    property date now: new Date()
    FontLoader {
        id: orbitron
        source: Qt.resolvedUrl("winterlock-fedora-assets/Orbitron.ttf")
    }
    Timer {
        interval: 1000
        repeat: true
        running: winterClock.visible
        triggeredOnStart: true
        onTriggered: winterClock.now = new Date()
    }
    Column {
        id: column
        anchors.centerIn: parent
        spacing: 7
        Text {
            id: timeLabel
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(winterClock.now, "HH:mm")
            font.family: orbitron.status === FontLoader.Ready ? orbitron.name : "Noto Sans"
            font.pixelSize: 82
            font.weight: Font.Light
            font.letterSpacing: 5
            color: "#e9fbff"
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: timeLabel.implicitWidth * 0.55
            height: 1
            color: "#a8eaf8"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(winterClock.now, "dddd, d. MMMM").toUpperCase()
            font.family: orbitron.status === FontLoader.Ready ? orbitron.name : "Noto Sans"
            font.pixelSize: 12
            font.letterSpacing: 2
            font.weight: Font.DemiBold
            color: "#b8dce6"
        }
    }
}
QML

# Strictly target the two visual object declarations found in the KDE source.
# Leave all authentication logic, timers, keyboard controls and Fader states intact.
python3 - "$lock/LockScreenUi.qml" <<'PY'
from pathlib import Path
import re
import sys
p = Path(sys.argv[1])
s = p.read_text(encoding="utf-8")
fader = re.compile(r"(?m)^([ \t]*)WallpaperFader[ \t]*\{[ \t]*\n(?=[ \t]*anchors\.fill:[ \t]*parent\b)")
clock = re.compile(r"(?m)^([ \t]*)Clock[ \t]*\{[ \t]*\n(?=[ \t]*id:[ \t]*clock\b)")
if len(fader.findall(s)) != 1 or len(clock.findall(s)) != 1 or not re.search(r"property\s+Item\s+shadow\s*:\s*clockShadow\b", s):
    sys.exit("Error: Unrecognized lock screen QML structure. Nothing was installed.")
# Loader isolates a QtMultimedia import failure; original KDE wallpaper remains.
def insert(m):
    indent = m.group(1)
    return m.group(0) + "\n".join(indent + "    " + line for line in [
        "id: winterLockFedoraFader",
        "Loader {",
        "    anchors.fill: parent",
        "    z: 10",
        '    source: "WinterLockFedoraVideo.qml"',
        "    onLoaded: item.dim = Qt.binding(() => winterLockFedoraFader.factor)",
        "}",
    ]) + "\n"
s = fader.sub(insert, s)
s = clock.sub(lambda m: m.group(1) + "WinterLockFedoraClock {\n", s)
p.write_text(s, encoding="utf-8")
PY

# Store a dedicated marker/version. The upstream uninstaller must not be used
# for this adaptation; it does not recognize our marker.
printf '%s\n' "$version" > "$package/.winterlock-fedora-managed"

if [[ "$mode" == preview ]]; then
    greeter=$(rpm -ql kscreenlocker | awk '/\/kscreenlocker_greet$/ && !seen++ {print}')
    [[ -n "$greeter" && -x "$greeter" ]] || die "kscreenlocker_greet not found."
    printf '\nPreview for 30 seconds. This is not a real lock screen. Do not enter your password!\n'
    printf 'Move the mouse to see the password field. Do NOT install if there are errors.\n'
    # Keep normal wallpapers and shared resources discoverable but use staged shell first.
    set +e
    XDG_DATA_HOME="$stage" XDG_DATA_DIRS="$data:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" \
        timeout --foreground --kill-after=3s 30s "$greeter" --testing --shell org.kde.plasma.desktop
    result=$?
    set -e
    case "$result" in
        0|124) printf '\nPreview ended. Nothing was installed. Check the visual result and terminal for errors.\n' ;;
        *) die "Preview failed (status $result). Do not install." ;;
    esac
    exit 0
fi

printf '\nContinue only if the video, clock and password field worked in the preview.\n'
printf 'A local copy of your current Fedora shell will be installed.\n'
printf 'Please uninstall this adaptation before each Plasma update.\n'
read -r -p "Confirm installation (YES): " answer || die "Cancelled."
[[ "$answer" == YES ]] || die "Cancelled."
# No overwrite even if another installation appeared since the initial check.
mv -T -n -- "$package" "$target"
[[ ! -e "$package" && -f "$target/.winterlock-fedora-managed" ]] || die "The destination already exists; nothing was overwritten."
printf '\nInstalled. Log out and back in before testing.\n'
printf 'Desktop configuration and global theme were not changed.\n'
printf 'To undo: run uninstall-fedora.sh with bash, then log out and back in.\n'
