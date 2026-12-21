#!/bin/bash
set -eu
grep -qx X2_DESKTOP_DONE /var/log/x2-desktop-install.log
if id x2 >/dev/null 2>&1 || [ -e /home/x2 ] || [ -e /etc/systemd/system/x2-desktop.service ] || [ -e /etc/X11/xorg.conf.d/20-x2.conf ]; then echo "Existing setup detected; inspect before merging." >&2; exit 2; fi
if ! id x2 >/dev/null 2>&1; then
 useradd -m -s /bin/bash -c 'Le Max 2' x2
fi
test "$(getent passwd x2|cut -d: -f6)" = /home/x2
src=$(cd "$(dirname "$0")" && pwd)
cd /home/x2
d=.config/xfce4/xfconf/xfce-perchannel-xml
mkdir -p "$d" .config/autostart .config/xfce4/terminal Desktop /etc/X11/xorg.conf.d
sed -e 's/WindowScalingFactor" type="int" value="1"/WindowScalingFactor" type="int" value="2"/' -e 's/Sans 10/Sans 14/g;s/Monospace 10/Monospace 13/g;s/value="Xfce"/value="Adwaita"/;s/value="Tango"/value="Adwaita"/;s/Threshold" type="int" value="8"/Threshold" type="int" value="18"/' /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml >"$d/xsettings.xml"
cat >"$d/xfwm4.xml" <<'XML'
<channel name="xfwm4" version="1.0">
 <property name="general" type="empty">
  <property name="use_compositing" type="bool" value="false"/>
  <property name="title_font" type="string" value="Sans Bold 14"/>
  <property name="workspace_count" type="int" value="1"/>
  <property name="theme" type="string" value="Default-hdpi"/>
 </property>
</channel>
XML
cat >"$d/thunar.xml" <<'XML'
<channel name="thunar" version="1.0"><property name="misc-single-click" type="bool" value="true"/><property name="last-icon-view-zoom-level" type="string" value="THUNAR_ZOOM_LEVEL_150_PERCENT"/></channel>
XML
cat > "$d/xfce4-panel.xml" <<'XML'
<channel name="xfce4-panel" version="1.0">
 <property name="configver" type="int" value="2"/>
 <property name="panels" type="array">
  <value type="int" value="1"/>
  <property name="dark-mode" type="bool" value="true"/>
  <property name="panel-1" type="empty">
   <property name="position" type="string" value="p=6;x=0;y=0"/>
   <property name="length" type="uint" value="100"/>
   <property name="position-locked" type="bool" value="true"/>
   <property name="size" type="uint" value="62"/>
   <property name="plugin-ids" type="array">
    <value type="int" value="1"/><value type="int" value="2"/><value type="int" value="3"/><value type="int" value="4"/><value type="int" value="5"/><value type="int" value="6"/><value type="int" value="7"/>
   </property>
  </property>
 </property>
 <property name="plugins" type="empty">
  <property name="plugin-1" type="string" value="applicationsmenu"><property name="show-button-title" type="bool" value="false"/></property>
  <property name="plugin-2" type="string" value="launcher"><property name="items" type="array"><value type="string" value="x2-home.desktop"/></property></property>
  <property name="plugin-3" type="string" value="launcher"><property name="items" type="array"><value type="string" value="xfce4-terminal.desktop"/></property></property>
  <property name="plugin-4" type="string" value="tasklist"><property name="show-labels" type="bool" value="false"/></property>
  <property name="plugin-5" type="string" value="separator"><property name="expand" type="bool" value="true"/><property name="style" type="uint" value="0"/></property>
  <property name="plugin-6" type="string" value="launcher"><property name="items" type="array"><value type="string" value="x2-keys.desktop"/></property></property>
  <property name="plugin-7" type="string" value="clock"><property name="digital-layout" type="uint" value="3"/><property name="digital-time-format" type="string" value="%H:%M"/></property>
 </property>
</channel>
XML
cat >.config/xfce4/terminal/terminalrc <<'TER'
[Configuration]
FontName=Monospace 13
MiscDefaultGeometry=38x24
MiscMenubarDefault=FALSE
TER
cat >.config/autostart/x2-keyboard.desktop <<'DESK'
[Desktop Entry]
Type=Application
Name=Touch keyboard
Exec=/usr/local/bin/x2-keyboard
DESK
cat >/usr/local/bin/x2-keyboard <<'KEY'
#!/bin/sh
export GDK_SCALE=1
if [ "$#" -gt 0 ]; then
 dbus-send --session --type=method_call --print-reply --dest=org.onboard.Onboard /org/onboard/Onboard/Keyboard "org.onboard.Onboard.Keyboard.$1" && exit 0
