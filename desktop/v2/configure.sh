#!/bin/bash
# Initial setup only. Invoked by desktop/setup.sh in a fresh root.
set -eu
v=$(cd "$(dirname "$0")" && pwd)
cd "$v"
test -f /etc/x2-debian
test ! -e /usr/local/lib/x2-adreno
k=$(cat kernel.release)
[[ "$k" =~ ^[0-9][a-zA-Z0-9._+-]+$ ]]
for f in picom nmcli iw; do command -v "$f"; done
test -f /usr/lib/aarch64-linux-gnu/xfce4/panel/plugins/libgenmon.so
(cd gpu; sha256sum -c --quiet ../gpu.sha256)
for f in usr/lib/firmware/qcom/{a530_pfp.fw,a530_pm4.fw,a530v3_gpmu.fw2,msm8996/leeco-x2/a530_zap.mbn}; do install -Dm644 "gpu/$f" "/$f"; done
install -m755 gpu/usr/local/bin/x2-* /usr/local/bin/
install -m755 x2-{wifi,reconnect,battery} /usr/local/bin/
install -m644 x2-wifi.desktop /usr/local/share/applications/
install -m644 x2-reconnect.desktop /etc/xdg/autostart/
install -m644 45-x2-wifi.rules /etc/polkit-1/rules.d/
install -Dm644 x2_fg.ko "/usr/local/lib/x2-battery/$k/x2_fg.ko"
install -m644 x2-{smp,battery}.service /etc/systemd/system/
a=/usr/local/lib/x2-adreno
install -Dm755 session "$a/session"
install -Dm644 30-adreno.conf /etc/systemd/system/x2-desktop.service.d/30-adreno.conf
sed -e 's/"AccelMethod" "none"/"AccelMethod" "glamor"/' -e '/"ShadowFB"/d' -e '/"kmsdev"/a\ Option "PageFlip" "false"' /etc/X11/xorg.conf.d/20-x2.conf >"$a/20-x2.conf"
sed 's/ LIBGL_ALWAYS_SOFTWARE=1 / /' /usr/local/sbin/x2-client >"$a/x2-client"
chmod 755 "$a/x2-client"
c=/home/x2/.config
install -m644 -o x2 -g x2 picom.desktop "$c/autostart/"
install -d -o x2 -g x2 "$c/xfce4/panel"
install -m644 -o x2 -g x2 genmon-8.rc "$c/xfce4/panel/"
panel="$c/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
sed -i 's@<value type="int" value="7"/>@<value type="int" value="8"/>&@; /<property name="plugin-7"/i\  <property name="plugin-8" type="string" value="genmon"/>' "$panel"
chown x2:x2 "$panel"
systemctl --root=/ enable x2-smp x2-battery x2-desktop NetworkManager systemd-timesyncd wpa_supplicant
systemctl --root=/ disable NetworkManager-wait-online
