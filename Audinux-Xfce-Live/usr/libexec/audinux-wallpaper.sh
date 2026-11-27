#!/bin/bash

set -euo pipefail

config_home=${XDG_CONFIG_HOME:-"$HOME/.config"}
marker="$config_home/audinux-wallpaper-configured"
[ ! -e "$marker" ] || exit 0

# Xfce creates monitor-specific settings only after xfdesktop has started.
for ((attempt = 0; attempt < 15; attempt++)); do
	changed=false
	if properties=$(xfconf-query -c xfce4-desktop -l); then
		while IFS= read -r property; do
			if [[ "$property" == /backdrop/*/last-image ]]; then
				xfconf-query -c xfce4-desktop -p "$property" \
					-s /usr/share/backgrounds/images/skulls.jpg
				changed=true
			fi
		done <<< "$properties"
	fi
	if "$changed"; then
		mkdir -p "$config_home"
		touch "$marker"
		exit 0
	fi
	sleep 1
done

echo "Audinux: no Xfce monitor wallpaper settings appeared within 15 seconds" >&2
exit 1
