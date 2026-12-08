#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Original visual design by Mithun A (Fizzy444).
# Experimental Fedora Plasma Login Manager wallpaper; no authentication changes.
set -Eeuo pipefail
umask 077
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }
usage() {
    cat <<'HELP'
Usage (run as your regular user):
  bash install-login-fedora.sh --preview --repo PATH
  bash install-login-fedora.sh --install --repo PATH
Optional: --video /path/to/background.mp4
Default: --preview (no changes to system settings; closes after 30 seconds).
--install requires confirmation and sudo for system-wide wallpaper files only.
HELP
}
mode=preview
repo="$HOME/Downloads/plasma-winterlock"
video=""
while (($#)); do
    case "$1" in
        --preview) mode=preview; shift ;;
        --install) mode=install; shift ;;
        --repo) (($# >= 2)) || die "--repo requires a path"; repo=$2; shift 2 ;;
        --video) (($# >= 2)) || die "--video requires a path"; video=$2; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) die "Unknown option: $1" ;;
    esac
done
(( EUID != 0 )) || die "Run without sudo; the installer requests elevated permissions only when needed."
for cmd in rpm systemctl mktemp timeout; do
    command -v "$cmd" >/dev/null || die "Missing command: $cmd"
done
rpm -q plasma-login-manager qt6-qtmultimedia >/dev/null || die "Install plasma-login-manager and qt6-qtmultimedia first."
systemctl is-active --quiet plasmalogin.service || die "Plasma Login Manager is not active."
version=$(rpm -q --qf '%{VERSION}' plasma-login-manager)
[[ "$version" == 6.8.* ]] || die "This experimental package targets PLM 6.8.x, found $version."
printf 'Detected Plasma Login Manager %s\n' "$version"
assets="$repo/look-and-feel/io.github.fizzy444.winterlock/contents/lockscreen/assets"
font="$assets/fonts/Orbitron-VariableFont_wght.ttf"
[[ -n "$video" ]] || video="$assets/background.mp4"
[[ -s "$video" && -f "$video" ]] || die "Missing MP4: $video"
[[ -s "$font" && -f "$font" ]] || die "Missing font: $font"
stage=$(mktemp -d)
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
id="io.github.enyorui.winterlock.login"
package="$stage/$id"
mkdir -p "$package/contents/ui" "$package/contents/config"
cp -- "$video" "$package/contents/ui/background.mp4"
cp -- "$font" "$package/contents/ui/Orbitron.ttf"
if command -v ffmpeg >/dev/null; then
    ffmpeg -nostdin -v error -y -i "$video" -map 0:v:0 -frames:v 1 "$package/contents/ui/poster.jpg" || true
fi
cat > "$package/metadata.json" <<'JSON'
{
  "KPackageStructure": "Plasma/Wallpaper",
  "KPlugin": {
    "Id": "io.github.enyorui.winterlock.login",
    "Name": "WinterLock Fedora Login",
    "Description": "Animated winter wallpaper for Plasma Login Manager",
    "Version": "0.1-test",
    "License": "GPL-2.0-or-later",
    "Icon": "preferences-desktop-wallpaper"
  },
  "X-KDE-ParentApp": "org.kde.plasmashell"
}
JSON
cat > "$package/contents/config/main.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<kcfg xmlns="http://www.kde.org/standards/kcfg/1.0">
    <group name="General"/>
</kcfg>
XML
cat > "$package/contents/ui/main.qml" <<'QML'
// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtMultimedia

Item {
    id: root
    // PLM supplies these two properties when it loads the wallpaper.
    property var configuration
    property string pluginName: "io.github.enyorui.winterlock.login"
    property date now: new Date()
    clip: true

    Rectangle { anchors.fill: parent; color: "#14232f" }
    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl("poster.jpg")
        fillMode: Image.PreserveAspectCrop
        visible: status === Image.Ready
    }
    MediaPlayer {
        id: player
        source: Qt.resolvedUrl("background.mp4")
        videoOutput: output
        loops: MediaPlayer.Infinite
        Component.onCompleted: play()
        onErrorOccurred: (error, errorString) => console.warn("WinterLock video:", errorString)
    }
    VideoOutput {
        id: output
        anchors.fill: parent
        fillMode: VideoOutput.PreserveAspectCrop
        visible: player.hasVideo && player.error === MediaPlayer.NoError
                 && player.playbackState === MediaPlayer.PlayingState
    }
    Rectangle { anchors.fill: parent; color: "#071522"; opacity: 0.26 }
    FontLoader { id: orbitron; source: Qt.resolvedUrl("Orbitron.ttf") }
    Timer {
        interval: 1000; repeat: true; running: root.visible
        triggeredOnStart: true
        onTriggered: root.now = new Date()
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.115
        spacing: Math.max(5, root.height * 0.006)
        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            font.family: orbitron.status === FontLoader.Ready ? orbitron.name : "Noto Sans"
            font.pixelSize: Math.max(28, Math.min(root.width * 0.09, root.height * 0.084))
            font.weight: Font.Light
            font.letterSpacing: 3
            color: "#e9fbff"
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: clock.implicitWidth * 0.55; height: 1; color: "#a8eaf8"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd, d. MMMM").toUpperCase()
            font.family: clock.font.family
            font.pixelSize: Math.max(12, root.height * 0.014)
            font.letterSpacing: 1
            color: "#c6e8f1"
        }
    }
}
QML

if [[ "$mode" == preview ]]; then
    qml=$(command -v qml-qt6 || true)
    [[ -n "$qml" ]] || die "Install the Qt 6 preview runner: sudo dnf install qt6-qtdeclarative-devel"
    # Load exactly the same wallpaper component used in the final package.
    cat > "$package/contents/ui/preview.qml" <<'QML'
import QtQuick
import QtQuick.Window

Window {
    id: window
    visible: true
    visibility: Window.FullScreen
    color: "#14232f"
    title: "WinterLock Login wallpaper preview — Esc to close"
    Loader { anchors.fill: parent; source: Qt.resolvedUrl("main.qml") }
    Item { anchors.fill: parent; focus: true; Keys.onEscapePressed: window.close() }
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 24
        width: hint.implicitWidth + 30; height: hint.implicitHeight + 18
        radius: 8; color: "#b0202933"
        Text { id: hint; anchors.centerIn: parent; color: "white"
            text: "WALLPAPER PREVIEW • NOT A LOGIN SCREEN • Esc to close"
            font.pixelSize: 14
        }
    }
}
QML
    printf 'Preview runs for 30 seconds. No system files are changed.\n'
    set +e
    timeout --foreground --kill-after=3s 30s "$qml" "$package/contents/ui/preview.qml"
    rc=$?
    set -e
    [[ "$rc" == 0 || "$rc" == 124 ]] || die "Qt preview failed (exit $rc)."
    exit 0
