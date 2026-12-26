#!/bin/bash
# Build an RPM package (.rpm) for HyperXTalk from a finished .deb.
#
# Usage:  ./packaging/linux/build-rpm.sh DEB [DEST_DIR]
#
# DEB       a package made by build-deb.sh
# DEST_DIR  where the finished .rpm is written.  Defaults to the .deb's folder.
#
#   hyperxtalk_<version>_amd64.deb -> hyperxtalk-<version>-1.x86_64.rpm
#   hyperxtalk_<version>_arm64.deb -> hyperxtalk-<version>-1.aarch64.rpm
#
# Runs on the Debian/Ubuntu system that built the .deb: no RPM distribution is
# needed. Requires: rpmbuild (apt install rpm), dpkg-deb, patchelf.
#
# The files are the .deb's, so the two packages can't drift apart. What differs:
#
#   Dependencies  The .deb names Ubuntu packages. Here they are library names,
#                 such as libgtk-3.so.0()(64bit), which Fedora, RHEL and openSUSE
#                 all provide whatever their packages are called. The glibc and
#                 libstdc++ versions needed are included, so on a system that is
#                 too old the install is refused rather than the IDE not starting.
#   VLC           The .deb uses the system's VLC. RHEL has none and Fedora's
#                 has no H.264, so here the IDE uses the private VLC that the
#                 package already carries for standalones (Runtime/Linux/<arch>/vlc,
#                 see stage-vlc.sh), through hard links.
#   Launcher      Doesn't set LD_LIBRARY_PATH: every program the IDE starts,
#                 WebKit's included, would then load the private VLC's libraries
#                 in place of the system's. The engine's RUNPATH finds them.

set -euo pipefail

[ $# -ge 1 ] || { echo "Usage: $0 DEB [DEST_DIR]" >&2; exit 1; }
for tool in rpmbuild dpkg-deb patchelf readelf; do
    command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: $tool not found (apt install rpm dpkg patchelf binutils)." >&2; exit 1; }
done
ELFDEPS="$(rpm --eval '%{_rpmconfigdir}')/elfdeps"
[ -x "$ELFDEPS" ] || { echo "ERROR: $ELFDEPS not found (apt install rpm)." >&2; exit 1; }

DEB="$(realpath "$1")"
DEST_DIR="${2:-$(dirname "$DEB")}"
mkdir -p "$DEST_DIR"
DEST_DIR="$(cd "$DEST_DIR" && pwd)"

DEB_ARCH="$(dpkg-deb -f "$DEB" Architecture)"
case "$DEB_ARCH" in
    amd64) RPM_ARCH="x86_64";  RUNTIME_ARCH="x86-64" ;;
    arm64) RPM_ARCH="aarch64"; RUNTIME_ARCH="arm64" ;;
    *) echo "ERROR: no RPM architecture known for '$DEB_ARCH'." >&2; exit 1 ;;
esac
# A '-' isn't allowed in an RPM version; '~' sorts before the release, as
# wanted for something like 1.0-rc1.
VERSION="$(dpkg-deb -f "$DEB" Version | tr '-' '~')"
RELEASE=1

WORK_DIR="$(mktemp -d "$DEST_DIR/rpm-staging.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT
PKGROOT="$WORK_DIR/root"
PREFIX=/opt/hyperxtalk
APPBIN="$PKGROOT$PREFIX"
RUNTIME_LNX="$APPBIN/Runtime/Linux/$RUNTIME_ARCH"
VLC="$RUNTIME_LNX/vlc"

echo "Packaging HyperXTalk $VERSION for $RPM_ARCH"
echo "  from: $DEB"
mkdir -p "$PKGROOT"
dpkg-deb -x "$DEB" "$PKGROOT"
[ -x "$APPBIN/HyperXTalk" ] || { echo "ERROR: no $PREFIX/HyperXTalk in $DEB." >&2; exit 1; }
[ -d "$VLC/lib" ] && [ -d "$VLC/plugin-lib" ] && [ -d "$VLC/plugins" ] ||
    { echo "ERROR: no Runtime/Linux/$RUNTIME_ARCH/vlc in $DEB (see stage-vlc.sh)." >&2; exit 1; }

