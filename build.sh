#!/usr/bin/env bash
set -euo pipefail
cd /build
test ! -e profile && test ! -e work && test ! -e out
pacman -Syu --noconfirm --needed archlinux-keyring archiso unzip curl
cp -a /usr/share/archiso/configs/releng profile
p=profile
root="$p/airootfs"
# The prebuilt broadcom-wl package has been replaced by the DKMS version.
sed -i '/^broadcom-wl$/d' "$p/packages.x86_64"
cat >> "$p/packages.x86_64" <<'PKGS'
linux-headers
broadcom-wl-dkms
gcc
make
dkms
xorg-server
xf86-input-libinput
mesa
libva-intel-driver
libva-utils
icewm
lightdm
lightdm-gtk-greeter
networkmanager
network-manager-applet
wpa_supplicant
mate-polkit
pcmanfm
gvfs
udisks2
firefox
geany
xterm
ttf-dejavu
pipewire
pipewire-audio
pipewire-pulse
wireplumber
alsa-utils
usbutils
pciutils
sudo
libreoffice-still
libreoffice-still-ru
libreoffice-still-uk
ttf-liberation
arduino-cli
adwaita-icon-theme
libsecret
libnotify
libxss
libxkbfile
polkit
xorg-xprop
xorg-xrandr
arandr
git
python
picocom
pavucontrol
xarchiver
7zip
zip
unzip
xfce4-screenshooter
xdotool
tk
kicad
kicad-library
openscad
openttd
openttd-opengfx
dosbox
PKGS
awk 'NF && !/^#/ && !seen[$0]++' "$p/packages.x86_64" > "$p/packages.clean"
mv "$p/packages.clean" "$p/packages.x86_64"
ln -sfn /usr/share/zoneinfo/Europe/Kyiv "$root/etc/localtime"
mkdir -p "$root/etc/sysusers.d" "$root/etc/tmpfiles.d" "$root/etc/lightdm/lightdm.conf.d" "$root/etc/systemd/system/multi-user.target.wants" "$root/etc/systemd/system/graphical.target.wants" "$root/usr/local/bin" "$root/usr/share/xsessions" "$root/etc/sudoers.d"
# Install the vendor-published Arduino IDE archive, checking its release digest.
mkdir -p "$root/opt" "$root/usr/share/applications"
curl --fail --location --retry 3 --output /tmp/workshop-arduino.zip 'https://github.com/arduino/arduino-ide/releases/download/2.3.11/arduino-ide_2.3.11_Linux_64bit.zip'
printf '%s  %s\n' '1e009f3c720092e6fae4e71809e0b755058e8c5d59eac7548b288d4f42b5e9b1' '/tmp/workshop-arduino.zip' | sha256sum -c -
unzip -q /tmp/workshop-arduino.zip -d "$root/opt"
mapfile -t ide_candidates < <(find "$root/opt" -type f -name arduino-ide)
test "${#ide_candidates[@]}" -eq 1
ide_dir="$(dirname "${ide_candidates[0]}")"
if [[ "$ide_dir" != "$root/opt/arduino-ide" ]]; then mv "$ide_dir" "$root/opt/arduino-ide"; fi
chmod 755 "$root/opt/arduino-ide/arduino-ide"
test -x "$root/opt/arduino-ide/arduino-ide"
while IFS= read -r -d '' executable; do
  relative="${executable#"$root"}"
  printf 'file_permissions+=( ["%s"]="0:0:755" )\n' "$relative" >> "$p/profiledef.sh"
done < <(find "$root/opt/arduino-ide" -type f -perm /111 -print0)
if test -f "$root/opt/arduino-ide/chrome-sandbox"; then
  # The verified Chromium helper uses its normal setuid sandbox mode.
  printf '%s\n' 'file_permissions+=( ["/opt/arduino-ide/chrome-sandbox"]="0:0:4755" )' >> "$p/profiledef.sh"
