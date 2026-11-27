#!/bin/bash

set -euo pipefail
umask 022

if [[ $# != 1 || ( "$1" != live && "$1" != installed ) ]]; then
	echo "Usage: $0 live|installed" >&2
	exit 1
fi

kernel_version() {
	local package=$1 files file version
	local versions=()
	files=$(rpm -ql "$package") || return
	while IFS= read -r file; do
		case "$file" in
			/boot/vmlinuz-*) version=${file#/boot/vmlinuz-} ;;
			/usr/lib/modules/*/vmlinuz|/lib/modules/*/vmlinuz)
				version=${file%/vmlinuz}
				version=${version##*/}
				;;
			*) continue ;;
		esac
		if [[ -d "/lib/modules/$version" ]]; then
			versions+=("$version")
		fi
	done <<< "$files"
	if [[ ${#versions[@]} == 0 ]]; then
		echo "No kernel with matching modules found in $package" >&2
		return 1
	fi
	printf '%s\n' "${versions[@]}" | sort -Vu | tail -n 1
}

kernel_image() {
	local version=$1 file
	for file in "/usr/lib/modules/$version/vmlinuz" \
		"/lib/modules/$version/vmlinuz" "/boot/vmlinuz-$version"; do
		if [[ -f "$file" ]]; then
			printf '%s\n' "$file"
			return
		fi
	done
	echo "No kernel image found for $version" >&2
	return 1
}

standard_version=$(kernel_version kernel-core)
rt_version=$(kernel_version kernel-rt-mao)
if [[ "$standard_version" == "$rt_version" ]]; then
	echo "Standard and RT kernels must have distinct module directories" >&2
	exit 1
fi

for flavor in standard rt; do
	if [[ "$flavor" == standard ]]; then
		version=$standard_version
	else
		version=$rt_version
	fi
	image=$(kernel_image "$version")
	echo "Audinux $flavor kernel: $version ($image)"

	if [[ "$1" == live ]]; then
		# Fedora's live loader needs a generic initramfs for each kernel.
		mkdir -p /boot/audinux-live
		install -m 0644 "$image" "/boot/audinux-live/linux-$flavor"
		dracut --force --reproducible --no-hostonly --no-hostonly-cmdline \
			--add "dmsquash-live livenet pollcdrom" \
			"/boot/audinux-live/initrd-$flavor" "$version"
	else
		# Rebuild without live-only modules, then register both kernels in BLS.
		initrd="/boot/initramfs-$version.img"
		dracut --force --no-hostonly --no-hostonly-cmdline \
			--omit "dmsquash-live livenet pollcdrom" \
			"$initrd" "$version"
		kernel-install add "$version" "$image" "$initrd"
		# grubby identifies Fedora entries by their /boot kernel path.
		boot_image="/boot/vmlinuz-$version"
		if [[ "$flavor" == standard ]]; then
			grubby --update-kernel="$boot_image" --args="threadirqs preempt=full"
		else
			grubby --update-kernel="$boot_image" --args="threadirqs" \
				--remove-args="preempt=full"
		fi
	fi
done

if [[ "$1" == installed ]]; then
	grubby --set-default="/boot/vmlinuz-$standard_version"
fi