# --- The IDE's VLC ---
# The layout of a standalone (engine, lib/, vlc-plugins/plugins/), where the
# engine looks for plugins and the plugins' RUNPATH, $ORIGIN/../../../lib,
# leads to lib/. Hard links: rpm stores each file once, and unlike with
# symbolic links there is no doubt which folder $ORIGIN is.
link_tree() {   # link_tree SRC DEST: DEST gets the files in SRC, less licenses/
    local src="$1" dest="$2" f
    while IFS= read -r -d '' f; do
        [ ! -e "$dest/$f" ] || { echo "ERROR: $dest/$f is already there." >&2; exit 1; }
        mkdir -p "$dest/$(dirname "$f")"
        ln "$src/$f" "$dest/$f"
    done < <(cd "$src" && find . -name licenses -prune -o -type f -printf '%P\0')
}
link_tree "$VLC/lib" "$APPBIN/lib"
link_tree "$VLC/plugin-lib" "$APPBIN/lib"
link_tree "$VLC/plugins" "$APPBIN/vlc-plugins/plugins"

# Only the IDE's engine: never patchelf the standalone engine (build-deb.sh
# says why). libvosk is found through this too.
patchelf --set-rpath '$ORIGIN/lib' "$APPBIN/HyperXTalk"

# --- Launcher ---
LAUNCHER="$PKGROOT/usr/bin/hyperxtalk"
sed -i '/^# Bundled libvosk lives/d; /^export LD_LIBRARY_PATH=/d' "$LAUNCHER"
if grep -q LD_LIBRARY_PATH "$LAUNCHER"; then
    echo "ERROR: the launcher still sets LD_LIBRARY_PATH: build-deb.sh's has changed." >&2
    exit 1
fi

# --- Licence ---
mkdir -p "$PKGROOT/usr/share/licenses/hyperxtalk"
mv "$PKGROOT/usr/share/doc/hyperxtalk/copyright" "$PKGROOT/usr/share/licenses/hyperxtalk/LICENSE"
rm -rf "$PKGROOT/usr/share/doc"

# --- Dependencies ---
# elfdeps is what rpmbuild itself uses. It's run here on chosen files, as the
# package also carries other platforms' runtimes and other architectures'
# extension libraries, which must not become dependencies.
elf_machine() { od -An -tx1 -j18 -N2 "$1" | tr -d ' \n'; }
HOST_MACHINE="$(elf_machine "$APPBIN/HyperXTalk")"
elf_requires() {   # reads NUL-separated files; prints what they need
    local f
    while IFS= read -r -d '' f; do
        head -c 4 "$f" | grep -q $'\x7fELF' || continue
        [ "$(elf_machine "$f")" = "$HOST_MACHINE" ] || continue
        # Without the execute bit elfdeps ignores a library.
        printf '%s\n' "$f" | "$ELFDEPS" --requires --assume-exec
    done | sort -u
}
# What the package itself provides, by soname: nobody else has to.
OWN="$WORK_DIR/own"
find "$APPBIN/lib" -name '*.so*' -printf '%f\n' | sort -u > "$OWN"
not_own() { awk 'NR == FNR { own[$0] = 1; next } { n = $0; sub(/\(.*/, "", n) } !(n in own)' "$OWN" -; }

# (In lib/, only libvosk isn't part of the VLC scanned below.)
{ find "$APPBIN" \( -path "$APPBIN/Runtime" -o -path "$APPBIN/vlc-plugins" -o -path "$APPBIN/lib" \
      -o -name 'Database Drivers' \) -prune -o -type f -print0
  find "$APPBIN/lib" -name 'libvosk.so*' -type f -print0
} | elf_requires > "$WORK_DIR/req.ide"
find "$RUNTIME_LNX" \( -path "$VLC" -o -name 'Database Drivers' \) -prune -o -type f -print0 |
    elf_requires > "$WORK_DIR/req.runtime"
find "$VLC/lib" -type f -print0 | elf_requires > "$WORK_DIR/req.libvlc"
find "$VLC/plugin-lib" "$VLC/plugins" -type f -print0 | elf_requires > "$WORK_DIR/req.plugins"
find "$APPBIN/Externals/Database Drivers" -type f -print0 | elf_requires > "$WORK_DIR/req.db"

