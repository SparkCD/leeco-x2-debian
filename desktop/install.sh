#!/bin/bash
set -euo pipefail
test "$(id -u)" = 0
test -f /etc/x2-debian
cd /var/tmp/x2-desktop
test ! -e /var/log/x2-desktop-install.log || { echo "Existing attempt. Inspect log before proceeding."; exit 2; }
exec >>/var/log/x2-desktop-install.log 2>&1
export DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8
sha256sum -c --quiet SHA256SUMS
mkdir -p /run/x2-empty
touch /run/x2-empty/offline.list
apt-get -y --no-remove -o Dir::Etc::sourcelist=/run/x2-empty/offline.list -o Dir::Etc::sourceparts=/run/x2-empty --no-install-recommends install /var/tmp/x2-desktop/*.deb
dpkg --audit
test -x /sbin/init
sed -i 's/^# *zh_CN.UTF-8 UTF-8/zh_CN.UTF-8 UTF-8/' /etc/locale.gen
locale-gen
locale -a |grep -ix zh_CN.utf8
sync
echo X2_DESKTOP_DONE
