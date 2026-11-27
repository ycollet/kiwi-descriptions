#!/bin/bash

set -euo pipefail

if [[ $# != 2 || "$1" != iso:* ]]; then
	echo "Audinux kernel staging requires KIWI's ISO editbootconfig hook" >&2
	exit 1
fi

# KIWI invokes this hook outside the chroot, with the image root as cwd.
media_dir=${1#iso:}
if [[ "$media_dir" != /* || ! -d "$media_dir" || ! -d boot/audinux-live ]]; then
	echo "Audinux kernel staging requires an existing ISO directory and prepared kernels" >&2
	exit 1
fi
loader_dir="$media_dir/boot/x86_64/loader"
mkdir -p "$loader_dir"
for flavor in standard rt; do
	for type in linux initrd; do
		install -m 0644 "boot/audinux-live/$type-$flavor" "$loader_dir/$type-$flavor"
	done
done

# Do not carry the additional live-boot copies into the installed filesystem.
rm -f boot/audinux-live/linux-standard boot/audinux-live/initrd-standard \
	boot/audinux-live/linux-rt boot/audinux-live/initrd-rt
rmdir boot/audinux-live
