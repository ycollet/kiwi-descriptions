
# Fedora KIWI image descriptions

This project is used to manage the Fedora KIWI image descriptions used in composing Fedora release images.

The `rawhide` branch is used for Fedora Rawhide images and each release branch is used by that release.

All changes should be made via the PR workflow.

## Image variants

Please look at [`VARIANTS`](VARIANTS.md) for details on the available
configurations that can be built.

## Image build quickstart

This is generally tested and expected to run on the latest stable release of Fedora Linux.
Other distributions may work, but there are no guarantees.

Set up your development environment and run the image build (substitute `<image_type>` and `<image_profile>` for the appropriate settings):

```bash
# Install kiwi
[]$ sudo dnf --assumeyes install kiwi kiwi-systemdeps distribution-gpg-keys
# Run the image build
[]$ sudo ./kiwi-build --kiwi-file=Fedora.kiwi --image-type=<image_type> --image-profile=<image_profile> --output-dir ./outdir
```

## Audinux live media

`Audinux.kiwi` builds an x86_64 Fedora 45 Xfce live/install ISO using the
Audinux COPR, RPM Fusion free/nonfree release and stable update repositories,
and Fedora's OpenH264 repository. It uses released Fedora repositories directly;
no `repositories/core.xml` symlink is needed. The standard `Fedora.kiwi`
profiles are unchanged.

On an x86_64 Fedora Linux build host (or VM), put `prepare.zip` beside
`Audinux.kiwi`, then run:

```bash
sudo dnf install kiwi kiwi-systemdeps distribution-gpg-keys
sudo ./kiwi-build \
    --kiwi-file=Audinux.kiwi \
    --image-type=iso \
    --image-profile=Audinux-Xfce-Live \
    --output-dir=./outdir
```

Without `--image-release`, the resulting ISO is in `outdir-build/`.
Write it to a USB stick with Fedora Media Writer. Building the ISO requires
Linux; macOS cannot perform the chroot, mount, and image-creation steps.

The package selection in `teams/audinux.xml` is adapted from
`fedora-44-live-jam-xfce.ks`. Fedora's maintained components supply the boot
packages, installer, desktop groups, and live-session services instead of the
Kickstart's old SysV scripts. Audinux-specific files are in the
`Audinux-Xfce-Live/` profile overlay.

The archive must contain:

```text
prepare/audinux/SoundFonts/...
prepare/audinux/GuitarPro/...
prepare/audinux/MuseScore/...
prepare/audinux/Images/skulls.jpg
```

The three content directories are copied into `/etc/skel`, so both the live
account and newly created installed users receive them, including hidden files.
The wallpaper is installed system-wide and selected at the first Xfce login.
The ZIP is removed from the image after import; its original copy is unchanged.
Only include archive content you are entitled to redistribute.

The image uses French language/keyboard settings, the Paris timezone, PipeWire
JACK, and realtime audio limits. It includes both Fedora's standard kernel and
Audinux's `kernel-rt-mao`. The live USB's GRUB menu offers both kernels and
defaults to the standard one. Each has its own generic live initramfs and
matching modules in the live filesystem. Media-check and basic-graphics entries
use the standard kernel. `threadirqs` is used for both kernels; `preempt=full`
is added only for the standard kernel.

The RT kernel is not signed for Secure Boot: disable Secure Boot to select it,
both from the live USB and after installation. RPM package signature verification
is separate and remains enabled. The installed system's Anaconda post-script
rebuilds non-live initramfs images and registers both kernels with
`kernel-install`, retaining the standard kernel as the default. Select the RT
entry in Fedora's GRUB menu when needed (press Escape during boot if hidden).
Future Audinux RT kernel updates use the package's own `kernel-install` scripts.
Building the extra live initramfs images takes additional time and disk space.

The standard passwordless Fedora live account is `liveuser`,
not `audinux`; it gets audio-group membership and application desktop shortcuts.
Installed administrators in `wheel` also receive the audio limits.
NetworkManager, ModemManager, and the firewall are enabled, mDNS is allowed,
and SSH server autostart is disabled when installed.

Unlike the old Kickstart, this configuration retains SELinux and CPU security
mitigations, does not embed a root password, and does not enable RPM Fusion
updates-testing. Disk wiping/partitioning directives are not carried over:
Anaconda asks where to install when launched from the live session.
Repositories added for Audinux remain available in the image with package
signature checking enabled. Review the COPR signing key before trusting it.
Builds fail rather than silently omit unavailable packages or archive content.

## CI information

This project is tested using the [Software Factory Zuul CI instance](https://fedora.softwarefactory-project.io/zuul/project/pagure.io/fedora-kiwi-descriptions)
using the [Test Management Tool](https://tmt.readthedocs.io/).

The Zuul configuration is generated from the Jinja2 template `.zuul.yaml.j2`.
When adding or removing a tmt plan, please run the following command to regenerate the Zuul configuration:

```bash
[]$ make generate-zuul-config
```

## Licensing

This is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, under version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <http://www.gnu.org/licenses/>.