fi
cat > "$root/usr/share/applications/workshop-arduino.desktop" <<'IDE'
[Desktop Entry]
Name=Arduino IDE
Comment=Official Arduino IDE 2.3.11
Exec=/opt/arduino-ide/arduino-ide %F
Icon=applications-development
Terminal=false
Type=Application
Categories=Development;IDE;
IDE
mkdir -p "$root/usr/local/share/workshop"
install -m 644 /build/inventory.py "$root/usr/local/share/workshop/inventory.py"
cat > "$root/usr/share/applications/workshop-components.desktop" <<'INV'
[Desktop Entry]
Name=Component inventory
Comment=Manage parts, quantities and storage bins
Exec=/usr/bin/python /usr/local/share/workshop/inventory.py
Icon=accessories-calculator
Terminal=false
Type=Application
Categories=Utility;Electronics;
INV
cat > "$root/usr/local/share/workshop/games.html" <<'GAMES'
<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Workshop Games</title><style>
body{background:#142235;color:#e6edf7;font:18px system-ui,sans-serif;max-width:800px;margin:50px auto;padding:20px}a{color:#8ec9ff}li{margin:18px 0}code{color:#a0e6c3}
</style></head><body><h1>Games</h1><p>OpenTTD and DOSBox are included. Other games are optional: install them after installing Arch to persistent storage; large package installs and upgrades in a 4 GB Live session can run out of memory and vanish at reboot.</p>
<ul><li><a href="https://archlinux.org/packages/extra/x86_64/freeciv-gtk3/">Freeciv</a> — turn-based civilization strategy</li>
<li><a href="https://archlinux.org/packages/extra/x86_64/supertuxkart/">SuperTuxKart</a> — racing (low graphics settings)</li>
<li><a href="https://archlinux.org/packages/extra/x86_64/hedgewars/">Hedgewars</a> — Worms-like game</li>
<li><a href="https://archlinux.org/packages/extra/x86_64/wesnoth/">Battle for Wesnoth</a> — turn-based strategy</li>
<li><a href="https://archlinux.org/packages/extra/x86_64/luanti/">Luanti</a> — block sandbox; choose a game from its content manager</li>
<li><a href="https://wiki.archlinux.org/title/Doom">Doom source ports</a> — use legally obtained game data or Freedoom</li></ul>
<p>On a persistent Arch installation, use full system upgrades with package installs, e.g. <code>sudo pacman -Syu --needed hedgewars</code>. Do not perform partial upgrades.</p></body></html>
GAMES
# Seed the desktop and lightweight theme for the live user.
defaults="$root/usr/share/workshop-defaults"
mkdir -p "$defaults/.config/icewm/themes/workshop-dark" "$defaults/.config/pcmanfm/default" "$defaults/.config/gtk-3.0"
cat > "$defaults/.config/user-dirs.dirs" <<'DIRS'
XDG_DESKTOP_DIR="$HOME/Desktop"
XDG_DOCUMENTS_DIR="$HOME/Documents"
XDG_DOWNLOAD_DIR="$HOME/Downloads"
XDG_TEMPLATES_DIR="$HOME/Templates"
DIRS
cat > "$defaults/.config/gtk-3.0/settings.ini" <<'GTK'
[Settings]
gtk-theme-name=Adwaita
gtk-application-prefer-dark-theme=true
gtk-icon-theme-name=Adwaita
gtk-font-name=DejaVu Sans 10
GTK
cat > "$defaults/.config/pcmanfm/default/pcmanfm.conf" <<'FM'
[config]
[volume]
mount_on_startup=0
mount_removable=0
autorun=0
[desktop]
wallpaper_mode=color
desktop_bg=#142235
desktop_fg=#f4f7fc
desktop_shadow=#101723
desktop_font=DejaVu Sans 11
show_wm_menu=0
show_documents=1
show_trash=1
show_mounts=0
[ui]
win_width=900
win_height=580
side_pane_mode=places;
FM
cat > "$defaults/.config/icewm/theme" <<'THEME'
Theme="workshop-dark/default.theme"
THEME
cat > "$defaults/.config/icewm/preferences" <<'PREF'
ShowTaskBar=1
TaskBarShowClock=1
TaskBarShowWorkspaces=0
TaskBarShowMailboxStatus=0
TaskBarShowCPUStatus=0
TaskBarShowMEMStatus=0
TaskBarShowNetStatus=0
TaskBarShowAPMStatus=1
TaskBarShowAPMTime=1
TaskBarShowAPMGraph=0
TaskBarShowWindowListMenu=0
TaskBarShowShowDesktopButton=1
TaskBarEnableSystemTray=1
ShowAddressBar=0
TimeFormat="%H:%M"
DateFormat="%A, %d %B %Y"
PREF
cat > "$defaults/.config/icewm/themes/workshop-dark/default.theme" <<'ICE'
ThemeDescription="Workshop Dark"
Look="gtk2"
BorderSizeX=3
BorderSizeY=3
TitleBarHeight=26
SmallIconSize=24
MenuIconSize=20
TrayIconMaxHeight=26
TrayDrawBevel=0
TaskBarClockLeds=0
TitleFontNameXft="DejaVu Sans:size=10:bold"
NormalTaskBarFontNameXft="DejaVu Sans:size=10"
ActiveTaskBarFontNameXft="DejaVu Sans:size=10:bold"
MenuFontNameXft="DejaVu Sans:size=10"
ClockFontNameXft="DejaVu Sans:size=11"
ColorDialog="#202c3c"
ColorDefaultTaskBar="#192536"
ColorNormalTaskBarApp="#233349"
ColorNormalTaskBarAppText="#e6edf7"
ColorActiveTaskBarApp="#2b527c"
ColorActiveTaskBarAppText="#ffffff"
ColorMinimizedTaskBarApp="#1a293b"
ColorMinimizedTaskBarAppText="#9baec4"
ColorInvisibleTaskBarApp="#192536"
ColorInvisibleTaskBarAppText="#8d9fb5"
ColorNormalButton="#27374b"
ColorNormalButtonText="#e6edf7"
ColorActiveButton="#385e88"
ColorActiveButtonText="#ffffff"
ColorToolButton="#192536"
ColorToolButtonText="#e6edf7"
ColorNormalMenu="#233349"
ColorNormalMenuItemText="#e6edf7"
ColorActiveMenuItem="#335c87"
ColorActiveMenuItemText="#ffffff"
ColorDisabledMenuItemText="#8092a6"
ColorNormalTitleBar="#25354a"
ColorNormalTitleBarText="#adbbca"
ColorActiveTitleBar="#33577c"
ColorActiveTitleBarText="#ffffff"
ColorActiveBorder="#33577c"
ColorNormalBorder="#25354a"
ColorNormalTitleButton="#25354a"
ColorNormalTitleButtonText="#ffffff"
ColorClock="#192536"
ColorClockText="#e6edf7"
ColorApm="#192536"
ColorApmText="#e6edf7"
ColorToolTip="#233349"
ColorToolTipText="#ffffff"
DesktopBackgroundColor="#142235"
ICE
cat > "$defaults/.config/icewm/toolbar" <<'BAR'
prog "Files" folder pcmanfm
prog "Firefox" firefox firefox
prog "Editor" accessories-text-editor geany
prog "Office" x-office-document libreoffice
prog "Arduino" applications-development /opt/arduino-ide/arduino-ide
prog "Terminal" utilities-terminal xterm
BAR
cat > "$defaults/.config/icewm/menu" <<'MENU'
prog "Files" folder pcmanfm
prog "Firefox" firefox firefox
prog "Text editor" accessories-text-editor geany
menu "Office" x-office-document {
    prog "Writer" x-office-document libreoffice --writer
    prog "Calc" x-office-spreadsheet libreoffice --calc
    prog "Impress" x-office-presentation libreoffice --impress
}
menu "Electronics" applications-development {
    prog "Arduino IDE" applications-development /opt/arduino-ide/arduino-ide
    prog "Arduino CLI" utilities-terminal xterm -e sh -c 'arduino-cli version; exec bash'
    prog "KiCad" applications-engineering kicad
    prog "OpenSCAD" openscad openscad
    prog "Component inventory" accessories-calculator /usr/bin/python /usr/local/share/workshop/inventory.py
}
menu "Games" applications-games {
    prog "OpenTTD" openttd openttd
    prog "DOSBox" applications-games dosbox
    prog "More games" applications-games firefox file:///usr/local/share/workshop/games.html
}
menu "Tools and settings" preferences-system {
    prog "Display layout" video-display arandr
    prog "Sound" multimedia-volume-control pavucontrol
    prog "Archive manager" package-x-generic xarchiver
    prog "Screenshot" camera-photo xfce4-screenshooter
}
prog "Terminal" utilities-terminal xterm
separator
menuprog "All Applications" applications-other icewm-menu-fdo
MENU
cat > "$root/etc/sysusers.d/workshop.conf" <<'USER'
g autologin -
u workshop 1000 "Workshop live user" /home/workshop /bin/bash
m workshop autologin
m workshop uucp
USER
cat > "$root/etc/tmpfiles.d/workshop.conf" <<'HOME'
d /home/workshop 0750 workshop workshop -
HOME
cat > "$root/etc/lightdm/lightdm.conf.d/50-workshop.conf" <<'LIGHTDM'
[Seat:*]
greeter-session=lightdm-gtk-greeter
user-session=workshop
autologin-user=workshop
autologin-user-timeout=0
autologin-session=workshop
LIGHTDM
cat > "$root/usr/share/xsessions/workshop.desktop" <<'SESSION'
[Desktop Entry]
Name=Workshop IceWM
Comment=Lightweight workshop desktop
Exec=/usr/local/bin/workshop-session
Type=Application
DesktopNames=ICEWM
SESSION
cat > "$root/usr/local/bin/workshop-session" <<'DESKTOP'
#!/bin/sh
export XDG_CURRENT_DESKTOP=ICEWM
mkdir -p "$HOME/Desktop" "$HOME/Documents" "$HOME/Downloads" "$HOME/Projects" "$HOME/Templates"
if [ ! -e "$HOME/.workshop-v2-ready" ]; then
    cp -rn /usr/share/workshop-defaults/. "$HOME/"
    [ -e "$HOME/Templates/Text file.txt" ] || touch "$HOME/Templates/Text file.txt"
    [ -e "$HOME/Desktop/Projects" ] || ln -s ../Projects "$HOME/Desktop/Projects"
    touch "$HOME/.workshop-v2-ready"
fi
pcmanfm --desktop &
nm-applet --indicator &
/usr/lib/mate-polkit/polkit-mate-authentication-agent-1 &
exec icewm-session
DESKTOP
echo "workshop ALL=(ALL:ALL) NOPASSWD: ALL" > "$root/etc/sudoers.d/50-workshop"
# Avoid competing network backends and remote logins in the live image.
find "$root/etc/systemd/system" -type l \( -name iwd.service -o -name systemd-networkd.service -o -name systemd-networkd.socket -o -name sshd.service -o -name sshd.socket -o -name reflector.service \) -delete
ln -sfn /usr/lib/systemd/system/NetworkManager.service "$root/etc/systemd/system/multi-user.target.wants/NetworkManager.service"
ln -sfn /usr/lib/systemd/system/lightdm.service "$root/etc/systemd/system/display-manager.service"
ln -sfn /usr/lib/systemd/system/graphical.target "$root/etc/systemd/system/default.target"
# Mask the remote daemon, independent of upstream profile package selections.
ln -sfn /dev/null "$root/etc/systemd/system/sshd.service"
# VM-only boot witness: it records the actual running desktop, not just the kernel.
cat > "$root/usr/local/bin/workshop-boot-check" <<'CHECK'
#!/bin/sh
for i in $(seq 1 150); do
  if pgrep -u workshop -x icewm >/dev/null && pgrep -u workshop -x pcmanfm >/dev/null && systemctl is-active --quiet NetworkManager; then
    test -d /home/workshop/Desktop && test -d /home/workshop/Projects || exit 1
    runuser -u workshop -- sh -ec 'mkdir /home/workshop/Desktop/.workshop-test; touch /home/workshop/Desktop/.workshop-test/file.txt; test -f /home/workshop/Desktop/.workshop-test/file.txt; rm /home/workshop/Desktop/.workshop-test/file.txt; rmdir /home/workshop/Desktop/.workshop-test' || exit 1
    runuser -u workshop -- libreoffice --headless --version > /tmp/workshop-office-version || exit 1
    runuser -u workshop -- arduino-cli version > /tmp/workshop-cli-version || exit 1
    test -x /opt/arduino-ide/arduino-ide || exit 1
    test -x /usr/bin/arandr || exit 1
    runuser -u workshop -- python /usr/local/share/workshop/inventory.py --self-test > /tmp/workshop-inventory-test || exit 1
    runuser -u workshop -- kicad-cli version > /tmp/workshop-kicad-version || exit 1
    test -x /usr/bin/openttd && test -x /usr/bin/dosbox || exit 1
    runuser -u workshop -- openscad --version > /tmp/workshop-openscad-version 2>&1 || exit 1
    printf "cube([10,10,10]);\n" > /tmp/workshop-test.scad
    runuser -u workshop -- env QT_QPA_PLATFORM=offscreen openscad -o /tmp/workshop-test.stl /tmp/workshop-test.scad > /tmp/workshop-openscad-test 2>&1 || exit 1
    test -s /tmp/workshop-test.stl || exit 1
    ldd /opt/arduino-ide/arduino-ide > /tmp/workshop-ide-libs || exit 1
    if grep -q 'not found' /tmp/workshop-ide-libs; then exit 1; fi
    { echo WORKSHOP_LIVE_OK; free -m; cat /tmp/workshop-office-version /tmp/workshop-cli-version /tmp/workshop-inventory-test /tmp/workshop-kicad-version /tmp/workshop-openscad-version; } > /dev/ttyS0
    exit 0
  fi
  sleep 2
done
exit 1
CHECK
cat > "$root/etc/systemd/system/workshop-boot-check.service" <<'UNIT'
[Unit]
Description=Workshop VM desktop smoke test
ConditionVirtualization=vm
After=display-manager.service NetworkManager.service
[Service]
Type=oneshot
ExecStart=/usr/local/bin/workshop-boot-check
TimeoutStartSec=320
[Install]
WantedBy=graphical.target
UNIT
ln -sfn ../workshop-boot-check.service "$root/etc/systemd/system/graphical.target.wants/workshop-boot-check.service"
chmod 755 "$root/usr/local/bin/workshop-session" "$root/usr/local/bin/workshop-boot-check"
chmod 440 "$root/etc/sudoers.d/50-workshop"
sed -i "s/^iso_name=.*/iso_name='workshop-live-v2'/" "$p/profiledef.sh"
cat >> "$p/profiledef.sh" <<'PERMS'
file_permissions+=( ["/usr/local/bin/workshop-session"]="0:0:755" ["/usr/local/bin/workshop-boot-check"]="0:0:755" ["/etc/sudoers.d/50-workshop"]="0:0:440" )
PERMS
bash -n "$p/profiledef.sh"
mkarchiso -v -w /build/work -o /build/out /build/profile
# Fail if the kernel module is missing, even if archiso reported success.
find /build/work/x86_64/airootfs/usr/lib/modules -type f -name 'wl.ko*' -print -quit | grep -q .
test "$(find /build/out -maxdepth 1 -name '*.iso' | wc -l)" -eq 1
cd /build/out
sha256sum ./*.iso > SHA256SUMS
cat SHA256SUMS
ls -lh