fi

# Explicit opt-in to system-wide installation, only after the user tested the preview.
command -v sudo >/dev/null || die "sudo is required for system-wide wallpaper installation."
command -v kreadconfig6 >/dev/null || die "kreadconfig6 is required."
[[ -d /usr/share/plasma/wallpapers ]] || die "System wallpaper directory not found."
getent passwd plasmalogin >/dev/null || die "The plasmalogin system account was not found."
target="/usr/share/plasma/wallpapers/$id"
config_dir="/etc/plasmalogin.conf.d"
config="$config_dir/99-winterlock-fedora-login.conf"
[[ ! -e "$target" && ! -L "$target" && ! -e "$config" && ! -L "$config" ]] || die "Existing installation or path conflict; uninstall first."
printf '\nThis adds a wallpaper plugin and a separate PLM config file.\n'
printf 'No PAM, password UI, desktop shell or service definitions will be changed.\n'
printf 'Preview must have worked; actual PLM integration remains experimental.\n'
read -r -p 'Type YES to install for the next login: ' answer
[[ "$answer" == YES ]] || die "Cancelled."
sudo -v
# Refuse to silently override preexisting explicit settings. Vendor defaults are OK.
shopt -s nullglob
for file in /etc/plasmalogin.conf /etc/plasmalogin.conf.d/*; do
    sudo test -f "$file" || continue
    for key in WallpaperPluginId ShowClock; do
        existing=$(sudo kreadconfig6 --file "$file" --group Greeter --key "$key" --default '__WINTERLOCK_UNSET__')
        [[ "$existing" == '__WINTERLOCK_UNSET__' ]] || die "Existing Greeter/$key setting in $file. Change it only after review; nothing installed."
    done
done
sudo install -d -m 0755 "$config_dir"
# Stage root-owned files and never overwrite existing package or config.
rootstage=$(sudo mktemp -d /usr/share/plasma/wallpapers/.winterlock-login.XXXXXXXX)
confstage=$(sudo mktemp "$config_dir/.winterlock-login.XXXXXXXX")
cleanup() {
    if [[ -n "${rootstage:-}" ]]; then sudo rm -rf -- "$rootstage"; fi
    if [[ -n "${confstage:-}" ]]; then sudo rm -f -- "$confstage"; fi
    rm -rf -- "$stage"
}
trap cleanup EXIT
sudo chmod 0755 "$rootstage"
sudo install -d -m 0755 "$rootstage/contents/ui" "$rootstage/contents/config"
sudo install -m 0644 "$package/metadata.json" "$rootstage/metadata.json"
sudo install -m 0644 "$package/contents/config/main.xml" "$rootstage/contents/config/main.xml"
for file in main.qml background.mp4 Orbitron.ttf poster.jpg; do
    [[ ! -f "$package/contents/ui/$file" ]] || sudo install -m 0644 "$package/contents/ui/$file" "$rootstage/contents/ui/$file"
done
printf 'WinterLock Fedora login test v0.1\n' > "$stage/marker"
sudo install -m 0644 "$stage/marker" "$rootstage/.winterlock-login-managed"
cat > "$stage/greeter.conf" <<CONF
# Managed by WinterLock Fedora Login
[Greeter]
WallpaperPluginId=$id
ShowClock=false
CONF
sudo install -m 0644 "$stage/greeter.conf" "$confstage"
sudo mv -T -n -- "$rootstage" "$target"
sudo test ! -e "$rootstage" || die "Wallpaper destination exists; did not overwrite."
rootstage=""
if ! sudo mv -T -n -- "$confstage" "$config" || sudo test -e "$confstage"; then
    die "Config was not installed; the wallpaper remains inactive. Run uninstall-login-fedora.sh to remove it."
fi
confstage=""
if command -v restorecon >/dev/null; then
    sudo restorecon -RF "$target" "$config"
fi
printf '\nInstalled. Do not restart the display manager inside your session.\n'
printf 'Save your work and reboot when ready. If needed, use Ctrl+Alt+F3 and run the uninstaller.\n'
