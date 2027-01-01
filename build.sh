#!/usr/bin/env bash
set -euo pipefail
cd /build
test ! -e profile && test ! -e work && test ! -e out
pacman -Syu --noconfirm --needed archlinux-keyring archiso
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
PKGS
awk 'NF && !/^#/ && !seen[$0]++' "$p/packages.x86_64" > "$p/packages.clean"
mv "$p/packages.clean" "$p/packages.x86_64"
mkdir -p "$root/etc/sysusers.d" "$root/etc/tmpfiles.d" "$root/etc/lightdm/lightdm.conf.d" "$root/etc/systemd/system/multi-user.target.wants" "$root/etc/systemd/system/graphical.target.wants" "$root/usr/local/bin" "$root/usr/share/xsessions" "$root/etc/sudoers.d"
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
  if pgrep -u workshop -x icewm >/dev/null && systemctl is-active --quiet NetworkManager; then
    { echo WORKSHOP_LIVE_OK; free -m; } > /dev/ttyS0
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
sed -i "s/^iso_name=.*/iso_name='workshop-live'/" "$p/profiledef.sh"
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
