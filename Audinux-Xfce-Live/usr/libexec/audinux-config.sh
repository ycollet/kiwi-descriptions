#!/bin/bash

set -euo pipefail
umask 022

python3 /usr/libexec/audinux-prepare-home.py \
	/var/tmp/audinux-prepare.zip /etc/skel \
	/usr/share/backgrounds/images/skulls.jpg
rm -f /var/tmp/audinux-prepare.zip /image/prepare.zip

for group in jackuser pipewire audio; do
	groupadd -f "$group"
done

mkdir -p /etc/security/limits.d
cat > /etc/security/limits.d/95-audinux.conf <<'EOF'
@jackuser - rtprio 90
@jackuser - nice -10
@jackuser - memlock unlimited
@pipewire - rtprio 90
@pipewire - nice -10
@pipewire - memlock unlimited
@audio - rtprio 90
@audio - nice -10
@audio - memlock unlimited
@wheel - rtprio 90
@wheel - nice -10
@wheel - memlock unlimited
EOF

systemctl enable NetworkManager.service ModemManager.service firewalld.service
if [ -f /usr/lib/systemd/system/sshd.service ]; then
	systemctl disable sshd.service
fi
firewall-offline-cmd --add-service=mdns

mkdir -p /etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml
cat > /etc/skel/.config/xfce4/helpers.rc <<'EOF'
MailReader=thunderbird
FileManager=Thunar
WebBrowser=firefox
EOF
cat > /etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml/keyboard-layout.xml <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="keyboard-layout" version="1.0">
  <property name="Default" type="empty">
    <property name="XkbDisable" type="bool" value="false"/>
    <property name="XkbLayout" type="string" value="fr"/>
    <property name="XkbVariant" type="string" value=""/>
  </property>
</channel>
EOF

mkdir -p /etc/skel/.config/autostart
cat > /etc/skel/.config/autostart/audinux-wallpaper.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=Audinux wallpaper
Exec=/bin/bash /usr/libexec/audinux-wallpaper.sh
OnlyShowIn=XFCE;
NoDisplay=true
EOF

mkdir -p /usr/share/audinux/launchers
for package in qjackctl guitarix qsynth yoshimi sooperlooper lmms-mao-weekly \
	musescore qtractor-mao audacity tuxguitar xfce4-terminal Carla-mao ardour8; do
	launcher=
	package_files=$(rpm -ql "$package")
	while IFS= read -r file; do
		if [[ "$file" == /usr/share/applications/*.desktop ]]; then
			launcher=$file
			break
		fi
	done <<< "$package_files"
	if [ -z "$launcher" ]; then
		echo "No desktop launcher found for $package" >&2
		exit 1
	fi
	install -m 0755 "$launcher" /usr/share/audinux/launchers/
done

mkdir -p /var/lib/livesys
cat >> /var/lib/livesys/livesys-session-extra <<'EOF'

usermod -aG jackuser,pipewire,audio liveuser
# The upstream Xfce session replaces helpers.rc after user creation.
cp /etc/skel/.config/xfce4/helpers.rc /home/liveuser/.config/xfce4/helpers.rc
mkdir -p /home/liveuser/Desktop
cp /usr/share/audinux/launchers/*.desktop /home/liveuser/Desktop/
EOF

mkdir -p /usr/share/anaconda/post-scripts
cat > /usr/share/anaconda/post-scripts/85-audinux-audio.ks <<'EOF'
%post --erroronfail
bash /usr/libexec/audinux-kernels.sh installed
%end
EOF

bash /usr/libexec/audinux-kernels.sh live