fi
python3 - <<'GIO'
from gi.repository import Gio
for schema,props in [('org.onboard.window',{'docking-enabled':True,'docking-shrink-workarea':True}),('org.onboard.window.portrait',{'dock-height':620,'dock-expand':True}),('org.onboard',{'show-status-icon':False,'start-minimized':False})]:
    settings=Gio.Settings.new(schema)
    for key,value in props.items():settings[key]=value
Gio.Settings.sync()
GIO
exec onboard
KEY
chmod 755 /usr/local/bin/x2-keyboard
install -m755 "$src/home.py" /usr/local/bin/x2-home
mkdir -p /usr/local/share/applications
cat > /usr/local/share/applications/x2-home.desktop <<'HOME'
[Desktop Entry]
Type=Application
Name=主屏幕
Exec=/usr/local/bin/x2-home
Icon=user-home
Categories=Utility;
HOME
cp /usr/local/share/applications/x2-home.desktop .config/autostart/
cat > /usr/local/share/applications/x2-keys.desktop <<'KEYS'
[Desktop Entry]
Type=Application
Name=屏幕键盘
Exec=/usr/local/bin/x2-keyboard ToggleVisible
Icon=input-keyboard
Categories=Utility;
KEYS
chown -R x2:x2 .config Desktop
cat >/etc/X11/xorg.conf.d/20-x2.conf <<'CONF'
Section "Device"
 Identifier "X2"
 Driver "modesetting"
 Option "AccelMethod" "none"
 Option "ShadowFB" "true"
 Option "SWcursor" "true"
 Option "kmsdev" "/dev/dri/card0"
EndSection
Section "Screen"
 Identifier "Panel"
 Device "X2"
 DefaultDepth 24
EndSection
Section "ServerFlags"
 Option "BlankTime" "0"
 Option "StandbyTime" "0"
 Option "SuspendTime" "0"
 Option "OffTime" "0"
EndSection
CONF
cat >/usr/local/sbin/x2-session <<'SESSION'
#!/bin/bash
set -eu
cd /home/x2
export DISPLAY=:0 XAUTHORITY=/run/x2-display/auth
touch "$XAUTHORITY"
chmod 600 "$XAUTHORITY"
xauth -f "$XAUTHORITY" add :0 . "$(od -An -N16 -tx1 /dev/urandom|tr -d ' \n')"
chown x2:x2 "$XAUTHORITY"
exec xinit /usr/local/sbin/x2-client -- /usr/lib/xorg/Xorg :0 vt7 -nolisten tcp -auth "$XAUTHORITY" -noreset -dpi 144
SESSION
cat >/usr/local/sbin/x2-client <<'CLIENT'
#!/bin/sh
# Reprobe after the X server has completed DSI modesetting.
rmi=/sys/bus/i2c/drivers/rmi4_i2c
if [ -L "$rmi/0-004b" ] && grep -aq 'leeco,x2' /proc/device-tree/compatible; then
    if echo 0-004b > "$rmi/unbind"; then
        sleep 1
        echo 0-004b > "$rmi/bind" || { sleep 1; echo 0-004b > "$rmi/bind"; }
    fi
fi
exec /usr/sbin/runuser -u x2 -- env HOME=/home/x2 USER=x2 LOGNAME=x2 LANG=zh_CN.UTF-8 XDG_SESSION_TYPE=x11 XDG_CURRENT_DESKTOP=XFCE XDG_RUNTIME_DIR=/run/x2-user XAUTHORITY=/run/x2-display/auth DISPLAY=:0 LIBGL_ALWAYS_SOFTWARE=1 /usr/bin/dbus-run-session -- /usr/bin/xfce4-session
CLIENT
chmod 755 /usr/local/sbin/x2-{session,client}
cat >/etc/systemd/system/x2-desktop.service <<'UNIT'
[Unit]
Description=X2 touch desktop
After=systemd-user-sessions.service dbus.service systemd-udev-trigger.service
Wants=dbus.service
StartLimitIntervalSec=90
StartLimitBurst=3
[Service]
RuntimeDirectory=x2-display
ExecStartPre=/usr/bin/install -d -m700 -o x2 -g x2 /run/x2-user
ExecStart=/usr/local/sbin/x2-session
StandardInput=tty
TTYPath=/dev/tty7
TTYReset=yes
TTYVHangup=yes
Restart=on-failure
RestartSec=5
[Install]
WantedBy=multi-user.target
UNIT
if [ -d "$src/v2" ] && [ -s "$src/v2/x2_fg.ko" ]; then
    bash "$src/v2/configure.sh"
fi
if [ "${X2_OFFLINE:-0}" != 1 ]; then
    systemctl daemon-reload
    systemctl enable --now x2-desktop
fi