# Required: what the programs and libvlc link, and the C/C++ runtime versions
# that the plugins need.
{ cat "$WORK_DIR/req.ide" "$WORK_DIR/req.runtime" "$WORK_DIR/req.libvlc"
  grep -E '^(libc|libm|libstdc\+\+|libgcc_s)\.so\.' "$WORK_DIR/req.plugins" || true
} | not_own | sort -u > "$WORK_DIR/requires"
grep -q '^libgtk-3\.so\.0' "$WORK_DIR/requires" || { echo "ERROR: no dependencies found for the engine." >&2; exit 1; }

# Recommended: installed when the distribution has them, skipped otherwise.
#   - what a VLC plugin links: without it VLC skips that plugin
#   - the database drivers' client libraries
#   - what the engine dlopen()s, which elfdeps can't see: WebKitGTK for the
#     browser widget, PulseAudio for speech recognition, X11 extras
#   - a font: with none at all (a bare container) the engine quits at startup
#     (font(...) is Fedora's and RHEL's name, dejavu-fonts openSUSE's)
{ cat "$WORK_DIR/req.plugins" "$WORK_DIR/req.db"
  printf '%s()(64bit)\n' libwebkit2gtk-4.1.so.0 libpulse-simple.so.0 \
      libXft.so.2 liblcms2.so.2 libXv.so.1 libXcursor.so.1 libXinerama.so.1
} | sort -u | grep -v '^rtld(' > "$WORK_DIR/rec.all"
# The IDE's own libpulse and liblcms2 are only on its plugins' path, so what
# the engine dlopen()s is recommended even when lib/ has a copy.
{ not_own < "$WORK_DIR/rec.all"; printf '%s\n' 'liblcms2.so.2()(64bit)' 'font(dejavusans)' dejavu-fonts; } |
    sort -u | comm -23 - "$WORK_DIR/requires" > "$WORK_DIR/recommends"

# --- Spec ---
SPEC="$WORK_DIR/hyperxtalk.spec"
{
cat <<SPECHEAD
# Package the files exactly as they are. rpmbuild's usual clean-up would strip
# them, which breaks the standalone engines' .project section (and other
# platforms' runtimes), and rewrite scripts' first lines.
%global __os_install_post %{nil}
%global debug_package %{nil}
%global _build_id_links none
%global _binary_payload w19T0.zstdio

Name:           hyperxtalk
Version:        $VERSION
Release:        $RELEASE
Summary:        Cross-platform x-talk development environment
License:        GPL-3.0-only
URL:            https://github.com/HyperXTalk/HyperXTalk
Group:          Development/Tools
AutoReqProv:    no
SPECHEAD
sed 's/^/Requires:       /' "$WORK_DIR/requires"
sed 's/^/Recommends:     /' "$WORK_DIR/recommends"
cat <<SPECTAIL

%description
HyperXTalk is an English-like scripting language and IDE for building
desktop and mobile applications.

This package contains the IDE, the LiveCode Builder toolchain and the
standalone engine for building Linux $RUNTIME_ARCH applications.

%post
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q /usr/share/applications || :
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || :

%postun
command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q /usr/share/applications || :
command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || :

%files
%defattr(-,root,root,-)
%license /usr/share/licenses/hyperxtalk/LICENSE
$PREFIX
/usr/bin/hyperxtalk
/usr/share/applications/hyperxtalk.desktop
/usr/share/icons/hicolor/*/apps/hyperxtalk.png
SPECTAIL
} > "$SPEC"

# --- Build ---
echo "  $(wc -l < "$WORK_DIR/requires") requirements, $(wc -l < "$WORK_DIR/recommends") recommendations; compressing..."
rpmbuild -bb --quiet --target "$RPM_ARCH-linux" --buildroot "$PKGROOT" \
    --define "_topdir $WORK_DIR/rpmbuild" --define "_rpmdir $WORK_DIR/out" \
    --define "_tmppath $WORK_DIR" --define "_rpmfilename %{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}.rpm" \
    "$SPEC"
RPM_FILE="$DEST_DIR/hyperxtalk-$VERSION-$RELEASE.$RPM_ARCH.rpm"
mv "$WORK_DIR/out/$(basename "$RPM_FILE")" "$RPM_FILE"

echo ""
echo "Built: $RPM_FILE ($(du -h "$RPM_FILE" | cut -f1))"
echo "Install with:  sudo dnf install $RPM_FILE"
