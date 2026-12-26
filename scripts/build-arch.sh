#!/bin/sh
# Build build/arch/handset-<version>-1-any.pkg.tar.zst for Arch Linux and derivatives such
# as CachyOS. Needs base-devel. Install the result with `sudo pacman -U`, which also pulls in
# the dependencies.
#
# Handset goes in /usr/share/handset, not Python's site-packages, whose path changes with
# the Python version: this way the package keeps working after a Python update.
set -eu
cd "$(dirname "$0")/.."
version=$(sed -n 's/^version = "\(.*\)"/\1/p' pyproject.toml)
top=$PWD/build/arch
rm -rf "$top"
mkdir -p "$top"

# The source tarball, from the working tree so uncommitted changes are included.
tar --exclude=__pycache__ --transform "s,^,handset-$version/," \
    -czf "$top/handset-$version.tar.gz" handset data LICENSE README.md

{
echo "pkgver=$version"
cat <<'EOF'
pkgname=handset
pkgrel=1
pkgdesc="Answer your phone calls on your PC over Bluetooth"
arch=(any)
url="https://github.com/KennyPorto/handset"
license=(MIT)
# libpulse has pactl, to move call audio to the speaker and microphone chosen in Settings.
depends=(python pyside6 python-jeepney kirigami qqc2-desktop-style breeze-icons
         'pipewire>=1:1.4' pipewire-audio pipewire-pulse wireplumber bluez libpulse
         hicolor-icon-theme)
optdepends=('bluez-obex: contacts from the phone')
source=("handset-$pkgver.tar.gz")
sha256sums=(SKIP)

package() {
    cd "handset-$pkgver"
    install -Dm644 handset/*.py -t "$pkgdir/usr/share/handset/handset"
    install -Dm644 handset/qml/*.qml -t "$pkgdir/usr/share/handset/handset/qml"
    install -Dm755 /dev/stdin "$pkgdir/usr/bin/handset" <<'LAUNCHER'
#!/usr/bin/python3 -s
import sys
sys.path.insert(0, "/usr/share/handset")
from handset.app import main
sys.exit(main())
LAUNCHER
    install -Dm644 data/io.github.kennyporto.Handset.desktop -t "$pkgdir/usr/share/applications"
    install -Dm644 data/io.github.kennyporto.Handset.metainfo.xml -t "$pkgdir/usr/share/metainfo"
    install -Dm644 data/io.github.kennyporto.Handset.svg \
        -t "$pkgdir/usr/share/icons/hicolor/scalable/apps"
    install -Dm644 LICENSE -t "$pkgdir/usr/share/licenses/handset"
}
EOF
} > "$top/PKGBUILD"

# The dependencies are only needed to run Handset, not to package it. The destinations are
# set here because makepkg.conf can send packages elsewhere.
cd "$top"
PKGDEST=$top SRCDEST=$top BUILDDIR=$top/work makepkg --nodeps --force --clean
ls "$top"/*.pkg.tar.*
